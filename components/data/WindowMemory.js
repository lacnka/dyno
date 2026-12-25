.pragma library

// Where one of DynoShell's own windows was, and how it opens there again
// (R71: the Settings window is an ordinary window). Pure and unit-tested. What
// is kept is JSON: { state, floating, x, y, width, height }, with the place
// measured from the corner of the screen it is on.

var STATES = ["floating", "tiled", "maximised", "fullscreen"]

// Hyprland's regular expressions match the whole text.
var APP = "^(org\\.quickshell)$"

function whole(value) {
    return typeof value === "number" && isFinite(value) ? Math.round(value) : null
}

// What is left of a stored text; null when nothing (or nonsense) is stored.
function parse(text) {
    var raw

    try { raw = JSON.parse(text) } catch (e) { return null }

    if (raw === null || typeof raw !== "object" || Array.isArray(raw) || STATES.indexOf(raw.state) < 0)
        return null

    var out = { state: raw.state, floating: raw.state === "floating" || (raw.state !== "tiled" && raw.floating !== false) }
    var box = ["x", "y", "width", "height"].map(function (k) { return whole(raw[k]) })

    if (box.every(function (v) { return v !== null }) && box[2] >= 100 && box[3] >= 100) {
        out.x = box[0]
        out.y = box[1]
        out.width = box[2]
        out.height = box[3]
    }

    return out
}

// The screen a window is on: the one with its middle, else the first.
function screenOf(client, screens) {
    var x = client.x + client.width / 2
    var y = client.y + client.height / 2

    return screens.filter(function (s) {
        return x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height
    })[0] || screens[0] || null
}

// What to keep of the window as it is now (`client` of WindowActions.windows).
// A window that fills the screen or follows the layout keeps the size and place
// it had while it was floating.
function remember(before, client, screens) {
    var old = before || {}
    var out = { state: client.state, floating: client.floating }
    var screen = screenOf(client, screens)

    if (client.state === "floating" && screen !== null) {
        out.x = Math.round(client.x - screen.x)
        out.y = Math.round(client.y - screen.y)
        out.width = Math.round(client.width)
        out.height = Math.round(client.height)
    } else if (old.width !== undefined) {
        out.x = old.x
        out.y = old.y
        out.width = old.width
        out.height = old.height
    }

    return JSON.stringify(out)
}

function clamp(value, least, most) {
    return Math.max(least, Math.min(Math.max(least, most), value))
}

function pair(x, y) {
    return "{ \"" + Math.round(x) + "\", \"" + Math.round(y) + "\" }"
}

// The Lua that has to run before the window with this title opens: a rule of its
// own, which every call writes over. `screen`: { width, height } it opens on,
// `normal`: { width, height } of the first time, `smallest` the same.
function ruleLua(title, memory, screen, normal, smallest) {
    var m = memory || { state: "floating", floating: true }
    var has = m.width !== undefined
    var width = clamp(has ? m.width : normal.width, Math.min(smallest.width, screen.width), screen.width)
    var height = clamp(has ? m.height : normal.height, Math.min(smallest.height, screen.height), screen.height)
    // All of it on the screen, or in its middle the first time.
    var x = clamp(has ? m.x : (screen.width - width) / 2, 0, screen.width - width)
    var y = clamp(has ? m.y : (screen.height - height) / 2, 0, screen.height - height)

    return "hl.window_rule({ name = \"dynoshell-window\", match = { class = " + JSON.stringify(APP) + ", title = " + JSON.stringify("^(" + title + ")$") + " }"
        + ", float = " + m.floating
        + ", size = " + pair(width, height) + ", move = " + pair(x, y)
        + ", maximize = " + (m.state === "maximised") + ", fullscreen = " + (m.state === "fullscreen") + " })"
}
