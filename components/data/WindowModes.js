.pragma library
.import "WindowOptions.js" as WindowOptions

// Modes that turn costly window effects off for a while (Settings > Windows,
// Automatic; R70): Gaming while an app is fullscreen, Power saver on battery.
// Pure data and functions, unit-tested; WindowModeManager.qml watches for the
// moments and InputOptionsManager.qml sends the Lua.
//
// A mode is laid over the settings and never stored as one. Hyprland itself
// keeps what was there (the Lua table `dynoshell_mode`), so the way back is
// right whatever hyprland.lua says, and also after DynoShell was stopped
// while a mode was on.

// The rows, in the form of WindowOptions.js so that OptionRow.qml draws them.
var EFFECTS = [
    { key: "blur", type: "bool", def: true, title: "No blur", icon: "opacity", help: "The most work for the graphics card.",
      lua: { "decoration.blur.enabled": false } },
    { key: "shadow", type: "bool", def: true, title: "No shadow and glow", icon: "shadow",
      lua: { "decoration.shadow.enabled": false, "decoration.glow.enabled": false } },
    { key: "animations", type: "bool", def: true, title: "No animations", icon: "animation", help: "Living borders, wobble and motion blur too.",
      lua: { "animations.enabled": false, "decoration.motion_blur.enabled": false } },
    { key: "solid", type: "bool", def: false, title: "Nothing see-through or dimmed", icon: "eye", help: "Windows without focus keep their colours too.",
      lua: { "decoration.active_opacity": 1, "decoration.inactive_opacity": 1, "decoration.fullscreen_opacity": 1, "decoration.dim_inactive": false } },
    { key: "edges", type: "bool", def: false, title: "No gaps and round corners", icon: "size", help: "For windows beside a game, or a small screen.",
      lua: { "general.gaps_in": 0, "general.gaps_out": 0, "decoration.rounding": 0 } }
]

var MODES = [
    { id: "gaming", label: "Gaming", icon: "play", about: "Everything for the app in front.",
      when: [
          { key: "auto", type: "bool", def: false, title: "When an app is fullscreen", icon: "focus", help: "Ends as soon as it is not on a screen any more. A maximised window does not count." },
          { key: "which", type: "choice", def: "all", oneOf: ["all", "games"], choices: [["all", "Every app"], ["games", "Games only"]], title: "Which apps", icon: "apps", needs: "auto",
            help: "Games are apps from Steam, Wine and gamescope, and those that call themselves a game." },
          { key: "apps", type: "text", def: "", pattern: "^[A-Za-z0-9 ._,+-]{0,200}$", maxLength: 200, title: "More games", icon: "text", needs: "games", placeholder: "minecraft, heroic",
            help: "Parts of app names, with commas between them.", problem: "Letters, digits, dots, dashes and commas only." }
      ] },
    { id: "saver", label: "Power saver", icon: "battery", about: "Less work for the graphics card, so the battery lasts longer.",
      when: [
          { key: "battery", type: "bool", def: false, title: "On battery power", icon: "battery" },
          { key: "below", type: "int", def: 0, min: 0, max: 95, step: 5, unit: " %", title: "When the battery is below", icon: "bolt", help: "Only while it is not charging. 0 is never." },
          { key: "profile", type: "bool", def: false, title: "With the Power Saver profile", icon: "balance", help: "Settings > Power can turn that profile on by itself." }
      ] }
]

var GAME = /^(steam_app_|steam_proton|gamescope)|\.exe$/i

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

function mode(id) {
    return MODES.filter(function (m) { return m.id === id })[0] || null
}

function rowsOf(id) {
    return mode(id).when.concat(EFFECTS)
}

// What is stored: only what differs from the defaults.
function cleanModes(raw) {
    var out = {}

    if (raw === null || typeof raw !== "object" || Array.isArray(raw))
        return out

    MODES.forEach(function (m) {
        var from = raw[m.id]
        var set = {}

        if (from === null || typeof from !== "object")
            return
        rowsOf(m.id).forEach(function (o) {
            var v = has(from, o.key) ? WindowOptions.clean(o, from[o.key]) : undefined

            if (v !== undefined && v !== o.def)
                set[o.key] = v
        })
        if (Object.keys(set).length > 0)
            out[m.id] = set
    })

    return out
}

// Every row of a mode with its value.
function shown(modes, id) {
    var set = modes && modes[id] || {}
    var out = {}

    rowsOf(id).forEach(function (o) { out[o.key] = has(set, o.key) ? set[o.key] : o.def })

    return out
}

function withPart(modes, id, key, value) {
    var out = {}

    MODES.forEach(function (m) { out[m.id] = shown(modes, m.id) })
    if (value === undefined)
        delete out[id][key]
    else
        out[id][key] = value

    return cleanModes(out)
}

function usable(modes, id, option) {
    var now = shown(modes, id)

    return option.needs === "auto" ? now.auto : option.needs === "games" ? now.auto && now.which === "games" : true
}

// ---------------------------------------------------------------------------
// When a mode is on

function list(text) {
    var data

    try {
        data = JSON.parse(text)
    } catch (e) {
        return []
    }

    return Array.isArray(data) ? data.filter(function (one) { return one !== null && typeof one === "object" }) : []
}

// One name for a workspace: Hyprland 0.57 numbers only the numbered ones.
function place(workspace) {
    var w = workspace || {}

    return typeof w.address === "string" && w.address !== "" ? w.address : typeof w.name === "string" ? w.name : ""
}

// The fullscreen windows that are on a screen now, from `hyprctl -j clients`
// and `hyprctl -j monitors`: [{ app, title, game }].
function fullscreenApps(clients, monitors) {
    var seen = {}

    list(monitors).forEach(function (m) {
        [m.activeWorkspace, m.specialWorkspace].forEach(function (w) {
            if (place(w) !== "")
                seen[place(w)] = true
        })
    })

    return list(clients).filter(function (c) {
        // 1 is maximised, 2 fullscreen, 3 both.
        return Number(c.fullscreen) >= 2 && has(seen, place(c.workspace))
    }).map(function (c) {
        var app = String(c["class"] || c.initialClass || "")

        return { app: app, title: String(c.title || app || "An app").slice(0, 60), game: c.contentType === "game" || GAME.test(app) || GAME.test(String(c.initialClass || "")) }
    })
}

function countsAsGame(window, names) {
    return window.game || names.split(",").map(function (n) { return n.trim().toLowerCase() }).some(function (n) { return n !== "" && window.app.toLowerCase().indexOf(n) >= 0 })
}

// Why a mode is on, in words, or "" while it is off. `facts` is { forced:
// { gaming, saver }, fullscreen, onBattery, percent (-1: no battery), saverProfile }.
function reason(modes, id, facts) {
    var now = shown(modes, id)

    if (facts.forced && facts.forced[id])
        return "You turned it on."

    if (id === "gaming") {
        var app = !now.auto ? undefined : (facts.fullscreen || []).filter(function (w) { return now.which === "all" || countsAsGame(w, now.apps) })[0]

        return app ? app.title + " is fullscreen." : ""
    }

    if (now.battery && facts.onBattery)
        return "The computer runs on battery."
    if (now.below > 0 && facts.onBattery && facts.percent >= 0 && facts.percent < now.below)
        return "The battery is at " + facts.percent + " %."

    return now.profile && facts.saverProfile ? "The Power Saver profile is on." : ""
}

function activeModes(modes, facts) {
    return MODES.map(function (m) { return { id: m.id, label: m.label, why: reason(modes, m.id, facts) } }).filter(function (m) { return m.why !== "" })
}

// ---------------------------------------------------------------------------
// Lua

// What the modes that are on lay over Hyprland's options: { name: value }.
function overrides(modes, active) {
    var out = {}

    active.forEach(function (m) {
        var now = shown(modes, m.id)

        EFFECTS.forEach(function (o) {
            if (now[o.key])
                Object.keys(o.lua).forEach(function (name) { out[name] = o.lua[name] })
        })
    })

    return out
}

// True while a mode keeps windows from being dimmed: then nothing takes their
// colour either (TitleBarManager.qml), which Hyprland has no option for.
function undimmed(over) {
    return (over || {})["decoration.dim_inactive"] === false
}

function isEmpty(over) {
    return Object.keys(over || {}).length === 0
}

// The names as `hyprctl getoption` has them.
function names(over) {
    return Object.keys(over || {}).map(function (name) { return name.replace(/\./g, ":") })
}

// The same text for the same overrides.
function key(over) {
    return Object.keys(over || {}).sort().map(function (name) { return name + "=" + over[name] }).join()
}

// Puts everything back. Harmless when no mode is on.
function offLua() {
    return "if dynoshell_mode then for k, v in pairs(dynoshell_mode) do hl.config({ [k] = v }) end dynoshell_mode = nil end"
}

// Keeps what there is and lays the overrides over it. An option this
// Hyprland does not have is left out.
function onLua(over) {
    var values = Object.keys(over).sort().map(function (name) { return "[\"" + name + "\"] = " + over[name] }).join(", ")

    return offLua() + "\ndynoshell_mode = {}\nfor k, v in pairs({ " + values + " }) do local was = hl.get_config(k)"
        + " if was ~= nil then dynoshell_mode[k] = was hl.config({ [k] = v }) end end"
}

// The Lua that goes from one state to another.
function lua(over) {
    return isEmpty(over) ? offLua() : onLua(over)
}
