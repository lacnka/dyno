.pragma library

// Text inside the Lua that Hyprland runs and inside shell command lines, so
// that nothing in it is read as code (R75: several files had their own copy).
// Unit-tested with Node (tests/unit/quote.test.cjs).

// A Lua string: "a\"b".
function lua(text) {
    return '"' + String(text).replace(/[\\"\0-\x1f\x7f]/g, function (c) {
        if (c === "\\") return "\\\\"
        if (c === '"') return '\\"'
        if (c === "\n") return "\\n"
        if (c === "\r") return "\\r"

        return "\\" + ("00" + c.charCodeAt(0)).slice(-3)
    }) + '"'
}

// One word of a shell command line; a plain word stays as it is.
function shell(text) {
    text = String(text)

    if (/^[A-Za-z0-9_@%+=:,.\/-]+$/.test(text))
        return text

    return "'" + text.replace(/'/g, "'\\''") + "'"
}
