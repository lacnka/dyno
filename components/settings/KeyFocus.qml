import QtQuick

// Puts a control in reach of the keyboard (R75): Tab stops here, Space or Enter
// presses it, the arrows step it, and a ring shows where the keyboard is. It
// lies over the part of the control that the ring belongs around; the pointer
// passes through. The Settings window scrolls it into view.
Rectangle {
    id: root

    required property var settings
    // For screen readers.
    property string words: ""
    property int role: Accessible.Button

    // Not `pressed`/`moved`: controls have signals of those names.
    signal activated()
    signal stepped(int by)

    // Up and right are more (a value), not the one before (a list).
    property bool rising: false

    // The Settings window looks for this.
    readonly property bool isKeyFocus: true

    // How far the ring stands off, and the corners of what it goes around.
    property real gap: 3
    property real corner: parent ? parent.radius || 0 : 0

    anchors.fill: parent
    anchors.margins: -root.gap
    radius: root.corner + root.gap

    color: "transparent"
    border.width: root.activeFocus ? 2 : 0
    border.color: root.settings.popupColors.common.text

    activeFocusOnTab: root.enabled

    Accessible.role: root.role
    Accessible.name: root.words
    Accessible.onPressAction: root.activated()

    Keys.onPressed: event => {
        const plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))

        if (!plain)
            return
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            root.activated()
        else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right)
            root.stepped(event.key === Qt.Key_Left ? -1 : 1)
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down)
            root.stepped((event.key === Qt.Key_Up) === root.rising ? 1 : -1)
        else
            return
        event.accepted = true
    }
}
