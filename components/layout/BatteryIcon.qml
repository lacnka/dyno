import QtQuick

// Battery glyph: a short rounded body and, after a small gap, a separate
// terminal (nub) on the right; a level fill cut straight at the percentage, and the number inside in one colour
// (dark on a light fill, light on a dark fill).
//
//   normal      white on a dark surface, black on a light one
//   charging    green fill, the number moves left and a bolt follows it
//   low power   yellow fill
//   <= 20 %     red fill
//
// The size is driven by `height`; the width keeps the proportions of the
// design (88 : 46): body 80, gap 3, terminal 5. Colours are the ones of the battery mockup, in a dark
// and a light set; the set follows `darkSurface`.
Item {
    id: root

    required property var settings

    // -1 = no battery.
    property int percent: -1
    property bool charging: false
    property bool lowPower: false
    property bool showPercent: true

    property color tintColor: settings.textOnSurfaceColor

    readonly property bool available: percent >= 0
    readonly property real level: Math.max(0, Math.min(100, percent)) / 100

    // Whether the glyph sits on a dark surface. A caller that knows its surface sets this (the pill does, from the
    // appearance mode, because album-artwork tinting can make the tint a saturated colour). Otherwise it is worked
    // out from tintColor: a tint that stands out more against black than against white is a light tint, so the
    // surface is dark. That is the WCAG crossover, relative luminance 0.179.
    property bool darkSurface: relativeLuminance(tintColor) > 0.179

    // [fill, track, number] per state.
    readonly property var tones: darkSurface
        ? {
            normal: ["#FFFFFF", "#9A9AA2", "#0B0B0D"],
            charging: ["#32D65F", "#9DBFA6", "#04210C"],
            saver: ["#FFD426", "#BFB38A", "#221A00"],
            low: ["#FF6B61", "#BCA3A1", "#2A0300"]
        }
        : {
            normal: ["#0B0B0D", "#707078", "#FFFFFF"],
            charging: ["#34C759", "#B4DDBF", "#04210C"],
            saver: ["#FFCC00", "#EFE2AE", "#221A00"],
            low: ["#D2121F", "#86605F", "#FFFFFF"]
        }

    readonly property string kind:
        !available ? "normal"
        : charging ? "charging"
        : lowPower ? "saver"
        : percent <= 20 ? "low"
        : "normal"

    readonly property color fillColor: tones[kind][0]
    readonly property color trackColor: tones[kind][1]
    readonly property color numberColor: tones[kind][2]

    function linear(v) {
        return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
    }

    function relativeLuminance(c) {
        return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b)
    }

    // One design unit: the design is 46 units high.
    readonly property real unit: height / 46

    implicitHeight: 14
    implicitWidth: Math.round(height * 88 / 46)

    readonly property real bodyWidth: 80 * unit
    readonly property real bodyRadius: 15 * unit
    readonly property real terminalGap: 3 * unit
    readonly property real terminalWidth: 5 * unit
    readonly property real terminalHeight: 16 * unit

    // The terminal is filled only when the battery is full.
    readonly property bool terminalFilled: root.available && root.percent >= 100

    // The body, in the track colour: only right of the fill, because its soft
    // edge would show as a pale outline around it.
    Item {
        x: fill.width
        width: root.bodyWidth - x
        height: root.height

        clip: true

        Rectangle {
            x: -parent.x
            width: root.bodyWidth
            height: root.height

            radius: root.bodyRadius
            color: root.trackColor

            antialiasing: true
        }
    }

    // The fill: the body cut at the level.
    Item {
        id: fill

        width: root.available ? root.bodyWidth * root.level : 0
        height: root.height

        clip: true

        Rectangle {
            width: root.bodyWidth
            height: root.height

            radius: root.bodyRadius
            color: root.fillColor

            antialiasing: true
        }

        Behavior on width {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }
    }

    // The terminal: separate from the body, rounded on the outer side.
    Rectangle {
        id: terminal

        x: root.bodyWidth + root.terminalGap
        y: (root.height - height) / 2

        width: root.terminalWidth
        height: root.terminalHeight

        topRightRadius: width
        bottomRightRadius: width
        topLeftRadius: width * 0.3
        bottomLeftRadius: width * 0.3

        color: root.terminalFilled ? root.fillColor : root.trackColor

        antialiasing: true
    }

    // The number's size. Callers may keep the number large on a smaller
    // glyph; it still shrinks when it would not fit in the body.
    property real numberPixelSize: height * 29 / 46

    readonly property real boltGap: 1.5 * unit
    readonly property real boltRoom: root.charging && root.available ? root.boltGap + bolt.width : 0

    TextMetrics {
        id: metrics

        font.family: root.settings.fontFamily
        font.pixelSize: Math.max(1, Math.round(root.numberPixelSize))
        font.weight: Font.Bold
        text: root.percent
    }

    readonly property real numberFit: Math.min(
        1,
        Math.max(0.5, (root.bodyWidth - 8 * root.unit - root.boltRoom)
            / Math.max(1, metrics.advanceWidth))
    )

    readonly property int shownPixelSize: Math.max(1, Math.floor(root.numberPixelSize * root.numberFit))

    readonly property real groupWidth: number.width + root.boltRoom

    // Number (with a bolt after it while charging).
    Text {
        id: number

        visible: root.showPercent && root.available

        // The number (and the bolt after it) is centred in the body.
        x: Math.round(root.bodyWidth / 2 - root.groupWidth / 2)
        y: (root.height - height) / 2 - root.height * 0.01

        text: root.percent
        textFormat: Text.PlainText

        color: root.numberColor

        font.family: root.settings.fontFamily
        font.pixelSize: root.shownPixelSize
        font.weight: Font.Bold
        font.letterSpacing: -0.8 * root.shownPixelSize / 29
    }

    Canvas {
        id: bolt

        visible: root.charging && root.available

        // After the number, or centred in the body when there is no number.
        x: number.visible
            ? number.x + number.width + root.boltGap
            : root.bodyWidth / 2 - width / 2
        y: 12.5 * root.unit

        width: 12.4 * root.unit
        height: 21 * root.unit

        property color ink: root.numberColor

        onInkChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            const s = width / 12.4

            ctx.reset()
            ctx.fillStyle = bolt.ink
            ctx.beginPath()
            ctx.moveTo(8 * s, 0)
            ctx.lineTo(0, 12 * s)
            ctx.lineTo(5.4 * s, 12 * s)
            ctx.lineTo(4 * s, 21 * s)
            ctx.lineTo(12.4 * s, 8.4 * s)
            ctx.lineTo(6.8 * s, 8.4 * s)
            ctx.closePath()
            ctx.fill()
        }
    }
}
