import QtQuick

Item {
    id: root

    required property var settings
    required property string title
    required property bool value

    property string description: ""

    // Optional Settings icon name, shown in a tile before the title.
    property string icon: ""

    signal valueEdited(bool nextValue)

    width: parent ? parent.width : 360

    // Grows with a long description; a toggle without one stays compact.
    implicitHeight: Math.max(48, textColumn.implicitHeight + 16)
    height: implicitHeight

    opacity: enabled ? 1 : 0.45

    SettingsRowIcon {
        id: iconTile

        settings: root.settings
        icon: root.icon

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
    }

    Column {
        id: textColumn

        anchors.left: iconTile.visible ? iconTile.right : parent.left
        anchors.leftMargin: iconTile.visible ? 12 : 0
        anchors.right: switchTrack.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter

        spacing: 4

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.title
            wrapMode: Text.WordWrap

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(12)
            font.weight: Font.Medium
        }

        SettingsHint {
            settings: root.settings
            size: 10
            text: root.description
            visible: root.description !== ""
        }
    }

    Rectangle {
        id: switchTrack

        width: 44
        height: 26

        radius: 13

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        color:
            root.value
            ? root.settings.popupColors.common.accent
            : root.settings.popupColors.common.surfaceContainerHigh

        Rectangle {

            width: 18
            height: 18

            radius: 9

            // The same air at the ends as above and below the knob.
            readonly property real air: (switchTrack.height - height) / 2

            x: root.value ? switchTrack.width - width - air : air
            y: air

            color: "#FFFFFF"

            Behavior on x {
                enabled: root.settings.motion.global.motionEnabled
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }
        }

        KeyFocus {
            settings: root.settings
            role: Accessible.CheckBox
            rising: true
            words: root.title
            Accessible.checked: root.value
            onActivated: root.valueEdited(!root.value)
            onStepped: by => {
                if (root.value !== (by > 0))
                    root.valueEdited(by > 0)
            }
        }

        Behavior on color {
            enabled: root.settings.motion.global.motionEnabled
            ColorAnimation { duration: 160 }
        }
    }

    MouseArea {
        anchors.fill: parent

        cursorShape: Qt.PointingHandCursor

        onClicked: root.valueEdited(!root.value)
    }
}