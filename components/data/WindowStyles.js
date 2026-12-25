.pragma library
.import "WindowOptions.js" as WindowOptions

// Complete looks for windows that are put on with one click (Settings >
// Windows, Styles; R70). Pure data and functions, unit-tested.
//
// A style sets everything in BASE, with its own values over it, so it looks
// the same on every computer, whatever hyprland.lua says. What it does not
// name goes back to the person's config (a gap for one screen edge, an
// animation set on its own). Layouts, rules and how windows behave are not
// part of a look and stay as they are.
//
// What was there before is kept once (`styleBefore`), so a click takes the
// person back. A look that was set by hand cannot be picked again like a style,
// so the last few of those are kept for good (`stylePast`, newest first);
// `stylePut` tells what a style put on, unchanged, from a look set by hand.
// Own looks are kept in `styles` as { id, name, values }.

var MAX_STYLES = 12
var MAX_PAST = 5
var MAX_NAME = 30

// The sections of WindowOptions.js that make up a look.
var SECTIONS = ["gaps", "shape", "opacity", "dim", "borders", "shadow", "glow", "wobble", "blur", "blurlook", "blurkind", "groupcolours"]
// Rows there that are about something else: how blur is computed, and colours of locked groups.
var NOT_LOOK = ["blurOptimise", "borderLockedActive", "borderLockedInactive", "groupLockedActive", "groupLockedInactive", "dimModal", "dimAround"]
var ANIMATION = ["windowAnimation", "workspaceAnimation", "animationSpeed", "animationCurve"]

function colours(list, angle) {
    return { colours: list, angle: angle || 0 }
}

var BASE = {
    gapsIn: 5, gapsOut: 12, rounding: 10, roundingPower: 2, borderSize: 2,
    activeOpacity: 1, inactiveOpacity: 1, fullscreenOpacity: 1, dimInactive: false, dimStrength: 0.3,
    borderActive: colours(["theme"]), borderInactive: colours(["#595959/65"]),
    windowShadow: true, shadowColours: colours(["black/45"]), shadowColoursInactive: colours(["black/25"]),
    shadowRange: 24, shadowPower: 3, shadowX: 0, shadowY: 6, shadowScale: 1, shadowSharp: false,
    windowGlow: false, windowWobble: false, motionBlur: false,
    windowBlur: true, blurSize: 8, blurPasses: 2, blurVibrancy: 0.17, blurNoise: 0.012, blurContrast: 0.9, blurBrightness: 0.9, blurKind: 0,
    windowAnimation: "popin", workspaceAnimation: "slide", animationSpeed: 5, animationCurve: "dynoshell"
}

function turning(leaf, seconds) {
    var out = {}

    out[leaf] = { on: true, speed: seconds * 10, curve: "linear", style: "loop" }
    return out
}

var STYLES = [
    { id: "dynoshell", label: "DynoShell", help: "Theme colours on borders and shadows.",
      values: { rounding: 16, roundingPower: 2.4, borderActive: colours(["theme-light", "theme-dark"], 45), borderInactive: colours(["theme-dark/25"]),
          shadowColours: colours(["theme~60/45"]), shadowColoursInactive: colours(["theme~30/25"]), shadowRange: 28, blurPasses: 3 } },
    { id: "macos", label: "Like macOS", help: "A deep soft shadow and a hairline.",
      values: { gapsIn: 6, gapsOut: 14, rounding: 12, roundingPower: 2.5, borderSize: 1, borderActive: colours(["white/25"]), borderInactive: colours(["white/12"]),
          shadowColours: colours(["black/55"]), shadowColoursInactive: colours(["black/28"]), shadowRange: 45, shadowY: 14, blurSize: 12, blurPasses: 3, blurVibrancy: 0.35,
          animationSpeed: 4, animationCurve: "smooth" } },
    { id: "gnome", label: "Like GNOME", help: "Calm and round, without blur.",
      values: { gapsIn: 4, gapsOut: 8, rounding: 14, borderSize: 1, borderActive: colours(["black/35"]), borderInactive: colours(["black/25"]), shadowColours: colours(["black/40"]),
          shadowY: 4, windowBlur: false, animationSpeed: 3, animationCurve: "out" } },
    { id: "windows", label: "Like Windows 11", help: "Small corners, a thin accent line.",
      values: { gapsIn: 4, gapsOut: 8, rounding: 8, borderSize: 1, borderInactive: colours(["#808080/40"]), shadowRange: 30, shadowY: 10, blurSize: 14, blurPasses: 3, blurNoise: 0.02,
          animationSpeed: 4, animationCurve: "fluent" } },
    { id: "phone", label: "Like a phone", help: "Very round squircles without a border.",
      values: { gapsIn: 8, gapsOut: 14, rounding: 34, roundingPower: 4, borderSize: 0, shadowColours: colours(["black/32"]), shadowRange: 26, shadowY: 8, animationCurve: "spring-calm" } },
    { id: "minimal", label: "Minimal", help: "Edge to edge, one thin line.",
      values: { gapsIn: 0, gapsOut: 0, rounding: 0, borderSize: 1, borderInactive: colours(["#808080/30"]), windowShadow: false, windowBlur: false,
          windowAnimation: "fade", workspaceAnimation: "fade", animationSpeed: 3, animationCurve: "smooth" } },
    { id: "tiling", label: "Classic tiling", help: "Square, plain and at once.",
      values: { gapsIn: 3, gapsOut: 3, rounding: 0, borderInactive: colours(["#333333"]), windowShadow: false, windowBlur: false, windowAnimation: "off", workspaceAnimation: "off" } },
    { id: "gaming", label: "Gaming", help: "Nothing that costs a frame.",
      values: { gapsIn: 0, gapsOut: 0, rounding: 0, borderSize: 1, borderActive: colours(["#FF3D3D"]), borderInactive: colours(["#303030"]), windowShadow: false, windowBlur: false,
          windowAnimation: "off", workspaceAnimation: "off" } },
    { id: "glass", label: "Glass", help: "See-through with strong blur and a bright edge.",
      values: { gapsIn: 8, gapsOut: 18, rounding: 20, roundingPower: 3, borderSize: 1, activeOpacity: 0.86, inactiveOpacity: 0.74,
          borderActive: colours(["white/75", "white/10", "white/45"], 135), borderInactive: colours(["white/18"]), shadowColours: colours(["black/35"]), shadowRange: 36, shadowY: 10,
          windowGlow: true, glowColours: colours(["white/22"]), glowColoursInactive: colours(["white/10"]), glowRange: 14,
          blurSize: 9, blurPasses: 4, blurVibrancy: 0.5, blurContrast: 1, blurBrightness: 1.05, animationSpeed: 6, animationCurve: "smooth" } },
    { id: "liquid", label: "Liquid glass", help: "Clear glass that bends what is behind its rim.",
      values: { gapsIn: 8, gapsOut: 18, rounding: 26, roundingPower: 3, borderSize: 1, activeOpacity: 0.84, inactiveOpacity: 0.72,
          borderActive: colours(["white/85", "white/12", "white/55"], 60), borderInactive: colours(["white/20"]), shadowColours: colours(["black/32"]), shadowColoursInactive: colours(["black/20"]), shadowRange: 34, shadowY: 10,
          windowGlow: true, glowColours: colours(["white/16"]), glowColoursInactive: colours(["white/8"]), glowRange: 10,
          blurSize: 6, blurPasses: 3, blurVibrancy: 0.35, blurContrast: 1, blurBrightness: 1.05, blurKind: 8, acrylicClarity: 0.45, acrylicRefraction: 32, acrylicBulb: 40, acrylicAberration: 0.04,
          animationSpeed: 6, animationCurve: "spring-calm" } },
    { id: "frost", label: "Frost", help: "Milky glass in cold colours.",
      values: { gapsIn: 7, gapsOut: 16, rounding: 18, activeOpacity: 0.9, inactiveOpacity: 0.8, borderActive: colours(["#FFFFFF", "#BFE9FF", "#7FB8FF"], 90), borderInactive: colours(["#BFE9FF/25"]),
          shadowColours: colours(["#7FB8FF/35"]), shadowColoursInactive: colours(["black/20"]), shadowRange: 32, blurSize: 10, blurPasses: 3, blurNoise: 0.05, blurBrightness: 1.05, blurKind: 1 } },
    { id: "neon", label: "Neon", help: "Glowing pink and blue that run around the window.",
      values: { gapsIn: 8, gapsOut: 16, rounding: 12, borderSize: 3, borderActive: colours(["#FF00E5", "#00F0FF"], 45), borderInactive: colours(["#2A1B4D"]),
          shadowColours: colours(["#FF00E5/55"]), shadowColoursInactive: colours(["black/30"]), shadowRange: 34, shadowPower: 2, shadowY: 0,
          windowGlow: true, glowColours: colours(["#00F0FF/35"]), glowColoursInactive: colours(["black/0"]), glowRange: 18, dimInactive: true, dimStrength: 0.18,
          animationSpeed: 4, animationCurve: "snappy", animations: turning("borderangle", 6) } },
    { id: "rainbow", label: "Rainbow", help: "Every colour, always turning.",
      values: { gapsIn: 6, gapsOut: 14, rounding: 14, borderSize: 3, borderActive: colours(["#FF5F6D", "#FFC371", "#F9F871", "#5EE7A0", "#4FACFE", "#A78BFA", "#FF5F6D"], 45),
          borderInactive: colours(["#808080/30"]), animationCurve: "overshoot", animations: turning("borderangle", 8) } },
    { id: "aurora", label: "Aurora", help: "Green, blue and violet with northern lights in the blur.",
      values: { gapsIn: 6, gapsOut: 14, rounding: 16, activeOpacity: 0.94, inactiveOpacity: 0.88, borderActive: colours(["#00FFA3", "#00B3FF", "#B388FF"], 30), borderInactive: colours(["#00B3FF/20"]),
          shadowColours: colours(["#00B3FF/38"]), shadowColoursInactive: colours(["black/25"]), shadowRange: 40, blurSize: 10, blurPasses: 3, blurVibrancy: 0.4, blurKind: 9, animationSpeed: 6, animationCurve: "smooth" } },
    { id: "sunset", label: "Sunset", help: "Orange to magenta, with a warm shadow.",
      values: { gapsIn: 6, gapsOut: 14, rounding: 18, borderActive: colours(["#FF512F", "#F09819", "#DD2476"], 45), borderInactive: colours(["#7A0B2E/40"]),
          shadowColours: colours(["#DD2476/40"]), shadowColoursInactive: colours(["black/25"]), shadowRange: 34, shadowY: 10, blurPasses: 3 } },
    { id: "cosy", label: "Cosy", help: "Lots of room, thick borders, soft shadows.",
      values: { gapsIn: 10, gapsOut: 24, rounding: 24, borderSize: 4, borderActive: colours(["theme-light"]), borderInactive: colours(["theme-light/35"]),
          shadowColours: colours(["theme~40/40"]), shadowColoursInactive: colours(["theme~40/20"]), shadowRange: 40, shadowY: 8, animationSpeed: 6, animationCurve: "spring-lively" } },
    { id: "jelly", label: "Jelly", help: "Wobbles while it moves.",
      values: { gapsIn: 8, gapsOut: 16, rounding: 28, roundingPower: 3, borderSize: 3, borderActive: colours(["#FF9A9E", "#FBC2EB", "#A6C1EE"], 45), borderInactive: colours(["#FBC2EB/30"]),
          shadowColours: colours(["#A6C1EE/40"]), windowWobble: true, animationCurve: "spring-jelly" } },
    { id: "comic", label: "Comic", help: "Thick black lines and a hard shadow.",
      values: { gapsIn: 10, gapsOut: 18, rounding: 0, borderSize: 3, borderActive: colours(["black"]), borderInactive: colours(["black"]), shadowColours: colours(["black"]), shadowColoursInactive: colours(["black/60"]),
          shadowRange: 1, shadowSharp: true, shadowX: 8, shadowY: 8, windowBlur: false, windowAnimation: "slide", animationCurve: "overshoot" } },
    { id: "focus", label: "Focus", help: "Everything but the window you use steps back.",
      values: { gapsIn: 6, gapsOut: 12, rounding: 12, dimInactive: true, dimStrength: 0.35, inactiveOpacity: 0.88, borderInactive: colours(["black/0"]),
          shadowColours: colours(["theme~70/60"]), shadowColoursInactive: colours(["black/0"]), shadowRange: 38, shadowY: 4 } },
    { id: "mono", label: "Black and white", help: "No colour at all.",
      values: { gapsIn: 6, gapsOut: 12, rounding: 6, borderActive: colours(["white"]), borderInactive: colours(["#555555"]), shadowColours: colours(["black/70"]), blurVibrancy: 0, animationSpeed: 4, animationCurve: "in-out" } }
]

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

// Every option that belongs to a look.
var KEYS = SECTIONS.reduce(function (all, id) { return all.concat(WindowOptions.allRowsOf(id).map(function (o) { return o.key })) }, [])
    .filter(function (key) { return NOT_LOOK.indexOf(key) < 0 }).concat(ANIMATION, ["animations"])

// A style with BASE filled in. Tabs of window groups take the colours of the
// borders: Hyprland's own yellow fits none of these.
function valuesOf(style) {
    var out = {}

    Object.keys(BASE).forEach(function (key) { out[key] = BASE[key] })
    Object.keys(style.values).forEach(function (key) { out[key] = style.values[key] })
    if (!has(out, "groupBorderActive")) out.groupBorderActive = out.borderActive
    if (!has(out, "groupBorderInactive")) out.groupBorderInactive = out.borderInactive

    return out
}

// The part of the values that is a look.
function lookOf(values) {
    var out = {}

    KEYS.forEach(function (key) {
        if (values && has(values, key))
            out[key] = values[key]
    })

    return out
}

function withLook(values, look) {
    var out = {}

    Object.keys(values || {}).forEach(function (key) {
        if (KEYS.indexOf(key) < 0)
            out[key] = values[key]
    })
    Object.keys(look).forEach(function (key) {
        if (KEYS.indexOf(key) >= 0)
            out[key] = look[key]
    })

    return out
}

// The same text for the same look, whatever the order of its keys. (A list
// that came out of a Repeater's model has a length but is no Array.)
function same(value) {
    if (value && typeof value === "object" && typeof value.length === "number")
        return "[" + Array.prototype.map.call(value, same).join() + "]"
    if (value !== null && typeof value === "object")
        return "{" + Object.keys(value).sort().map(function (key) { return key + ":" + same(value[key]) }).join() + "}"

    return JSON.stringify(value)
}

// A short text that stands for one look (FNV-1a).
function mark(look) {
    var text = same(look)
    var hash = 0x811c9dc5

    for (var i = 0; i < text.length; ++i)
        hash = Math.imul(hash ^ text.charCodeAt(i), 0x01000193)

    return (hash >>> 0).toString(16)
}

// All values with a look put on, and the one before kept for the way back.
function applied(values, look) {
    var before = lookOf(values)
    var out = withLook(values, look)
    var past = values && values.stylePast || []

    if (same(before) === same(lookOf(out)))
        return out

    out.styleBefore = before
    if (Object.keys(before).length > 0 && current(values) === "" && mark(before) !== values.stylePut)
        out.stylePast = [before].concat(past.filter(function (l) { return same(l) !== same(before) })).slice(0, MAX_PAST)
    out.stylePut = mark(lookOf(out))

    return out
}

// What was set by hand, as tiles: the oldest is number 1, so a name stays.
function pastStyles(values) {
    var past = values && values.stylePast || []

    return past.map(function (look, i) { return { id: "past-" + i, name: "Own look " + (past.length - i), values: look } })
}

function withoutPast(values, index) {
    return (values.stylePast || []).filter(function (l, i) { return i !== index })
}

// `cleanLook` is given by InputSettings.js.
function cleanPast(raw, cleanLook) {
    return (Array.isArray(raw) ? raw : []).filter(function (l) { return l !== null && typeof l === "object" && !Array.isArray(l) })
        .map(function (l) { return lookOf(cleanLook(l)) }).filter(function (l) { return Object.keys(l).length > 0 }).slice(0, MAX_PAST)
}

// The look before; a second time brings the newer one back.
function undone(values) {
    return values && has(values, "styleBefore") ? applied(values, values.styleBefore) : values
}

// The id of the ready-made or own style that is on, or "".
function current(values) {
    var now = same(lookOf(values))
    var own = (values && values.styles || []).filter(function (s) { return same(s.values) === now })[0]

    if (own)
        return own.id

    var ready = STYLES.filter(function (s) { return same(valuesOf(s)) === now })[0]

    return ready ? ready.id : ""
}

// What is mixed together: the rows of one group come from the same style, so
// a border never gets the shadow colour of another.
var PARTS = [
    ["gapsIn", "gapsOut"],
    ["rounding", "roundingPower"],
    ["borderSize", "borderActive", "borderInactive", "groupBorderActive", "groupBorderInactive", "windowShadow", "shadowColours", "shadowColoursInactive", "shadowRange", "shadowPower", "shadowX", "shadowY",
        "shadowSharp", "windowGlow", "glowColours", "glowColoursInactive", "glowRange", "animations"],
    ["activeOpacity", "inactiveOpacity", "dimInactive", "dimStrength", "windowBlur", "blurSize", "blurPasses", "blurVibrancy", "blurNoise", "blurContrast", "blurBrightness", "blurKind"],
    ANIMATION.concat(["windowWobble"])
]

// A new look out of the ready-made ones. `random` gives numbers from 0 to 1.
function mixed(random) {
    var out = {}

    PARTS.forEach(function (keys) {
        var from = valuesOf(STYLES[Math.min(STYLES.length - 1, Math.floor(random() * STYLES.length))])

        keys.forEach(function (key) {
            if (has(from, key))
                out[key] = from[key]
        })
    })
    Object.keys(BASE).forEach(function (key) {
        if (!has(out, key))
            out[key] = BASE[key]
    })

    return out
}

// ---------------------------------------------------------------------------
// Own styles

// The look there is now, complete: what counts in Hyprland, also where it
// comes from hyprland.lua. What this Hyprland does not have is left out.
function lookNow(values, effective) {
    var out = {}

    KEYS.forEach(function (key) {
        if (has(values, key))
            out[key] = values[key]
        else if (has(valuesOf(STYLES[0]), key) && effective && effective[key] !== undefined && ANIMATION.indexOf(key) < 0)
            out[key] = effective[key]
    })

    return out
}

function cleanName(raw) {
    return typeof raw === "string" ? raw.replace(/[\u0000-\u001f]/g, " ").trim().slice(0, MAX_NAME) : ""
}

// `cleanLook` is given by InputSettings.js, which knows every option.
function cleanStyles(raw, cleanLook) {
    var ids = {}

    return (Array.isArray(raw) ? raw : []).map(function (style) {
        if (style === null || typeof style !== "object" || !/^mine-[0-9]{1,6}$/.test(style.id) || has(ids, style.id) || cleanName(style.name) === "")
            return null

        ids[style.id] = true
        return { id: style.id, name: cleanName(style.name), values: lookOf(cleanLook(style.values)) }
    }).filter(function (style) { return style !== null && Object.keys(style.values).length > 0 }).slice(0, MAX_STYLES)
}

function saved(values, name, effective) {
    var list = (values.styles || []).slice()
    var n = 1

    while (list.some(function (s) { return s.id === "mine-" + n }))
        n++

    var out = {}
    Object.keys(values).forEach(function (key) { out[key] = values[key] })
    out.styles = list.concat([{ id: "mine-" + n, name: cleanName(name) || "My style " + n, values: lookNow(values, effective) }])

    return out
}

// ---------------------------------------------------------------------------
// The pictures

// The values of a look as WindowStage draws them, over Hyprland's defaults.
function picture(look) {
    var out = {}

    WindowOptions.OPTIONS.forEach(function (o) {
        out[o.key] = has(look, o.key) ? look[o.key] : o.def
    })
    ;["Top", "Bottom", "Left", "Right"].forEach(function (side) { out["gapsOut" + side] = has(look, "gapsOut" + side) ? look["gapsOut" + side] : out.gapsOut })
    out.windowLayout = "dwindle"
    ANIMATION.forEach(function (key) { out[key] = has(look, key) ? look[key] : key === "windowAnimation" ? "hyprland" : BASE[key] })

    return out
}

// The colours of a border run around the window.
function turns(look) {
    return has(look, "animations") && ["borderangle", "shadowangle", "glowangle"].some(function (id) { return has(look.animations, id) && look.animations[id].on })
}

// What of a style this Hyprland cannot do, in words, or "".
function missing(look, info) {
    var parts = [["windowWobble", "wobble"], ["motionBlur", "motion blur"], ["blurKind", "glass"]].filter(function (part) {
        return has(look, part[0]) && look[part[0]] && WindowOptions.missing(WindowOptions.option(part[0]), info) !== ""
    })

    return parts.map(function (part) { return "Its " + part[1] + " needs Hyprland " + WindowOptions.option(part[0]).since + "." }).join(" ")
}
