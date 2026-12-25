.pragma library
.import "XkbRegistry.js" as XkbRegistry

// Input methods (fcitx5) for languages that need more than a keyboard
// layout: Chinese, Japanese, Korean, Vietnamese, ... fcitx5 is driven over
// D-Bus (org.fcitx.Fcitx5 /controller, interface org.fcitx.Fcitx.Controller1,
// see fcitx5 src/modules/dbus/dbusmodule.cpp) with `busctl --user --json=short`.
// Pure and unit-tested (tests/unit/fcitx.test.cjs).

var SERVICE = "org.fcitx.Fcitx5"
var PATH = "/controller"
var INTERFACE = "org.fcitx.Fcitx.Controller1"

// The command for one method call; `signature` and `args` only for methods
// that take arguments.
function call(method, signature, args) {
    var cmd = ["busctl", "--user", "--json=short", "call", SERVICE, PATH, INTERFACE, String(method)]
    if (signature)
        cmd.push(String(signature))
    for (var i = 0; i < (args || []).length; i++)
        cmd.push(String(args[i]))
    return cmd
}

// busctl's JSON answer -> its values (an array), or null.
function values(text) {
    try {
        var v = JSON.parse(String(text || ""))
        if (v && Array.isArray(v.data))
            return v.data
        if (Array.isArray(v))
            return v
    } catch (e) {
    }
    return null
}

// AvailableInputMethods ("a(ssssssb)") -> [{ name, label, nativeName, icon,
// shortLabel, language, languageName, configurable, keyboard }], by label.
function inputMethods(data) {
    var list = data && Array.isArray(data[0]) ? data[0] : []
    var out = []
    for (var i = 0; i < list.length; i++) {
        var e = list[i]
        if (!Array.isArray(e) || e.length < 7 || typeof e[0] !== "string" || e[0] === "")
            continue
        var lang = String(e[5] || "")
        out.push({
            name: e[0], label: String(e[1] || e[0]), nativeName: String(e[2] || ""), icon: String(e[3] || ""),
            shortLabel: String(e[4] || ""), language: lang,
            languageName: XkbRegistry.languageName(lang.split(/[_-]/)[0]) || lang,
            configurable: e[6] === true, keyboard: e[0].indexOf("keyboard-") === 0
        })
    }
    out.sort(function (a, b) { return a.label.localeCompare(b.label) })
    return out
}

// InputMethodGroupInfo ("sa(ss)") -> { defaultLayout, items: [{ name, layout }] }.
function groupInfo(data) {
    if (!data || data.length < 2 || !Array.isArray(data[1]))
        return { defaultLayout: "", items: [] }
    var items = []
    for (var i = 0; i < data[1].length; i++) {
        var e = data[1][i]
        if (Array.isArray(e) && typeof e[0] === "string" && e[0] !== "")
            items.push({ name: e[0], layout: String(e[1] || "") })
    }
    return { defaultLayout: String(data[0] || ""), items: items }
}

// The first value as a string (CurrentInputMethod, CurrentInputMethodGroup).
function firstString(data) {
    return data && typeof data[0] === "string" ? data[0] : ""
}

// State (i): 0 = not running?, 1 = off, 2 = on.
function stateLabel(state) {
    return state === 2 ? "On" : state === 1 ? "Off (typing with the keyboard layout)" : "Not running"
}

// An input method name fcitx5 could accept: letters, digits and - _ . : ,
function isName(name) {
    return /^[A-Za-z0-9][A-Za-z0-9_.:,-]{0,80}$/.test(String(name || ""))
}

// A group has the name a person gave it ("Work laptop"), so anything on one
// line, but nothing that busctl would take for an option (R75).
function isGroupName(name) {
    var text = String(name || "")
    return text.length <= 80 && /^[^\x00-\x1f\x7f-][^\x00-\x1f\x7f]*$/.test(text)
}

// The SetInputMethodGroupInfo call for `items` in this order; null when a
// name is not valid. fcitx5 needs at least one entry.
function setGroupCall(group, defaultLayout, items) {
    if (!isGroupName(group))
        return null
    if (!items || items.length === 0)
        return null
    var args = [group, String(defaultLayout || ""), String(items.length)]
    for (var i = 0; i < items.length; i++) {
        if (!isName(items[i].name) || (items[i].layout && !/^[a-z0-9_()-]{0,60}$/i.test(items[i].layout)))
            return null
        args.push(items[i].name, String(items[i].layout || ""))
    }
    return call("SetInputMethodGroupInfo", "ssa(ss)", args)
}

function indexOf(items, name) {
    for (var i = 0; i < (items || []).length; i++)
        if (items[i].name === name)
            return i
    return -1
}

// The group with `name` added at the end (unchanged if it is there).
function withAdded(items, name) {
    var list = (items || []).slice()
    if (indexOf(list, name) < 0)
        list.push({ name: name, layout: "" })
    return list
}

// The group without `name`; the last entry stays (fcitx5 needs one).
function withRemoved(items, name) {
    var list = (items || []).filter(function (e) { return e.name !== name })
    return list.length > 0 ? list : (items || []).slice()
}

// Input methods matching every word of `query` (label, native name, name,
// language), leaving out `exclude` (names) and, unless asked for, the plain
// keyboard layouts.
// `name` moved to place `index` (for a drag in the list).
function withMovedTo(items, name, index) {
    var list = (items || []).slice()
    var from = indexOf(list, name)
    if (from < 0)
        return list
    var e = list.splice(from, 1)[0]
    list.splice(Math.max(0, Math.min(list.length, index)), 0, e)
    return list
}

function search(list, query, exclude, withKeyboards) {
    var words = String(query || "").toLowerCase().split(/\s+/).filter(function (w) { return w !== "" })
    return (list || []).filter(function (e) {
        if ((exclude || []).indexOf(e.name) >= 0)
            return false
        if (e.keyboard && !withKeyboards && words.length === 0)
            return false
        var hay = (e.label + " " + e.nativeName + " " + e.name + " " + e.languageName + " " + e.language).toLowerCase()
        for (var i = 0; i < words.length; i++)
            if (hay.indexOf(words[i]) < 0)
                return false
        return true
    })
}

// What busctl says when fcitx5 is not there, for a person.
function errorMessage(stderr) {
    var text = String(stderr || "")
    if (/was not provided by any \.service files|ServiceUnknown|not activatable|NameHasNoOwner/i.test(text))
        return "fcitx5 is not running."
    if (/No such file or directory|command not found|not found/i.test(text))
        return "busctl was not found."
    if (/Failed to connect to bus/i.test(text))
        return "The session message bus is not available."
    return text.trim() !== "" ? text.trim().split("\n")[0] : "fcitx5 did not answer."
}
