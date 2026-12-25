import QtQuick
import "../layout"

// A heading that starts a group of settings on a page. `icon` (optional, a
// Settings icon name) shows a small accent icon before the words.
Item {
    id: root

    required property var settings
    required property string heading

    property string description: ""
    property string icon: ""

    width: parent ? parent.width : 360
    implicitHeight: label.y + label.implicitHeight
        + (note.visible ? note.implicitHeight + 4 : 0)
        + 2
    height: implicitHeight

    AdaptiveIcon {
        id: headingIcon

        x: 0
        width: 15
        height: 15
        anchors.verticalCenter: label.verticalCenter

        visible: root.icon !== ""

        settings: root.settings
        source: visible ? root.settings.settingsIconSource(root.icon) : ""
        tintColor: root.settings.popupColors.common.accent
    }

    Text {
        id: label

        y: 12
        x: headingIcon.visible ? headingIcon.width + 8 : 0
        width: parent.width - x

        textFormat: Text.PlainText
        text: root.heading

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(13)
        font.weight: Font.Bold
        elide: Text.ElideRight
    }

    SettingsHint {
        settings: root.settings
        size: 10
        id: note
        y: label.y + label.implicitHeight + 4
        visible: root.description !== ""
        text: root.description
    }
}
