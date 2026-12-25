import QtQuick
import QtQuick.Shapes
import "../data/WindowAnimations.js" as WindowAnimations

// One own animation curve (R70): its name, a graph whose two handles can be
// dragged (a Bezier curve) or three sliders (a spring), and a ball that shows
// how it feels. `edited` gives the new curve at every step.
Column {
    id: root

    required property var settings
    required property var curve

    signal edited(var next)
    signal removeRequested()

    readonly property var colors: root.settings.popupColors.common
    readonly property bool spring: root.curve.type === "spring"
    readonly property bool motionOn: root.settings.motion.global.motionEnabled

    // Tenths of a second that a Bezier curve is shown with.
    property real trySpeed: 6

    function part(changes) {
        const next = WindowAnimations.cleanCurve(Object.assign({}, root.curve, changes))
        if (next !== null)
            root.edited(next)
    }

    function setPoint(index, value) {
        root.part({ points: root.curve.points.map((p, i) => i === index ? value : p) })
    }

    function play() {
        if (!root.motionOn)
            return

        ballRun.stop()
        ball.passed = 0
        ballRun.start()
    }

    width: parent ? parent.width : 400
    spacing: 6

    SettingsTextField {
        settings: root.settings
        title: "Name of the curve"
        icon: "text"
        maximumLength: WindowAnimations.MAX_NAME
        value: root.curve.name
        onValueEdited: next => root.part({ name: next })
    }

    Rectangle {
        id: board

        width: parent.width
        height: 210
        radius: 14
        color: root.colors.surfaceContainerHigh

        CurveGraph {
            id: graph

            x: 26
            y: 14
            width: parent.width - 52
            height: parent.height - 28
            curve: root.curve
            ink: root.colors.accent
            thickness: 3
            guides: true
            steps: 90

            // All of a curve that goes far past its ends stays in view.
            readonly property var ways: root.spring ? WindowAnimations.samples(root.curve, 60).map(p => p[1]) : [root.curve.points[1], root.curve.points[3]]
            low: Math.min(-0.35, Math.min(...ways) - 0.15)
            high: Math.max(1.35, Math.max(...ways) + 0.15)
        }

        // The two handles, each on a line from its end of the curve.
        Repeater {
            model: root.spring ? 0 : 2

            Item {
                id: handle

                required property int index

                readonly property point end: Qt.point(graph.x + (handle.index === 0 ? 0 : graph.width), graph.y + graph.yOf(handle.index))
                readonly property point at: Qt.point(graph.x + root.curve.points[handle.index * 2] * graph.width, graph.y + graph.yOf(root.curve.points[handle.index * 2 + 1]))

                function moveTo(px, py) {
                    const points = root.curve.points.slice()
                    points[handle.index * 2] = Math.max(0, Math.min(1, (px - graph.x) / graph.width))
                    points[handle.index * 2 + 1] = Math.max(-1, Math.min(2, graph.high - (py - graph.y) / graph.height * (graph.high - graph.low)))
                    root.part({ points: points.map(n => Math.round(n * 100) / 100) })
                }

                anchors.fill: parent

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 1.5
                        strokeColor: root.colors.secondaryText
                        fillColor: "transparent"
                        startX: handle.end.x
                        startY: handle.end.y
                        PathLine { x: handle.at.x; y: handle.at.y }
                    }
                }

                Rectangle {
                    id: knob

                    x: handle.at.x - width / 2
                    y: handle.at.y - height / 2
                    width: 20
                    height: 20
                    radius: 10
                    color: knobArea.containsMouse || knobArea.pressed || knob.activeFocus ? root.colors.accent : root.colors.text
                    border.width: 3
                    border.color: root.colors.surfaceContainerHigh

                    activeFocusOnTab: true
                    Accessible.role: Accessible.Slider
                    Accessible.name: handle.index === 0 ? "First handle" : "Second handle"

                    Keys.onPressed: event => {
                        const step = event.modifiers & Qt.ShiftModifier ? 0.1 : 0.02
                        const x = event.key === Qt.Key_Left ? -step : event.key === Qt.Key_Right ? step : 0
                        const y = event.key === Qt.Key_Down ? -step : event.key === Qt.Key_Up ? step : 0

                        if (x === 0 && y === 0)
                            return
                        handle.moveTo(handle.at.x + x * graph.width, handle.at.y - y / (graph.high - graph.low) * graph.height)
                        event.accepted = true
                    }

                    MouseArea {
                        id: knobArea

                        anchors.fill: parent
                        anchors.margins: -8
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: mouse => {
                            if (!pressed)
                                return
                            const p = mapToItem(board, mouse.x, mouse.y)
                            handle.moveTo(p.x, p.y)
                        }
                        onReleased: root.play()
                    }
                }
            }
        }
    }

    // The ball runs along a line as a window would.
    Item {
        width: parent.width
        height: 40

        Rectangle {
            id: track

            // Room at both ends for a curve that goes past them.
            x: 60
            y: 19
            width: parent.width - 60 - 100
            height: 2
            radius: 1
            color: root.colors.outlineVariant
        }

        Rectangle {
            id: ball

            property real passed: 1

            x: track.x + WindowAnimations.valueAt(root.curve, passed) * track.width - width / 2
            y: 11
            width: 18
            height: 18
            radius: 9
            color: root.colors.accent

            NumberAnimation on passed {
                id: ballRun
                running: false
                from: 0
                to: 1
                duration: WindowAnimations.milliseconds(root.curve, root.trySpeed)
            }
        }

        SettingsIconButton {
            x: parent.width - width
            y: 5
            settings: root.settings
            enabled: root.motionOn
            icon: "play"
            label: "Play"
            onClicked: root.play()
        }
    }

    Column {
        visible: root.spring
        width: parent.width

        SettingsSlider {
            settings: root.settings
            title: "Stiffness"
            icon: "bolt"
            description: "Higher is faster."
            value: root.spring ? root.curve.stiffness : 200
            minimum: WindowAnimations.SPRING_LIMITS.stiffness[0]
            maximum: WindowAnimations.SPRING_LIMITS.stiffness[1]
            stepSize: 10
            onValueEdited: next => root.part({ stiffness: next })
        }

        SettingsSlider {
            settings: root.settings
            title: "Damping"
            icon: "wind"
            description: "Lower swings longer."
            value: root.spring ? root.curve.damping : 20
            minimum: WindowAnimations.SPRING_LIMITS.damping[0]
            maximum: WindowAnimations.SPRING_LIMITS.damping[1]
            stepSize: 1
            onValueEdited: next => root.part({ damping: next })
        }

        SettingsSlider {
            settings: root.settings
            title: "Weight"
            icon: "balance"
            description: "Heavier starts slower and swings longer."
            value: root.spring ? root.curve.mass : 1
            minimum: WindowAnimations.SPRING_LIMITS.mass[0]
            maximum: WindowAnimations.SPRING_LIMITS.mass[1]
            stepSize: 0.1
            decimals: 1
            onValueEdited: next => root.part({ mass: next })
        }
    }

    Column {
        visible: !root.spring
        width: parent.width

        Repeater {
            model: [["First handle: time", 0, 1], ["First handle: way", -1, 2], ["Second handle: time", 0, 1], ["Second handle: way", -1, 2]]

            SettingsSlider {
                required property var modelData
                required property int index

                settings: root.settings
                title: modelData[0]
                value: root.spring ? 0 : root.curve.points[index]
                minimum: modelData[1]
                maximum: modelData[2]
                stepSize: 0.01
                decimals: 2
                onValueEdited: next => root.setPoint(index, next)
            }
        }
    }

    SettingsDropdown {
        settings: root.settings
        title: "Start again from"
        icon: "reset"
        placeholder: "Choose a curve"
        options: WindowAnimations.CURVES.filter(c => c.type === root.curve.type).map(c => ({ value: c.id, label: c.label }))
        value: ""
        onValueEdited: next => {
            const from = WindowAnimations.curveOf(next, [])
            root.part(root.spring ? { mass: from.mass, stiffness: from.stiffness, damping: from.damping } : { points: from.points.slice() })
            root.play()
        }
    }

    Row {
        spacing: 8

        SettingsButton {
            settings: root.settings
            label: "Remove curve"
            icon: "trash"
            danger: true
            onClicked: root.removeRequested()
        }
    }
}
