import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import "../data/InputSettings.js" as InputSettings
import "../data/WindowModes.js" as WindowModes

// Knows when Gaming or Power saver counts for the windows (Settings >
// Windows, Automatic; R70): it looks which fullscreen apps are on a screen
// whenever Hyprland says that something changed, and gets the state of the
// battery from the shell. InputOptionsManager.qml sends `overrides`.
Item {
    id: root

    visible: false

    // The "modes" block of the stored settings (WindowModes.cleanModes).
    property var modes: ({})
    property bool ready: true

    property bool onBattery: false
    // -1 without a battery.
    property int percent: -1
    property bool saverProfile: false

    // Turned on by hand, until it is turned off or DynoShell is restarted.
    property var forced: ({})

    // [{ app, title, game }], kept only while Gaming watches for them.
    property var fullscreen: []

    readonly property var facts: ({ forced: root.forced, fullscreen: root.fullscreen, onBattery: root.onBattery, percent: root.percent, saverProfile: root.saverProfile })
    readonly property var active: WindowModes.activeModes(root.modes, root.facts)
    readonly property var overrides: WindowModes.overrides(root.modes, root.active)

    readonly property bool watching: root.ready && WindowModes.shown(root.modes, "gaming").auto

    // Why a mode is on, or "".
    function reason(id) {
        return WindowModes.reason(root.modes, id, root.facts)
    }

    function force(id, on) {
        const next = Object.assign({}, root.forced)

        next[id] = on
        root.forced = next
    }

    // For shortcuts. A mode that is on by itself stays on while its reason lasts.
    function toggle(id) {
        root.force(id, root.forced[id] !== true)
    }

    onWatchingChanged: root.look()
    Component.onCompleted: root.look()

    function look() {
        if (!root.watching) {
            root.fullscreen = []
            return
        }

        if (query.running)
            again.restart()
        else
            query.running = true
    }

    readonly property var events: ["fullscreen", "closewindow", "workspacev2", "focusedmonv2", "moveworkspacev2", "movewindowv2", "activespecialv2", "monitorremovedv2", "configreloaded"]

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (root.watching && root.events.indexOf(event.name) >= 0)
                again.restart()
        }
    }

    // Events come in bursts; the last one counts.
    Timer {
        id: again

        interval: 150
        onTriggered: root.look()
    }

    Command {
        id: query

        command: ["sh", "-c", "hyprctl -j clients; echo \"$1\"; hyprctl -j monitors", "dynoshell-modes", InputSettings.PART_MARK]

        stdout: StdioCollector {
            id: answer
        }

        onExited: (exitCode, exitStatus) => {
            // Without an answer nothing is known, and nothing changes.
            if (exitCode !== 0 || !root.watching)
                return

            const parts = answer.text.split(InputSettings.PART_MARK)
            const next = WindowModes.fullscreenApps(parts[0] || "", parts[1] || "")

            if (JSON.stringify(next) !== JSON.stringify(root.fullscreen))
                root.fullscreen = next
        }
    }
}
