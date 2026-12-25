import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../layout"
import "../data/WindowAnimations.js" as WindowAnimations
import "../data/WindowPicture.js" as WindowPicture
import "../theme/ThemeTints.js" as ThemeTints

// The picture at the top of the Windows tabs (R53, R70): a small desktop with
// windows drawn as Hyprland draws them with the settings that count now.
// "tiles" shows the whole screen scaled down, with the gaps and the layout;
// "zoom" shows two windows in their real size, for the border, shadow, glow,
// blur and tab bar. play() acts a change out once (a new window arrives in
// the chosen animation style), then everything rests.
Rectangle {
    id: root

    required property var settings

    // InputOptionsManager.effective, and what theme colours are made from.
    required property var effective
    property var context: ({})

    // A picture on a tab that is not shown is not drawn anew at each change.
    readonly property var drawn: root.visible ? root.effective : ({})

    property string scene: "tiles"
    // Tabs on the windows (Groups tab).
    property bool grouped: false
    // The windows are drawn see-through, so the blur behind them shows.
    property bool glassy: false
    // One window instead of a few.
    property bool alone: false
    // A floating window in the middle.
    property bool floating: false

    // How much colour the windows without focus have lost, of 1. Above 0 the
    // windows get something to lose.
    property real fade: 0

    // A quick choice of WindowAnimations.js, its curve and Hyprland's speed.
    property string animation: "hyprland"
    property var curve: WindowAnimations.curveOf("dynoshell", [])
    property int speed: 5

    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: root.settings.popupColors.common
    readonly property bool motionOn: root.settings.motion.global.motionEnabled
    readonly property color accent: root.colors.accent

    // Pixels in the picture for one on the screen.
    readonly property real k: root.scene === "zoom" ? 1 : 0.4

    function number(key, fallback) {
        const v = root.drawn[key]
        return typeof v === "number" ? v : fallback
    }

    function shade(text) {
        const c = Qt.color(ThemeTints.hexOf(text, root.context) || "#000000")
        return Qt.rgba(c.r, c.g, c.b, ThemeTints.opacityOf(text, root.context))
    }

    // A colour as it is left in a window without focus (fade.cpp has the same weights).
    function seen(colour, focused) {
        const grey = colour.r * 0.2126 + colour.g * 0.7152 + colour.b * 0.0722
        const lost = focused ? 0 : root.fade
        return Qt.rgba(colour.r + (grey - colour.r) * lost, colour.g + (grey - colour.g) * lost, colour.b + (grey - colour.b) * lost, colour.a)
    }

    function shades(key) {
        const v = root.drawn[key]
        return v && v.colours ? v.colours.map(root.shade) : [root.shade("black")]
    }

    width: parent ? parent.width : 400
    height: 180
    radius: 18
    clip: true
    // The shared backdrop (R56) paints the face; the border stays on top.
    color: "transparent"
    border.width: 1
    border.color: root.colors.outlineVariant

    StageBackdrop {
        z: -1
        anchors.fill: parent
        settings: root.settings
        radius: root.radius
    }

    // How far the newest window has come: past 1 while its curve overshoots.
    property real passed: 1
    readonly property real arrive: WindowAnimations.valueAt(root.curve, root.passed)

    function play() {
        arriveScene.stop()
        root.passed = 1
        if (!root.motionOn || !root.visible || root.animation === "off")
            return
        arriveScene.start()
    }

    SequentialAnimation {
        id: arriveScene
        PropertyAction { target: root; property: "passed"; value: 0 }
        PauseAnimation { duration: 120 }
        NumberAnimation {
            target: root; property: "passed"; to: 1
            duration: WindowAnimations.milliseconds(root.curve, root.speed)
        }
    }

    // One window. `focused` decides the colours, as in Hyprland.
    component PictureWindow: Item {
        id: win

        property bool focused: false
        property bool newest: false
        property string label: ""

        readonly property real edge: root.number("borderSize", 1) * root.k
        readonly property real drawnEdge: root.number("borderSize", 1) > 0 ? Math.max(root.scene === "zoom" ? 0 : 0.75, win.edge) : 0
        readonly property real corner: root.number("rounding", 0) * root.k
        readonly property real power: root.number("roundingPower", 2)
        readonly property real clear: root.glassy ? 0.55 : root.number(win.focused ? "activeOpacity" : "inactiveOpacity", 1)
        readonly property var edgeShades: root.shades(root.grouped ? (win.focused ? "groupBorderActive" : "groupBorderInactive") : win.focused ? "borderActive" : "borderInactive")
        readonly property real edgeAngle: {
            const v = root.drawn[root.grouped ? (win.focused ? "groupBorderActive" : "groupBorderInactive") : win.focused ? "borderActive" : "borderInactive"]
            return v && v.angle ? v.angle : 0
        }
        readonly property string body: WindowPicture.outline(0, 0, win.width, win.height, win.corner, win.power)
        readonly property string frame: WindowPicture.outline(-win.drawnEdge, -win.drawnEdge, win.width + win.drawnEdge * 2, win.height + win.drawnEdge * 2,
            win.corner > 0 ? win.corner + win.drawnEdge : 0, win.power)

        // How the newest window arrives.
        readonly property real a: win.newest ? root.arrive : 1
        readonly property string style: root.animation

        opacity: style === "fade" || style === "popin" || style === "hyprland" || style === "gnomed" ? a : 1
        scale: style === "popin" || style === "hyprland" ? 0.8 + 0.2 * a : 1
        transform: [
            Translate { x: win.style === "slide" ? (1 - win.a) * screen.width * 0.5 : 0 },
            Scale { origin.y: win.height / 2; yScale: win.style === "gnomed" ? Math.max(0.05, win.a) : 1 }
        ]

        RectangularShadow {
            readonly property real reach: root.number("shadowRange", 4) * root.k
            readonly property real grow: root.number("shadowScale", 1)

            anchors.centerIn: parent
            anchors.horizontalCenterOffset: root.number("shadowX", 0) * root.k
            anchors.verticalCenterOffset: root.number("shadowY", 0) * root.k
            width: (win.width + win.drawnEdge * 2) * grow
            height: (win.height + win.drawnEdge * 2) * grow
            visible: root.drawn.windowShadow !== false
            radius: win.corner + win.drawnEdge
            blur: root.drawn.shadowSharp === true ? 0 : reach * 1.6
            spread: root.drawn.shadowSharp === true ? reach : reach * (0.5 - root.number("shadowPower", 3) * 0.1)
            color: root.shades(win.focused ? "shadowColours" : "shadowColoursInactive")[0]
        }

        // What is behind a see-through window: the wallpaper, blurred.
        Item {
            id: glass

            anchors.fill: parent
            visible: win.clear < 1 && root.drawn.windowBlur !== false
            layer.enabled: visible
            layer.effect: MultiEffect {
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1
                blurMax: Math.max(2, Math.min(64, root.number("blurSize", 8) * Math.pow(2, root.number("blurPasses", 1)) * root.k * 0.6))
                saturation: root.number("blurVibrancy", 0.17)
                brightness: (root.number("blurBrightness", 0.82) - 1) * 0.6
                contrast: (root.number("blurContrast", 0.89) - 1) * 0.6
                maskEnabled: true
                maskSource: glassMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }

            ShaderEffectSource {
                anchors.fill: parent
                sourceItem: glass.visible ? wallpaper : null
                sourceRect: Qt.rect(win.x, win.y, win.width, win.height)
            }
        }

        Item {
            id: glassMask

            anchors.fill: parent
            visible: false
            layer.enabled: glass.visible

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; fillColor: "white"; PathSvg { path: win.body } }
            }
        }

        // The window's own face.
        Shape {
            anchors.fill: parent
            opacity: win.clear
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: root.settings.isDarkAppearance ? "#26262b" : "#fbfbfd"
                PathSvg { path: win.body }
            }
        }

        // Title bar dots and lines of text, so it reads as a window.
        Row {
            x: 8
            y: root.scene === "zoom" ? 9 : 5
            spacing: root.scene === "zoom" ? 5 : 3
            Repeater {
                model: 3
                Rectangle {
                    width: root.scene === "zoom" ? 8 : 4
                    height: width
                    radius: width / 2
                    color: Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, 0.35)
                }
            }
        }

        Column {
            readonly property real line: root.scene === "zoom" ? 5 : 3

            x: 8
            y: line === 5 ? 28 : 14
            spacing: line
            Repeater {
                model: Math.max(0, Math.floor((win.height - (root.scene === "zoom" ? 36 : 18)) / (root.scene === "zoom" ? 11 : 7)))
                Rectangle {
                    required property int index
                    width: Math.max(0, win.width - 16) * (index % 3 === 2 ? 0.55 : 0.85)
                    height: root.scene === "zoom" ? 5 : 3
                    radius: height / 2
                    color: root.fade > 0 && index % 3 === 0 ? root.seen(root.accent, win.focused) : Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, 0.12)
                }
            }
        }

        // The glow along the inside of the edge.
        Repeater {
            model: root.drawn.windowGlow === true ? 6 : 0

            Shape {
                id: ring

                required property int index
                readonly property real reach: Math.max(1, root.number("glowRange", 10) * root.k)
                readonly property color light: root.shades(win.focused ? "glowColours" : "glowColoursInactive")[0]

                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: ring.reach / 6 + 0.5
                    fillColor: "transparent"
                    strokeColor: Qt.rgba(ring.light.r, ring.light.g, ring.light.b, ring.light.a * Math.pow(1 - ring.index / 6, 1.6))
                    PathSvg {
                        readonly property real inset: ring.reach * (ring.index + 0.5) / 6
                        path: WindowPicture.outline(inset, inset, win.width - inset * 2, win.height - inset * 2, Math.max(0, win.corner - inset), win.power)
                    }
                }
            }
        }

        WindowEdge {
            anchors.fill: parent
            visible: win.drawnEdge > 0
            frame: win.frame
            body: win.body
            shades: win.edgeShades
            angle: win.edgeAngle
        }

        // Dim on the windows without focus.
        Shape {
            anchors.fill: parent
            visible: root.drawn.dimInactive === true && !win.focused
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: Qt.rgba(0, 0, 0, root.number("dimStrength", 0.5))
                PathSvg { path: win.body }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: win.label !== ""
            textFormat: Text.PlainText
            text: win.label
            color: root.colors.text
            font.family: root.settings.fontFamily
            font.pixelSize: 10
            font.weight: Font.DemiBold
        }

        // The tabs of a group, above the window.
        Row {
            id: tabs

            readonly property real tall: Math.min(40, root.number("barHeight", 14))
            readonly property real line: root.number("barLine", 3)
            readonly property bool filled: root.drawn.barGradients === true
            readonly property bool titled: root.drawn.groupTitles !== false

            visible: root.grouped && root.drawn.groupBar !== false
            y: -height - win.drawnEdge - root.number("barGapsOut", 2)
            x: 0
            width: win.width
            height: line + (filled || titled ? tall + root.number("barLineGap", 0) : 0)
            spacing: root.number("barGapsIn", 2)

            Repeater {
                model: ["Mail", "Notes", "Music"]

                Item {
                    id: tab

                    required property string modelData
                    required property int index
                    readonly property color shade: root.shades(index === 0 && win.focused ? "barColourActive" : "barColourInactive")[0]
                    readonly property string ink: root.drawn[index === 0 ? "barTextColour" : "barTextColourInactive"] || "white"

                    width: (tabs.width - tabs.spacing * 2) / 3
                    height: tabs.height

                    Rectangle {
                        visible: tabs.filled
                        width: parent.width
                        height: tabs.tall
                        radius: root.number("barFillRounding", 2)
                        color: tab.shade
                    }

                    Text {
                        visible: tabs.titled
                        y: (tabs.tall - height) / 2 + root.number("barTextOffset", 0)
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        textFormat: Text.PlainText
                        text: tab.modelData
                        elide: Text.ElideRight
                        color: root.shade(tab.ink)
                        font.family: root.drawn.barFont || root.settings.fontFamily
                        font.pixelSize: Math.max(5, root.number("barFontSize", 8))
                        font.weight: root.number(tab.index === 0 ? "barWeightActive" : "barWeightInactive", 400)
                    }

                    Rectangle {
                        y: parent.height - height
                        width: parent.width
                        height: tabs.line
                        radius: Math.min(height / 2, root.number("barRounding", 1))
                        color: tab.shade
                    }
                }
            }
        }
    }

    // The desktop: a screen inside the card.
    Item {
        id: screen

        x: 18
        y: 16
        width: parent.width - 36 - 40
        height: parent.height - 32
        clip: true

        Rectangle {
            id: wallpaper

            anchors.fill: parent
            radius: 10
            clip: true
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(root.accent.r * 0.75 + 0.2, root.accent.g * 0.75 + 0.2, root.accent.b * 0.75 + 0.2, 1) }
                GradientStop { position: 1; color: Qt.rgba(root.accent.r * 0.5, root.accent.g * 0.45, root.accent.b * 0.65 + 0.1, 1) }
            }

            // Shapes with hard edges, so blur and see-through show.
            Repeater {
                model: [[0.12, 0.72, 0.34, 0.5], [0.5, 0.16, 0.22, 0.38], [0.74, 0.8, 0.42, 0.3], [0.92, 0.2, 0.2, 0.55]]
                Rectangle {
                    required property var modelData
                    readonly property real across: wallpaper.height * modelData[2] * 2
                    x: wallpaper.width * modelData[0] - across / 2
                    y: wallpaper.height * modelData[1] - across / 2
                    width: across
                    height: across
                    radius: across / 2
                    color: Qt.rgba(1, 1, 1, modelData[3] * 0.45)
                }
            }
        }

        // ---- The whole screen, scaled down ----
        Item {
            id: desk

            anchors.fill: parent
            visible: root.scene !== "zoom"

            readonly property real inner: Math.max(0.5, root.number("gapsIn", 5) * root.k)
            // Hyprland puts the inner gap on every side of every window.
            function outer(side) {
                const gap = root.number("gapsOut" + side, root.number("gapsOut", 20))
                return gap === 0 ? 0 : Math.max(1, gap * root.k)
            }
            readonly property real edgeLeft: desk.outer("Left")
            readonly property real edgeTop: desk.outer("Top")
            readonly property real areaW: desk.width - desk.edgeLeft - desk.outer("Right")
            readonly property real areaH: desk.height - desk.edgeTop - desk.outer("Bottom")

            readonly property var tiles: root.alone ? [[0, 0, 1, 1]] : WindowPicture.tiles(root.drawn.windowLayout, {
                side: root.drawn.masterOrientation,
                size: root.number("masterSize", 0.55),
                columnWidth: root.number("scrollColumnWidth", 0.5),
                ratio: root.number("dwindleRatio", 1) / 2
            })

            Repeater {
                model: desk.tiles.length

                PictureWindow {
                    required property int index

                    readonly property var t: desk.tiles[index]
                    readonly property real gapL: t[0] > 0.001 ? desk.inner : 0
                    readonly property real gapT: t[1] > 0.001 ? desk.inner : 0
                    readonly property real gapR: t[0] + t[2] < 0.999 ? desk.inner : 0
                    readonly property real gapB: t[1] + t[3] < 0.999 ? desk.inner : 0

                    focused: index === 0
                    newest: index === desk.tiles.length - 1
                    x: desk.edgeLeft + t[0] * desk.areaW + gapL + drawnEdge
                    y: desk.edgeTop + t[1] * desk.areaH + gapT + drawnEdge
                    width: Math.max(4, t[2] * desk.areaW - gapL - gapR - drawnEdge * 2)
                    height: Math.max(4, t[3] * desk.areaH - gapT - gapB - drawnEdge * 2)
                }
            }

            PictureWindow {
                visible: root.floating
                focused: true
                label: "Floating"
                width: desk.width * 0.36
                height: desk.height * 0.5
                x: (desk.width - width) / 2
                y: (desk.height - height) / 2
            }
        }

        // ---- Two windows in their real size ----
        Item {
            anchors.fill: parent
            visible: root.scene === "zoom"

            PictureWindow {
                x: parent.width * 0.09
                y: root.grouped ? 42 : 22
                width: parent.width * 0.36
                height: parent.height - y - 24
            }

            PictureWindow {
                focused: true
                newest: true
                x: parent.width * 0.53
                y: root.grouped ? 42 : 22
                width: parent.width * 0.38
                height: parent.height - y - 24
            }
        }
    }

    // Play: acts the current settings out once.
    Rectangle {
        visible: root.motionOn
        width: 28
        height: 28
        radius: 14
        x: root.width - width - 12
        y: root.height - height - 12
        color: playArea.containsMouse ? root.colors.accent : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.85)

        AdaptiveIcon {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 1
            width: 12
            height: 12
            settings: root.settings
            source: root.settings.controlCentreAssetIconSource("play")
            tintColor: root.colors.textOnAccent
        }

        MouseArea {
            id: playArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.play()
        }
    }

    // A change of the layout or the animation acts itself out once (several
    // changes at once play once). A slider that is being dragged does not:
    // the picture follows it directly.
    Timer {
        id: changed
        interval: 0
        onTriggered: root.play()
    }

    readonly property string acted: [root.effective.windowLayout, root.effective.masterOrientation, root.animation, root.speed, root.floating].join()

    onActedChanged: changed.restart()
}
