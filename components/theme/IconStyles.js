.pragma library

// Icon styles (R61): which drawing each of DynoShell's UI icons uses.
//
// "lucide" is the built-in set in assets/icons/ (one SVG file per icon).
// Every other style is one packed file, assets/icon-styles/<id>.json, made by
// scripts/pack-icon-styles.py: { id, label, set, licence, url, w, h,
// icons: { key: body | [body, w, h] } }, bodies drawn in white for tinting.
//
// A single icon can be swapped on its own (an "override"): for the drawing of
// another style, or for a picture file of your own (SVG or PNG), which keeps
// its colours unless "tint" is on. The battery and the OS logo are not icons
// of this kind and are never changed here.
//
// Pure functions; IconStyleManager.qml reads the files and keeps the state.

var DEFAULT_STYLE = "lucide"

// Shown in this order in Settings > Look > Icons. kind: line, fill or duotone.
var STYLES = [
    { id: "lucide", label: "Lucide", set: "Lucide", licence: "ISC", kind: "line", builtIn: true },
    { id: "phosphor", label: "Phosphor", set: "Phosphor Icons", licence: "MIT", kind: "line" },
    { id: "phosphor-light", label: "Phosphor Light", set: "Phosphor Icons", licence: "MIT", kind: "line" },
    { id: "phosphor-bold", label: "Phosphor Bold", set: "Phosphor Icons", licence: "MIT", kind: "line" },
    { id: "phosphor-fill", label: "Phosphor Fill", set: "Phosphor Icons", licence: "MIT", kind: "fill" },
    { id: "phosphor-duotone", label: "Phosphor Duotone", set: "Phosphor Icons", licence: "MIT", kind: "duotone" },
    { id: "material-rounded", label: "Material Rounded", set: "Material Symbols", licence: "Apache-2.0", kind: "line" },
    { id: "material-rounded-fill", label: "Material Rounded Fill", set: "Material Symbols", licence: "Apache-2.0", kind: "fill" },
    { id: "fluent", label: "Fluent", set: "Fluent UI System Icons", licence: "MIT", kind: "line" },
    { id: "fluent-fill", label: "Fluent Fill", set: "Fluent UI System Icons", licence: "MIT", kind: "fill" },
    { id: "tabler", label: "Tabler", set: "Tabler Icons", licence: "MIT", kind: "line" },
    { id: "tabler-fill", label: "Tabler Fill", set: "Tabler Icons", licence: "MIT", kind: "fill" },
    { id: "solar", label: "Solar", set: "Solar Icon Set", licence: "CC-BY-4.0", kind: "line" },
    { id: "heroicons", label: "Heroicons", set: "Heroicons", licence: "MIT", kind: "line" },
    { id: "iconoir", label: "Iconoir", set: "Iconoir", licence: "MIT", kind: "line" },
    { id: "hugeicons", label: "Hugeicons", set: "Hugeicons", licence: "MIT", kind: "line" }
]

// Every icon that can be styled or swapped (the files in assets/icons/,
// without the battery), sorted. tests/unit/icon-styles.test.cjs keeps this
// in step with scripts/icon-map.json.
var KEYS = [
    "calendar-clock", "control-centre", "control-centre/bluetooth",
    "control-centre/bluetooth-off", "control-centre/brightness",
    "control-centre/caffeine", "control-centre/caffeine-off",
    "control-centre/chevron-right", "control-centre/clear-all",
    "control-centre/darkmode", "control-centre/device", "control-centre/dnd",
    "control-centre/dnd-off", "control-centre/lock", "control-centre/logout",
    "control-centre/music", "control-centre/network", "control-centre/next",
    "control-centre/night-light",
    "control-centre/notifications", "control-centre/pause",
    "control-centre/play", "control-centre/previous", "control-centre/reboot",
    "control-centre/scan", "control-centre/screen-recording",
    "control-centre/screenshot", "control-centre/settings", "control-centre/shutdown",
    "control-centre/spinner", "control-centre/volume",
    "control-centre/volume-muted", "control-centre/wifi",
    "control-centre/wifi-off", "input/add", "input/check", "input/clipboard",
    "input/close", "input/emoji", "input/image", "input/keyboard",
    "input/refresh", "input/search", "input/text", "input/trash", "keyboard",
    "lock/arrow", "lock/restart", "lock/shutdown", "lock/sleep", "power/eco",
    "power/lite", "power/max", "settings", "settings/about",
    "settings/accessibility", "settings/animation", "settings/appearance",
    "settings/apps", "settings/arrow-down", "settings/arrow-right",
    "settings/arrow-up", "settings/artwork", "settings/backup",
    "settings/balance", "settings/banner", "settings/bluetooth",
    "settings/bolt", "settings/brightness", "settings/cable",
    "settings/calendar", "settings/check", "settings/chevron-down",
    "settings/clock", "settings/compose", "settings/controlcentre",
    "settings/cpu", "settings/cursor", "settings/datetime",
    "settings/display", "settings/dnd", "settings/export", "settings/eye",
    "settings/file", "settings/focus", "settings/globe", "settings/grip",
    "settings/headphones", "settings/heart", "settings/hud",
    "settings/import", "settings/input-method", "settings/island",
    "settings/key", "settings/keyboard", "settings/language",
    "settings/layers", "settings/layouts", "settings/leaf",
    "settings/location", "settings/lock", "settings/logo", "settings/media",
    "settings/memory", "settings/mic", "settings/moon", "settings/mouse",
    "settings/muted", "settings/network", "settings/notifications",
    "settings/opacity", "settings/palette", "settings/plane", "settings/play",
    "settings/popups", "settings/power", "settings/region", "settings/repeat",
    "settings/reset", "settings/scroll", "settings/search", "settings/shadow",
    "settings/shield", "settings/size", "settings/sound",
    "settings/soundcard", "settings/spacing", "settings/speed",
    "settings/spellcheck", "settings/storage", "settings/sun",
    "settings/swap", "settings/symbols", "settings/system", "settings/text",
    "settings/thermometer", "settings/timer", "settings/touchpad",
    "settings/trash", "settings/user", "settings/vpn", "settings/wallpaper",
    "settings/warning", "settings/weather", "settings/wifi", "settings/wind",
    "settings/windows", "system-info", "weather", "weather/clear-day",
    "weather/clear-night", "weather/cloudy", "weather/fog",
    "weather/partly-cloudy", "weather/rain", "weather/snow",
    "weather/thunderstorm"
]

var MAX_OVERRIDES = 400
var KEY_PATTERN = /^[a-z0-9-]+(\/[a-z0-9-]+)*$/
var FILE_PATTERN = /^\/[^\u0000]{0,1000}\.(svg|png)$/i

function styleById(id) {
    for (var i = 0; i < STYLES.length; ++i) {
        if (STYLES[i].id === id)
            return STYLES[i]
    }
    return null
}

// A known style id, or the default.
function normalStyle(id) {
    return styleById(String(id)) ? String(id) : DEFAULT_STYLE
}

function isPacked(id) {
    var s = styleById(id)
    return s !== null && !s.builtIn
}

// The battery keeps its own drawing.
function isSwappable(key) {
    var k = String(key)
    return KEY_PATTERN.test(k) && k.indexOf("battery") !== 0
}

// One override, checked: { style } or { file, tint }; null when invalid.
function cleanOverride(value) {
    if (!value || typeof value !== "object")
        return null
    if (typeof value.style === "string" && styleById(value.style))
        return { style: value.style }
    if (typeof value.file === "string" && FILE_PATTERN.test(value.file) && value.file.indexOf("/../") < 0)
        return { file: value.file, tint: value.tint === true }
    return null
}

// The stored overrides text, read safely: invalid entries are dropped.
function parseOverrides(text) {
    var out = {}
    var raw
    try {
        raw = JSON.parse(String(text || "{}"))
    } catch (e) {
        return out
    }
    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out
    var n = 0
    for (var key in raw) {
        if (n >= MAX_OVERRIDES)
            break
        if (!isSwappable(key))
            continue
        var v = cleanOverride(raw[key])
        if (v) {
            out[key] = v
            ++n
        }
    }
    return out
}

function serializeOverrides(map) {
    var keys = Object.keys(map || {}).sort()
    var out = {}
    for (var i = 0; i < keys.length && i < MAX_OVERRIDES; ++i) {
        var v = cleanOverride(map[keys[i]])
        if (v && isSwappable(keys[i]))
            out[keys[i]] = v
    }
    return JSON.stringify(out)
}

// A copy with one icon set (value) or put back (value null).
function withOverride(map, key, value) {
    var out = {}
    for (var k in map || {})
        out[k] = map[k]
    if (!isSwappable(key))
        return out
    var v = value === null ? null : cleanOverride(value)
    if (v)
        out[key] = v
    else
        delete out[key]
    return out
}

// The packed styles that must be read: the chosen style, those used by
// overrides, and any extra ones (a Settings preview).
function neededStyles(styleId, overrides, extra) {
    var list = []
    function add(id) {
        if (isPacked(id) && list.indexOf(id) < 0)
            list.push(id)
    }
    add(normalStyle(styleId))
    for (var k in overrides || {}) {
        if (overrides[k] && overrides[k].style)
            add(overrides[k].style)
    }
    for (var i = 0; i < (extra || []).length; ++i)
        add(extra[i])
    return list
}

// A packed file's text, checked: { id, icons, w, h } or null.
function parsePack(text, id) {
    var p
    try {
        p = JSON.parse(String(text || ""))
    } catch (e) {
        return null
    }
    if (!p || p.id !== id || !p.icons || typeof p.icons !== "object")
        return null
    var w = Number(p.w), h = Number(p.h)
    if (!(w > 0 && h > 0))
        return null
    return { id: id, icons: p.icons, w: w, h: h }
}

// The complete SVG text of one icon of a pack, or "".
function svgOf(pack, key) {
    if (!pack || !pack.icons)
        return ""
    var v = pack.icons[key]
    var body, w = pack.w, h = pack.h
    if (typeof v === "string") {
        body = v
    } else if (Array.isArray(v) && typeof v[0] === "string" && Number(v[1]) > 0 && Number(v[2]) > 0) {
        body = v[0]; w = Number(v[1]); h = Number(v[2])
    } else {
        return ""
    }
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' + w + " " + h
        + '" width="' + w + '" height="' + h + '">' + body + "</svg>"
}

function dataUrl(svg) {
    return svg ? "data:image/svg+xml;utf8," + encodeURIComponent(svg) : ""
}

// Where an icon comes from: { url, tint }. url "" means the built-in Lucide
// file (the caller knows its path); a pack that is not read yet also gives "".
function resolve(key, styleId, packs, overrides) {
    var o = overrides ? overrides[key] : null
    if (o && o.file)
        return { url: "file://" + encodeURI(o.file), tint: o.tint === true }
    var id = o && o.style ? o.style : normalStyle(styleId)
    if (!isPacked(id) || !isSwappable(key))
        return { url: "", tint: true }
    return { url: dataUrl(svgOf(packs ? packs[id] : null, key)), tint: true }
}

// The keys whose name or folder holds every word of the query (Settings
// catalogue search). "" lists them all.
function searchKeys(query) {
    var words = String(query || "").toLowerCase().split(/[\s\/]+/).filter(function (w) { return w !== "" })
    return KEYS.filter(function (k) {
        var hay = k.replace(/-/g, " ")
        for (var i = 0; i < words.length; ++i) {
            if (hay.indexOf(words[i]) < 0 && k.indexOf(words[i]) < 0)
                return false
        }
        return true
    })
}

// The words shown under an icon: "control-centre/wifi-off" -> "wifi off".
function keyLabel(key) {
    var k = String(key)
    return k.slice(k.lastIndexOf("/") + 1).replace(/-/g, " ")
}
