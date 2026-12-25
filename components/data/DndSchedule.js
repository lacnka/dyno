.pragma library

// How Do Not Disturb is turned on and read, with the mark of the schedule
// (TimeWindow.js says when that is).
// Unit-tested with Node (tests/unit/dnd-schedule.test.cjs).

// Mako's own mode for Do Not Disturb, and the question which modes are on.
var MODE = "do-not-disturb"
var QUERY_COMMAND = ["makoctl", "mode"]

// Mako's mode that marks a Do Not Disturb which the schedule turned on. Mako
// keeps it with the mode itself, so a restart of DynoShell does not forget it.
var SCHEDULE_MODE = "dynoshell-schedule"

// Turns Do Not Disturb on or off, whatever it was before.
function command(on, bySchedule) {
    return ["makoctl", "mode", on ? "-a" : "-r", MODE, on && bySchedule ? "-a" : "-r", SCHEDULE_MODE]
}

// The answer to QUERY_COMMAND -> { on, bySchedule }
function state(output) {
    var modes = String(output || "").trim().split(/[\s,]+/)
    var on = modes.indexOf(MODE) >= 0

    return { on: on, bySchedule: on && modes.indexOf(SCHEDULE_MODE) >= 0 }
}
