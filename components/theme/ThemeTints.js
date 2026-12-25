.pragma library
.import "Oklch.js" as Oklch

// Colours that can follow the theme (R70): DynoShell's own shadow and the
// window borders, shadows and glow of Settings > Windows.
//
// A colour is stored as one short text, "<base>[~tint][/opacity]":
//   base     "#RRGGBB", "black", "white", or a theme colour ("theme",
//            "theme-light", ...) that changes with the accent; "dynoshell" is
//            DynoShell's own shadow colour
//   ~tint    how much of the colour is left when it is mixed with black, in
//            percent (100 when missing; 0 is black)
//   /opacity in percent (100 when missing)
// So "theme~60/80" is the accent, 60 % strong, 80 % opaque.
//
// `context` holds what a theme colour is made from:
//   { accent: "#RRGGBB", shadow: "#RRGGBB", shadowOpacity: 0..1 }

// The theme colours: how far each one is from the accent (lightness in OKLCH,
// hue in degrees). `label` is what the colour picker shows.
var THEME_COLOURS = [
    { id: "theme", label: "Theme colour", light: 0, turn: 0 },
    { id: "theme-light", label: "Lighter", light: 0.13, turn: 0 },
    { id: "theme-dark", label: "Darker", light: -0.2, turn: 0 },
    { id: "theme-left", label: "Neighbour hue, left", light: 0, turn: -45 },
    { id: "theme-right", label: "Neighbour hue, right", light: 0, turn: 45 },
    { id: "theme-opposite", label: "Opposite hue", light: 0, turn: 180 }
]

// Ready-made gradients for the borders of windows ({ colours, angle }).
var GRADIENTS = [
    { id: "theme", label: "Theme colour", colours: ["theme"], angle: 0 },
    { id: "theme-shade", label: "Theme, light to dark", colours: ["theme-light", "theme-dark"], angle: 45 },
    { id: "theme-family", label: "Theme family", colours: ["theme-left", "theme", "theme-right"], angle: 45 },
    { id: "theme-contrast", label: "Theme and opposite", colours: ["theme", "theme-opposite"], angle: 45 },
    { id: "rainbow", label: "Rainbow", colours: ["#FF5F6D", "#FFC371", "#F9F871", "#5EE7A0", "#4FACFE", "#A78BFA", "#FF5F6D"], angle: 45 },
    { id: "sunset", label: "Sunset", colours: ["#FF512F", "#F09819", "#DD2476"], angle: 45 },
    { id: "ocean", label: "Ocean", colours: ["#00C6FF", "#0072FF"], angle: 60 },
    { id: "aurora", label: "Aurora", colours: ["#00FFA3", "#00B3FF", "#B388FF"], angle: 30 },
    { id: "neon", label: "Neon", colours: ["#FF00E5", "#00F0FF"], angle: 45 },
    { id: "ember", label: "Ember", colours: ["#FF9A3C", "#FF3D3D", "#7A0B2E"], angle: 90 },
    { id: "forest", label: "Forest", colours: ["#B7E778", "#2E8B57", "#0B4F3C"], angle: 60 },
    { id: "candy", label: "Candy", colours: ["#FF9A9E", "#FBC2EB", "#A6C1EE"], angle: 45 },
    { id: "gold", label: "Gold", colours: ["#FFF1B8", "#D4A72C", "#8A6414"], angle: 45 },
    { id: "ice", label: "Ice", colours: ["#FFFFFF", "#BFE9FF", "#7FB8FF"], angle: 90 },
    { id: "silver", label: "Silver", colours: ["#F5F7FA", "#8E9EAB"], angle: 90 }
]

var SPEC = /^(#[0-9A-Fa-f]{6}|black|white|dynoshell|theme(?:-(?:light|dark|left|right|opposite))?)(?:~(100|[1-9]?[0-9]))?(?:\/(100|[1-9]?[0-9]))?$/

// { base, tint, opacity } or null.
function parseSpec(text) {
    var m = SPEC.exec(typeof text === "string" ? text : "")

    if (!m)
        return null

    return {
        base: m[1].charAt(0) === "#" ? m[1].toUpperCase() : m[1],
        tint: m[2] === undefined ? 100 : Number(m[2]),
        opacity: m[3] === undefined ? 100 : Number(m[3])
    }
}

// Which ready-made gradient a { colours, angle } value is, or "".
function gradientId(value) {
    var hit = GRADIENTS.filter(function (g) {
        return g.colours.join() === value.colours.join() && (g.colours.length === 1 || g.angle === value.angle)
    })[0]

    return hit ? hit.id : ""
}

function percent(value) {
    var n = Number(value)

    return isFinite(n) ? Math.round(Math.max(0, Math.min(100, n))) : 100
}

// The stored text for the given parts (100 % is left out).
function specText(parts) {
    var tint = parts.tint === undefined ? 100 : percent(parts.tint)
    var opacity = parts.opacity === undefined ? 100 : percent(parts.opacity)

    return parts.base + (tint < 100 ? "~" + tint : "") + (opacity < 100 ? "/" + opacity : "")
}

// A valid colour text in its one form, or undefined.
function cleanSpec(text) {
    var parts = parseSpec(text)

    return parts === null ? undefined : specText(parts)
}

// The same colour with one part changed: withPart("theme/80", "tint", 40).
function withPart(text, part, value) {
    var parts = parseSpec(text) || { base: "theme", tint: 100, opacity: 100 }

    parts[part] = value
    return specText(parts)
}

// The same colour from another source, with its tint and opacity: "own" makes
// an own colour of what the source is now. DynoShell's shadow is taken as it
// is, and what comes after it is as opaque as it was.
function withBase(text, base, context) {
    var parts = parseSpec(text) || { base: "theme", tint: 100, opacity: 100 }

    if (base === "dynoshell")
        return base

    return specText({
        base: base === "own" ? hexOf(parts.base, context) || "#4F8CFF" : base,
        tint: parts.tint,
        opacity: opacityOf(text, context) * 100
    })
}

function followsTheme(text) {
    var parts = parseSpec(text)

    return parts !== null && (parts.base.indexOf("theme") === 0 || parts.base === "dynoshell")
}

function plainHex(value) {
    var rgb = Oklch.parse(value)

    return rgb === null ? "" : Oklch.toHex(rgb)
}

function themeColour(id, accent) {
    for (var i = 0; i < THEME_COLOURS.length; i++) {
        var step = THEME_COLOURS[i]

        if (step.id !== id)
            continue

        var from = Oklch.toOklch(accent)

        if (from === null)
            return ""

        if (step.light === 0 && step.turn === 0)
            return plainHex(accent)

        return Oklch.fromOklch(Math.max(0.12, Math.min(0.97, from.l + step.light)), from.c, (from.h + step.turn + 360) % 360)
    }

    return ""
}

// "#RRGGBB" of a colour text (without its opacity), or "" while the theme's
// colour is not known.
function hexOf(text, context) {
    var parts = parseSpec(text)
    var from = context || {}

    if (parts === null)
        return ""

    var hex = parts.base.charAt(0) === "#" ? parts.base
        : parts.base === "black" ? "#000000"
        : parts.base === "white" ? "#FFFFFF"
        : parts.base === "dynoshell" ? plainHex(from.shadow)
        : themeColour(parts.base, from.accent)

    return hex === "" || parts.tint === 100 ? hex : tinted(hex, parts.tint / 100)
}

// 0..1.
function opacityOf(text, context) {
    var parts = parseSpec(text)

    if (parts === null)
        return 1

    var own = context && parts.base === "dynoshell" && isFinite(Number(context.shadowOpacity)) ? Number(context.shadowOpacity) : 1

    return Math.max(0, Math.min(1, own * parts.opacity / 100))
}

// From black (0) to the full colour (1).
function tinted(hex, strength) {
    return Oklch.mix("#000000", hex, strength)
}

// ---------------------------------------------------------------------------
// Hyprland's colours

// "theme~60/80" -> "rgba(rrggbbaa)", or "" when it cannot be told yet.
function hyprColour(text, context) {
    var hex = hexOf(text, context)

    if (hex === "")
        return ""

    var alpha = Math.round(opacityOf(text, context) * 255).toString(16)

    return "rgba(" + hex.slice(1).toLowerCase() + (alpha.length < 2 ? "0" : "") + alpha + ")"
}

// "ee1a1a1a" (alpha first, as `hyprctl` prints a colour) -> "#1A1A1A/93", or
// "" for anything else.
function fromHyprColour(text) {
    var m = /^(?:0x)?([0-9a-fA-F]{1,8})$/.exec(String(text === undefined || text === null ? "" : text).trim())

    if (!m)
        return ""

    var full = ("00000000" + m[1]).slice(-8)

    return specText({ base: "#" + full.slice(2).toUpperCase(), opacity: parseInt(full.slice(0, 2), 16) / 255 * 100 })
}

// "ff33ccff ee00ff99 45deg" -> { colours: ["#33CCFF", "#00FF99/93"], angle: 45 }.
function fromHyprGradient(text) {
    var out = { colours: [], angle: 0 }

    String(text === undefined || text === null ? "" : text).trim().split(/\s+/).forEach(function (word) {
        var turn = /^(-?[0-9.]+)deg$/.exec(word)
        var colour = turn ? "" : fromHyprColour(word)

        if (turn)
            out.angle = ((Math.round(Number(turn[1])) % 360) + 360) % 360
        else if (colour !== "")
            out.colours.push(colour)
    })

    return out
}
