.pragma library

// Picks one accent colour from artwork pixels, and makes it readable on a
// given surface. Pure; unit-tested with Node (tests/unit/color-extract.test.cjs).
// The QML side (components/theme/MediaAccentExtractor.qml) only feeds it the
// RGBA bytes of a small copy of the cover image.

var HUE_BINS = 18

function rgbToHsv(r, g, b) {
    var max = Math.max(r, g, b)
    var min = Math.min(r, g, b)
    var delta = max - min
    var h = 0

    if (delta > 0) {
        if (max === r)
            h = ((g - b) / delta) % 6
        else if (max === g)
            h = (b - r) / delta + 2
        else
            h = (r - g) / delta + 4

        h *= 60
        if (h < 0)
            h += 360
    }

    return { h: h, s: max === 0 ? 0 : delta / max, v: max / 255 }
}

// `data`: flat RGBA bytes (array or typed array). Returns { r, g, b } (0-255)
// of the dominant vivid colour, or null when the image has none (greyscale,
// almost black or white, fully transparent, empty).
function dominant(data) {
    if (!data || data.length < 4)
        return null

    var bins = []
    for (var k = 0; k < HUE_BINS; ++k)
        bins.push({ w: 0, r: 0, g: 0, b: 0 })

    var pixels = Math.floor(data.length / 4)
    var total = 0

    for (var i = 0; i < pixels; ++i) {
        var r = data[i * 4]
        var g = data[i * 4 + 1]
        var b = data[i * 4 + 2]
        var a = data[i * 4 + 3]

        if (a < 128)
            continue

        var hsv = rgbToHsv(r, g, b)

        // Near-black, near-white and grey pixels carry no hue.
        if (hsv.v < 0.18 || hsv.s < 0.2)
            continue

        var weight = hsv.s * hsv.s * (0.4 + 0.6 * hsv.v)
        var bin = Math.min(HUE_BINS - 1, Math.floor(hsv.h / (360 / HUE_BINS)))

        bins[bin].w += weight
        bins[bin].r += r * weight
        bins[bin].g += g * weight
        bins[bin].b += b * weight
        total += weight
    }

    // Too little colour: less than about 3 % of the image is vivid.
    if (total < pixels * 0.03 * 0.15)
        return null

    // Neighbouring hues help each other, so one colour is not split in two.
    var best = -1
    var bestScore = 0

    for (var j = 0; j < HUE_BINS; ++j) {
        var left = bins[(j + HUE_BINS - 1) % HUE_BINS].w
        var right = bins[(j + 1) % HUE_BINS].w
        var score = bins[j].w + 0.5 * (left + right)

        if (score > bestScore) {
            bestScore = score
            best = j
        }
    }

    if (best < 0 || bins[best].w <= 0)
        return null

    return {
        r: Math.round(bins[best].r / bins[best].w),
        g: Math.round(bins[best].g / bins[best].w),
        b: Math.round(bins[best].b / bins[best].w)
    }
}

// =================================
// READABILITY
// =================================

function channel(value) {
    var c = value / 255
    return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4)
}

function luminance(rgb) {
    return 0.2126 * channel(rgb.r) + 0.7152 * channel(rgb.g) + 0.0722 * channel(rgb.b)
}

function contrast(a, b) {
    var la = luminance(a)
    var lb = luminance(b)

    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)
}

function hexToRgb(hex) {
    var m = /^#?([0-9a-fA-F]{6})$/.exec(String(hex || "").trim())

    if (!m)
        return null

    return {
        r: parseInt(m[1].substring(0, 2), 16),
        g: parseInt(m[1].substring(2, 4), 16),
        b: parseInt(m[1].substring(4, 6), 16)
    }
}

function rgbToHex(rgb) {
    function two(v) {
        var s = Math.max(0, Math.min(255, Math.round(v))).toString(16)
        return s.length < 2 ? "0" + s : s
    }

    return "#" + two(rgb.r) + two(rgb.g) + two(rgb.b)
}

function mixRgb(a, b, t) {
    return {
        r: a.r + (b.r - a.r) * t,
        g: a.g + (b.g - a.g) * t,
        b: a.b + (b.b - a.b) * t
    }
}

// Moves `rgb` towards white (on a dark surface) or black (on a light one),
// keeping its hue, until it reaches `minimum` contrast against `surface`.
// Saturation is reduced a little first so loud covers do not glare.
function readableOn(rgb, surfaceHex, minimum) {
    var surface = hexToRgb(surfaceHex)

    if (!rgb || !surface)
        return null

    var target = Number(minimum) > 0 ? Number(minimum) : 4.5
    var towards = luminance(surface) < 0.4
        ? { r: 255, g: 255, b: 255 }
        : { r: 0, g: 0, b: 0 }

    // Tone down very saturated covers.
    var grey = (rgb.r + rgb.g + rgb.b) / 3
    var current = mixRgb(rgb, { r: grey, g: grey, b: grey }, 0.12)

    for (var step = 0; step <= 20; ++step) {
        var candidate = mixRgb(current, towards, step / 20)

        if (contrast(candidate, surface) >= target)
            return rgbToHex(candidate)
    }

    return rgbToHex(towards)
}

// Dominant colour of the pixels, readable on `surfaceHex`; "" when none.
function accentFor(data, surfaceHex, minimum) {
    var picked = dominant(data)

    if (!picked)
        return ""

    return readableOn(picked, surfaceHex, minimum) || ""
}
