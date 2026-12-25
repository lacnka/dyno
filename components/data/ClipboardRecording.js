.pragma library

// Pure helpers for clipboard-history recording (InputManager): the commands
// the watchers run, the password-manager marker that must never be stored,
// and the probe that finds a watcher the user already runs themselves.
// No I/O; tested with Node against fake `wl-paste` / `cliphist` programs
// (tests/unit/clipboard-recording.test.cjs).

// Password managers (KeePassXC, Bitwarden, ...) mark secrets with this MIME
// type. A clipboard offer that lists it is never stored.
var SENSITIVE_MIME = "x-kde-passwordManagerHint"

// Shell fragment: exit quietly when the current clipboard offer is sensitive.
var SKIP_IF_SENSITIVE = "wl-paste --list-types 2>/dev/null | grep -qx '" + SENSITIVE_MIME + "' && exit 0"

// Run by `wl-paste --watch`: the new clipboard content arrives on stdin.
var STORE_SCRIPT = SKIP_IF_SENSITIVE + "; exec cliphist store"

// Stores whatever is in the clipboard right now (once, at start).
var SEED_SCRIPT = SKIP_IF_SENSITIVE + "; wl-paste --no-newline 2>/dev/null | cliphist store >/dev/null 2>&1 || true"

// kind: "text" or "image".
function watcherCommand(kind) {
    return ["wl-paste", "--type", kind === "image" ? "image" : "text",
            "--watch", "sh", "-c", STORE_SCRIPT]
}

function seedCommand() {
    return ["sh", "-c", SEED_SCRIPT]
}

// Prints "external" when a `wl-paste --watch ... cliphist` process that is not
// DynoShell's own is running (for example from hyprland.lua), so recording
// twice can be avoided. `[w]l-paste` keeps this very command line from
// matching itself; DynoShell's own watchers are recognised by the marker.
var EXTERNAL_WATCHER_PROBE = [
    "sh", "-c",
    "ps -eo args= | grep '[w]l-paste .*--watch.*cliphist'"
        + " | grep -v '" + SENSITIVE_MIME + "' | grep -q . && echo external; true"
]

function externalWatcherFound(output) {
    return /^external\s*$/m.test(String(output || ""))
}
