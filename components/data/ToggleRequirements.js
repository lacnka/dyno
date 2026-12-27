.pragma library

// Which external programs each Control Centre quick toggle needs. A toggle
// whose program is missing is dimmed and inert instead of failing silently.
// Pure; tested in tests/unit/toggle-requirements.test.cjs.
// Keep in sync with the commands in IslandSettings.qml (the validator checks
// that every program named here is known to CapabilityManager).

var REQUIRED = {
    dnd: [],
    caffeine: ["systemd-inhibit"],
    screenshot: ["grim", "wl-copy"],
    recording: ["wf-recorder"],
    localsend: ["localsend"],
    darkmode: [],
    nightlight: ["hyprsunset"],
    mute: [],
    lock: [],
    settings: []
}

// `has(name)` -> bool (CapabilityManager.has). Returns the missing programs.
function missingTools(toggleId, has) {
    var needed = Object.prototype.hasOwnProperty.call(REQUIRED, toggleId)
        ? REQUIRED[toggleId]
        : []

    return needed.filter(function (name) { return !has(name) })
}

// Short note for the accessible description: "Needs grim and wl-copy".
function note(toggleId, has) {
    var missing = missingTools(toggleId, has)

    if (missing.length === 0)
        return ""

    return "Needs " + missing.join(" and ") + " (not installed)"
}
