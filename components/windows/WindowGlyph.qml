import QtQuick

// A small screen that shows how a window or a layout stands on it (R71): the
// states "tiled", "floating", "maximised", "fullscreen" and the layouts
// "dwindle", "master", "scrolling", "monocle".
Item {
    id: root

    property string kind: "tiled"
    property color color: "white"

    implicitWidth: 17
    implicitHeight: 13

    readonly property var pictures: ({
        tiled: [[0, 0, 0.5, 1, 1], [0.5, 0, 0.5, 1, 0.4]],
        floating: [[0.22, 0.2, 0.56, 0.6, 1]],
        maximised: [[0, 0, 1, 1, 1]],
        fullscreen: [],
        dwindle: [[0, 0, 0.5, 1, 1], [0.5, 0, 0.5, 0.5, 0.55], [0.5, 0.5, 0.5, 0.5, 0.55]],
        master: [[0, 0, 0.62, 1, 1], [0.62, 0, 0.38, 0.5, 0.45], [0.62, 0.5, 0.38, 0.5, 0.45]],
        scrolling: [[0, 0, 0.2, 1, 0.45], [0.2, 0, 0.6, 1, 1], [0.8, 0, 0.2, 1, 0.45]],
        monocle: [[0.12, 0, 0.76, 1, 1]]
    })
    readonly property var parts: root.pictures[root.kind] || root.pictures.tiled

    // The edge of the screen; fullscreen has only its corners.
    Rectangle {
        visible: root.kind !== "fullscreen"
        anchors.fill: parent
        radius: 3
        color: "transparent"
        border.width: 1.2
        border.color: root.color
        antialiasing: true
    }

    Repeater {
        model: root.parts

        Rectangle {
            required property var modelData

            x: 2.4 + modelData[0] * (root.width - 4.8) + (modelData[0] > 0 ? 0.5 : 0)
            y: 2.4 + modelData[1] * (root.height - 4.8) + (modelData[1] > 0 ? 0.5 : 0)
            width: modelData[2] * (root.width - 4.8) - (modelData[0] > 0 ? 0.5 : 0) - (modelData[0] + modelData[2] < 0.99 ? 0.5 : 0)
            height: modelData[3] * (root.height - 4.8) - (modelData[1] > 0 ? 0.5 : 0) - (modelData[1] + modelData[3] < 0.99 ? 0.5 : 0)
            radius: 1
            color: root.color
            opacity: modelData[4]
            antialiasing: true
        }
    }

    Repeater {
        model: root.kind === "fullscreen" ? 8 : 0

        Rectangle {
            required property int index

            readonly property bool flat: index % 2 === 0
            readonly property bool atRight: index >= 4
            readonly property bool atBottom: index % 4 >= 2

            width: flat ? 5 : 1.6
            height: flat ? 1.6 : 4.5
            x: atRight ? root.width - width : 0
            y: atBottom ? root.height - height : 0
            radius: 0.8
            color: root.color
            antialiasing: true
        }
    }
}
