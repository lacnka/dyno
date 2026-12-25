.pragma library
.import "HyprEval.js" as HyprEval
.import "Quote.js" as Quote

// Monitors for Settings > Display: what `hyprctl -j monitors all` reports,
// the choices a person can make (resolution, refresh rate, scale, rotation,
// position, variable refresh rate, 10-bit colour, mirroring, on/off), the
// Hyprland Lua that applies them (`hl.monitor({...})`, field names read in
// Hyprland's LuaBindingsConfigRules.cpp), and the night light.
//
// Only what a person changed is stored, per output name, as JSON text
// (the `displaySettingsJson` preference); everything else stays as
// Hyprland has it.

// What monitors.lua calls itself in Hyprland (HyprEval.markLine).
var MARK = "DYNOSHELL_MONITORS"

// =================================
// READING HYPRLAND
// =================================

function parseJson(text) {
    try {
        return JSON.parse(String(text || ""))
    } catch (e) {
        return null
    }
}

function num(value, fallback) {
    var n = Number(value)
    return isFinite(n) ? n : fallback
}

function str(value) {
    return value === undefined || value === null ? "" : String(value)
}

// "2560x1440@143.97Hz" -> { width, height, refresh }; null when unreadable.
function parseMode(text) {
    var m = /^(\d+)x(\d+)@(\d+(?:\.\d+)?)Hz$/.exec(str(text).trim())

    if (!m)
        return null

    return { width: Number(m[1]), height: Number(m[2]), refresh: Number(m[3]) }
}

// A rotation turns the screen a quarter (90 or 270 degrees, flipped or not).
function isSideways(transform) {
    return transform % 2 === 1
}

// `hyprctl -j monitors all` -> [{ id, name, description, make, model, serial,
// width, height, refresh, x, y, scale, transform, disabled, focused, vrr,
// vrrCapable, tenBit, mirrorOf, modes, scales, logicalWidth, logicalHeight,
// physicalWidth, physicalHeight }], by position, left to right.
function parseMonitors(jsonText) {
    var list = parseJson(jsonText)

    if (!Array.isArray(list))
        return []

    var out = []

    for (var i = 0; i < list.length; ++i) {
        var m = list[i]

        if (!m || typeof m !== "object" || !safeName(m.name))
            continue

        var modes = []
        var rawModes = Array.isArray(m.availableModes) ? m.availableModes : []

        for (var j = 0; j < rawModes.length; ++j) {
            var mode = parseMode(rawModes[j])
            if (mode)
                modes.push(mode)
        }

        var width = num(m.width, 0)
        var height = num(m.height, 0)
        var scale = num(m.scale, 1) > 0 ? num(m.scale, 1) : 1
        var transform = Math.max(0, Math.min(7, Math.round(num(m.transform, 0))))
        var sideways = isSideways(transform)
        var details = m.hardwareDetails && typeof m.hardwareDetails === "object" ? m.hardwareDetails : {}
        var scales = Array.isArray(m.availableScales)
            ? m.availableScales.map(Number).filter(function (s) { return isFinite(s) && s > 0 })
            : []

        out.push({
            id: num(m.id, -1),
            name: str(m.name),
            description: str(m.description),
            make: str(m.make),
            model: str(m.model),
            serial: str(m.serial),
            width: width,
            height: height,
            refresh: Math.round(num(m.refreshRate, 0) * 100) / 100,
            x: Math.round(num(m.x, 0)),
            y: Math.round(num(m.y, 0)),
            scale: Math.round(scale * 10000) / 10000,
            transform: transform,
            disabled: m.disabled === true,
            focused: m.focused === true,
            vrr: m.vrr === true,
            vrrCapable: details.vrrCapable === true,
            vrrImpossible: details.vrrCapable === false,
            tenBit: /2101010/.test(str(m.currentFormat)),
            mirrorOf: str(m.mirrorOf) === "none" ? "" : str(m.mirrorOf),
            modes: modes,
            scales: scales,
            physicalWidth: num(m.physicalWidth, 0),
            physicalHeight: num(m.physicalHeight, 0),
            logicalWidth: Math.round((sideways ? height : width) / scale),
            logicalHeight: Math.round((sideways ? width : height) / scale)
        })
    }

    // Hyprland names the mirrored display by its number (R75: the choice stood
    // on nothing, and taking a change back mirrored a display called "0").
    out.forEach(function (m) {
        var source = /^\d+$/.test(m.mirrorOf) ? out.find(function (o) { return o.id === Number(m.mirrorOf) }) : null

        if (source)
            m.mirrorOf = source.name
        else if (m.mirrorOf !== "" && !safeName(m.mirrorOf) || /^\d+$/.test(m.mirrorOf))
            m.mirrorOf = ""
    })

    out.sort(function (a, b) { return a.disabled - b.disabled || a.x - b.x || a.y - b.y || a.name.localeCompare(b.name) })
    return out
}

// A display's name for people: "Dell U2723QE" or the output ("DP-1").
function label(monitor) {
    var name = (str(monitor.make) + " " + str(monitor.model)).trim()

    if (name === "" || /^unknown/i.test(name))
        name = str(monitor.description).replace(/\s*\(.*\)\s*$/, "").trim()

    return name !== "" ? name : str(monitor.name)
}

// Built-in panels are eDP / LVDS / DSI.
function isBuiltIn(monitor) {
    return /^(eDP|LVDS|DSI)/.test(str(monitor.name))
}

// Diagonal in inches from the physical size (millimetres); 0 when unknown.
function diagonalInches(monitor) {
    var w = num(monitor.physicalWidth, 0)
    var h = num(monitor.physicalHeight, 0)

    if (w <= 0 || h <= 0)
        return 0

    return Math.round(Math.sqrt(w * w + h * h) / 25.4 * 10) / 10
}

function gcd(a, b) {
    return b === 0 ? a : gcd(b, a % b)
}

// 2560x1440 -> "16:9"; the odd 1366x768 and 3440x1440 read as people know them.
function aspect(width, height) {
    if (width <= 0 || height <= 0)
        return ""

    var r = width / height
    var known = [[16 / 9, "16:9"], [16 / 10, "16:10"], [4 / 3, "4:3"], [5 / 4, "5:4"], [21 / 9, "21:9"], [32 / 9, "32:9"], [3 / 2, "3:2"]]

    for (var i = 0; i < known.length; ++i) {
        if (Math.abs(r - known[i][0]) < 0.02)
            return known[i][1]
    }

    // 3440x1440 is sold as 21:9 too.
    if (Math.abs(r - 43 / 18) < 0.02)
        return "21:9"

    var g = gcd(width, height)
    return (width / g) + ":" + (height / g)
}

// =================================
// CHOICES
// =================================

// Resolutions, largest first: [{ value: "2560x1440", label: "2560 × 1440 (16:9)" }].
function resolutions(monitor) {
    var seen = {}
    var out = []
    var modes = (monitor && monitor.modes) || []

    for (var i = 0; i < modes.length; ++i) {
        var key = modes[i].width + "x" + modes[i].height

        if (seen[key])
            continue

        seen[key] = true
        out.push({ value: key, label: modes[i].width + " × " + modes[i].height + " (" + aspect(modes[i].width, modes[i].height) + ")",
                   area: modes[i].width * modes[i].height, width: modes[i].width })
    }

    out.sort(function (a, b) { return b.area - a.area || b.width - a.width })

    return out.map(function (r) { return { value: r.value, label: r.label } })
}

// Refresh rates of one resolution, fastest first: [{ value: "143.97", label: "144 Hz" }].
function refreshRates(monitor, resolution) {
    var seen = {}
    var out = []
    var modes = (monitor && monitor.modes) || []

    for (var i = 0; i < modes.length; ++i) {
        if (modes[i].width + "x" + modes[i].height !== resolution)
            continue

        var value = modes[i].refresh.toFixed(2)

        if (seen[value])
            continue

        seen[value] = true
        out.push({ value: value, label: rateLabel(modes[i].refresh), rate: modes[i].refresh })
    }

    out.sort(function (a, b) { return b.rate - a.rate })

    // Two rates that read the same (59.94 and 60.00) keep their decimals.
    for (var j = 0; j < out.length; ++j) {
        var twins = out.filter(function (o) { return o.label === out[j].label })
        if (twins.length > 1)
            twins.forEach(function (t) { t.label = t.rate.toFixed(2) + " Hz" })
    }

    return out.map(function (r) { return { value: r.value, label: r.label } })
}

function rateLabel(rate) {
    return Math.round(rate) + " Hz"
}

// The rate of a resolution closest to `wanted` (keeps 144 Hz when the
// resolution changes, if it has it).
function closestRate(monitor, resolution, wanted) {
    var rates = refreshRates(monitor, resolution)
    var best = ""
    var bestGap = Infinity

    for (var i = 0; i < rates.length; ++i) {
        var gap = Math.abs(Number(rates[i].value) - num(wanted, 60))
        if (gap < bestGap) {
            bestGap = gap
            best = rates[i].value
        }
    }

    return best
}

var DEFAULT_SCALES = [1, 1.25, 1.5, 1.6, 1.75, 2, 2.5, 3]

// Scales Hyprland accepts for this display (it reports them), else common ones;
// the current scale is always offered.
function scaleOptions(monitor) {
    var list = monitor && monitor.scales && monitor.scales.length > 0 ? monitor.scales.slice() : DEFAULT_SCALES.slice()
    var current = monitor ? num(monitor.scale, 1) : 1

    if (!list.some(function (s) { return Math.abs(s - current) < 0.001 }))
        list.push(current)

    list.sort(function (a, b) { return a - b })

    return list.map(function (s) {
        var rounded = Math.round(s * 10000) / 10000
        return { value: String(rounded), label: Math.round(rounded * 100) + " %" }
    })
}

var ROTATIONS = [
    { value: "0", label: "Normal" },
    { value: "1", label: "90° (portrait)" },
    { value: "2", label: "180° (upside down)" },
    { value: "3", label: "270° (portrait)" },
    { value: "4", label: "Flipped" },
    { value: "5", label: "Flipped, 90°" },
    { value: "6", label: "Flipped, 180°" },
    { value: "7", label: "Flipped, 270°" }
]

// =================================
// STORED CHANGES AND LUA
// =================================

// An output name as Hyprland reports it (DP-1, HDMI-A-1, eDP-1).
function safeName(name) {
    return typeof name === "string" && /^[A-Za-z0-9][A-Za-z0-9._-]{0,47}$/.test(name)
}

var MODE = /^(\d{2,5}x\d{2,5}(@\d{1,3}(\.\d{1,3})?)?|preferred|highrr|highres)$/
var POSITION = /^(-?\d{1,5}x-?\d{1,5}|auto)$/

// One display's changes, cleaned: unknown or bad fields are dropped.
function cleanRule(rule) {
    var out = {}

    if (!rule || typeof rule !== "object")
        return out

    if (typeof rule.mode === "string" && MODE.test(rule.mode))
        out.mode = rule.mode
    if (typeof rule.position === "string" && POSITION.test(rule.position))
        out.position = rule.position
    if (isFinite(Number(rule.scale)) && Number(rule.scale) >= 0.25 && Number(rule.scale) <= 4 && rule.scale !== "" && rule.scale !== null)
        out.scale = Math.round(Number(rule.scale) * 10000) / 10000
    if (rule.transform !== undefined && rule.transform !== null && /^[0-7]$/.test(String(rule.transform)))
        out.transform = Number(rule.transform)
    if (rule.vrr !== undefined && rule.vrr !== null && /^[0-3]$/.test(String(rule.vrr)))
        out.vrr = Number(rule.vrr)
    if (rule.bitdepth === 8 || rule.bitdepth === 10)
        out.bitdepth = rule.bitdepth
    if (rule.mirror === "" || safeName(rule.mirror))
        out.mirror = rule.mirror
    if (rule.disabled === true)
        out.disabled = true

    return out
}

// The stored JSON -> { output: rule }; anything unreadable is left out.
function parseRules(text) {
    var raw = parseJson(text)
    var out = {}

    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out

    for (var key in raw) {
        if (!safeName(key))
            continue

        var rule = cleanRule(raw[key])

        if (Object.keys(rule).length > 0)
            out[key] = rule
    }

    return out
}

// Sorted, so the same rules always give the same text.
function serializeRules(rules) {
    var keys = Object.keys(rules || {}).sort()
    var out = {}

    for (var i = 0; i < keys.length; ++i) {
        var rule = cleanRule(rules[keys[i]])
        if (safeName(keys[i]) && Object.keys(rule).length > 0)
            out[keys[i]] = rule
    }

    return JSON.stringify(out)
}

// `rules` with `changes` merged into `output`'s rule (a null value removes a field).
function withChange(rules, output, changes) {
    var next = parseRules(serializeRules(rules))

    if (!safeName(output))
        return next

    var rule = next[output] || {}

    for (var key in changes) {
        if (changes[key] === null || changes[key] === undefined)
            delete rule[key]
        else
            rule[key] = changes[key]
    }

    rule = cleanRule(rule)

    if (Object.keys(rule).length > 0)
        next[output] = rule
    else
        delete next[output]

    return next
}

// What Hyprland needs to apply one display's rule: the full current state,
// with the person's changes on top (hl.monitor merges with an existing rule,
// but a display with no rule yet needs mode, position and scale).
function fullRule(monitor, rule) {
    var r = cleanRule(rule)

    if (r.disabled)
        return { output: monitor.name, disabled: true }

    // A display that is off has no mode to keep: turned on, it takes its
    // preferred mode, the next free place and Hyprland's scale.
    var off = monitor.disabled === true || !(monitor.width > 0 && monitor.refresh > 0)
    var out = {
        output: monitor.name,
        mode: r.mode || (off ? "preferred" : monitor.width + "x" + monitor.height + "@" + monitor.refresh.toFixed(2)),
        position: r.position || (off ? "auto" : monitor.x + "x" + monitor.y),
        scale: r.scale !== undefined ? r.scale : (off ? "auto" : monitor.scale),
        transform: r.transform !== undefined ? r.transform : monitor.transform
    }

    if (r.vrr !== undefined)
        out.vrr = r.vrr
    if (r.bitdepth !== undefined)
        out.bitdepth = r.bitdepth
    // An empty mirror stops mirroring (Hyprland's default is empty).
    if (r.mirror !== undefined)
        out.mirror = r.mirror

    return out
}

// Is this the mode that Hyprland takes for a rule's `mode`? (As in its
// CMonitor::applyMonitorRule: the closest one the display offers; the first
// one is the preferred one.)
function hasMode(monitor, mode) {
    var modes = monitor.modes || []
    var m = /^(\d+)x(\d+)(?:@([\d.]+))?$/.exec(mode)
    var same = function (a) { return a.width === monitor.width && a.height === monitor.height && Math.abs(a.refresh - monitor.refresh) < 0.02 }

    if (m) {
        if (monitor.width !== Number(m[1]) || monitor.height !== Number(m[2]))
            return false

        var wanted = m[3] === undefined ? 60 : Number(m[3])
        var gap = Math.abs(monitor.refresh - wanted)

        return gap < 0.02 || gap < 1 && !modes.some(function (a) {
            return a.width === monitor.width && a.height === monitor.height && Math.abs(a.refresh - wanted) < gap - 0.005
        })
    }

    if (modes.length === 0)
        return false
    if (mode === "preferred")
        return same(modes[0])

    return same(modes.slice().sort(function (a, b) {
        var size = b.width * b.height - a.width * a.height
        return mode === "highrr" ? b.refresh - a.refresh || size : size || b.refresh - a.refresh
    })[0])
}

// Is a display already as its rule wants it? Hyprland sets the mode anew for
// every rule that is written in another way than the last one ("preferred" and
// "2560x1440@144" are the same picture), and the screen is dark for a second
// or two (R78).
function meets(monitor, rule) {
    var r = cleanRule(rule)

    if (r.disabled || monitor.disabled)
        return r.disabled === true && monitor.disabled === true
    if (r.mirror !== undefined && r.mirror !== monitor.mirrorOf)
        return false

    return (r.mode === undefined || hasMode(monitor, r.mode))
        && (r.scale === undefined || Math.abs(r.scale - monitor.scale) < 0.011)
        && (r.transform === undefined || r.transform === monitor.transform)
        // (A copy has no place of its own.)
        && (r.position === undefined || r.position === "auto" || !!r.mirror || r.position === monitor.x + "x" + monitor.y)
        && (r.vrr === undefined || (r.vrr === 0 ? !monitor.vrr : r.vrr === 1 && monitor.vrr || monitor.vrrImpossible))
        && (r.bitdepth === undefined || (r.bitdepth === 10) === monitor.tenBit)
}

// The rules as they can be used now. A display that was switched off beside
// another one has to come back when that one is unplugged (a laptop taken from
// its desk), or no screen would be left. What is stored stays as it is.
function usableRules(rules, monitors) {
    var connected = (monitors || []).filter(function (m) { return !/^(HEADLESS|FALLBACK)/i.test(m.name) })
    var left = connected.some(function (m) {
        var rule = (rules || {})[m.name]
        return rule ? !rule.disabled : !m.disabled
    })

    if (connected.length === 0 || left)
        return rules

    return connected.reduce(function (next, m) { return withChange(next, m.name, { disabled: null }) }, rules)
}

// The Lua that switches displays on or off after one was plugged in or
// unplugged; "" when each is as it should be.
function plugLua(rules, monitors) {
    var usable = usableRules(rules, monitors)

    return (monitors || []).filter(function (m) {
        var stored = (rules || {})[m.name]
        return stored !== undefined && stored.disabled === true && m.disabled !== ((usable[m.name] || {}).disabled === true)
    }).map(function (m) {
        return monitorLua(fullRule(m, usable[m.name] || {}))
    }).join("\n")
}

// One `hl.monitor({...})` call. Scale is sent as text, as Hyprland's Lua
// config reads it ("1.25"); mode and position are text too.
function monitorLua(rule) {
    var fields = ["output = " + Quote.lua(rule.output)]

    if (rule.disabled) {
        fields.push("disabled = true")
    } else {
        if (rule.mode !== undefined) fields.push("mode = " + Quote.lua(rule.mode))
        if (rule.position !== undefined) fields.push("position = " + Quote.lua(rule.position))
        if (rule.scale !== undefined) fields.push("scale = " + Quote.lua(String(rule.scale)))
        if (rule.transform !== undefined) fields.push("transform = " + Number(rule.transform))
        if (rule.vrr !== undefined) fields.push("vrr = " + Number(rule.vrr))
        if (rule.bitdepth !== undefined) fields.push("bitdepth = " + Number(rule.bitdepth))
        if (rule.mirror !== undefined) fields.push("mirror = " + Quote.lua(rule.mirror))
    }

    return "hl.monitor({ " + fields.join(", ") + " })"
}

// The Lua for every stored rule, for `hyprctl eval` (one line each).
// A rule whose display is not connected is still written: Hyprland keeps
// it for when the display comes back.
function configLua(rules, monitors) {
    var keys = Object.keys(rules || {}).sort()
    var lines = []

    for (var i = 0; i < keys.length; ++i) {
        var monitor = (monitors || []).filter(function (m) { return m.name === keys[i] })[0]
        var rule = monitor ? fullRule(monitor, rules[keys[i]]) : Object.assign({ output: keys[i] }, cleanRule(rules[keys[i]]))

        if (!monitor && !rule.disabled && rule.mode === undefined)
            rule.mode = "preferred"
        if (!monitor && !rule.disabled && rule.position === undefined)
            rule.position = "auto"
        if (!monitor && !rule.disabled && rule.scale === undefined)
            rule.scale = "auto"

        lines.push(monitorLua(rule))
    }

    return lines.join("\n")
}

// The text of <config>/monitors.lua, which hyprland.lua can load.
function fileText(rules, monitors, path) {
    var body = configLua(rules, monitors)

    return "-- Written by DynoShell (Settings > Display). Changes here are replaced.\n"
        + "-- To use these settings without DynoShell running, add to hyprland.lua:\n"
        + "--   pcall(dofile, " + Quote.lua(path) + ")\n"
        + (body !== "" ? body + "\n" : "")
        + HyprEval.markLine(MARK, serializeRules(rules)) + "\n"
}

// The same Lua for a start or a reload: nothing when that file has done it, and
// nothing for a display that is as it should be. A rule for one that is not
// connected does nothing to the others.
function reapplyLua(rules, monitors) {
    var usable = usableRules(rules, monitors)
    var due = {}

    Object.keys(usable).forEach(function (name) {
        var monitor = (monitors || []).filter(function (m) { return m.name === name })[0]

        if (!monitor || !meets(monitor, usable[name]))
            due[name] = usable[name]
    })

    return HyprEval.unlessLoaded(MARK, HyprEval.mark(serializeRules(rules)), configLua(due, monitors))
}

// =================================
// ARRANGEMENT
// =================================

// Where display `index` goes when dropped at (x, y) (logical pixels): against
// the nearest edge of another display, so no gap or overlap is left; the
// top or left edges line up when they are close. [{ x, y, w, h }] in.
function snapPosition(rects, index, x, y) {
    var me = rects[index]
    var best = null

    for (var i = 0; i < rects.length; ++i) {
        if (i === index)
            continue

        var o = rects[i]
        var spanY = clampRange(y, o.y - me.h + 1, o.y + o.h - 1)
        var spanX = clampRange(x, o.x - me.w + 1, o.x + o.w - 1)
        var candidates = [
            { x: o.x - me.w, y: spanY },
            { x: o.x + o.w, y: spanY },
            { x: spanX, y: o.y - me.h },
            { x: spanX, y: o.y + o.h }
        ]

        for (var c = 0; c < candidates.length; ++c) {
            var p = candidates[c]

            // Line up with the other display's edges when close.
            if (p.x === o.x - me.w || p.x === o.x + o.w) {
                if (Math.abs(p.y - o.y) < 48) p.y = o.y
                else if (Math.abs(p.y + me.h - (o.y + o.h)) < 48) p.y = o.y + o.h - me.h
            } else {
                if (Math.abs(p.x - o.x) < 48) p.x = o.x
                else if (Math.abs(p.x + me.w - (o.x + o.w)) < 48) p.x = o.x + o.w - me.w
            }

            var gap = Math.abs(p.x - x) + Math.abs(p.y - y)

            if (overlapsAny(rects, index, p.x, p.y))
                continue

            if (best === null || gap < best.gap)
                best = { x: Math.round(p.x), y: Math.round(p.y), gap: gap }
        }
    }

    return best === null ? { x: Math.round(x), y: Math.round(y) } : { x: best.x, y: best.y }
}

function clampRange(value, low, high) {
    return Math.max(low, Math.min(high, value))
}

function overlapsAny(rects, index, x, y) {
    var me = rects[index]

    for (var i = 0; i < rects.length; ++i) {
        if (i === index)
            continue

        var o = rects[i]

        if (x < o.x + o.w && x + me.w > o.x && y < o.y + o.h && y + me.h > o.y)
            return true
    }

    return false
}

// What brings a display back to how it is now (`monitor` read before a
// change): for "Keep these settings?" when the time runs out. `tried` is the
// rule that was tried and `stored` the one from before: variable refresh, 10 bit
// and mirroring are only spoken of when that change did, because the person's
// own config may say more about them than on or off.
function revertRule(monitor, tried, stored) {
    if (monitor.disabled)
        return { output: monitor.name, disabled: true }

    var now = { vrr: monitor.vrr ? 1 : 0, bitdepth: monitor.tenBit ? 10 : 8, mirror: monitor.mirrorOf }
    var before = cleanRule(stored || {})
    var back = {}

    for (var key in now)
        if (tried[key] !== undefined)
            back[key] = before[key] !== undefined ? before[key] : now[key]

    return fullRule(monitor, back)
}

// Can `output` be switched off? Not the last display that is on.
function canDisable(monitors, output) {
    return (monitors || []).some(function (m) { return m.name !== output && !m.disabled })
}

// The box around every display: { x, y, w, h }.
function bounds(rects) {
    if (!rects || rects.length === 0)
        return { x: 0, y: 0, w: 0, h: 0 }

    var x1 = Infinity, y1 = Infinity, x2 = -Infinity, y2 = -Infinity

    for (var i = 0; i < rects.length; ++i) {
        x1 = Math.min(x1, rects[i].x)
        y1 = Math.min(y1, rects[i].y)
        x2 = Math.max(x2, rects[i].x + rects[i].w)
        y2 = Math.max(y2, rects[i].y + rects[i].h)
    }

    return { x: x1, y: y1, w: x2 - x1, h: y2 - y1 }
}

// =================================
// NIGHT LIGHT
// =================================

var TEMPERATURE_MIN = 1500
var TEMPERATURE_MAX = 6500

function clampTemperature(kelvin) {
    var k = Math.round(num(kelvin, 4000) / 100) * 100
    return Math.max(TEMPERATURE_MIN, Math.min(TEMPERATURE_MAX, k))
}

// hyprsunset started by DynoShell, and its IPC through `hyprctl hyprsunset`
// (commands read in hyprsunset's IPCSocket.cpp).
function startCommand(kelvin) {
    return ["hyprsunset", "-t", String(clampTemperature(kelvin))]
}

function temperatureCommand(kelvin) {
    return ["hyprctl", "hyprsunset", "temperature", String(clampTemperature(kelvin))]
}

var IDENTITY_COMMAND = ["hyprctl", "hyprsunset", "identity"]
