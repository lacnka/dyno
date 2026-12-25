import QtQuick

// The red, yellow and green button of a DynoShell title bar (R71), as the
// plugin draws them (plugins/titlebars/paint.cpp): grey while the window is not
// the active one, with their signs while the pointer is over them.
Item {
    id: root

    property real button: 13
    property real gap: 8
    property bool active: true
    property bool greyIdle: true

    // Off in a picture of a title bar.
    property bool usable: true

    signal closeRequested()
    signal minimiseRequested()
    signal menuRequested()

    // For the picture in Settings and for tests.
    property bool hovered: hover.hovered
    readonly property bool coloured: root.active || root.hovered || !root.greyIdle

    implicitWidth: root.button * 3 + root.gap * 2
    implicitHeight: root.button
    width: implicitWidth
    height: implicitHeight

    readonly property var lights: [
        { name: "Close", light: "#ff5f57", sign: "#4d0503" },
        { name: "Minimise", light: "#febc2e", sign: "#5c3300" },
        { name: "Window options", light: "#28c840", sign: "#033d05" }
    ]

    function press(index) {
        if (index === 0)
            root.closeRequested()
        else if (index === 1)
            root.minimiseRequested()
        else
            root.menuRequested()
    }

    HoverHandler {
        id: hover

        enabled: root.usable
        margin: root.gap / 2
    }

    Repeater {
        model: root.lights

        Rectangle {
            id: light

            required property var modelData
            required property int index

            objectName: "light-" + index

            x: index * (root.button + root.gap)
            width: root.button
            height: root.button
            radius: width / 2

            color: root.coloured ? modelData.light : "#8c808085"
            border.width: root.coloured ? 0.5 : 0
            border.color: "#2e000000"

            Accessible.role: Accessible.Button
            Accessible.name: modelData.name
            Accessible.ignored: !root.usable
            Accessible.onPressAction: root.press(light.index)

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "#40000000"
                visible: area.pressed
            }

            // The signs: two bars, crossed for × and +, one for −.
            Repeater {
                model: light.index === 1 ? [0] : light.index === 0 ? [45, -45] : [0, 90]

                Rectangle {
                    required property var modelData

                    visible: root.hovered
                    anchors.centerIn: parent
                    width: root.button * (light.index === 0 ? 0.56 : 0.58)
                    height: Math.max(1, root.button * 0.115)
                    radius: height / 2
                    rotation: modelData
                    antialiasing: true
                    color: light.modelData.sign
                    opacity: 0.85
                }
            }

            MouseArea {
                id: area

                anchors.fill: parent
                anchors.margins: -root.gap / 2
                enabled: root.usable
                hoverEnabled: false

                onClicked: root.press(light.index)
            }
        }
    }
}
