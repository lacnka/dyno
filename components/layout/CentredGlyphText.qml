import QtQuick

// A short text (digits) centred by the ink of its glyphs, not by the font's
// line box. A plain centred Text sits a little high because the line box
// reserves room below the baseline; this places the visible glyphs exactly in
// the middle of the parent.
Item {
    id: root

    property alias text: label.text
    property alias color: label.color
    property alias font: label.font

    // The ink box of the current text, relative to the baseline origin.
    // Measured again whenever the font changes: a function call alone only
    // tracks the text, so a size or family set after the text left the box
    // measured with the old font (digits a pixel off in the workspace pill).
    readonly property rect inkRect: {
        metrics.font
        return metrics.tightBoundingRect(label.text)
    }
    readonly property alias label: label

    // Optical centring of a leading "1": its flag sticks out to the left, so
    // a centred box leaves the stem (what the eye follows) right of centre.
    // 0 centres the whole ink box; 1 leaves the flag out entirely. Only the
    // text moves: inkRect (and any width built on it) stays the same.
    property real flagCorrection: 0
    readonly property real leadingFlag: label.text.charAt(0) === "1"
        ? Math.max(0, (metrics.font, metrics.tightBoundingRect("1").width - metrics.tightBoundingRect("l").width))
        : 0

    anchors.fill: parent

    FontMetrics {
        id: metrics
        font: label.font
    }

    Text {
        id: label

        textFormat: Text.PlainText

        // Baseline origin of the text is (x, y + baselineOffset). Placed
        // exactly, not rounded: rounding to whole logical pixels left the
        // digits up to half a pixel off (more on a 1.25 display scale, where
        // a logical pixel is not a screen pixel); Qt Quick's own text
        // renderer draws glyphs cleanly at any position.
        x: root.width / 2 - (root.inkRect.x + root.inkRect.width / 2) - root.leadingFlag * root.flagCorrection / 2
        y: root.height / 2 - (label.baselineOffset + root.inkRect.y + root.inkRect.height / 2)
    }
}
