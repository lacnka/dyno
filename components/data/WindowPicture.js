.pragma library

// Shapes for the pictures of windows in Settings (R70): the outline of a
// window with Hyprland's rounding and rounding power, the line a gradient
// runs along, and where a layout puts its windows. Pure functions,
// unit-tested.

// A closed SVG path: a w x h rectangle at (x, y) whose corners are quarter
// superellipses |a|^power + |b|^power = r^power (power 2: a circle, 1: a cut
// corner, 4: a squircle), as decoration:rounding_power draws them.
function outline(x, y, w, h, r, power) {
    var radius = Math.max(0, Math.min(r, w / 2, h / 2))
    var n = Math.max(1, Math.min(10, power || 2))

    if (w <= 0 || h <= 0)
        return ""

    if (radius < 0.5)
        return "M" + at(x, y) + "H" + f(x + w) + "V" + f(y + h) + "H" + f(x) + "Z"

    var steps = 10
    var curve = []

    // From (0, -1) to (1, 0) around the corner's centre.
    for (var i = 0; i <= steps; i++) {
        var angle = i / steps * Math.PI / 2
        curve.push([radius * Math.pow(Math.sin(angle), 2 / n), radius * Math.pow(Math.cos(angle), 2 / n)])
    }

    var back = curve.slice().reverse()
    var points = curve.map(function (p) { return at(x + w - radius + p[0], y + radius - p[1]) })
        .concat(back.map(function (p) { return at(x + w - radius + p[0], y + h - radius + p[1]) }))
        .concat(curve.map(function (p) { return at(x + radius - p[0], y + h - radius + p[1]) }))
        .concat(back.map(function (p) { return at(x + radius - p[0], y + radius - p[1]) }))

    return "M" + points.join("L") + "Z"
}

function f(n) {
    return String(Math.round(n * 100) / 100)
}

function at(x, y) {
    return f(x) + " " + f(y)
}

// Where a gradient at `angle` degrees starts and ends in a w x h box so that
// its first and last colour reach the corners (0: left to right, 90: top to
// bottom, as Hyprland's borders).
function gradientLine(w, h, angle) {
    var a = (Number(angle) || 0) * Math.PI / 180
    var dx = Math.cos(a)
    var dy = Math.sin(a)
    var half = (Math.abs(w * dx) + Math.abs(h * dy)) / 2

    return { x1: w / 2 - dx * half, y1: h / 2 - dy * half, x2: w / 2 + dx * half, y2: h / 2 + dy * half }
}

// The windows of a layout as [x, y, w, h] in 0..1 of the screen, the focused
// one first. `options`: { side, size (0..1), columnWidth }.
function tiles(layout, options) {
    var o = options || {}

    if (layout === "master") {
        var m = o.size === undefined ? 0.55 : o.size

        if (o.side === "right") return [[1 - m, 0, m, 1], [0, 0, 1 - m, 0.5], [0, 0.5, 1 - m, 0.5]]
        if (o.side === "top") return [[0, 0, 1, m], [0, m, 0.5, 1 - m], [0.5, m, 0.5, 1 - m]]
        if (o.side === "bottom") return [[0, 1 - m, 1, m], [0, 0, 0.5, 1 - m], [0.5, 0, 0.5, 1 - m]]
        if (o.side === "center") return [[(1 - m) / 2, 0, m, 1], [0, 0, (1 - m) / 2, 1], [(1 + m) / 2, 0, (1 - m) / 2, 1]]
        return [[0, 0, m, 1], [m, 0, 1 - m, 0.5], [m, 0.5, 1 - m, 0.5]]
    }

    // A strip of columns, longer than the screen.
    if (layout === "scrolling") {
        var c = o.columnWidth === undefined ? 0.5 : o.columnWidth

        return [[(1 - c) / 2, 0, c, 1], [(1 - c) / 2 - c, 0, c, 1], [(1 + c) / 2, 0, c, 1]]
    }

    if (layout === "monocle")
        return [[0, 0, 1, 1]]

    var r = o.ratio === undefined ? 0.5 : o.ratio

    return [[0, 0, r, 1], [r, 0, 1 - r, 0.5], [r, 0.5, 1 - r, 0.5]]
}
