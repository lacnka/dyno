import QtQuick
import "../../layout/Plot.js" as Plot

// One analog clock face of the Calendar popup's world clocks (R55).
//
// Drawn from plain items: a tick only rotates three hands, so the scene
// graph redraws nothing else. Light face by day (06:00-17:59 there), dark
// face by night, like a phone's world clock. The red second hand jumps
// once a second; the caller owns the one shared timer.
Item {
    id: root

    // The time where the clock is.
    property date time: new Date()

    // false: no second hand (the time is not known yet).
    property bool known: true

    readonly property bool day: root.time.getHours() >= 6 && root.time.getHours() < 18

    readonly property color faceColour: root.day ? "#f5f5f7" : "#1c1c1e"
    readonly property color markColour: root.day ? "#1c1c1e" : "#f5f5f7"
    readonly property color minorColour: "#8e8e93"
    readonly property color secondColour: "#ff3b30"

    // The hands' angles, from Plot.clockHands (tests/unit/plot.test.cjs).
    readonly property var hands: Plot.clockHands(root.time.getHours(), root.time.getMinutes(), root.time.getSeconds())

    implicitWidth: 64
    implicitHeight: 64

    Rectangle {
        id: face

        anchors.centerIn: parent
        width: Math.min(root.width, root.height)
        height: width
        radius: width / 2

        color: root.faceColour
        // A hairline so a light face still reads on a light card.
        border.width: 1
        border.color: root.day ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.1)
        antialiasing: true

        // Twelve hour marks; the quarters are longer.
        Repeater {
            model: 12

            Item {
                id: mark

                required property int index

                anchors.fill: parent
                rotation: mark.index * 30

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: face.width * 0.06
                    width: mark.index % 3 === 0 ? Math.max(1.5, face.width * 0.035) : Math.max(1, face.width * 0.022)
                    height: mark.index % 3 === 0 ? face.width * 0.11 : face.width * 0.07
                    radius: width / 2
                    color: mark.index % 3 === 0 ? root.markColour : root.minorColour
                    antialiasing: true
                }
            }
        }

        // Hour hand.
        Item {
            anchors.fill: parent
            rotation: root.hands.hour

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: face.height * 0.24
                width: Math.max(2.5, face.width * 0.06)
                height: face.height * 0.28
                radius: width / 2
                color: root.markColour
                antialiasing: true
            }
        }

        // Minute hand.
        Item {
            anchors.fill: parent
            rotation: root.hands.minute

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: face.height * 0.1
                width: Math.max(2, face.width * 0.042)
                height: face.height * 0.42
                radius: width / 2
                color: root.markColour
                antialiasing: true
            }
        }

        // Second hand, with a short tail past the centre.
        Item {
            anchors.fill: parent
            visible: root.known
            rotation: root.hands.second

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: face.height * 0.08
                width: Math.max(1, face.width * 0.018)
                height: face.height * 0.54
                radius: width / 2
                color: root.secondColour
                antialiasing: true
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.max(4, face.width * 0.08)
            height: width
            radius: width / 2
            color: root.known ? root.secondColour : root.markColour
            antialiasing: true

            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.4
                height: width
                radius: width / 2
                color: root.faceColour
            }
        }
    }
}
