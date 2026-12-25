.pragma library

// `hyprctl eval` calls. Pure and unit-tested.

// UTF-8 bytes of a text.
function byteLength(text) {
    var n = 0

    for (var i = 0; i < text.length; i++) {
        var c = text.charCodeAt(i)

        // Half of a pair: two of them make four bytes.
        n += c < 0x80 ? 1 : c < 0x800 ? 2 : c >= 0xd800 && c <= 0xdfff ? 2 : 3
    }

    return n
}

// Hyprland 0.55 and 0.56 read a request in blocks of 1023 bytes until a
// shorter one comes. After a request of exactly one or more blocks they wait
// for the next one, and the whole desktop stands still until hyprctl gives up
// (5 seconds). One space more avoids it. `sent`: what hyprctl sends.
var BLOCK = 1023

function pad(text, sent) {
    return byteLength(sent) % BLOCK === 0 ? text + " " : text
}

function command(lua) {
    return ["hyprctl", "eval", pad(lua, "/eval " + lua)]
}

// A short mark for a text (FNV-1a, 32 bits), to tell whether two are the same.
function mark(text) {
    var hash = 0x811c9dc5

    for (var i = 0; i < text.length; i++) {
        hash ^= text.charCodeAt(i)
        hash = Math.imul(hash, 0x01000193) >>> 0
    }

    return ("0000000" + hash.toString(16)).slice(-8)
}

// The files that Hyprland loads end with a line `NAME = "mark"`.
function markLine(name, text) {
    return name + " = \"" + mark(text) + "\""
}

// `lua`, left out by Hyprland itself when DynoShell is its config and the file
// it loaded has this mark. What is said there again after a start or a reload
// would only undo the person's custom.lua, which is loaded after that file.
function unlessLoaded(name, loadedMark, lua) {
    return lua === "" ? "" : "if not (DYNOSHELL_CONFIG and " + name + " == \"" + loadedMark + "\") then\n" + lua + "\nend"
}
