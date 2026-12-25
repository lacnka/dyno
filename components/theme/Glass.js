.pragma library
.import "ColorMath.js" as ColorMath
.import "Oklch.js" as Oklch
.import "PaletteCatalog.js" as PaletteCatalog
.import "ThemeTints.js" as ThemeTints

// Liquid glass (R76): the colours of the Island, its pills, popups and menus
// when they are panes of glass. Pure data and functions, unit-tested.
//
// Hyprland blurs what is behind the panes, through one layer rule. Its
// `ignore_alpha` keeps the blur inside them: everything the shell draws beside a
// pane, which is its shadow, stays below THRESHOLD, and a pane stays above it.

var THRESHOLD = 0.25

// How much of a pane is its own colour, from not clear at all to very clear.
// SmoothRectangle's rim is a fifth clearer still.
var MOST = 0.92
var LEAST = 0.37
var RIM = 0.8

var NAME = "dynoshell-glass"

// The layers with panes: the Island's own, the window menu, and the question
// after an update of the Hyprland config.
var LAYERS = ["quickshell", "dynoshell-menu", "dynoshell-question"]

// What lies on a pane, as light on it: [how much of the accent, how opaque].
// On dark glass a card is a little lighter than the pane, on light glass whiter.
var LIGHTS = {
    dark: { card: [0.3, 0.08], tile: [0.3, 0.13], hover: [0.35, 0.21], pressed: [0.4, 0.27], outline: [0.15, 0.24], line: [0.1, 0.15] },
    light: { card: [0.03, 0.36], tile: [0.05, 0.5], hover: [0.25, 0.7], pressed: [0.35, 0.78], outline: [0, 0], line: [0, 0] }
}

function part(value, fallback) {
    var n = Number(value)

    return isNaN(n) ? fallback : Math.max(0, Math.min(1, n))
}

// 0..1 clear -> 0..1 opaque.
function opacityOf(clearness) {
    return MOST - (MOST - LEAST) * part(clearness, 0)
}

// ---------------------------------------------------------------------------
// Looks

// What makes up a look, as Settings has it at first (ConfigSchema.js). Where the
// glass is and when it rests are not part of a look.
var DEFAULTS = {
    glassClearness: 40, glassPopupClearness: 40, glassReadable: true, glassColour: "theme", glassColourStrength: 0, glassGrain: 0,
    glassLight: 60, glassLightAngle: 330, glassFarLight: 55, glassRimWidth: 100, glassRimColour: "white", glassThickness: 50, glassRainbow: 0
}

// Ready-made looks: what differs from DEFAULTS.
var LOOKS = [
    { id: "regular", label: "Regular", help: "Clear enough to see through, always easy to read.", values: {} },
    { id: "clear", label: "Clear", help: "Hardly any colour. Text can be hard to read over a busy desktop.",
      values: { glassClearness: 95, glassPopupClearness: 80, glassReadable: false, glassLight: 75, glassThickness: 35 } },
    { id: "frosted", label: "Frosted", help: "Milky, with a fine grain and a soft rim.",
      values: { glassClearness: 25, glassPopupClearness: 20, glassGrain: 55, glassLight: 35, glassFarLight: 70, glassRimWidth: 140 } },
    { id: "tinted", label: "Tinted", help: "Glass in the colour of your theme.",
      values: { glassClearness: 45, glassPopupClearness: 35, glassColourStrength: 70, glassRimColour: "theme-light" } },
    { id: "thick", label: "Thick", help: "A heavy pane with a wide, deep rim.",
      values: { glassClearness: 50, glassLight: 80, glassRimWidth: 210, glassThickness: 100, glassRainbow: 15 } },
    { id: "prism", label: "Prism", help: "The rim splits the light into a rainbow.",
      values: { glassClearness: 50, glassLight: 90, glassFarLight: 90, glassRimWidth: 150, glassRainbow: 85 } },
    { id: "smoked", label: "Smoked", help: "Dark and calm. Only a hint of what is behind it.",
      values: { glassClearness: 15, glassPopupClearness: 10, glassColour: "black", glassColourStrength: 60, glassLight: 30, glassThickness: 70 } },
    { id: "edge", label: "Edge light", help: "The whole rim glows in the colour of your theme.",
      values: { glassLight: 100, glassFarLight: 100, glassRimWidth: 170, glassRimColour: "theme", glassThickness: 20 } }
]

// All values of a look.
function lookValues(id) {
    var found = LOOKS.filter(function (look) { return look.id === id })[0]

    return changed(DEFAULTS, found ? found.values : {})
}

// Which look the settings are, or "" for an own one.
function currentLook(preferences) {
    var found = LOOKS.filter(function (look) {
        var values = lookValues(look.id)

        return Object.keys(values).every(function (key) { return preferences[key] === values[key] })
    })[0]

    return found ? found.id : ""
}

// The values of a look out of all preferences.
function lookOf(preferences) {
    var out = {}

    for (var key in DEFAULTS)
        out[key] = preferences[key]

    return out
}

function lookText(preferences) {
    return JSON.stringify(lookOf(preferences))
}

// The ends of the sliders that do not go from 0 to 100 (ConfigSchema.js).
var RANGES = { glassLightAngle: [0, 355], glassRimWidth: [50, 300] }

// A value of a look as its slider or colour row could have made it.
function safe(key, value) {
    var usual = DEFAULTS[key]

    if (typeof value !== typeof usual)
        return usual

    if (typeof value === "number") {
        var range = RANGES[key] || [0, 100]

        return isFinite(value) ? Math.round(Math.max(range[0], Math.min(range[1], value))) : usual
    }

    return typeof value === "string" && !ThemeTints.parseSpec(value) ? usual : value
}

// What lookText gave, or null. What it does not say is as DEFAULTS has it.
function parseLook(text) {
    try {
        var values = JSON.parse(text)

        if (!values || typeof values !== "object")
            return null

        var out = {}

        for (var key in DEFAULTS)
            out[key] = safe(key, values[key])

        return out
    } catch (e) {
        return null
    }
}

// The rim, the light on it and the grain, for SmoothRectangle. `context` is what
// theme colours are made from (ThemeTints.js).
function rimOf(values, context) {
    var turn = Number(values.glassLightAngle) * Math.PI / 180

    return {
        // Where the light comes from: 0 is the top, and it goes round clockwise.
        lightX: Math.sin(turn),
        lightY: -Math.cos(turn),
        far: part(values.glassFarLight / 100, 0),
        width: Math.max(0.3, Math.min(3, values.glassRimWidth / 100)),
        colour: ThemeTints.hexOf(values.glassRimColour, context) || "#FFFFFF",
        thickness: part(values.glassThickness / 100, 0.5),
        rainbow: part(values.glassRainbow / 100, 0),
        grain: part(values.glassGrain / 100, 0)
    }
}

var PLAIN_RIM = rimOf(DEFAULTS, {})

// ---------------------------------------------------------------------------
// Colours

// The colour of a pane made of `solid`, with some of `colour` in it (0..1). It
// stays as dark or as light as the mode needs for its text.
function coloured(solid, colour, strength, mode) {
    var from = Oklch.toOklch(colour)

    if (part(strength, 0) === 0 || from === null)
        return String(solid)

    var target = mode === "light" ? Oklch.fromOklch(Math.max(0.84, from.l), Math.min(from.c, 0.09), from.h)
        : Oklch.fromOklch(Math.min(0.3, from.l), Math.min(from.c, 0.12), from.h)

    return Oklch.mix(solid, target, part(strength, 0))
}

// Contrast that text must have on a pane, whatever is behind it.
var READABLE = 4.5
var READABLE_QUIET = 3

// How opaque a pane of the colour `solid` must be for its text: the worst there
// can be behind dark glass is white, and black behind light glass.
function readableOpacity(solid, palette, mode) {
    var on = onPane(palette, mode).common
    var behind = mode === "light" ? "#000000" : "#FFFFFF"

    for (var step = Math.ceil(LEAST * 100); step < MOST * 100; step++) {
        if (reads(ColorMath.blend(behind, solid, step / 100), on))
            return step / 100
    }

    return MOST
}

// True when the text of a palette can be read on a pane, on its cards and on the
// tiles on those.
function reads(pane, on) {
    var card = laid(pane, on.surfaceContainer)

    return [pane, card, laid(card, on.surfaceContainerHigh)].every(function (ground) {
        return Oklch.contrast(on.text, ground) >= READABLE && Oklch.contrast(on.secondaryText, ground) >= READABLE_QUIET
    })
}

// A see-through "#AARRGGBB" over a solid colour.
function laid(ground, colour) {
    return ColorMath.blend(ground, "#" + colour.slice(3), parseInt(colour.slice(1, 3), 16) / 255)
}

// "#RRGGBB" (or what Qt makes of it) and an opacity -> "#AARRGGBB".
function seeThrough(hex, opacity) {
    var text = String(hex)
    var rgb = ColorMath.parseHex(text.length === 9 ? "#" + text.slice(-6) : text) || [0, 0, 0]

    return "#" + [part(opacity, 1) * 255].concat(rgb).map(ColorMath.toHex).join("")
}

// The colours of PopupPalette.js for what lies on a pane. Accents and the
// colours of states stay as they are; the quieter text is as strong as with
// high contrast, because what is behind the glass can be anything.
function onPane(palette, mode) {
    var name = mode === "light" ? "light" : "dark"
    var lights = LIGHTS[name]
    var accent = palette.common.accent
    var quiet = PaletteCatalog.HIGH_CONTRAST[name].textOnSurfaceVariant

    function light(id) {
        return seeThrough(ColorMath.blend("#FFFFFF", accent, lights[id][0]), lights[id][1])
    }

    var card = light("card")
    var tile = light("tile")
    var hover = light("hover")
    // A light line does not show on light glass.
    var outline = name === "light" ? seeThrough(palette.common.text, 0.22) : light("outline")
    var line = name === "light" ? seeThrough(palette.common.text, 0.13) : light("line")

    return {
        common: changed(palette.common, { surface: "transparent", surfaceContainer: card, surfaceContainerHigh: tile, outline: outline, outlineVariant: line, secondaryText: quiet, hover: hover, pressed: light("pressed") }),
        calendar: changed(palette.calendar, { surface: card, secondaryText: quiet }),
        power: changed(palette.power, { surface: card, secondaryText: quiet, card: tile, cardHover: hover, progressTrack: outline }),
        input: changed(palette.input, { surface: "transparent", card: card, secondaryText: quiet, hover: hover, outline: line }),
        controlCentre: changed(palette.controlCentre, { card: card, elevated: tile, secondaryText: quiet, outline: line, mediaProgressTrack: outline })
    }
}

function changed(from, over) {
    var out = {}

    for (var key in from)
        out[key] = from[key]
    for (var other in over)
        out[other] = over[other]

    return out
}

// ---------------------------------------------------------------------------
// Hyprland

// The Lua line that blurs what is behind the panes, or stops doing so. With
// `xray` only the wallpaper shows through, never a window. It is always written:
// a rule laid again keeps what is not named.
function rule(on, xray) {
    return "hl.layer_rule({ name = \"" + NAME + "\", enabled = " + (on ? "true" : "false") + ", match = { namespace = \"^(" + LAYERS.join("|") + ")$\" }, blur = true, ignore_alpha = " + THRESHOLD + ", xray = " + (xray ? "true" : "false") + " })"
}

// True when Hyprland blurs at all: `values` are the options as they count
// (InputOptionsManager.effective), `over` what a mode has laid over them.
function blurs(values, over) {
    if (values && values.windowBlur === false)
        return false

    return !over || (over["decoration.blur.enabled"] !== false && over["decoration.active_opacity"] !== 1)
}
