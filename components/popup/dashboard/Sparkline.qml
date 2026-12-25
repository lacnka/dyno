import QtQuick
import "../../layout/CornerShape.js" as CornerShape

// Small area chart for a rolling history. Scale is 0..maxValue (or the peak
// of the data, never below `floor`, when maxValue is 0). Colours are passed in
// so the caller's palette (dark/light) decides.
Canvas {
    id: root

    property var values: []

    property real maxValue: 100
    property real floor: 1

    property color lineColor: "#ffffff"
    property color fillColor: Qt.rgba(1, 1, 1, 0.15)

    property int pointCount: 30

    // The card's bottom corners when the chart sits on the card's bottom edge
    // (SmoothRectangle's corners.lower and power): the drawing is cut to the
    // same shape (anti-aliased, inside this one paint, so no extra layer).
    property real bottomRadius: 0
    property real cornerPower: 2

    readonly property real scaleMax: {
        if (root.maxValue > 0)
            return root.maxValue

        let peak = root.floor
        for (let i = 0; i < root.values.length; ++i)
            peak = Math.max(peak, root.values[i])
        return peak
    }

    onValuesChanged: requestPaint()
    onLineColorChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onBottomRadiusChanged: requestPaint()
    onCornerPowerChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()

        const data = root.values
        if (!data || data.length < 2 || width <= 0 || height <= 0)
            return

        const step = width / Math.max(1, root.pointCount - 1)
        const startX = width - (data.length - 1) * step
        const inset = 2

        // Lowest y inside the card at x: the bottom edge, curved up in the
        // rounded corners. The fill and the line are kept above it, so the
        // chart follows the card's corners with anti-aliased edges (a clip
        // path would be jagged in Canvas).
        const r = Math.min(root.bottomRadius, width / 2, height)
        function edgeY(x) {
            return height - CornerShape.edgeInset(Math.min(x, width - x), r, root.cornerPower)
        }

        function yOf(v, x) {
            const f = Math.max(0, Math.min(1, v / root.scaleMax))
            return Math.min(height - inset - f * (height - inset * 2), edgeY(x) - 1.5)
        }

        const endX = startX + (data.length - 1) * step

        ctx.beginPath()
        for (let i = 0; i < data.length; ++i) {
            const x = startX + i * step
            if (i === 0)
                ctx.moveTo(x, yOf(data[i], x))
            else
                ctx.lineTo(x, yOf(data[i], x))
        }
        // Back along the bottom edge, one pixel at a time in the corners.
        for (let bx = endX; bx > startX; bx -= (r > 0 && (bx <= r + 1 || bx >= width - r - 1)) ? 1 : Math.max(1, bx - Math.max(startX, r + 1)))
            ctx.lineTo(bx, edgeY(bx))
        ctx.lineTo(startX, edgeY(startX))
        ctx.closePath()
        // The fill fades from the colour at the top of the chart to nothing.
        const gradient = ctx.createLinearGradient(0, 0, 0, height)
        gradient.addColorStop(0, root.fillColor)
        gradient.addColorStop(1, Qt.rgba(root.fillColor.r, root.fillColor.g, root.fillColor.b, 0))
        ctx.fillStyle = gradient
        ctx.fill()

        ctx.beginPath()
        for (let j = 0; j < data.length; ++j) {
            const x = startX + j * step
            const y = yOf(data[j], x)
            if (j === 0)
                ctx.moveTo(x, y)
            else
                ctx.lineTo(x, y)
        }
        ctx.lineWidth = 2
        ctx.lineJoin = "round"
        ctx.lineCap = "round"
        ctx.strokeStyle = root.lineColor
        ctx.stroke()

    }
}
