import QtQuick
import Quickshell.Hyprland

// While a popup is open, DynoShell takes over pointer and keyboard input
// (hyprland_focus_grab_v1): applications get neither clicks nor keys, and the
// first click anywhere outside DynoShell's windows ends the grab, gives input
// back to the application that was active and asks the shell to close its
// popups. Hyprland consumes that click (the application never sees it).
QtObject {
    id: root

    // The windows that keep receiving input (the panel and the overlays).
    property var windows: []

    // True while any popup is open.
    property bool wanted: false

    // True while the panel takes the keyboard exclusively (a popup with a
    // text field). Hyprland ends every focus grab when a layer surface turns
    // exclusive keyboard on (LayerSurface.cpp, onCommit: setGrab(nullptr)), so
    // the clear that follows is DynoShell's own doing, not a click outside:
    // the grab is set up again instead of closing the popup.
    property bool exclusiveKeyboard: false

    // The compositor ended the grab (a click or touch outside).
    signal dismissed()

    // The next clear is expected (the keyboard just turned exclusive).
    property bool ownClearExpected: false
    // Off for one event-loop turn while the grab is set up again.
    property bool rearming: false

    onExclusiveKeyboardChanged: {
        if (exclusiveKeyboard) {
            ownClearExpected = true
            expectedClearWindow.restart()
        }
    }

    // The switch reaches Hyprland with the panel's next frame; a clear later
    // than this is a real click outside.
    property Timer expectedClearWindow: Timer {
        interval: 1000
        onTriggered: root.ownClearExpected = false
    }

    property var grab: HyprlandFocusGrab {
        windows: root.windows
        active: root.wanted && !root.rearming

        onCleared: {
            // A clear that arrives after the popups closed themselves is ours.
            if (!root.wanted)
                return

            if (root.ownClearExpected) {
                root.ownClearExpected = false
                root.rearming = true
                Qt.callLater(() => root.rearming = false)
                return
            }

            root.dismissed()
        }
    }
}
