.pragma library
.import "KeysymNames.js" as KeysymNames

// What every key of a keyboard layout types, read from xkeyboard-config's
// symbols files (/usr/share/X11/xkb/symbols/<file>), for the keyboard picture
// in Settings. Pure and unit-tested (tests/unit/xkb-symbols.test.cjs).
//
// resolve("de(nodeadkeys)", files) follows the layout's `include`s through
// `files` ({ "de": text, "latin": text, ... }); files it still needs are
// listed in `missing`, so the caller reads them and asks again.

// Files that only move modifiers, the keypad or special keys around: the
// picture does not show those keys, so they are never read.
var SKIPPED_FILES = ["level3", "level5", "kpdl", "keypad", "pc", "inet", "altwin", "ctrl",
                     "capslock", "compose", "shift", "nbsp", "group", "srvr_ctrl", "terminate",
                     "lv3", "lv5", "parens", "keypad_comma"]

var MAX_DEPTH = 12

// A symbols file name ("latin", "sun_vndr/de"): letters, digits, _ - and
// one level of folder, never "..".
function isFileName(name) {
    return /^[a-z0-9_-]+(\/[a-z0-9_-]+)?$/i.test(String(name || ""))
}

function stripComments(text) {
    return String(text || "")
        .replace(/\/\*[\s\S]*?\*\//g, " ")
        .replace(/\/\/[^\n]*/g, " ")
        .replace(/#[^\n]*/g, " ")
}

// A symbols file -> { defaultName, sections: { name: [statements] } }.
// A statement is { kind: "include", spec, mode } or
// { kind: "key", key: "AE01", syms: ["q", "Q", ...], mode }.
function parseFile(text) {
    var src = stripComments(text)
    var result = { defaultName: "", sections: {} }
    var explicitDefault = false
    var re = /((?:[a-z_]+\s+)*)xkb_symbols\s+"([^"]+)"\s*\{/gi
    var m

    while ((m = re.exec(src)) !== null) {
        var name = m[2]
        var start = re.lastIndex
        var depth = 1
        var i = start
        while (i < src.length && depth > 0) {
            var c = src[i]
            if (c === "{") depth++
            else if (c === "}") depth--
            i++
        }
        var body = src.slice(start, i - 1)
        re.lastIndex = i

        // The section marked `default`, else the first one.
        if (/\bdefault\b/.test(m[1]) && !explicitDefault) {
            result.defaultName = name
            explicitDefault = true
        } else if (result.defaultName === "") {
            result.defaultName = name
        }

        result.sections[name] = parseBody(body)
    }

    return result
}

function parseBody(body) {
    var statements = []
    var re = /(?:\b(include|augment|override|replace)\s+"([^"]*)")|(?:\b(?:(replace|override|augment)\s+)?key\s+<([A-Z0-9a-z+-]+)>\s*\{([\s\S]*?)\}\s*;)/g
    var m

    while ((m = re.exec(body)) !== null) {
        if (m[2] !== undefined && m[1] !== undefined) {
            var mode = m[1] === "include" ? "override" : m[1]
            // "a+b" includes both in turn, "a|b" augments with b.
            var parts = String(m[2]).split(/(?=[+|])/)
            for (var p = 0; p < parts.length; p++) {
                var part = parts[p]
                var partMode = mode
                if (part[0] === "|") { partMode = "augment"; part = part.slice(1) }
                else if (part[0] === "+") part = part.slice(1)
                if (part.trim() !== "")
                    statements.push({ kind: "include", spec: part.trim(), mode: partMode })
            }
            continue
        }

        var syms = firstGroup(m[5])
        if (syms !== null)
            statements.push({ kind: "key", key: m[4], syms: syms, mode: m[3] || "override" })
    }

    return statements
}

// The keysyms of the first group of a key body: "[ a, A ]", "symbols[Group1] = [ a, A ]".
function firstGroup(body) {
    var text = String(body)
    var explicit = /symbols\s*\[\s*group1\s*\]\s*=\s*\[([^\]]*)\]/i.exec(text)
    var m = explicit || /\[([^\]]*)\]/.exec(text.replace(/\w+\s*\[\s*\w+\s*\]\s*=\s*"[^"]*"/g, ""))
    if (!m)
        return null
    return m[1].split(",").map(function (s) { return s.trim() })
}

// "latin(type4)" -> { file: "latin", section: "type4" }.
function splitInclude(spec) {
    var m = /^([^()\s]+)(?:\(([^)]*)\))?(?::\d+)?$/.exec(String(spec || "").trim())
    return m ? { file: m[1], section: m[2] || "" } : { file: "", section: "" }
}

// "de(nodeadkeys)" with `files` (file name -> text) ->
// { keys: { AE01: [syms by level] }, missing: [file names to read], name }.
function resolve(spec, files) {
    var keys = {}
    var missing = []
    var name = ""
    var cache = {}

    function parsed(file) {
        if (cache[file] === undefined)
            cache[file] = files && typeof files[file] === "string" ? parseFile(files[file]) : null
        return cache[file]
    }

    function apply(statement) {
        var old = keys[statement.key]
        if (!old || statement.mode === "replace") {
            keys[statement.key] = statement.syms.map(function (sym) { return sym === "any" ? "" : sym })
            return
        }
        var next = old.slice()
        for (var i = 0; i < statement.syms.length; i++) {
            var sym = statement.syms[i]
            // "any" keeps what the level had; so does an empty place.
            if (sym === "" || sym === "any" || sym === "NoSymbol" && statement.mode !== "override")
                continue
            if (statement.mode === "augment" && next[i] !== undefined && next[i] !== "" && next[i] !== "NoSymbol")
                continue
            next[i] = sym
        }
        keys[statement.key] = next
    }

    function walk(file, section, depth, mode) {
        if (depth > MAX_DEPTH || !isFileName(file) || SKIPPED_FILES.indexOf(file) >= 0)
            return
        var data = parsed(file)
        if (data === null) {
            if (missing.indexOf(file) < 0)
                missing.push(file)
            return
        }
        var sectionName = section || data.defaultName
        var statements = data.sections[sectionName]
        if (!statements)
            return
        for (var i = 0; i < statements.length; i++) {
            var s = statements[i]
            if (s.kind === "include") {
                var inc = splitInclude(s.spec)
                walk(inc.file, inc.section, depth + 1, mode === "augment" ? "augment" : s.mode)
            } else {
                apply(mode === "augment" ? { key: s.key, syms: s.syms, mode: "augment" } : s)
            }
        }
        if (depth === 0) {
            var nm = /name\s*\[\s*group1\s*\]\s*=\s*"([^"]*)"/i.exec(stripComments(files[file]).split(/xkb_symbols\s+"/i)
                .filter(function (chunk) { return chunk.indexOf(sectionName + "\"") === 0 })[0] || "")
            name = nm ? nm[1] : ""
        }
    }

    var parts = splitInclude(spec)
    walk(parts.file, parts.section, 0, "override")
    return { keys: keys, missing: missing, name: name }
}

// Spacing forms of the dead keys, shown on a key cap.
var DEAD = {
    dead_grave: "`", dead_acute: "´", dead_circumflex: "^", dead_tilde: "~", dead_perispomeni: "~",
    dead_macron: "¯", dead_breve: "˘", dead_abovedot: "˙", dead_diaeresis: "¨", dead_abovering: "˚",
    dead_doubleacute: "˝", dead_caron: "ˇ", dead_cedilla: "¸", dead_ogonek: "˛", dead_iota: "ͺ",
    dead_belowdot: "̣", dead_hook: "̉", dead_horn: "̛", dead_stroke: "/", dead_abovecomma: "̓",
    dead_abovereversedcomma: "̔", dead_doublegrave: "̏", dead_belowring: "˳", dead_belowmacron: "ˍ",
    dead_belowcircumflex: "̭", dead_belowtilde: "˷", dead_belowbreve: "̮", dead_belowdiaeresis: "̤",
    dead_invertedbreve: "̑", dead_belowcomma: ",", dead_currency: "¤", dead_greek: "µ",
    dead_lowline: "_", dead_aboveverticalline: "ˈ", dead_belowverticalline: "ˌ", dead_longsolidusoverlay: "/",
    dead_a: "a", dead_e: "e", dead_i: "i", dead_o: "o", dead_u: "u", dead_schwa: "ə", dead_hamza: "ء"
}

// Names of a few keysyms that type nothing visible but have a meaning.
var NAMED = {
    space: "␣", nobreakspace: "⍽", ISO_Level3_Shift: "AltGr", Multi_key: "Compose",
    ISO_Next_Group: "⇮", Mode_switch: "AltGr", BackSpace: "⌫", Tab: "⇥", Return: "⏎", Escape: "Esc"
}

// What a keysym shows on a key cap: { text, dead, name }; text "" when it
// types nothing the picture can show.
function symbolText(sym) {
    var s = String(sym || "").trim()
    if (s === "" || s === "NoSymbol" || s === "VoidSymbol")
        return { text: "", dead: false, name: s }

    if (DEAD[s] !== undefined)
        return { text: DEAD[s], dead: true, name: s }
    if (/^dead_/.test(s))
        return { text: "◌", dead: true, name: s }
    if (NAMED[s] !== undefined)
        return { text: NAMED[s], dead: false, name: s }

    var code = -1
    if (s.length === 1)
        code = s.charCodeAt(0)
    else if (/^U[0-9A-Fa-f]{4,6}$/.test(s))
        code = parseInt(s.slice(1), 16)
    else if (/^0x0*1[0-9A-Fa-f]{6}$/.test(s))
        code = parseInt(s, 16) - 0x1000000
    else if (/^0x[0-9A-Fa-f]{1,4}$/.test(s) && parseInt(s, 16) >= 0x20 && parseInt(s, 16) <= 0xff)
        code = parseInt(s, 16)
    else
        code = KeysymNames.codepointOf(s)

    // Control and invisible formatting characters (direction marks, joiners)
    // show nothing.
    if (code < 0x20 || code > 0x10ffff || (code >= 0x7f && code < 0xa0)
            || (code >= 0x200b && code <= 0x200f) || (code >= 0x202a && code <= 0x202e)
            || (code >= 0x2060 && code <= 0x206f) || code === 0xfeff)
        return { text: "", dead: false, name: s }

    return { text: String.fromCodePoint(code), dead: false, name: s }
}

// The main block of a keyboard: rows of { id, width } in key units. "iso"
// has the extra key next to the left Shift and an L-shaped Enter; "ansi"
// has neither. Keys without an id are drawn blank with their label.
var KEY_ROWS = {
    ansi: [
        ["TLDE", "AE01", "AE02", "AE03", "AE04", "AE05", "AE06", "AE07", "AE08", "AE09", "AE10", "AE11", "AE12", ["BKSP", 2, "⌫"]],
        [["TAB", 1.5, "Tab"], "AD01", "AD02", "AD03", "AD04", "AD05", "AD06", "AD07", "AD08", "AD09", "AD10", "AD11", "AD12", ["BKSL", 1.5]],
        [["CAPS", 1.75, "Caps"], "AC01", "AC02", "AC03", "AC04", "AC05", "AC06", "AC07", "AC08", "AC09", "AC10", "AC11", ["RTRN", 2.25, "Enter"]],
        [["LFSH", 2.25, "Shift"], "AB01", "AB02", "AB03", "AB04", "AB05", "AB06", "AB07", "AB08", "AB09", "AB10", ["RTSH", 2.75, "Shift"]],
        [["LCTL", 1.25, "Ctrl"], ["LWIN", 1.25, "Super"], ["LALT", 1.25, "Alt"], ["SPCE", 6.25, ""], ["RALT", 1.25, "AltGr"], ["RWIN", 1.25, "Super"], ["MENU", 1.25, "Menu"], ["RCTL", 1.25, "Ctrl"]]
    ],
    iso: [
        ["TLDE", "AE01", "AE02", "AE03", "AE04", "AE05", "AE06", "AE07", "AE08", "AE09", "AE10", "AE11", "AE12", ["BKSP", 2, "⌫"]],
        [["TAB", 1.5, "Tab"], "AD01", "AD02", "AD03", "AD04", "AD05", "AD06", "AD07", "AD08", "AD09", "AD10", "AD11", "AD12", ["RTRN", 1.5, "Enter"]],
        [["CAPS", 1.75, "Caps"], "AC01", "AC02", "AC03", "AC04", "AC05", "AC06", "AC07", "AC08", "AC09", "AC10", "AC11", "BKSL", ["RTRN2", 1.25, ""]],
        [["LFSH", 1.25, "Shift"], "LSGT", "AB01", "AB02", "AB03", "AB04", "AB05", "AB06", "AB07", "AB08", "AB09", "AB10", ["RTSH", 2.75, "Shift"]],
        [["LCTL", 1.25, "Ctrl"], ["LWIN", 1.25, "Super"], ["LALT", 1.25, "Alt"], ["SPCE", 6.25, ""], ["RALT", 1.25, "AltGr"], ["RWIN", 1.25, "Super"], ["MENU", 1.25, "Menu"], ["RCTL", 1.25, "Ctrl"]]
    ]
}

// The picture's rows: [[{ id, width, special, label, levels: [{ text, dead, name }] x4 }]].
// Character keys show what their four levels type (plain, Shift, AltGr,
// Shift+AltGr); the other keys show their label.
function rows(keys, form) {
    var plan = KEY_ROWS[form === "ansi" ? "ansi" : "iso"]
    var out = []
    for (var r = 0; r < plan.length; r++) {
        var row = []
        for (var k = 0; k < plan[r].length; k++) {
            var item = plan[r][k]
            // A string, or [id, width] without a label, is a character key.
            if (typeof item === "string" || item[2] === undefined) {
                var id = typeof item === "string" ? item : item[0]
                var syms = (keys && keys[id]) || []
                var levels = []
                for (var l = 0; l < 4; l++)
                    levels.push(symbolText(syms[l]))
                // A letter whose Shift level is just its capital shows once.
                row.push({ id: id, width: typeof item === "string" ? 1 : item[1], special: false, label: "", levels: levels })
            } else {
                row.push({ id: item[0], width: item[1], special: true, label: item[2] === undefined ? "" : item[2], levels: [] })
            }
        }
        out.push(row)
    }
    return out
}

// True when a key's Shift level is just the capital of its plain level, so
// the cap shows one letter (as printed keyboards do).
function isCaseOnly(levels) {
    if (!levels || levels.length < 2)
        return false
    var a = levels[0].text
    var b = levels[1].text
    return a !== "" && b !== "" && a !== b && a.toUpperCase() === b && a.toLowerCase() === a
}

// Every dead key of a layout, for the "accents" note: [{ key, level, name, text }].
function deadKeys(keys) {
    var out = []
    var ids = Object.keys(keys || {}).sort()
    for (var i = 0; i < ids.length; i++) {
        var syms = keys[ids[i]]
        for (var l = 0; l < Math.min(4, syms.length); l++) {
            var t = symbolText(syms[l])
            if (t.dead)
                out.push({ key: ids[i], level: l, name: t.name, text: t.text })
        }
    }
    return out
}

// The character keys of a resolved layout that type something at `level`.
function typedCount(keys, level) {
    var n = 0
    for (var id in keys)
        if (symbolText((keys[id] || [])[level]).text !== "")
            n++
    return n
}

// The keyboard form to show first: ANSI for the US layouts, ISO for the rest.
function defaultForm(spec) {
    var file = splitInclude(spec).file
    return file === "us" || file === "ca" && splitInclude(spec).section === "eng" ? "ansi" : "iso"
}
