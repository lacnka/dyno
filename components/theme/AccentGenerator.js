.pragma library

// ========================================
// ACCENT GENERATOR
// ========================================
//
// Builds the six accent tokens of a palette (see PaletteCatalog) from one
// hue and chroma in OKLCH, a perceptual colour space: every generated theme
// has its tones at the same perceived lightness, so a yellow theme is as
// readable as a blue one. Colours outside sRGB are brought in by lowering
// the chroma, never by clipping a channel (which would shift the hue).
//
// Pure and unit-tested (tests/unit/palette-catalog.test.cjs checks the
// contrast of every generated token pair).

// ---------- sRGB <-> OKLab (Björn Ottosson's matrices) ----------

function toLinear(c) {
    return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4)
}

function fromLinear(c) {
    return c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055
}

function linearToOklab(r, g, b) {
    var l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    var m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    var s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)

    return {
        L: 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
        a: 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        b: 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    }
}

function oklabToLinear(L, a, b) {
    var l = Math.pow(L + 0.3963377774 * a + 0.2158037573 * b, 3)
    var m = Math.pow(L - 0.1055613458 * a - 0.0638541728 * b, 3)
    var s = Math.pow(L - 0.0894841775 * a - 1.2914855480 * b, 3)

    return {
        r: 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        g: -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        b: -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    }
}

function parseHex(hex) {
    var m = /^#?([0-9a-fA-F]{6})$/.exec(String(hex || "").trim())

    if (!m)
        return null

    var n = parseInt(m[1], 16)

    return { r: (n >> 16) & 255, g: (n >> 8) & 255, b: n & 255 }
}

function hex2(v) {
    var n = Math.max(0, Math.min(255, Math.round(v * 255)))

    return (n < 16 ? "0" : "") + n.toString(16).toUpperCase()
}

// { L, C, h } (h in degrees, 0-360) for "#RRGGBB", or null.
function hexToOklch(hex) {
    var rgb = parseHex(hex)

    if (!rgb)
        return null

    var lab = linearToOklab(toLinear(rgb.r / 255), toLinear(rgb.g / 255), toLinear(rgb.b / 255))
    var h = Math.atan2(lab.b, lab.a) * 180 / Math.PI

    return { L: lab.L, C: Math.sqrt(lab.a * lab.a + lab.b * lab.b), h: h < 0 ? h + 360 : h }
}

function inGamut(c) {
    var e = 0.0001

    return c.r >= -e && c.r <= 1 + e && c.g >= -e && c.g <= 1 + e && c.b >= -e && c.b <= 1 + e
}

// "#RRGGBB" for an OKLCH colour, lowering the chroma until it fits in sRGB.
function oklchToHex(L, C, h) {
    var rad = h * Math.PI / 180
    var chroma = Math.max(0, C)
    var lin = oklabToLinear(L, chroma * Math.cos(rad), chroma * Math.sin(rad))

    if (!inGamut(lin)) {
        var lo = 0
        var hi = chroma

        for (var i = 0; i < 24; ++i) {
            var mid = (lo + hi) / 2
            var test = oklabToLinear(L, mid * Math.cos(rad), mid * Math.sin(rad))

            if (inGamut(test))
                lo = mid
            else
                hi = mid
        }

        lin = oklabToLinear(L, lo * Math.cos(rad), lo * Math.sin(rad))
    }

    return "#" + hex2(fromLinear(Math.max(0, Math.min(1, lin.r))))
        + hex2(fromLinear(Math.max(0, Math.min(1, lin.g))))
        + hex2(fromLinear(Math.max(0, Math.min(1, lin.b))))
}

// ---------- contrast (WCAG 2) ----------

function luminance(hex) {
    var rgb = parseHex(hex)

    if (!rgb)
        return 0

    return 0.2126 * toLinear(rgb.r / 255) + 0.7152 * toLinear(rgb.g / 255) + 0.0722 * toLinear(rgb.b / 255)
}

function contrast(a, b) {
    var la = luminance(a)
    var lb = luminance(b)

    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)
}

// ---------- tokens ----------

// Tone (OKLab lightness) and share of the seed chroma of each token.
var TONES = {
    dark: {
        primary: [0.80, 1.0],
        textOnPrimary: [0.25, 0.45],
        primaryContainer: [0.40, 0.65],
        textOnPrimaryContainer: [0.93, 0.28],
        selectedContainer: [0.35, 0.45],
        textOnSelectedContainer: [0.93, 0.28]
    },
    light: {
        primary: [0.49, 1.0],
        textOnPrimary: [1.0, 0],
        primaryContainer: [0.92, 0.32],
        textOnPrimaryContainer: [0.27, 0.6],
        selectedContainer: [0.90, 0.34],
        textOnSelectedContainer: [0.27, 0.6]
    }
}

// Highest chroma a theme uses: more would glow on the dark surfaces.
var MAXIMUM_CHROMA = 0.19

// The six accent tokens for a hue (degrees) and chroma (0 = grey).
function tokens(hue, chroma, appearanceMode) {
    var mode = appearanceMode === "light" ? "light" : "dark"
    var table = TONES[mode]
    var h = ((Number(hue) % 360) + 360) % 360
    var c = Math.max(0, Math.min(MAXIMUM_CHROMA, Number(chroma) || 0))
    var out = {}

    for (var key in table)
        out[key] = oklchToHex(table[key][0], c * table[key][1], h)

    return out
}

// The tokens for any colour the person picks: its hue and chroma, at the
// theme's own tones (a very dark or very light pick still gives a readable
// theme). Null for text that is not "#RRGGBB".
function tokensFromHex(hex, appearanceMode) {
    var lch = hexToOklch(hex)

    if (!lch)
        return null

    // A near-grey pick has no meaningful hue: a neutral theme.
    return tokens(lch.h, lch.C < 0.015 ? 0 : lch.C, appearanceMode)
}
