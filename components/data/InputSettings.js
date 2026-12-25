.pragma library
.import "HyprEval.js" as HyprEval
.import "WindowOptions.js" as WindowOptions
.import "WindowRules.js" as WindowRules
.import "NewWindows.js" as NewWindows
.import "WindowAnimations.js" as WindowAnimations
.import "WindowModes.js" as WindowModes
.import "WindowPlaces.js" as WindowPlaces
.import "WindowStyles.js" as WindowStyles
.import "Quote.js" as Quote
.import "../theme/Glass.js" as Glass

// Keyboard, mouse and touchpad options that DynoShell can set in Hyprland.
// Pure data and functions, unit-tested.
//
// Only the options a person changed are stored (as JSON text in the
// `inputOptionsJson` preference) and written to Hyprland. An option that was
// never touched stays whatever the person's own hyprland.lua says.
//
// Option names and ranges were read from Hyprland's source
// (src/config/values/ConfigValues.cpp); in a Lua config `input:touchpad:tap-to-click`
// is written `input = { touchpad = { tap_to_click = ... } }`.

// type: bool | int | real | choice. `path` is the Lua table path.
var INPUT_OPTIONS = [
    // Keyboard
    { key: "repeatRate", path: ["input", "repeat_rate"], hypr: "input:repeat_rate", type: "int", min: 1, max: 100, def: 25 },
    { key: "repeatDelay", path: ["input", "repeat_delay"], hypr: "input:repeat_delay", type: "int", min: 100, max: 1000, def: 600 },
    { key: "numlock", path: ["input", "numlock_by_default"], hypr: "input:numlock_by_default", type: "bool", def: false },

    // Mouse
    { key: "mouseSpeed", path: ["input", "sensitivity"], hypr: "input:sensitivity", type: "real", min: -1, max: 1, def: 0 },
    { key: "mouseAcceleration", path: ["input", "accel_profile"], hypr: "input:accel_profile", type: "choice", oneOf: ["adaptive", "flat"], def: "adaptive" },
    { key: "mouseNaturalScroll", path: ["input", "natural_scroll"], hypr: "input:natural_scroll", type: "bool", def: false },
    { key: "mouseLeftHanded", path: ["input", "left_handed"], hypr: "input:left_handed", type: "bool", def: false },
    { key: "mouseScrollSpeed", path: ["input", "scroll_factor"], hypr: "input:scroll_factor", type: "real", min: 0.1, max: 5, def: 1 },
    { key: "focusFollowsMouse", path: ["input", "follow_mouse"], hypr: "input:follow_mouse", type: "int", min: 0, max: 3, def: 1 },

    // Touchpad
    { key: "touchpadTapToClick", path: ["input", "touchpad", "tap_to_click"], hypr: "input:touchpad:tap-to-click", type: "bool", def: true },
    { key: "touchpadTapAndDrag", path: ["input", "touchpad", "tap_and_drag"], hypr: "input:touchpad:tap-and-drag", type: "bool", def: true },
    { key: "touchpadNaturalScroll", path: ["input", "touchpad", "natural_scroll"], hypr: "input:touchpad:natural_scroll", type: "bool", def: false },
    { key: "touchpadDisableWhileTyping", path: ["input", "touchpad", "disable_while_typing"], hypr: "input:touchpad:disable_while_typing", type: "bool", def: true },
    { key: "touchpadScrollSpeed", path: ["input", "touchpad", "scroll_factor"], hypr: "input:touchpad:scroll_factor", type: "real", min: 0.1, max: 5, def: 1 },
    { key: "touchpadMiddleEmulation", path: ["input", "touchpad", "middle_button_emulation"], hypr: "input:touchpad:middle_button_emulation", type: "bool", def: false },
    { key: "touchpadClickFingers", path: ["input", "touchpad", "clickfinger_behavior"], hypr: "input:touchpad:clickfinger_behavior", type: "bool", def: false },
    { key: "touchpadTapButtonMap", path: ["input", "touchpad", "tap_button_map"], hypr: "input:touchpad:tap_button_map", type: "choice", oneOf: ["lrm", "lmr"], def: "lrm" },
    { key: "touchpadDragLock", path: ["input", "touchpad", "drag_lock"], hypr: "input:touchpad:drag_lock", type: "int", min: 0, max: 2, def: 0 },
    { key: "touchpadThreeFingerDrag", path: ["input", "touchpad", "drag_3fg"], hypr: "input:touchpad:drag_3fg", type: "int", min: 0, max: 2, def: 0 },

    // Gesture fine-tuning (Hyprland's `gestures:` options)
    { key: "swipeDistance", path: ["gestures", "workspace_swipe_distance"], hypr: "gestures:workspace_swipe_distance", type: "int", min: 100, max: 1000, def: 300 },
    { key: "swipeInvert", path: ["gestures", "workspace_swipe_invert"], hypr: "gestures:workspace_swipe_invert", type: "bool", def: true },
    { key: "swipeCancelRatio", path: ["gestures", "workspace_swipe_cancel_ratio"], hypr: "gestures:workspace_swipe_cancel_ratio", type: "real", min: 0.1, max: 0.9, def: 0.5 },
    { key: "swipeMinSpeed", path: ["gestures", "workspace_swipe_min_speed_to_force"], hypr: "gestures:workspace_swipe_min_speed_to_force", type: "int", min: 0, max: 200, def: 30 },
    { key: "swipeCreateNew", path: ["gestures", "workspace_swipe_create_new"], hypr: "gestures:workspace_swipe_create_new", type: "bool", def: true },
    { key: "swipeForever", path: ["gestures", "workspace_swipe_forever"], hypr: "gestures:workspace_swipe_forever", type: "bool", def: false },

    // Cursor (Hyprland's `cursor:` options)
    { key: "cursorHideAfter", path: ["cursor", "inactive_timeout"], hypr: "cursor:inactive_timeout", type: "real", min: 0, max: 20, def: 0 },
    { key: "cursorHideOnKey", path: ["cursor", "hide_on_key_press"], hypr: "cursor:hide_on_key_press", type: "bool", def: false },

    // Accessibility: screen zoom around the cursor (Hyprland's `cursor:zoom_*`)
    { key: "zoomFactor", path: ["cursor", "zoom_factor"], hypr: "cursor:zoom_factor", type: "real", min: 1, max: 10, def: 1 },
    { key: "zoomRigid", path: ["cursor", "zoom_rigid"], hypr: "cursor:zoom_rigid", type: "bool", def: false }
]

// Every option that has a Hyprland name: the ones above and the window options
// (Settings > Windows, WindowOptions.js).
var OPTIONS = INPUT_OPTIONS.concat(WindowOptions.OPTIONS)


// Choices DynoShell keeps itself (no Hyprland option to read back): touchpad
// gestures and the cursor theme. Gestures are all off until turned on.
var GESTURE_UP_DOWN = ["off", "control-centre", "spotlight", "dashboard", "notifications", "scratchpad", "fullscreen", "float"]

var SHELL_OPTIONS = [
    { key: "gestureFingers", type: "int", min: 3, max: 4, def: 3 },
    { key: "gestureSwipe", type: "choice", oneOf: ["off", "workspace"], def: "off" },
    { key: "gestureUp", type: "choice", oneOf: GESTURE_UP_DOWN, def: "off" },
    { key: "gestureDown", type: "choice", oneOf: GESTURE_UP_DOWN, def: "off" },
    { key: "gesturePinch", type: "choice", oneOf: ["off", "zoom", "fullscreen", "float"], def: "off" },
    { key: "cursorTheme", type: "text", def: "" },
    { key: "cursorSize", type: "int", min: 12, max: 96, def: 24 },

    // Accessibility: a colour filter over the whole screen (a screen shader
    // shipped with DynoShell, see COLOUR_FILTERS).
    { key: "colourFilter", type: "choice", oneOf: ["off", "greyscale", "invert", "protan", "deutan", "tritan"], def: "off" },

    // Accessibility: how far the "Zoom the screen" shortcut zooms in.
    { key: "zoomLevel", type: "real", min: 1.5, max: 5, def: 2 },


    // Windows: animations. "hyprland" leaves Hyprland's own animation alone.
    { key: "windowAnimation", type: "choice", oneOf: ["hyprland", "popin", "slide", "gnomed", "fade", "off"], def: "hyprland" },
    { key: "workspaceAnimation", type: "choice", oneOf: ["hyprland", "slide", "slidevert", "fade", "off"], def: "hyprland" },
    { key: "animationSpeed", type: "int", min: 1, max: 20, def: 5 },
    // The id of a curve of WindowAnimations.js for the two choices above.
    { key: "animationCurve", type: "text", def: "dynoshell" }
]

// Keys whose every change needs a Hyprland reload. (Animations and rules need
// one only when something is taken away: see needsReload.)
var RELOAD_KEYS = ["colourFilter"]

// The colour filters and their shader files (in DynoShell's shaders folder).
var COLOUR_FILTERS = {
    greyscale: "greyscale.frag",
    invert: "invert.frag",
    protan: "protan.frag",
    deutan: "deutan.frag",
    tritan: "tritan.frag"
}

// Settings that are a list or a table of their own, each kept by its module:
// what is left of a stored value. An empty one is not stored. In this order, because
// animations refer to curves (`all`: what was read so far).
var BLOCKS = [
    { key: "curves", clean: function (raw) { return WindowAnimations.cleanCurves(raw) } },
    { key: "animations", clean: function (raw, all) { return WindowAnimations.cleanEntries(raw, all.curves) } },
    { key: "places", clean: function (raw) { return WindowPlaces.cleanPlaces(raw) } },
    { key: "layerRules", clean: function (raw) { return WindowRules.cleanRules("layer", raw) } },
    { key: "windowRules", clean: function (raw) { return WindowRules.cleanRules("window", raw) } },
    // How new windows open (NewWindows.js).
    { key: "opening", clean: function (raw) { return NewWindows.clean(raw) } },
    // When effects are turned off for a while (WindowModes.js): never part of the Lua file.
    { key: "modes", clean: function (raw) { return WindowModes.cleanModes(raw) } },
    // Looks (WindowStyles.js): the person's own, the one before the last change
    // of style, those that were set by hand, and a mark of the last one put on.
    { key: "styles", clean: function (raw, all) { return WindowStyles.cleanStyles(raw, function (look) { return cleanLook(look, all) }) } },
    { key: "styleBefore", keepEmpty: true, clean: function (raw, all) { return isObject(raw) ? WindowStyles.lookOf(cleanLook(raw, all)) : undefined } },
    { key: "stylePast", clean: function (raw, all) { return WindowStyles.cleanPast(raw, function (look) { return cleanLook(look, all) }) } },
    { key: "stylePut", clean: function (raw) { return typeof raw === "string" && /^[0-9a-f]{1,8}$/.test(raw) ? raw : undefined } }
]

var GESTURE_KEYS = ["gestureFingers", "gestureSwipe", "gestureUp", "gestureDown", "gesturePinch"]

// Settings one mouse or touchpad can have of its own (Hyprland's hl.device).
var DEVICE_FIELDS = [
    { key: "speed", lua: "sensitivity", type: "real", min: -1, max: 1, def: 0 },
    { key: "acceleration", lua: "accel_profile", type: "choice", oneOf: ["adaptive", "flat"], def: "adaptive" },
    { key: "scrollSpeed", lua: "scroll_factor", type: "real", min: 0.1, max: 5, def: 1 },
    { key: "naturalScroll", lua: "natural_scroll", type: "bool", def: false },
    { key: "leftHanded", lua: "left_handed", type: "bool", def: false }
]

var MAX_DEVICES = 12

// Choices that become XKB options (Hyprland's `kb_options`). Each group owns
// every option that starts with its prefix; "" means "nothing" (the normal key).
var KB_GROUPS = [
    { key: "capsLock", prefix: "caps:", choices: { normal: "", escape: "caps:escape", ctrl: "caps:ctrl_modifier", off: "caps:none", swapescape: "caps:swapescape", backspace: "caps:backspace" }, def: "normal" },
    // R53: more remapping, all built into XKB. `exact` groups replace only
    // their own tokens, so a hand-written ctrl:nocaps or altwin:menu stays.
    { key: "altWinKeys", prefix: "altwin:", exact: true, choices: { normal: "", swap: "altwin:swap_alt_win", ctrlwin: "altwin:ctrl_win" }, def: "normal" },
    { key: "ctrlKeys", prefix: "ctrl:", exact: true, choices: { normal: "", swapcaps: "ctrl:swapcaps", swapalt: "ctrl:swap_lalt_lctl" }, def: "normal" },
    { key: "composeKey", prefix: "compose:", choices: { off: "", ralt: "compose:ralt", menu: "compose:menu", rctrl: "compose:rctrl" }, def: "off" },
    { key: "layoutSwitch", prefix: "grp:", choices: { off: "", altshift: "grp:alt_shift_toggle", ctrlshift: "grp:ctrl_shift_toggle", winspace: "grp:win_space_toggle", caps: "grp:caps_toggle" }, def: "off" }
]

var MAX_JSON = 131072

function optionFor(key) {
    var all = OPTIONS.concat(SHELL_OPTIONS)

    for (var i = 0; i < all.length; i++)
        if (all[i].key === key)
            return all[i]

    return null
}

function deviceField(key) {
    for (var i = 0; i < DEVICE_FIELDS.length; i++)
        if (DEVICE_FIELDS[i].key === key)
            return DEVICE_FIELDS[i]

    return null
}

function groupFor(key) {
    for (var i = 0; i < KB_GROUPS.length; i++)
        if (KB_GROUPS[i].key === key)
            return KB_GROUPS[i]

    return null
}

function keys() {
    return OPTIONS.map(function (o) { return o.key })
        .concat(KB_GROUPS.map(function (g) { return g.key }))
        .concat(SHELL_OPTIONS.map(function (o) { return o.key }))
        .concat(["devices"]).concat(BLOCKS.map(function (b) { return b.key }))
}

// A cursor theme name as it can be handed to `hyprctl setcursor`: a folder
// name, no slashes or control characters.
function validThemeName(text) {
    return typeof text === "string" && /^[A-Za-z0-9][A-Za-z0-9 ._+@-]{0,63}$/.test(text) && text.trim() === text
}

// A device name as Hyprland lists it (spaces already turned into dashes).
function validDeviceName(text) {
    return typeof text === "string" && /^[A-Za-z0-9][A-Za-z0-9:._+-]{0,95}$/.test(text)
}

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

// A clean value for one option, or undefined when it cannot be used.
function clean(option, value) {
    if (option.section !== undefined)
        return WindowOptions.clean(option, value)

    if (option.type === "bool")
        return typeof value === "boolean" ? value : undefined

    if (option.type === "choice")
        return typeof value === "string" && option.oneOf.indexOf(value) >= 0 ? value : undefined

    if (option.type === "text")
        return validThemeName(value) ? value : undefined

    if (typeof value !== "number" || !isFinite(value))
        return undefined

    var n = Math.max(option.min, Math.min(option.max, value))

    return option.type === "int" ? Math.round(n) : Math.round(n * 1000) / 1000
}

function cleanGroup(group, value) {
    return typeof value === "string" && has(group.choices, value) ? value : undefined
}

// Stored text -> a plain object holding only valid, known entries. Anything
// else (bad JSON, unknown key, wrong type) is ignored, never an error.
function parse(text) {
    var out = {}
    var raw = String(text === undefined || text === null ? "" : text)

    if (raw.length === 0 || raw.length > MAX_JSON)
        return out

    var data

    try {
        data = JSON.parse(raw)
    } catch (e) {
        return out
    }

    if (data === null || typeof data !== "object" || Array.isArray(data))
        return out

    // Before R70 the accent colour border was an on/off switch.
    if (data.borderAccent === true && !has(data, "borderActive"))
        data.borderActive = { colours: ["theme/93"], angle: 0 }

    OPTIONS.forEach(function (o) {
        if (has(data, o.key)) {
            var v = clean(o, data[o.key])

            if (v !== undefined)
                out[o.key] = v
        }
    })

    KB_GROUPS.forEach(function (g) {
        if (has(data, g.key)) {
            var v = cleanGroup(g, data[g.key])

            if (v !== undefined)
                out[g.key] = v
        }
    })

    SHELL_OPTIONS.forEach(function (o) {
        if (has(data, o.key)) {
            var v = clean(o, data[o.key])

            if (v !== undefined)
                out[o.key] = v
        }
    })

    var devices = cleanDevices(data.devices)

    if (Object.keys(devices).length > 0)
        out.devices = devices

    BLOCKS.forEach(function (block) {
        var v = has(data, block.key) ? block.clean(data[block.key], out) : undefined

        if (v !== undefined && (block.keepEmpty || !isEmpty(v)))
            out[block.key] = v
    })

    return out
}

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value)
}

// The valid options and animations of a stored look.
function cleanLook(raw, all) {
    var out = {}

    if (!isObject(raw))
        return out

    OPTIONS.concat(SHELL_OPTIONS).forEach(function (o) {
        var v = has(raw, o.key) ? clean(o, raw[o.key]) : undefined

        if (v !== undefined)
            out[o.key] = v
    })

    var animations = WindowAnimations.cleanEntries(raw.animations, all ? all.curves : [])

    if (!isEmpty(animations))
        out.animations = animations

    return out
}

// ---------------------------------------------------------------------------
// Lists and tables

function isEmpty(value) {
    return value === undefined || value === null || (Array.isArray(value) ? value.length : Object.keys(value).length) === 0
}

// A copy of the values with one of BLOCKS replaced (cleaned). Nothing left
// removes it.
function withBlock(values, key, raw) {
    var next = withoutValue(values, key)
    var block = BLOCKS.filter(function (b) { return b.key === key })[0]
    var clean = block ? block.clean(raw, next) : undefined

    if (clean !== undefined && (block.keepEmpty || !isEmpty(clean)))
        next[key] = clean

    // Animations with a curve that is gone get another one.
    if (key === "curves" && next.animations !== undefined)
        next.animations = WindowAnimations.cleanEntries(next.animations, next.curves)

    return next
}

// The blur behind DynoShell's own glass (Glass.js), before the person's rules for
// panels, which win. `laid`: the running Hyprland has the rule.
function glassLua(on, laid, xray) {
    return on || laid ? [Glass.rule(on, xray)] : []
}

// The Lua lines beside hl.config: animations, then rules for panels, workspaces and
// windows. The last one that fits counts, so rules for one app stand at the end.
function windowLua(values, info, context) {
    var v = values || {}

    return WindowAnimations.lua(v, info)
        .concat(WindowRules.rulesLua("layer", v.layerRules, info, context))
        .concat(WindowPlaces.lua(v.places, info, context))
        .concat(NewWindows.lua(v.opening))
        .concat(WindowRules.rulesLua("window", v.windowRules, info, context, NewWindows.modeOf(v.opening) !== ""))
}

// What animations and rules leave in the running Hyprland (see needsReload).
function traces(values) {
    var windows = WindowRules.traces("window", values.windowRules)

    return WindowAnimations.traces(values)
        .concat(WindowRules.traces("layer", values.layerRules))
        .concat(WindowPlaces.traces(values.places))
        .concat(NewWindows.traces(values.opening))
        .concat(windows)
        .concat(windows.length > 0 ? ["window rules after " + (NewWindows.modeOf(values.opening) !== "" ? "new windows and " : "") + WindowPlaces.lastLook(values.places)] : [])
}

// True when a colour in the values changes with the theme.
function followsTheme(values) {
    return WindowOptions.followsTheme(values) || WindowRules.followsTheme(values ? values.windowRules : []) || WindowPlaces.followsTheme(values ? values.places : [])
}

// ---------------------------------------------------------------------------
// The colour filter

// The shader file for the chosen colour filter, or "" (none).
function filterShader(values, shaderDir) {
    var name = values && has(values, "colourFilter") ? values.colourFilter : "off"

    if (!has(COLOUR_FILTERS, name) || typeof shaderDir !== "string" || shaderDir === "")
        return ""

    return shaderDir.replace(/\/+$/, "") + "/" + COLOUR_FILTERS[name]
}

function filterLua(values, shaderDir) {
    var path = filterShader(values, shaderDir)

    return path === "" ? [] : ["hl.config({ decoration = { screen_shader = " + Quote.lua(path) + " } })"]
}

// { name: { field: value } } with only valid names, fields and values; empty
// devices and anything past MAX_DEVICES are dropped.
function cleanDevices(raw) {
    var out = {}

    if (raw === null || typeof raw !== "object" || Array.isArray(raw))
        return out

    Object.keys(raw).sort().forEach(function (name) {
        if (!validDeviceName(name) || Object.keys(out).length >= MAX_DEVICES)
            return

        var entry = raw[name]

        if (entry === null || typeof entry !== "object" || Array.isArray(entry))
            return

        var clean1 = {}

        DEVICE_FIELDS.forEach(function (f) {
            if (has(entry, f.key)) {
                var v = clean(f, entry[f.key])

                if (v !== undefined)
                    clean1[f.key] = v
            }
        })

        if (Object.keys(clean1).length > 0)
            out[name] = clean1
    })

    return out
}

// A copy with one setting of one device set (invalid input changes nothing).
function withDeviceValue(values, name, key, value) {
    var field = deviceField(key)
    var v = field ? clean(field, value) : undefined

    if (v === undefined || !validDeviceName(name))
        return values || {}

    var devices = {}
    var old = (values && values.devices) || {}

    Object.keys(old).forEach(function (n) { devices[n] = old[n] })

    if (!has(devices, name) && Object.keys(devices).length >= MAX_DEVICES)
        return values || {}

    var entry = {}

    Object.keys(devices[name] || {}).forEach(function (k) { entry[k] = devices[name][k] })
    entry[key] = v
    devices[name] = entry

    var next = withoutValue(values, "devices")

    next.devices = devices
    return next
}

// A copy without the own settings of one device (it follows the general ones again).
function withoutDevice(values, name) {
    var old = (values && values.devices) || {}

    if (!has(old, name))
        return values || {}

    var devices = {}

    Object.keys(old).forEach(function (n) {
        if (n !== name)
            devices[n] = old[n]
    })

    var next = withoutValue(values, "devices")

    if (Object.keys(devices).length > 0)
        next.devices = devices

    return next
}

// What a device's controls show: its own value, else the general setting.
function deviceEffective(values, name, general) {
    var own = (values && values.devices && has(values.devices, name)) ? values.devices[name] : {}
    var map = { speed: "mouseSpeed", acceleration: "mouseAcceleration", scrollSpeed: "mouseScrollSpeed",
                naturalScroll: "mouseNaturalScroll", leftHanded: "mouseLeftHanded" }
    var out = { custom: Object.keys(own).length > 0 }

    DEVICE_FIELDS.forEach(function (f) {
        out[f.key] = has(own, f.key) ? own[f.key]
            : (general && has(general, map[f.key]) ? general[map[f.key]] : f.def)
    })

    return out
}

// True when going from `before` to `after` removes something Hyprland cannot
// forget at run time (a device setting, any gesture): a reload is needed.
function needsReload(before, after) {
    var a = before || {}
    var b = after || {}

    if (GESTURE_KEYS.some(function (k) { return a[k] !== b[k] }))
        return true

    if (RELOAD_KEYS.some(function (k) { return JSON.stringify(a[k]) !== JSON.stringify(b[k]) }))
        return true

    // An option that is gone goes back to the person's own config.
    if (Object.keys(a).some(function (k) { return !has(b, k) && optionFor(k) !== null && optionFor(k).hypr !== undefined }))
        return true

    // Animations and rules: a new value is simply sent, what is gone is not.
    var left = traces(b)

    if (traces(a).some(function (thing) { return left.indexOf(thing) < 0 }))
        return true

    var da = a.devices || {}
    var db = b.devices || {}

    return Object.keys(da).some(function (name) {
        return !has(db, name) || Object.keys(da[name]).some(function (k) { return !has(db[name], k) })
    })
}

// Stable text (fixed key order) so that saving the same values twice gives the
// same file.
function serialize(values) {
    var out = {}

    keys().forEach(function (k) {
        if (values && has(values, k))
            out[k] = values[k]
    })

    return JSON.stringify(out)
}

// A copy with one entry set. An invalid value leaves the values unchanged.
function withValue(values, key, value) {
    var next = {}

    Object.keys(values || {}).forEach(function (k) { next[k] = values[k] })

    var option = optionFor(key)
    var group = groupFor(key)
    var v

    if (option)
        v = clean(option, value)
    else if (group)
        v = cleanGroup(group, value)

    if (v !== undefined)
        next[key] = v

    return next
}

function withoutValue(values, key) {
    var next = {}

    Object.keys(values || {}).forEach(function (k) {
        if (k !== key)
            next[k] = values[k]
    })

    return next
}

function count(values) {
    return Object.keys(values || {}).length
}

// ---------------------------------------------------------------------------
// XKB options

function tokens(text) {
    return String(text || "").split(",").map(function (t) { return t.trim() }).filter(function (t) { return t !== "" })
}

// The `kb_options` text to hand to Hyprland: the options Hyprland has now,
// minus those in a group the person chose a value for, plus that choice. Returns
// null when no group was chosen, or while Hyprland's own options are unknown
// (`current` is null; undefined still counts as empty): kb_options is then left alone, so options from the
// person's own config are never lost.
function kbOptions(current, values) {
    var managed = KB_GROUPS.filter(function (g) { return values && has(values, g.key) })

    if (managed.length === 0 || current === null)
        return null

    var kept = tokens(current).filter(function (token) {
        return !managed.some(function (g) {
            if (g.exact) {
                for (var name in g.choices)
                    if (g.choices[name] === token)
                        return true
                return false
            }
            return token.indexOf(g.prefix) === 0
        })
    })

    managed.forEach(function (g) {
        var token = g.choices[values[g.key]]

        if (token && kept.indexOf(token) < 0)
            kept.push(token)
    })

    return kept.join(",")
}

// Which choice of a group the given `kb_options` text shows.
function groupChoice(group, current) {
    var list = tokens(current)

    for (var name in group.choices) {
        if (group.choices[name] !== "" && list.indexOf(group.choices[name]) >= 0)
            return name
    }

    return group.def
}

// ---------------------------------------------------------------------------
// Lua

function luaValue(option, value, info) {
    if (option.type === "bool") return value ? "true" : "false"
    if (option.type === "choice") return Quote.lua(value)

    var range = WindowOptions.limits(option, info || null)

    return String(Math.max(range.min, Math.min(range.max, value)))
}

// A nested Lua table as text, from [{ path, text }]. Keys are sorted so the
// output is stable.
function nest(items) {
    var tree = {}

    items.forEach(function (item) {
        var node = tree

        for (var i = 0; i < item.path.length - 1; i++) {
            if (!has(node, item.path[i]))
                node[item.path[i]] = {}

            node = node[item.path[i]]
        }

        node[item.path[item.path.length - 1]] = { leaf: item.text }
    })

    function render(node) {
        var parts = Object.keys(node).sort().map(function (name) {
            var child = node[name]

            return name + " = " + (has(child, "leaf") ? child.leaf : render(child))
        })

        return "{ " + parts.join(", ") + " }"
    }

    return render(tree)
}

// "hl.config({ ... })" for the stored values, or "" when there is nothing to set.
// `info` (WindowOptions.parseDescriptions) is what the running Hyprland has:
// an option it does not know is left out and a number keeps to its limits, so
// one value never makes Hyprland refuse the line or show a config error.
// `context`: what theme colours are made from (ThemeTints.js).
function configLua(values, currentKbOptions, info, context) {
    var items = []

    INPUT_OPTIONS.forEach(function (o) {
        if (values && has(values, o.key))
            items.push({ path: o.path, text: luaValue(o, values[o.key], info) })
    })

    items = items.concat(WindowOptions.luaItems(values, info || null, context || {}))

    var kb = kbOptions(currentKbOptions, values)

    if (kb !== null)
        items.push({ path: ["input", "kb_options"], text: Quote.lua(kb) })

    return items.length === 0 ? "" : "hl.config(" + nest(items) + ")"
}

// ---------------------------------------------------------------------------
// Gestures, devices and the cursor theme

// What each gesture choice does, as Lua fields (without fingers/direction).
// "popup" choices open a DynoShell popup through `qs ipc`.
var GESTURE_ACTIONS = {
    "workspace": { action: "workspace" },
    "control-centre": { popup: "control-centre" },
    "spotlight": { popup: "spotlight" },
    "dashboard": { popup: "dashboard" },
    "notifications": { popup: "notifications" },
    "scratchpad": { action: "special" },
    "fullscreen": { action: "fullscreen" },
    "float": { action: "float" },
    "zoom": { action: "cursor_zoom", zoom_level: "2", mode: "live" }
}

// The gestures that are on: [{ fingers, direction, choice }], in a fixed order.
function gestureList(values) {
    var v = values || {}
    var fingers = has(v, "gestureFingers") ? v.gestureFingers : 3
    var out = []

    if (v.gestureSwipe === "workspace")
        out.push({ fingers: fingers, direction: "horizontal", choice: "workspace" })

    if (v.gestureUp && v.gestureUp !== "off")
        out.push({ fingers: fingers, direction: "up", choice: v.gestureUp })

    if (v.gestureDown && v.gestureDown !== "off")
        out.push({ fingers: fingers, direction: "down", choice: v.gestureDown })

    if (v.gesturePinch && v.gesturePinch !== "off")
        out.push({ fingers: fingers, direction: "pinch", choice: v.gesturePinch })

    return out
}

// The Lua table of one gesture. `ipcPrefix` is the `qs` command for this shell
// (e.g. ["qs", "-c", "dynoshell"]).
function gestureTable(gesture, ipcPrefix) {
    var a = GESTURE_ACTIONS[gesture.choice]
    var parts = ["fingers = " + gesture.fingers, "direction = " + Quote.lua(gesture.direction)]

    if (!a)
        return ""

    if (a.popup) {
        var command = (ipcPrefix || ["qs"]).concat(["ipc", "call", "island", "toggle", a.popup]).map(Quote.shell).join(" ")

        parts.push("action = hl.dsp.exec_cmd(" + Quote.lua(command) + ")")
    } else {
        parts.push("action = " + Quote.lua(a.action))

        if (a.zoom_level) parts.push("zoom_level = " + Quote.lua(a.zoom_level))
        if (a.mode) parts.push("mode = " + Quote.lua(a.mode))
    }

    return "{ " + parts.join(", ") + " }"
}

// For the running Hyprland: one Lua text per gesture. Each first removes a
// gesture with the same fingers and direction (one from an earlier run, or
// the person's own one, which comes back with the next reload), so the new
// one is never "overshadowed".
function gestureEvals(values, ipcPrefix) {
    return gestureList(values).map(function (g) {
        return "pcall(hl.gesture, { fingers = " + g.fingers + ", direction = " + Quote.lua(g.direction)
            + ", action = \"unset\" })\nhl.gesture(" + gestureTable(g, ipcPrefix) + ")"
    })
}

// hl.device(...) lines, one per device with own settings, sorted by name.
function deviceLua(values) {
    var devices = (values && values.devices) || {}

    return Object.keys(devices).sort().map(function (name) {
        var parts = ["name = " + Quote.lua(name)]

        DEVICE_FIELDS.forEach(function (f) {
            if (has(devices[name], f.key))
                parts.push(f.lua + " = " + luaValue(f, devices[name][f.key]))
        })

        return "hl.device({ " + parts.join(", ") + " })"
    })
}

// The cursor theme and size to hand to `hyprctl setcursor`, or null when the
// person never chose either. `fallbackTheme`/`fallbackSize` are what the
// session uses now (XCURSOR_THEME / XCURSOR_SIZE).
function cursorChoice(values, fallbackTheme, fallbackSize) {
    var v = values || {}

    if (!has(v, "cursorTheme") && !has(v, "cursorSize"))
        return null

    var theme = has(v, "cursorTheme") ? v.cursorTheme
        : (validThemeName(fallbackTheme) ? fallbackTheme : "default")
    var size = has(v, "cursorSize") ? v.cursorSize
        : Math.max(12, Math.min(96, Math.round(Number(fallbackSize) || 24)))

    return { theme: theme, size: size }
}

// The theme and size the cursor has now: the chosen ones, else the session's.
function cursorNow(values, sessionTheme, sessionSize) {
    var v = values || {}
    var seed = { cursorSize: has(v, "cursorSize") ? v.cursorSize : Math.max(12, Math.min(96, Math.round(Number(sessionSize) || 24))) }

    if (has(v, "cursorTheme"))
        seed.cursorTheme = v.cursorTheme

    return cursorChoice(seed, sessionTheme, sessionSize)
}

function cursorLua(values) {
    var c = cursorChoice(values, "", 24)

    if (c === null)
        return []

    return [
        "hl.env(\"XCURSOR_THEME\", " + Quote.lua(c.theme) + ")",
        "hl.env(\"XCURSOR_SIZE\", \"" + c.size + "\")",
        "hl.env(\"HYPRCURSOR_THEME\", " + Quote.lua(c.theme) + ")",
        "hl.env(\"HYPRCURSOR_SIZE\", \"" + c.size + "\")"
    ]
}

// The file loaded from hyprland.lua.
// `extras`: { context, shaderDir: "<path>", info, glass, glassXray } for theme colours
// (ThemeTints.js), the colour filter and what the running Hyprland supports
// (all optional).
var MARK = "DYNOSHELL_OPTIONS"

function fileText(values, currentKbOptions, ipcPrefix, extras) {
    var more = extras || {}
    var lua = configLua(values, currentKbOptions, more.info, more.context)
    var devices = deviceLua(values)
    var gestures = gestureList(values).map(function (g) { return "pcall(hl.gesture, " + gestureTable(g, ipcPrefix) + ")" })
    var cursor = cursorLua(values)
    var body = []

    function section(title, lines) {
        if (lines.length > 0)
            body = body.concat([title], lines)
    }

    if (lua !== "")
        body.push(lua)

    section("-- Mice and touchpads with their own settings", devices)
    section("-- Touchpad gestures (pcall: a clash with your own gestures is skipped)", gestures)
    section("-- Cursor theme and size (used from the next login)", cursor)
    section("-- Animations, and rules for panels, workspaces and windows", glassLua(more.glass === true, false, more.glassXray === true).concat(windowLua(values, more.info, more.context)))
    section("-- Colour filter (Settings > Accessibility)", filterLua(values, more.shaderDir))

    var lines = [
        "-- Generated by DynoShell (Settings > Keyboard, Mouse & Touchpad, Windows and Accessibility). Do not edit by hand.",
        "-- Only options changed in Settings are listed. Load it from hyprland.lua with:",
        "--   pcall(dofile, \"<this file>\")"
    ].concat(body.length === 0 ? ["-- (nothing changed yet)"] : body)

    return lines.concat([HyprEval.markLine(MARK, lines.join("\n"))]).join("\n") + "\n"
}

// `lua` for a start or a reload: nothing when Hyprland has loaded `text`
// (fileText) itself.
function unlessLoaded(text, lua) {
    var found = new RegExp("^" + MARK + " = \"(\\w+)\"$", "m").exec(text)

    return found === null ? lua : HyprEval.unlessLoaded(MARK, found[1], lua)
}

// `hyprctl -j devices` -> the mice and touchpads: [{ name, touchpad }],
// sorted by name. Unreadable text gives [].
function parseDevices(text) {
    var data

    try {
        data = JSON.parse(String(text || ""))
    } catch (e) {
        return []
    }

    if (data === null || typeof data !== "object" || !Array.isArray(data.mice))
        return []

    var seen = {}
    var out = []

    data.mice.forEach(function (m) {
        var name = m && typeof m.name === "string" ? m.name : ""

        if (!validDeviceName(name) || has(seen, name))
            return

        seen[name] = true
        out.push({ name: name, touchpad: isTouchpadName(name) })
    })

    return out.sort(function (a, b) { return a.name < b.name ? -1 : a.name > b.name ? 1 : 0 })
}

// Hyprland does not say which pointer is a touchpad; the name usually does.
function isTouchpadName(name) {
    return /touchpad|trackpad|clickpad|synaptics|bcm5974|elan[0-9a-z]*:|alps|glidepoint/i.test(String(name || ""))
}

// "logitech-usb-receiver-mouse" -> "Logitech Usb Receiver Mouse"
function deviceLabel(name) {
    return String(name || "").split(/[-_:]+/).filter(function (w) { return w !== "" })
        .map(function (w) { return w.charAt(0).toUpperCase() + w.slice(1) }).join(" ")
}

// ---------------------------------------------------------------------------
// Reading Hyprland's real values

// Hyprland's names, for `hyprctl getoption`. The window options are read in
// one go (WindowOptions.valuesCommand), and `hyprctl descriptions` gives their
// limits.
function hyprNames() {
    return INPUT_OPTIONS.map(function (o) { return o.hypr }).concat(["input:kb_options"])
}

// The line between the getoption answers and the descriptions in one read.
var DESCRIPTIONS_MARK = "@descriptions"

// Between the descriptions and the values of the window options.
var VALUES_MARK = "@values"

// Between the answers of several hyprctl commands run together.
var PART_MARK = "@dynoshell-next-answer"

// One read of Hyprland -> { values: { hyprName: value }, info }. `info` is null
// when the descriptions could not be read.
function parseReading(text, names) {
    var all = String(text || "")
    var at = all.indexOf(DESCRIPTIONS_MARK + "\n")
    var rest = (at < 0 ? "" : all.slice(at + DESCRIPTIONS_MARK.length + 1)).split("\n" + VALUES_MARK + "\n")
    var info = at < 0 ? null : WindowOptions.parseDescriptions(rest[0])
    var values = WindowOptions.currentValues(info)
    var answered = WindowOptions.answeredValues(rest[1], info)

    Object.keys(answered).forEach(function (name) { values[name] = answered[name] })

    var single = parseSnapshot(at < 0 ? all : all.slice(0, at), names)

    Object.keys(single).forEach(function (name) { values[name] = single[name] })

    return { values: values, info: info }
}

// What Hyprland answered to a refused change, in its own words: the last
// message, without the Lua text it repeats in front of it.
function errorText(output) {
    var text = String(output || "").trim().replace(/^error:\s*/, "")
    var m = /[\s\S]*:\d+: ([\s\S]+)$/.exec(text)

    return (m ? m[1] : text).trim().slice(0, 160)
}

// One `hyprctl -j getoption` answer -> the value (number, text) or undefined.
function parseGetOption(text) {
    var data

    try {
        data = JSON.parse(String(text || ""))
    } catch (e) {
        return undefined
    }

    if (data === null || typeof data !== "object")
        return undefined

    if (typeof data.bool === "boolean") return data.bool
    if (typeof data.int === "number") return data.int
    if (typeof data.float === "number") return data.float
    if (typeof data.str === "string") return data.str
    if (typeof data.custom === "string") return data.custom

    // Gaps: "5 5 5 5" (top right bottom left); the first is the value shown.
    if (typeof data.css === "string") {
        var first = /^\s*(-?[0-9]+(?:\.[0-9]+)?)/.exec(data.css)

        return first ? Number(first[1]) : undefined
    }

    return undefined
}

// The answers of one `hyprctl -j getoption` call per line, in the order of
// `names` -> { hyprName: value }. A line that is empty or unreadable is skipped
// (that option is simply unknown).
function parseSnapshot(text, names) {
    var out = {}
    var lines = String(text || "").split("\n")

    ;(names || []).forEach(function (name, i) {
        var value = parseGetOption(lines[i])

        if (value !== undefined)
            out[name] = value
    })

    return out
}

// What a control should show: the stored value, else Hyprland's real value,
// else Hyprland's default.
function effective(values, hyprValues) {
    var out = {}
    var hypr = hyprValues || {}

    INPUT_OPTIONS.forEach(function (o) {
        var v

        if (values && has(values, o.key))
            v = values[o.key]
        else if (has(hypr, o.hypr))
            v = o.type === "bool" ? hypr[o.hypr] === 1 || hypr[o.hypr] === true : clean(o, hypr[o.hypr])

        out[o.key] = v === undefined ? o.def : v
    })

    WindowOptions.OPTIONS.forEach(function (o) {
        out[o.key] = WindowOptions.shown(o, values, hypr)
    })

    KB_GROUPS.forEach(function (g) {
        out[g.key] = values && has(values, g.key)
            ? values[g.key]
            : groupChoice(g, has(hypr, "input:kb_options") ? hypr["input:kb_options"] : "")
    })

    SHELL_OPTIONS.forEach(function (o) {
        out[o.key] = values && has(values, o.key) ? values[o.key] : o.def
    })

    return out
}

// `list` with the item at `from` moved to `to` (both clamped to the list), as
// a new array; the list itself is not changed. Used to drop a dragged
// keyboard layout at a new place in one change.
function movedTo(list, from, to) {
    var next = (list || []).slice()

    if (from < 0 || from >= next.length)
        return next

    var target = Math.max(0, Math.min(next.length - 1, Math.round(Number(to) || 0)))
    var item = next.splice(from, 1)[0]

    next.splice(target, 0, item)
    return next
}

// The zoom the "Zoom the screen" shortcut switches to (R53): back to 1 while
// the screen is zoomed in, otherwise the chosen zoom level (2 by default).
function zoomToggleTarget(values, effective) {
    var now = effective && typeof effective.zoomFactor === "number" ? effective.zoomFactor : 1
    if (now > 1.01)
        return 1
    var level = values && typeof values.zoomLevel === "number" ? values.zoomLevel : 2
    return Math.max(1.5, Math.min(5, level))
}
