import QtQuick
import Quickshell
import "../data/HyprEval.js" as HyprEval
import "../data/WindowActions.js" as WindowActions
import "../data/WindowMemory.js" as WindowMemory
import Quickshell.Io

// Opens one of DynoShell's own windows where it was the last time, in the
// shape it had (R71: the Settings window). Hyprland gets a rule for the window
// before it is shown; while it is open its place is read when it changes, and
// once more before it goes. The rules are in WindowMemory.js.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // WindowManager.
    required property var manager
    // The window's title: how Hyprland tells it from the others.
    required property string title
    // Whether it should be open, and the text that was kept.
    property bool open: false
    property string stored: ""
    // The screen it opens on.
    property var screen: null

    property size normal: Qt.size(920, 660)
    property size smallest: Qt.size(640, 420)

    // The window is there: bind its `visible` to this.
    property bool shown: false

    signal storeRequested(string text)

    // What Hyprland says about the window (null until read).
    readonly property var client: root.shown
        ? root.manager.windows.filter(w => w.app === "org.quickshell" && w.title === root.title)[0] || null
        : null
    readonly property string address: root.client ? root.client.address : ""
    readonly property string state: root.client ? root.client.state : "floating"
    readonly property bool minimised: root.client !== null && root.client.workspace.name === WindowActions.HIDDEN

    onOpenChanged: root.open ? root.show() : root.hide()

    // Open: again where it was. Already open: here, in front, with the focus.
    function show() {
        patience.stop()

        if (root.shown) {
            root.front()
            return
        }

        const screen = root.screen || { width: 1920, height: 1080 }

        rule.command = HyprEval.command(WindowMemory.ruleLua(root.title, WindowMemory.parse(root.stored),
            { width: screen.width, height: screen.height }, root.normal, root.smallest))
        rule.running = true
        // Without an answer from Hyprland it opens anyway.
        fallback.restart()
    }

    function front() {
        if (root.address !== "")
            root.manager.run(root.address, "restore")
    }

    // Its place once more, then it goes; at the latest after a moment.
    function hide() {
        fallback.stop()

        if (!root.shown)
            return

        patience.restart()
        root.manager.refresh()
    }

    function gone() {
        patience.stop()
        root.shown = false
    }

    // The window's size or the pointer changed: Hyprland has no event for the
    // end of a drag.
    function look() {
        if (root.shown)
            soon.restart()
    }

    Command {
        id: rule

        onExited: (exitCode, exitStatus) => {
            if (root.open)
                root.shown = true
            fallback.stop()
        }
    }

    Timer {
        id: fallback

        // hyprctl itself gives up after five seconds.
        interval: 6000
        onTriggered: root.shown = root.open
    }

    Timer {
        id: patience

        interval: 150
        onTriggered: root.gone()
    }

    Timer {
        id: soon

        interval: 250
        onTriggered: root.manager.refresh()
    }

    Connections {
        target: root.manager

        function onRefreshed() {
            if (root.client && !root.minimised) {
                const text = WindowMemory.remember(WindowMemory.parse(root.stored), root.client, Quickshell.screens)

                if (text !== root.stored)
                    root.storeRequested(text)
            }

            if (!root.open && root.shown)
                root.gone()
        }
    }
}
