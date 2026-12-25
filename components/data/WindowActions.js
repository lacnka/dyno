.pragma library
.import "WindowShortcuts.js" as WindowShortcuts

// What can be done with one window (R71): the menu of the green button, the
// window pill and the Settings window use it. Pure and unit-tested: it reads
// what `hyprctl -j` says and gives back Lua for `hyprctl eval`.
//
// A window is named by its address ("0x5581..."), which only ever comes from
// Hyprland; anything else is refused, so no other text reaches the Lua.

var HIDDEN = WindowShortcuts.HIDDEN

// The tag that DynoShell's title bars put on a window that has one; the number
// is the bar's height in pixels.
var BAR_TAG = /^dynoshell-bar-([0-9]{1,3})\*?$/

// ---------------------------------------------------------------------------
// Reading

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value)
}

function parseList(text) {
    try {
        var list = JSON.parse(text)
        return Array.isArray(list) ? list.filter(isObject) : []
    } catch (e) {
        return []
    }
}

// "0x5581" from "5581", "0x5581" or "address:0x5581"; "" for anything else.
function address(text) {
    var hit = /^(?:address:)?(?:0x)?([0-9a-f]{1,16})$/i.exec(String(text === undefined || text === null ? "" : text))

    return hit ? "0x" + hit[1].toLowerCase() : ""
}

function barHeight(tags) {
    return (Array.isArray(tags) ? tags : []).reduce(function (found, tag) {
        var hit = BAR_TAG.exec(String(tag))
        return hit ? Number(hit[1]) : found
    }, 0)
}

// "fullscreen", "maximised", "floating" or "tiled".
function stateOf(client) {
    var full = client.fullscreen === true ? 2 : Number(client.fullscreen) || 0

    return full >= 2 ? "fullscreen" : full === 1 ? "maximised" : client.floating === true ? "floating" : "tiled"
}

// `hyprctl -j clients` -> the windows, the one used last first.
function windows(text) {
    return parseList(text).filter(function (c) {
        return address(c.address) !== "" && c.mapped !== false && isObject(c.workspace)
    }).map(function (c) {
        return {
            address: address(c.address),
            app: String(c.class || c.initialClass || ""),
            title: String(c.title || ""),
            workspace: { id: Number(c.workspace.id) || 0, name: String(c.workspace.name || "") },
            state: stateOf(c),
            floating: c.floating === true,
            pinned: c.pinned === true,
            x: Array.isArray(c.at) ? Number(c.at[0]) || 0 : 0,
            y: Array.isArray(c.at) ? Number(c.at[1]) || 0 : 0,
            width: Array.isArray(c.size) ? Number(c.size[0]) || 0 : 0,
            height: Array.isArray(c.size) ? Number(c.size[1]) || 0 : 0,
            bar: barHeight(c.tags),
            order: Number(c.focusHistoryID)
        }
    }).sort(function (a, b) {
        return (a.order < 0 ? Infinity : a.order) - (b.order < 0 ? Infinity : b.order)
    })
}

function byAddress(list, which) {
    var want = address(which)

    return list.filter(function (w) { return want !== "" && w.address === want })[0] || null
}

// The window that has the focus, if it is on the workspace that is shown.
// `focused`: { id, name } of that workspace.
function active(list, focused) {
    var first = list[0]

    if (!first || first.order !== 0 || !focused)
        return null

    return first.workspace.id === focused.id || first.pinned || (first.workspace.name.indexOf("special") === 0 && first.workspace.name !== HIDDEN) ? first : null
}

// The hidden ones, the one hidden last first.
function minimised(list) {
    return list.filter(function (w) { return w.workspace.name === HIDDEN })
}

// The tiling layout of a workspace, from `hyprctl -j workspaces`; "" if unknown.
function layoutOf(text, id) {
    var hit = parseList(text).filter(function (w) { return w.id === id })[0]

    return hit ? String(hit.tiledLayout || "") : ""
}

// ---------------------------------------------------------------------------
// Doing

var MODES = [
    { id: "tiled", label: "Follow the layout", icon: "layouts" },
    { id: "floating", label: "Floating", icon: "layers" },
    { id: "maximised", label: "Maximised", icon: "size" },
    { id: "fullscreen", label: "Fullscreen", icon: "display" }
]

function modeLabel(id) {
    var hit = MODES.filter(function (m) { return m.id === id })[0]

    return hit ? hit.label : ""
}

// The places of the menu, as in WindowShortcuts.js ("Place windows").
var PLACES = [
    { id: "left", label: "Left half", at: [0, 0, 0.5, 1] },
    { id: "right", label: "Right half", at: [0.5, 0, 0.5, 1] },
    { id: "top", label: "Top half", at: [0, 0, 1, 0.5] },
    { id: "bottom", label: "Bottom half", at: [0, 0.5, 1, 0.5] },
    { id: "centre", label: "Centre", at: [0.2, 0.1, 0.6, 0.8] },
    { id: "top-left", label: "Top left quarter", at: [0, 0, 0.5, 0.5] },
    { id: "top-right", label: "Top right quarter", at: [0.5, 0, 0.5, 0.5] },
    { id: "bottom-left", label: "Bottom left quarter", at: [0, 0.5, 0.5, 0.5] },
    { id: "bottom-right", label: "Bottom right quarter", at: [0.5, 0.5, 0.5, 0.5] },
    { id: "all", label: "The whole free screen", at: [0, 0, 1, 1] }
]

function placeOf(id) {
    return PLACES.filter(function (p) { return p.id === id })[0] || null
}

function full(mode) {
    return "hl.dispatch(hl.dsp.window.fullscreen_state({ internal = " + mode + ", client = " + mode + ", action = \"set\", window = w })) "
}

function floats(yes) {
    return "hl.dispatch(hl.dsp.window.float({ action = \"" + (yes ? "enable" : "disable") + "\", window = w })) "
}

function pins(yes) {
    return "if w.pinned ~= " + yes + " then hl.dispatch(hl.dsp.window.pin({ action = \"" + (yes ? "enable" : "disable") + "\", window = w })) end "
}

var FOCUS = "hl.dispatch(hl.dsp.focus({ window = w })) "
var BACK = "local s = hl.get_active_workspace() if s and not (w.workspace and w.workspace.id == s.id) then hl.dispatch(hl.dsp.window.move({ window = w, workspace = s })) end " + FOCUS

// Lua for one thing done to one window; "" for something unknown.
//   "close" "minimise" "restore" "focus" "front"
//   "tiled" "floating" "maximised" "fullscreen"      put it in that state
//   "maximise"                                        and back again
//   "unfullscreen"                                    back from both
//   "pin" "unpin"                                     always on top
//   "place:<id of PLACES>"  "workspace:<1 to 10>"  "screen:next"
function lua(which, what) {
    var at = address(which)
    var body = ""
    var place = /^place:/.test(what) ? placeOf(what.slice(6)) : null
    var number = /^workspace:(10|[1-9])$/.exec(what)

    if (at === "")
        return ""

    if (what === "close") body = "hl.dispatch(hl.dsp.window.close({ window = w }))"
    else if (what === "minimise") body = pins(false) + "hl.dispatch(hl.dsp.window.move({ window = w, workspace = \"" + HIDDEN + "\", follow = false }))"
    else if (what === "restore") body = BACK
    else if (what === "focus") body = FOCUS
    else if (what === "front") body = FOCUS + "hl.dispatch(hl.dsp.window.bring_to_top())"
    else if (what === "tiled") body = pins(false) + full(0) + floats(false)
    else if (what === "floating") body = full(0) + floats(true)
    else if (what === "maximised") body = full(1)
    else if (what === "fullscreen") body = full(2)
    else if (what === "unfullscreen") body = full(0)
    else if (what === "maximise") body = "local on = tonumber(w.fullscreen) == 1 " + "if on then " + full(0) + "else " + full(1) + "end"
    else if (what === "pin") body = full(0) + floats(true) + pins(true)
    else if (what === "unpin") body = pins(false)
    else if (place !== null) body = pins(false) + FOCUS + WindowShortcuts.placeLua(place.at)
    else if (number) body = pins(false) + "hl.dispatch(hl.dsp.window.move({ window = w, workspace = " + number[1] + ", follow = false }))"
    else if (what === "screen:next") body = FOCUS + "hl.dispatch(hl.dsp.window.move({ monitor = \"+1\" }))"

    return body === "" ? "" : "local w = hl.get_window(\"address:" + at + "\") if not w then return end " + body.trim()
}

// ---------------------------------------------------------------------------
// The tiling layout of a workspace

var LAYOUTS = [
    { id: "dwindle", label: "Dwindle", help: "Each new window halves the space of the last one." },
    { id: "master", label: "Master", help: "One big window, the others beside it." },
    { id: "scrolling", label: "Scrolling", help: "Columns you scroll through." },
    { id: "monocle", label: "Monocle", help: "One window at a time, as big as the screen." }
]

function layoutLabel(id) {
    var hit = LAYOUTS.filter(function (l) { return l.id === id })[0]

    return hit ? hit.label : id === "" ? "" : id.charAt(0).toUpperCase() + id.slice(1)
}

// Gives the workspace that is shown another layout, until Hyprland reloads its
// config (what Settings > Workspaces keeps for it counts again then).
function layoutLua(id) {
    if (!LAYOUTS.some(function (l) { return l.id === id }))
        return ""

    return "local s = hl.get_active_workspace() if not s then return end local id = tonumber(s.id) or -1 "
        + "local name = s.special and s.name or id > 0 and tostring(id) or \"name:\" .. s.name "
        + "hl.workspace_rule({ workspace = name, layout = \"" + id + "\" })"
}

// ---------------------------------------------------------------------------
// The pill

// How many app pictures stand in the pill before the rest are dots.
var MOST_ICONS = 3

// The hidden windows as the pill draws them: { address, app, title, dot }.
function pillItems(list, open) {
    return list.map(function (w, i) {
        return { address: w.address, app: w.app, title: w.title, dot: !open && i >= MOST_ICONS }
    })
}

// Dots stand for at most this many; more windows than that are still in the
// opened pill.
var MOST_DOTS = 4

// The opened pill shows this many at most, the ones minimised last.
var MOST_OPEN = 12

function openItems(list) {
    return pillItems(list.slice(0, MOST_OPEN), true)
}

function closedItems(list) {
    return pillItems(list.slice(0, MOST_ICONS + MOST_DOTS), false)
}
