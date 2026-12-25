.pragma library

// Timeline of the lock screen animation. Every visible value is a function of
// two numbers, so any frame can be computed, tested and rendered:
//
//   t  lock progress   0 = the desktop as it was, 1 = fully locked
//   u  unlock progress 0 = locked, 1 = the desktop again (only used once t = 1)
//
// Lock (LOCK_MS): the Island shrinks into a round pill and a padlock appears
// whose shackle snaps shut; the desktop blurs and zooms in slightly; the clock
// drops in with a spring, then the user and the password field rise in.
// Unlock (UNLOCK_MS): the shackle pops open, the clock and the password field
// slide up and fade, the blur clears and the pill grows back into the Island.
// Pure and unit-tested (tests/unit/lock-motion.test.cjs).

var LOCK_MS = 950
var UNLOCK_MS = 820
var SHAKE_MS = 520

// Distances in pixels (before the content scale).
var CLOCK_DROP = 70
var CLOCK_RISE = 90
var LOWER_RISE_IN = 40
var LOWER_RISE_OUT = 60
var SHAKE_AMPLITUDE = 14
var BACKDROP_ZOOM = 0.05

function clamp01(x) {
    return x <= 0 ? 0 : x >= 1 ? 1 : x
}

// Progress of `t` inside [start, end], 0..1.
function seg(t, start, end) {
    return clamp01((t - start) / (end - start))
}

function outCubic(x) {
    var p = 1 - clamp01(x)
    return 1 - p * p * p
}

function inCubic(x) {
    var p = clamp01(x)
    return p * p * p
}

function inOutCubic(x) {
    var p = clamp01(x)
    return p < 0.5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2
}

// Overshoots the end and settles back (s = how far).
function outBack(x, s) {
    var p = clamp01(x) - 1
    var k = s === undefined ? 1.70158 : s
    return 1 + p * p * ((k + 1) * p + k)
}

// Damped spring from 0 to 1: passes 1, swings back and settles. Exactly 0 at
// the start and exactly 1 at the end, so a finished animation never sits off
// its target. `damping` controls how fast it settles, `frequency` how often it
// swings.
function spring(x, damping, frequency) {
    var p = clamp01(x)

    if (p === 0 || p === 1)
        return p

    var d = damping === undefined ? 6.5 : damping
    var f = frequency === undefined ? 11 : frequency

    return 1 - Math.exp(-d * p) * Math.cos(f * p)
}

// 0 -> 1 -> 0 hump.
function bump(x) {
    return Math.sin(Math.PI * clamp01(x))
}

function lerp(a, b, k) {
    return a + (b - a) * k
}

// Values of a fully locked screen.
function lockedFrame() {
    return lockFrame(1)
}

function lockFrame(t) {
    var clock = spring(seg(t, 0.22, 1.0))
    var lower = spring(seg(t, 0.38, 1.0))
    var blur = outCubic(seg(t, 0.0, 0.5))

    return {
        pill: spring(seg(t, 0.0, 0.55), 7, 9),
        islandContent: 1 - outCubic(seg(t, 0.0, 0.18)),
        padlock: outCubic(seg(t, 0.10, 0.32)),
        shackle: Math.max(-0.08, outBack(seg(t, 0.30, 0.55), 2.2)),
        padlockScale: 1 + 0.12 * bump(seg(t, 0.48, 0.68)),
        blur: blur,
        backdropScale: 1 + BACKDROP_ZOOM * outCubic(seg(t, 0.0, 0.6)),
        clockY: -CLOCK_DROP * (1 - clock),
        clockOpacity: outCubic(seg(t, 0.22, 0.5)),
        clockScale: 0.9 + 0.1 * clock,
        lowerY: LOWER_RISE_IN * (1 - lower),
        lowerOpacity: outCubic(seg(t, 0.38, 0.62)),
        chrome: outCubic(seg(t, 0.5, 0.8))
    }
}

function unlockFrame(u) {
    var f = lockedFrame()
    var clock = inCubic(seg(u, 0.18, 0.62))
    var lower = inCubic(seg(u, 0.12, 0.55))

    f.shackle = 1 - outBack(seg(u, 0.0, 0.28), 1.8)
    f.padlockScale = 1 + 0.1 * bump(seg(u, 0.0, 0.25))
    f.clockY = -CLOCK_RISE * clock
    f.clockOpacity = 1 - clock
    f.clockScale = 1 - 0.04 * clock
    f.lowerY = -LOWER_RISE_OUT * lower
    f.lowerOpacity = 1 - lower
    f.chrome = 1 - outCubic(seg(u, 0.1, 0.4))
    // The blur, the zoom and the pill finish before the end, and the Island's
    // own content (clock, logo) fades back into the pill over the last part,
    // so the pill is never left empty while the surface is still shown.
    f.blur = 1 - inOutCubic(seg(u, 0.25, 0.75))
    f.backdropScale = 1 + BACKDROP_ZOOM * (1 - outCubic(seg(u, 0.25, 0.8)))
    f.pill = 1 - spring(seg(u, 0.4, 0.95), 7, 9)
    f.padlock = 1 - outCubic(seg(u, 0.4, 0.57))
    f.islandContent = outCubic(seg(u, 0.72, 0.95))

    return f
}

// The frame for both progress values: the unlock only starts once locked.
function frame(t, u) {
    return u > 0 ? unlockFrame(u) : lockFrame(t)
}

// How much of the cover over the Island in the desktop copy (and of the
// pill's own shadow) shows, for a blur of 0..1: none on a sharp desktop,
// where the copy shows as it is, full once the blur is strong enough to
// soften the cover's edges (it lies under the same blur; with a weaker blur
// its edges showed as a box around the Island).
var COVER_FADE_BLUR = 0.3

function coverStrength(blur) {
    var p = clamp01(blur / COVER_FADE_BLUR)
    return p * p * (3 - 2 * p)
}

// Horizontal offset of the password field after a wrong password (s: 0..1).
function shakeOffset(s) {
    var p = clamp01(s)
    return SHAKE_AMPLITUDE * (1 - p) * Math.sin(6 * Math.PI * p)
}

// Round lock pill for an Island of `height`: as tall as the Island, a little
// wider than tall.
function lockPillSize(height) {
    var h = Math.max(1, height)
    return { w: Math.round(h + 22), h: h }
}

// Pill geometry between an Island shape (`from`: {x, y, w, h, r}, morph 0)
// and the lock pill (morph 1). The lock pill takes the place of the resting
// Island (`rest`): same centre, same height. `from` is where the Island is when
// the lock starts (it may be an open popup) or, for the unlock, `rest` itself.
// A notch, which has no room above it, says where its lock pill goes instead
// (`rest.lockY`, `rest.lockH`).
// A spring may carry `morph` a little past 0 or 1; the pill then never gets
// narrower than tall and its radius never passes half its height.
function pillRect(from, rest, morph) {
    var target = lockPillSize(rest.lockH || rest.h)
    var fromCx = from.x + from.w / 2
    var fromCy = from.y + from.h / 2
    var restCx = rest.x + rest.w / 2
    var restCy = rest.lockH ? rest.lockY + rest.lockH / 2 : rest.y + rest.h / 2

    var h = Math.max(1, lerp(from.h, target.h, morph))
    var w = Math.max(h, lerp(from.w, target.w, morph))
    var r = Math.min(lerp(from.r, target.h / 2, morph), h / 2, w / 2)
    var cx = lerp(fromCx, restCx, morph)
    var cy = lerp(fromCy, restCy, morph)

    return { x: cx - w / 2, y: cy - h / 2, w: w, h: h, r: Math.max(0, r) }
}
