import QtQuick
import QtQuick.Shapes
import "../../theme"

// Compact ring gauge card: arc + centred percentage + caption + detail line.
// Colours come from the popup palette so it follows dark/light mode.
SmoothRectangle {
    id: root

    required property var settings

    smoothness: settings.cornerSmoothness

    property string label: ""
    property string detail: ""
    property real percent: 0
    property bool available: true

    // Percent at which the arc switches to the warning / error colour.
    property real warnAt: 75
    property real criticalAt: 90

    // Battery reads the other way round: low is bad.
    property bool lowIsBad: false

    // The metric's own colour (DashboardModel.seriesColor). The arc takes it
    // while the value is fine and the status colour once it is not; the card
    // and the ring's track are tinted with it.
    property color seriesColor: settings.dashboardAccent

    readonly property real clamped: Math.max(0, Math.min(100, percent))

    readonly property color arcColor: {
        const c = root.settings.islandColors.common
        if (!available)
            return c.secondaryText
        const bad = lowIsBad ? 100 - clamped : clamped
        if (bad >= criticalAt)
            return c.error
        if (bad >= warnAt)
            return c.warning
        return root.seriesColor
    }

    readonly property color tint: Qt.rgba(root.seriesColor.r, root.seriesColor.g, root.seriesColor.b, 1)

    // Grows with the card, between 58 and 76 px.
    readonly property real ringSize: Math.max(58, Math.min(76, height - 62))

    readonly property real ringWidth: 8

    color: Qt.tint(settings.islandColors.common.surfaceContainerHigh,
                   Qt.rgba(root.tint.r, root.tint.g, root.tint.b, settings.isDarkAppearance ? 0.12 : 0.10))

    Item {
        id: ring

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.max(12, (root.height - root.ringSize - 40) / 2)

        width: root.ringSize
        height: root.ringSize

        Shape {
            anchors.fill: parent

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(root.arcColor.r, root.arcColor.g, root.arcColor.b, 0.18)
                strokeWidth: root.ringWidth
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: root.ringSize / 2
                    centerY: root.ringSize / 2
                    radiusX: (root.ringSize - root.ringWidth) / 2
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: 360
                }
            }

            ShapePath {
                fillColor: "transparent"
                strokeColor: root.arcColor
                strokeWidth: root.ringWidth
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: root.ringSize / 2
                    centerY: root.ringSize / 2
                    radiusX: (root.ringSize - root.ringWidth) / 2
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: root.available ? Math.max(0.1, 3.6 * root.clamped) : 0

                    Behavior on sweepAngle {
                        NumberAnimation {
                            duration: root.settings.motion.global.motionEnabled ? 450 : 0
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent

            text: root.available ? Math.round(root.clamped) + "%" : "--"

            color: root.settings.islandColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: Math.round(root.ringSize * 0.23)
            font.weight: Font.DemiBold
        }
    }

    Text {
        textFormat: Text.PlainText
        id: caption

        anchors.top: ring.bottom
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter

        width: parent.width - 12

        text: root.label

        horizontalAlignment: Text.AlignHCenter
        leftPadding: 12

        color: root.settings.islandColors.common.text

        // The metric's colour, as a dot before its name.
        Rectangle {
            x: (caption.width - caption.contentWidth - caption.leftPadding) / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 7
            height: 7
            radius: 3.5
            color: root.arcColor
        }

        font.family: root.settings.fontFamily
        font.pixelSize: 11
        font.weight: Font.Medium

        elide: Text.ElideRight
    }

    Text {
        textFormat: Text.PlainText
        anchors.top: caption.bottom
        anchors.topMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter

        width: parent.width - 12

        text: root.detail

        horizontalAlignment: Text.AlignHCenter

        color: root.settings.islandColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11

        elide: Text.ElideRight
    }
}
