.pragma library

// Names accepted by `qs ipc call island toggle <name>`, mapped to the module
// ids used by shell.qml. Unit-tested with Node (tests/unit/ipc-routes.test.cjs).

var popups = {
    "dashboard": "dashboard",
    "spotlight": "spotlight",
    "calendar": "calendar-clock",
    "weather": "weather",
    "power": "power-management",
    "input": "input-keyboard",
    "control-centre": "control-centre",
    "notifications": "notifications"
}

// Returns the module id, or "" for an unknown name (case-insensitive).
function resolvePopup(name) {
    var key = String(name || "").trim().toLowerCase()

    return Object.prototype.hasOwnProperty.call(popups, key) ? popups[key] : ""
}

// Whether a module id is one of the popups.
function isPopup(moduleId) {
    return names().some(function (name) { return popups[name] === moduleId })
}

function names() {
    return Object.keys(popups)
}
