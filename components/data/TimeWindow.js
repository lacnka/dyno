.pragma library

// Times of the day as "HH:MM", and windows between two of them that may cross
// midnight: quiet hours, Do Not Disturb and the night light (R75: each had its
// own copy). Unit-tested with Node (tests/unit/time-window.test.cjs).

var DAY = 24 * 60

// "22:30" or " 7:05 " -> minutes after midnight; -1 when it is no time of day.
function minutes(text) {
    var match = /^\s*([0-9]{1,2}):([0-9]{2})\s*$/.exec(String(text === undefined || text === null ? "" : text))

    if (!match || Number(match[1]) > 23 || Number(match[2]) > 59)
        return -1

    return Number(match[1]) * 60 + Number(match[2])
}

// 1350 -> "22:30"; "" when it is no minute of the day.
function text(minute) {
    if (typeof minute !== "number" || Math.floor(minute) !== minute || minute < 0 || minute >= DAY)
        return ""

    var hours = Math.floor(minute / 60)
    var rest = minute % 60

    return (hours < 10 ? "0" : "") + hours + ":" + (rest < 10 ? "0" : "") + rest
}

// What the settings file stores for a typed time: "7:00" -> "07:00", or "".
function normal(typed) {
    return text(minutes(typed))
}

function ofDay(date) {
    return date.getHours() * 60 + date.getMinutes()
}

// Is `now` (minutes after midnight) inside from..to? The end is outside. Equal
// or invalid ends never match, so a half-filled form does nothing.
function contains(now, from, to) {
    var a = minutes(from)
    var b = minutes(to)
    var n = Number(now)

    if (a < 0 || b < 0 || a === b || !isFinite(n))
        return false

    return a < b ? n >= a && n < b : n >= a || n < b
}

// Milliseconds from `date` to the next start or end of the schedule (at
// least one second, so a Timer never fires in a loop).
function msUntilChange(date, from, to) {
    var a = minutes(from)
    var b = minutes(to)

    if (a < 0 || b < 0 || a === b)
        return -1

    var nowMs = ((date.getHours() * 60 + date.getMinutes()) * 60 + date.getSeconds()) * 1000 + date.getMilliseconds()
    var day = DAY * 60 * 1000
    var best = day

    var edges = [a, b]
    for (var i = 0; i < edges.length; ++i) {
        var gap = (edges[i] * 60000 - nowMs + day) % day
        if (gap === 0)
            gap = day
        best = Math.min(best, gap)
    }

    return Math.max(1000, best)
}
