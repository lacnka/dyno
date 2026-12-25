import QtQuick

// The picture at the top of the Title bar tab (R71): the window in use and one
// behind it, with their title bars as the plugin draws them, in real size.
Rectangle {
    id: root

    required property var settings
    // TitleBars.values.
    required property var values

    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true
    readonly property var colors: root.settings.popupColors.common

    width: parent ? parent.width : 400
    height: 200
    radius: 18
    clip: true

    // The shared backdrop paints the face; the border stays on top.
    color: "transparent"
    border.width: 1
    border.color: root.colors.outlineVariant

    StageBackdrop {
        z: -1
        anchors.fill: parent
        settings: root.settings
        radius: root.radius
    }

    component Sample: Rectangle {
        id: sample

        property bool active: false
        property string words: ""

        readonly property var v: root.values
        readonly property bool black: v.look === "black"
        readonly property bool glass: v.look === "glass"
        readonly property color ink: black ? root.settings.idleColors.clockColor : root.colors.text

        radius: 12
        color: root.colors.surface
        border.width: 1
        border.color: root.colors.outlineVariant
        clip: true

        Rectangle {
            id: bar

            readonly property color solid: sample.black ? root.settings.idleColors.surfaceColor : sample.active ? root.colors.surfaceContainer : root.colors.surface

            x: 1
            y: 1
            width: parent.width - 2
            height: sample.v.height
            topLeftRadius: sample.radius - 1
            topRightRadius: sample.radius - 1
            color: Qt.rgba(solid.r, solid.g, solid.b, sample.glass ? (sample.active ? 0.6 : 0.45) : 1)

            Rectangle {
                visible: sample.v.line
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: sample.ink
                opacity: 0.12
            }

            TrafficLights {
                id: lights

                x: sample.v.side === "right" ? parent.width - width - x0 : x0
                readonly property real x0: Math.round((sample.v.height - sample.v.button) / 2)
                anchors.verticalCenter: parent.verticalCenter
                button: sample.v.button
                gap: sample.v.gap
                active: sample.active
                greyIdle: sample.v.grey
                usable: false
            }

            Text {
                visible: sample.v.title
                readonly property real room: lights.width + lights.x0 * 2

                x: sample.v.align === "center" ? (parent.width - width) / 2 : sample.v.align === "left" ? (sample.v.side === "left" ? room : 14) : parent.width - width - (sample.v.side === "right" ? room : 14)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - room * (sample.v.align === "center" ? 2 : 1) - 14)
                textFormat: Text.PlainText
                elide: Text.ElideRight
                text: sample.words
                color: sample.ink
                opacity: sample.active ? 1 : 0.6
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(sample.v.size)
                font.weight: Number(sample.v.weight)
            }
        }
    }

    Sample {
        x: parent.width * 0.46
        y: 26
        width: parent.width * 0.46
        height: 130
        words: "Files"
    }

    Sample {
        x: parent.width * 0.08
        y: 56
        width: parent.width * 0.52
        height: 124
        active: true
        words: "Notes"
    }
}
