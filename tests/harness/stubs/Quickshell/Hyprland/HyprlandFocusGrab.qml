import QtQuick

// Test stand-in for the Quickshell type. `grabbed` is what the compositor
// would hold: it turns on when `active` turns on and off when it is cleared.
// compositorClear() mimics a click outside: the real C++ object sets its own
// `active` to false without touching the QML binding, so neither does this.
QtObject {
    id: root

    property bool active: false
    property var windows: []

    property bool grabbed: false
    property int activations: 0

    signal cleared()

    onActiveChanged: {
        if (active) {
            if (!grabbed)
                activations++
            grabbed = true
        } else {
            grabbed = false
        }
    }

    // A clear that is already in flight when the shell releases the grab.
    function lateClear() {
        cleared()
    }

    // In the shell start test (shell_runner.py), Hyprland's rule: a layer
    // surface that turns exclusive keyboard on ends every grab.
    Component.onCompleted: {
        if (typeof HarnessCompositor !== "undefined")
            HarnessCompositor.exclusiveKeyboardTaken.connect(root.compositorClear)
    }

    Component.onDestruction: {
        if (typeof HarnessCompositor !== "undefined")
            HarnessCompositor.exclusiveKeyboardTaken.disconnect(root.compositorClear)
    }

    function compositorClear() {
        if (!grabbed)
            return

        grabbed = false
        cleared()
    }
}
