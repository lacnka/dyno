.pragma library

// ========================================
// EDGE FADE: SCROLL-EDGE MASK GEOMETRY (R57)
// ========================================
//
// A scrolling view dissolves at an edge only while more content lies past
// it, and the fade grows with the distance to that end (0 at the end itself,
// the full length `fade` pixels before it), so it never pops in. Pure and
// unit-tested (tests/unit/edge-fade.test.cjs); ScrollEdgeMask draws it.
//
// Lengths are along the scroll axis: `content` is the content length,
// `view` the visible length, `offset` how far it is scrolled from the start.

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value))
}

function finite(value) {
    var n = Number(value)
    return isFinite(n) ? n : 0
}

// The fade at one edge, `distance` pixels before the content ends there.
// Never more than half the view, so the two fades cannot overlap.
function fadeLength(distance, fade, view) {
    var size = Math.max(1, finite(fade))
    return clamp(finite(distance) / size, 0, 1) * Math.min(size, Math.max(0, finite(view)) / 2)
}

// Does the content overflow (by more than a rounding pixel)?
function overflows(content, view) {
    return finite(content) > finite(view) + 1
}

// { start, end }: the fade lengths at both edges.
function edges(content, view, offset, fade) {
    if (!overflows(content, view))
        return { start: 0, end: 0 }

    var scrolled = clamp(finite(offset), 0, finite(content) - finite(view))

    return {
        start: fadeLength(scrolled, fade, view),
        end: fadeLength(finite(content) - finite(view) - scrolled, fade, view)
    }
}

// The four gradient stops of the alpha mask along the axis: positions
// (0..1) and alphas (1 = shown). `strength` is how transparent the very
// edge becomes. An edge without a fade stays fully shown.
function stops(startFade, endFade, view, strength) {
    var length = Math.max(1, finite(view))
    var s = clamp(finite(strength), 0, 1)

    return [
        { position: 0, alpha: startFade > 0 ? 1 - s : 1 },
        { position: Math.min(0.5, Math.max(0, startFade) / length), alpha: 1 },
        { position: Math.max(0.5, 1 - Math.max(0, endFade) / length), alpha: 1 },
        { position: 1, alpha: endFade > 0 ? 1 - s : 1 }
    ]
}

// The offset that shows the item from `itemStart` to `itemEnd` clear of the
// fades: a selection moved with the keyboard never sits in a half-faded
// edge. At the very ends there is no fade, so the item may touch the edge.
// Returns the current offset when the item is already clear.
function clearOffset(itemStart, itemEnd, view, offset, content, fade) {
    var longest = Math.max(0, finite(content) - finite(view))
    var current = clamp(finite(offset), 0, longest)
    var margin = Math.min(Math.max(0, finite(fade)), finite(view) / 2)
    var start = finite(itemStart)
    var end = finite(itemEnd)
    var next = current

    if (start - next < margin)
        next = start - margin
    else if (end - next > finite(view) - margin)
        next = end - finite(view) + margin

    return clamp(next, 0, longest)
}
