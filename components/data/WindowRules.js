.pragma library
.import "WindowOptions.js" as WindowOptions
.import "../theme/ThemeTints.js" as ThemeTints
.import "Quote.js" as Quote

// Rules for the windows of one app, and for panels and other layers, in
// Settings > Windows (R70). Pure data and functions, unit-tested.
//
// A window rule is { match: { app: "firefox", ... }, set: { mode: "float",
// opacity: 90, ... }, name: "...", off: true }; the last two only when used.
// `match` says which windows, `set` what happens; both hold only what the
// person chose. A panel rule is the same with `match: { layer: "waybar" }`.
//
// The rows below have the fields of WindowOptions.js. `group` is where a row
// stands in the editor, `lua` the name of a plain on/off effect of Hyprland.
// Effects come from Hyprland's WindowRuleEffectContainer.cpp and
// LuaBindingsInternal.hpp.

var MAX_RULES = 60
var MAX_NAME = 40

var YES_NO = [["", "Does not matter"], ["yes", "Yes"], ["no", "No"]]
var WORDS = "^[^\\u0000-\\u001f\"\\\\]*$"
var SIZE = "^[1-9][0-9]{0,4} ?[x×] ?[1-9][0-9]{0,4}$"
var PLACE = "^-?[0-9]{1,5} ?, ?-?[0-9]{1,5}$"
var WORKSPACE = "^(special(:[A-Za-z0-9_-]{1,32})?|[A-Za-z0-9][A-Za-z0-9 _-]{0,31})$"

// ---------------------------------------------------------------------------
// Which windows

var MATCHES = [
    { key: "app", type: "text", title: "App", icon: "windows", maxLength: 128, pattern: WORDS, placeholder: "firefox",
      help: "The window class, as in the list of open windows. * stands for anything: steam_app_*", problem: "No quotes or backslashes." },
    { key: "title", type: "text", title: "Title contains", icon: "text", maxLength: 128, pattern: WORDS, placeholder: "Picture-in-Picture",
      help: "Capital letters do not matter. * stands for anything.", problem: "No quotes or backslashes." },
    { key: "firstTitle", type: "text", title: "First title contains", icon: "text", maxLength: 128, pattern: WORDS, placeholder: "Save File", adv: true,
      help: "The title the window had when it opened.", problem: "No quotes or backslashes." },
    { key: "workspace", type: "text", title: "On workspace", icon: "windows", maxLength: 40, pattern: WORKSPACE, placeholder: "2", adv: true,
      help: "A number, a name, or special for the scratchpad.", problem: "A number, a name or special." },
    { key: "floating", type: "choice", title: "Is floating", icon: "layers", choices: YES_NO, adv: true },
    { key: "fullscreen", type: "choice", title: "Is fullscreen", icon: "display", choices: YES_NO, adv: true },
    { key: "focused", type: "choice", title: "Has the focus", icon: "focus", choices: YES_NO, adv: true },
    { key: "grouped", type: "choice", title: "Is in a group", icon: "layers", choices: YES_NO, adv: true },
    { key: "dialog", type: "choice", title: "Is a dialog", icon: "text", choices: YES_NO, adv: true },
    { key: "xwayland", type: "choice", title: "Is an X11 app", icon: "windows", choices: YES_NO, adv: true },
    { key: "content", type: "choice", title: "Shows", icon: "artwork", adv: true,
      choices: [["", "Does not matter"], ["photo", "A photo"], ["video", "A video"], ["game", "A game"]] },
    { key: "tag", type: "text", title: "Has the tag", icon: "location", maxLength: 32, pattern: "^[A-Za-z0-9_-]*$", placeholder: "work", adv: true,
      problem: "Letters, numbers, dashes and underscores only." }
]

// The Hyprland name of each yes/no match.
var FLAGS = { floating: "float", fullscreen: "fullscreen", focused: "focus", grouped: "group", dialog: "modal", xwayland: "xwayland" }

// ---------------------------------------------------------------------------
// What happens

var GROUPS = [
    { id: "open", heading: "Where it opens", icon: "windows", note: "Counts for windows opened after the change." },
    { id: "look", heading: "How it looks", icon: "palette", note: "Open windows change at once." },
    { id: "behaviour", heading: "How it behaves", icon: "cursor" },
    { id: "media", heading: "Games, video and privacy", icon: "display" }
]

var FLOATS = { mode: "float" }

var EFFECTS = [
    // ---- where it opens
    { key: "mode", group: "open", type: "choice", title: "Opens", icon: "windows",
      choices: [["", "As usual"], ["float", "Floating"], ["tile", "Tiled"], ["maximize", "Maximised"], ["fullscreen", "Fullscreen"]] },
    { key: "place", group: "open", type: "choice", title: "Place", icon: "cursor", needs: FLOATS, words: "position centre corner",
      choices: [["", "As usual"], ["center", "Centre"], ["top-left", "Top left"], ["top", "Top"], ["top-right", "Top right"], ["left", "Left"], ["right", "Right"],
          ["bottom-left", "Bottom left"], ["bottom", "Bottom"], ["bottom-right", "Bottom right"], ["mouse", "At the mouse"]] },
    { key: "margin", group: "open", type: "int", title: "Distance from the edge", icon: "spacing", unit: " px", min: 0, max: 400, def: 20,
      needs: { mode: "float", place: ["top-left", "top", "top-right", "left", "right", "bottom-left", "bottom", "bottom-right"] } },
    { key: "width", group: "open", type: "int", title: "Width", icon: "size", unit: " %", min: 5, max: 100, def: 60, needs: FLOATS, help: "Of the screen. Not chosen: as the app wants." },
    { key: "height", group: "open", type: "int", title: "Height", icon: "size", unit: " %", min: 5, max: 100, def: 60, needs: FLOATS, help: "Of the screen. Not chosen: as the app wants." },
    { key: "exactSize", group: "open", type: "text", title: "Exact size", icon: "size", maxLength: 13, pattern: SIZE, placeholder: "1280 x 720", needs: FLOATS, adv: true,
      help: "In pixels. Counts instead of width and height.", problem: "Two numbers: 1280 x 720" },
    { key: "exactPlace", group: "open", type: "text", title: "Exact place", icon: "cursor", maxLength: 15, pattern: PLACE, placeholder: "100, 60", needs: FLOATS, adv: true,
      help: "Pixels from the left and the top of the screen. Counts instead of the place.", problem: "Two numbers: 100, 60" },
    { key: "workspace", group: "open", type: "text", title: "Workspace", icon: "windows", maxLength: 40, pattern: WORKSPACE, placeholder: "2",
      help: "A number, a name, or special for the scratchpad.", problem: "A number, a name or special." },
    { key: "quietly", group: "open", type: "bool", title: "Do not switch to that workspace", icon: "eye", help: "The window opens there while you stay here." },
    { key: "monitor", group: "open", type: "text", title: "Screen", icon: "display", maxLength: 40, pattern: "^[A-Za-z0-9][A-Za-z0-9._-]*$", placeholder: "DP-1",
      help: "The name of the display, as in Settings > Display.", problem: "A name such as DP-1 or eDP-1." },
    { key: "pin", group: "open", type: "bool", title: "Show it on every workspace", icon: "location", needs: FLOATS },
    { key: "noFirstFocus", group: "open", type: "bool", lua: "no_initial_focus", title: "Open without taking the focus", icon: "focus" },
    { key: "group", group: "open", type: "choice", title: "Window group", icon: "layers", adv: true,
      choices: [["", "As usual"], ["set", "Opens as a group"], ["set always", "Opens as a group, every time"], ["new", "Opens as a group of its own"], ["lock always", "Locked group"],
          ["barred", "Is not put in the focused group"], ["invade", "Joins a locked group too"], ["deny", "Never in a group"]] },
    { key: "pseudo", group: "open", type: "bool", lua: "pseudo", title: "Keep its own size in the tile", icon: "size", adv: true },
    { key: "columnWidth", group: "open", type: "int", title: "Width of its column", icon: "size", unit: " %", min: 5, max: 100, def: 50, adv: true, help: "In the Scrolling layout." },
    { key: "noCloseFor", group: "open", type: "int", title: "Cannot be closed at first", icon: "timer", unit: " ms", min: 0, max: 10000, step: 250, def: 0, adv: true,
      help: "Against closing it by mistake right after it opens." },

    // ---- how it looks
    { key: "opacity", group: "look", type: "int", title: "Opacity", icon: "opacity", unit: " %", min: 10, max: 100, def: 100 },
    { key: "opacityUnfocused", group: "look", type: "int", title: "Opacity without focus", icon: "opacity", unit: " %", min: 10, max: 100, def: 100, follows: "opacity" },
    { key: "opacityFullscreen", group: "look", type: "int", title: "Opacity in fullscreen", icon: "opacity", unit: " %", min: 10, max: 100, def: 100, follows: "opacity", adv: true },
    { key: "opacityExact", group: "look", type: "bool", title: "Use exactly this opacity", icon: "opacity", adv: true,
      help: "Off: it is multiplied with the opacity for all windows." },
    { key: "opaque", group: "look", type: "bool", lua: "opaque", title: "Never see-through", icon: "eye" },
    { key: "rounding", group: "look", type: "int", title: "Rounded corners", icon: "size", unit: " px", min: 0, max: 100, def: 0, limitsOf: "decoration:rounding" },
    { key: "roundingPower", group: "look", type: "real", title: "Corner shape", icon: "size", unit: "", min: 1, max: 10, step: 0.1, def: 2, adv: true,
      help: "1 is a cut corner, 2 a circle, 4 a squircle as on a phone, 10 nearly square." },
    { key: "borderSize", group: "look", type: "int", title: "Border width", icon: "size", unit: " px", min: 0, max: 20, def: 1 },
    { key: "borderActive", group: "look", type: "colours", title: "Border with focus", icon: "palette", def: { colours: ["theme"], angle: 0 } },
    { key: "borderInactive", group: "look", type: "colours", title: "Border without focus", icon: "palette", def: { colours: ["#444444"], angle: 0 } },
    { key: "noBlur", group: "look", type: "bool", lua: "no_blur", title: "No blur behind it", icon: "opacity" },
    { key: "noShadow", group: "look", type: "bool", lua: "no_shadow", title: "No shadow", icon: "shadow" },
    { key: "noDim", group: "look", type: "bool", lua: "no_dim", title: "Never dimmed", icon: "brightness", help: "It keeps its colours too, where windows without focus lose some." },
    { key: "noGlow", group: "look", type: "bool", lua: "no_glow", title: "No glow", icon: "sun", since: "0.57", adv: true },
    { key: "plain", group: "look", type: "bool", title: "No decoration at all", icon: "windows", help: "No border, shadow, glow or group bar." },
    { key: "dimAround", group: "look", type: "bool", lua: "dim_around", title: "Dim everything around it", icon: "brightness" },
    { key: "xray", group: "look", type: "bool", lua: "xray", title: "Its blur shows the wallpaper", icon: "eye", adv: true, help: "And not the windows in between." },
    { key: "animation", group: "look", type: "choice", title: "Animation", icon: "animation",
      choices: [["", "As usual"], ["none", "None"], ["popin 80%", "Pop in"], ["popin 40%", "Pop in from small"], ["slide", "Slide"], ["slide top", "Slide from the top"],
          ["slide bottom", "Slide from the bottom"], ["slide left", "Slide from the left"], ["slide right", "Slide from the right"], ["gnomed", "Unfold"]] },
    { key: "noWobble", group: "look", type: "bool", lua: "no_wobble", title: "No wobble", icon: "wind", since: "0.57", adv: true },
    { key: "sharp", group: "look", type: "bool", lua: "nearest_neighbor", title: "Keep pixels sharp when scaled", icon: "apps", adv: true, help: "For pixel art and old games." },

    // ---- how it behaves
    { key: "awake", group: "behaviour", type: "choice", title: "Keep the screen awake", icon: "sun",
      choices: [["", "As usual"], ["focus", "While it has the focus"], ["fullscreen", "While it is fullscreen"], ["always", "While it is open"]] },
    { key: "minSize", group: "behaviour", type: "text", title: "Smallest size", icon: "size", maxLength: 13, pattern: SIZE, placeholder: "400 x 300", problem: "Two numbers: 400 x 300" },
    { key: "maxSize", group: "behaviour", type: "text", title: "Largest size", icon: "size", maxLength: 13, pattern: SIZE, placeholder: "1600 x 900", problem: "Two numbers: 1600 x 900" },
    { key: "keepRatio", group: "behaviour", type: "bool", lua: "keep_aspect_ratio", title: "Keep its shape when resized", icon: "size" },
    { key: "rememberSize", group: "behaviour", type: "bool", lua: "persistent_size", title: "Remember its size", icon: "size", help: "For a floating window, until you log out." },
    { key: "takeFocus", group: "behaviour", type: "choice", title: "When it asks for the focus", icon: "focus",
      choices: [["", "As usual"], ["yes", "It gets it"], ["no", "It does not"]] },
    { key: "noMouseFocus", group: "behaviour", type: "bool", lua: "no_follow_mouse", title: "Pointing at it does not focus it", icon: "cursor" },
    { key: "noFocus", group: "behaviour", type: "bool", lua: "no_focus", title: "Never gets the focus", icon: "focus", adv: true },
    { key: "stayFocused", group: "behaviour", type: "bool", lua: "stay_focused", title: "Keeps the focus until it closes", icon: "focus", adv: true },
    { key: "noMaximize", group: "behaviour", type: "bool", title: "The app cannot maximise itself", icon: "windows" },
    { key: "noFullscreen", group: "behaviour", type: "bool", title: "The app cannot go fullscreen itself", icon: "display" },
    { key: "noActivate", group: "behaviour", type: "bool", title: "The app cannot bring itself forward", icon: "focus", adv: true },
    { key: "myShortcuts", group: "behaviour", type: "bool", lua: "no_shortcuts_inhibit", title: "My shortcuts work in it", icon: "keyboard",
      help: "Even if the app wants every key, as remote desktops do." },
    { key: "scrollMouse", group: "behaviour", type: "real", title: "Mouse wheel speed in it", icon: "mouse", unit: "x", min: 0.1, max: 10, usual: 5, step: 0.1, def: 1 },
    { key: "scrollTouchpad", group: "behaviour", type: "real", title: "Touchpad scroll speed in it", icon: "touchpad", unit: "x", min: 0.1, max: 10, usual: 5, step: 0.1, def: 1 },
    { key: "confine", group: "behaviour", type: "bool", lua: "confine_pointer", title: "Keep the pointer inside", icon: "cursor", adv: true },
    { key: "noDrags", group: "behaviour", type: "bool", lua: "no_xdg_drags", title: "The app cannot be dragged by its title bar", icon: "cursor", since: "0.57", adv: true },
    { key: "noMaxSize", group: "behaviour", type: "bool", lua: "no_max_size", title: "Ignore the app's own size limit", icon: "size", adv: true },
    { key: "syncFullscreen", group: "behaviour", type: "choice", title: "Tell the app that it is fullscreen", icon: "display", adv: true,
      choices: [["", "As usual"], ["yes", "Always"], ["no", "No"]] },
    { key: "allowInput", group: "behaviour", type: "bool", lua: "allows_input", title: "Always give it the keyboard", icon: "keyboard", adv: true, help: "For X11 apps that say they do not want it." },
    { key: "tag", group: "behaviour", type: "text", title: "Give it the tag", icon: "location", maxLength: 32, pattern: "^[A-Za-z0-9_-]*$", placeholder: "work", adv: true,
      help: "Other rules can look for it.", problem: "Letters, numbers, dashes and underscores only." },

    // ---- games, video and privacy
    { key: "noShare", group: "media", type: "bool", lua: "no_screen_share", title: "Hide it when the screen is shared", icon: "eye", help: "Others see a black area, in recordings too." },
    { key: "content", group: "media", type: "choice", title: "Treat it as", icon: "artwork",
      choices: [["", "What the app says"], ["photo", "A photo"], ["video", "A video"], ["game", "A game"]] },
    { key: "immediate", group: "media", type: "bool", lua: "immediate", title: "Show frames at once", icon: "bolt",
      help: "Less delay in games; the picture may tear. Needs \"Allow tearing\" and a fullscreen window." },
    { key: "noVrr", group: "media", type: "bool", lua: "no_vrr", title: "No variable refresh rate", icon: "display" },
    { key: "renderUnfocused", group: "media", type: "bool", lua: "render_unfocused", title: "Keep drawing in the background", icon: "play",
      help: "For games that stop when you leave their workspace." },
    { key: "noAutoHdr", group: "media", type: "bool", lua: "no_auto_hdr", title: "No automatic HDR", icon: "sun", since: "0.56", adv: true },
    { key: "tonemap", group: "media", type: "choice", title: "HDR tone mapping", icon: "sun", since: "0.56", adv: true,
      choices: [["", "As usual"], ["on", "On"], ["off", "Off"], ["clamp", "Cut off"], ["limited", "Limited"]] },
    { key: "noAlpha", group: "media", type: "bool", lua: "force_rgbx", title: "Ignore the see-through parts it draws", icon: "opacity", adv: true }
]

// ---------------------------------------------------------------------------
// Panels and other layers

var LAYER_MATCHES = [
    { key: "layer", type: "text", title: "Panel", icon: "windows", maxLength: 128, pattern: WORDS, placeholder: "waybar",
      help: "Its namespace, as in the list of open panels. * stands for anything.", problem: "No quotes or backslashes." }
]

var LAYER_GROUPS = [
    { id: "layer", heading: "What happens", icon: "opacity", note: "Open panels change at once." }
]

var LAYER_EFFECTS = [
    { key: "blur", group: "layer", type: "bool", lua: "blur", title: "Blur behind it", icon: "opacity", help: "Only seen where the panel is see-through." },
    { key: "ignoreAlpha", group: "layer", type: "int", title: "No blur where it is clearer than", icon: "opacity", unit: " %", min: 0, max: 100, def: 0, needs: { blur: true },
      help: "Keeps shadows and round corners from showing a blurred box. 30 to 60 % suits most." },
    { key: "blurPopups", group: "layer", type: "bool", lua: "blur_popups", title: "Blur behind its menus", icon: "opacity" },
    { key: "xray", group: "layer", type: "bool", lua: "xray", title: "Its blur shows the wallpaper", icon: "eye", needs: { blur: true }, help: "And not the windows in between." },
    { key: "dimAround", group: "layer", type: "bool", lua: "dim_around", title: "Dim everything around it", icon: "brightness" },
    { key: "animation", group: "layer", type: "choice", title: "Animation", icon: "animation",
      choices: [["", "As usual"], ["none", "None"], ["fade", "Fade"], ["slide", "Slide"], ["slide top", "Slide from the top"], ["slide bottom", "Slide from the bottom"],
          ["slide left", "Slide from the left"], ["slide right", "Slide from the right"], ["popin 80%", "Pop in"]] },
    { key: "noShare", group: "layer", type: "bool", lua: "no_screen_share", title: "Hide it when the screen is shared", icon: "eye" },
    { key: "order", group: "layer", type: "int", title: "Place among other panels", icon: "layers", unit: "", min: -10, max: 10, def: 0, adv: true, help: "Higher is nearer to the edge of the screen." },
    { key: "aboveLock", group: "layer", type: "choice", title: "Over the lock screen", icon: "lock", adv: true,
      help: "Everyone in front of the locked screen sees it.", choices: [["", "Never"], ["1", "Shown"], ["2", "Shown, and takes clicks and keys"]] }
]

;[MATCHES, EFFECTS, LAYER_MATCHES, LAYER_EFFECTS].forEach(function (table) {
    table.forEach(function (o) {
        if (o.type === "choice") {
            o.oneOf = o.choices.map(function (c) { return c[0] })
            o.def = ""
        } else if (o.type === "bool")
            o.def = false
        else if (o.type === "text")
            o.def = ""
    })
})

var WINDOW = { matches: MATCHES, effects: EFFECTS, groups: GROUPS }
var LAYER = { matches: LAYER_MATCHES, effects: LAYER_EFFECTS, groups: LAYER_GROUPS }

// "window" or "layer" -> its tables.
function tables(kind) {
    return kind === "layer" ? LAYER : WINDOW
}

function has(object, key) {
    return WindowOptions.has(object, key)
}

function rowOf(table, key) {
    return table.filter(function (o) { return o.key === key })[0] || null
}

// ---------------------------------------------------------------------------
// Reading and changing

// Only what is known, valid and not the same as nothing chosen.
function cleanPart(table, raw) {
    var out = {}

    if (raw === null || typeof raw !== "object" || Array.isArray(raw))
        return out

    table.forEach(function (o) {
        if (!has(raw, o.key))
            return

        var value = WindowOptions.clean(o, o.type === "text" && typeof raw[o.key] === "string" ? raw[o.key].trim() : raw[o.key])

        if (value !== undefined && value !== "" && value !== false)
            out[o.key] = value
    })

    return out
}

// Until 1.2 a rule was one app and one action: { app, action, value }.
function fromOld(raw) {
    var v = raw.value
    var set = raw.action === "float" ? { mode: "float" }
        : raw.action === "center" ? { mode: "float", place: "center" }
        : raw.action === "pin" ? { mode: "float", pin: true }
        : raw.action === "workspace" && typeof v === "number" ? { workspace: String(Math.round(v)) }
        : raw.action === "opacity" && typeof v === "number" ? { opacity: v * 100 }
        : raw.action === "no-blur" ? { noBlur: true } : {}

    return { match: { app: raw.app }, set: set }
}

// One rule in its one form, or null. A rule that matches nothing yet or does
// nothing yet is kept: the person is still writing it (see `works`).
function cleanRule(kind, raw) {
    if (raw === null || typeof raw !== "object" || Array.isArray(raw))
        return null

    var from = kind === "window" && typeof raw.action === "string" ? fromOld(raw) : raw
    var t = tables(kind)
    var out = { match: cleanPart(t.matches, from.match), set: cleanPart(t.effects, from.set) }

    if (typeof raw.action === "string" && (!has(out.match, "app") || Object.keys(out.set).length === 0))
        return null
    if (!isObject(from.match) && !isObject(from.set))
        return null

    if (typeof raw.name === "string" && raw.name.trim() !== "")
        out.name = raw.name.trim().replace(/[\u0000-\u001f]/g, " ").slice(0, MAX_NAME)
    if (raw.off === true)
        out.off = true

    return out
}

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value)
}

function cleanRules(kind, raw) {
    return (Array.isArray(raw) ? raw : []).map(function (item) { return cleanRule(kind, item) })
        .filter(function (rule) { return rule !== null }).slice(0, MAX_RULES)
}

// A copy of the rule with one value set (undefined: taken out).
// `part`: "match" or "set".
function withPart(kind, rule, part, key, value) {
    var next = JSON.parse(JSON.stringify(rule))

    if (value === undefined)
        delete next[part][key]
    else
        next[part][key] = value

    // Hyprland reads one colour as the one for every state, so the colour without
    // focus needs the one with focus beside it.
    if (part === "set" && key === "borderInactive" && value !== undefined && next.set.borderActive === undefined)
        next.set.borderActive = rowOf(tables(kind).effects, "borderActive").def

    // Hyprland only centres, places, sizes and pins floating windows.
    var row = part === "set" ? rowOf(tables(kind).effects, key) : null
    if (value !== undefined && value !== false && value !== "" && row !== null && row.needs && row.needs.mode === "float" && next.set.mode === undefined)
        next.set.mode = "float"

    return cleanRule(kind, next)
}

// The rule that is about this app and nothing else, or -1. The last one counts.
function appRule(rules, app) {
    var names = namesOf(app)

    for (var i = rules.length - 1; i >= 0; --i) {
        var m = rules[i].match

        if (!rules[i].off && Object.keys(m).length === 1 && has(m, "app") && namesOf(m.app).some(function (n) { return names.indexOf(n) >= 0 }))
            return i
    }

    return -1
}

// How this app's windows open: "" (as usual), "float", "tile", "maximize" or "fullscreen".
function modeOf(rules, app) {
    var at = appRule(rules, app)

    return at < 0 ? "" : rules[at].set.mode || ""
}

// The rules with this app opening in another mode, beside what its rule says
// already. Floating windows come up next to the mouse. A rule with nothing
// left in it goes.
function withMode(rules, app, mode) {
    var next = JSON.parse(JSON.stringify(rules))
    var at = appRule(next, app)

    if (at < 0) {
        if (mode === "")
            return next
        next.push({ match: { app: namesOf(app).join("|") }, set: {} })
        at = next.length - 1
    }

    if (mode === "") {
        delete next[at].set.mode
        if (next[at].set.place === "mouse")
            delete next[at].set.place
    } else {
        next[at].set.mode = mode
        if (mode === "float" && next[at].set.place === undefined && next[at].set.exactPlace === undefined)
            next[at].set.place = "mouse"
    }

    next[at] = cleanRule("window", next[at])
    if (Object.keys(next[at].set).length === 0)
        next.splice(at, 1)

    return next
}

// What a row shows: the chosen value, else what it follows, else the default.
function shownPart(table, part) {
    var out = {}

    table.forEach(function (o) {
        out[o.key] = has(part, o.key) ? part[o.key]
            : o.follows !== undefined && has(part, o.follows) ? part[o.follows] : o.def
    })

    return out
}

// False while another choice of the same rule leaves the row without effect.
function usable(kind, rule, row) {
    var now = shownPart(tables(kind).effects, rule.set)

    return Object.keys(row.needs || {}).every(function (key) {
        // "As usual" becomes floating by itself (withPart).
        if (key === "mode" && now.mode === "")
            return true

        var want = row.needs[key]

        return Array.isArray(want) ? want.indexOf(now[key]) >= 0 : now[key] === want
    })
}

// The rows of one group, plain or folded away under "Advanced".
function effectsOf(kind, group, folded) {
    return tables(kind).effects.filter(function (o) { return o.group === group && (o.adv === true) === folded })
}

function matchesOf(kind, folded) {
    return tables(kind).matches.filter(function (o) { return (o.adv === true) === folded })
}

// The list with one rule moved, copied or taken out.
function moved(rules, from, to) {
    var next = rules.slice()

    if (from < 0 || from >= next.length || to < 0 || to >= next.length)
        return next

    next.splice(to, 0, next.splice(from, 1)[0])
    return next
}

function copied(rules, index) {
    var next = rules.slice()
    var copy = JSON.parse(JSON.stringify(rules[index]))

    copy.name = (titleOf(rules[index]) + " (copy)").slice(0, MAX_NAME)
    next.splice(index + 1, 0, copy)
    return next
}

// True when the rule finds windows and does something.
function works(rule) {
    return Object.keys(rule.match).length > 0 && Object.keys(rule.set).length > 0
}

// ---------------------------------------------------------------------------
// Words

function choiceLabel(row, value) {
    var hit = row.choices.filter(function (c) { return c[0] === value })[0]

    return hit ? hit[1] : String(value)
}

// "Firefox" or what else the rule looks for.
function titleOf(rule) {
    if (rule.name !== undefined)
        return rule.name

    var m = rule.match
    var first = m.app || m.layer
    var title = m.title || m.firstTitle

    if (first && title)
        return first + ": \u201c" + title + "\u201d"
    if (first || title)
        return first || "\u201c" + title + "\u201d"

    var others = Object.keys(m)

    return others.length === 0 ? "New rule" : "Windows: " + others.map(function (key) {
        var row = rowOf(MATCHES, key)
        return row.title.toLowerCase() + (row.type === "choice" && row.choices === YES_NO ? (m[key] === "no" ? " (no)" : "") : " " + (row.choices ? choiceLabel(row, m[key]).toLowerCase() : m[key]))
    }).join(", ")
}

// What the rule does, in a few words: "Floating, centre, workspace 2".
function summaryOf(kind, rule, most) {
    return wordsOf(tables(kind).effects, rule.set, most) || "Nothing happens yet"
}

// What is chosen in rows like the ones above, in words; "" for nothing.
function wordsOf(table, set, most) {
    var words = []

    table.forEach(function (o) {
        if (!has(set, o.key))
            return

        var v = set[o.key]

        if (o.key === "mode")
            words.push(choiceLabel(o, v))
        else if (o.key === "place")
            words.push(choiceLabel(o, v))
        else if (o.type === "bool")
            words.push(o.title)
        else if (o.choices)
            words.push(o.title + ": " + choiceLabel(o, v).toLowerCase())
        else if (o.type === "colours")
            words.push(o.title)
        else
            words.push(o.title + " " + v + (o.unit || ""))
    })

    var shown = words.slice(0, most || 4)
    var text = shown.map(function (word, i) { return i === 0 ? word : word.charAt(0).toLowerCase() + word.slice(1) }).join(", ")

    return text + (words.length > shown.length ? " and " + (words.length - shown.length) + " more" : "")
}

// ---------------------------------------------------------------------------
// Lua

// Text a person typed -> a regular expression: everything counts as written,
// except * for anything.
function escaped(text) {
    return String(text).replace(/[.+?^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*")
}

// One of these texts ("Code|code": an app goes by more than one name).
function exactly(text) {
    return "^(" + namesOf(text).map(escaped).join("|") + ")$"
}

function namesOf(text) {
    return String(text).split("|").map(function (part) { return part.trim() }).filter(function (part) { return part !== "" })
}

function containing(text) {
    return "(?i).*" + escaped(text) + ".*"
}

function pair(x, y) {
    return "{ " + Quote.lua(x) + ", " + Quote.lua(y) + " }"
}

// "1280 x 720" -> { "1280", "720" }
function sizeLua(text) {
    var n = text.split(/ ?[x×] ?/)

    return pair(n[0], n[1])
}

function workspaceText(text) {
    return /^[0-9]+$/.test(text) || text === "special" || text.indexOf("special:") === 0 ? text : "name:" + text
}

// The size a rule gives a floating window, as [width, height], or null.
function sizeParts(set) {
    if (has(set, "exactSize"))
        return set.exactSize.split(/ ?[x×] ?/)
    if (has(set, "width") || has(set, "height"))
        return [has(set, "width") ? "monitor_w*" + set.width / 100 : "window_w", has(set, "height") ? "monitor_h*" + set.height / 100 : "window_h"]

    return null
}

// Next to the mouse: how far a window stays from the edges, and from the top.
var EDGE = 8
var BAR_ROOM = 56

// Where a floating window goes. The names are Hyprland's own (WindowTarget.cpp).
// `size` is what the rule itself makes of it: until 0.56 `window_w` still is the
// size from before the rule.
function placeLua(place, margin, size) {
    var w = size ? "(" + size[0] + ")" : "window_w"
    var h = size ? "(" + size[1] + ")" : "window_h"
    var across = { left: String(margin), right: "monitor_w-" + w + "-" + margin, middle: "(monitor_w-" + w + ")/2" }
    var down = { top: String(margin), bottom: "monitor_h-" + h + "-" + margin, middle: "(monitor_h-" + h + ")/2" }

    // All of it on the screen, with room for a title bar above it.
    if (place === "mouse")
        return pair("max(" + EDGE + ",min(cursor_x-" + w + "/2,monitor_w-" + w + "-" + EDGE + "))",
            "max(" + BAR_ROOM + ",min(cursor_y-" + h + "/2,monitor_h-" + h + "-" + EDGE + "))")

    return pair(across[/left/.test(place) ? "left" : /right/.test(place) ? "right" : "middle"],
        down[/top/.test(place) ? "top" : /bottom/.test(place) ? "bottom" : "middle"])
}

// "rgba(..) rgba(..) 45deg rgba(..) 0deg": the colours with focus, then without.
function borderText(set, context) {
    function part(value) {
        var list = value.colours.map(function (c) { return ThemeTints.hyprColour(c, context) })

        return list.some(function (c) { return c === "" }) ? "" : list.join(" ") + " " + value.angle + "deg"
    }

    var active = has(set, "borderActive") ? part(set.borderActive) : ""
    var inactive = has(set, "borderInactive") ? part(set.borderInactive) : ""

    // Hyprland reads the first group as the one with focus.
    if (active === "" && inactive !== "")
        return ""

    return (active + " " + inactive).trim()
}

function opacityText(set) {
    if (!has(set, "opacity") && !has(set, "opacityUnfocused") && !has(set, "opacityFullscreen"))
        return ""

    var shown = shownPart(EFFECTS, set)
    var list = [shown.opacity, shown.opacityUnfocused, shown.opacityFullscreen]
    var how = set.opacityExact ? " override" : ""

    if (list[1] === list[0] && list[2] === list[0] && how === "")
        return String(list[0] / 100)

    return list.map(function (n) { return n / 100 + how }).join(" ")
}

function matchLua(kind, match) {
    var out = []
    var text = Quote.lua

    if (kind === "layer")
        return has(match, "layer") ? ["namespace = " + text(exactly(match.layer))] : []

    if (has(match, "app")) out.push("class = " + text(exactly(match.app)))
    if (has(match, "title")) out.push("title = " + text(containing(match.title)))
    if (has(match, "firstTitle")) out.push("initial_title = " + text(containing(match.firstTitle)))
    // Any scratchpad: until 0.56 the word "special" itself finds none.
    if (has(match, "workspace")) out.push("workspace = " + text(match.workspace === "special" ? "s[true]" : workspaceText(match.workspace)))
    Object.keys(FLAGS).forEach(function (key) {
        if (has(match, key))
            out.push(FLAGS[key] + " = " + (match[key] === "yes" ? "true" : "false"))
    })
    if (has(match, "content")) out.push("content = " + text(match.content))
    if (has(match, "tag")) out.push("tag = " + text(match.tag))

    return out
}

// The effects of one rule as Lua table fields. What the running Hyprland does
// not know is left out: one unknown field is an error message on every start.
function effectsLua(kind, set, info, context, everyOne) {
    var out = []
    var text = Quote.lua
    var table = tables(kind).effects
    var shown = shownPart(table, set)
    var floats = set.mode === "float"

    function can(key) {
        return has(set, key) && WindowOptions.supported(rowOf(table, key), info || null)
    }

    if (kind === "window") {
        if (can("mode")) {
            out.push(set.mode + " = true")

            // All new windows have a mode (NewWindows.js): not that one here.
            if (everyOne && set.mode !== "float" && set.mode !== "tile")
                out.push("tile = true")
            if (everyOne)
                ["maximize", "fullscreen"].filter(function (m) { return m !== set.mode }).forEach(function (m) { out.push(m + " = false") })
        }

        if (floats) {
            var size = sizeParts(set)

            if (size !== null)
                out.push("size = " + pair(size[0], size[1]))

            if (can("exactPlace")) {
                var at = set.exactPlace.split(/ ?, ?/)
                out.push("move = " + pair(at[0], at[1]))
            } else if (set.place === "center")
                out.push("center = true")
            else if (can("place"))
                out.push("move = " + placeLua(set.place, shown.margin, size))

            if (can("pin")) out.push("pin = true")
        }

        if (can("workspace")) out.push("workspace = " + text(workspaceText(set.workspace) + (set.quietly ? " silent" : "")))
        if (can("monitor")) out.push("monitor = " + text(set.monitor))
        if (can("group")) out.push("group = " + text(set.group))
        if (can("columnWidth")) out.push("scrolling_width = " + set.columnWidth / 100)
        if (can("noCloseFor") && set.noCloseFor > 0) out.push("no_close_for = " + set.noCloseFor)

        if (opacityText(set) !== "") out.push("opacity = " + text(opacityText(set)))
        if (can("rounding")) out.push("rounding = " + WindowOptions.valueLua(rowOf(table, "rounding"), set.rounding, info || null))
        if (can("roundingPower")) out.push("rounding_power = " + set.roundingPower)
        if (can("borderSize")) out.push("border_size = " + set.borderSize)
        if (borderText(set, context || {}) !== "") out.push("border_color = " + text(borderText(set, context || {})))
        if (can("plain")) out.push("decorate = false")

        if (can("awake")) out.push("idle_inhibit = " + text(set.awake))
        if (can("minSize")) out.push("min_size = " + sizeLua(set.minSize))
        if (can("maxSize")) out.push("max_size = " + sizeLua(set.maxSize))
        if (can("takeFocus")) out.push("focus_on_activate = " + (set.takeFocus === "yes"))
        if (can("syncFullscreen")) out.push("sync_fullscreen = " + (set.syncFullscreen === "yes"))
        if (can("scrollMouse")) out.push("scroll_mouse = " + set.scrollMouse)
        if (can("scrollTouchpad")) out.push("scroll_touchpad = " + set.scrollTouchpad)
        if (can("tag")) out.push("tag = " + text("+" + set.tag))

        var kept = [["noMaximize", "maximize"], ["noFullscreen", "fullscreen"], ["noActivate", "activate activatefocus"]]
            .filter(function (e) { return can(e[0]) }).map(function (e) { return e[1] })
        if (kept.length > 0) out.push("suppress_event = " + text(kept.join(" ")))

        if (can("content")) out.push("content = " + text(set.content))
        if (can("tonemap")) out.push("tonemap = " + text(set.tonemap))
    } else {
        if (can("ignoreAlpha") && set.blur) out.push("ignore_alpha = " + set.ignoreAlpha / 100)
        if (can("order")) out.push("order = " + set.order)
        if (can("aboveLock")) out.push("above_lock = " + set.aboveLock)
    }

    if (can("animation"))
        out.push(set.animation === "none" ? "no_anim = true" : "animation = " + text(set.animation))

    table.forEach(function (o) {
        if (o.lua !== undefined && can(o.key))
            out.push(o.lua + " = true")
    })

    return out
}

// One line per rule that is on, finds something and does something.
// `everyOne`: all new windows open in some mode, so a rule for one says which not.
// What a rule looks for. One that only makes an app maximised or fullscreen is
// about its main windows: a dialog, which floats by itself, stays as it is.
function matchOf(rule) {
    var only = Object.keys(rule.set).length === 1 && (rule.set.mode === "maximize" || rule.set.mode === "fullscreen")

    return only && has(rule.match, "app") && !has(rule.match, "floating") && !has(rule.match, "dialog")
        ? Object.assign({ floating: "no" }, rule.match) : rule.match
}

function rulesLua(kind, rules, info, context, everyOne) {
    var lines = []

    cleanRules(kind, rules).forEach(function (rule, i) {
        if (rule.off || !works(rule))
            return

        var match = matchLua(kind, matchOf(rule))
        var effects = effectsLua(kind, rule.set, info, context, everyOne === true)

        if (match.length > 0 && effects.length > 0)
            lines.push("hl." + (kind === "layer" ? "layer" : "window") + "_rule({ name = " + Quote.lua("dynoshell-" + (kind === "layer" ? "panel" : "rule") + "-" + (i + 1))
                + ", match = { " + match.join(", ") + " }, " + effects.join(", ") + " })")
    })

    return lines
}

// What the rules leave in the running Hyprland, one text per thing. A rule with
// the same name is written over, so a new value needs no more than its line;
// something that is in this list before a change and not after it only leaves
// with a reload. (Hyprland keeps every value it was given and counts the last;
// where they add up, or where a value has a field of its own, it is in the text.)
function traces(kind, rules) {
    var out = []

    cleanRules(kind, rules).forEach(function (rule, i) {
        if (rule.off || !works(rule))
            return

        Object.keys(matchOf(rule)).forEach(function (key) { out.push(kind + i + " match " + key) })
        Object.keys(rule.set).forEach(function (key) {
            var value = rule.set[key]

            if (key === "place" && has(rule.set, "exactPlace"))
                return

            out.push(kind + i + " " + key + (key === "mode" || key === "tag" || key === "group" ? " " + value
                : key === "place" ? (value === "center" ? " center" : " move")
                : key === "animation" ? (value === "none" ? " none" : " style") : ""))
        })
    })

    return out
}

// True when a border colour of a rule changes with the theme.
function followsTheme(rules) {
    return (Array.isArray(rules) ? rules : []).some(function (rule) {
        return ["borderActive", "borderInactive"].some(function (key) {
            return !rule.off && has(rule.set, key) && rule.set[key].colours.some(ThemeTints.followsTheme)
        })
    })
}

// ---------------------------------------------------------------------------
// Ready-made rules

var READY = [
    { id: "pip", title: "Picture-in-Picture", icon: "artwork", help: "Floats in the bottom right corner of every workspace and never takes the focus.",
      rule: { name: "Picture-in-Picture", match: { title: "Picture*in*Picture" }, set: { mode: "float", place: "bottom-right", margin: 24, width: 25, height: 25, pin: true, noFirstFocus: true, keepRatio: true, noDim: true, opaque: true } } },
    { id: "dialogs", title: "Open and save windows", icon: "text", help: "Dialogs of every app float in the centre.",
      rule: { name: "Dialogs", match: { dialog: "yes" }, set: { mode: "float", place: "center" } } },
    { id: "volume", title: "Volume control", icon: "sound", help: "pavucontrol floats, a third of the screen wide.",
      rule: { match: { app: "*pavucontrol*" }, set: { mode: "float", place: "center", width: 35, height: 50 } } },
    { id: "calculator", title: "Calculator", icon: "apps", help: "Floats in the centre at its own size.",
      rule: { name: "Calculator", match: { app: "*alculator" }, set: { mode: "float", place: "center" } } },
    { id: "video", title: "Video players", icon: "play", help: "Never see-through or dimmed, and the screen stays on.",
      rule: { name: "Video", match: { content: "video" }, set: { opaque: true, noDim: true, noBlur: true, awake: "always" } } },
    { id: "games", title: "Steam games", icon: "bolt", help: "Fullscreen, without delay, animation or blur, and the screen stays on.",
      rule: { name: "Steam games", match: { app: "steam_app_*" }, set: { mode: "fullscreen", immediate: true, content: "game", awake: "always", noBlur: true, noShadow: true, animation: "none" } } },
    { id: "passwords", title: "Password manager", icon: "lock", help: "KeePassXC, Bitwarden and 1Password stay hidden when the screen is shared.",
      rules: [{ match: { app: "org.keepassxc.KeePassXC" }, set: { noShare: true } }, { match: { app: "Bitwarden" }, set: { noShare: true } }, { match: { app: "1Password" }, set: { noShare: true } }] },
    { id: "remote", title: "Remote desktops", icon: "display", help: "Your own shortcuts keep working inside Remmina and virt-manager.",
      rules: [{ match: { app: "org.remmina.Remmina" }, set: { myShortcuts: true } }, { match: { app: "virt-manager" }, set: { myShortcuts: true } }] },
    { id: "x11", title: "X11 apps", icon: "windows", help: "A red border shows which windows are X11 apps.",
      rule: { name: "X11 apps", match: { xwayland: "yes" }, set: { borderActive: { colours: ["#E5484D"], angle: 0 } } } }
]

var READY_LAYERS = [
    { id: "dynoshell", title: "DynoShell", icon: "island", help: "Blur behind DynoShell's popups and bars where they are see-through.",
      rule: { match: { layer: "quickshell" }, set: { blur: true, ignoreAlpha: 40 } } },
    { id: "launchers", title: "App launchers", icon: "search", help: "Rofi, Wofi and Fuzzel: blur behind them and the rest dimmed.",
      rules: ["rofi", "wofi", "launcher"].map(function (name) { return { match: { layer: name }, set: { blur: true, ignoreAlpha: 40, dimAround: true } } }) },
    { id: "bars", title: "Other bars", icon: "banner", help: "Waybar: blur behind it and its menus.",
      rule: { match: { layer: "waybar" }, set: { blur: true, ignoreAlpha: 30, blurPopups: true } } },
    { id: "notifications", title: "Notifications", icon: "notifications", help: "Dunst, Mako and SwayNC stay hidden when the screen is shared.",
      rules: ["dunst", "notifications", "swaync-notification-window"].map(function (name) { return { match: { layer: name }, set: { noShare: true } } }) },
    { id: "shots", title: "Screenshot tools", icon: "region", help: "No animation, so the selection never ends up in the picture.",
      rules: ["selection", "hyprpicker"].map(function (name) { return { match: { layer: name }, set: { animation: "none" } } }) }
]

function readyOf(kind) {
    return kind === "layer" ? READY_LAYERS : READY
}

function readyRules(ready) {
    return ready.rules || [ready.rule]
}

// True when the list has every rule of a ready-made one (for its button).
function hasReady(kind, rules, ready) {
    return cleanRules(kind, readyRules(ready)).every(function (rule) {
        return rules.some(function (r) { return JSON.stringify(r.match) === JSON.stringify(rule.match) })
    })
}

// ---------------------------------------------------------------------------
// What is open now

// `hyprctl -j clients` -> one entry per app: [{ app, titles: [...], count,
// xwayland, windows: [...] }], the most used first. Unreadable text gives [].
function openApps(text) {
    var list

    try { list = JSON.parse(text) } catch (e) { return [] }

    if (!Array.isArray(list))
        return []

    var apps = {}
    var order = []

    list.forEach(function (w) {
        if (!isObject(w) || typeof w.class !== "string" || w.class === "" || w.mapped === false)
            return

        if (!has(apps, w.class)) {
            apps[w.class] = { app: w.class, titles: [], windows: [], count: 0, xwayland: w.xwayland === true }
            order.push(w.class)
        }

        apps[w.class].count++
        apps[w.class].windows.push({
            app: w.class, title: String(w.title || ""), firstTitle: String(w.initialTitle || ""), workspace: isObject(w.workspace) ? String(w.workspace.name) : "",
            floating: w.floating === true, fullscreen: w.fullscreen === true || Number(w.fullscreen) > 0, focused: w.focusHistoryID === 0,
            grouped: Array.isArray(w.grouped) && w.grouped.length > 0, xwayland: w.xwayland === true, content: String(w.contentType || "none"),
            tags: (Array.isArray(w.tags) ? w.tags : []).map(String)
        })
        if (typeof w.title === "string" && w.title !== "" && apps[w.class].titles.indexOf(w.title) < 0)
            apps[w.class].titles.push(w.title)
    })

    return order.map(function (name) { return apps[name] })
        .sort(function (a, b) { return b.count - a.count || (a.app.toLowerCase() < b.app.toLowerCase() ? -1 : 1) })
}

// How many of the open windows (openApps) or panels (openLayers) a rule finds,
// or -1 when that cannot be told from here.
function countOpen(kind, rule, open) {
    var m = rule.match

    if (Object.keys(m).length === 0 || has(m, "dialog"))
        return -1

    function fits(pattern, text) {
        var flags = pattern.indexOf("(?i)") === 0 ? "i" : ""

        return new RegExp("^(?:" + (flags ? pattern.slice(4) : pattern) + ")$", flags).test(text)
    }

    if (kind === "layer")
        return open.filter(function (l) { return fits(exactly(m.layer), l.layer) }).length

    return open.reduce(function (all, entry) { return all.concat(entry.windows) }, []).filter(function (w) {
        return (!has(m, "app") || fits(exactly(m.app), w.app))
            && (!has(m, "title") || fits(containing(m.title), w.title))
            && (!has(m, "firstTitle") || fits(containing(m.firstTitle), w.firstTitle))
            && (!has(m, "workspace") || w.workspace === m.workspace || (m.workspace === "special" && w.workspace.indexOf("special") === 0))
            && ["floating", "fullscreen", "focused", "grouped", "xwayland"].every(function (key) { return !has(m, key) || w[key] === (m[key] === "yes") })
            && (!has(m, "content") || w.content === m.content)
            && (!has(m, "tag") || w.tags.some(function (t) { return t.replace(/\*$/, "") === m.tag }))
    }).length
}

// "3 windows open: Inbox, Drafts" for the list of open apps.
function openWords(kind, entry) {
    if (kind === "layer")
        return "On " + entry.screens.join(", ")

    return (entry.count === 1 ? "1 window" : entry.count + " windows") + (entry.xwayland ? ", X11" : "")
        + (entry.titles.length > 0 ? ": " + entry.titles.slice(0, 3).join(", ") : "")
}

// `hyprctl -j layers` -> [{ layer, screens }] by name. DynoShell's own windows
// are "quickshell"; its wallpaper is left out.
function openLayers(text) {
    var data

    try { data = JSON.parse(text) } catch (e) { return [] }

    if (!isObject(data))
        return []

    var found = {}

    Object.keys(data).forEach(function (screen) {
        var levels = isObject(data[screen]) ? data[screen].levels : null

        Object.keys(isObject(levels) ? levels : {}).forEach(function (level) {
            (Array.isArray(levels[level]) ? levels[level] : []).forEach(function (surface) {
                var name = isObject(surface) ? surface.namespace : ""

                if (typeof name !== "string" || name === "" || name === "dynoshell-wallpaper")
                    return

                found[name] = found[name] || []
                if (found[name].indexOf(screen) < 0)
                    found[name].push(screen)
            })
        })
    })

    return Object.keys(found).sort().map(function (name) { return { layer: name, screens: found[name] } })
}
