import QtQuick
import "../layout"
import QtQuick.Shapes
import "../theme/Oklch.js" as Oklch
import "../animations/Spring.js" as Spring
import "../data/ControlCentreLayout.js" as ControlCentreLayout

// The picture at the top of the Settings pages that had none (R53). One
// value, `t`, runs from 0 to 1 once when a setting changes (or on Play) and
// each mode draws itself from it; at rest t is 1 and nothing moves.
// With motion turned off a change only redraws.
//
//   popups         a popup hanging under the Island at its gap and width
//   notifications  a banner coming out of the Island (or held back by quiet
//                  hours), and the muted apps
//   controlcentre  the chosen parts of the Control Centre in their order
//   lockscreen     a small lock screen with the clock and the password dots
//   sound          a speaker sending waves at the volume
//   system         a computer with the Island and its meters
//   weather        sun and a drifting cloud, with the temperature unit
//   backup         a settings file going from this computer to a backup
//   about          the Island growing and settling back
//   motion         a card travelling at the animation speed (or fading)
//   shadows        a card lifting off the page with its shadow
//   updates        the installed version making way for the new one
//   hyprland       the config that Hyprland loads in front of the other one,
//                  and the desktop that comes out of it
//   ringtones      the Island ringing: rings spread from it in the pack's
//                  colours (quiet and grey when sounds are off)
Rectangle {
    id: root

    required property var settings

    property string mode: "popups"

    // What the settings say now (each mode reads the ones it needs).
    property real gap: 8
    property real widthFraction: 0.5
    property int closeDelay: 0
    property bool on: true
    property int count: 0
    property real level: 0.6
    property string label: ""
    // updates: the version on offer ("" when up to date).
    property string nextLabel: ""
    property real speed: 1
    property bool reduced: false
    property real shadowOpacity: 0.3
    property real shadowBlur: 0.5
    property real shadowOffsetX: 0
    property real shadowOffsetY: 4
    property color shadowColour: "black"

    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: root.settings.popupColors.common
    readonly property bool motionOn: root.settings.motion.global.motionEnabled
    readonly property color accent: root.colors.accent
    readonly property color faint: root.settings.isDarkAppearance ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06)

    // R56: the parts wear the popup headers' gradient (Oklch.hero) or a hue
    // from the accent's family (Oklch.family: equal lightness, golden-angle
    // hue steps), so each picture is colourful and still the palette's own.
    readonly property var tones: Oklch.hero(root.accent)
    readonly property var hues: Oklch.family(root.accent, root.settings.isDarkAppearance, 5)

    Gradient {
        id: heroFill
        GradientStop { position: 0; color: root.tones.top }
        GradientStop { position: 1; color: root.tones.bottom }
    }

    Gradient {
        id: heroSweep
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: root.tones.top }
        GradientStop { position: 1; color: root.tones.bottom }
    }

    width: parent ? parent.width : 400
    height: root.mode === "controlcentre" ? 210 : 150
    radius: 18
    clip: true

    // The backdrop paints the face; the border stays on top of it.
    color: "transparent"
    border.width: 1
    border.color: root.colors.outlineVariant

    StageBackdrop {
        z: -1
        anchors.fill: parent
        settings: root.settings
        accent: root.accent
        radius: root.radius
        drift: root.ease
    }

    // 0 -> 1 once; 1 at rest.
    property real t: 1
    readonly property bool playing: scene.running
    readonly property real ease: Math.max(0, Math.min(1, root.t))

    function play() {
        scene.stop()
        root.t = 1

        if (!root.motionOn || !root.visible)
            return

        scene.start()
    }

    // Each mode's own pace; Motion follows the chosen speed.
    readonly property int sceneDuration:
        root.mode === "motion" ? Math.round((root.reduced ? 300 : 700) / Math.max(0.25, root.speed))
        : root.mode === "about" || root.mode === "updates" ? 1100
        : root.mode === "weather" || root.mode === "backup" || root.mode === "hyprland" ? 1200
        : 750

    SequentialAnimation {
        id: scene
        PropertyAction { target: root; property: "t"; value: 0 }
        PauseAnimation { duration: 120 }
        NumberAnimation {
            target: root; property: "t"; to: 1
            duration: root.sceneDuration
            // A critically damped spring (Spring.js: no overshoot, settles
            // within 0.1 %); "about" breathes in and out instead.
            easing.type: root.mode === "about" ? Easing.InOutSine : Easing.BezierSpline
            easing.bezierCurve: Spring.CURVE
        }
    }

    // A small helper: the fraction of one part of the scene (from a to b).
    function part(a, b) {
        return Math.max(0, Math.min(1, (root.ease - a) / Math.max(0.001, b - a)))
    }

    component Caption: Text {
        textFormat: Text.PlainText
        color: root.colors.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }

    component Island: Rectangle {
        width: 92
        height: 22
        radius: 11
        color: "#0b0b0d"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)
    }

    // ---- popups -------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "popups"
        anchors.fill: parent

        sourceComponent: Item {

            Island {
                id: popupIsland
                x: (parent.width - width) / 2
                y: 12
            }

            Rectangle {
                id: popupCard

                readonly property real full: 72

                width: Math.round(root.width * (0.24 + 0.5 * Math.max(0, Math.min(1, root.widthFraction))))
                height: Math.round(full * (0.3 + 0.7 * root.ease))
                x: (parent.width - width) / 2
                y: popupIsland.y + popupIsland.height + Math.round(Math.max(0, Math.min(40, root.gap)))
                radius: 16
                opacity: 0.25 + 0.75 * root.ease
                color: root.colors.surfaceContainerHigh
                border.width: 1
                border.color: root.colors.outlineVariant

                Column {
                    x: 14
                    y: 12
                    spacing: 7
                    opacity: root.part(0.5, 1)

                    Repeater {
                        model: [0.7, 0.5, 0.6]
                        delegate: Rectangle {
                            required property real modelData
                            width: (popupCard.width - 28) * modelData
                            height: 7
                            radius: 3.5
                            color: index === 0 ? "transparent" : root.faint
                            gradient: index === 0 ? heroSweep : null
                            required property int index
                        }
                    }
                }
            }

            // The gap, measured.
            Rectangle {
                visible: root.gap >= 4
                x: popupCard.x + popupCard.width + 10
                y: popupIsland.y + popupIsland.height
                width: 1
                height: popupCard.y - y
                color: root.accent
            }

            Caption {
                x: popupCard.x + popupCard.width + 16
                y: popupIsland.y + popupIsland.height + Math.max(0, (popupCard.y - popupIsland.y - popupIsland.height) / 2 - 7)
                text: Math.round(root.gap) + " px"
            }

            Caption {
                x: 14
                y: root.height - 22
                text: root.closeDelay > 0 ? "Closes " + (root.closeDelay / 1000).toFixed(1) + " s after the pointer leaves"
                    : "Closes as soon as the pointer leaves"
            }
        }
    }

    // ---- notifications ------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "notifications"
        anchors.fill: parent

        sourceComponent: Item {

            Island {
                id: bannerIsland
                x: (parent.width - width) / 2
                y: 12
                width: root.on ? 92 : 92 + 120 * root.ease
                height: root.on ? 22 : 22 + 26 * root.ease
                radius: root.on ? 11 : 11 + 6 * root.ease

                Row {
                    visible: !root.on
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    opacity: root.part(0.5, 1)

                    Rectangle { width: 22; height: 22; radius: 7; gradient: heroFill }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        Rectangle { width: 90; height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.85) }
                        Rectangle { width: 120; height: 5; radius: 2.5; color: Qt.rgba(1, 1, 1, 0.4) }
                    }
                }
            }

            // Quiet hours: a moon, and the banner waits in the centre.
            AdaptiveIcon {
                visible: root.on
                x: bannerIsland.x + bannerIsland.width + 12
                y: bannerIsland.y + 1
                width: 20
                height: 20
                settings: root.settings
                source: root.settings.settingsIconSource("moon")
                tintColor: root.accent
            }

            Caption {
                x: 14
                y: 70
                width: root.width - 28
                horizontalAlignment: Text.AlignHCenter
                text: root.on ? "In quiet hours, banners wait in the notification centre" : "A new notification opens as a banner from the Island"
            }

            Row {
                x: (parent.width - width) / 2
                y: 92
                spacing: 10

                Repeater {
                    model: 5

                    delegate: Rectangle {
                        id: app

                        required property int index
                        readonly property bool muted: app.index < root.count

                        width: 28
                        height: 28
                        radius: 9
                        color: app.muted ? root.faint : Qt.hsla((0.08 + app.index * 0.17) % 1, 0.55, 0.55, 1)
                        opacity: app.muted ? 0.6 : 1

                        Rectangle {
                            visible: app.muted
                            anchors.centerIn: parent
                            width: 34
                            height: 2
                            rotation: -40
                            color: root.colors.error
                        }
                    }
                }
            }

            Caption {
                x: 14
                y: 126
                width: root.width - 28
                horizontalAlignment: Text.AlignHCenter
                text: root.count === 0 ? "No app is muted" : root.count === 1 ? "1 app muted" : root.count + " apps muted"
            }
        }
    }

    // ---- control centre ------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "controlcentre"
        anchors.fill: parent

        sourceComponent: Item {

            Island {
                x: (parent.width - width) / 2
                y: 10
            }

            // The chosen parts in their order, as small pictures.
            Rectangle {
                id: ccPanel

                readonly property var parts: root.settings.controlCentreParts
                readonly property var grid: root.settings.controlCentreQuickToggleGrid
                // Every part as large as fits.
                readonly property real unit: Math.min(1, (156 - (parts.length + 1) * 6) / parts.reduce((sum, part) => sum + size(part.id), 0))

                function size(id) {
                    switch (id) {
                    case "media": return root.on ? 38 : 26
                    case "levels": return 20
                    case "connections": return 18
                    default: return grid.rows * 18
                    }
                }

                width: 240
                height: ccParts.height + 12
                x: (parent.width - width) / 2
                y: 38
                radius: 16
                color: root.colors.surfaceContainerHigh
                border.width: 1
                border.color: root.colors.outlineVariant
                opacity: 0.3 + 0.7 * root.part(0, 0.4)

                Column {
                    id: ccParts

                    x: 8
                    y: 6
                    width: parent.width - 16
                    spacing: 6

                    Repeater {
                        model: ccPanel.parts

                        delegate: Item {
                            id: ccPart

                            required property var modelData
                            required property int index

                            width: ccParts.width
                            height: ccPanel.size(modelData.id) * ccPanel.unit
                            opacity: root.part(0.1 + index * 0.12, 0.5 + index * 0.12)

                            // Music: the cover and two lines.
                            Rectangle {
                                anchors.fill: parent
                                visible: ccPart.modelData.id === "media"
                                radius: root.settings.rowRadius(ccPanel.radius, 8)
                                color: root.faint

                                Rectangle { x: 4; y: 4; width: height; height: parent.height - 8; radius: 5; gradient: heroFill }
                                Rectangle { x: parent.height + 6; y: parent.height * 0.3 - 1; width: 100; height: 4; radius: 2; color: root.colors.text; opacity: 0.6 }
                                Rectangle { x: parent.height + 6; y: parent.height * 0.62 - 1; width: 62; height: 4; radius: 2; color: root.colors.secondaryText; opacity: 0.6 }
                            }

                            // Volume and brightness: two sliders.
                            Repeater {
                                model: ccPart.modelData.id === "levels" ? [0.7, 0.45] : []

                                delegate: Rectangle {
                                    required property real modelData
                                    required property int index

                                    y: ccPart.height * (index === 0 ? 0.28 : 0.72) - height / 2
                                    width: ccPart.width
                                    height: 4
                                    radius: 2
                                    color: root.faint

                                    Rectangle { width: parent.width * parent.modelData; height: 4; radius: 2; color: root.accent }
                                }
                            }

                            // Wi-Fi and Bluetooth: two cards.
                            Repeater {
                                model: ccPart.modelData.id === "connections" ? 2 : 0

                                delegate: Rectangle {
                                    required property int index

                                    x: index * (width + 6)
                                    width: (ccPart.width - 6) / 2
                                    height: ccPart.height
                                    radius: Math.min(height / 2, 8)
                                    color: root.faint

                                    Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: height; height: parent.height - 8; radius: height / 2; color: root.hues[parent.index + 1] }
                                }
                            }

                            // The buttons.
                            Repeater {
                                model: ccPart.modelData.id === "buttons" ? root.settings.controlCentreQuickToggleItems : []

                                delegate: Rectangle {
                                    required property int index

                                    readonly property var place: ControlCentreLayout.place(index, root.settings.controlCentreQuickToggleItems.length)
                                    readonly property real cell: ccPart.width / ccPanel.grid.columns
                                    readonly property real rowHeight: ccPart.height / ccPanel.grid.rows

                                    x: (place.column + place.empty / 2) * cell + (cell - width) / 2
                                    y: place.row * rowHeight + (rowHeight - height) / 2
                                    width: height
                                    height: rowHeight - 2
                                    radius: height / 2
                                    color: index % 3 === 0 ? root.hues[(index / 3) % root.hues.length] : root.faint
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- lock screen -----------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "lockscreen"
        anchors.fill: parent

        sourceComponent: Item {

            Rectangle {
                id: lockScreen

                width: 220
                height: 124
                x: (parent.width - width) / 2
                y: 13 - 20 * (1 - root.part(0, 0.5))
                radius: 12
                opacity: root.part(0, 0.4)
                clip: true

                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.darker(root.tones.bottom, 1.5) }
                    GradientStop { position: 1; color: "#101014" }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 16
                    textFormat: Text.PlainText
                    text: "12:30"
                    color: "white"
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(28)
                    font.weight: root.settings.mediumFontWeight
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 74
                    width: 120
                    height: 24
                    radius: 12
                    color: Qt.rgba(1, 1, 1, 0.16)

                    Row {
                        anchors.centerIn: parent
                        spacing: 8

                        Repeater {
                            model: 5
                            delegate: Rectangle {
                                required property int index
                                width: 7
                                height: 7
                                radius: 3.5
                                color: "white"
                                opacity: root.part(0.45 + index * 0.1, 0.5 + index * 0.1)
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: !root.on
                anchors.fill: lockScreen
                radius: 12
                color: Qt.rgba(0, 0, 0, 0.55)

                Caption {
                    anchors.centerIn: parent
                    text: "Your own screen locker is used"
                    color: "white"
                }
            }
        }
    }

    // ---- sound ---------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "sound"
        anchors.fill: parent

        sourceComponent: Item {

            Shape {
                id: speaker

                x: parent.width / 2 - 70
                y: 45
                width: 40
                height: 50
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: root.colors.text
                    strokeColor: "transparent"
                    startX: 0; startY: 16
                    PathLine { x: 12; y: 16 }
                    PathLine { x: 30; y: 2 }
                    PathLine { x: 30; y: 48 }
                    PathLine { x: 12; y: 34 }
                    PathLine { x: 0; y: 34 }
                    PathLine { x: 0; y: 16 }
                }
            }

            Repeater {
                model: 3

                delegate: Shape {
                    id: wave

                    required property int index
                    readonly property real r: 14 + wave.index * 13

                    x: speaker.x + 34
                    y: speaker.y + 25 - wave.r
                    width: wave.r + 2
                    height: wave.r * 2
                    visible: root.level > wave.index / 3
                    opacity: root.part(wave.index * 0.2, 0.4 + wave.index * 0.2) * (0.5 + 0.5 * root.level)
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: root.hues[wave.index % root.hues.length]
                        strokeWidth: 3
                        capStyle: ShapePath.RoundCap
                        startX: 0; startY: 2
                        PathArc { x: 0; y: wave.r * 2 - 2; radiusX: wave.r; radiusY: wave.r - 2 }
                    }
                }
            }

            // The volume as a level bar.
            Rectangle {
                x: parent.width / 2 + 40
                y: 30
                width: 10
                height: 80
                radius: 5
                color: root.faint

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: parent.height * Math.max(0, Math.min(1, root.level)) * root.ease
                    radius: 5
                    gradient: heroFill
                }
            }

            Caption {
                x: 14
                y: root.height - 22
                text: root.label
            }
        }
    }

    // ---- system ----------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "system"
        anchors.fill: parent

        sourceComponent: Item {

            Rectangle {
                id: monitor

                width: 200
                height: 104
                x: (parent.width - width) / 2
                y: 12
                radius: 10
                color: root.faint
                border.width: 2
                border.color: root.colors.outlineVariant

                Island {
                    x: (parent.width - width) / 2
                    y: 8
                    width: 60
                    height: 14
                    radius: 7
                }

                Column {
                    x: 18
                    y: 36
                    spacing: 8

                    Repeater {
                        model: [{ n: "Processor", v: 0.35 }, { n: "Memory", v: 0.62 }, { n: "Disk", v: 0.48 }]

                        delegate: Row {
                            id: meter

                            required property var modelData
                            required property int index

                            spacing: 8

                            Caption {
                                width: 58
                                text: meter.modelData.n
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 100
                                height: 7
                                radius: 3.5
                                color: root.faint

                                Rectangle {
                                    width: parent.width * meter.modelData.v * root.part(meter.index * 0.15, 0.6 + meter.index * 0.15)
                                    height: parent.height
                                    radius: 3.5
                                    color: root.hues[meter.index % root.hues.length]
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                x: monitor.x + monitor.width / 2 - 20
                y: monitor.y + monitor.height
                width: 40
                height: 14
                color: root.colors.outlineVariant
            }
        }
    }

    // ---- weather ---------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "weather"
        anchors.fill: parent

        sourceComponent: Item {

            Rectangle {
                id: sun
                x: parent.width / 2 - 60
                y: 30
                width: 54
                height: 54
                radius: 27
                color: "#f5b82e"

                Repeater {
                    model: 8
                    delegate: Rectangle {
                        required property int index
                        x: sun.width / 2 - 2
                        y: -12
                        width: 4
                        height: 9
                        radius: 2
                        color: "#f5b82e"
                        transform: Rotation { origin.x: 2; origin.y: 12 + sun.height / 2; angle: index * 45 }
                    }
                }
            }

            // The cloud drifts in front of the sun once.
            Item {
                x: parent.width / 2 - 70 + 50 * root.ease
                y: 52
                width: 90
                height: 44

                Rectangle { x: 0; y: 16; width: 90; height: 28; radius: 14; color: root.settings.isDarkAppearance ? "#d9dde5" : "#ffffff"; border.width: 1; border.color: root.colors.outlineVariant }
                Rectangle { x: 18; y: 2; width: 38; height: 38; radius: 19; color: root.settings.isDarkAppearance ? "#d9dde5" : "#ffffff" }
                Rectangle { x: 44; y: 8; width: 30; height: 30; radius: 15; color: root.settings.isDarkAppearance ? "#d9dde5" : "#ffffff" }
            }

            Text {
                x: parent.width / 2 + 50
                y: 46
                textFormat: Text.PlainText
                text: root.label
                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(26)
                font.weight: root.settings.mediumFontWeight
            }
        }
    }

    // ---- backup ----------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "backup"
        anchors.fill: parent

        sourceComponent: Item {

            Repeater {
                model: [{ x: 0.22, n: "This computer" }, { x: 0.78, n: "Backup file" }]

                delegate: Column {
                    id: place

                    required property var modelData

                    x: root.width * place.modelData.x - 40
                    y: 34
                    spacing: 8

                    Rectangle {
                        width: 80
                        height: 60
                        radius: 12
                        color: root.faint
                        border.width: 1
                        border.color: root.colors.outlineVariant
                    }

                    Caption {
                        width: 80
                        horizontalAlignment: Text.AlignHCenter
                        text: place.modelData.n
                    }
                }
            }

            // The settings file on its way.
            Rectangle {
                x: root.width * (0.22 + 0.56 * root.ease) - 13
                y: 50 - 14 * Math.sin(Math.PI * root.ease)
                width: 26
                height: 32
                radius: 4
                gradient: heroFill

                Column {
                    x: 5
                    y: 8
                    spacing: 4
                    Repeater {
                        model: 3
                        delegate: Rectangle { width: 16; height: 2; radius: 1; color: root.colors.textOnAccent }
                    }
                }
            }
        }
    }

    // ---- about -----------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "about"
        anchors.fill: parent

        sourceComponent: Item {

            Island {
                readonly property real grow: Math.sin(Math.PI * root.ease)
                width: 92 + 150 * grow
                height: 26 + 30 * grow
                radius: height / 2
                x: (parent.width - width) / 2
                y: 46 - 15 * grow

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "DynoShell"
                    color: "white"
                    opacity: 1 - parent.grow * 0.3
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11 + 5 * parent.grow)
                    font.weight: root.settings.mediumFontWeight
                }
            }

            Caption {
                x: 14
                y: root.height - 26
                width: root.width - 28
                horizontalAlignment: Text.AlignHCenter
                text: root.label
            }
        }
    }

    // ---- ringtones -------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "ringtones"
        anchors.fill: parent

        sourceComponent: Item {
            id: ringScene

            readonly property real cx: width / 2
            readonly property real cy: 62

            // Three rings leave the Island one after another and fade as they grow.
            Repeater {
                model: 3

                delegate: Rectangle {
                    id: ring

                    required property int index
                    readonly property real p: root.part(ring.index * 0.18, 0.55 + ring.index * 0.18)

                    visible: root.on
                    width: 150 + 110 * ring.p
                    height: 32 + 70 * ring.p
                    radius: height / 2
                    x: ringScene.cx - width / 2
                    y: ringScene.cy - height / 2
                    color: "transparent"
                    border.width: 2.5
                    border.color: root.hues[(ring.index + 1) % root.hues.length]
                    // At rest the rings stay as a faint halo.
                    opacity: root.playing ? (1 - ring.p) * 0.9 : 0.22 - ring.index * 0.06
                }
            }

            Island {
                width: 150
                height: 32
                radius: 16
                x: ringScene.cx - width / 2
                y: ringScene.cy - height / 2
                // A small shake while it rings.
                rotation: root.on && root.playing ? 3 * Math.sin(root.ease * Math.PI * 6) * (1 - root.ease) : 0

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        gradient: root.on ? heroFill : null
                        color: root.on ? "transparent" : "#8a8a8a"
                    }

                    Text {
                        textFormat: Text.PlainText
                        text: root.on ? root.label : "Sounds off"
                        color: "white"
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: root.settings.mediumFontWeight
                    }
                }
            }

            Caption {
                x: 14
                y: root.height - 22
                text: root.on ? Math.round(root.level * 100) + "% volume" : "Nothing plays"
            }
        }
    }

    // ---- updates ---------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "updates"
        anchors.fill: parent

        sourceComponent: Item {
            readonly property bool offer: root.nextLabel !== ""
            readonly property real slide: offer ? root.part(0.2, 0.9) : 0

            Island {
                width: 120
                height: 28
                radius: 14
                x: (parent.width - width) / 2 - (parent.offer ? 74 * parent.slide : 0)
                y: 46
                opacity: parent.offer ? 1 - 0.55 * parent.slide : 1

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: root.label
                    color: "white"
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: root.settings.mediumFontWeight
                }
            }

            Rectangle {
                visible: parent.offer
                width: 120
                height: 28
                radius: 14
                x: (parent.width - width) / 2 + 74 + 60 * (1 - parent.slide)
                y: 46
                opacity: parent.slide
                gradient: heroSweep

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: root.nextLabel
                    color: root.tones.ink
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: root.settings.mediumFontWeight
                }
            }

            AdaptiveIcon {
                visible: parent.offer
                width: 16
                height: 16
                x: (parent.width - width) / 2
                y: 52
                opacity: parent.slide
                settings: root.settings
                source: root.settings.settingsIconSource("arrow-right")
                tintColor: root.colors.secondaryText
            }

            AdaptiveIcon {
                visible: !parent.offer
                width: 18
                height: 18
                x: (parent.width - width) / 2 + 70
                y: 51
                opacity: root.ease
                settings: root.settings
                source: root.settings.settingsIconSource("check")
                tintColor: root.accent
            }

            Caption {
                x: 14
                y: root.height - 26
                width: root.width - 28
                horizontalAlignment: Text.AlignHCenter
                text: parent.offer ? "A new version is ready when you are" : "You have the newest version"
            }
        }
    }

    // ---- hyprland --------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "hyprland"
        anchors.fill: parent

        sourceComponent: Item {
            id: configScene

            // 0: DynoShell's file behind, 1: in front.
            readonly property real front: root.on ? root.part(0, 0.5) : 1 - root.part(0, 0.5)
            readonly property real fed: root.part(0.35, 0.8)
            readonly property real filesX: root.width * 0.26
            readonly property real desktopX: root.width * 0.72

            Repeater {
                model: [{ own: true, n: "DynoShell" }, { own: false, n: "Your config" }]

                delegate: Item {
                    id: file

                    required property var modelData
                    // 1 in front, 0 behind.
                    readonly property real shown: file.modelData.own ? configScene.front : 1 - configScene.front

                    x: configScene.filesX - 24 + (file.modelData.own ? -1 : 1) * 34
                    y: 34 + 8 * (1 - file.shown)
                    z: file.shown
                    width: 48
                    height: 60
                    scale: 0.8 + 0.2 * file.shown
                    opacity: 0.45 + 0.55 * file.shown

                    Rectangle {
                        anchors.fill: parent
                        radius: 9
                        color: root.colors.surfaceContainerHigh
                        gradient: file.shown > 0.5 ? heroFill : null
                        border.width: 1
                        border.color: root.colors.outlineVariant

                        Column {
                            x: 10
                            y: 14
                            spacing: 6

                            Repeater {
                                model: [28, 20, 25, 14]

                                delegate: Rectangle {
                                    required property real modelData
                                    width: modelData
                                    height: 3
                                    radius: 1.5
                                    color: file.shown > 0.5 ? root.colors.textOnAccent : root.colors.secondaryText
                                    opacity: 0.8
                                }
                            }
                        }
                    }

                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height + 10
                        text: file.modelData.n
                    }
                }
            }

            // What Hyprland reads.
            Repeater {
                model: 5

                delegate: Rectangle {
                    required property int index

                    x: configScene.filesX + 78 + (configScene.desktopX - 70 - configScene.filesX - 78 - 14) * (index + 0.5) / 5
                    y: 64 - height / 2
                    width: 5
                    height: 5
                    radius: 2.5
                    color: root.accent
                    opacity: configScene.fed * 5 > index ? 1 : 0.2
                }
            }

            // The desktop that comes out of it.
            Rectangle {
                x: configScene.desktopX - 70
                y: 24
                width: 140
                height: 84
                radius: 12
                color: root.faint
                border.width: 1
                border.color: root.colors.outlineVariant

                Rectangle {
                    x: (parent.width - width) / 2
                    y: 6
                    width: 40
                    height: 8
                    radius: 4
                    color: "#0b0b0d"
                }

                Repeater {
                    model: [{ x: 8, y: 20, w: 72, h: 56 }, { x: 84, y: 20, w: 48, h: 26 }, { x: 84, y: 50, w: 48, h: 26 }]

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property real open: root.part(0.45 + 0.12 * index, 0.76 + 0.12 * index)

                        x: modelData.x
                        y: modelData.y
                        width: modelData.w
                        height: modelData.h
                        radius: 6
                        scale: 0.8 + 0.2 * open
                        opacity: open
                        color: root.hues[index % root.hues.length]
                    }
                }
            }

            Caption {
                x: configScene.desktopX - width / 2
                y: 118
                text: "Hyprland"
            }
        }
    }

    // ---- motion ----------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "motion"
        anchors.fill: parent

        sourceComponent: Item {

            Rectangle {
                width: 70
                height: 46
                radius: 12
                x: root.reduced ? parent.width - 110 : 40 + (parent.width - 150) * root.ease
                y: 40
                opacity: root.reduced ? root.ease : 1
                gradient: heroFill
            }

            // The path it takes.
            Rectangle {
                visible: !root.reduced
                x: 75
                y: 100
                width: parent.width - 150
                height: 2
                radius: 1
                color: root.faint
            }

            Caption {
                x: 14
                y: root.height - 24
                text: root.reduced ? "Reduced motion: things fade in place" : "Speed " + root.speed.toFixed(2).replace(/\.?0+$/, "") + "×"
            }
        }
    }

    // ---- shadows ---------------------------------------------------------------

    // Built only while this mode is shown.
    Loader {
        active: root.mode === "shadows"
        anchors.fill: parent

        sourceComponent: Item {

            // A soft shadow from a few spread rectangles (light, no effect pass).
            Repeater {
                model: root.on ? 5 : 0

                delegate: Rectangle {
                    required property int index
                    readonly property real spread: (index + 1) * (2 + 6 * root.shadowBlur)

                    x: shadowCard.x - spread / 2 + root.shadowOffsetX * root.ease
                    y: shadowCard.y - spread / 2 + root.shadowOffsetY * root.ease
                    width: shadowCard.width + spread
                    height: shadowCard.height + spread
                    radius: shadowCard.radius + spread / 2
                    color: root.shadowColour
                    opacity: root.shadowOpacity / 5 * root.ease
                }
            }

            Rectangle {
                id: shadowCard
                width: 150
                height: 80
                radius: 16
                x: (parent.width - width) / 2
                y: 34 - 6 * root.ease
                color: root.colors.surfaceContainerHigh
                border.width: 1
                border.color: root.colors.outlineVariant

                Rectangle { x: 14; y: 16; width: 80; height: 8; radius: 4; gradient: heroSweep }
                Rectangle { x: 14; y: 32; width: 110; height: 6; radius: 3; color: root.faint }
                Rectangle { x: 14; y: 44; width: 90; height: 6; radius: 3; color: root.faint }
            }

            Caption {
                x: 14
                y: root.height - 22
                text: root.on ? "Shadow " + Math.round(root.shadowOpacity * 100) + " %" : "No shadow"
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
        gradient: heroFill
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, playArea.containsMouse ? 0.55 : 0.2)
        scale: playArea.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        AdaptiveIcon {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 1
            width: 12
            height: 12
            settings: root.settings
            source: root.settings.controlCentreAssetIconSource("play")
            tintColor: root.tones.ink
        }

        MouseArea {
            id: playArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.play()
        }
    }

    // Opening the page acts it out once too, then it rests.
    onVisibleChanged: {
        if (root.visible)
            changed.restart()
    }

    // A change acts itself out once (several changes at once play once).
    Timer {
        id: changed
        interval: 0
        onTriggered: root.play()
    }

    onGapChanged: changed.restart()
    onWidthFractionChanged: changed.restart()
    onCloseDelayChanged: changed.restart()
    onOnChanged: changed.restart()
    onCountChanged: changed.restart()
    onLabelChanged: changed.restart()
    onNextLabelChanged: changed.restart()
    onSpeedChanged: changed.restart()
    onReducedChanged: changed.restart()
    onShadowOpacityChanged: changed.restart()
    onShadowBlurChanged: changed.restart()
    onShadowOffsetYChanged: changed.restart()
}
