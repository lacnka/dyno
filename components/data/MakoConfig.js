.pragma library

// Pure helpers for the Mako configuration check and the "Add to Mako config"
// button: which sections DynoShell needs, whether a config has them, and the
// command that appends the missing ones (after a backup). No I/O here; the
// shell snippets are run against fake programs in
// tests/unit/mako-config.test.cjs.

var SECTIONS = [
    {
        mode: "dynoshell",
        text: "[mode=dynoshell]\ninvisible=1\n"
    },
    {
        mode: "do-not-disturb",
        text: "[mode=do-not-disturb]\ninvisible=1\n"
    }
]

function configPath(configHome) {
    return String(configHome || "").replace(/\/+$/, "") + "/mako/config"
}

function hasMode(text, mode) {
    var escaped = String(mode).replace(/[.*+?^${}()|[\]\\]/g, "\\$&")
    var pattern = new RegExp("^\\s*\\[mode=" + escaped + "\\]\\s*$", "m")

    return pattern.test(String(text || ""))
}

// Text of the sections the config lacks ("" when it has them all).
function missingText(text) {
    return SECTIONS
        .filter(function (section) { return !hasMode(text, section.mode) })
        .map(function (section) { return section.text })
        .join("\n")
}

// What the missing text means for the person, for Settings > Notifications.
function missingWords(missing) {
    return hasMode(missing, "dynoshell")
        ? "the dynoshell mode is missing, so Mako still draws a second banner."
        : "the do-not-disturb mode is missing, so Do Not Disturb hides nothing."
}

// Reads the config: first line "exists" or "absent", then the file.
function readCommand(path) {
    return ["sh", "-c",
        'if [ -f "$1" ]; then printf "exists\\n"; cat "$1"; else printf "absent\\n"; fi',
        "sh", String(path)]
}

// -> { state: "ok" | "missing" | "nofile", missing: "<text to append>" }
function parseRead(output) {
    var text = String(output || "")
    var newline = text.indexOf("\n")
    var head = newline < 0 ? text : text.slice(0, newline)
    var body = newline < 0 ? "" : text.slice(newline + 1)

    if (head.trim() !== "exists")
        return { state: "nofile", missing: missingText("") }

    var missing = missingText(body)

    return { state: missing === "" ? "ok" : "missing", missing: missing }
}

// Backs the file up (when it exists), appends `addition` (in place, so a
// symlinked config stays a symlink) and reloads Mako. Arguments are
// positional, never interpolated into the script.
function installCommand(path, addition) {
    var script =
        'set -eu; f=$1; mkdir -p "$(dirname "$f")"; '
        + 'if [ -s "$f" ]; then cp -p "$f" "$f.dynoshell-bak.$(date +%Y%m%d%H%M%S)"; fi; '
        + 'printf "\\n# Added by DynoShell\\n%s" "$2" >> "$f"; '
        + 'makoctl reload'

    return ["sh", "-c", script, "sh", String(path), String(addition)]
}
