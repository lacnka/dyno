.pragma library
.import "WindowOptions.js" as WindowOptions
.import "WindowRules.js" as WindowRules
.import "Quote.js" as Quote

// Settings of their own for one workspace, one screen, the scratchpad, and
// for a window that is alone on its workspace (Settings > Windows, R70). Pure
// data and functions, unit-tested.
//
// A place is { at: "workspace:3", set: { gapsOut: 0, ... } }. `at` is
//   workspace:NAME   a number or a name
//   screen:NAME      an output, for every workspace on it
//   special:NAME     a scratchpad; special:* for all of them
//   alone:one        a workspace with one tiled window
//   alone:full       a workspace with a maximised window
// `set` holds only what the person chose there. A place without anything
// chosen is not kept.
//
// Hyprland's workspace rules do the gaps and the layout; how the windows look
// there is a window rule that matches the place. Where several places fit the
// same workspace, the later one in this order wins: screen, scratchpads,
// workspace, alone.

var MAX_PLACES = 60

var KINDS = ["screen", "special", "workspace", "alone"]

var NAME = /^[^\u0000-\u001f"\\\[\]]{1,32}$/
var SCREEN = /^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$/

// ---------------------------------------------------------------------------
// What can be set. The fields are those of WindowOptions.js; `like` is the
// option there that counts while nothing is chosen here.

var HOME = [
    { key: "screen", type: "text", title: "Screen", icon: "display", maxLength: 64, pattern: "^([A-Za-z0-9][A-Za-z0-9._-]*)?$", placeholder: "DP-1", def: "",
      help: "Counts when the workspace is opened next.", problem: "The name of a screen, such as DP-1." },
    { key: "first", type: "bool", title: "The first one shown on that screen", icon: "eye", def: false, help: "When Hyprland starts or the screen is connected. Choose a screen first." },
    { key: "keep", type: "bool", title: "Keep it when it is empty", icon: "location", def: false, help: "Other workspaces go away with their last window." },
    { key: "label", type: "text", title: "Name", icon: "text", maxLength: 32, pattern: "^[^\\u0000-\\u001f\"\\\\]*$", placeholder: "Mail", def: "",
      help: "Shown by bars instead of the number. Counts when the workspace is opened next.", problem: "No quotes or backslashes." }
]

var SIDE = [["", "As everywhere"], ["left", "Left"], ["right", "Right"], ["top", "Top"], ["bottom", "Bottom"], ["center", "Centre"]]
var DIRECTION = [["", "As everywhere"], ["right", "To the right"], ["left", "To the left"], ["down", "Down"], ["up", "Up"]]

function choice(o) {
    o.type = "choice"
    o.def = ""
    o.oneOf = o.choices.map(function (c) { return c[0] })
    return o
}

function gap(o) {
    o.type = "int"
    o.min = 0
    o.max = 500
    o.usual = o.key === "gapsIn" ? 60 : 200
    o.unit = " px"
    o.def = 20
    return o
}

var SPACE = [
    choice({ key: "layout", title: "Layout here", icon: "layouts", choices: [["", "As everywhere"]].concat(WindowOptions.LAYOUTS) }),
    choice({ key: "side", title: "Big window side", icon: "windows", choices: SIDE, help: "For the Master layout." }),
    choice({ key: "direction", title: "New columns go", icon: "arrow-right", choices: DIRECTION, help: "For the Scrolling layout." }),
    gap({ key: "gapsOut", title: "Gaps at the screen edge", icon: "spacing", like: "gapsOut" }),
    gap({ key: "gapsIn", title: "Gaps between windows", icon: "windows", like: "gapsIn" }),
    choice({ key: "switchStyle", title: "How it comes in", icon: "animation", help: "Counts when the workspace is opened next.",
        choices: [["", "As everywhere"], ["slide", "Slide sideways"], ["slidevert", "Slide up and down"], ["fade", "Fade"], ["slidefade 20%", "Slide sideways and fade"], ["slidefadevert 20%", "Slide up and fade"]] }),
    gap({ key: "gapsOutTop", title: "Gap at the top edge", icon: "arrow-up", like: "gapsOutTop", side: "top", adv: true }),
    gap({ key: "gapsOutBottom", title: "Gap at the bottom edge", icon: "arrow-down", like: "gapsOutBottom", side: "bottom", adv: true }),
    gap({ key: "gapsOutLeft", title: "Gap at the left edge", icon: "spacing", like: "gapsOutLeft", side: "left", adv: true }),
    gap({ key: "gapsOutRight", title: "Gap at the right edge", icon: "spacing", like: "gapsOutRight", side: "right", adv: true }),
    gap({ key: "gapsFloat", title: "Floating windows keep off the edge", icon: "layers", like: "gapsFloat", adv: true })
]

var SIDES = SPACE.filter(function (o) { return o.side !== undefined })

// How windows look there: the same effects a window rule has.
var LOOK = WindowRules.EFFECTS.filter(function (o) { return o.group === "look" && ["dimAround", "opacityExact"].indexOf(o.key) < 0 })

// Shown while nothing is chosen: the option of the same name that counts for
// all windows.
var LIKE = { rounding: "rounding", roundingPower: "roundingPower", borderSize: "borderSize", borderActive: "borderActive", borderInactive: "borderInactive" }

var GROUPS = [
    { id: "home", heading: "Where it lives", icon: "display", rows: HOME },
    { id: "space", heading: "Layout and gaps", icon: "layouts", rows: SPACE },
    { id: "look", heading: "How windows look there", icon: "palette", rows: LOOK }
]

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value)
}

// ---------------------------------------------------------------------------
// Places

function kindOf(at) {
    return String(at).split(":")[0]
}

function nameOf(at) {
    return String(at).slice(String(at).indexOf(":") + 1)
}

function isNumber(name) {
    return /^[1-9][0-9]{0,8}$/.test(name)
}

// A workspace name as a person types it: a number, or a name that Hyprland
// does not read as a number or as the scratchpad.
function goodName(name) {
    return isNumber(name) || (NAME.test(name) && name.trim() === name && !/^[+-]?[0-9.]+$/.test(name) && name.indexOf("special") !== 0)
}

// The place, or "" when it is not one.
function cleanAt(at) {
    if (typeof at !== "string" || at.indexOf(":") < 0)
        return ""

    var name = nameOf(at)

    switch (kindOf(at)) {
    case "workspace": return goodName(name) ? at : ""
    case "screen": return SCREEN.test(name) ? at : ""
    case "special": return name === "*" || (NAME.test(name) && name.trim() === name) ? at : ""
    case "alone": return name === "one" || name === "full" ? at : ""
    }

    return ""
}

// The rows that make sense for a place.
function groupsOf(at) {
    var kind = kindOf(at)

    return GROUPS.filter(function (g) { return g.id !== "home" || kind === "workspace" })
}

function rowsOf(at, group, folded) {
    var g = groupsOf(at).filter(function (one) { return one.id === group })[0]

    return (g ? g.rows : []).filter(function (o) {
        return folded === (o.adv === true) && (kindOf(at) !== "alone" || group !== "space" || o.like === "gapsOut" || o.side !== undefined)
    })
}

function tableOf(at) {
    return groupsOf(at).reduce(function (all, g) { return all.concat(rowsOf(at, g.id, false), rowsOf(at, g.id, true)) }, [])
}

// How places stand below each other, which is also how they are written.
function rank(at) {
    var kind = kindOf(at)
    var name = nameOf(at)

    return [KINDS.indexOf(kind), name === "*" || name === "one" ? 0 : isNumber(name) ? 1 : 2, isNumber(name) ? Number(name) : 0, name.toLowerCase(), name]
}

function compare(a, b) {
    var x = rank(a)
    var y = rank(b)

    for (var i = 0; i < x.length; i++)
        if (x[i] !== y[i])
            return x[i] < y[i] ? -1 : 1

    return 0
}

function cleanSet(at, raw) {
    var out = {}

    if (!isObject(raw))
        return out

    tableOf(at).forEach(function (o) {
        if (!has(raw, o.key))
            return

        var value = WindowOptions.clean(o, o.type === "text" && typeof raw[o.key] === "string" ? raw[o.key].trim() : raw[o.key])

        if (value !== undefined && value !== "" && value !== false)
            out[o.key] = value
    })

    return out
}

function cleanPlaces(raw) {
    var seen = {}

    return (Array.isArray(raw) ? raw : []).map(function (place) {
        var at = isObject(place) ? cleanAt(place.at) : ""

        return { at: at, set: at === "" ? {} : cleanSet(at, place.set) }
    }).filter(function (place) {
        var good = place.at !== "" && Object.keys(place.set).length > 0 && !has(seen, place.at)

        seen[place.at] = true
        return good
    }).sort(function (a, b) { return compare(a.at, b.at) }).slice(0, MAX_PLACES)
}

function setOf(places, at) {
    return ((places || []).filter(function (p) { return p.at === at })[0] || { set: {} }).set
}

// The places with everything chosen for one of them replaced.
function withSet(places, at, set) {
    return cleanPlaces((places || []).filter(function (p) { return p.at !== at }).concat([{ at: at, set: set }]))
}

// ---------------------------------------------------------------------------
// The rows

// What each row shows: what was chosen here, else what counts everywhere.
function shown(at, set, effective) {
    var out = {}
    var all = effective || {}

    tableOf(at).forEach(function (o) {
        var like = o.like || LIKE[o.key]

        out[o.key] = has(set, o.key) ? set[o.key]
            : o.side !== undefined && has(set, "gapsOut") ? set.gapsOut
            : o.follows !== undefined && has(set, o.follows) ? set[o.follows]
            : like !== undefined && all[like] !== undefined ? all[like] : o.def
    })

    return out
}

// The set with one row changed; `undefined` takes it out. What Hyprland only
// knows as one value is filled in with what was shown.
function withPart(at, set, key, value, effective) {
    var next = JSON.parse(JSON.stringify(set))
    var now = shown(at, set, effective)

    if (value === undefined)
        delete next[key]
    else
        next[key] = value

    // Without the gap of all sides, a side that was not chosen is as it is
    // everywhere; when all four are, nothing is left to set.
    if (SIDES.some(function (o) { return has(next, o.key) }) && !has(next, "gapsOut")) {
        var everywhere = shown(at, {}, effective)

        SIDES.forEach(function (o) {
            if (!has(next, o.key))
                next[o.key] = value === undefined ? everywhere[o.key] : now[o.key]
        })

        if (value === undefined && SIDES.every(function (o) { return next[o.key] === everywhere[o.key] }))
            SIDES.forEach(function (o) { delete next[o.key] })
    }

    if (value !== undefined && key === "borderInactive" && !has(next, "borderActive"))
        next.borderActive = now.borderActive

    if (key === "screen" && (value === undefined || value === ""))
        delete next.first

    return cleanSet(at, next)
}

// Whether a row does something now.
function usable(at, set, key, effective) {
    var layout = set.layout || (effective ? effective.windowLayout : "")

    return key === "first" ? has(set, "screen")
        : key === "side" ? layout === "master"
        : key === "direction" ? layout === "scrolling" : true
}

// The row for the screen offers the connected ones.
function rowFor(o, screens) {
    if (o.key !== "screen" || !screens || screens.length === 0)
        return o

    return { key: o.key, type: "choice", title: o.title, icon: o.icon, help: o.help, def: "",
        choices: [["", "Any screen"]].concat(screens.map(function (s) { return [s.name, s.name + (s.words ? " (" + s.words + ")" : "")] })) }
}

function titleOf(at, set) {
    var name = nameOf(at)

    switch (kindOf(at)) {
    case "workspace": return (isNumber(name) ? "Workspace " + name : name) + (set && set.label ? ": " + set.label : "")
    case "special": return name === "*" ? "Every scratchpad" : name === "special" ? "The scratchpad" : "Scratchpad " + name
    case "alone": return name === "one" ? "A window on its own" : "A maximised window"
    }

    return name
}

function summaryOf(at, set, most) {
    return WindowRules.wordsOf(tableOf(at), set, most)
}

// For the picture at the top of the tab: Hyprland's options as they are there.
function picture(at, set, effective) {
    var out = {}
    var now = shown(at, set, effective)

    Object.keys(effective || {}).forEach(function (key) { out[key] = effective[key] })

    Object.keys(LIKE).concat(SPACE.filter(function (o) { return o.like !== undefined }).map(function (o) { return o.key })).forEach(function (key) {
        if (now[key] !== undefined)
            out[key] = now[key]
    })

    if (set.layout) out.windowLayout = set.layout
    if (set.side) out.masterOrientation = set.side
    if (set.noShadow || set.plain) out.windowShadow = false
    if (set.noGlow || set.plain) out.windowGlow = false
    if (set.noBlur) out.windowBlur = false
    if (set.noDim) out.dimInactive = false
    if (set.plain) out.borderSize = 0
    if (has(set, "opacity")) out.activeOpacity = (out.activeOpacity === undefined ? 1 : out.activeOpacity) * set.opacity / 100
    if (has(set, "opacity") || has(set, "opacityUnfocused")) out.inactiveOpacity = (out.inactiveOpacity === undefined ? 1 : out.inactiveOpacity) * now.opacityUnfocused / 100
    if (set.opaque) out.activeOpacity = out.inactiveOpacity = 1

    return out
}

// ---------------------------------------------------------------------------
// A window on its own: one switch for "no gaps, border, corners or shadow"

var EDGE = { gapsOut: 0, borderSize: 0, rounding: 0, noShadow: true }

function isEdgeToEdge(places) {
    return ["alone:one", "alone:full"].every(function (at) {
        var set = setOf(places, at)

        return Object.keys(EDGE).every(function (key) { return set[key] === EDGE[key] })
    })
}

function withEdgeToEdge(places, on) {
    return ["alone:one", "alone:full"].reduce(function (all, at) {
        var set = JSON.parse(JSON.stringify(setOf(all, at)))

        Object.keys(EDGE).forEach(function (key) {
            if (on)
                set[key] = EDGE[key]
            else if (set[key] === EDGE[key])
                delete set[key]
        })
        if (on)
            SIDES.forEach(function (o) { delete set[o.key] })

        return withSet(all, at, set)
    }, cleanPlaces(places))
}

// ---------------------------------------------------------------------------
// Lua

// Hyprland's selector for the windows and gaps of a place. A numbered
// workspace is written as a range: the rule then stands after the ones for its
// screen, also when hyprland.lua has a rule for "3" further up, which a rule
// with the same text would be merged into.
function selector(at) {
    var name = nameOf(at)

    switch (kindOf(at)) {
    case "screen": return "m[" + name + "]"
    case "special": return name === "*" ? "s[true]" : "special:" + name
    case "alone": return name === "one" ? "w[tv1]s[false]" : "f[1]s[false]"
    }

    return isNumber(name) ? "r[" + name + "-" + name + "]" : "name:" + name
}

// Where a workspace lives is bound to its own name.
function homeSelector(at) {
    return isNumber(nameOf(at)) ? nameOf(at) : "name:" + nameOf(at)
}

function homeLua(set) {
    var out = []

    if (has(set, "screen")) out.push("monitor = " + Quote.lua(set.screen))
    if (has(set, "screen") && set.first) out.push("default = true")
    if (set.keep) out.push("persistent = true")
    if (has(set, "label")) out.push("default_name = " + Quote.lua(set.label))

    return out
}

function spaceLua(set) {
    var out = []
    var opts = []

    if (has(set, "layout")) out.push("layout = " + Quote.lua(set.layout))
    if (has(set, "side")) opts.push("orientation = " + Quote.lua(set.side))
    if (has(set, "direction")) opts.push("direction = " + Quote.lua(set.direction))
    if (opts.length > 0) out.push("layout_opts = { " + opts.join(", ") + " }")

    if (has(set, "gapsIn")) out.push("gaps_in = " + set.gapsIn)
    if (SIDES.some(function (o) { return has(set, o.key) }))
        out.push("gaps_out = { " + SIDES.map(function (o) { return o.side + " = " + (has(set, o.key) ? set[o.key] : has(set, "gapsOut") ? set.gapsOut : o.def) }).join(", ") + " }")
    else if (has(set, "gapsOut"))
        out.push("gaps_out = " + set.gapsOut)
    if (has(set, "gapsFloat")) out.push("float_gaps = " + set.gapsFloat)
    if (has(set, "switchStyle")) out.push("animation = " + Quote.lua(set.switchStyle))

    return out
}

function lua(places, info, context) {
    var lines = []

    cleanPlaces(places).forEach(function (place) {
        var home = homeLua(place.set)
        var space = spaceLua(place.set)
        var look = {}

        LOOK.forEach(function (o) {
            if (has(place.set, o.key))
                look[o.key] = place.set[o.key]
        })

        var effects = WindowRules.effectsLua("window", look, info, context)
        var where = Quote.lua(selector(place.at))

        if (home.length > 0)
            lines.push("hl.workspace_rule({ workspace = " + Quote.lua(homeSelector(place.at)) + ", " + home.join(", ") + " })")
        if (space.length > 0)
            lines.push("hl.workspace_rule({ workspace = " + where + ", " + space.join(", ") + " })")
        // A floating window over the one that is alone keeps its look.
        if (effects.length > 0)
            lines.push("hl.window_rule({ name = " + Quote.lua("dynoshell-" + place.at) + ", match = { workspace = " + where
                + (kindOf(place.at) === "alone" ? ", float = false" : "") + " }, " + effects.join(", ") + " })")
    })

    return lines
}

// What these rules leave in the running Hyprland. Rules count in the order in
// which they came, so each one also names the one before it: a new place in
// between needs a reload.
function traces(places) {
    var out = []
    var before = { space: "", look: "" }

    cleanPlaces(places).forEach(function (place) {
        var parts = { space: false, look: false }

        Object.keys(place.set).forEach(function (key) {
            var look = LOOK.some(function (o) { return o.key === key })

            if (look || SPACE.some(function (o) { return o.key === key }))
                parts[look ? "look" : "space"] = true

            out.push("place " + place.at + " " + (SIDES.some(function (o) { return o.key === key }) ? "gapsOut" : key)
                + (key === "animation" ? (place.set[key] === "none" ? " none" : " style") : ""))
        })

        ;["space", "look"].forEach(function (part) {
            if (!parts[part])
                return

            out.push("place " + part + " " + before[part] + " > " + place.at)
            before[part] = place.at
        })
    })

    return out
}

// The last place with a rule for how windows look, or "".
function lastLook(places) {
    return cleanPlaces(places).filter(function (p) { return LOOK.some(function (o) { return has(p.set, o.key) }) }).map(function (p) { return p.at }).pop() || ""
}

function followsTheme(places) {
    return WindowRules.followsTheme((Array.isArray(places) ? places : []).map(function (p) { return { set: p.set } }))
}

// ---------------------------------------------------------------------------
// What there is now

function list(text) {
    var data

    try { data = JSON.parse(text) } catch (e) { return [] }

    return Array.isArray(data) ? data.filter(isObject) : []
}

// `hyprctl -j workspaces` -> [{ at, windows, screen, layout }], sorted.
// (0.57 has the name people type as `address`; `name` is what bars show.)
function openWorkspaces(text) {
    return list(text).map(function (w) {
        var name = typeof w.address === "string" && w.address !== "" ? w.address : Number(w.id) > 0 ? String(w.id) : String(w.name || "")
        var at = name === "special" ? "special:special" : name.indexOf("special:") === 0 ? name : "workspace:" + name.replace(/^name:/, "")

        return { at: cleanAt(at), windows: Number(w.windows) || 0, screen: String(w.monitor || ""), layout: String(w.tiledLayout || "") }
    }).filter(function (w) { return w.at !== "" }).sort(function (a, b) { return compare(a.at, b.at) })
}

// `hyprctl -j monitors` -> [{ at, name, words }].
function openScreens(text) {
    return list(text).map(function (m) {
        var name = String(m.name || "")
        var model = String(m.model || "").trim()

        return { at: cleanAt("screen:" + name), name: name, words: [model, m.width > 0 ? m.width + " × " + m.height : ""].filter(function (w) { return w !== "" }).join(", ") }
    }).filter(function (s) { return s.at !== "" })
}

// The rows of one kind: the places that have settings, are open or were just
// added, each once.
function rowsFor(kind, places, open, added) {
    var all = (places || []).map(function (p) { return p.at }).concat((open || []).map(function (o) { return o.at }), added || [])
        .filter(function (at) { return kindOf(at) === kind })

    return all.filter(function (at, i) { return all.indexOf(at) === i }).sort(compare)
}
