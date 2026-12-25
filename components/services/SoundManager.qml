import QtQuick
import Quickshell.Io
import "../data/Ringtones.js" as Ringtones

// Plays DynoShell's sounds (R63): one-off tones for events, previews in
// Settings, and a ring that repeats (louder each time) for alarms, timers
// and reminders until it is stopped. Which file and how loud is decided by
// Ringtones.decide; this only runs pw-play (PipeWire) or paplay (PulseAudio).
// Nothing runs between sounds: no polling.
QtObject {
    id: root

    // The saved settings (shell.qml's JsonAdapter).
    property var preferences: null
    // CapabilityManager: tells which player is installed.
    property var capabilities: null
    // Do Not Disturb, bound from the notification service.
    property bool dnd: false
    // An app is full screen, bound from FullscreenWatcher.
    property bool fullscreen: false
    property var clock: function () { return Date.now() }

    readonly property string soundsDir: {
        const url = String(Qt.resolvedUrl("../../assets/sounds"))
        return url.indexOf("file://") === 0 ? decodeURIComponent(url.slice(7)) : ""
    }

    readonly property string player: !root.capabilities ? "pw-play"
        : root.capabilities.ready && root.capabilities.available.indexOf("pw-play") >= 0 ? "pw-play"
        : root.capabilities.ready && root.capabilities.available.indexOf("paplay") >= 0 ? "paplay"
        : root.capabilities.ready ? "" : "pw-play"

    readonly property string problem: root.player === ""
        ? "No sound player found. Install pipewire (pw-play) or pulseaudio-utils (paplay)."
        : root.lastFailure

    property string lastFailure: ""
    // Why the last event stayed quiet ("" when it played); shown in Settings.
    property string lastReason: ""

    // Start-up reads (battery, volume, lock state) are not events: the shell
    // plays sounds for changes only once this is true, four seconds in.
    property bool armed: false
    readonly property var armTimer: Timer {
        interval: 4000
        running: true
        onTriggered: root.armed = true
    }

    // ---------------------------------------------------------------- one-off

    property var lastAt: ({})

    function context(extra) {
        const now = new Date(root.clock())
        return Object.assign({
            prefs: root.preferences || {},
            dnd: root.dnd,
            fullscreen: root.fullscreen,
            nowMinutes: now.getHours() * 60 + now.getMinutes(),
            soundsDir: root.soundsDir
        }, extra || {})
    }

    // An event happened: ring if the settings say so. Taps and volume ticks
    // close together play once.
    function play(eventId, app) {
        const d = Ringtones.decide(eventId, root.context({ app: app || "" }))
        root.lastReason = d.reason
        if (!d.play)
            return false
        const now = root.clock()
        const gap = eventId === "ui-click" || eventId === "volume" ? 70 : 150
        if (now - Number(root.lastAt[eventId] || 0) < gap)
            return false
        const marks = root.lastAt
        marks[eventId] = now
        root.lastAt = marks
        return root.start(eventId, d.path, d.volume)
    }

    // Settings: hear a tone now, at the chosen volume, whatever the quiet
    // rules. One preview at a time: a new one stops the last, and a long
    // ringtone can be stopped (stopPreview). previewTone names the tone that
    // is playing, "" when none.
    property string previewTone: ""
    // The player of the current preview. A stopped one may end after a new one started with the same file (play,
    // then pick the same row), so "playing" is cleared only when this one ends (R67).
    property var previewProc: null

    function preview(tone, eventId) {
        const prefs = root.preferences || {}
        const path = Ringtones.tonePath(tone, prefs.soundPack, eventId || "notification", root.soundsDir)
        root.stopPreview()
        if (path === "" || root.player === "")
            return false
        let proc = null
        for (let i = 0; i < root.previewPlayers.length; i++) {
            if (!root.previewPlayers[i].running) {
                proc = root.previewPlayers[i]
                break
            }
        }
        if (!proc)
            return false
        const volume = Ringtones.volume(prefs.soundVolume === undefined ? 70 : prefs.soundVolume)
        proc.path = path
        proc.command = root.commandFor(path, volume)
        proc.running = true
        root.previewProc = proc
        root.previewTone = String(tone || "")
        return true
    }

    function stopPreview() {
        for (let i = 0; i < root.previewPlayers.length; i++) {
            if (root.previewPlayers[i].running)
                root.previewPlayers[i].signal(15)
        }
        root.previewProc = null
        root.previewTone = ""
    }

    function start(eventId, path, volume) {
        if (root.player === "" || path === "")
            return false
        let proc = null
        for (let i = 0; i < root.pool.length; i++) {
            if (!root.pool[i].running) {
                proc = root.pool[i]
                break
            }
        }
        if (!proc)
            return false
        proc.command = root.commandFor(path, volume)
        proc.running = true
        return true
    }

    function commandFor(path, volume) {
        const v = Math.max(0, Math.min(1, Number(volume)))
        return root.player === "paplay"
            ? ["paplay", "--volume=" + Math.round(v * 65536), "--", path]
            : ["pw-play", "--volume=" + v.toFixed(2), "--", path]
    }

    readonly property Component playerProcess: Component {
        Command {
            stderr: StdioCollector { id: playerErrors }
            onExited: exitCode => {
                if (exitCode !== 0 && exitCode !== 15) {
                    const line = String(playerErrors.text || "").trim().split("\n").pop()
                    root.lastFailure = "A sound did not play: " + (line || "exit code " + exitCode)
                } else {
                    root.lastFailure = ""
                }
            }
        }
    }

    // Four sounds may overlap (a tap over a notification); more are dropped.
    readonly property var pool: [0, 1, 2, 3].map(() => root.playerProcess.createObject(root))

    // Previews have players of their own (a stopped one may take a moment to
    // end, so there are three). When the playing one ends by itself, the
    // page is told nothing plays any more.
    readonly property Component previewProcess: Component {
        Command {
            id: previewPlayer
            property string path: ""
            stderr: StdioCollector { id: previewErrors }
            onExited: exitCode => {
                if (previewPlayer === root.previewProc) {
                    root.previewProc = null
                    root.previewTone = ""
                }
                // A preview that played clears an old "did not play" message.
                if (exitCode === 0 && root.lastFailure.indexOf("A sound did not play") === 0)
                    root.lastFailure = ""
                if (exitCode !== 0 && exitCode !== 15) {
                    const line = String(previewErrors.text || "").trim().split("\n").pop()
                    root.lastFailure = "A sound did not play: " + (line || "exit code " + exitCode)
                }
            }
        }
    }
    readonly property var previewPlayers: [0, 1, 2].map(() => root.previewProcess.createObject(root))

    // ---------------------------------------------------------------- ringing

    // One ring at a time: the alarm, the timer or a reminder. key names it,
    // so only its owner stops it.
    property string ringKey: ""
    property string ringEvent: ""
    property string ringPath: ""
    property real ringStartedAt: 0
    // Failed plays in a row. A tone that cannot play (a deleted file, a drive not mounted) falls back to the
    // event's default ringtone; after three failures the ring stops trying instead of starting the player about
    // a thousand times in silence (R67).
    property int ringFailures: 0
    readonly property bool ringing: root.ringKey !== ""

    // Whether the tone starts again when it is over.
    property bool ringRepeats: true

    // Starts (or takes over) the ring. tone "" uses the event's own choice.
    function ring(key, eventId, tone) {
        const prefs = root.preferences || {}
        const d = Ringtones.decide(eventId, root.context({}))
        root.lastReason = d.reason
        const own = String(tone || "")
        const hasOwn = own !== "" && Ringtones.cleanTone(own) !== ""
        // An alarm with a tone of its own rings also when the others are silent.
        if (!d.play && d.reason !== "" && !(hasOwn && d.reason === "silent"))
            return false
        const path = hasOwn
            ? Ringtones.tonePath(own, prefs.soundPack, eventId, root.soundsDir)
            : d.path
        if (path === "" || root.player === "")
            return false
        root.stopRing("")
        root.ringKey = String(key)
        root.ringEvent = eventId
        root.ringPath = path
        root.ringRepeats = true
        root.ringFailures = 0
        root.ringStartedAt = root.clock()
        root.ringOnce()
        return true
    }

    // A reminder: its tone plays once, and stopRing() ends a long one. An
    // alarm or a timer that rings is loud enough for both.
    function ringForReminder() {
        if (!root.ringing && root.ring("reminder", "reminder", ""))
            root.ringRepeats = false
    }

    function stopRing(key) {
        if (key !== "" && key !== root.ringKey)
            return
        root.ringKey = ""
        root.ringGap.stop()
        if (root.ringProcess.running) {
            root.ringProcess.stopped = true
            root.ringProcess.signal(15)
        }
    }

    function ringVolume() {
        const prefs = root.preferences || {}
        const target = Ringtones.volume(prefs.soundVolume === undefined ? 70 : prefs.soundVolume)
        return root.ringEvent === "alarm"
            ? Ringtones.riseVolume(root.clock() - root.ringStartedAt, prefs.alarmRiseSeconds === undefined ? 30 : prefs.alarmRiseSeconds, target)
            : target
    }

    function ringOnce() {
        // The ring before is still ending: its end starts this one. (Quickshell would
        // keep a second start for later, and play it after Stop; R75.)
        if (!root.ringing || root.player === "" || root.ringProcess.running)
            return
        const prefs = root.preferences || {}
        const limit = Math.max(1, Number(prefs.alarmRingMinutes || 10)) * 60000
        if (root.clock() - root.ringStartedAt > limit) {
            // First quiet, then the word: whoever hears it may start the next ring.
            const key = root.ringKey
            root.stopRing("")
            root.ringTimedOut(key)
            return
        }
        const v = root.ringVolume()
        root.ringProcess.stopped = false
        root.ringProcess.command = root.commandFor(root.ringPath, v)
        root.ringProcess.running = true
    }

    // A ring nobody answered stops after alarmRingMinutes.
    signal ringTimedOut(string key)

    readonly property var ringProcess: Command {
        // Ended by stopRing(): not a failure of the ring that came after it.
        property bool stopped: false

        stderr: StdioCollector { id: ringErrors }
        onExited: exitCode => {
            if (!root.ringing)
                return
            if (exitCode === 0 && !root.ringRepeats && !root.ringProcess.stopped) {
                root.stopRing("")
                return
            }
            if (exitCode === 0 || exitCode === 15 || root.ringProcess.stopped) {
                root.ringFailures = 0
                root.ringGap.restart()
                return
            }
            root.ringFailures += 1
            const line = String(ringErrors.text || "").trim().split("\n").pop()
            root.lastFailure = "A sound did not play: " + (line || "exit code " + exitCode)
            const prefs = root.preferences || {}
            const fallback = Ringtones.tonePath("", prefs.soundPack, root.ringEvent, root.soundsDir)
            if (fallback !== "" && fallback !== root.ringPath) {
                root.ringPath = fallback
                root.ringFailures = 0
            }
            if (root.ringFailures < 3)
                root.ringGap.restart()
            else
                root.stopRing("")
        }
    }

    // A short breath between repeats.
    readonly property var ringGap: Timer {
        interval: 600
        onTriggered: root.ringOnce()
    }

    // ---------------------------------------------------------------- USB devices

    // Plugging a USB device in or out: udev tells us (no polling). Runs only
    // while sounds and at least one of the two events are on. If udevadm is
    // missing or stops, it is tried again at most three times.
    readonly property bool usbWanted: {
        const p = root.preferences
        if (!p || p.soundsEnabled === false)
            return false
        const ev = Ringtones.events(p.soundEventsJson)
        return ev["device-added"].on || ev["device-removed"].on
    }
    property int usbRestarts: 0

    // Started once the service is complete, then follows the setting.
    property bool built: false
    onUsbWantedChanged: {
        if (root.built)
            root.usbEvents.running = root.usbWanted && root.usbRestarts <= 3
    }
    Component.onCompleted: {
        root.built = true
        root.usbEvents.running = root.usbWanted
    }

    readonly property var usbEvents: Process {
        command: Ringtones.USB_EVENTS_COMMAND
        stdout: SplitParser {
            onRead: line => {
                const id = Ringtones.usbEvent(line)
                if (id !== "")
                    root.play(id)
            }
        }
        onRunningChanged: {
            if (!running && root.usbWanted && root.usbRestarts < 3)
                root.usbRetry.restart()
        }
    }

    readonly property var usbRetry: Timer {
        interval: 30000
        onTriggered: {
            root.usbRestarts++
            root.usbEvents.running = root.usbWanted
        }
    }
}
