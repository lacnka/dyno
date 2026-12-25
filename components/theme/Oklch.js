.pragma library

// ========================================
// OKLCH: PERCEPTUAL COLOUR
// ========================================
//
// Every colour the pictures and popup headers paint is computed here from the
// palette's own accent, in OKLab/OKLCH (Björn Ottosson, 2020), where equal
// steps in L look like equal steps of lightness and a hue turn keeps the
// lightness. So a gradient made by turning the accent's hue stays as bright
// as the accent, and a family of hues reads as one family in every palette.
//
//   L  lightness, 0 (black) to 1 (white)
//   C  chroma (colourfulness), 0 for grey, about 0.37 at most in sRGB
//   h  hue angle in degrees
//
// A colour outside sRGB is brought in by lowering C at the same L and h
// (bisection), never by clipping channels, which would shift the hue.

var EPSILON = 1e-6

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value))
}

// ---- sRGB <-> linear light ---------------------------------------------------

function toLinear(channel) {
    var c = channel / 255
    return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4)
}

function fromLinear(value) {
    var c = value <= 0.0031308 ? 12.92 * value : 1.055 * Math.pow(value, 1 / 2.4) - 0.055
    return c * 255
}

// ---- hex ---------------------------------------------------------------------

// "#rgb", "#rrggbb", "#aarrggbb" (Qt's form, alpha ignored) or a Qt color.
function parse(value) {
    if (value && typeof value === "object" && value.r !== undefined)
        return [value.r * 255, value.g * 255, value.b * 255]
    var hex = String(value || "").trim().replace(/^#/, "")
    if (hex.length === 3)
        hex = hex.charAt(0) + hex.charAt(0) + hex.charAt(1) + hex.charAt(1) + hex.charAt(2) + hex.charAt(2)
    if (hex.length === 8)
        hex = hex.substring(2)
    if (!/^[0-9a-fA-F]{6}$/.test(hex))
        return null
    return [parseInt(hex.substring(0, 2), 16), parseInt(hex.substring(2, 4), 16), parseInt(hex.substring(4, 6), 16)]
}

function hex2(value) {
    var s = Math.round(clamp(value, 0, 255)).toString(16).toUpperCase()
    return s.length < 2 ? "0" + s : s
}

function toHex(rgb) {
    return "#" + hex2(rgb[0]) + hex2(rgb[1]) + hex2(rgb[2])
}

// ---- OKLab -------------------------------------------------------------------

function rgbToOklab(rgb) {
    var r = toLinear(rgb[0]), g = toLinear(rgb[1]), b = toLinear(rgb[2])
    var l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    var m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    var s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    return [
        0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
        1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    ]
}

// Linear-light rgb (each 0..1 when inside sRGB).
function oklabToLinear(lab) {
    var l = Math.pow(lab[0] + 0.3963377774 * lab[1] + 0.2158037573 * lab[2], 3)
    var m = Math.pow(lab[0] - 0.1055613458 * lab[1] - 0.0638541728 * lab[2], 3)
    var s = Math.pow(lab[0] - 0.0894841775 * lab[1] - 1.2914855480 * lab[2], 3)
    return [
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    ]
}

function inGamut(linear) {
    return linear[0] >= -EPSILON && linear[0] <= 1 + EPSILON
        && linear[1] >= -EPSILON && linear[1] <= 1 + EPSILON
        && linear[2] >= -EPSILON && linear[2] <= 1 + EPSILON
}

// ---- OKLCH -------------------------------------------------------------------

function toOklch(value) {
    var rgb = parse(value)
    if (!rgb)
        return null
    var lab = rgbToOklab(rgb)
    var c = Math.sqrt(lab[1] * lab[1] + lab[2] * lab[2])
    var h = c < 1e-4 ? 0 : Math.atan2(lab[2], lab[1]) * 180 / Math.PI
    return { l: lab[0], c: c, h: (h + 360) % 360 }
}

function labOf(l, c, h) {
    var rad = h * Math.PI / 180
    return [l, c * Math.cos(rad), c * Math.sin(rad)]
}

// The largest chroma <= c that sRGB can show at this L and h (bisection to
// 1e-4; 20 halvings of the 0.4 range).
function maxChroma(l, c, h) {
    if (inGamut(oklabToLinear(labOf(l, c, h))))
        return c
    var low = 0, high = c
    for (var i = 0; i < 20; i++) {
        var mid = (low + high) / 2
        if (inGamut(oklabToLinear(labOf(l, mid, h))))
            low = mid
        else
            high = mid
    }
    return low
}

// "#RRGGBB" for an OKLCH colour, brought into sRGB by lowering chroma.
function fromOklch(l, c, h) {
    var lightness = clamp(l, 0, 1)
    var chroma = maxChroma(lightness, Math.max(0, c), h)
    var linear = oklabToLinear(labOf(lightness, chroma, h))
    return toHex([fromLinear(clamp(linear[0], 0, 1)), fromLinear(clamp(linear[1], 0, 1)), fromLinear(clamp(linear[2], 0, 1))])
}

// ---- contrast (WCAG 2) -------------------------------------------------------

function luminance(value) {
    var rgb = parse(value)
    if (!rgb)
        return 0
    return 0.2126 * toLinear(rgb[0]) + 0.7152 * toLinear(rgb[1]) + 0.0722 * toLinear(rgb[2])
}

function contrast(a, b) {
    var x = luminance(a), y = luminance(b)
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
}

// `ink` moved in lightness only (same hue and chroma) until it reaches
// `minimum` contrast on `background`: towards white on a dark background,
// towards black on a light one. Bisection on L.
function readable(ink, background, minimum) {
    var target = minimum || 4.5
    if (contrast(ink, background) >= target)
        return toHex(parse(ink))
    var o = toOklch(ink)
    if (!o)
        return "#FFFFFF"
    var up = luminance(background) < 0.18
    var low = o.l, high = up ? 1 : 0
    var best = up ? "#FFFFFF" : "#000000"
    for (var i = 0; i < 24; i++) {
        var mid = (low + high) / 2
        var candidate = fromOklch(mid, o.c, o.h)
        if (contrast(candidate, background) >= target) {
            best = candidate
            high = mid
        } else {
            low = mid
        }
    }
    return best
}

// ---- mixing ------------------------------------------------------------------

// t of the way from a to b, in OKLab (no grey dip between two hues).
function mix(a, b, t) {
    var x = parse(a), y = parse(b)
    if (!x) return b
    if (!y) return a
    var p = rgbToOklab(x), q = rgbToOklab(y)
    var k = clamp(Number(t) || 0, 0, 1)
    var lab = [p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k, p[2] + (q[2] - p[2]) * k]
    var linear = oklabToLinear(lab)
    return toHex([fromLinear(clamp(linear[0], 0, 1)), fromLinear(clamp(linear[1], 0, 1)), fromLinear(clamp(linear[2], 0, 1))])
}

// The same colour with alpha, as "#AARRGGBB" (Qt's form).
function withAlpha(value, alpha) {
    var rgb = parse(value)
    if (!rgb)
        return "#00000000"
    return "#" + hex2(clamp(alpha, 0, 1) * 255) + toHex(rgb).substring(1)
}

// ---- a family from one accent ------------------------------------------------

// The lightness every family colour sits at: one value per mode, so all hues
// read equally bright on that mode's surfaces.
var FAMILY_L = { dark: 0.74, light: 0.58 }
// The chroma floor: a grey accent still gives colourful pictures.
var FAMILY_MIN_C = 0.11

// The golden angle: n hues spaced by it never repeat and stay far apart
// for any n (Vogel 1979).
var GOLDEN_ANGLE = 137.50776405

function hueTurn(h, degrees) {
    return ((h + degrees) % 360 + 360) % 360
}

// `count` colours that belong with the accent: the accent's own hue first,
// then golden-angle turns, all at the mode's lightness and the accent's
// chroma (at least FAMILY_MIN_C).
function family(accent, dark, count) {
    var o = toOklch(accent) || { l: 0.6, c: 0.12, h: 250 }
    var l = dark ? FAMILY_L.dark : FAMILY_L.light
    var c = Math.max(FAMILY_MIN_C, o.c)
    var out = []
    for (var i = 0; i < count; i++)
        out.push(fromOklch(l, c, hueTurn(o.h, i * GOLDEN_ANGLE)))
    return out
}

// A soft colour field for a picture's background: the accent's hue at very
// low chroma, `lift` above (dark) or below (light) the surface's lightness.
function wash(surface, accent, dark, lift) {
    var s = toOklch(surface) || { l: dark ? 0.2 : 0.97, c: 0, h: 0 }
    var a = toOklch(accent) || { l: 0.6, c: 0.12, h: 250 }
    var step = lift === undefined ? 0.04 : lift
    return fromOklch(dark ? s.l + step : s.l - step * 0.5, Math.min(0.05, a.c * 0.4 + 0.01), a.h)
}

// ---- popup headers -----------------------------------------------------------

// The header of a popup: a vivid card in the accent's hue, the same in light
// and dark mode, with white text. Each stop is the brightest lightness at or
// below its target where white text keeps HERO_CONTRAST (lightness lowered in
// steps of 0.005), so every palette's header is as bright as it can be and
// still readable.
//
// Hue shifting, as painters do it: the lit stop leans towards yellow (LIGHT_HUE)
// and the shaded stop towards violet (SHADE_HUE), each by at most HERO_SHIFT
// degrees along the shorter way round, so a dark yellow never turns olive and
// every accent gets a warm light and a cool shade.
var HERO_CONTRAST = 4.6
var HERO_L = [0.58, 0.47]
var HERO_SHIFT = 16
var LIGHT_HUE = 85
var SHADE_HUE = 285
var GLOW_HUE = 300
var GLOW_SHIFT = 45

// h moved towards `target` by at most `amount` degrees, the shorter way.
function towards(h, target, amount) {
    var d = ((target - h) % 360 + 540) % 360 - 180
    return hueTurn(h, Math.max(-amount, Math.min(amount, d)))
}

function heroStop(l, c, h) {
    var colour = fromOklch(l, c, h)
    for (var step = l; step > 0.2 && contrast("#FFFFFF", colour) < HERO_CONTRAST; step -= 0.005)
        colour = fromOklch(step, c, h)
    return colour
}

// Below NEUTRAL_C an accent is a grey: its header stays a calm slate of
// NEUTRAL_HERO_C instead of being pushed into a colour it never had.
var NEUTRAL_C = 0.04
var NEUTRAL_HERO_C = 0.03

function heroChroma(c) {
    return c < NEUTRAL_C ? NEUTRAL_HERO_C : Math.max(0.12, c)
}

function hero(accent) {
    var o = toOklch(accent) || { l: 0.6, c: 0.12, h: 250 }
    var c = heroChroma(o.c)
    var top = heroStop(HERO_L[0], c, towards(o.h, LIGHT_HUE, HERO_SHIFT))
    var bottom = heroStop(HERO_L[1], c, towards(o.h, SHADE_HUE, HERO_SHIFT))
    // Secondary text: white mixed towards the top stop as far as it can go
    // and still keep 4.5:1 on both stops (bisection on the mix).
    var low = 0, high = 0.6
    for (var i = 0; i < 16; i++) {
        var mid = (low + high) / 2
        var soft = mix("#FFFFFF", top, mid)
        if (contrast(soft, top) >= 4.5 && contrast(soft, bottom) >= 4.5)
            low = mid
        else
            high = mid
    }
    return {
        top: top,
        bottom: bottom,
        ink: "#FFFFFF",
        inkSoft: mix("#FFFFFF", top, low),
        // A light from the top left, and a second hue glowing at the far corner.
        light: withAlpha("#FFFFFF", 0.20),
        glow: withAlpha(fromOklch(0.70, c, towards(o.h, GLOW_HUE, GLOW_SHIFT)), 0.5),
        rim: withAlpha("#FFFFFF", 0.16),
        // A chip or button on the header: white at low alpha.
        chip: withAlpha("#FFFFFF", 0.18)
    }
}

// ---- backdrops ---------------------------------------------------------------

// Glow colours for a backdrop: analogous hues (the accent and its neighbours
// GLOW_TURNS degrees away) at a mid lightness, so overlapping glows blend
// into one colour family instead of greying each other out.
var GLOW_TURNS = [0, 40, -40, 80, -80]

function glows(accent, dark, count) {
    var o = toOklch(accent) || { l: 0.6, c: 0.12, h: 250 }
    var c = o.c < NEUTRAL_C ? NEUTRAL_HERO_C : Math.max(0.1, Math.min(0.2, o.c))
    var out = []
    for (var i = 0; i < count; i++)
        out.push(fromOklch(dark ? 0.62 : 0.8, c, hueTurn(o.h, GLOW_TURNS[i % GLOW_TURNS.length])))
    return out
}
