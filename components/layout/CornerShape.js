.pragma library

// The corners of the Island, its pills, popups and cards (Settings > Island >
// Shape). A corner is a quarter of a superellipse |a|^n + |b|^n = r^n: n = 2 is
// the circle every rounded rectangle has, more is a squircle, whose curve starts
// softly instead of all at once. Pure functions; assets/ui-shaders/corner.frag
// draws the same shapes.

// "round" is DynoShell as it was: plain rounded rectangles.
var STYLES = ["round", "squircle", "notch"]

function style(value) {
    return STYLES.indexOf(String(value)) >= 0 ? String(value) : "squircle"
}

function unit(value) {
    var n = Number(value)
    return isFinite(n) ? Math.max(0, Math.min(1, n)) : 0
}

// The exponent for a smoothness from 0 (a circle) to 1. It rises slowly at
// first: most of what the eye sees happens between 2 and 3.
function power(smoothness) {
    return 2 + 2.5 * Math.pow(unit(smoothness), 1.75)
}

// How much of its radius a corner cuts off along the diagonal (0.29 of it for
// a circle). It is what makes a corner look big or small.
function cut(n) {
    return 1 - Math.pow(2, -1 / n)
}

// How far a corner reaches along the edges so that it cuts off as much as a
// round corner with `radius`: a squircle has to start earlier to look the same
// size. Never more than half the shorter side.
function reach(radius, n, width, height) {
    var most = Math.max(0, Math.min(Number(width) || 0, Number(height) || 0)) / 2
    var wanted = Math.max(0, Number(radius) || 0) * cut(2) / cut(n)

    return Math.min(wanted, most)
}

// The other way: the round corner that looks like one with this reach. The
// shadow uses it (Qt draws shadows of rounded rectangles only).
function roundRadius(reachValue, n) {
    return Math.max(0, Number(reachValue) || 0) * cut(n) / cut(2)
}

// The shoulders of a notch follow its lower corners, two thirds of their size,
// and leave them their room.
var SHOULDER_MOST = 20

function shoulder(radius, height) {
    return Math.max(0, Math.min((Number(radius) || 0) * 2 / 3, (Number(height) || 0) / 3, SHOULDER_MOST))
}

// The corners of a shape on its way from a rectangle (hang 0) to a notch (1):
// how far the lower and the upper ones reach. `upper` below zero is the size of
// the shoulders. The lower corners of a notch may take all the height that its
// shoulders leave.
function corners(radius, n, width, height, hang) {
    var free = reach(radius, n, width, height)
    var amount = unit(hang)

    if (amount <= 0)
        return { lower: free, upper: free }

    var side = shoulder(radius, height)
    var wanted = Math.max(0, Number(radius) || 0) * cut(2) / cut(n)
    var most = Math.max(0, Math.min((Number(width) || 0) / 2, (Number(height) || 0) - side))
    var hanging = Math.min(wanted, most)

    return {
        lower: free + (hanging - free) * amount,
        upper: free + (-side - free) * amount
    }
}

// How far the edge is moved in at `along` (0 at the corner, `r` where the
// straight edge begins).
function edgeInset(along, r, n) {
    if (r <= 0 || along >= r)
        return 0

    var a = 1 - Math.max(0, along) / r
    return r * (1 - Math.pow(Math.max(0, 1 - Math.pow(a, n)), 1 / n))
}

function round(value) {
    return Math.round(value * 1000) / 1000
}

// Points of the curve around (0, 0) from (1, 0) to (0, 1), each a fourth of the
// turn further, and the control points between them, where the tangents meet.
var STEPS = 4

// The last one worked out: the radius of a card changes at every step of the
// Island's morph, the exponent only in Settings.
var lastCurve = { n: 0, steps: [] }

function curve(n) {
    if (lastCurve.n !== n)
        lastCurve = { n: n, steps: curveSteps(n) }

    return lastCurve.steps
}

function curveSteps(n) {
    var points = []

    for (var i = 0; i <= STEPS; ++i) {
        var turn = Math.PI / 2 * i / STEPS
        var a = i === STEPS ? 0 : Math.pow(Math.cos(turn), 1 / (n - 1))
        var b = i === 0 ? 0 : Math.pow(Math.sin(turn), 1 / (n - 1))
        var size = Math.pow(Math.pow(a, n) + Math.pow(b, n), 1 / n)

        a /= size
        b /= size

        // The tangent at (a, b) is every (x, y) with x p + y q = 1.
        points.push({ a: a, b: b, p: Math.pow(a, n - 1), q: Math.pow(b, n - 1) })
    }

    return points.slice(1).map(function (to, index) {
        var from = points[index]
        var det = from.p * to.q - from.q * to.p

        return { ca: (to.q - from.q) / det, cb: (from.p - to.p) / det, a: to.a, b: to.b }
    })
}

// The outline as an SVG path, for shapes that are filled with a gradient. Like
// the shader it can be needed at every step of the Island's morph, so it is one
// plain loop.
function path(x, y, width, height, radius, smoothness) {
    var w = Math.max(0, Number(width) || 0)
    var h = Math.max(0, Number(height) || 0)
    var n = power(smoothness)
    var r = reach(radius, n, w, h)
    var steps = n === 2 ? [] : curve(n)
    var text = "M" + round(x + r) + " " + round(y)

    // The corners, clockwise from the upper right one. (cx, cy) is the centre
    // of the curve; (ux, uy) and (-uy, ux) point from there to where it starts
    // and ends.
    for (var i = 0; i < 4; ++i) {
        var cx = i < 2 ? x + w - r : x + r
        var cy = i === 1 || i === 2 ? y + h - r : y + r
        var ux = i === 1 ? r : i === 3 ? -r : 0
        var uy = i === 0 ? -r : i === 2 ? r : 0

        text += " L" + round(cx + ux) + " " + round(cy + uy)

        if (n === 2)
            text += " A" + round(r) + " " + round(r) + " 0 0 1 " + round(cx - uy) + " " + round(cy + ux)

        for (var k = 0; k < steps.length; ++k) {
            var s = steps[k]
            text += " Q" + round(cx + ux * s.ca - uy * s.cb) + " " + round(cy + uy * s.ca + ux * s.cb)
                + " " + round(cx + ux * s.a - uy * s.b) + " " + round(cy + uy * s.a + ux * s.b)
        }
    }

    return text + " Z"
}
