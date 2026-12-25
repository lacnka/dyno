.pragma library

// Settings > Power: the automatic power saver, the battery notices and the
// idle actions. Pure and unit-tested (tests/unit/power-rules.test.cjs);
// PowerAutomation.qml watches UPower and the idle monitors and runs the
// commands. Nothing here polls: every step runs when a watched value changes.

// The level of the second, "almost empty" notice.
var CRITICAL_PERCENT = 5

// The battery level choices for the low battery notice and the power saver.
var LOW_MIN = 5
var LOW_MAX = 50

// Idle times in minutes; 0 means never.
var IDLE_CHOICES = [0, 1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 90, 120]

function minutesLabel(minutes) {
    var m = Number(minutes)
    if (!(m > 0))
        return "Never"
    if (m < 60)
        return m === 1 ? "1 minute" : m + " minutes"
    if (m % 60 === 0)
        return m === 60 ? "1 hour" : (m / 60) + " hours"
    return Math.floor(m / 60) + " h " + (m % 60) + " min"
}

// Dropdown options; the values are strings, as SettingsDropdown compares them.
function idleOptions(after) {
    var options = []
    for (var i = 0; i < IDLE_CHOICES.length; ++i)
        options.push({ value: String(IDLE_CHOICES[i]),
                       label: IDLE_CHOICES[i] === 0 ? "Never" : (after || "After") + " " + minutesLabel(IDLE_CHOICES[i]) })
    return options
}

function validLevel(level) {
    var n = Number(level)
    return Number.isInteger(n) && n >= LOW_MIN && n <= LOW_MAX
}

// ---------------------------------------------------------------------------
// Automatic power saver
// ---------------------------------------------------------------------------

// s: { available, onBattery, percent, onBatteryRule, belowPercent (0 = off) }.
// The level rule only counts on battery: a charging laptop needs no saving.
function saverWanted(s) {
    if (!s || !s.available || !s.onBattery)
        return false
    if (s.onBatteryRule)
        return true
    var below = Number(s.belowPercent)
    var percent = Number(s.percent)
    return below > 0 && percent >= 0 && percent <= below
}

function freshSaver() {
    return { auto: false, previous: "", pending: false, settled: false }
}

// After a restart: `previous` as it was stored, "" when the saver was not on.
function keptSaver(previous) {
    var state = freshSaver()

    if (previous === "lite" || previous === "max") {
        state.auto = true
        state.previous = previous
    }

    return state
}

// One step of the automatic power saver.
//   state: from freshSaver() or the last step.
//   wanted: saverWanted(...) now.  mode: the power mode now (eco | lite | max | unknown).
// Returns { state, setMode } where setMode is "" (change nothing) or a mode.
//
// The user always wins: a mode picked by hand while the saver is on is kept
// until the reason ends (the charger is plugged in), and then not changed.
function saverStep(state, wanted, mode) {
    var s = state || freshSaver()
    var next = { auto: s.auto, previous: s.previous, pending: s.pending, settled: s.settled }

    if (!wanted) {
        var back = s.auto && !s.pending && mode === "eco" ? s.previous : ""
        if (s.auto && s.pending)
            back = s.previous
        return { state: freshSaver(), setMode: back }
    }

    if (s.auto) {
        // Our own change may arrive a moment later (D-Bus): wait for it.
        if (s.pending) {
            if (mode === "eco")
                next.pending = false
            return { state: next, setMode: "" }
        }
        // Changed by hand while the saver was on: let it be.
        if (mode !== "eco")
            return { state: { auto: false, previous: "", pending: false, settled: true }, setMode: "" }
        return { state: next, setMode: "" }
    }

    if (s.settled || mode === "unknown")
        return { state: next, setMode: "" }

    // Already saving (picked by hand): nothing to undo later.
    if (mode === "eco")
        return { state: { auto: false, previous: "", pending: false, settled: true }, setMode: "" }

    return { state: { auto: true, previous: mode, pending: true, settled: false }, setMode: "eco" }
}

// ---------------------------------------------------------------------------
// Battery notices
// ---------------------------------------------------------------------------

function freshNotices() {
    return { low: false, critical: false, full: false }
}

// s: { available, discharging, percent, lowEnabled, level, fullEnabled, full }.
// Returns { state, notify } where notify is "" | "low" | "critical" | "full".
// Each notice comes once; low and critical come back after the next charge,
// full after the next time on battery.
function noticeStep(state, s) {
    var st = state || freshNotices()
    var next = { low: st.low, critical: st.critical, full: st.full }

    if (!s || !s.available)
        return { state: freshNotices(), notify: "" }

    var percent = Number(s.percent)

    if (s.discharging) {
        next.full = false
        if (!s.lowEnabled || !(percent >= 0))
            return { state: next, notify: "" }
        var level = validLevel(s.level) ? Number(s.level) : 15
        if (percent <= CRITICAL_PERCENT && level > CRITICAL_PERCENT && !st.critical) {
            next.critical = true
            next.low = true
            return { state: next, notify: "critical" }
        }
        if (percent <= level && !st.low) {
            next.low = true
            return { state: next, notify: "low" }
        }
        return { state: next, notify: "" }
    }

    next.low = false
    next.critical = false
    if (s.fullEnabled && s.full && !st.full) {
        next.full = true
        return { state: next, notify: "full" }
    }
    return { state: next, notify: "" }
}

// The notice as a notify-send command (DynoShell shows it like any other).
function noticeCommand(kind, percent, timeText) {
    var left = Math.max(0, Math.round(Number(percent) || 0)) + "% left"
    var time = String(timeText || "")
    var extra = /remaining$/.test(time) ? " (" + time + ")" : ""

    if (kind === "low")
        return ["notify-send", "--app-name=DynoShell", "--urgency=normal", "--icon=battery-low",
                "Battery low", left + extra + ". Plug in the charger soon."]
    if (kind === "critical")
        return ["notify-send", "--app-name=DynoShell", "--urgency=critical", "--icon=battery-caution",
                "Battery almost empty", left + extra + ". Plug in the charger now or save your work."]
    if (kind === "full")
        return ["notify-send", "--app-name=DynoShell", "--urgency=low", "--icon=battery-full-charged",
                "Battery fully charged", "You can unplug the charger."]
    return []
}

// ---------------------------------------------------------------------------
// Idle actions
// ---------------------------------------------------------------------------

// Hyprland (Lua config) turns every screen off or on.
function screensCommand(on) {
    return ["hyprctl", "eval", "hl.dispatch(hl.dsp.dpms({ action = \"" + (on ? "on" : "off") + "\" }))"]
}

// Whether an idle suspend may happen now.
function suspendAllowed(onBattery, batteryOnly, hasBattery) {
    if (!batteryOnly)
        return true
    return !!hasBattery && !!onBattery
}

// A short summary of the idle actions, in the order they happen.
function idleSummary(lockMinutes, screenMinutes, suspendMinutes) {
    var steps = []
    if (Number(lockMinutes) > 0) steps.push({ m: Number(lockMinutes), t: "lock" })
    if (Number(screenMinutes) > 0) steps.push({ m: Number(screenMinutes), t: "screens off" })
    if (Number(suspendMinutes) > 0) steps.push({ m: Number(suspendMinutes), t: "sleep" })
    if (steps.length === 0)
        return "Nothing happens when you leave the computer alone."
    steps.sort(function (a, b) { return a.m - b.m })
    return "When you leave the computer alone: " + steps.map(function (s) {
        return s.t + " after " + minutesLabel(s.m)
    }).join(", then ") + "."
}

// ---------------------------------------------------------------------------
// Other batteries (mouse, headphones...)
// ---------------------------------------------------------------------------

// UPowerDeviceType values (quickshell src/services/upower/device.hpp).
var DEVICE_KINDS = {
    3: "UPS", 5: "Mouse", 6: "Keyboard", 8: "Phone", 9: "Media player", 10: "Tablet",
    12: "Game controller", 13: "Pen", 14: "Touchpad", 17: "Headset", 18: "Speakers",
    19: "Headphones", 21: "Audio device", 22: "Remote control", 26: "Wearable"
}

function deviceKind(type) {
    return DEVICE_KINDS[Number(type)] || "Device"
}

// A device's battery level (0-100) or -1: UPower gives 0-1 or 0-100.
function devicePercent(value) {
    var raw = Number(value)
    if (!isFinite(raw) || raw < 0)
        return -1
    return Math.max(0, Math.min(100, Math.round(raw <= 1 ? raw * 100 : raw)))
}

// ---- Charging blink in the idle Island ----
//
// The bolt or dot fades from full to BLINK_LOW and back. It is drawn in steps,
// BLINK_FRAME_MS apart, instead of on every screen refresh: a slow fade looks
// the same, and the Island is redrawn about 10 times a second instead of 60
// for as long as the charger is plugged in.
var BLINK_FRAME_MS = 100
var BLINK_LOW = 0.35

// The brightness `elapsedMs` after the blink started, for half a blink of
// `halfCycleMs` (dim, then bright again takes two halves). An ease-in-out
// curve: 1 at the start, BLINK_LOW after one half, 1 again after two.
function blinkPulse(elapsedMs, halfCycleMs) {
    var t = Number(elapsedMs)
    var half = Number(halfCycleMs)
    if (!isFinite(t) || !isFinite(half) || half <= 0)
        return 1
    var wave = (1 + Math.cos(Math.PI * t / half)) / 2
    return BLINK_LOW + (1 - BLINK_LOW) * wave
}
