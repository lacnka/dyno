import QtQuick
import "../layout"

// A small rounded chip that can be selected: the level and form switches of
// the keyboard picture, the layout chips and the special-character groups.
Rectangle {
    id: root

    required property var settings
    required property string label

    property bool selected: false
    // Optional Settings icon name before the label.
    property string icon: ""
    // What it does, for screen readers.
    property string hint: ""

    signal clicked()

    readonly property var colors: settings.popupColors.common

    implicitWidth: content.implicitWidth + 20
    implicitHeight: 26
    width: implicitWidth
    height: implicitHeight
    radius: height / 2

    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: enabled

    color: root.selected
        ? root.colors.accentContainer
        : area.pressed ? root.colors.pressed
        : area.containsMouse || root.activeFocus ? root.colors.hover
        : root.colors.surfaceContainerHigh

    border.width: root.selected ? 1 : 0
    border.color: root.colors.accent

    Behavior on color {
        enabled: root.settings.motion.global.motionEnabled
        ColorAnimation { duration: 140 }
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.description: root.hint
    Accessible.checked: root.selected

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.clicked()
            event.accepted = true
        }
    }

    Row {
        id: content

        anchors.centerIn: parent
        spacing: 6

        AdaptiveIcon {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter

            width: 13
            height: 13

            settings: root.settings
            source: root.icon !== "" ? root.settings.settingsIconSource(root.icon) : ""
            tintColor: root.selected ? root.colors.textOnAccentContainer : root.colors.secondaryText
            tintEnabled: true
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.label

            color: root.selected ? root.colors.textOnAccentContainer : root.colors.text

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.selected ? Font.DemiBold : Font.Normal
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: root.clicked()
    }
}
