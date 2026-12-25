.pragma library

// Lock screen rules that do not need the system: the phase machine, the texts
// it shows and the small parsers the service uses. Pure and unit-tested
// (tests/unit/lock-screen.test.cjs).

// =================================
// PHASES
// =================================
//
//   unlocked  - no lock
//   locking   - the lock surfaces play the lock animation
//   locked    - waiting for the password
//   checking  - the password is being checked
//   unlocking - the unlock animation plays; the lock is released at its end
//
// Events:
//   lock      - lock was asked for
//   shown     - the lock animation finished
//   submit    - a password was sent (also while the lock animation still
//               plays: a person may type before it ends)
//   success   - the password was right (also while "locked": a fingerprint)
//   failure   - the password was wrong or could not be checked
//   released  - the unlock animation finished and the lock was released
//   lost      - the compositor ended the lock on its own (from any phase)

var PHASES = ["unlocked", "locking", "locked", "checking", "unlocking"]

var TRANSITIONS = {
    unlocked: { lock: "locking" },
    locking: { shown: "locked", submit: "checking", success: "unlocking" },
    locked: { submit: "checking", success: "unlocking" },
    checking: { success: "unlocking", failure: "locked" },
    unlocking: { released: "unlocked" }
}

// Next phase, or the same phase when the event does not apply there.
function transition(phase, event) {
    if (PHASES.indexOf(phase) < 0)
        return "unlocked"

    if (event === "lost")
        return "unlocked"

    var next = TRANSITIONS[phase][event]

    return next === undefined ? phase : next
}

// True while a lock surface is (or should be) on screen.
function isLockedPhase(phase) {
    return phase === "locking" || phase === "locked" || phase === "checking" || phase === "unlocking"
}

// A password can be sent while the lock waits for it, and already while the
// lock animation plays.
function acceptsInput(phase) {
    return phase === "locking" || phase === "locked"
}

// =================================
// USER
// =================================

// Full name from one `getent passwd <user>` line (name:pw:uid:gid:gecos:home:shell);
// the first comma-separated part of the GECOS field, else the user name.
function displayName(passwdLine, user) {
    var fallback = String(user || "")
    var line = String(passwdLine || "").split("\n")[0]
    var fields = line.split(":")

    if (fields.length < 7 || fields[0] !== fallback)
        return fallback

    var name = fields[4].split(",")[0].trim()

    return name === "" ? fallback : name
}

// Up to two capital letters for the round picture when there is no ~/.face.
function initials(name) {
    var words = String(name || "").trim().split(/\s+/).filter(function (w) { return w !== "" })

    if (words.length === 0)
        return "?"

    var first = words[0].charAt(0)
    var last = words.length > 1 ? words[words.length - 1].charAt(0) : ""

    return (first + last).toUpperCase()
}

// =================================
// TEXT
// =================================

var DAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
var MONTHS = ["January", "February", "March", "April", "May", "June", "July",
              "August", "September", "October", "November", "December"]

// "Saturday 19 December"
function dateText(date) {
    // Not `instanceof Date`: a date from QML or another context is a Date of
    // a different realm.
    if (!date || typeof date.getTime !== "function" || isNaN(date.getTime()))
        return ""

    return DAYS[date.getDay()] + " " + date.getDate() + " " + MONTHS[date.getMonth()]
}

// What the line under the password field says after a check.
//   result: "success" | "failed" | "maxtries" | "error" | "timeout" | "start-failed"
// A message from the system (for example "The account is locked due to 3
// failed logins.") is shown as it is, because it says more than ours.
function resultText(result, systemMessage) {
    var own = String(systemMessage || "").trim()

    switch (result) {
    case "success":
        return ""
    case "failed":
        return own !== "" ? own : "Incorrect password. Try again."
    case "maxtries":
        return own !== "" ? own : "Too many attempts. Wait a moment, then try again."
    case "timeout":
        return "The password check did not answer. Try again."
    case "start-failed":
        return "The password check could not start."
    default:
        return own !== "" ? own : "The password could not be checked."
    }
}

// Placeholder of the password field.
function placeholder(prompt) {
    var text = String(prompt || "").trim().replace(/:\s*$/, "")

    // PAM's usual prompt is just "Password"; keep ours friendlier.
    if (text === "" || /^password$/i.test(text))
        return "Enter Password"

    return text
}

// =================================
// POWER BUTTONS
// =================================

var POWER_ACTIONS = [
    { id: "suspend", label: "Sleep", title: "Sleep now?", confirm: "Sleep" },
    { id: "reboot", label: "Restart", title: "Restart your computer?", confirm: "Restart" },
    { id: "shutdown", label: "Shut Down", title: "Shut down your computer?", confirm: "Shut Down" }
]

function powerAction(id) {
    for (var i = 0; i < POWER_ACTIONS.length; ++i)
        if (POWER_ACTIONS[i].id === id)
            return POWER_ACTIONS[i]

    return null
}

// =================================
// CRASH RECOVERY
// =================================

// Lets the lock be taken over again if DynoShell stops while locked. Hyprland
// (Lua config) refuses a new lock after the old one's program died unless
// misc:allow_session_lock_restore is on; the default is off.
var RESTORE_LUA = "hl.config({ misc = { allow_session_lock_restore = true } })"

// Name of the file that remembers a lock across a restart of DynoShell, in
// $XDG_RUNTIME_DIR (removed by the system when the person logs out).
var STATE_FILE = "dynoshell-lock-state"
var STATE_LOCKED = "locked"

function stateFilePath(runtimeDir) {
    var dir = String(runtimeDir || "").replace(/\/+$/, "")

    // Only an absolute runtime directory; never fall back to /tmp, which other
    // users can write to.
    return dir.charAt(0) === "/" ? dir + "/" + STATE_FILE : ""
}

function stateSaysLocked(text) {
    return String(text || "").trim() === STATE_LOCKED
}
