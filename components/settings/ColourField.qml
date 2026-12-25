import QtQuick

// A colour field: colourfulness from left to right, brightness from bottom to
// top, and a hue bar under it. A drag or click gives "#RRGGBB".
Item {
    id: root

    required property var settings
    required property string colour

    signal colourEdited(string nextColour)

    readonly property var colors: root.settings.popupColors.common

    // Grey and black have no hue of their own: the last one is kept, so the
    // handles do not jump while dragging through them.
    property real hue: 0
    readonly property color now: root.colour
    readonly property real saturation: now.hsvSaturation
    readonly property real brightness: now.hsvValue

    function readHue() {
        if (root.now.hsvHue >= 0 && root.saturation > 0.01 && root.brightness > 0.01
                && String(Qt.hsva(root.hue, root.saturation, root.brightness, 1)).toUpperCase() !== root.colour.toUpperCase())
            root.hue = root.now.hsvHue
    }

    onNowChanged: root.readHue()
    Component.onCompleted: root.readHue()

    function send(h, s, v) {
        const next = String(Qt.hsva(h, s, v, 1)).toUpperCase()

        if (next !== root.colour.toUpperCase())
            root.colourEdited(next)
    }

    width: parent ? parent.width : 360
    implicitHeight: field.height + 12 + bar.height
    height: implicitHeight

    component Handle: Rectangle {
        width: 16
        height: 16
        radius: 8
        color: "transparent"
        border.width: 2
        border.color: "white"

        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            radius: 9
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.45)
        }
    }

    Item {
        id: field

        width: parent.width
        height: 130

        Rectangle {
            anchors.fill: parent
            radius: 12
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "white" }
                GradientStop { position: 1; color: Qt.hsva(root.hue, 1, 1, 1) }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 12
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: "black" }
            }
        }

        Handle {
            x: root.saturation * field.width - 8
            y: (1 - root.brightness) * field.height - 8
        }

        MouseArea {
            id: fieldArea

            anchors.fill: parent
            preventStealing: true
            cursorShape: Qt.CrossCursor

            function pick(mouse) {
                root.send(root.hue, Math.max(0, Math.min(1, mouse.x / width)), 1 - Math.max(0, Math.min(1, mouse.y / height)))
            }

            onPressed: mouse => pick(mouse)
            onPositionChanged: mouse => pick(mouse)
        }
    }

    Rectangle {
        id: bar

        anchors.top: field.bottom
        anchors.topMargin: 12
        width: parent.width
        height: 14
        radius: 7
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#FF0000" }
            GradientStop { position: 1 / 6; color: "#FFFF00" }
            GradientStop { position: 2 / 6; color: "#00FF00" }
            GradientStop { position: 3 / 6; color: "#00FFFF" }
            GradientStop { position: 4 / 6; color: "#0000FF" }
            GradientStop { position: 5 / 6; color: "#FF00FF" }
            GradientStop { position: 1; color: "#FF0000" }
        }

        Handle {
            x: root.hue * bar.width - 8
            y: -1
        }

        MouseArea {
            id: barArea

            anchors.fill: parent
            anchors.margins: -5
            preventStealing: true
            cursorShape: Qt.PointingHandCursor

            function pick(mouse) {
                root.hue = Math.max(0, Math.min(0.999, (mouse.x - 5) / bar.width))
                // A grey gets some colour, or the bar would seem to do nothing.
                root.send(root.hue, root.saturation > 0.05 ? root.saturation : 0.6, root.brightness > 0.05 ? root.brightness : 0.8)
            }

            onPressed: mouse => pick(mouse)
            onPositionChanged: mouse => pick(mouse)
        }
    }
}
