import QtQuick
import Quickshell
import Quickshell.Wayland

// Shows "Keep this?" over everything, in the middle of the screen (1.4.0). It
// takes no keys: the person tries them while it waits.
PanelWindow {
    id: root

    objectName: "hyprlandQuestion"

    required property var settings
    // HyprlandConfigManager.
    required property var manager
    property var bindings: ({})

    visible: root.manager.asking

    implicitWidth: question.width + 120
    implicitHeight: question.height + 120

    color: "transparent"
    surfaceFormat.opaque: false
    exclusionMode: ExclusionMode.Ignore

    // Only the box itself takes clicks, not the room for its shadow.
    mask: Region { item: question }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dynoshell-question"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    HyprlandQuestion {
        id: question

        anchors.centerIn: parent
        settings: root.settings
        manager: root.manager
        bindings: root.bindings
    }
}
