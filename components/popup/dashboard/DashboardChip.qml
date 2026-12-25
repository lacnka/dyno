import QtQuick
import "../../theme"

// One hardware line of the dashboard: a caption, a value and a small graphic
// on the right (declared inside the chip). The card is tinted with `tint`.
SmoothRectangle {
    id: root

    required property var settings

    smoothness: settings.cornerSmoothness

    property string label: ""
    property string value: "--"
    property color tint: settings.islandColors.common.secondaryText

    default property alias graphic: graphicSlot.data
    property real graphicWidth: 0

    color: Qt.tint(settings.islandColors.common.surfaceContainerHigh,
                   Qt.rgba(root.tint.r, root.tint.g, root.tint.b, settings.isDarkAppearance ? 0.10 : 0.08))

    Column {
        anchors.left: parent.left
        anchors.right: graphicSlot.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 12
        anchors.rightMargin: 8

        spacing: 3

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.label
            color: root.settings.islandColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupLabelFontSize
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.value
            color: root.settings.islandColors.common.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupValueFontSize
            font.weight: Font.Medium
            maximumLineCount: 1
            elide: Text.ElideRight
        }
    }

    Item {
        id: graphicSlot

        anchors.right: parent.right
        anchors.rightMargin: root.graphicWidth > 0 ? 12 : 0
        anchors.verticalCenter: parent.verticalCenter

        width: root.graphicWidth
        height: parent.height - 16
    }
}
