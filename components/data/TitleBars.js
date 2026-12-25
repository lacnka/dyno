.pragma library
.import "WindowOptions.js" as WindowOptions
.import "WindowActions.js" as WindowActions
.import "WindowRules.js" as WindowRules

// Title bars with a red, a yellow and a green button for every app window (R71):
// what can be chosen, and what is sent to DynoShell's Hyprland plugin
// (plugins/titlebars; its options.hpp reads the other end). Pure and unit-tested.
//
// The same plugin takes colour out of windows without focus (R77), with title
// bars or without: Hyprland has no option for that.
//
// Kept as JSON: { on, <key of OPTIONS>: value, apps: [{ app, as }] }. A choice
// that is as usual is left out.

// Rows of Settings > Window Look > Title bar (see WindowOptions.js for the parts).
var OPTIONS = [
    { key: "look", section: "look", type: "choice", oneOf: ["theme", "glass", "black"], def: "theme", title: "Bar colours", icon: "palette",
      choices: [["theme", "Theme colours"], ["glass", "Glass"], ["black", "Black, like the Island"]],
      help: "Glass needs the blur of the Blur tab.", words: "title bar style glass black theme transparent" },
    { key: "height", section: "look", type: "int", min: 24, max: 56, def: 32, unit: " px", title: "Bar height", icon: "size", words: "title bar" },
    { key: "line", section: "look", type: "bool", def: true, title: "Line under the bar", icon: "region", words: "title bar separator" },
    { key: "floating", section: "look", type: "bool", def: false, title: "Only on floating windows", icon: "layers", words: "title bar tiled",
      help: "Windows that follow the layout have none then." },

    { key: "side", section: "buttons", type: "choice", oneOf: ["left", "right"], def: "left", title: "Where the buttons are", icon: "swap",
      choices: [["left", "Left, like macOS"], ["right", "Right"]], words: "title bar close minimise maximise red yellow green" },
    { key: "button", section: "buttons", type: "int", min: 10, max: 22, def: 13, unit: " px", title: "Button size", icon: "size", words: "title bar traffic lights" },
    { key: "gap", section: "buttons", type: "int", min: 4, max: 20, def: 8, unit: " px", title: "Space between buttons", icon: "spacing", words: "title bar" },
    { key: "grey", section: "buttons", type: "bool", def: true, title: "Grey in other windows", icon: "opacity", words: "title bar unfocused inactive colour",
      help: "Only the window you use has coloured buttons; the others get them while you point at them." },

    { key: "title", section: "title", type: "bool", def: true, title: "Show the title", icon: "eye", words: "title bar name caption" },
    { key: "align", section: "title", type: "choice", oneOf: ["left", "center", "right"], def: "center", title: "Title position", icon: "layouts", needs: "title",
      choices: [["left", "Left"], ["center", "Middle"], ["right", "Right"]], words: "title bar align" },
    { key: "size", section: "title", type: "int", min: 9, max: 20, def: 13, unit: " px", title: "Title size", icon: "size", needs: "title", words: "title bar font" },
    { key: "weight", section: "title", type: "choice", oneOf: ["400", "500", "600", "700"], def: "600", title: "Title weight", icon: "text", needs: "title",
      choices: [["400", "Normal"], ["500", "Medium"], ["600", "Strong"], ["700", "Bold"]], words: "title bar font bold" },
    { key: "double", section: "title", type: "choice", oneOf: ["maximise", "minimise", "nothing"], def: "maximise", title: "Double click on the bar", icon: "mouse",
      choices: [["maximise", "Maximises the window"], ["minimise", "Minimises the window"], ["nothing", "Does nothing"]], words: "title bar maximise minimise" },

    { key: "gtk", section: "apps", type: "bool", def: true, title: "Match apps with their own bar", icon: "apps", words: "title bar gnome gtk headerbar csd button layout",
      help: "GNOME and other GTK apps draw their own title bar: their buttons move to the same side and get the same colours. Your own GTK settings come back when title bars are turned off." }
]

var SECTIONS = [
    { id: "look", heading: "The bar", icon: "windows" },
    { id: "buttons", heading: "Buttons", icon: "power" },
    { id: "title", heading: "Title and double click", icon: "text" },
    { id: "apps", heading: "Apps that draw their own bar", icon: "apps" }
]

// What one app can have instead.
var APP_CHOICES = [
    { value: "auto", label: "As usual" },
    { value: "never", label: "No title bar" },
    { value: "always", label: "Always a title bar" },
    { value: "theme", label: "Theme colours" },
    { value: "glass", label: "Glass" },
    { value: "black", label: "Black" }
]

var MOST_APPS = 64

// The rows as search entries (SettingsCatalog.js).
function searchEntries() {
    return OPTIONS.map(function (o) {
        return { page: "windowlook", title: o.title, keywords: o.words, tab: "titlebar" }
    })
}

function has(o, key) {
    return Object.prototype.hasOwnProperty.call(o, key)
}

function rowsOf(section) {
    return OPTIONS.filter(function (o) { return o.section === section })
}

// A window class, a part of one with * for the rest, or several ("Code|code").
function cleanApp(text) {
    var name = WindowRules.namesOf(String(text === undefined || text === null ? "" : text).trim()).join("|")

    return name.length <= 256 && !/[\x00-\x1f]/.test(name) ? name : ""
}

// Two texts stand for the same app when they share a name.
function sameApp(a, b) {
    var others = WindowRules.namesOf(String(b).toLowerCase())

    return WindowRules.namesOf(String(a).toLowerCase()).some(function (n) { return others.indexOf(n) >= 0 })
}

// Only what was chosen: { on?, <key>?, apps? } with valid values.
function parse(text) {
    var raw
    var out = {}

    try { raw = JSON.parse(text) } catch (e) { return out }
    if (raw === null || typeof raw !== "object" || Array.isArray(raw))
        return out

    if (raw.on === true)
        out.on = true

    OPTIONS.forEach(function (o) {
        var value = has(raw, o.key) ? WindowOptions.clean(o, raw[o.key]) : undefined

        if (value !== undefined && value !== o.def)
            out[o.key] = value
    })

    var seen = {}
    var apps = (Array.isArray(raw.apps) ? raw.apps : []).filter(function (a) {
        var name = a !== null && typeof a === "object" ? cleanApp(a.app) : ""

        if (name === "" || has(seen, name.toLowerCase()) || !APP_CHOICES.some(function (c) { return c.value === a.as }))
            return false

        seen[name.toLowerCase()] = true
        return true
    }).slice(0, MOST_APPS).map(function (a) { return { app: cleanApp(a.app), as: a.as } })

    if (apps.length > 0)
        out.apps = apps

    return out
}

// Every value, chosen or not.
function values(text) {
    var chosen = parse(text)
    var out = { on: chosen.on === true, apps: chosen.apps || [] }

    OPTIONS.forEach(function (o) { out[o.key] = has(chosen, o.key) ? chosen[o.key] : o.def })
    return out
}

// The text with one value changed (undefined: as usual again).
function withValue(text, key, value) {
    var next = parse(text)

    delete next[key]
    if (value !== undefined)
        next[key] = value

    return JSON.stringify(parse(JSON.stringify(next)))
}

function appChoice(text, app) {
    var hit = (parse(text).apps || []).filter(function (a) { return sameApp(a.app, app) })[0]

    return hit ? hit.as : "auto"
}

// One app has something else ("auto" takes it out of the list, unless `keep`).
function withApp(text, app, as, keep) {
    var name = cleanApp(app)
    var apps = (parse(text).apps || []).filter(function (a) { return !sameApp(a.app, name) })

    if (name !== "" && (as !== "auto" || keep === true))
        apps = apps.concat([{ app: name, as: as }])

    return withValue(text, "apps", apps.length > 0 ? apps : undefined)
}

// ---------------------------------------------------------------------------
// For the plugin

function hex(value) {
    var n = Math.round(Math.max(0, Math.min(1, value)) * 255)

    return (n < 16 ? "0" : "") + n.toString(16)
}

// "#RRGGBB" or "#AARRGGBB" (as QML writes colours) and how much of it -> "RRGGBBAA".
function rgba(colour, alpha) {
    var m = /^#([0-9a-f]{2})?([0-9a-f]{6})$/i.exec(String(colour))

    return m ? (m[2] + hex(alpha * (m[1] ? parseInt(m[1], 16) / 255 : 1))).toLowerCase() : "00000000"
}

// The colours of the three looks. `theme`: { bar, idle, text, dim, island, islandText }
// as "#RRGGBB". Each: bar, bar without focus, text, text without focus, line.
function palettes(theme) {
    return {
        theme: [rgba(theme.bar, 1), rgba(theme.idle, 1), rgba(theme.text, 1), rgba(theme.dim, 1), rgba(theme.text, 0.1)],
        glass: [rgba(theme.bar, 0.6), rgba(theme.idle, 0.45), rgba(theme.text, 1), rgba(theme.text, 0.6), rgba(theme.text, 0.12)],
        black: [rgba(theme.island, 1), rgba(theme.island, 1), rgba(theme.islandText, 1), rgba(theme.islandText, 0.5), rgba(theme.islandText, 0.12)]
    }
}

// The text after `hyprctl dynotitlebars`: what the plugin should show now.
// `extra`: { font, scale (of the text), doubleTime, fade (percent of colour
// that windows without focus lose) }.
function command(text, theme, extra) {
    var v = values(text)

    var fade = Math.round(Math.max(0, Math.min(100, extra.fade || 0)))

    if (!v.on)
        return fade > 0 ? "set bars=0&fade=" + fade : "off"

    var colours = palettes(theme)
    var pairs = [
        ["height", v.height], ["button", v.button], ["gap", v.gap], ["side", v.side], ["grey", v.grey ? 1 : 0], ["floating", v.floating ? 1 : 0],
        ["line", v.line ? 1 : 0], ["title", v.title ? 1 : 0], ["align", v.align], ["font", extra.font || "Sans"], ["size", Math.round(v.size * (extra.scale || 1))],
        ["weight", v.weight], ["look", v.look], ["double", v.double], ["doubletime", extra.doubleTime || 400], ["hidden", WindowActions.HIDDEN], ["fade", fade]
    ].concat(Object.keys(colours).map(function (look) { return [look, colours[look].join(",")] }))
        .concat(v.apps.reduce(function (all, a) {
            return all.concat(WindowRules.namesOf(a.app).map(function (name) {
                return ["app", name + "|" + (a.as === "never" || a.as === "always" ? a.as : "auto") + (["theme", "glass", "black"].indexOf(a.as) >= 0 ? "|" + a.as : "")]
            }))
        }, []))
        // DynoShell's Settings window draws its own.
        .concat([["app", "org.quickshell|never"]])

    return "set " + pairs.map(function (p) { return p[0] + "=" + encodeURIComponent(String(p[1])) }).join("&")
}

// ---------------------------------------------------------------------------
// Apps with their own title bar (plugins/titlebars/gtk.sh)

// GNOME's setting for where the buttons are; maximise stands where green is.
function gtkLayout(text) {
    return values(text).side === "right" ? ":minimize,maximize,close" : "close,minimize,maximize:"
}

// The same red, yellow and green (TrafficLights.qml has them too).
var LIGHTS = [["close", "#ff5f57", "#4d0503"], ["minimize", "#febc2e", "#5c3300"], ["maximize", "#28c840", "#033d05"]]

// GTK 4 (libadwaita) has `windowcontrols`, GTK 3 `button.titlebutton` and no
// `-gtk-icon-size` (it logs a warning in every app). The repeated class makes
// these rules win over a theme's. `version`: 3 or 4.
function gtkCss(text, version) {
    var v = values(text)
    var old = version === 3
    var out = ["/* Written by DynoShell (Settings > Window Look > Title bar). */"]
    var half = Math.round(v.gap / 2)
    var size = "min-width: " + v.button + "px; min-height: " + v.button + "px; "

    LIGHTS.forEach(function (light) {
        var name = "." + light[0] + "." + light[0] + "." + light[0]
        var button = (old ? "headerbar button.titlebutton" : "windowcontrols button") + name
        var picture = old ? " image" : " > image"

        out.push(button + " { background: none; box-shadow: none; border: none; outline: none; padding: 0; margin: 0 " + half + "px; " + size + "}")
        out.push(button + picture + " { background: " + light[1] + "; color: transparent; box-shadow: none; border-radius: 99px; padding: 0; margin: 0; "
            + size + (old ? "" : "-gtk-icon-size: " + Math.max(6, v.button - 4) + "px; ") + "}")
        out.push(button + ":hover" + picture + " { color: " + light[2] + "; }")
        out.push(button + ":active" + picture + " { background: shade(" + light[1] + ", 0.8); }")
        if (v.grey)
            out.push(button + ":backdrop:not(:hover)" + picture + " { background: rgba(128, 128, 128, 0.55); }")
    })

    return out.join("\n")
}

// ---------------------------------------------------------------------------
// Building and loading

// What build.sh and Hyprland said, for people. `code`: the exit code of the build.
function buildProblem(code, version) {
    if (code === 0) return ""
    if (code === 3) return "The compiler is missing. Install it with: sudo pacman -S --needed gcc pkgconf"
    if (code === 4) return "Files that Hyprland's own package needs are missing. Install them with: sudo pacman -S --needed hyprland glslang"
    if (code === 6) return "Hyprland was updated. Log out and in again; DynoShell's plugin is then built for the new version."
    if (code === 5) return "This DynoShell has no plugin for Hyprland " + (version || "of this version") + " yet. Update DynoShell; your windows stay as they are."

    return "Building DynoShell's plugin did not work. The details are in the log."
}

// One line of titlebars.sh -> { phase, problem }: what the service shows.
// phases: building, loading, on, waiting (for a new login), problem.
function progress(line, version) {
    var words = String(line).trim().split(" ")

    if (words[0] === "building" || words[0] === "loading")
        return { phase: words[0], problem: "" }
    if (words[0] === "ready")
        return { phase: "on", problem: "" }
    if (words[0] !== "problem")
        return null

    if (words[1] === "build")
        return { phase: words[2] === "6" ? "waiting" : "problem", problem: buildProblem(Number(words[2]) || 1, version) }
    if (words[1] === "login")
        return { phase: "waiting", problem: "DynoShell's plugin was updated. The new one starts when you log in again." }
    if (words[1] === "crashed")
        return { phase: "problem", problem: "Hyprland stopped while DynoShell's plugin was in it, so it was not started again. Try again if something else was the cause." }
    if (words[1] === "hyprland")
        return { phase: "problem", problem: "Hyprland does not answer." }

    return { phase: "problem", problem: "Hyprland did not take DynoShell's plugin: " + (words.slice(2).join(" ") || "no answer") }
}

// Under a switch that needs the plugin. `on`: what it says when all is well.
function switchWords(wanted, phase, version, on) {
    if (!wanted)
        return "DynoShell builds a small Hyprland plugin on this computer first. That takes a minute or two, once, and again after an update of Hyprland. No password is needed."
    if (phase === "building")
        return "Building the plugin for Hyprland " + version + "… You can go on working."

    return phase === "loading" ? "Starting…" : phase === "on" ? on : ""
}

// `hyprctl version -j` -> { version: "0.57.2", commit: "<hash>" }, or null.
function hyprland(text) {
    var raw

    try { raw = JSON.parse(text) } catch (e) { return null }
    if (raw === null || typeof raw !== "object")
        return null

    var commit = /^[0-9a-f]{7,64}$/i.test(String(raw.commit)) ? String(raw.commit).toLowerCase() : ""
    var version = String(raw.version || "") || (/v?([0-9]+\.[0-9]+(?:\.[0-9]+)?)/.exec(String(raw.tag)) || [])[1] || ""

    return /^[0-9][0-9.]*/.test(version) ? { version: (/^[0-9][0-9.]*/.exec(version))[0].replace(/\.$/, ""), commit: commit } : null
}

function supported(version) {
    return /^0\.5[567](\.|$)/.test(String(version))
}

// `hyprctl dynotitlebars state` -> { version, on, windows }, or null when the
// plugin is not loaded.
function state(text) {
    try {
        var raw = JSON.parse(text)
        return raw !== null && typeof raw === "object" && Array.isArray(raw.windows) ? raw : null
    } catch (e) {
        return null
    }
}
