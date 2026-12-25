.pragma library
.import "WindowRules.js" as WindowRules

// How new windows open (R71, Settings > Windows > New windows): one choice for
// all of them, and the list of apps that can have another. What one app has is
// an ordinary window rule (WindowRules.withMode). Pure and unit-tested.
//
// Kept in the options as "opening": { mode, size }; nothing: as the layout says.

var MODES = [
    { value: "", label: "Follow the layout", help: "Tiled beside the others, as Hyprland does." },
    { value: "float", label: "Floating", help: "Free on the screen, next to the mouse." },
    { value: "maximize", label: "Maximised", help: "As big as the space between the gaps." },
    { value: "fullscreen", label: "Fullscreen", help: "Over the whole screen." }
]

// What one app can have (WindowRules.withMode).
var APP_MODES = [
    { value: "", label: "As above" },
    { value: "float", label: "Floating" },
    { value: "tile", label: "Follow the layout" },
    { value: "maximize", label: "Maximised" },
    { value: "fullscreen", label: "Fullscreen" }
]

// How big a floating one is, in percent of the screen.
var SIZES = [
    { value: "", label: "As the app wants" },
    { value: "50", label: "Half the screen" },
    { value: "65", label: "Two thirds" },
    { value: "80", label: "Large" }
]

// DynoShell's own windows open where they were (WindowMemory.js).
var OWN = "org.quickshell"

function listed(table, value) {
    return table.some(function (o) { return o.value === value })
}

function clean(raw) {
    if (raw === null || typeof raw !== "object" || Array.isArray(raw) || raw.mode === "" || !listed(MODES, raw.mode))
        return undefined

    var out = { mode: raw.mode }

    if (raw.mode === "float" && raw.size !== "" && listed(SIZES, raw.size))
        out.size = raw.size

    return out
}

function modeOf(block) {
    var c = clean(block)

    return c ? c.mode : ""
}

// The rule for all windows. It stands before the ones for single apps, and
// leaves dialogs alone: they float already when Hyprland asks.
function lua(block) {
    var c = clean(block)

    if (!c)
        return []

    var size = c.size ? ["monitor_w*" + Number(c.size) / 100, "monitor_h*" + Number(c.size) / 100] : null

    return ["hl.window_rule({ name = \"dynoshell-new-windows\", match = { class = \"negative:" + WindowRules.exactly(OWN).replace(/\\/g, "\\\\") + "\", float = false }, "
        + c.mode + " = true"
        + (size ? ", size = " + WindowRules.pair(size[0], size[1]) : "")
        + (c.mode === "float" ? ", move = " + WindowRules.placeLua("mouse", 0, size) : "") + " })"]
}

// What stays in Hyprland until it reloads (see InputSettings.needsReload).
function traces(block) {
    var c = clean(block)

    return c ? ["new windows " + c.mode + (c.size ? " size" : "")] : []
}

// ---------------------------------------------------------------------------
// The apps

// The names an app's windows can have: the class its desktop file says, and the
// name of the file ("Code|code").
function classOf(entry) {
    var id = String(entry.id || "").replace(/\.desktop$/, "")
    var said = String(entry.startupClass || "").trim()
    var names = said !== "" && said !== id ? [said, id] : [id]

    return names.filter(function (n) { return n !== "" && !/[|"\\\x00-\x1f]/.test(n) }).join("|")
}

// The same for any choice per app (the title bars have one too). `named`: apps
// with a choice, `modeFor(app)`: what it is, "" for none.
function chosenList(entries, open, named, modeFor, query) {
    var list = []
    var known = {}

    entries.forEach(function (e) {
        var app = e ? classOf(e) : ""

        if (app === "" || e.noDisplay === true || known[app])
            return

        known[app] = true
        list.push({ app: app, name: String(e.name || app), icon: String(e.icon || "") })
    })

    function finder(name) {
        return list.filter(function (a) { return a.app.split("|").some(function (n) { return n.toLowerCase() === name.toLowerCase() }) })[0]
    }

    open.concat(named).forEach(function (name) {
        if (name === OWN || name === "")
            return

        var names = WindowRules.namesOf(name)
        var hit = names.map(finder).filter(Boolean)[0]

        if (!hit)
            list.push(hit = { app: names.join("|"), name: names[0], icon: names[0] })
        // The class that is really used is one of its names.
        else if (names.some(function (n) { return hit.app.split("|").indexOf(n) < 0 }))
            hit.app = hit.app.split("|").concat(names).filter(function (n, i, all) { return all.indexOf(n) === i }).join("|")
        if (open.indexOf(name) >= 0)
            hit.open = true
    })

    var words = String(query || "").toLowerCase().split(/\s+/).filter(Boolean)

    return list.map(function (a) {
        return { app: a.app, name: a.name, icon: a.icon, open: a.open === true, mode: modeFor(a.app) }
    }).filter(function (a) {
        var text = (a.name + " " + a.app).toLowerCase()
        return words.every(function (w) { return text.indexOf(w) >= 0 })
    }).sort(function (a, b) {
        return (b.mode !== "") - (a.mode !== "") || b.open - a.open || (a.name.toLowerCase() < b.name.toLowerCase() ? -1 : a.name.toLowerCase() > b.name.toLowerCase() ? 1 : 0)
    })
}
