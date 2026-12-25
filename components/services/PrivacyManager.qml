import QtQuick
import Quickshell.Io
import "../data/PrivacyIndicators.js" as PrivacyIndicators

// Is any app recording from a microphone? Shown as a red dot on the island.
//
// No polling: `pactl subscribe` (PipeWire's PulseAudio server) reports when a
// recording stream starts or stops, and then the recording streams are read
// once (`pactl list short source-outputs`, with the sources to leave out the
// speakers' monitors). If pactl is missing or keeps exiting, the watch stops
// after a few tries (PactlEvents) and the dot stays hidden until the sound
// server answers again; the reason is logged once.
QtObject {
    id: root

    // Watch while true (the shell turns it off when the dots are not shown).
    property bool watching: true

    property bool microphoneInUse: false

    // Tests shorten the restart delay.
    property real backoffScale: 1.0

    // The sound server answers (SystemLevelsManager.volumeAvailable): one that
    // comes back gives a watch that was given up a fresh chance.
    property bool soundServerUp: true

    onSoundServerUpChanged: {
        if (root.soundServerUp && root.events.abandoned)
            root.events.retry()
    }

    property string sourcesText: ""

    function refresh() {
        if (!root.watching || sourcesQuery.running || recordersQuery.running)
            return

        sourcesQuery.running = true
    }

    readonly property var events: PactlEvents {
        wanted: root.watching
        backoffScale: root.backoffScale

        // Something may already be recording.
        onStarted: root.refresh()

        onLine: text => {
            if (PrivacyIndicators.isRecorderEvent(text))
                debounce.restart()
        }

        onGaveUp: {
            console.warn("[Privacy] pactl subscribe keeps stopping; the microphone dot is turned off.")
            root.microphoneInUse = false
        }
    }

    readonly property var sourcesQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: PrivacyIndicators.SOURCES_COMMAND

        stdout: StdioCollector {
            id: sourcesOutput
        }

        // The recording streams are read even if the sources could not be:
        // an unknown source counts as a microphone.
        onExited: (exitCode, exitStatus) => {
            root.sourcesText = exitCode === 0 ? String(sourcesOutput.text || "") : ""

            if (root.watching)
                recordersQuery.running = true
        }
    }

    readonly property var recordersQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: PrivacyIndicators.RECORDERS_COMMAND

        stdout: StdioCollector {
            id: recordersOutput
        }

        onExited: (exitCode, exitStatus) => {
            root.microphoneInUse = exitCode === 0
                && root.watching
                && PrivacyIndicators.microphoneInUse(root.sourcesText, String(recordersOutput.text || ""))
        }
    }

    // One read follows a burst of events.
    readonly property var debounce: Timer {
        interval: 150
        repeat: false

        onTriggered: root.refresh()
    }

    onWatchingChanged: {
        if (!root.watching)
            root.microphoneInUse = false
    }
}
