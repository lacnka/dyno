.pragma library

// ========================================
// SPRING MOTION
// ========================================
//
// The pictures and popup headers move like a critically damped spring: the
// fastest motion that never overshoots. Its step response is
//
//     x(t) = 1 - (1 + w t) e^(-w t)
//
// and it is within EPSILON of the target once (1 + u) e^(-u) = EPSILON, with
// u = w t. Qt animations take a duration and an easing curve, so a spring is
// given to them as both: the duration from the distance travelled, the
// curve as the cubic Bezier closest to x(t) (fitted once, offline, by
// minimising the largest gap; tests/unit/spring.test.cjs measures it).

var EPSILON = 0.001

// u for EPSILON, by Newton's method on f(u) = (1 + u) e^(-u) - EPSILON.
function settleConstant(epsilon) {
    var target = epsilon || EPSILON
    var u = 5
    for (var i = 0; i < 40; i++) {
        var f = (1 + u) * Math.exp(-u) - target
        var df = -u * Math.exp(-u)
        u -= f / df
    }
    return u
}

var SETTLE = settleConstant(EPSILON)

// x at progress p (0..1 of the settle time).
function response(p) {
    var t = Math.max(0, Math.min(1, p)) * SETTLE
    return 1 - (1 + t) * Math.exp(-t)
}

// The cubic Bezier for Easing.BezierSpline: [x1, y1, x2, y2, 1, 1]. It never
// goes past the target (both y in 0..1) and is within 2.3% of x(t).
var CURVE = [0.291, 0.486, 0.031, 1.0, 1, 1]

// How long a move of `distance` pixels takes: proportional to the cube root
// of the distance (a long move is faster per pixel, as an eye expects),
// REFERENCE_MS at REFERENCE_PX, kept within MIN_MS..MAX_MS.
var REFERENCE_PX = 100
var REFERENCE_MS = 300
var MIN_MS = 150
var MAX_MS = 480

function duration(distance) {
    var d = Math.abs(Number(distance) || 0)
    var ms = REFERENCE_MS * Math.cbrt(d / REFERENCE_PX)
    return Math.round(Math.max(MIN_MS, Math.min(MAX_MS, ms)))
}

// The duration of the spring with angular frequency w (1/s).
function durationFor(w) {
    return Math.round(SETTLE / Math.max(1e-3, w) * 1000)
}
