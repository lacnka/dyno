import QtQuick

// The switch of a SettingsToggle on its own, for the head of a row that has
// more to it, such as a window rule (R70).
Rectangle {
    id: root

    required property var settings
    // What it switches, for screen readers.
    required property string words
    required property bool value

    signal valueEdited(bool nextValue)

    readonly property var colors: root.settings.popupColors.common

    width: 40
    height: 24
    radius: height / 2
    color: root.value ? root.colors.accent : root.colors.surfaceContainerHigh
    border.width: root.activeFocus ? 2 : 0
    border.color: root.colors.text

    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.words
    Accessible.checked: root.value
    Accessible.onPressAction: root.valueEdited(!root.value)

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.valueEdited(!root.value)
            event.accepted = true
        }
    }

    Rectangle {
        readonly property real air: (root.height - height) / 2

        width: 16
        height: 16
        radius: 8
        x: root.value ? root.width - width - air : air
        y: air
        color: "#FFFFFF"

        Behavior on x {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }
    }

    Behavior on color {
        enabled: root.settings.motion.global.motionEnabled
        ColorAnimation { duration: 160 }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.valueEdited(!root.value)
    }
}
