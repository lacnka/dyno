.pragma library
.import "XkbRegistry.js" as XkbRegistry

// The system language and region formats (systemd-localed, `localectl`) and
// the spell-checking dictionaries on this computer. Pure and unit-tested
// (tests/unit/locales.test.cjs); LanguageManager.qml runs the commands.

// Every variable `localectl set-locale` accepts.
var VARIABLES = ["LANG", "LANGUAGE", "LC_CTYPE", "LC_NUMERIC", "LC_TIME", "LC_COLLATE", "LC_MONETARY",
                 "LC_MESSAGES", "LC_PAPER", "LC_NAME", "LC_ADDRESS", "LC_TELEPHONE",
                 "LC_MEASUREMENT", "LC_IDENTIFICATION"]

// The categories set together by "Formats".
var FORMAT_KEYS = ["LC_TIME", "LC_NUMERIC", "LC_MONETARY", "LC_MEASUREMENT", "LC_PAPER"]

// A locale name: C, POSIX or language[_TERRITORY][.codeset][@modifier].
function isLocaleName(name) {
    return /^(?:C|POSIX|C\.UTF-8|C\.utf8|[a-z]{2,3}(?:_[A-Z]{2}|_[0-9]{3})?(?:\.[A-Za-z0-9-]{1,20})?(?:@[a-z0-9]{1,20})?)$/.test(String(name || ""))
}

// "de_DE.UTF-8@euro" -> { language: "de", territory: "DE", codeset: "UTF-8", modifier: "euro" }.
function parts(name) {
    var m = /^([a-zA-Z]+)(?:_([A-Z0-9]+))?(?:\.([^@]+))?(?:@(.+))?$/.exec(String(name || ""))
    if (!m)
        return { language: "", territory: "", codeset: "", modifier: "" }
    return { language: m[1], territory: m[2] || "", codeset: m[3] || "", modifier: m[4] || "" }
}

// The English name of a locale's language ("German"); the code itself when unknown.
function languageLabel(name) {
    var p = parts(name)
    if (p.language === "C" || p.language === "POSIX")
        return "Computer default (C)"
    return XkbRegistry.languageName(p.language) || p.language
}

// `localectl status` -> { LANG: "en_US.UTF-8", LC_TIME: ..., keymap, x11Layout }.
function parseStatus(text) {
    var out = {}
    var lines = String(text || "").split("\n")
    var inLocale = false

    for (var i = 0; i < lines.length; i++) {
        var line = lines[i]
        var head = /^\s*System Locale:\s*(.*)$/.exec(line)
        var item = null

        if (head) {
            inLocale = true
            item = head[1]
        } else if (inLocale && /^\s+[A-Z_]+=/.test(line) && !/:/.test(line.split("=")[0])) {
            item = line.trim()
        } else {
            inLocale = false
            var keymap = /^\s*VC Keymap:\s*(.*)$/.exec(line)
            if (keymap) out.keymap = keymap[1].trim()
            var layout = /^\s*X11 Layout:\s*(.*)$/.exec(line)
            if (layout) out.x11Layout = layout[1].trim()
            continue
        }

        var kv = /^([A-Z_]+)=(.*)$/.exec(String(item).trim())
        if (kv && VARIABLES.indexOf(kv[1]) >= 0)
            out[kv[1]] = kv[2].trim()
    }

    return out
}

// `localectl list-locales` -> the valid names, sorted, without duplicates.
function parseList(text) {
    var seen = {}
    var out = []
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var name = lines[i].trim()
        if (name !== "" && isLocaleName(name) && !seen[name]) {
            seen[name] = true
            out.push(name)
        }
    }
    out.sort()
    return out
}

// The locales as dropdown options, by language name: [{ value, label }].
function options(names) {
    return (names || []).map(function (n) {
        var p = parts(n)
        var label = languageLabel(n)
        var extra = [p.territory, p.codeset && p.codeset.toUpperCase() !== "UTF-8" && p.codeset.toLowerCase() !== "utf8" ? p.codeset : "", p.modifier].filter(function (x) { return x !== "" })
        return { value: n, label: extra.length > 0 ? label + " (" + extra.join(", ") + ")" : label }
    }).sort(function (a, b) { return a.label.localeCompare(b.label) })
}

// The arguments of `localectl set-locale`: every variable that stays set
// (localectl clears the ones it is not given) with `changes` applied; an
// empty value removes it. null when a value is not a locale name.
function setLocaleArgs(current, changes) {
    var values = {}
    var key
    for (key in (current || {}))
        if (VARIABLES.indexOf(key) >= 0 && current[key])
            values[key] = String(current[key])
    for (key in (changes || {})) {
        if (VARIABLES.indexOf(key) < 0)
            return null
        if (changes[key] === "" || changes[key] === null || changes[key] === undefined)
            delete values[key]
        else
            values[key] = String(changes[key])
    }

    var args = []
    for (var i = 0; i < VARIABLES.length; i++) {
        var name = VARIABLES[i]
        if (values[name] === undefined)
            continue
        if (name === "LANGUAGE") {
            // A colon-separated list of language names.
            if (!/^[A-Za-z_@.:-]{1,100}$/.test(values[name]))
                return null
        } else if (!isLocaleName(values[name])) {
            return null
        }
        args.push(name + "=" + values[name])
    }
    return args.length > 0 && values.LANG !== undefined ? args : null
}

// What localectl says on failure, for a person: the polkit agent case first.
function errorMessage(stderr) {
    var text = String(stderr || "").trim()
    if (/Interactive authentication required|not authorized|Access denied|Permission denied/i.test(text))
        return "Changing the system language needs an administrator password, and no password window could be shown. Start a polkit agent (for example hyprpolkitagent) and try again."
    if (/Failed to connect to bus|org\.freedesktop\.locale1/i.test(text))
        return "The system language service (systemd-localed) is not available."
    if (/not installed|Locale .* not installed/i.test(text))
        return "That language is not installed on this computer."
    return text !== "" ? text.split("\n")[0] : "Unable to change the system language."
}

// A listing of the hunspell/myspell dictionary folders -> the dictionaries:
// [{ file: "de_DE_frami", language: "de", territory: "DE", label }].
function parseDictionaries(listing) {
    var seen = {}
    var out = []
    var lines = String(listing || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var m = /^(([a-z]{2,3})(?:[_-]([A-Z]{2}))?[A-Za-z0-9_-]*)\.dic$/.exec(lines[i].trim())
        // hyph_*.dic are hyphenation patterns, not spelling dictionaries.
        if (!m || seen[m[1]] || m[1].indexOf("hyph") === 0)
            continue
        seen[m[1]] = true
        var label = XkbRegistry.languageName(m[2]) || m[2]
        out.push({ file: m[1], language: m[2], territory: m[3] || "", label: m[3] ? label + " (" + m[3] + ")" : label })
    }
    out.sort(function (a, b) { return a.label.localeCompare(b.label) })
    return out
}

// Which of `languages` (names, "German") have no dictionary.
function languagesWithoutDictionary(languages, dictionaries) {
    var have = {}
    for (var i = 0; i < (dictionaries || []).length; i++)
        have[XkbRegistry.languageName(dictionaries[i].language)] = true
    var out = []
    for (var j = 0; j < (languages || []).length; j++)
        if (languages[j] && !have[languages[j]] && out.indexOf(languages[j]) < 0)
            out.push(languages[j])
    return out
}
