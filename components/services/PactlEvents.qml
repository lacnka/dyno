import QtQuick
import Quickshell.Io
import "../data/SystemLevels.js" as SystemLevels

// The sound server's events, from `pactl subscribe` (R75: three services had
// a copy of this). Whoever uses it reads again when a line matters to it.
//
// A pactl that stops is started again after 1, 2 and 4 seconds. After
// `maxFailures` quick ends in a row it is left alone (`abandoned`), so a
// missing or broken pactl cannot spin; `retry()` gives it a fresh chance.
QtObject {
    id: root

    property bool wanted: false

    // Tests shorten the restart delay.
    property real backoffScale: 1.0

    property bool live: false
    property int failures: 0
    readonly property int maxFailures: 4
    readonly property bool abandoned: failures >= maxFailures
    property double startedAt: 0

    signal line(string text)
    signal started()
    signal gaveUp()

    function retry() {
        root.failures = 0
    }

    // `exited` and `running` can both report the end; the first one counts.
    function stopped() {
        if (!root.live)
            return

        root.live = false

        if (!root.wanted)
            return

        if (Date.now() - root.startedAt > 60000)
            root.failures = 0
        else
            root.failures += 1

        if (root.abandoned) {
            root.gaveUp()
            return
        }

        root.pause.interval = Math.max(1, Math.round(SystemLevels.restartDelay(root.failures - 1) * root.backoffScale))
        root.pause.start()
    }

    onWantedChanged: {
        if (!root.wanted)
            root.pause.stop()
        else
            root.retry()
    }

    readonly property var pause: Timer {
        repeat: false
    }

    readonly property var program: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: SystemLevels.PACTL_SUBSCRIBE_COMMAND
        running: root.wanted && !root.abandoned && !root.pause.running

        stdout: SplitParser {
            onRead: data => root.line(data)
        }

        onRunningChanged: {
            if (running) {
                root.live = true
                root.startedAt = Date.now()
                root.started()
            } else {
                root.stopped()
            }
        }

        onExited: root.stopped()
    }
}
