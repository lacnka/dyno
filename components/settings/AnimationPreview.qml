import QtQuick
import QtQuick.Shapes
import "../data/WindowAnimations.js" as WindowAnimations
import "../data/WindowPicture.js" as WindowPicture

// A small desktop that acts out one animation of Hyprland (R70) with the
// style, time and curve chosen for it: once when it is shown or changed, and
// on a click.
Rectangle {
    id: root

    required property var settings
    // The id of the animation, and what WindowAnimations.shown() gives for it.
    required property string leaf
    required property var entry
    property var curve: null

    readonly property var colors: root.settings.popupColors.common
    readonly property color accent: root.colors.accent
    readonly property bool motionOn: root.settings.motion.global.motionEnabled

    // A picture, not a row with a title.
    readonly property bool boxedByItself: true

    // What moves in the picture.
    readonly property string act:
        /angle$/.test(root.leaf) ? "turn"
        : /^(workspaces|specialWorkspace)/.test(root.leaf) ? "workspace"
        : /^layers/.test(root.leaf) ? "panel"
        : /^fade(Layers|Popups)/.test(root.leaf) ? "panelFade"
        : root.leaf === "windowsMove" || root.leaf === "global" ? "move"
        : root.leaf === "fadeIn" || root.leaf === "fadeOut" ? "windowFade"
        : /^(fadeSwitch|fadeShadow|fadeGlow|fadeDim|border)$/.test(root.leaf) ? "focus"
        : root.leaf === "fadeDpms" ? "screen"
        : root.leaf === "zoomFactor" || root.leaf === "monitorAdded" ? "zoom"
        : "window"

    readonly property bool leaving: /Out$/.test(root.leaf)

    // 0 at the start, 1 at the end of the time.
    property real passed: 1
    readonly property real way: root.entry.on ? WindowAnimations.valueAt(root.curve, root.passed) : 1
    // How much of the moving thing is there.
    readonly property real there: root.leaving ? 1 - root.way : root.way

    function play() {
        run.stop()
        root.passed = 1
        if (root.motionOn && root.visible && root.entry.on)
            run.start()
    }

    // Shortly after the last change, so that dragging a slider does not flicker.
    readonly property string signature: JSON.stringify(root.entry) + JSON.stringify(root.curve)
    onSignatureChanged: soon.restart()
    Component.onCompleted: soon.restart()

    Timer {
        id: soon
        interval: 250
        onTriggered: root.play()
    }

    SequentialAnimation {
        id: run

        PropertyAction { target: root; property: "passed"; value: 0 }
        PauseAnimation { duration: 180 }
        NumberAnimation {
            target: root; property: "passed"; to: 1
            duration: WindowAnimations.milliseconds(root.curve, root.entry.speed)
            loops: root.entry.style === "loop" ? 2 : 1
        }
        // Something that left comes back, so the picture is not empty.
        PauseAnimation { duration: root.leaving ? 500 : 0 }
        ScriptAction { script: if (root.leaving) root.passed = 0 }
    }

    width: parent ? parent.width : 400
    height: 110
    radius: 14
    clip: true
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Qt.rgba(root.accent.r * 0.75 + 0.2, root.accent.g * 0.75 + 0.2, root.accent.b * 0.75 + 0.2, 1) }
        GradientStop { position: 1; color: Qt.rgba(root.accent.r * 0.5, root.accent.g * 0.45, root.accent.b * 0.65 + 0.1, 1) }
    }

    // A window or panel of the picture.
    component Face: Rectangle {
        property color edge: Qt.rgba(1, 1, 1, 0.5)
        radius: 8
        color: root.settings.isDarkAppearance ? "#26262b" : "#fbfbfd"
        border.width: 2
        border.color: edge

        Row {
            x: 8
            y: 7
            spacing: 3
            visible: parent.height > 30
            Repeater {
                model: 3
                Rectangle { width: 5; height: 5; radius: 2.5; color: Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, 0.35) }
            }
        }
    }

    // How a thing comes in with a style: moved by dx/dy of its way, scaled, faded.
    function shift(style, width, height) {
        const rest = 1 - root.there
        if (/^slide left/.test(style)) return Qt.point(-rest * width, 0)
        if (/^slide right/.test(style)) return Qt.point(rest * width, 0)
        if (/^slide top/.test(style)) return Qt.point(0, -rest * height)
        if (/^slide bottom/.test(style)) return Qt.point(0, rest * height)
        return /^slide/.test(style) ? Qt.point(rest * width, 0) : Qt.point(0, 0)
    }

    Item {
        id: desk

        anchors.fill: parent
        scale: root.act === "zoom" ? (root.leaf === "zoomFactor" ? 1 + 0.6 * root.way : 0.6 + 0.4 * root.way) : 1
        opacity: root.leaf === "monitorAdded" ? Math.max(0, Math.min(1, root.way)) : 1

        readonly property real half: (desk.width - 48) / 2
        // Another desktop comes from the right (or from below).
        readonly property bool upright: /vert$/.test(root.entry.style || "")
        readonly property bool fades: /^(fade|slidefade)/.test(root.entry.style || "")
        readonly property real reach: root.entry.style === "fade" ? 0 : root.entry.amount !== undefined && desk.fades ? root.entry.amount / 100 : 1

        // The windows that stay, or the workspace that moves.
        Item {
            id: stay

            width: parent.width
            height: parent.height
            x: root.act === "workspace" && !desk.upright ? (1 - root.there) * desk.width * desk.reach * (root.leaving ? -1 : 1) : 0
            y: root.act === "workspace" && desk.upright ? (1 - root.there) * desk.height * desk.reach * (root.leaving ? -1 : 1) : 0
            opacity: root.act === "workspace" && desk.fades ? Math.max(0, Math.min(1, root.there)) : 1

            Face {
                id: first

                x: 18
                y: 16
                width: root.act === "move" ? desk.half + (1 - root.way) * desk.half * 0.6 : desk.half
                height: desk.height - 32
                opacity: root.leaf === "fadeSwitch" ? 1 - 0.45 * root.way : 1
                edge: root.act === "focus" ? Qt.tint(Qt.rgba(1, 1, 1, 0.5), Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Math.max(0, 1 - root.way))) : Qt.rgba(1, 1, 1, 0.5)

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    visible: root.leaf === "fadeDim"
                    color: Qt.rgba(0, 0, 0, 0.45 * Math.max(0, Math.min(1, root.way)))
                }
            }

            Item {
                id: second

                readonly property string style: root.entry.style || ""
                readonly property bool moving: root.act === "window"
                readonly property point by: moving ? root.shift(style, desk.width * 0.6, desk.height) : Qt.point(0, 0)
                readonly property real from: root.entry.amount !== undefined ? root.entry.amount / 100 : 0.8

                x: first.x + first.width + 12 + by.x
                y: 16 + by.y
                width: desk.width - 18 - (first.x + first.width + 12)
                height: desk.height - 32
                opacity: root.act === "windowFade" || (moving && !/^slide/.test(style)) ? Math.max(0, Math.min(1, root.there)) : root.leaf === "fadeSwitch" ? 0.55 + 0.45 * root.way : 1
                scale: moving && style === "popin" ? second.from + (1 - second.from) * root.there : 1
                transform: Scale { origin.y: second.height / 2; yScale: second.moving && second.style === "gnomed" ? Math.max(0.04, root.there) : 1 }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -5
                    radius: 12
                    visible: root.leaf === "fadeShadow" || root.leaf === "fadeGlow"
                    color: "transparent"
                    border.width: 5
                    border.color: root.leaf === "fadeGlow" ? Qt.rgba(1, 1, 1, 0.6 * Math.max(0, root.way)) : Qt.rgba(0, 0, 0, 0.35 * Math.max(0, root.way))
                }

                Face {
                    anchors.fill: parent
                    edge: root.act === "focus" || root.act === "move" || root.act === "window" || root.act === "windowFade"
                        ? Qt.tint(Qt.rgba(1, 1, 1, 0.5), Qt.rgba(root.accent.r, root.accent.g, root.accent.b, root.act === "focus" ? Math.max(0, Math.min(1, root.way)) : 1)) : Qt.rgba(1, 1, 1, 0.5)
                }

                // A ring of two colours that turns.
                Shape {
                    anchors.fill: parent
                    visible: root.act === "turn"
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1
                        fillRule: ShapePath.OddEvenFill
                        fillGradient: LinearGradient {
                            readonly property var line: WindowPicture.gradientLine(second.width, second.height, root.entry.on ? (root.way * 360) % 360 : 45)
                            x1: line.x1; y1: line.y1; x2: line.x2; y2: line.y2
                            GradientStop { position: 0; color: "#FFFFFF" }
                            GradientStop { position: 0.5; color: root.accent }
                            GradientStop { position: 1; color: "#111318" }
                        }
                        PathSvg {
                            path: WindowPicture.outline(-3, -3, second.width + 6, second.height + 6, 11, 2) + WindowPicture.outline(1, 1, second.width - 2, second.height - 2, 7, 2)
                        }
                    }
                }
            }
        }

        // A panel that slides in, or a menu.
        Face {
            readonly property string style: root.entry.style || ""
            readonly property point by: root.act === "panel" ? root.shift(style === "slide" ? "slide top" : style, desk.width * 0.5, height + 20) : Qt.point(0, 0)

            visible: root.act === "panel" || root.act === "panelFade"
            width: /Popups/.test(root.leaf) ? 90 : desk.width * 0.42
            height: /Popups/.test(root.leaf) ? 62 : 34
            x: (desk.width - width) / 2 + by.x
            y: 10 + by.y
            opacity: root.act === "panelFade" || !/^slide/.test(style) ? Math.max(0, Math.min(1, root.there)) : 1
            scale: root.act === "panel" && style === "popin" ? (root.entry.amount !== undefined ? root.entry.amount / 100 : 0.8) + (1 - (root.entry.amount !== undefined ? root.entry.amount / 100 : 0.8)) * root.there : 1
            edge: root.accent
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.act === "screen"
        radius: root.radius
        color: Qt.rgba(0, 0, 0, Math.max(0, Math.min(1, 1 - root.way)))
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.play()
    }

    Accessible.role: Accessible.Button
    Accessible.name: "Play the animation"
}
