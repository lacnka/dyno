.pragma library

// =========================================
// UNIVERSAL LAYOUT MATHEMATICS
// =========================================

var SAFE_MAX = 1000000000

var EPSILON = 0.0001

// =========================================
// 1. SAFE NUMBERS & CONSTRAINTS
// =========================================

function numberOr(value, fallback) {
    var result = Number(value)

    return isFinite(result)
        ? result
        : fallback
}

function clamp(value, minimum, maximum) {
    var min = Math.max(0, numberOr(minimum, 0))
    var max = Math.max(min, numberOr(maximum, SAFE_MAX))
    var current = numberOr(value, min)

    return Math.max(min, Math.min(current, max))
}

// =========================================
// 2. CONCENTRIC CORNER RADIUS
// =========================================

function concentricRadius(
    parentRadius,
    inset,
    childWidth,
    childHeight
) {
    var radius = Math.max(0, numberOr(parentRadius, 0) - Math.max(0, numberOr(inset, 0)))

    // A rounded rectangle radius cannot exceed
    // half of its smallest dimension.

    if (
        typeof childWidth !== "undefined"
        && typeof childHeight !== "undefined"
    ) {
        var width = Math.max(0, numberOr(childWidth, 0))

        var height = Math.max(0, numberOr(childHeight, 0))

        radius = Math.min(radius, Math.min(width, height) / 2)
    }

    return radius
}

// =========================================
// 2 (cont.). NESTED CARD RADIUS
// =========================================
//
// A rounded card inside a rounded surface keeps its corners concentric:
// radius = outer radius - inset. When that sum gets small (a big gap, a
// small outer corner) the card would look square, so cards never go below
// CARD_RADIUS_FLOOR and the rows, chips and buttons inside a card never go
// below ROW_RADIUS_FLOOR. Capsules do not use this.

var CARD_RADIUS_FLOOR = 14
var ROW_RADIUS_FLOOR = 10

function nestedRadius(outer, inset, floor) {
    var minimum = Math.max(0, numberOr(floor, CARD_RADIUS_FLOOR))
    var radius = numberOr(outer, NaN)
        - Math.max(0, numberOr(inset, 0))

    return isFinite(radius)
        ? Math.max(minimum, radius)
        : minimum
}

// A row, chip or button inside a card.
function rowRadius(outer, inset) {
    return nestedRadius(outer, inset, ROW_RADIUS_FLOOR)
}

// At least `floor`, but never more than half the shape's smaller side, so a
// short row becomes a capsule instead of a blob.
function floorRadius(radius, floor, width, height) {
    var result = Math.max(Math.max(0, numberOr(floor, 0)), Math.max(0, numberOr(radius, 0)))

    if (typeof width !== "undefined" && typeof height !== "undefined")
        result = Math.min(result, Math.min(Math.max(0, numberOr(width, 0)), Math.max(0, numberOr(height, 0))) / 2)

    return result
}


// =========================================
// 2A. CONCENTRIC POPUP CONTENT PADDING
// =========================================
//
// Effective radius = parent radius - outer inset
//
// Content padding = clamp(
//     effective radius * ratio,
//     minimum padding,
//     maximum padding
// )
//
// All four edges use the same calculated inset.

function concentricPadding(
    parentRadius,
    outerInset,
    ratio,
    minimum,
    maximum,
    availableWidth,
    availableHeight
) {
    var effectiveRadius = Math.max(0, numberOr(parentRadius, 0) - Math.max(0, numberOr(outerInset, 0)))

    var minPadding = Math.max(0, numberOr(minimum, 0))

    var maxPadding = Math.max(minPadding, numberOr(maximum, minPadding))

    // Keep padding proportional to the available surface.
    if (
        typeof availableWidth !== "undefined"
        && typeof availableHeight !== "undefined"
    ) {
        var dimensionLimit =
            Math.min(Math.max(0, numberOr(availableWidth, 0)), Math.max(0, numberOr(availableHeight, 0))) * 0.25

        minPadding = Math.min(minPadding, dimensionLimit)

        maxPadding = Math.max(minPadding, Math.min(maxPadding, dimensionLimit))
    }

    var desiredPadding = effectiveRadius * clamp(ratio, 0, 1)

    return clamp(Math.max(minPadding, desiredPadding), minPadding, maxPadding)
}


// Capsule radius based on actual dimensions.

function capsuleRadius(width, height) {
    return Math.max(0, Math.min(numberOr(width, 0), numberOr(height, 0)) / 2)
}

// Radius generated from font metrics and padding.

function pillRadius(lineHeight, verticalPadding) {
    var line = Math.max(0, numberOr(lineHeight, 0))
    var padding = Math.max(0, numberOr(verticalPadding, 0))

    return padding + line / 2
}

// =========================================
// 3. OPTICAL SPACING
// =========================================

// Video formula:
//
// gap = max(py, px - (lh - cap) / 2)

function opticalGap(
    horizontalPadding,
    verticalPadding,
    lineHeight,
    capitalHeight
) {
    var px = Math.max(0, numberOr(horizontalPadding, 0))
    var py = Math.max(0, numberOr(verticalPadding, 0))

    var line = Math.max(0, numberOr(lineHeight, 0))

    var cap = clamp(capitalHeight, 0, line)

    var correction = Math.max(0, (line - cap) / 2)

    return Math.max(py, px - correction)
}

// Video formula:
//
// icon margin-inline-start = py - px

function opticalStartCompensation(
    verticalPadding,
    horizontalPadding
) {
    return numberOr(verticalPadding, 0)
        - numberOr(horizontalPadding, 0)
}

// Video formula:
//
// label margin-inline-end =
// r * (1 - PI / 4) * (r / pillRadius)

function opticalEndCompensation(
    cornerRadius,
    pillRadiusValue
) {
    var pill = Math.max(EPSILON, numberOr(pillRadiusValue, 0))

    var radius = clamp(cornerRadius, 0, pill)

    return radius
        * (1 - Math.PI / 4)
        * (radius / pill)
}


// =========================================
// 3A. COMPLETE VIDEO PILL GEOMETRY
// =========================================

function pillGeometry(
    fontPixelSize,
    lineHeight,
    capitalHeight,
    verticalPaddingEm,
    horizontalPaddingEm
) {
    var em = Math.max(0, numberOr(fontPixelSize, 0))

    // Video: py = 0.5em, px = 1em.
    var py = em * Math.max(0, numberOr(verticalPaddingEm, 0.5))

    var px = em * Math.max(0, numberOr(horizontalPaddingEm, 1.0))

    // Actual font measurements.
    var lh = Math.max(0, numberOr(lineHeight, 0))

    var cap = clamp(capitalHeight, 0, lh)

    // Parent pill.
    var height = lh + 2 * py
    var parentRadius = pillRadius(lh, py)

    // Child icon.
    var iconSize = lh
    var iconInset = py

    // True concentric relationship:
    // parentRadius - iconInset = iconRadius.

    var iconRadius = concentricRadius(parentRadius, iconInset, iconSize, iconSize)

    // Optical text spacing.
    var gap = opticalGap(px, py, lh, cap)

    // Logical start compensation.
    var startCompensation = opticalStartCompensation(py, px)

    // Optical edge compensation.
    var edgeCompensation = opticalEndCompensation(parentRadius, parentRadius)

    return {
        verticalPadding: py,
        horizontalPadding: px,

        lineHeight: lh,
        capitalHeight: cap,

        pillHeight: height,
        pillRadius: parentRadius,

        iconSize: iconSize,
        iconInset: iconInset,
        iconRadius: iconRadius,

        contentGap: gap,

        iconStartCompensation: startCompensation,
        endEdgeCompensation: edgeCompensation
    }
}



// =========================================
// 6. OPTICAL VERTICAL BALANCE
// =========================================
//
// A text box is taller than its glyphs. Capital letters sit between the
// baseline and the cap height, so the *visible* gap above and below stacked
// content differs from the gap between the boxes (the same slack that
// opticalGap() compensates horizontally).
//
// Distance from the top of a text box to the top of its capitals, for a
// line box of `boxHeight` whose text line is `lineHeight` tall with the given
// `ascent` (the line is centred in the box).
function capTopGap(boxHeight, lineHeight, ascent, capitalHeight) {
    var box = Math.max(0, numberOr(boxHeight, 0))
    var line = Math.max(0, numberOr(lineHeight, 0))
    var baseline = (box - line) / 2 + Math.max(0, numberOr(ascent, 0))

    return Math.max(0, baseline - Math.max(0, numberOr(capitalHeight, 0)))
}

// Distance from the baseline to the bottom of the text box (capitals have no
// descender, so the baseline is the visible bottom edge).
function baselineBottomGap(boxHeight, lineHeight, ascent) {
    var box = Math.max(0, numberOr(boxHeight, 0))
    var line = Math.max(0, numberOr(lineHeight, 0))
    var baseline = (box - line) / 2 + Math.max(0, numberOr(ascent, 0))

    return Math.max(0, box - baseline)
}

// Centred content whose visible top gap is `topGap` and bottom gap is
// `bottomGap` must move up by half of the difference (down when negative)
// so both visible gaps become equal.
function opticalBalanceOffset(topGap, bottomGap) {
    return (numberOr(topGap, 0) - numberOr(bottomGap, 0)) / 2
}

// Cover (circle) and waveform that sit on the ends of a pill of `height`.
// `padding` is the gap between the cover and the surface edge (top, bottom
// and side), so the circle stays concentric with the rounded end.
//   art      cover diameter
//   leading  width from the surface edge to the content, cover included
//   trailing width from the content to the surface edge, waveform included
//   waveHeight tallest waveform bar
function mediaDecor(height, padding, gap, trailingPad, waveWidth) {
    var box = Math.max(0, numberOr(height, 0))
    var edge = Math.max(0, Math.min(numberOr(padding, 0), (box - 8) / 2))
    var space = Math.max(0, numberOr(gap, 0))
    var wave = Math.max(0, numberOr(waveWidth, 0))
    var art = Math.max(0, box - edge * 2)

    return {
        padding: edge,
        art: art,
        leading: edge + art + space,
        trailing: space + wave + Math.max(0, numberOr(trailingPad, 0)),
        waveHeight: Math.round(art * 0.8)
    }
}

// =========================================
// CONCENTRIC PILL ROWS (R59)
// =========================================

// A row of round-ended items inside a capsule of `height`: the first and last
// item's round end shares its centre with the capsule's round end, so the air
// between an end item and the capsule edge is (height - item height) / 2.
// Items between them are `gap` apart (visible edge to visible edge).
//   items  [{ width, height }] visible sizes, left to right
//   gap    visible gap between neighbours
// Returns { lead, trail, width, x: [left edge of each item] }.
function concentricRow(height, items, gap) {
    var h = Math.max(0, numberOr(height, 0))
    var list = Array.isArray(items) ? items : []
    var space = Math.max(0, numberOr(gap, 0))
    var xs = []

    if (list.length === 0)
        return { lead: 0, trail: 0, width: 0, x: xs }

    var size = function (item, key) {
        return Math.max(0, Math.min(h, numberOr(item && item[key], 0)))
    }

    var lead = (h - size(list[0], "height")) / 2
    var trail = (h - size(list[list.length - 1], "height")) / 2
    var x = lead

    for (var i = 0; i < list.length; ++i) {
        xs.push(x)
        x += Math.max(0, numberOr(list[i] && list[i].width, 0))
        if (i < list.length - 1)
            x += space
    }

    return { lead: lead, trail: trail, width: x + trail, x: xs }
}

// Natural height of the system dashboard: every row has a fixed height except
// the gauge row, which is as tall as a gauge cell is wide (within limits), so
// the popup is exactly as tall as its content.
//   rows = [ { count, height } ... ] extra fixed rows are summed as given.
function dashboardLayout(width, padding, spacing, header, identity, live, infoRowHeight, infoRows) {
    var pad = Math.max(0, numberOr(padding, 0))
    var gap = Math.max(0, numberOr(spacing, 0))
    var inner = Math.max(0, numberOr(width, 0) - pad * 2)
    var cell = (inner - gap * 2) / 3
    var gauge = Math.max(130, Math.min(190, Math.round(cell)))
    var rows = Math.max(0, Math.round(numberOr(infoRows, 0)))
    var info = rows * Math.max(0, numberOr(infoRowHeight, 0)) + Math.max(0, rows - 1) * gap

    // Column children: header, identity, gauges, live metrics, hardware grid.
    var height = pad * 2
        + Math.max(0, numberOr(header, 0))
        + Math.max(0, numberOr(identity, 0))
        + gauge
        + Math.max(0, numberOr(live, 0))
        + info
        + gap * 4

    return { gauge: gauge, height: height }
}

// Opacity of content that appears while a surface morph runs. Nothing shows
// before the morph reaches `start`; from there the content fades in and is
// fully visible when the morph reaches its target (progress 1). Smoothstep, so
// both ends have no kink. `progress` above 1 (spring overshoot) stays at 1.
function revealWindow(progress, start) {
    var from = Math.max(0, Math.min(0.99, numberOr(start, 0)))
    var t = Math.max(0, Math.min(1, (numberOr(progress, 0) - from) / (1 - from)))

    return t * t * (3 - 2 * t)
}

// Cover geometry between rest (progress 0) and hovered (progress 1). Hovered,
// the cover is as tall as the text block next to it (clock + date) and keeps
// the same margin to the top, bottom and left edge of the surface.
function mediaCover(progress, restArt, restEdge, hoverArt, hoverEdge) {
    var p = clamp(progress, 0, 1)
    var art0 = Math.max(0, numberOr(restArt, 0))
    var edge0 = Math.max(0, numberOr(restEdge, 0))

    return {
        art: art0 + (Math.max(0, numberOr(hoverArt, art0)) - art0) * p,
        edge: edge0 + (Math.max(0, numberOr(hoverEdge, edge0)) - edge0) * p
    }
}

// Corner radius of the hovered idle surface. The compact idle surface is a
// pill (radius = half its height). Hovered, the surface is a rounded
// rectangle that stays concentric with the element nearest to its corners:
// the radius of that element plus its distance to the edge (inner radius +
// inset = outer radius, the rule used for every nested popup). Both cases keep
// the same distance `inset` to the edge (scaled with the content):
//   with media     the cover, a rounded square `cover` tall with corner ratio
//                  `coverRatio`
//   without media  the header row (logo + clock), a pill `header` tall
// The result never exceeds half of the surface's smaller side (a plain pill).
function hoverSurfaceRadius(media, scale, header, inset, cover, coverRatio, width, height) {
    var s = Math.max(1, numberOr(scale, 1))
    var reference

    if (media)
        reference = Math.max(0, Math.min(0.5, numberOr(coverRatio, 0.5))) * Math.max(0, numberOr(cover, 0)) * s
    else
        reference = Math.max(0, numberOr(header, 0)) * s / 2

    var edge = Math.max(0, numberOr(inset, 0)) * s
    var limit = Math.min(Math.max(0, numberOr(width, 0)), Math.max(0, numberOr(height, 0))) / 2

    return Math.max(0, Math.min(reference + edge, limit))
}

// Is the point (x, y), measured from the top-left corner of a rounded
// rectangle with corner radius `radius`, inside it? Only the corner region
// needs the circle test. Used to check that content never touches the arc.
function insideCorner(x, y, radius) {
    var r = Math.max(0, numberOr(radius, 0))
    var px = numberOr(x, 0)
    var py = numberOr(y, 0)

    if (px >= r || py >= r)
        return px >= 0 && py >= 0

    var dx = r - px
    var dy = r - py

    return dx * dx + dy * dy <= r * r
}
