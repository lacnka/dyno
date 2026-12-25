.pragma library
.import "Displays.js" as Displays

// Reads the Hyprland config a person had before DynoShell became it (Settings >
// Hyprland): the variables, the apps it started, the screens and the keyboard.
// Pure functions, unit-tested. The text comes from `scripts/hyprland-config.sh
// read`: every file that config loads, and what the running Hyprland says about
// its screens and keyboard.
//
// This is no interpreter. It understands what configs really hold: texts,
// variables with a text, texts joined with "..", and lists that a loop goes
// through. What it cannot work out is listed, never guessed.

// =================================
// THE ANSWER OF THE SCRIPT
// =================================

// -> { home, files: [{ path, text }], answers: { "monitors": text, "option kb_layout": text } }
function sections(text) {
    var out = { home: "", files: [], answers: {} }
    var parts = ("\n" + String(text || "")).split(/\n@@dynoshell /).slice(1)

    parts.forEach(function (part) {
        var end = part.indexOf("\n")
        var head = end < 0 ? part : part.slice(0, end)
        var body = end < 0 ? "" : part.slice(end + 1)

        if (head.indexOf("home ") === 0)
            out.home = head.slice(5)
        else if (head.indexOf("file ") === 0)
            out.files.push({ path: head.slice(5), text: body })
        else if (head !== "end")
            out.answers[head] = body
    })

    return out
}

// =================================
// LUA
// =================================

// Where the text (or long text, or comment) that starts at `at` ends; -1 when
// none starts there. Texts: "a", 'a', [[a]], [=[a]=].
function textEnd(source, at) {
    var c = source[at]

    if (c === "\"" || c === "'") {
        for (var i = at + 1; i < source.length; ++i) {
            if (source[i] === "\\")
                ++i
            else if (source[i] === c)
                return i + 1
            else if (source[i] === "\n")
                return i
        }
        return source.length
    }

    if (c === "[") {
        var open = /^\[(=*)\[/.exec(source.slice(at, at + 12))
        if (open) {
            var end = source.indexOf("]" + open[1] + "]", at + open[0].length)
            return end < 0 ? source.length : end + open[1].length + 2
        }
    }

    return -1
}

// Comments become spaces; texts stay.
function withoutComments(source) {
    var out = ""

    for (var i = 0; i < source.length;) {
        if (source[i] === "-" && source[i + 1] === "-") {
            var long = textEnd(source, i + 2)
            var end = source[i + 2] === "[" && long >= 0 ? long : source.indexOf("\n", i)
            i = end < 0 ? source.length : end
            out += " "
            continue
        }

        var to = textEnd(source, i)
        if (to < 0) {
            out += source[i++]
        } else {
            out += source.slice(i, to)
            i = to
        }
    }

    return out
}

// The position after the bracket that closes the one at `at`.
function closing(source, at) {
    var depth = 0

    for (var i = at; i < source.length; ++i) {
        var to = textEnd(source, i)
        if (to >= 0) {
            i = to - 1
            continue
        }
        if ("([{".indexOf(source[i]) >= 0)
            ++depth
        else if (")]}".indexOf(source[i]) >= 0 && --depth === 0)
            return i + 1
    }

    return source.length
}

// "a, b(c, d)" -> ["a", "b(c, d)"]; also at ";" for tables.
function split(source, separators) {
    var out = []
    var from = 0

    for (var i = 0; i < source.length; ++i) {
        var to = textEnd(source, i)
        if (to >= 0) {
            i = to - 1
        } else if ("([{".indexOf(source[i]) >= 0) {
            i = closing(source, i) - 1
        } else if (separators.indexOf(source[i]) >= 0) {
            out.push(source.slice(from, i))
            from = i + 1
        }
    }

    out.push(source.slice(from))
    return out.map(function (s) { return s.trim() }).filter(function (s) { return s !== "" })
}

function unquoted(source) {
    var long = /^\[(=*)\[\n?/.exec(source)

    if (long)
        return source.slice(long[0].length, source.length - long[1].length - 2)

    return source.slice(1, -1).replace(/\\(\d{1,3}|x[0-9a-fA-F]{2}|z\s*|[\s\S])/g, function (_, c) {
        if (/^\d/.test(c)) return String.fromCharCode(Number(c))
        if (/^x../.test(c)) return String.fromCharCode(parseInt(c.slice(1), 16))
        if (c[0] === "z") return ""
        return { n: "\n", t: "\t", r: "\r", a: "\x07", b: "\b", f: "\f", v: "\v" }[c] || c
    })
}

// The value of `source`: a text, number, true, false, a list or a table of
// those; undefined when it needs a real Lua.
function value(source, known) {
    var s = source.trim()
    var joined = join(s, known)

    if (joined !== undefined)
        return joined
    if (s === "true" || s === "false")
        return s === "true"
    if (/^-?(\d+\.?\d*|\.\d+)$/.test(s))
        return Number(s)
    if (s[0] === "{" && closing(s, 0) === s.length)
        return table(s, known)
    if (/^\(/.test(s) && closing(s, 0) === s.length)
        return value(s.slice(1, -1), known)
    if (/^[A-Za-z_][\w.]*$/.test(s) && Object.prototype.hasOwnProperty.call(known.names, s))
        return known.names[s]

    // Another variable stays a variable: $NAME, as in hyprland.conf.
    var env = /^os\.getenv\s*\(\s*["'](\w+)["']\s*\)$/.exec(s)
    if (env)
        return env[1] === "HOME" ? known.home : "$" + env[1]

    var ends = /^tostring\s*(\(.*\))$/.exec(s)
    if (ends) {
        var inner = value(ends[1], known)
        return inner === undefined || typeof inner === "object" ? undefined : String(inner)
    }

    return undefined
}

// One text, or several with ".." between them.
function join(s, known) {
    var end = textEnd(s, 0)

    if (end === s.length && s !== "")
        return unquoted(s)

    var parts = []
    var from = 0

    for (var i = 0; i < s.length; ++i) {
        var to = textEnd(s, i)
        if (to >= 0) {
            i = to - 1
        } else if ("([{".indexOf(s[i]) >= 0) {
            i = closing(s, i) - 1
        } else if (s[i] === "." && s[i + 1] === ".") {
            parts.push(s.slice(from, i))
            from = i += 2
            --i
        }
    }

    if (parts.length === 0)
        return undefined

    parts.push(s.slice(from))

    var out = ""

    for (var j = 0; j < parts.length; ++j) {
        var v = value(parts[j], known)
        if (v === undefined || typeof v === "object")
            return undefined
        out += String(v)
    }

    return out
}

// { "a", "b" } -> ["a", "b"]; { a = 1, ["b"] = 2 } -> { a: 1, b: 2 }. A field
// that cannot be read is left out, and `unread` is set.
function table(s, known) {
    var list = []
    var fields = {}

    split(s.slice(1, -1), ",;").forEach(function (item) {
        var named = /^([A-Za-z_]\w*)\s*=(?!=)\s*([\s\S]+)$/.exec(item)
        var quoted = named ? null : /^\[\s*(["'])([^"'\]]*)\1\s*\]\s*=\s*([\s\S]+)$/.exec(item)
        var v = value(named ? named[2] : quoted ? quoted[3] : item, known)

        if (v === undefined)
            known.unread = true
        else if (named || quoted)
            fields[named ? named[1] : quoted[2]] = v
        else
            list.push(v)
    })

    return list.length > 0 ? list : fields
}

// Every call of `name` in the text: [{ at, end, args: [source] }].
function calls(source, name) {
    var out = []
    var find = new RegExp("(^|[^\\w.])" + name.replace(/\./g, "\\.") + "\\s*(?=[({\"'\\[])", "g")
    var m

    while ((m = find.exec(source)) !== null) {
        var at = find.lastIndex
        var end = source[at] === "(" || source[at] === "{" ? closing(source, at) : textEnd(source, at)
        var inside = source[at] === "(" ? source.slice(at + 1, end - 1) : source.slice(at, end)

        out.push({ at: m.index, end: end, args: split(inside, ",") })
    }

    return out
}

// The names a file gives a text, a number or a table: `local terminal = "kitty"`.
function learn(source, known) {
    var find = /(^|[\n;]|\blocal\s)\s*([A-Za-z_][\w.]*)\s*=(?!=)\s*/g
    var m

    while ((m = find.exec(source)) !== null) {
        var from = find.lastIndex
        var to = from

        // Up to the end of the line that ends the expression.
        for (; to < source.length; ++to) {
            var text = textEnd(source, to)
            if (text >= 0) {
                to = text - 1
            } else if ("([{".indexOf(source[to]) >= 0) {
                to = closing(source, to) - 1
            } else if (source[to] === ";" || source[to] === "\n" && !/^\s*\.\./.test(source.slice(to)) && !/\.\.\s*$/.test(source.slice(from, to))) {
                break
            }
        }

        var v = value(source.slice(from, to), known)
        if (v !== undefined) {
            known.names[m[2]] = v
            if (typeof v === "object" && !Array.isArray(v))
                Object.keys(v).forEach(function (key) { known.names[m[2] + "." + key] = v[key] })
        }
    }
}

// The loops that go through a list or a table: [{ at, end, key, item, over }].
function loops(source, known) {
    var out = []
    var find = /\bfor\s+(\w+)\s*(?:,\s*(\w+)\s*)?in\s+(ipairs|pairs)\s*(?=\()/g
    var m

    while ((m = find.exec(source)) !== null) {
        var at = find.lastIndex
        var close = closing(source, at)
        var over = value(source.slice(at + 1, close - 1), known)

        if (over === undefined || typeof over !== "object")
            continue

        // The end of the body: `do ... end` with the blocks inside counted.
        var depth = 0
        var end = source.length
        var word = /\b(do|then|function|repeat|end|until|elseif)\b/g
        word.lastIndex = close
        for (var w; (w = word.exec(source)) !== null;) {
            if (w[1] === "elseif" || w[1] === "end" || w[1] === "until") --depth
            else ++depth
            if (depth <= 0 && w[1] !== "elseif") { end = w.index; break }
        }

        out.push({ at: close, end: end, key: m[1], item: m[2] || "", over: over })
    }

    return out
}

// Calls `use` with what is known inside the loop around `at`, once a round;
// once with the names of the file when there is no loop.
function rounds(at, all, known, use) {
    var loop = all.filter(function (l) { return at >= l.at && at < l.end })[0]

    if (!loop) {
        use(known)
        return
    }

    Object.keys(loop.over).forEach(function (key) {
        var names = Object.assign({}, known.names)
        names[loop.key] = Array.isArray(loop.over) ? Number(key) + 1 : key
        if (loop.item !== "")
            names[loop.item] = loop.over[key]
        use({ home: known.home, names: names })
    })
}

function shown(source) {
    return source.replace(/\s+/g, " ").trim().slice(0, 160)
}

function readLua(text, known, out) {
    var source = withoutComments(text)

    learn(source, known)

    var around = loops(source, known)

    calls(source, "hl.env").forEach(function (call) {
        rounds(call.at, around, known, function (now) {
            var name = value(call.args[0] || "", now)
            var v = value(call.args[1] || "", now)

            if (typeof name === "string" && v !== undefined && typeof v !== "object")
                out.environment.push(Object.assign({ name: name, value: String(v) }, value(call.args[2] || "", now) === true ? { dbus: true } : {}))
            else
                out.unread.push(shown(source.slice(call.at, call.end)))
        })
    })

    // Started once with Hyprland, or each time the config is read; not what a
    // shortcut, a timer or another event starts.
    var events = calls(source, "hl.on").map(function (c) { return { at: c.at, end: c.end, start: value(c.args[0] || "", known) === "hyprland.start" } })
        .concat(calls(source, "hl.bind").concat(calls(source, "hl.timer")).map(function (c) { return { at: c.at, end: c.end, start: false } }))

    calls(source, "hl.exec_cmd").forEach(function (call) {
        if (events.some(function (e) { return call.at >= e.at && call.at < e.end && !e.start }))
            return

        rounds(call.at, around, known, function (now) {
            var command = value(call.args[0] || "", now)

            if (typeof command === "string")
                out.commands.push(command)
            else
                out.unread.push(shown(source.slice(call.at, call.end)))
        })
    })

    calls(source, "hl.monitor").forEach(function (call) {
        rounds(call.at, around, known, function (now) {
            var screen = value(call.args[0] || "", now)

            if (screen && typeof screen === "object" && !Array.isArray(screen) && typeof screen.output === "string")
                out.screens.push(screenOf(screen.output, screen))
            else
                out.unread.push(shown(source.slice(call.at, call.end)))
        })
    })

    KEYBOARD.forEach(function (name) {
        var find = new RegExp("(?:^|[\\s{,;])" + name + "\\s*=\\s*", "g")

        for (var m; (m = find.exec(source)) !== null;) {
            var v = value(split(source.slice(find.lastIndex).split(/[\n}]/)[0], ",;")[0] || "", known)
            if (v !== undefined && typeof v !== "object")
                out.keyboard[name] = v
        }
    })
}

// =================================
// HYPRLAND.CONF
// =================================

function readConf(text, known, out) {
    var inside = []

    // "##" is a "#" that starts no comment.
    text.split("\n").forEach(function (raw) {
        var line = raw.replace(/##/g, "\x01").replace(/#.*$/, "").replace(/\x01/g, "#").trim()

        if (line === "")
            return

        if (line === "}") {
            var closed = inside.pop()
            if (closed && closed.name === "monitorv2" && typeof closed.fields.output === "string")
                out.screens.push(screenOf(closed.fields.output, closed.fields))
            return
        }

        var block = /^([\w:\-]+)\s*(?:\[[^\]]*\])?\s*\{$/.exec(line)
        if (block) {
            inside.push({ name: block[1], fields: {} })
            return
        }

        var at = line.indexOf("=")
        if (at < 0)
            return

        var key = line.slice(0, at).trim()
        var given = line.slice(at + 1).trim()

        // $name, the longest that fits, from what stands further up.
        Object.keys(known.vars).sort(function (a, b) { return b.length - a.length }).forEach(function (name) {
            given = given.split("$" + name).join(known.vars[name])
        })

        if (key[0] === "$") {
            known.vars[key.slice(1)] = given
            return
        }

        var here = inside.map(function (b) { return b.name }).join(":")

        if (inside.length > 0)
            inside[inside.length - 1].fields[key] = given

        var full = here !== "" ? here + ":" + key : key

        if (KEYBOARD.indexOf(full.replace(/^input:/, "")) >= 0 && /^input:/.test(full))
            out.keyboard[full.slice(6)] = given
        else if (here !== "")
            return
        else if (key === "env" || key === "envd") {
            var comma = given.indexOf(",")
            if (comma > 0)
                out.environment.push(Object.assign({ name: given.slice(0, comma).trim(), value: given.slice(comma + 1).trim() }, key === "envd" ? { dbus: true } : {}))
        } else if (key === "exec-once" || key === "exec" || key === "execr-once" || key === "execr") {
            out.commands.push(given.replace(/^\[[^\]]*\]\s*/, ""))
        } else if (key === "monitor") {
            out.screens.push(confScreen(given))
        }
    })
}

// "DP-1, 1920x1080@60, 0x0, 1, transform, 1, vrr, 1"
function confScreen(text) {
    var p = text.split(",").map(function (s) { return s.trim() })

    if (p[1] === "disable" || p[1] === "disabled")
        return screenOf(p[0], { disabled: true })

    var fields = { mode: p[1], position: p[2], scale: p[3] }

    for (var i = 4; i + 1 < p.length; i += 2)
        fields[p[i]] = p[i + 1]

    return screenOf(p[0], fields)
}

// =================================
// BOTH
// =================================

var KEYBOARD = ["kb_layout", "kb_variant", "kb_model", "kb_options", "kb_rules", "kb_file", "numlock_by_default", "repeat_rate", "repeat_delay"]

function screenOf(output, fields) {
    var number = function (v) { return v === undefined || v === "" ? undefined : Number(v) }

    return {
        output: output.trim(),
        rule: Displays.cleanRule({
            mode: fields.mode === undefined ? undefined : String(fields.mode),
            position: fields.position === undefined ? undefined : String(fields.position),
            scale: number(fields.scale),
            transform: number(fields.transform),
            vrr: fields.vrr === true ? 1 : fields.vrr === false ? 0 : number(fields.vrr),
            bitdepth: number(fields.bitdepth),
            mirror: fields.mirror,
            disabled: fields.disabled === true || fields.disabled === "true" || fields.disabled === "1"
        })
    }
}

// What the files say: { environment: [{ name, value, dbus? }], commands: [text],
// screens: [{ output, rule }], keyboard: { kb_layout: ... }, unread: [text] }.
// The last value of a variable counts, as in Hyprland.
function read(files, home) {
    var out = { environment: [], commands: [], screens: [], keyboard: {}, unread: [] }
    var known = { home: home, names: {}, vars: { HOME: home } }

    files.forEach(function (file) {
        if (/\.lua$/.test(file.path))
            readLua(file.text, known, out)
        else
            readConf(file.text, known, out)
    })

    var last = {}
    out.environment.forEach(function (e) { last[e.name] = e })
    out.environment = Object.keys(last).map(function (name) { return last[name] })
    out.commands = out.commands.filter(function (c, i) { return c.trim() !== "" && out.commands.indexOf(c) === i })
    out.unread = out.unread.filter(function (c, i) { return out.unread.indexOf(c) === i })

    return out
}
