.pragma library
.import "Oklch.js" as Oklch

// The colours of the Weather popup (R74). Its sky, its surface and its text
// follow the weather, in light and in dark mode: a storm is violet, rain is
// slate blue, a clear day is blue. Pure data in OKLCH; the sky is drawn by
// assets/ui-shaders/weather-sky.frag.

// Open-Meteo WMO code -> the weather, as the sky and the forecast group it.
function kind(code) {
    var c = Number(code)
    if (!isFinite(c))
        return "partly"
    if (c === 0)
        return "clear"
    if (c === 1 || c === 2)
        return "partly"
    if (c === 3)
        return "cloudy"
    if (c === 45 || c === 48)
        return "fog"
    if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82))
        return "rain"
    if ((c >= 71 && c <= 77) || c === 85 || c === 86)
        return "snow"
    if (c >= 95 && c <= 99)
        return "storm"
    return "partly"
}

// The skies there are, in the order the shader knows them.
var SCENES = ["clear", "night", "partly", "cloudy", "fog", "rain", "storm", "snow"]

// A clear night has the moon and stars, also with a few clouds.
function scene(code, isDay) {
    var k = kind(code)
    return isDay === false && (k === "clear" || k === "partly") ? "night" : k
}

// [lightness, chroma, hue] of the sky's top and bottom, and of the shade behind
// the text with its strength. `ink` and `soft` are the text on it (white when
// absent). `hue`, `chroma` and `dark` make the popup's surface.
var SKIES = {
    clear:  { top: [0.57, 0.14, 252], bottom: [0.80, 0.09, 228], veil: [0.42, 0.13, 254, 0.86], hue: 250, chroma: 2, dark: 0.25 },
    night:  { top: [0.17, 0.055, 272], bottom: [0.33, 0.075, 258], hue: 266, chroma: 1.2, dark: 0.21 },
    partly: { top: [0.58, 0.115, 250], bottom: [0.81, 0.07, 230], veil: [0.40, 0.10, 250, 0.92], hue: 248, chroma: 1.7, dark: 0.25 },
    cloudy: { top: [0.54, 0.035, 248], bottom: [0.74, 0.024, 238], veil: [0.41, 0.035, 250, 0.82], hue: 246, chroma: 0.7, dark: 0.25 },
    fog:    { top: [0.78, 0.02, 236], bottom: [0.91, 0.012, 225], ink: [0.27, 0.03, 248], soft: [0.36, 0.03, 248], hue: 242, chroma: 0.7, dark: 0.27 },
    rain:   { top: [0.38, 0.05, 248], bottom: [0.56, 0.045, 234], veil: [0.32, 0.045, 248, 0.6], hue: 242, chroma: 1, dark: 0.21 },
    storm:  { top: [0.21, 0.055, 292], bottom: [0.36, 0.06, 274], hue: 286, chroma: 1.2, dark: 0.21 },
    snow:   { top: [0.74, 0.05, 240], bottom: [0.93, 0.018, 222], ink: [0.27, 0.05, 252], soft: [0.35, 0.05, 252], hue: 244, chroma: 1.2, dark: 0.27 }
}

// Clouds, fog and snow after dark. The other skies are dark enough to be both.
var NIGHTS = {
    cloudy: { top: [0.24, 0.025, 258], bottom: [0.38, 0.022, 250], veil: [0.24, 0.025, 256, 0.6], hue: 246, chroma: 0.7, dark: 0.21 },
    fog:    { top: [0.29, 0.018, 250], bottom: [0.42, 0.015, 240], veil: [0.27, 0.018, 250, 0.6], hue: 242, chroma: 0.7, dark: 0.21 },
    snow:   { top: [0.26, 0.04, 254], bottom: [0.43, 0.035, 240], veil: [0.26, 0.04, 252, 0.5], hue: 244, chroma: 1.2, dark: 0.21 }
}

// How bright clouds, fog and snowflakes are after dark.
var NIGHT_LIGHT = { cloudy: 0.3, fog: 0.22, snow: 0.8 }

function paint(stop) {
    return Oklch.fromOklch(stop[0], stop[1], stop[2])
}

// Everything the popup is painted with, for a WMO code, day or night, and the
// appearance chosen in Settings.
function look(code, isDay, dark) {
    var name = scene(code, isDay)
    var night = isDay === false && NIGHTS[name] !== undefined
    var s = night ? NIGHTS[name] : SKIES[name]
    var veil = s.veil || [0, 0, 0, 0]
    var top = paint(s.top), bottom = paint(s.bottom)
    var chroma = dark ? s.chroma : 1

    return {
        scene: name,
        index: SCENES.indexOf(name),
        light: night ? NIGHT_LIGHT[name] : 1,

        top: top,
        // The two are mixed in OKLab, which the shader does not do.
        middle: Oklch.mix(top, bottom, 0.5),
        bottom: bottom,
        veil: Oklch.withAlpha(paint(veil), veil[3]),

        ink: s.ink ? paint(s.ink) : "#FFFFFF",
        soft: s.soft ? paint(s.soft) : Oklch.withAlpha("#FFFFFF", 0.9),

        surface: dark ? Oklch.fromOklch(s.dark, 0.034 * chroma, s.hue) : Oklch.fromOklch(0.965, 0.011, s.hue),
        text: dark ? "#FFFFFF" : Oklch.fromOklch(0.25, 0.03, s.hue),
        secondaryText: dark ? Oklch.fromOklch(0.80, 0.022 * chroma, s.hue) : Oklch.fromOklch(0.46, 0.03, s.hue),
        // What stands in for the forecast while it loads.
        rail: dark ? Oklch.withAlpha("#FFFFFF", 0.1) : Oklch.withAlpha(Oklch.fromOklch(0.25, 0.03, s.hue), 0.1)
    }
}

// A piece of each sky for the hours ahead: [top, bottom], and dark icons on the
// bright ones.
var PIECES = {
    clear:  [[0.72, 0.11, 244], [0.84, 0.08, 228]],
    partly: [[0.74, 0.065, 244], [0.84, 0.04, 232]],
    cloudy: [[0.55, 0.025, 245], [0.62, 0.02, 240]],
    fog:    [[0.76, 0.015, 236], [0.86, 0.012, 225]],
    rain:   [[0.43, 0.06, 246], [0.53, 0.055, 236]],
    storm:  [[0.36, 0.10, 296], [0.46, 0.11, 290]],
    snow:   [[0.76, 0.05, 240], [0.88, 0.025, 224]],
    night:  [[0.27, 0.075, 272], [0.37, 0.085, 262]]
}

function piece(name) {
    var stops = PIECES[name] || PIECES.partly
    return {
        top: paint(stops[0]),
        bottom: paint(stops[1]),
        ink: stops[0][0] > 0.65 ? Oklch.fromOklch(0.27, 0.05, 250) : "#FFFFFF"
    }
}

// A temperature's colour, by its absolute value in Celsius: blue below zero,
// yellow at 24 degrees, orange at 34. [degrees, lightness, chroma, hue]
var HEAT = [[-10, 0.70, 0.12, 255], [0, 0.80, 0.09, 230], [12, 0.84, 0.10, 165], [24, 0.84, 0.14, 88], [34, 0.72, 0.17, 42]]

function heat(celsius) {
    var t = Number(celsius)
    if (!isFinite(t))
        t = 12
    var i = 1
    while (i < HEAT.length - 1 && t > HEAT[i][0])
        ++i
    var a = HEAT[i - 1], b = HEAT[i]
    var f = Math.max(0, Math.min(1, (t - a[0]) / (b[0] - a[0])))
    return Oklch.fromOklch(a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f)
}

// When the storm lights up, in thousandths of the time the sky moves, and how
// bright: twice, like a real one, then it stays dark.
var FLASHES = [[0, 0], [300, 0], [315, 0.85], [340, 0.16], [360, 0.6], [480, 0], [1000, 0]]

function flash(progress) {
    var t = Math.max(0, Math.min(1000, (Number(progress) || 0) * 1000))
    for (var i = 1; i < FLASHES.length; ++i) {
        var a = FLASHES[i - 1], b = FLASHES[i]
        if (t <= b[0])
            return a[1] + (b[1] - a[1]) * (t - a[0]) / (b[0] - a[0])
    }
    return 0
}
