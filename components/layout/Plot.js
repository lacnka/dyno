.pragma library

// ========================================
// PLOT: GEOMETRY FOR SMALL GRAPHICS
// ========================================
//
// Rings, gauges, clock hands and axis ticks, by trigonometry. Angles are in
// degrees, 0 at twelve o'clock and growing clockwise (as a clock and a gauge
// read); screen y grows downwards.

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value))
}

// The point at `angle` on a circle of radius r around (cx, cy).
function polar(cx, cy, r, angle) {
    var rad = (angle - 90) * Math.PI / 180
    return { x: cx + r * Math.cos(rad), y: cy + r * Math.sin(rad) }
}

// Qt's arcs (PathAngleArc, Canvas arc) count from three o'clock; ours from
// twelve. Both grow clockwise on screen.
function qtAngle(angle) {
    return angle - 90
}

// The sweep of a gauge that fills `fraction` of `span` degrees.
function sweep(fraction, span) {
    return clamp(Number(fraction) || 0, 0, 1) * (span === undefined ? 360 : span)
}

// Where a gauge of `span` degrees starts so it is symmetric about the bottom
// (span 270 starts at 225, i.e. seven-thirty).
function gaugeStart(span) {
    return 180 + (360 - span) / 2
}

// Length of an arc: r * angle in radians.
function arcLength(r, angle) {
    return r * Math.abs(angle) * Math.PI / 180
}

// Hands of an analog clock at hours:minutes:seconds, in degrees.
function clockHands(hours, minutes, seconds) {
    var s = seconds || 0
    var m = (minutes || 0) + s / 60
    var h = (hours % 12) + m / 60
    return { hour: h * 30, minute: m * 6, second: s * 6 }
}

// `count` points in the unit square spread evenly without a grid: x steps by
// the golden ratio's fractional part (the most irrational step, so no two
// points line up), y by equal rows (a Kronecker / Fibonacci lattice).
var PHI_FRACTION = (Math.sqrt(5) - 1) / 2

function goldenSpots(count) {
    var spots = []
    var n = Math.max(0, Math.floor(count))
    for (var i = 0; i < n; i++) {
        var x = (0.5 + (i + 1) * PHI_FRACTION) % 1
        spots.push({ x: x, y: (i + 0.5) / n })
    }
    return spots
}
