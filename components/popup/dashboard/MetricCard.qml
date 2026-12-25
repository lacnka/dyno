import QtQuick
import "../../theme"

// Live metric card: caption, large value, secondary line and a sparkline in
// the room that is left under the text.
SmoothRectangle {
    id: root

    required property var settings

    smoothness: settings.cornerSmoothness

    property string label: ""
    property string value: "--"
    property string detail: ""

    property var history: []
    property var history2: []

    property real maxValue: 100
    property real floor: 1

    property color accentColor: settings.dashboardAccent
    property color accent2Color: settings.islandColors.common.secondaryText

    // Colour dots before the value and the detail line say which line is
    // which (the detail line is the second series, when there is one).
    property bool legendDots: false

    color: Qt.tint(settings.islandColors.common.surfaceContainerHigh,
                   Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, settings.isDarkAppearance ? 0.12 : 0.10))
    clip: true
    antialiasing: true

    // Under the text, never behind it: the chart is scaled to its peak, so
    // its line would cross the last line of text again and again.
    readonly property real chartHeight: Math.max(0, height - textBlock.y - textBlock.height - 3)
    readonly property alias textItem: textBlock
    readonly property alias chartItem: chart

    Sparkline {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        height: root.chartHeight
        bottomRadius: root.corners.lower
        cornerPower: root.power

        values: root.history2
        maxValue: root.maxValue
        floor: root.floor
        lineColor: root.accent2Color
        fillColor: Qt.rgba(root.accent2Color.r, root.accent2Color.g, root.accent2Color.b, 0.22)
        visible: root.history2.length > 1
    }

    Sparkline {
        id: chart

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        height: root.chartHeight
        bottomRadius: root.corners.lower
        cornerPower: root.power

        values: root.history
        maxValue: root.maxValue
        floor: root.floor
        lineColor: root.accentColor
        fillColor: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.38)
    }

    Column {
        id: textBlock

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.topMargin: 9

        spacing: 1

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.label

            color: root.settings.islandColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupLabelFontSize

            elide: Text.ElideRight
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.value
            leftPadding: root.legendDots ? 13 : 0

            color: root.settings.islandColors.common.text

            Rectangle {
                visible: root.legendDots
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 4
                color: root.accentColor
            }

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupValueFontSize + 6
            font.weight: Font.DemiBold

            elide: Text.ElideRight
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.detail
            leftPadding: root.legendDots ? 13 : 0

            color: root.settings.islandColors.common.secondaryText

            Rectangle {
                visible: root.legendDots
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 4
                color: root.accent2Color
            }

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dashboardPopupLabelFontSize

            elide: Text.ElideRight
        }
    }
}
