.pragma library
.import "WindowOptions.js" as WindowOptions
.import "Quote.js" as Quote

// The animations of Hyprland for Settings > Windows (R70): which ones there
// are, their styles, the curves (ready-made and own) and the Lua. Pure data
// and functions, unit-tested.
//
// Stored are
//   animations: { windowsIn: { on: true, speed: 4, curve: "overshoot",
//                              style: "popin", amount: 80 }, fadeDim: { on: false } }
//   curves:     [{ id: "own-1", name: "Mine", type: "bezier", points: [x1, y1, x2, y2] },
//                { id: "own-2", name: "Jelly", type: "spring", mass, stiffness, damping }]
//   windowAnimation, workspaceAnimation, animationSpeed, animationCurve: the
//                quick choices, which set whole groups. An entry of its own in
//                `animations` counts more.
//
// `speed` is Hyprland's: tenths of a second. A spring has no speed, its three
// numbers say how long it takes (hyprutils, Spring.cpp).
// Names are from Hyprland's AnimationTree.cpp, styles from
// AnimationManager.cpp (styleValidInConfigVar).

var GROUPS = [
    { id: "windows", heading: "Windows", icon: "windows" },
    { id: "workspaces", heading: "Workspaces and scratchpad", icon: "layers" },
    { id: "fades", heading: "Fades", icon: "opacity" },
    { id: "panels", heading: "Panels and menus", icon: "popups" },
    { id: "other", heading: "Everything else", icon: "animation" },
    { id: "turning", heading: "Turning colours", icon: "repeat" }
]

// kind: which STYLES fit. `parent`: whose settings count while Hyprland has none for it.
var LEAVES = [
    { id: "windowsIn", group: "windows", parent: "windows", kind: "window", title: "A window opens", icon: "windows" },
    { id: "windowsOut", group: "windows", parent: "windows", kind: "window", title: "A window closes", icon: "windows" },
    { id: "windowsMove", group: "windows", parent: "windows", kind: "", title: "A window moves or changes size", icon: "size" },

    { id: "workspacesIn", group: "workspaces", parent: "workspaces", kind: "workspace", title: "The next workspace comes in", icon: "arrow-right" },
    { id: "workspacesOut", group: "workspaces", parent: "workspaces", kind: "workspace", title: "The last workspace goes out", icon: "arrow-right" },
    { id: "specialWorkspaceIn", group: "workspaces", parent: "specialWorkspace", kind: "workspace", title: "The scratchpad opens", icon: "layers" },
    { id: "specialWorkspaceOut", group: "workspaces", parent: "specialWorkspace", kind: "workspace", title: "The scratchpad closes", icon: "layers" },

    { id: "fadeIn", group: "fades", parent: "fade", kind: "", title: "An opening window fades in", icon: "opacity" },
    { id: "fadeOut", group: "fades", parent: "fade", kind: "", title: "A closing window fades out", icon: "opacity" },
    { id: "fadeSwitch", group: "fades", parent: "fade", kind: "", title: "Opacity follows the focus", icon: "focus" },
    { id: "fadeShadow", group: "fades", parent: "fade", kind: "", title: "The shadow follows the focus", icon: "shadow" },
    { id: "fadeGlow", group: "fades", parent: "fade", kind: "", title: "The glow follows the focus", icon: "sun" },
    { id: "fadeDim", group: "fades", parent: "fade", kind: "", title: "Dimming follows the focus", icon: "brightness" },
    { id: "border", group: "fades", parent: "global", kind: "", title: "The border colour follows the focus", icon: "palette" },
    { id: "fadeDpms", group: "fades", parent: "fade", kind: "", title: "The screen turns off and on", icon: "power" },

    { id: "layersIn", group: "panels", parent: "layers", kind: "layer", title: "A panel opens", icon: "popups" },
    { id: "layersOut", group: "panels", parent: "layers", kind: "layer", title: "A panel closes", icon: "popups" },
    { id: "fadeLayersIn", group: "panels", parent: "fadeLayers", kind: "", title: "An opening panel fades in", icon: "opacity" },
    { id: "fadeLayersOut", group: "panels", parent: "fadeLayers", kind: "", title: "A closing panel fades out", icon: "opacity" },
    { id: "fadePopupsIn", group: "panels", parent: "fadePopups", kind: "", title: "A menu fades in", icon: "text" },
    { id: "fadePopupsOut", group: "panels", parent: "fadePopups", kind: "", title: "A menu fades out", icon: "text" },

    { id: "zoomFactor", group: "other", parent: "global", kind: "", title: "The screen zooms", icon: "search" },
    { id: "monitorAdded", group: "other", parent: "global", kind: "", title: "A display is connected", icon: "display" },
    { id: "global", group: "other", parent: "", kind: "", title: "All others", icon: "animation", help: "Counts for every animation that is not set on its own, here or in your config." },

    { id: "borderangle", group: "turning", parent: "", kind: "angle", title: "The border turns", icon: "repeat", needs: "border" },
    { id: "shadowangle", group: "turning", parent: "", kind: "angle", title: "The shadow turns", icon: "repeat", since: "0.56", needs: "shadow" },
    { id: "glowangle", group: "turning", parent: "", kind: "angle", title: "The glow turns", icon: "repeat", since: "0.56", needs: "glow" }
]

// `amount`: the style takes a percentage, called `words`.
var STYLES = {
    window: [
        { id: "popin", label: "Pop in", amount: 80, words: "Starts at" }, { id: "slide", label: "Slide" }, { id: "slide top", label: "Slide from the top" },
        { id: "slide bottom", label: "Slide from the bottom" }, { id: "slide left", label: "Slide from the left" }, { id: "slide right", label: "Slide from the right" },
        { id: "gnomed", label: "Unfold" }
    ],
    workspace: [
        { id: "slide", label: "Slide sideways" }, { id: "slidevert", label: "Slide up and down" }, { id: "fade", label: "Fade" },
        { id: "slidefade", label: "Slide sideways and fade", amount: 20, words: "How far it slides" }, { id: "slidefadevert", label: "Slide up and fade", amount: 20, words: "How far it slides" }
    ],
    layer: [
        { id: "fade", label: "Fade" }, { id: "slide", label: "Slide" }, { id: "slide top", label: "Slide from the top" }, { id: "slide bottom", label: "Slide from the bottom" },
        { id: "slide left", label: "Slide from the left" }, { id: "slide right", label: "Slide from the right" }, { id: "popin", label: "Pop in", amount: 80, words: "Starts at" }
    ],
    angle: [{ id: "once", label: "Once, when it gets the focus" }, { id: "loop", label: "All the time" }]
}

// Ready-made curves. A cubic Bezier has points [x1, y1, x2, y2].
var CURVES = [
    { id: "dynoshell", label: "Quick", type: "bezier", points: [0.05, 0.9, 0.1, 1.05] },
    { id: "smooth", label: "Smooth", type: "bezier", points: [0.25, 0.1, 0.25, 1] },
    { id: "out", label: "Fast start, soft end", type: "bezier", points: [0.16, 1, 0.3, 1] },
    { id: "snappy", label: "Snappy", type: "bezier", points: [0.22, 1, 0.36, 1] },
    { id: "fluent", label: "Very fast start", type: "bezier", points: [0, 0, 0, 1] },
    { id: "in-out", label: "Soft start and end", type: "bezier", points: [0.65, 0, 0.35, 1] },
    { id: "in", label: "Slow start", type: "bezier", points: [0.32, 0, 0.67, 0] },
    { id: "linear", label: "Even", type: "bezier", points: [0, 0, 1, 1] },
    { id: "overshoot", label: "Overshoot", type: "bezier", points: [0.34, 1.56, 0.64, 1] },
    { id: "pull-back", label: "Pull back first", type: "bezier", points: [0.68, -0.6, 0.32, 1.6] },
    { id: "spring-calm", label: "Calm spring", type: "spring", mass: 1, stiffness: 170, damping: 26 },
    { id: "spring-firm", label: "Firm spring", type: "spring", mass: 1, stiffness: 420, damping: 36 },
    { id: "spring-lively", label: "Lively spring", type: "spring", mass: 1, stiffness: 260, damping: 20 },
    { id: "spring-bouncy", label: "Bouncy spring", type: "spring", mass: 1, stiffness: 300, damping: 13 },
    { id: "spring-jelly", label: "Jelly", type: "spring", mass: 1, stiffness: 180, damping: 7 }
]

var MAX_CURVES = 20
var MAX_NAME = 30
var SPRING_LIMITS = { mass: [0.6, 5], stiffness: [10, 1000], damping: [1, 100] }

// The quick choices (see animationLua).
var WINDOW_STYLES = { popin: "popin 80%", slide: "slide", gnomed: "gnomed" }
var WORKSPACE_STYLES = { slide: "slide", slidevert: "slidevert", fade: "fade" }

// One click sets the four quick choices.
var FEELS = [
    { id: "calm", label: "Calm", values: { windowAnimation: "popin", workspaceAnimation: "slide", animationSpeed: 6, animationCurve: "smooth" } },
    { id: "snappy", label: "Snappy", values: { windowAnimation: "popin", workspaceAnimation: "slide", animationSpeed: 3, animationCurve: "snappy" } },
    { id: "fluent", label: "Fluent", values: { windowAnimation: "slide", workspaceAnimation: "slide", animationSpeed: 4, animationCurve: "out" } },
    { id: "bouncy", label: "Bouncy", values: { windowAnimation: "popin", workspaceAnimation: "slide", animationSpeed: 5, animationCurve: "spring-bouncy" } },
    { id: "jelly", label: "Jelly", values: { windowAnimation: "popin", workspaceAnimation: "slidevert", animationSpeed: 5, animationCurve: "spring-jelly" } },
    { id: "unfold", label: "Unfold", values: { windowAnimation: "gnomed", workspaceAnimation: "slidevert", animationSpeed: 5, animationCurve: "dynoshell" } },
    { id: "slow", label: "Slow and soft", values: { windowAnimation: "fade", workspaceAnimation: "fade", animationSpeed: 9, animationCurve: "in-out" } },
    { id: "none", label: "None", values: { windowAnimation: "off", workspaceAnimation: "off" } }
]

function feelOf(values) {
    var hit = FEELS.filter(function (f) {
        return Object.keys(f.values).every(function (key) { return values && values[key] === f.values[key] })
    })[0]

    return hit ? hit.id : ""
}

// Each animation with its parts. A part that hyprland.lua sets itself (the
// example config of Hyprland sets most) no longer follows its parent, so the
// parts are always set too.
var WINDOW_LEAVES = ["windows", "windowsIn", "windowsOut", "windowsMove"]
var FADE_LEAVES = ["fade", "fadeIn", "fadeOut"]
var WORKSPACE_LEAVES = ["workspaces", "workspacesIn", "workspacesOut"]

function has(object, key) {
    return WindowOptions.has(object, key)
}

function leaf(id) {
    return LEAVES.filter(function (l) { return l.id === id })[0] || null
}

function leavesOf(group) {
    return LEAVES.filter(function (l) { return l.group === group })
}

function stylesOf(id) {
    var l = leaf(id)

    return l !== null && l.kind !== "" ? STYLES[l.kind] : []
}

function styleOf(id, style) {
    return stylesOf(id).filter(function (s) { return s.id === style })[0] || null
}

// ---------------------------------------------------------------------------
// Curves

// "bezier(0.1,0.9,0.2,1)": a curve written out, as read from the person's own config.
var INLINE = /^bezier\((-?[0-9.]{1,6}),(-?[0-9.]{1,6}),(-?[0-9.]{1,6}),(-?[0-9.]{1,6})\)$/

// "spring:easy": a spring of the person's own config. Hyprland does not tell its
// numbers, so it is used by name and drawn like a calm one. (DynoShell's own
// springs have a name in Hyprland too, but are only there while they are used.)
var NAMED = /^spring:(?!dynoshell)([A-Za-z0-9_. -]{1,40})$/

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value))
}

function rounded(value) {
    return Math.round(value * 1000) / 1000
}

function cleanPoints(points) {
    if (!Array.isArray(points) || points.length !== 4 || points.some(function (n) { return typeof n !== "number" || !isFinite(n) }))
        return null

    // Time only goes forward (x in 0..1); the way may go past both ends.
    return [rounded(clamp(points[0], 0, 1)), rounded(clamp(points[1], -1, 2)), rounded(clamp(points[2], 0, 1)), rounded(clamp(points[3], -1, 2))]
}

// One own curve in its one form, or null.
function cleanCurve(raw) {
    if (raw === null || typeof raw !== "object" || !/^own-[1-9][0-9]{0,3}$/.test(raw.id))
        return null

    var out = { id: raw.id, name: (typeof raw.name === "string" ? raw.name : "").replace(/[\u0000-\u001f]/g, " ").trim().slice(0, MAX_NAME) || "My curve", type: raw.type }

    if (raw.type === "bezier") {
        out.points = cleanPoints(raw.points)
        return out.points === null ? null : out
    }

    if (raw.type !== "spring")
        return null

    var fits = Object.keys(SPRING_LIMITS).every(function (key) {
        if (typeof raw[key] !== "number" || !isFinite(raw[key]))
            return false
        out[key] = Math.round(clamp(raw[key], SPRING_LIMITS[key][0], SPRING_LIMITS[key][1]) * 100) / 100
        return true
    })

    return fits ? out : null
}

function cleanCurves(raw) {
    var seen = {}

    return (Array.isArray(raw) ? raw : []).map(cleanCurve).filter(function (c) {
        if (c === null || seen[c.id])
            return false
        seen[c.id] = true
        return true
    }).slice(0, MAX_CURVES)
}

// The curve with this id, own or ready-made, or null.
function curveOf(id, own) {
    var written = INLINE.exec(typeof id === "string" ? id : "")

    if (written) {
        var points = cleanPoints([Number(written[1]), Number(written[2]), Number(written[3]), Number(written[4])])
        return points === null ? null : { id: id, label: "From my config", type: "bezier", points: points }
    }

    var named = NAMED.exec(typeof id === "string" ? id : "")

    if (named)
        return { id: id, label: "From my config", type: "spring", mass: 1, stiffness: 170, damping: 26, name: named[1] }

    return CURVES.concat(own || []).filter(function (c) { return c.id === id })[0] || null
}

function curveLabel(curve) {
    return curve === null ? "" : curve.label || curve.name
}

// What a curve list shows: ready-made ones, own ones, and the one in use when
// it is neither. `forAngle`: a spring cannot turn a colour evenly.
function curveChoices(own, current, forAngle) {
    var list = CURVES.concat(own || [])
    var extra = curveOf(current, own)

    if (extra !== null && !list.some(function (c) { return c.id === extra.id }))
        list = [extra].concat(list)

    return list.filter(function (c) { return !forAngle || c.type === "bezier" })
        .map(function (c) { return { value: c.id, label: curveLabel(c) } })
}

function nextCurveId(own) {
    var used = (own || []).map(function (c) { return Number(c.id.slice(4)) })

    return "own-" + (Math.max.apply(null, [0].concat(used)) + 1)
}

// A new own curve that starts as a copy of `from`.
function newCurve(own, type, from) {
    var id = nextCurveId(own)
    var name = (type === "spring" ? "Spring " : "Curve ") + id.slice(4)

    if (type === "spring")
        return from && from.type === "spring" ? { id: id, name: name, type: type, mass: from.mass, stiffness: from.stiffness, damping: from.damping }
            : { id: id, name: name, type: type, mass: 1, stiffness: 260, damping: 20 }

    return { id: id, name: name, type: "bezier", points: from && from.type === "bezier" ? from.points.slice() : [0.25, 0.1, 0.25, 1] }
}

function springAt(curve, t) {
    // Hyprland's own formula (hyprutils, Spring.cpp) from rest: x(0) = 0, target 1.
    var w = Math.sqrt(curve.stiffness / curve.mass)
    var g = curve.damping / (2 * curve.mass)

    if (Math.abs(g - w) <= Math.max(w, 1) * 0.0001)
        return 1 - Math.exp(-g * t) * (1 + g * t)
    if (g < w) {
        var d = Math.sqrt(w * w - g * g)
        return 1 - Math.exp(-g * t) * (Math.cos(d * t) + g / d * Math.sin(d * t))
    }

    var root = Math.sqrt(g * g - w * w)
    var r1 = -g + root
    var r2 = -g - root

    return 1 + (r2 * Math.exp(r1 * t) - r1 * Math.exp(r2 * t)) / (r1 - r2)
}

// Seconds until a spring stays within half a percent of its end (at most 6).
function springSeconds(curve) {
    var last = 0

    for (var t = 0; t <= 6; t += 0.01)
        if (Math.abs(1 - springAt(curve, t)) > 0.005)
            last = t

    return Math.min(6, last + 0.01)
}

function bezierAt(points, x) {
    if (x <= 0) return 0
    if (x >= 1) return 1

    function on(a, b, t) {
        return 3 * a * t * (1 - t) * (1 - t) + 3 * b * t * t * (1 - t) + t * t * t
    }

    var low = 0
    var high = 1

    for (var i = 0; i < 30; i++) {
        var middle = (low + high) / 2
        if (on(points[0], points[2], middle) < x) low = middle
        else high = middle
    }

    return on(points[1], points[3], (low + high) / 2)
}

// Where the animation is (0 start, 1 end, beyond while it overshoots) after a
// share `p` (0..1) of its time.
function valueAt(curve, p) {
    if (curve === null || p >= 1)
        return 1

    return curve.type === "spring" ? springAt(curve, Math.max(0, p) * springSeconds(curve)) : bezierAt(curve.points, p)
}

// How long it takes, in ms.
function milliseconds(curve, speed) {
    return curve !== null && curve.type === "spring" ? Math.round(springSeconds(curve) * 1000) : Math.round(speed * 100)
}

// Points of the graph of a curve, [[x, y], ...] with x from 0 to 1.
function samples(curve, count) {
    var out = []
    var seconds = curve.type === "spring" ? springSeconds(curve) : 1

    for (var i = 0; i <= count; i++)
        out.push([i / count, curve.type === "spring" ? springAt(curve, i / count * seconds) : bezierAt(curve.points, i / count)])

    return out
}

// ---------------------------------------------------------------------------
// The setting of one animation

function cleanEntry(id, raw, own) {
    var l = leaf(id)

    if (l === null || raw === null || typeof raw !== "object")
        return undefined
    if (raw.on === false)
        return { on: false }

    var curve = curveOf(raw.curve, own)
    var out = {
        on: true,
        speed: typeof raw.speed === "number" && isFinite(raw.speed) ? Math.round(clamp(raw.speed, 0.1, 100) * 10) / 10 : 5,
        curve: curve !== null && !(l.kind === "angle" && curve.type === "spring") ? raw.curve : l.kind === "angle" ? "linear" : "dynoshell"
    }
    var style = styleOf(id, raw.style)

    if (l.kind === "angle" && style === null)
        style = STYLES.angle[0]
    if (style !== null) {
        out.style = style.id
        if (style.amount !== undefined)
            out.amount = typeof raw.amount === "number" && isFinite(raw.amount) ? Math.round(clamp(raw.amount, 0, 100)) : style.amount
    }

    return out
}

function cleanEntries(raw, own) {
    var out = {}

    if (raw === null || typeof raw !== "object" || Array.isArray(raw))
        return out

    LEAVES.forEach(function (l) {
        var entry = has(raw, l.id) ? cleanEntry(l.id, raw[l.id], own) : undefined

        if (entry !== undefined)
            out[l.id] = entry
    })

    return out
}

// `hyprctl -j animations` -> { windowsIn: { on, speed, curve, style, amount } }
// with what really counts for each one: a part Hyprland was told nothing about
// follows its parent. Unreadable text gives {}.
function parseLive(text) {
    var data

    try { data = JSON.parse(text) } catch (e) { return {} }

    if (!Array.isArray(data) || !Array.isArray(data[0]))
        return {}

    var nodes = {}
    var beziers = { linear: "linear" }

    data[0].forEach(function (n) { if (n !== null && typeof n === "object" && typeof n.name === "string") nodes[n.name] = n })
    ;(Array.isArray(data[1]) ? data[1] : []).forEach(function (b) {
        if (b !== null && typeof b === "object" && typeof b.name === "string")
            beziers[b.name] = "bezier(" + [b.X0, b.Y0, b.X1, b.Y1].join(",") + ")"
    })

    function counts(name, parent) {
        var steps = { windowsIn: "windows", fadeLayers: "fade", fadePopups: "fade", specialWorkspace: "workspaces" }
        var node = nodes[name]

        while (node !== undefined && node.overridden !== true && name !== "global") {
            name = parent || steps[name] || "global"
            parent = ""
            node = nodes[name]
        }

        return node
    }

    var out = {}

    LEAVES.forEach(function (l) {
        if (!has(nodes, l.id))
            return

        var node = counts(l.id, l.parent)

        if (l.kind === "angle" && nodes[l.id].overridden !== true)
            node = nodes[l.id]
        if (node === undefined || node.enabled !== true) {
            out[l.id] = { on: false }
            return
        }

        var style = String(node.style || "")
        var part = /^(.*?) ?([0-9]{1,3})%$/.exec(style)
        // One of DynoShell's: "dynoshell-smooth", "dynoshell-own-1", "spring:dynoshell-spring-bouncy".
        var name = String(node.bezier).replace(/^(spring:)?dynoshell-/, "")
        var known = /^(spring:dynoshell-|dynoshell-own-)/.test(node.bezier) || curveOf(name, []) !== null && String(node.bezier).indexOf("dynoshell") === 0

        out[l.id] = { on: true, speed: Number(node.speed) || 1, curve: known ? name : beziers[node.bezier] || String(node.bezier), style: part ? part[1] : style }
        if (part)
            out[l.id].amount = Number(part[2])
    })

    return out
}

// What the rows of one animation show: the person's choice, else what
// Hyprland does now (`live`), else Hyprland's default.
function shown(id, values, live) {
    var own = values && values.animations && has(values.animations, id) ? values.animations[id] : undefined
    var from = own || (live && has(live, id) ? live[id] : { on: leaf(id).kind !== "angle", speed: 8, curve: "dynoshell" })
    var curves = values ? values.curves : []
    var full = cleanEntry(id, { on: true, speed: from.speed, curve: from.curve, style: from.style, amount: from.amount }, curves)

    full.on = from.on
    full.own = own !== undefined
    if (full.style === undefined)
        full.style = stylesOf(id).length > 0 ? stylesOf(id)[0].id : ""
    if (full.amount === undefined && styleOf(id, full.style) !== null)
        full.amount = styleOf(id, full.style).amount

    return full
}

// A copy of the stored entries with one part of one animation changed.
function withPart(values, live, id, part, value) {
    var next = {}
    var entry = shown(id, values, live)
    var stored = values && values.animations || {}

    Object.keys(stored).forEach(function (key) { next[key] = stored[key] })

    entry[part] = value
    // Another style starts with its own usual amount; any change switches it on.
    if (part === "style")
        delete entry.amount
    if (part !== "on")
        entry.on = true

    next[id] = cleanEntry(id, entry, values ? values.curves : [])
    return next
}

// "0.4 s, Overshoot, Pop in 80 %" or "Off".
function summaryOf(id, entry, own) {
    if (!entry.on)
        return "Off"

    var curve = curveOf(entry.curve, own)
    var style = styleOf(id, entry.style)
    var seconds = milliseconds(curve, entry.speed) / 1000

    // How long a spring of the person's own config takes is not known.
    return (NAMED.test(entry.curve) ? [] : [seconds.toFixed(seconds < 0.1 ? 2 : 1) + " s"]).concat([curveLabel(curve)])
        .concat(style === null ? [] : [style.label + (style.amount !== undefined ? " " + entry.amount + " %" : "")]).join(", ")
}

// ---------------------------------------------------------------------------
// Lua

// Hyprland 0.55 and 0.56 call a spring's damping "dampening".
function curveLua(name, curve) {
    var body = curve.type === "spring"
        ? "type = \"spring\", mass = " + curve.mass + ", stiffness = " + curve.stiffness + ", damping = " + curve.damping + ", dampening = " + curve.damping
        : "type = \"bezier\", points = { { " + curve.points[0] + ", " + curve.points[1] + " }, { " + curve.points[2] + ", " + curve.points[3] + " } }"

    return "hl.curve(" + Quote.lua(name) + ", { " + body + " })"
}

// The animations that the stored values set. One that is in this list before a
// change and not after it only gets the config's own values back with a reload.
function traces(values) {
    var found = Object.keys(values && values.animations || {})

    lua({ windowAnimation: (values || {}).windowAnimation || "hyprland", workspaceAnimation: (values || {}).workspaceAnimation || "hyprland" }, null).forEach(function (line) {
        var name = /leaf = "([a-zA-Z]+)"/.exec(line)

        if (name)
            found.push(name[1])
    })

    return found
}

// The lines for the stored values: the curves in use, the quick choices, then
// the animations set on their own.
function lua(values, info) {
    var v = values || {}
    var own = v.curves || []
    var curves = []
    var names = {}
    var lines = []

    function nameOf(id) {
        if (NAMED.test(id))
            return Quote.lua(NAMED.exec(id)[1])
        if (!has(names, id)) {
            names[id] = id === "dynoshell" ? "dynoshell" : INLINE.test(id) ? "dynoshell-config-" + (Object.keys(names).length + 1) : "dynoshell-" + id
            curves.push(curveLua(names[id], curveOf(id, own)))
        }

        return Quote.lua(names[id])
    }

    function on(name, speed, curve, style) {
        var kind = curveOf(curve, own).type
        var body = "{ leaf = " + Quote.lua(name) + ", enabled = true, speed = " + speed
            + ", " + kind + " = " + nameOf(curve) + (style ? ", style = " + Quote.lua(style) : "") + " }"

        lines.push("hl.animation(" + body + ")")
    }

    function off(name) {
        lines.push("hl.animation({ leaf = " + Quote.lua(name) + ", enabled = false })")
    }

    var speed = has(v, "animationSpeed") ? v.animationSpeed : 5
    var quick = has(v, "animationCurve") && curveOf(v.animationCurve, own) !== null ? v.animationCurve : "dynoshell"
    var w = has(v, "windowAnimation") ? v.windowAnimation : "hyprland"
    var ws = has(v, "workspaceAnimation") ? v.workspaceAnimation : "hyprland"

    // "fade": windows only fade in and out (no movement); "off": not even that.
    if (w === "off" || w === "fade")
        WINDOW_LEAVES.forEach(off)
    if (w === "off")
        FADE_LEAVES.forEach(off)
    else if (w !== "hyprland" && w !== "fade")
        WINDOW_LEAVES.forEach(function (name) { on(name, speed, quick, WINDOW_STYLES[w]) })

    if (ws === "off")
        WORKSPACE_LEAVES.forEach(off)
    else if (ws !== "hyprland")
        WORKSPACE_LEAVES.forEach(function (name) { on(name, speed, quick, WORKSPACE_STYLES[ws]) })

    var entries = v.animations || {}

    LEAVES.forEach(function (l) {
        if (!has(entries, l.id) || !WindowOptions.supported(l, info || null))
            return

        var e = entries[l.id]

        if (e.on)
            on(l.id, e.speed, curveOf(e.curve, own) !== null ? e.curve : "dynoshell", e.style ? e.style + (e.amount !== undefined ? " " + e.amount + "%" : "") : "")
        else
            off(l.id)
    })

    return curves.concat(lines)
}
