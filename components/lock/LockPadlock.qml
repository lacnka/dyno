import QtQuick

// Padlock drawn from two shapes so its shackle can move: a rounded body and a
// U-shaped shackle above it. `closed` is 1 when the shackle is shut and 0 when
// it is lifted open; values a little past 0 or 1 come from springy motion.
Item {
    id: root

    property real size: 16
    property real closed: 1
    property color color: "white"
    property color holeColor: "black"

    implicitWidth: size
    implicitHeight: size

    // Open lift as a share of the size.
    readonly property real lift: (1 - closed) * size * 0.3

    readonly property real bodyWidth: size * 0.78
    readonly property real bodyHeight: size * 0.56
    readonly property real shackleWidth: size * 0.52
    readonly property real stroke: Math.max(1.5, size * 0.13)

    // Shackle first: the body covers its legs.
    Item {
        id: shackle

        width: root.shackleWidth
        height: root.size * 0.62

        x: (root.width - width) / 2
        y: root.height - root.bodyHeight - root.size * 0.38 - root.lift

        // The upper half of a ring and the two legs below it.
        clip: true

        Rectangle {
            width: parent.width
            height: parent.width

            radius: width / 2
            color: "transparent"

            border.width: root.stroke
            border.color: root.color
        }

        Rectangle {
            x: 0
            y: parent.width / 2
            width: root.stroke
            height: parent.height - parent.width / 2
            color: root.color
        }

        Rectangle {
            x: parent.width - width
            y: parent.width / 2
            width: root.stroke
            height: parent.height - parent.width / 2
            color: root.color
        }
    }

    Rectangle {
        id: body

        width: root.bodyWidth
        height: root.bodyHeight

        x: (root.width - width) / 2
        y: root.height - height

        radius: root.size * 0.14
        color: root.color

        Rectangle {
            width: Math.max(2, root.size * 0.12)
            height: width

            anchors.centerIn: parent

            radius: width / 2
            color: root.holeColor
        }
    }
}
