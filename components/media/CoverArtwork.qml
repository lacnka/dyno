import QtQuick
import QtQuick.Effects
import "../theme"

// Cover image with rounded corners: a circle (`radiusRatio` 0.5) or a rounded
// square (smaller ratio). Shows a note glyph on a soft plate while no image is
// available (no cover, still loading, load error).
Item {
    id: root

    required property var settings

    property url source: ""
    property real diameter: 32
    // The size the image is decoded for. A cover whose diameter animates
    // (the island on hover) passes its largest size here, so the image is
    // decoded once and not again on every animation frame (R53).
    property real decodeDiameter: diameter

    // Corner radius as a share of the side: 0.5 is a circle.
    property real radiusRatio: 0.5
    readonly property real cornerRadius: diameter * Math.max(0, Math.min(0.5, radiusRatio))

    // The corners of Settings > Island > Shape, for a rounded square.
    property real smoothness: 0

    // Fallback colours; the parent passes the colours of its own surface.
    property color glyphColor: settings.idleColors.clockColor
    property color discColor: Qt.rgba(glyphColor.r, glyphColor.g, glyphColor.b, 0.18)

    // Optional thin ring (e.g. the artwork accent).
    property color ringColor: "transparent"
    property real ringWidth: 0

    implicitWidth: diameter
    implicitHeight: diameter
    width: diameter
    height: diameter

    readonly property bool ready: artSource.status === Image.Ready

    Image {
        id: artSource

        width: root.diameter
        height: root.diameter

        visible: false

        source: root.source
        sourceSize: Qt.size(Math.ceil(root.decodeDiameter) * 2, Math.ceil(root.decodeDiameter) * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Item {
        id: circleMask

        width: root.diameter
        height: root.diameter

        visible: false
        layer.enabled: true
        layer.smooth: true

        SmoothRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            smoothness: root.smoothness
        }
    }

    SmoothRectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        smoothness: root.smoothness

        visible: !root.ready
        color: root.discColor

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent

            text: "♪"
            color: root.glyphColor
            font.pixelSize: root.diameter * 0.5
        }
    }

    MultiEffect {
        anchors.fill: parent

        visible: root.ready

        source: artSource

        maskEnabled: true
        // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        maskSource: circleMask
    }

    SmoothRectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        smoothness: root.smoothness

        visible: root.ringWidth > 0

        color: "transparent"
        border.width: root.ringWidth
        border.color: root.ringColor
    }
}
