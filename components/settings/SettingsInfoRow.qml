import QtQuick
import "../layout"

// A read-only line: a label on the left and its value on the right
// ("Kernel   6.12.1"). The value wraps when it is long.
Item {
    id: root

    required property var settings
    required property string label

    property string value: ""

    // Optional Settings icon name, shown small before the label.
    property string icon: ""

    width: parent ? parent.width : 360
    implicitHeight: Math.max(labelText.implicitHeight, valueText.implicitHeight) + 16
    height: implicitHeight

    AdaptiveIcon {
        id: labelIcon

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        width: 15
        height: 15
        visible: root.icon !== ""

        settings: root.settings
        source: visible ? root.settings.settingsIconSource(root.icon) : ""
        tintColor: root.settings.popupColors.common.secondaryText
    }

    Text {
        id: labelText

        anchors.left: labelIcon.visible ? labelIcon.right : parent.left
        anchors.leftMargin: labelIcon.visible ? 10 : 0
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(170, parent.width * 0.4) - (labelIcon.visible ? labelIcon.width + 10 : 0)

        textFormat: Text.PlainText
        text: root.label
        elide: Text.ElideRight

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
    }

    Text {
        id: valueText

        anchors.left: labelText.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        textFormat: Text.PlainText
        text: root.value !== "" ? root.value : "Unavailable"
        wrapMode: Text.Wrap

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: Font.Medium
    }
}
