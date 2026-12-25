import QtQuick
import QtQuick.Effects
import "../data/LockScreen.js" as LockScreen

// Round user picture: ~/.face when it exists and loads, otherwise the
// initials of the name on a soft disc.
Item {
    id: root

    property url source: ""
    property string name: ""
    property real diameter: 72
    property string fontFamily: "sans-serif"

    width: diameter
    height: diameter

    readonly property bool ready: picture.status === Image.Ready

    Image {
        id: picture

        width: root.diameter
        height: root.diameter

        visible: false

        source: root.source
        sourceSize: Qt.size(root.diameter * 2, root.diameter * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }

    Item {
        id: roundMask

        width: root.diameter
        height: root.diameter

        visible: false
        layer.enabled: true
        layer.smooth: true

        Rectangle {
            anchors.fill: parent
            radius: width / 2
        }
    }

    Rectangle {
        anchors.fill: parent

        radius: width / 2
        visible: !root.ready

        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.42) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.22) }
        }

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent

            text: LockScreen.initials(root.name)
            color: "white"

            font.family: root.fontFamily
            font.pixelSize: root.diameter * 0.38
            font.weight: Font.DemiBold
        }
    }

    MultiEffect {
        anchors.fill: parent

        visible: root.ready

        source: picture
        maskEnabled: true
        // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        maskSource: roundMask
    }

    Rectangle {
        anchors.fill: parent

        radius: width / 2
        color: "transparent"

        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.25)
    }
}
