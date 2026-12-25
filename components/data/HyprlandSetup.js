.pragma library
.import "Displays.js" as Displays
.import "InputSettings.js" as InputSettings
.import "Keybindings.js" as Keybindings
.import "OldHyprConfig.js" as OldHyprConfig
.import "SystemShortcuts.js" as SystemShortcuts
.import "Quote.js" as Quote

// DynoShell as the Hyprland config (1.4.0, Settings > Hyprland). Pure and
// unit-tested: what scripts/hyprland-config.sh answers, what is taken over from
// the config from before, the environment variables and the apps that start with
// Hyprland, and the Lua files for both (loaded by config/hyprland.lua).

// The script goes back by itself, in case DynoShell is what does not work. It
// counts from the change; the question comes later on a slow computer.
var ANSWER_SECONDS = 20
var GUARD_SECONDS = ANSWER_SECONDS + 25

// =================================
// THE SCRIPT'S STATUS
// =================================

// `scripts/hyprland-config.sh status`, as { own, wanted, ..., provider, main }.
// `known` is false until it has answered.
function parseStatus(text) {
    var out = { known: false, main: "", own: false, wanted: false, waiting: false, request: false, "import": false, loaded: false,
        nvidia: false, backup: "", provider: "none", explicit: "", now: "none", custom: "", admin: "", script: "" }

    String(text || "").split("\n").forEach(function (line) {
        var at = line.indexOf("=")
        var key = line.slice(0, at)

        if (at < 1 || !Object.prototype.hasOwnProperty.call(out, key) || key === "known")
            return

        var value = line.slice(at + 1)
        out[key] = typeof out[key] === "boolean" ? value === "yes" : value
        out.known = true
    })

    return out
}

// What Settings says about it:
//   "own"       Hyprland loads DynoShell's config
//   "next"      it will, after the next login (a hyprland.conf runs until then)
//   "replaced"  another config took its place
//   "explicit"  Hyprland was started with its own config file
//   "other"     the person's own config
//   "none"      there is none
function stateOf(status) {
    if (status.own)
        return status.provider === "conf" ? "next" : "own"
    if (status.wanted)
        return "replaced"
    if (status.explicit !== "")
        return "explicit"

    return status.now === "none" ? "none" : "other"
}

// =================================
// ENVIRONMENT VARIABLES
// =================================

var MAX_VARIABLES = 100

function parseList(text) {
    var raw

    try {
        raw = JSON.parse(String(text || "[]"))
    } catch (e) {
        return []
    }

    return Array.isArray(raw) ? raw : []
}

function validName(name) {
    return /^[A-Za-z_][A-Za-z0-9_]{0,99}$/.test(String(name))
}

function validValue(value) {
    return String(value).length <= 2000 && !/[\x00-\x1f\x7f]/.test(String(value))
}

// [{ name, value, off?, dbus? }], a name once (the last counts). `dbus`: also
// for apps that systemd or D-Bus starts.
function parseEnvironment(text) {
    return cleanEnvironment(parseList(text))
}

function cleanEnvironment(list) {
    var out = []

    list.forEach(function (e) {
        if (!e || typeof e !== "object" || typeof e.value !== "string" || !validName(e.name) || !validValue(e.value))
            return

        var entry = { name: String(e.name), value: e.value }
        if (e.off === true) entry.off = true
        if (e.dbus === true) entry.dbus = true

        out = out.filter(function (o) { return o.name !== entry.name })
        out.push(entry)
    })

    return out.slice(0, MAX_VARIABLES)
}

// Sets one variable in place, or adds it. `was` is its name before (renamed).
function withVariable(list, entry, was) {
    var key = was || entry.name
    var known = list.some(function (e) { return e.name === key })
    var next = known ? list.map(function (e) { return e.name === key ? entry : e }) : list.concat([entry])

    return cleanEnvironment(next.filter(function (e) { return e === entry || e.name !== entry.name }))
}

function withoutVariable(list, name) {
    return list.filter(function (e) { return e.name !== name })
}

// "" or why a variable cannot be stored.
function variableProblem(name, value, list, was) {
    if (!validName(name))
        return "A name has letters, digits and _, and does not start with a digit."
    if (!validValue(value))
        return "The value is too long, or has a character that cannot be used."
    if (name !== was && list.some(function (e) { return e.name === name }))
        return name + " is in the list already."

    return ""
}

// $NAME and ${NAME} in a value become that variable. Hyprland reads the file
// again whenever its config reloads, so a value that holds itself (a longer
// PATH) is put together once.
var SET_LUA = [
    "local function set(name, value, everywhere)",
    "    local before = os.getenv(name) or \"\"",
    "    local own = false",
    "    value = value:gsub(\"%$({?)([%a_][%w_]*)(}?)\", function(open, other, close)",
    "        if open ~= \"\" and close == \"\" then return nil end",
    "        local rest = open == \"\" and close or \"\"",
    "        if other ~= name then return (os.getenv(other) or \"\") .. rest end",
    "        if own then return rest end",
    "        own = true",
    "        return \"\\0\" .. rest",
    "    end)",
    "    local at = value:find(\"\\0\", 1, true)",
    "    if at then",
    "        local head, tail = value:sub(1, at - 1), value:sub(at + 1)",
    "        local there = before:sub(1, #head) == head and (tail == \"\" or before:sub(-#tail) == tail)",
    "        value = there and before or head .. before .. tail",
    "    end",
    "    if everywhere then hl.env(name, value, true) else hl.env(name, value) end",
    "end"
]

function environmentLua(list) {
    var on = list.filter(function (e) { return !e.off })
    var lines = ["-- Written by DynoShell (Settings > Hyprland, Environment). Changes here are replaced."]

    if (on.length > 0)
        lines = lines.concat(SET_LUA)

    on.forEach(function (e) {
        lines.push("set(" + Quote.lua(e.name) + ", " + Quote.lua(e.value) + (e.dbus ? ", true" : "") + ")")
    })

    return lines.join("\n") + "\n"
}

// What Hyprland's wiki asks for with an NVIDIA card.
var NVIDIA = [
    { name: "LIBVA_DRIVER_NAME", value: "nvidia" },
    { name: "__GLX_VENDOR_LIBRARY_NAME", value: "nvidia" },
    { name: "NVD_BACKEND", value: "direct" }
]

function missingNvidia(list) {
    return NVIDIA.filter(function (n) { return !list.some(function (e) { return e.name === n.name }) })
}

// =================================
// APPS THAT START WITH HYPRLAND
// =================================

var MAX_APPS = 60
var MAX_COMMAND = 1000

// [{ name, command, on, terminal? }], a command once.
function parseStartup(text) {
    return cleanStartup(parseList(text))
}

function cleanStartup(list) {
    var out = []

    list.forEach(function (a) {
        if (!a || typeof a !== "object" || typeof a.command !== "string")
            return

        var command = a.command.trim()
        var name = String(a.name || command).trim().slice(0, 80)

        if (command === "" || command.length > MAX_COMMAND || /[\x00-\x08\x0a-\x1f\x7f]/.test(command + name)
                || out.some(function (o) { return o.command === command }))
            return

        var entry = { name: name, command: command, on: a.on === true }
        if (a.terminal === true) entry.terminal = true
        out.push(entry)
    })

    return out.slice(0, MAX_APPS)
}

function withStartupApp(list, app, on) {
    return cleanStartup(list.filter(function (a) { return a.command !== app.command }).concat([Object.assign({}, app, { on: on })]))
}

function withoutStartupApp(list, command) {
    return list.filter(function (a) { return a.command !== command })
}

function switchStartupApp(list, command, on) {
    return list.map(function (a) { return a.command === command ? Object.assign({}, a, { on: on }) : a })
}

// `admin`: whether the window that asks for an administrator password starts.
function startupLua(list, admin, terminal) {
    var on = list.filter(function (a) { return a.on })
    var lines = ["-- Written by DynoShell (Settings > Hyprland, Startup apps). Changes here are replaced."]

    if (!admin)
        lines.push("DYNOSHELL_ADMIN_WINDOW = false")

    if (on.length > 0) {
        lines.push("hl.on(\"hyprland.start\", function()")
        on.forEach(function (a) {
            lines.push("    hl.exec_cmd(" + Quote.lua(a.terminal ? SystemShortcuts.inTerminalLine(a.command, terminal) : a.command) + ")")
        })
        lines.push("end)")
    }

    return lines.join("\n") + "\n"
}

// =================================
// WHAT COMES ALONG FROM THE CONFIG FROM BEFORE
// =================================

// Lines that start DynoShell itself: its config does that.
function startsDynoShell(command) {
    return /\b(qs|quickshell)\b.*\bdynoshell\b/.test(command)
}

// The rules for the screens. `monitors`: what Hyprland reports now; `before`:
// whether that still is the config from before (then its picture is kept as it
// is, whatever the rules say).
function displayRules(screens, monitors, before) {
    var rules = {}
    var generic = {}
    var unread = []

    function matches(screen, monitor) {
        return screen.output === monitor.name
            || screen.output.indexOf("desc:") === 0 && monitor.description.indexOf(screen.output.slice(5).trim()) === 0
    }

    screens.forEach(function (s) {
        if (s.output === "")
            generic = s.rule
        else if (Displays.safeName(s.output))
            rules[s.output] = Object.assign({}, rules[s.output], s.rule)
        else if (!monitors.some(function (m) { return matches(s, m) }))
            unread.push("The settings of the screen \"" + s.output.replace(/^desc:/, "") + "\", which is not connected")
    })

    monitors.forEach(function (m) {
        var said = screens.filter(function (s) { return matches(s, m) }).map(function (s) { return s.rule })
        var rule = Object.assign.apply(null, [{}, said.length === 0 ? generic : {}].concat(said))

        if (rule.disabled) {
            rules[m.name] = { disabled: true }
            return
        }

        if (before && !m.disabled && m.width > 0 && m.refresh > 0)
            rule = Object.assign({}, rule, { mode: m.width + "x" + m.height + "@" + m.refresh.toFixed(2), position: m.x + "x" + m.y, scale: m.scale, transform: m.transform })
        else if (said.length === 0)
            delete rule.position

        if (Object.keys(rule).length > 0)
            rules[m.name] = rule
    })

    return { rules: rules, unread: unread }
}

// A keyboard option: what Hyprland says it is, when the config set it; else what
// the files say.
function keyboardOf(answers, written) {
    var out = {}

    OldHyprConfig.KEYBOARD.forEach(function (name) {
        var answer = null

        try {
            answer = JSON.parse(answers["option " + name] || "null")
        } catch (e) { }

        if (answer && typeof answer === "object" && answer.set !== undefined) {
            var v = [answer.str, answer.int, answer.float, answer.bool].filter(function (x) { return x !== undefined })[0]
            if (answer.set === true && v !== undefined)
                out[name] = v
        } else if (written[name] !== undefined) {
            out[name] = written[name]
        }
    })

    return out
}

// The keyboard options that Settings has no place for, or only partly: a file
// that is loaded before those of Settings. Layouts are in input.lua.
function keptLua(keyboard) {
    var fields = []

    OldHyprConfig.KEYBOARD.forEach(function (name) {
        var v = keyboard[name]

        if (v === undefined || v === "" || v === "[[EMPTY]]" || name === "kb_layout" || name === "kb_variant")
            return
        if (name === "numlock_by_default")
            fields.push(name + " = " + (v === true || v === 1 || /^(1|true|yes|on)$/.test(String(v)) ? "true" : "false"))
        else if (name === "repeat_rate" || name === "repeat_delay") {
            if (/^\d{1,5}$/.test(String(v))) fields.push(name + " = " + Number(v))
        } else
            fields.push(name + " = " + Quote.lua(v))
    })

    return "-- Written by DynoShell: the keyboard of the Hyprland config from before.\n"
        + (fields.length > 0 ? "hl.config({ input = { " + fields.join(", ") + " } })\n" : "")
}

// Everything that comes along, from the answer to `read` (or the one `take`
// kept). `now`: { environment, startup, displays } as stored, `before`: see
// displayRules. ->
//   { environment, startup, displays: texts to store,
//     layout, variant: "" when nothing is known,
//     kept: text of kept.lua,
//     copied: { screens, variables, apps, layout }, unread: [text] }
// What the person set in DynoShell already stays: for screens the settings of
// DynoShell win, for the others what was there comes first.
function takeOver(readText, now, before) {
    var parts = OldHyprConfig.sections(readText)
    var old = OldHyprConfig.read(parts.files, parts.home)
    var keyboard = keyboardOf(parts.answers, old.keyboard)
    var screens = displayRules(old.screens, Displays.parseMonitors(parts.answers.monitors || ""), before)

    var mine = parseEnvironment(now.environment)
    var environment = cleanEnvironment(old.environment.concat(mine))

    var startup = parseStartup(now.startup)
    var apps = old.commands.filter(function (c) { return !startsDynoShell(c) }).map(function (c) { return { name: SystemShortcuts.programOf(c), command: c, on: false } })
    var both = cleanStartup(startup.concat(apps))

    var stored = Displays.parseRules(now.displays)
    var rules = screens.rules

    Object.keys(stored).forEach(function (name) {
        rules[name] = before ? Object.assign({}, rules[name], stored[name]) : stored[name]
    })

    var text = function (v) { return typeof v === "string" && v !== "[[EMPTY]]" ? v.trim() : "" }

    return {
        environment: JSON.stringify(environment),
        startup: JSON.stringify(both),
        displays: Displays.serializeRules(rules),
        layout: text(keyboard.kb_layout),
        variant: text(keyboard.kb_variant),
        kept: keptLua(keyboard),
        copied: {
            screens: Object.keys(Displays.parseRules(Displays.serializeRules(rules))).length,
            variables: old.environment.filter(function (e) { return environment.some(function (x) { return x.name === e.name }) }).length,
            apps: both.length - startup.length,
            layout: text(keyboard.kb_layout)
        },
        unread: old.unread.concat(screens.unread)
            .concat(old.environment.filter(function (e) { return !environment.some(function (x) { return x.name === e.name }) }).map(function (e) { return "The variable " + e.name }))
            .slice(0, 20)
    }
}

// =================================
// WHAT WORKS FROM THE START
// =================================

// Besides the suggested shortcuts. The config from before is off, so these keys
// are free; where one is not (an action of DynoShell has it), the next is tried.
var STARTING = { terminal: ["SUPER+Return", "SUPER+T"], lock: ["SUPER+L"], screenshot: ["Print"] }

// Every action without a shortcut gets its suggested one. What the person set
// stays. -> { text, added: { action id: shortcut } }
function startingShortcuts(bindingsText) {
    var bindings = Keybindings.parseBindings(bindingsText)
    var added = {}

    Keybindings.ALL.forEach(function (a) {
        if (bindings[a.id])
            return

        var free = (STARTING[a.id] || [a.suggested]).filter(function (spec) {
            return spec !== "" && Keybindings.conflictWith(bindings, a.id, spec) === ""
        })[0]

        if (free)
            bindings[a.id] = added[a.id] = free
    })

    return { text: Keybindings.serialize(bindings), added: added }
}

// Three fingers sideways change the workspace, unless a gesture is set already.
function startingGestures(optionsText) {
    var values = InputSettings.parse(optionsText)

    return InputSettings.gestureList(values).length > 0
        ? optionsText : InputSettings.serialize(InputSettings.withValue(values, "gestureSwipe", "workspace"))
}

// =================================
// WHAT IS REMEMBERED ABOUT THE CHANGE
// =================================

// The preference: { started, added: { action id: shortcut }, copied: {...}, unread: [] }.
// `started`: the shortcuts above were set. `added` are those that came with it;
// going back takes them away again, so the ones of the other config work.
function parseRecord(text) {
    var raw = null

    try {
        raw = JSON.parse(String(text || "{}"))
    } catch (e) { }

    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        raw = {}

    var c = raw.copied && typeof raw.copied === "object" ? raw.copied : null
    var count = function (n) { return Math.max(0, Math.min(999, Math.round(Number(n) || 0))) }

    return {
        started: raw.started === true,
        added: Keybindings.parseBindings(JSON.stringify(raw.added || {})),
        copied: c ? { screens: count(c.screens), variables: count(c.variables), apps: count(c.apps), layout: String(c.layout || "").slice(0, 100) } : null,
        unread: (Array.isArray(raw.unread) ? raw.unread : []).filter(function (t) { return typeof t === "string" }).map(function (t) { return t.slice(0, 200) }).slice(0, 20)
    }
}

// The bindings without those that were added and are still the same.
function withoutAdded(bindingsText, added) {
    var bindings = Keybindings.parseBindings(bindingsText)

    Object.keys(added).forEach(function (id) {
        if (bindings[id] === added[id])
            delete bindings[id]
    })

    return Keybindings.serialize(bindings)
}

function plural(n, one, many) {
    return n + " " + (n === 1 ? one : many)
}

// "2 screens, the keyboard layout (us, de), 5 variables and 6 login apps", "" for nothing.
function copiedWords(copied) {
    if (!copied)
        return ""

    var parts = []
    if (copied.screens > 0) parts.push(plural(copied.screens, "screen", "screens"))
    if (copied.layout !== "") parts.push("the keyboard layout (" + copied.layout.split(",").join(", ") + ")")
    if (copied.variables > 0) parts.push(plural(copied.variables, "variable", "variables"))
    if (copied.apps > 0) parts.push(plural(copied.apps, "login app", "login apps"))

    return parts.length < 2 ? parts.join("") : parts.slice(0, -1).join(", ") + " and " + parts[parts.length - 1]
}
