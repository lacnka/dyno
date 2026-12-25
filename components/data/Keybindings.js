.pragma library
.import "HyprEval.js" as HyprEval
.import "WindowShortcuts.js" as WindowShortcuts
.import "SystemShortcuts.js" as SystemShortcuts
.import "Quote.js" as Quote

// Keyboard shortcuts for shell actions. A shortcut is stored as text such as
// "SUPER+SHIFT+space" and turned into Hyprland bindings that call the shell's
// IPC (`qs ipc call ...`). Shortcuts for windows (WindowShortcuts.js, R70) are
// stored and bound with them; those run a Hyprland dispatcher. So are the ones
// that open apps and the media keys (SystemShortcuts.js), which run a command.
// Everything here is pure and unit-tested.

// Fixed command table: only for an app the person chose does text become a
// command; everywhere else it is just a validated shortcut.
var ACTIONS = [
    { id: "spotlight", label: "Spotlight", ipc: ["island", "toggle", "spotlight"], suggested: "SUPER+space" },
    { id: "control-centre", label: "Control Centre", ipc: ["island", "toggle", "control-centre"], suggested: "SUPER+C" },
    { id: "dashboard", label: "System dashboard", ipc: ["island", "toggle", "dashboard"], suggested: "SUPER+D" },
    { id: "calendar", label: "Calendar", ipc: ["island", "toggle", "calendar"], suggested: "" },
    { id: "weather", label: "Weather", ipc: ["island", "toggle", "weather"], suggested: "" },
    { id: "power", label: "Power menu", ipc: ["island", "toggle", "power"], suggested: "" },
    { id: "input", label: "Emoji and clipboard", ipc: ["island", "toggle", "input"], suggested: "SUPER+period" },
    { id: "notifications", label: "Notification centre", ipc: ["island", "toggle", "notifications"], suggested: "" },
    { id: "close", label: "Close popups", ipc: ["island", "close"], suggested: "" },
    { id: "settings", label: "Settings", ipc: ["island", "settings"], suggested: "" },
    { id: "dnd", label: "Do Not Disturb", ipc: ["toggles", "dnd"], suggested: "" },
    { id: "caffeine", label: "Caffeine", ipc: ["toggles", "caffeine"], suggested: "" },
    { id: "screenshot", label: "Screenshot", ipc: ["toggles", "screenshot"], suggested: "" },
    { id: "recording", label: "Screen recording", ipc: ["toggles", "recording"], suggested: "" },
    { id: "darkmode", label: "Dark mode", ipc: ["toggles", "darkmode"], suggested: "" },
    { id: "find-cursor", label: "Find my cursor", ipc: ["pointer", "find"], suggested: "" },
    { id: "zoom", label: "Zoom the screen", ipc: ["pointer", "zoom"], suggested: "" },
    // No suggestion: "Use suggested" must never take a key that hyprland.lua
    // may already give to hyprlock (often SUPER+L). The person chooses one in
    // Settings > Lock Screen or Settings > Keyboard.
    { id: "lock", label: "Lock screen", ipc: ["lock", "lock"], suggested: "" }
]

// The shell's own, with apps and media keys: the ones on the Keyboard page.
var SHELL = ACTIONS.concat(SystemShortcuts.ACTIONS)

// Every action that can have a shortcut, then the ones for windows. The apps
// that were chosen come on top: see `actionsOf`.
var ALL = SHELL.concat(WindowShortcuts.ACTIONS)

// The apps with a shortcut are only in the bindings.
function actionsOf(bindings) {
    return ALL.concat(Object.keys(bindings || {}).filter(SystemShortcuts.isApp).sort().map(SystemShortcuts.appAction).filter(function (a) { return a !== null }))
}

var MAX_APPS = 40

// Example key Settings > Lock Screen shows for the lock action (never bound by itself).
var LOCK_SHORTCUT = "SUPER+L"

var MODIFIERS = ["SUPER", "SHIFT", "CTRL", "ALT"]

var NAMED_KEYS = {
    space: "space", return: "Return", enter: "Return", tab: "Tab", escape: "Escape",
    esc: "Escape", left: "left", right: "right", up: "up", down: "down",
    comma: "comma", period: "period", slash: "slash", grave: "grave",
    minus: "minus", equal: "equal", print: "Print",
    backspace: "BackSpace", delete: "Delete", home: "Home", end: "End",
    pageup: "Prior", pagedown: "Next", prior: "Prior", next: "Next",
    page_up: "Prior", page_down: "Next",
    semicolon: "semicolon", apostrophe: "apostrophe", backslash: "backslash",
    bracketleft: "bracketleft", bracketright: "bracketright",
    number: "number"
}

// Keys that need no modifier: nobody types with them.
function standsAlone(key) {
    return key === "Print" || /^XF86/.test(key)
}

// Mouse buttons and the wheel, as text -> what Hyprland calls them (Linux
// button codes). With the wheel turned down Hyprland says mouse_down.
var MOUSE_KEYS = {
    "mouse-left": "mouse:272", "mouse-right": "mouse:273", "mouse-middle": "mouse:274",
    "mouse-back": "mouse:275", "mouse-forward": "mouse:276",
    "wheel-up": "mouse_up", "wheel-down": "mouse_down"
}

// "number" stands for the ten digit keys: one shortcut that makes ten binds
// (WindowShortcuts.js, `numbers`). 0 is the tenth.
var DIGITS = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]

function actionIds() {
    return ACTIONS.map(function (a) { return a.id })
}

function action(id) {
    for (var i = 0; i < ALL.length; ++i)
        if (ALL[i].id === id)
            return ALL[i]

    return SystemShortcuts.appAction(id)
}

// The keys a shortcut really takes: "SUPER+number" takes ten. Some keyboards and
// headsets send Pause where others send Play.
function eachSpec(spec) {
    if (/^(.*\+)?XF86AudioPlay$/.test(spec))
        return [spec, spec.replace(/Play$/, "Pause")]

    if (!/\+number$/.test(spec))
        return spec ? [spec] : []

    return DIGITS.map(function (d) { return spec.replace(/number$/, d) })
}

function keyOf(spec) {
    return String(spec).split("+").pop()
}

// Whether this action can have these keys: "" or why not.
function misfit(a, spec) {
    var key = keyOf(spec)
    var button = /^mouse-/.test(key)

    if (a.numbers && key !== "number")
        return "Hold SUPER, CTRL or ALT and press any number: it takes all ten."
    if (!a.numbers && key === "number")
        return "Only the actions with \"1 to 10\" take every number."
    if (a.mouse && !button)
        return "Hold SUPER, CTRL or ALT and press a mouse button in the field."
    if (!a.window && MOUSE_KEYS[key])
        return "Mouse buttons and the wheel only work for windows."

    return ""
}

// What a person presses for an action: any number stands for all ten.
function specFor(a, spec) {
    return a.numbers && DIGITS.indexOf(keyOf(spec)) >= 0 ? spec.replace(/.$/, "number") : spec
}

// Canonical form ("SUPER+SHIFT+space"), or "" when the text is not a valid
// shortcut. Modifiers are ordered SUPER, SHIFT, CTRL, ALT.
function normalizeSpec(text) {
    var parts = String(text || "").split("+").map(function (p) { return p.trim() })

    if (parts.some(function (p) { return p === "" }))
        return ""

    var keyPart = parts[parts.length - 1]
    var mods = parts.slice(0, -1).map(function (m) { return m.toUpperCase() })

    mods = mods.map(function (m) { return m === "WIN" || m === "META" || m === "MOD4" ? "SUPER" : m === "CONTROL" ? "CTRL" : m })

    for (var i = 0; i < mods.length; ++i)
        if (MODIFIERS.indexOf(mods[i]) < 0 || mods.indexOf(mods[i]) !== i)
            return ""

    var lower = keyPart.toLowerCase()
    var key

    if (/^[a-z]$/.test(lower))
        key = lower.toUpperCase()
    else if (/^[0-9]$/.test(lower))
        key = lower
    else if (/^f([1-9]|1[0-2])$/.test(lower))
        key = lower.toUpperCase()
    else if (Object.prototype.hasOwnProperty.call(NAMED_KEYS, lower))
        key = NAMED_KEYS[lower]
    else if (Object.prototype.hasOwnProperty.call(MOUSE_KEYS, lower))
        key = lower
    else if (/^XF86[A-Za-z0-9]+$/.test(keyPart))
        key = keyPart
    else
        return ""

    if (mods.length === 0 && !standsAlone(key))
        return ""

    mods.sort(function (a, b) { return MODIFIERS.indexOf(a) - MODIFIERS.indexOf(b) })

    return mods.concat([key]).join("+")
}

// {id: spec} from stored JSON; unknown actions and invalid shortcuts dropped.
function parseBindings(text) {
    var raw

    try {
        raw = JSON.parse(String(text || "{}"))
    } catch (e) {
        return {}
    }

    var out = {}

    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out

    actionsOf(raw).slice(0, ALL.length + MAX_APPS).forEach(function (a) {
        if (Object.prototype.hasOwnProperty.call(raw, a.id)) {
            var spec = normalizeSpec(raw[a.id])
            if (spec !== "" && misfit(a, spec) === "")
                out[a.id] = spec
        }
    })

    return out
}

function serialize(bindings) {
    var ordered = {}

    actionsOf(bindings).forEach(function (a) {
        if (bindings[a.id])
            ordered[a.id] = bindings[a.id]
    })

    return JSON.stringify(ordered)
}

// Which other action already uses this shortcut, or one of its ten ("" if none).
function conflictWith(bindings, id, spec) {
    var mine = eachSpec(spec)

    for (var other in bindings)
        if (other !== id && eachSpec(bindings[other]).some(function (s) { return mine.indexOf(s) >= 0 }))
            return other

    return ""
}

// The first of its keys that the person's own Hyprland config binds ("" if none).
function foreignWith(foreign, spec) {
    var mine = eachSpec(spec)

    for (var i = 0; i < mine.length; ++i)
        if (Object.prototype.hasOwnProperty.call(foreign || {}, mine[i]))
            return mine[i]

    return ""
}

// A shortcut must contain SUPER, CTRL or ALT. SHIFT alone (SHIFT+A) would take
// every capital letter away from all applications. Shortcuts that are already
// stored are not re-checked, so an old settings file stays valid.
function hasCommandModifier(spec) {
    var parts = String(spec).split("+")

    for (var i = 0; i < parts.length - 1; ++i)
        if (parts[i] === "SUPER" || parts[i] === "CTRL" || parts[i] === "ALT")
            return true

    return false
}

// Print and the media keys need none.
function usable(spec) {
    return hasCommandModifier(spec) || standsAlone(keyOf(spec))
}

// Returns { ok, text, error, conflict }; text is the new stored JSON.
//
// A shortcut that another DynoShell action already uses, or that the person's
// own Hyprland config binds (`options.foreign`, see foreignBinds), is not
// taken silently: the result has ok false and `conflict` says what holds it:
//   { kind: "action", spec, id: <other action id>, label }
//   { kind: "hyprland", spec, label: <description of the Hyprland bind or ""> }
// The caller asks the person and calls again with `options.replace` (the other
// action loses its shortcut) or `options.allowForeign` (the Hyprland bind is
// turned off while DynoShell runs).
function setBinding(text, id, input, options) {
    var opts = options || {}

    if (!action(id))
        return { ok: false, text: text, error: "Unknown action.", conflict: null }

    var bindings = parseBindings(text)
    var raw = String(input || "").trim()

    if (raw !== "" && !bindings[id] && SystemShortcuts.isApp(id) && Object.keys(bindings).filter(SystemShortcuts.isApp).length >= MAX_APPS)
        return { ok: false, text: text, error: MAX_APPS + " apps have a shortcut. Remove one first.", conflict: null }

    if (raw === "") {
        delete bindings[id]
        return { ok: true, text: serialize(bindings), error: "", conflict: null }
    }

    var spec = specFor(action(id), normalizeSpec(raw))

    if (spec === "")
        return { ok: false, text: text, error: "Use modifiers and a key, e.g. SUPER+SHIFT+space.", conflict: null }

    if (misfit(action(id), spec) !== "")
        return { ok: false, text: text, error: misfit(action(id), spec), conflict: null }

    if (!usable(spec))
        return { ok: false, text: text, error: "Add SUPER, CTRL or ALT: a shortcut with only SHIFT would block typing capital letters.", conflict: null }

    var clash = conflictWith(bindings, id, spec)

    if (clash !== "" && opts.replace !== true)
        return {
            ok: false,
            text: text,
            error: spec + " is already used by " + action(clash).label + ".",
            conflict: { kind: "action", spec: spec, id: clash, label: action(clash).label }
        }

    // A key this action already has is not a new clash with Hyprland.
    var foreign = opts.foreign || {}
    var theirs = foreignWith(foreign, spec)

    if (bindings[id] !== spec
        && theirs !== ""
        && clash === ""
        && opts.allowForeign !== true) {
        var owner = String(foreign[theirs] || "")

        return {
            ok: false,
            text: text,
            error: theirs + " is used by your Hyprland config" + (owner !== "" ? " (" + owner + ")" : "") + ".",
            conflict: { kind: "hyprland", spec: spec, label: owner }
        }
    }

    // A shortcut with ten keys can take keys from more than one action.
    for (; clash !== ""; clash = conflictWith(bindings, id, spec))
        delete bindings[clash]

    bindings[id] = spec

    return { ok: true, text: serialize(bindings), error: "", conflict: null }
}

// The question Settings asks when a shortcut is taken (conflict from setBinding).
// `ownConfig`: DynoShell is the Hyprland config, so the shortcut stands in custom.lua.
function conflictQuestion(conflict, id, ownConfig) {
    var me = action(id)

    if (!conflict || !me)
        return ""

    if (conflict.kind === "action")
        return conflict.spec + " is already used by " + conflict.label + ". Move it to "
            + me.label + "? " + conflict.label + " will then have no shortcut."

    if (ownConfig)
        return conflict.spec + " is used by your custom.lua"
            + (conflict.label ? " (" + conflict.label + ")" : "")
            + ". Use it for " + me.label
            + " anyway? Take the line out of custom.lua too, or it wins again at the next login."

    return conflict.spec + " is used by your Hyprland config"
        + (conflict.label ? " (" + conflict.label + ")" : "")
        + ". Use it for " + me.label
        + " anyway? Your Hyprland shortcut stops working while DynoShell uses these keys."
}

// "Use suggested": sets the suggested shortcut of every action that has one and
// leaves every other action as it was (it used to replace everything, which
// silently deleted shortcuts the user had set for actions without a suggestion).
// A suggestion whose keys another kept action already uses, or that the
// person's own Hyprland config binds (`foreign`, see foreignBinds), is skipped.
// `options.windows`: the shortcuts for windows instead of the shell's own; there
// a shortcut the person chose stays.
// Returns { text, added, skipped: [action labels], why: { action id: reason } }.
function applySuggested(text, foreign, options) {
    var windows = options !== undefined && options.windows === true
    var actions = windows ? WindowShortcuts.ACTIONS : SHELL
    var current = parseBindings(text)
    var result = {}
    var skipped = []
    var why = {}
    var added = 0

    function offered(a) {
        return a.suggested !== "" && actions.indexOf(a) >= 0 && (!windows || !current[a.id])
    }

    actionsOf(current).forEach(function (a) {
        if (!offered(a) && current[a.id])
            result[a.id] = current[a.id]
    })

    ALL.forEach(function (a) {
        if (!offered(a))
            return

        var theirs = current[a.id] !== a.suggested ? foreignWith(foreign, a.suggested) : ""
        var clash = conflictWith(result, a.id, a.suggested)

        if (theirs !== "" || clash !== "") {
            skipped.push(a.label)
            why[a.id] = theirs !== ""
                ? theirs + " is used by your Hyprland config" + (foreign[theirs] ? " (" + foreign[theirs] + ")" : "")
                : a.suggested + " is used by " + action(clash).label

            if (current[a.id] && conflictWith(result, a.id, current[a.id]) === "")
                result[a.id] = current[a.id]

            return
        }

        if (current[a.id] !== a.suggested)
            added++

        result[a.id] = a.suggested
    })

    return { text: serialize(result), added: added, skipped: skipped, why: why }
}

// Takes the shortcuts of the shell, or of the windows, away.
function cleared(text, windows) {
    var bindings = parseBindings(text)
    var gone = windows ? WindowShortcuts.ACTIONS : actionsOf(bindings).filter(function (a) { return !a.window })

    gone.forEach(function (a) { delete bindings[a.id] })

    return serialize(bindings)
}

function suggested() {
    var out = {}

    SHELL.forEach(function (a) { if (a.suggested) out[a.id] = a.suggested })

    return serialize(out)
}

// =================================
// SHELL COMMAND (which Quickshell instance receives the IPC call)
// =================================

// `qs` selector for THIS shell: an installed config (<config>/quickshell/<name>)
// is addressed by name, anything else by path, so a shortcut never reaches a
// different Quickshell config that happens to be called "default".
function ipcPrefix(shellQmlPath, configHome) {
    var dir = String(shellQmlPath || "").replace(/\/shell\.qml$/, "").replace(/\/+$/, "")
    var home = String(configHome || "").replace(/\/+$/, "")
    var slash = dir.lastIndexOf("/")

    if (home !== "" && slash > 0 && dir.slice(0, slash) === home + "/quickshell")
        return ["qs", "-c", dir.slice(slash + 1)]

    return ["qs", "-p", dir]
}

// `prefix` is the qs selector alone, or { qs: selector, terminal: the terminal
// chosen in Settings }.
function selectorOf(prefix) {
    return Array.isArray(prefix) ? prefix : prefix && prefix.qs ? prefix.qs : ["qs"]
}

// Full command line, quoted for the shell that Hyprland's exec_cmd uses.
function ipcCommandLine(id, prefix) {
    var a = action(id)

    if (!a || !a.ipc)
        return ""

    return selectorOf(prefix).concat(["ipc", "call"], a.ipc).map(Quote.shell).join(" ")
}

// =================================
// HYPRLAND (Lua config, 0.55+)
// =================================

// Hyprland 0.55 has the two names of the wheel the other way round (0.55 also is
// the last one without motion blur).
function wheelLua(up) {
    return "(hl.get_config(\"decoration.motion_blur.enabled\") == nil and \"" + MOUSE_KEYS[up ? "wheel-down" : "wheel-up"]
        + "\" or \"" + MOUSE_KEYS[up ? "wheel-up" : "wheel-down"] + "\")"
}

// The names a key can have in a bind, as Lua; the first is the one DynoShell
// uses. A digit is bound by its place on the keyboard: where digits need Shift
// (AZERTY, Czech) no key is called "1".
function keyNamesLua(key) {
    var digit = DIGITS.indexOf(key)

    if (digit >= 0)
        return [Quote.lua("code:" + (10 + digit)), Quote.lua(key)]
    if (key === "wheel-up" || key === "wheel-down")
        return [wheelLua(key === "wheel-up")]
    if (key === "Prior" || key === "Next")
        return [Quote.lua(key), Quote.lua(key === "Prior" ? "Page_Up" : "Page_Down")]

    return [Quote.lua(MOUSE_KEYS[key] || key)]
}

// "SUPER+SHIFT+space" -> "SUPER + SHIFT + space", as Lua.
function luaKeys(spec) {
    var mods = spec.split("+").slice(0, -1).map(function (m) { return m + " + " }).join("")
    var name = keyNamesLua(keyOf(spec))[0]

    return name.charAt(0) === "\"" ? Quote.lua(mods + JSON.parse(name)) : Quote.lua(mods) + " .. " + name
}

// Every bind DynoShell makes carries this description, so the shell can tell
// its own binds from the person's in `hyprctl binds` (Hyprland only keeps
// an opaque reference to a Lua dispatcher, so the command cannot be read back).
var DESCRIPTION_PREFIX = "DynoShell: "

// One line for each key it takes (ten for "SUPER+number").
function bindLua(id, spec, prefix) {
    var a = action(id)
    var command = a && a.system ? SystemShortcuts.commandLine(a, prefix && prefix.terminal, ipcCommandLine(id, prefix)) : ipcCommandLine(id, prefix)

    if (!a || (command === "" && !a.window))
        return ""

    return eachSpec(spec).map(function (keys, i) {
        var does = command !== "" ? "hl.dsp.exec_cmd(" + Quote.lua(command) + ")" : WindowShortcuts.dispatcherLua(a, i + 1)
        var name = a.numbers ? a.label.replace("1 to 10", String(i + 1)) : a.label

        return "hl.bind(" + luaKeys(keys) + ", " + does
            + ", { description = " + Quote.lua(DESCRIPTION_PREFIX + name) + (a.window ? WindowShortcuts.flagsLua(a) : a.system ? SystemShortcuts.flagsLua(a) : "") + " })"
    }).join("\n")
}

// hl.unbind finds a bind by the text it was made with. hyprland.lua may say
// "SHIFT + SUPER + Q" or "WIN + Q", so every order and every name is unbound:
// free({ names of the key }, { modifiers }). A key that the person's custom.lua
// has taken over (config/hyprland.lua) stays theirs.
var FREE_LUA = "local free = function(keys, mods) local theirs = DYNOSHELL_YIELDED or {} "
    + "local names = { SUPER = { \"SUPER\", \"WIN\", \"LOGO\", \"MOD4\", \"META\" }, SHIFT = { \"SHIFT\" }, CTRL = { \"CTRL\", \"CONTROL\" }, ALT = { \"ALT\", \"MOD1\" } } "
    + "local function go(text, left) if #left == 0 then for _, key in ipairs(keys) do if not theirs[((text .. key):gsub(\"%s\", \"\"):upper())] then hl.unbind(text .. key) end end return end "
    + "for i = 1, #left do local rest = {} for j = 1, #left do if j ~= i then rest[#rest + 1] = left[j] end end "
    + "for _, name in ipairs(names[left[i]]) do go(text .. name .. \" + \", rest) end end end go(\"\", mods) end"

function unbindLua(spec) {
    return eachSpec(spec).map(function (keys) {
        return "free({ " + keyNamesLua(keyOf(keys)).join(", ") + " }, { " + keys.split("+").slice(0, -1).map(Quote.lua).join(", ") + " })"
    }).join("\n")
}

// "Use it anyway" on such a key.
var TAKE_BACK_LUA = "DYNOSHELL_YIELDED = nil"

// Many binds in one go: one that Hyprland refuses (a key it does not know) does
// not keep the later ones from being made. BAD_LUA then says which one it was.
var TRY_LUA = "local bad = {} local hl = setmetatable({ bind = function(...) "
    + "local ok, why = pcall(hl.bind, ...) if not ok then bad[#bad + 1] = tostring((...)) .. \": \" .. tostring(why) end end }, { __index = hl })"
var BAD_LUA = "if #bad > 0 then error(table.concat(bad, \"; \"), 0) end"

// Content of keybinds.lua, loaded from hyprland.lua.
var MARK = "DYNOSHELL_KEYS"

function confText(bindings, prefix) {
    var lines = [
        "-- Generated by DynoShell (Settings > Keyboard). Do not edit by hand.",
        "-- Load it from hyprland.lua:  dofile(\"<this file>\")",
        TRY_LUA
    ]

    actionsOf(bindings).forEach(function (a) {
        if (bindings[a.id])
            lines.push(bindLua(a.id, bindings[a.id], prefix))
    })

    // For config/hyprland.lua, which has a few of its own until this file is
    // there, and for checked().
    lines.push(HyprEval.markLine(MARK, lines.join("\n")))
    // Only config/hyprland.lua goes on after an error in one of its files.
    lines.push("if DYNOSHELL_CONFIG then " + BAD_LUA + " end")

    return lines.join("\n") + "\n"
}

// hyprctl calls that bring a running Hyprland from `previous` to `next`.
// `hyprctl eval` runs Lua; `hyprctl keyword` does not work with a Lua config.
function evalCommand(lua) {
    return HyprEval.command(/^free\(/m.test(lua) ? FREE_LUA + "\n" + lua : lua)
}

// All unbinds come first: hl.unbind removes every earlier bind of that key,
// so with shortcuts swapped between actions an unbind after a bind would
// remove the bind just made. The NEW key is unbound too before it is bound:
// the shell can learn its shortcuts after Hyprland already loaded them from
// keybinds.lua, and a second bind of the same key would fire the action twice
// (a toggle then opens and closes at once). Each key is unbound once.
function liveCommands(previous, next, prefix) {
    var unbinds = []
    var binds = []
    var unbound = {}

    function unbind(spec) {
        if (spec === "" || unbound[spec])
            return

        unbound[spec] = true
        unbinds.push(evalCommand(unbindLua(spec)))
    }

    actionsOf(Object.assign({}, previous, next)).forEach(function (a) {
        var before = previous[a.id] || ""
        var after = next[a.id] || ""

        if (before === after)
            return

        unbind(before)
        unbind(after)

        if (after !== "")
            binds.push(evalCommand(bindLua(a.id, after, prefix)))
    })

    return unbinds.concat(binds)
}

// Everything at once (shell start, after a Hyprland reload): each shortcut is
// unbound before it is bound, so a bind that is already there is not doubled.
function startupCommands(bindings, prefix) {
    var commands = []

    actionsOf(bindings).forEach(function (a) {
        if (!bindings[a.id])
            return

        commands.push(evalCommand(unbindLua(bindings[a.id])))
        commands.push(evalCommand(bindLua(a.id, bindings[a.id], prefix)))
    })

    return commands
}

// A full re-apply when the state of Hyprland is unknown (after a failed call or
// a reload): `touched` is every shortcut this shell has bound in this session.
// Those that are no longer wanted are unbound first, then everything wanted is
// unbound and bound again.
function resyncCommands(touched, bindings, prefix) {
    var wanted = {}
    var commands = []

    actionsOf(bindings).forEach(function (a) {
        if (bindings[a.id])
            wanted[bindings[a.id]] = true
    })

    Object.keys(touched || {}).sort().forEach(function (spec) {
        if (!wanted[spec])
            commands.push(evalCommand(unbindLua(spec)))
    })

    return commands.concat(startupCommands(bindings, prefix))
}

// The same calls for a start or a reload: they do nothing when Hyprland has
// loaded `text` (confText) itself.
function checked(commands, text) {
    var found = new RegExp("^" + MARK + " = \"(\\w+)\"$", "m").exec(text)

    return commands.map(function (c) { return HyprEval.command(HyprEval.unlessLoaded(MARK, found[1], c[2])) })
}

// Many shortcuts at once (a start or a reload) go in a few calls instead of one
// each: 60 processes take seconds, and
// Hyprland stops one eval that runs longer than a quarter of a second. A
// single change stays a call of its own.
var LINES_PER_CALL = 60

function packed(commands) {
    if (commands.length <= 12)
        return commands

    var out = []
    var lines = []

    function flush() {
        if (lines.length > 0)
            out.push(evalCommand([TRY_LUA].concat(lines, [BAD_LUA]).join("\n")))
        lines = []
    }

    commands.forEach(function (c) {
        var more = c[2].split("\n").filter(function (line) { return line.trim() !== FREE_LUA })
        if (lines.length + more.length >= LINES_PER_CALL - 2)   // FREE_LUA, TRY_LUA and BAD_LUA
            flush()
        lines = lines.concat(more)
    })
    flush()

    return out
}

// Every shortcut in `bindings`, as a { spec: true } set.
function specSet(bindings) {
    var out = {}

    actionsOf(bindings).forEach(function (a) {
        if (bindings[a.id])
            out[bindings[a.id]] = true
    })

    return out
}

// Hyprland answered and said no to this bind; the next one may be fine. Without
// a Lua config, without an answer, or when not even an unbind works, nothing
// will be.
function onlyThisRefused(command, exitCode, output) {
    var text = String(output || "").trim()

    return exitCode === 0 && text !== "" && !/only supported with the lua/i.test(text) && /^\s*hl\.bind\(/m.test(command[2] || "")
}

// hyprctl prints "ok" on success. A failed eval can still exit 0, so the
// output decides.
function evalSucceeded(exitCode, output) {
    return exitCode === 0 && /^\s*ok\s*$/i.test(String(output || ""))
}

// =================================
// SHORTCUT CAPTURE (Hyprland shortcuts paused while a field listens)
// =================================

// While a shortcut field listens, Hyprland is put into this submap. It has
// only one bind (Escape leaves it), so no Hyprland shortcut fires and every
// other key reaches the Settings window: SUPER+Q no longer closes the window,
// SUPER+L no longer locks the screen while the person presses it.
var CAPTURE_SUBMAP = "dynoshell-capture"

// Hyprland leaves the submap on its own after this long, even if the shell
// stopped without leaving it.
var CAPTURE_SAFETY_MS = 30000

// Lua for `hyprctl eval` that enters the capture submap. `define` adds the
// submap (needed once per Hyprland config load: entering a submap without any
// bind fails). A token in a Lua global lets the safety timer leave the submap
// only when no later capture started and none was ended.
function captureBeginLua(define) {
    var parts = ["DYNOSHELL_CAPTURE = (DYNOSHELL_CAPTURE or 0) + 1", "local token = DYNOSHELL_CAPTURE"]

    if (define)
        parts.push(
            "hl.define_submap(" + Quote.lua(CAPTURE_SUBMAP) + ", function() "
            + "hl.bind(\"Escape\", hl.dsp.submap(\"reset\"), { description = "
            + Quote.lua(DESCRIPTION_PREFIX + "leave shortcut capture") + " }) end)"
        )

    parts.push("hl.dispatch(hl.dsp.submap(" + Quote.lua(CAPTURE_SUBMAP) + "))")
    parts.push(
        "if hl.timer then hl.timer(function() if DYNOSHELL_CAPTURE == token then "
        + "hl.dispatch(hl.dsp.submap(\"reset\")) end end, { timeout = "
        + CAPTURE_SAFETY_MS + ", type = \"oneshot\" }) end"
    )

    return parts.join("\n")
}

// Leaves the capture submap (and disarms the safety timer of the last begin).
function captureEndLua() {
    return ["DYNOSHELL_CAPTURE = (DYNOSHELL_CAPTURE or 0) + 1", "hl.dispatch(hl.dsp.submap(\"reset\"))"].join("\n")
}

// Hyprland modifier mask bits (src/input/Keys.hpp, HL_MODIFIER_*).
var HYPR_MODS = { SHIFT: 1, CTRL: 4, ALT: 8, SUPER: 64 }

// Modifier bits a shortcut cannot hold (Caps Lock, Num Lock, Mod3, Mod5).
var HYPR_OTHER_MODS = 2 | 16 | 32 | 128

// "SUPER+SHIFT+Q" from a modmask and key text, or "" when the bind cannot be
// written as a shortcut (no key text, other modifiers, the keycode of a key
// that is no digit).
function specFromHypr(modmask, key, keycode) {
    var mask = Number(modmask) || 0

    if ((mask & HYPR_OTHER_MODS) !== 0)
        return ""

    var mods = []

    MODIFIERS.forEach(function (m) {
        if (mask & HYPR_MODS[m])
            mods.push(m)
    })

    var keyText = String(key || "").trim()

    if (keyText === "" && keycode >= 10 && keycode <= 19)
        keyText = DIGITS[keycode - 10]

    for (var name in MOUSE_KEYS)
        if (MOUSE_KEYS[name] === keyText)
            keyText = name

    if (keyText === "" || keyText.indexOf("+") >= 0)
        return ""

    return normalizeSpec(mods.concat([keyText]).join("+"))
}

// Reads Hyprland's binds twice in one call: as JSON, then as text.
var BINDS_COMMAND = ["hyprctl", "--batch", "j/binds;binds"]

// The list of binds in the answer to BINDS_COMMAND (or to `hyprctl -j binds`).
// The JSON of Hyprland 0.55 and 0.56 has neither the key nor the code of a bind
// on "code:11"; the text, in the same order, does have it.
function readBinds(output) {
    var text = String(output || "")
    // No string in the JSON holds a real line break, so this is its end.
    var end = text.indexOf("\n}]")
    var list

    try {
        list = JSON.parse(end < 0 ? text : text.slice(0, end + 3))
    } catch (e) {
        return []
    }

    if (!Array.isArray(list))
        return []

    var entry = /^bind\w*\n(?:\tflags: .*\n)?\tmodmask: \d+\n\tsubmap: .*\n\tkey: (.*)\n\tkeycode: /gm
    var written = end < 0 ? "" : text.slice(end + 3)
    var keys = []
    var found

    while ((found = entry.exec(written)) !== null)
        keys.push(found[1])

    if (keys.length !== list.length)
        return list

    return list.map(function (b, i) {
        var code = b && !b.key && !b.keycode ? /code:(\d+)\s*$/i.exec(keys[i]) : null

        return code ? Object.assign({}, b, { keycode: Number(code[1]) }) : b
    })
}

// The person's own Hyprland shortcuts, from the answer to BINDS_COMMAND, as
// { spec: label }. Left out: DynoShell's binds (by description, and any key
// DynoShell binds itself: it unbinds that key anyway) and catch-all binds.
// A bind of a submap counts too: hl.unbind takes the key out of every submap.
// The label is the bind's description, or its dispatcher when Hyprland can
// name it, or "".
function foreignBinds(output, ownBindings) {
    var out = {}
    var own = {}

    Object.keys(specSet(ownBindings || {})).forEach(function (s) {
        eachSpec(s).forEach(function (one) { own[one] = true })
    })

    readBinds(output).forEach(function (b) {
        if (!b || typeof b !== "object" || b.catch_all === true)
            return

        var submap = String(b.submap || "")

        if (submap === CAPTURE_SUBMAP)
            return

        var description = String(b.description || "")

        if (description.indexOf(DESCRIPTION_PREFIX.trim()) === 0)
            return

        var spec = specFromHypr(b.modmask, b.key, Number(b.keycode) || 0)

        // Hyprland 0.55 (it does not know allow_input_capture) turns the wheel's names around.
        if (b.allow_input_capture === undefined && /wheel-/.test(spec))
            spec = /wheel-up$/.test(spec) ? spec.replace(/up$/, "down") : spec.replace(/down$/, "up")

        if (spec === "" || own[spec] || Object.prototype.hasOwnProperty.call(out, spec))
            return

        var dispatcher = String(b.dispatcher || "")
        var label = description

        // With a Lua config: "HL.Dispatcher(close)" and a number, or
        // "function: 0x...", or (0.55, 0.56) only "__lua" and a number.
        var named = /^HL\.Dispatcher\((.+)\)$/.exec(dispatcher)

        if (label === "" && named)
            label = named[1].replace(/_/g, " ")
        else if (label === "" && dispatcher !== "" && !/^(function\b|__lua$)/.test(dispatcher))
            label = dispatcher + (b.arg ? " " + String(b.arg) : "")

        // Hyprland writes this true or false as text.
        if (submap !== "" && String(b.submap_universal) !== "true")
            label = (label !== "" ? label + ", " : "") + "in the submap " + submap

        out[spec] = label.length > 60 ? label.slice(0, 57) + "..." : label
    })

    return out
}

// Keyboard layouts: the layout list as a Lua snippet and as a config file.
// `variants` (optional) is kb_variant ("" clears every variant, so a variant
// removed in Settings does not stay behind).
function layoutLua(layouts, variants) {
    var variantPart = variants === undefined ? "" : ", kb_variant = " + Quote.lua(variants)
    return "hl.config({ input = { kb_layout = " + Quote.lua(layouts) + variantPart + " } })"
}

function layoutFileText(layouts, variants) {
    return [
        "-- Generated by DynoShell (keyboard layout picker). Do not edit by hand.",
        "-- Load it from hyprland.lua:  dofile(\"<this file>\")",
        layoutLua(layouts, variants)
    ].join("\n") + "\n"
}

// Qt key codes -> shortcut text, for the "press a shortcut" field.
var QT_MODS = { SHIFT: 0x02000000, CTRL: 0x04000000, ALT: 0x08000000, META: 0x10000000 }

var QT_NAMED = {
    0x20: "space", 0x01000004: "Return", 0x01000005: "Return", 0x01000001: "Tab", 0x01000002: "Tab",
    0x01000012: "left", 0x01000013: "up", 0x01000014: "right", 0x01000015: "down",
    0x2c: "comma", 0x2e: "period", 0x2f: "slash", 0x60: "grave", 0x2d: "minus",
    0x3b: "semicolon", 0x27: "apostrophe", 0x5c: "backslash", 0x5b: "bracketleft", 0x5d: "bracketright",
    0x3d: "equal", 0x01000009: "Print", 0x01000000: "Escape", 0x01000003: "BackSpace",
    0x01000007: "Delete", 0x01000010: "Home", 0x01000011: "End",
    0x01000016: "Prior", 0x01000017: "Next",
    // Media keys, and others that open something.
    0x01000070: "XF86AudioLowerVolume", 0x01000071: "XF86AudioMute", 0x01000072: "XF86AudioRaiseVolume",
    0x01000080: "XF86AudioPlay", 0x01000081: "XF86AudioStop", 0x01000082: "XF86AudioPrev", 0x01000083: "XF86AudioNext",
    0x01000085: "XF86AudioPlay", 0x01000086: "XF86AudioPlay", 0x01000113: "XF86AudioMicMute",
    0x010000b2: "XF86MonBrightnessUp", 0x010000b3: "XF86MonBrightnessDown",
    0x010000cb: "XF86Calculator", 0x01000090: "XF86HomePage", 0x01000092: "XF86Search", 0x010000a0: "XF86Mail", 0x010000d5: "XF86Explorer"
}

// With SHIFT held Qt reports the symbol (SHIFT+1 arrives as "!"), but Hyprland
// binds the key itself (SHIFT, 1). These are the US-layout pairs; the shortcut
// can always be typed instead on another layout.
var QT_SHIFTED = {
    0x21: "1", 0x40: "2", 0x23: "3", 0x24: "4", 0x25: "5", 0x5e: "6", 0x26: "7", 0x2a: "8", 0x28: "9", 0x29: "0",
    0x7e: "grave", 0x5f: "minus", 0x2b: "equal", 0x3c: "comma", 0x3e: "period", 0x3f: "slash",
    0x3a: "semicolon", 0x22: "apostrophe", 0x7c: "backslash", 0x7b: "bracketleft", 0x7d: "bracketright"
}

// Returns "" for a lone modifier or an unsupported key. `scan` (optional) is
// the key's place on the keyboard: 10 to 19 are the digits in every layout, also
// where they need Shift or give another symbol with it.
function specFromQtKey(key, modifiers, scan) {
    var name = ""

    if (scan >= 10 && scan <= 19 && !(key >= 0x41 && key <= 0x5a))
        name = DIGITS[scan - 10]
    else if (key >= 0x41 && key <= 0x5a)
        name = String.fromCharCode(key)
    else if (key >= 0x30 && key <= 0x39)
        name = String.fromCharCode(key)
    else if (key >= 0x01000030 && key <= 0x0100003b)
        name = "F" + (key - 0x01000030 + 1)
    else if (Object.prototype.hasOwnProperty.call(QT_NAMED, key))
        name = QT_NAMED[key]
    else if ((modifiers & QT_MODS.SHIFT) && Object.prototype.hasOwnProperty.call(QT_SHIFTED, key))
        name = QT_SHIFTED[key]

    return name === "" ? "" : specWithMods(name, modifiers)
}

// The same for a mouse button (Qt.LeftButton ...) or a turn of the wheel (up > 0).
function specFromQtButton(button, modifiers) {
    var name = { 1: "mouse-left", 2: "mouse-right", 4: "mouse-middle", 8: "mouse-back", 16: "mouse-forward" }[button]

    return name === undefined ? "" : specWithMods(name, modifiers)
}

function specFromQtWheel(up, modifiers) {
    return up === 0 ? "" : specWithMods(up > 0 ? "wheel-up" : "wheel-down", modifiers)
}

function specWithMods(name, modifiers) {
    var mods = []

    if (modifiers & QT_MODS.META) mods.push("SUPER")
    if (modifiers & QT_MODS.SHIFT) mods.push("SHIFT")
    if (modifiers & QT_MODS.CTRL) mods.push("CTRL")
    if (modifiers & QT_MODS.ALT) mods.push("ALT")

    return normalizeSpec(mods.concat([name]).join("+"))
}

// ---------------------------------------------------------------------------
// Shortcut cheat sheet (Settings > Keyboard > Shortcuts, R53)

// Every shortcut in one list: DynoShell's own (`bindings`, { actionId: spec })
// and the person's own Hyprland ones (`foreign`, { spec: label }), as
// [{ spec, mods: ["SUPER", ...], key, label, source: "dynoshell" | "hyprland" }],
// sorted by modifiers, then key. A spec DynoShell binds is listed once, as DynoShell's.
function cheatSheet(bindings, foreign) {
    var out = []
    var seen = {}
    var own = bindings || {}
    var theirs = foreign || {}
    var taken = {}

    actionsOf(own).forEach(function (a) {
        var spec = normalizeSpec(own[a.id] || "")
        if (spec === "" || seen[spec])
            return
        seen[spec] = true
        eachSpec(spec).forEach(function (one) { taken[one] = true })
        out.push(cheatEntry(spec, a.label, "dynoshell"))
    })

    Object.keys(theirs).forEach(function (raw) {
        var spec = normalizeSpec(raw)
        if (spec === "" || seen[spec] || taken[spec])
            return
        seen[spec] = true
        out.push(cheatEntry(spec, String(theirs[raw] || "") || "Hyprland shortcut", "hyprland"))
    })

    out.sort(function (a, b) {
        var ma = a.mods.join("+")
        var mb = b.mods.join("+")
        if (a.mods.length !== b.mods.length)
            return a.mods.length - b.mods.length
        if (ma !== mb)
            return ma < mb ? -1 : 1
        return a.key.toLowerCase() < b.key.toLowerCase() ? -1 : a.key.toLowerCase() > b.key.toLowerCase() ? 1 : 0
    })

    return out
}

function cheatEntry(spec, label, source) {
    var parts = spec.split("+")
    var key = parts[parts.length - 1]
    return { spec: spec, mods: parts.slice(0, -1), key: KEY_WORDS[key] || key, label: label, source: source }
}

// Keys whose name in a shortcut says little on a sheet.
var KEY_WORDS = {
    number: "1 to 0", "mouse-left": "Left button", "mouse-right": "Right button", "mouse-middle": "Middle button",
    "mouse-back": "Back button", "mouse-forward": "Forward button", "wheel-up": "Wheel up", "wheel-down": "Wheel down",
    XF86AudioRaiseVolume: "Volume up", XF86AudioLowerVolume: "Volume down", XF86AudioMute: "Mute", XF86AudioMicMute: "Microphone mute",
    XF86MonBrightnessUp: "Brightness up", XF86MonBrightnessDown: "Brightness down", XF86AudioPlay: "Play", XF86AudioPause: "Pause", XF86AudioStop: "Stop",
    XF86AudioNext: "Next track", XF86AudioPrev: "Previous track", XF86Calculator: "Calculator", XF86HomePage: "Home page", XF86Search: "Search",
    XF86Mail: "Mail", XF86Explorer: "File manager"
}

// A shortcut as Settings shows it: "XF86AudioMute" says little.
function shownSpec(spec) {
    var key = keyOf(spec)

    return /^XF86/.test(key) ? spec.replace(/[^+]+$/, KEY_WORDS[key] || key.slice(4)) + " key" : spec
}

// The entries that use every modifier held now (an empty list holds none: all).
function cheatFilter(list, held) {
    var want = Array.isArray(held) ? held : []
    if (want.length === 0)
        return list
    return list.filter(function (e) {
        return want.every(function (m) { return e.mods.indexOf(m) >= 0 })
    })
}

// Qt modifier flags -> ["SUPER", "SHIFT", "CTRL", "ALT"] (in that order).
function modsFromQt(modifiers) {
    var m = Number(modifiers) || 0
    var out = []
    if (m & 0x10000000) out.push("SUPER")
    if (m & 0x02000000) out.push("SHIFT")
    if (m & 0x04000000) out.push("CTRL")
    if (m & 0x08000000) out.push("ALT")
    return out
}
