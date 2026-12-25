.pragma library

// Alarms, timer and stopwatch (R63): pure logic, unit tested. ClockManager
// keeps the state and rings through SoundManager.
//
// An alarm: { id, time: "HH:MM", days: [0..6] (0 = Sunday; empty = once),
//             label, tone, on, date }
// date: the day a one-off alarm is meant for, "YYYY-MM-DD"; not there when it
// is off, repeats, or was saved before 1.5.0 (it then rings at the next such time).

var DAY_SHORT = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
var MAX_ALARMS = 30

function pad(n) { return (n < 10 ? "0" : "") + n }

function cleanTime(value) {
    var m = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec(String(value || "").trim())
    return m ? pad(Number(m[1])) + ":" + m[2] : ""
}

function cleanDays(days) {
    var seen = {}
    var out = []
    // A list that went through QML (a Repeater's modelData) is array-like,
    // not an Array: read it by its length.
    var list = Array.isArray(days) ? days
        : days && typeof days === "object" && typeof days.length === "number" ? Array.prototype.slice.call(days) : []
    list.forEach(function (d) {
        var n = Number(d)
        if (n >= 0 && n <= 6 && Math.floor(n) === n && !seen[n]) {
            seen[n] = true
            out.push(n)
        }
    })
    return out.sort()
}

function cleanAlarm(a, index) {
    if (!a || typeof a !== "object")
        return null
    var time = cleanTime(a.time)
    if (!time)
        return null
    var id = String(a.id || "").replace(/[^A-Za-z0-9_-]/g, "").slice(0, 40)
    var out = {
        id: id || ("a" + (index || 0)),
        time: time,
        days: cleanDays(a.days),
        label: String(a.label || "").replace(/[\r\n]+/g, " ").trim().slice(0, 60),
        tone: String(a.tone || "").slice(0, 1100),
        on: a.on !== false
    }
    if (out.on && out.days.length === 0 && /^\d{4}-\d{2}-\d{2}$/.test(String(a.date || "")))
        out.date = String(a.date)
    return out
}

// A one-off alarm that is on belongs to one day, so that it does not ring a day
// later when nothing ran at its time.
function dated(a, nowMs) {
    delete a.date
    if (!a.on || a.days.length > 0)
        return a
    var d = new Date(nextFire(a, nowMs))
    a.date = d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
    return a
}

// Sorted by time; bad entries dropped; ids unique.
function parse(text) {
    var raw
    try { raw = JSON.parse(String(text || "[]")) } catch (e) { raw = [] }
    if (!Array.isArray(raw)) raw = []
    var seen = {}
    var out = []
    raw.slice(0, MAX_ALARMS).forEach(function (a, i) {
        var c = cleanAlarm(a, i)
        if (!c) return
        while (seen[c.id]) c.id = c.id + "x"
        seen[c.id] = true
        out.push(c)
    })
    out.sort(function (a, b) { return a.time < b.time ? -1 : a.time > b.time ? 1 : 0 })
    return out
}

function stringify(list) { return JSON.stringify(list) }

function newId(list, nowMs) {
    var base = "a" + Math.floor(Number(nowMs) || 0).toString(36)
    var ids = {}
    list.forEach(function (a) { ids[a.id] = true })
    var id = base
    while (ids[id]) id = id + "x"
    return id
}

// Adds or replaces (same id) an alarm; returns { text, problem }.
function save(text, alarm, nowMs) {
    var list = parse(text)
    var a = cleanAlarm(alarm, list.length)
    if (!a)
        return { text: String(text || "[]"), problem: "Pick a time for the alarm." }
    if (!alarm.id) a.id = newId(list, nowMs)
    dated(a, nowMs)
    var found = false
    list = list.map(function (x) {
        if (x.id === a.id) { found = true; return a }
        return x
    })
    if (!found) {
        if (list.length >= MAX_ALARMS)
            return { text: String(text || "[]"), problem: "You can keep up to " + MAX_ALARMS + " alarms." }
        list.push(a)
    }
    return { text: stringify(parse(stringify(list))), problem: "" }
}

function remove(text, id) {
    return stringify(parse(text).filter(function (a) { return a.id !== id }))
}

function setOn(text, id, on, nowMs) {
    return stringify(parse(text).map(function (a) {
        if (a.id !== id) return a
        a.on = !!on
        return dated(a, nowMs)
    }))
}

// The day of a one-off alarm at its time, in ms; -1 without one.
function datedTime(alarm) {
    if (!alarm.date)
        return -1
    var day = alarm.date.split("-")
    var time = alarm.time.split(":")
    return new Date(Number(day[0]), Number(day[1]) - 1, Number(day[2]), Number(time[0]), Number(time[1]), 0, 0).getTime()
}

// The next time (ms) the alarm rings strictly after nowMs; -1 when off.
function nextFire(alarm, nowMs) {
    if (!alarm || !alarm.on)
        return -1
    if (alarm.date)
        return datedTime(alarm) > Number(nowMs) ? datedTime(alarm) : -1
    var parts = String(alarm.time).split(":")
    var days = cleanDays(alarm.days)
    var now = new Date(Number(nowMs))
    for (var add = 0; add <= 7; add++) {
        var d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + add,
                         Number(parts[0]), Number(parts[1]), 0, 0)
        if (d.getTime() <= now.getTime())
            continue
        if (days.length === 0 || days.indexOf(d.getDay()) >= 0)
            return d.getTime()
    }
    return -1
}

// Alarms that should ring in (fromMs, toMs]: a check that runs once a minute,
// or after the computer wakes, catches each alarm exactly once. Alarms more
// than graceMs late (a long sleep) are left out. A one-off alarm whose day and
// time came before fromMs counts as well: nothing ran then.
function due(list, fromMs, toMs, graceMs) {
    var grace = Number(graceMs)
    if (!isFinite(grace)) grace = 10 * 60 * 1000
    // Of several times that went by, the last one may still be fresh.
    var from = Math.max(Number(fromMs), toMs - grace - 1)
    return (list || []).filter(function (a) {
        var t = a.on && a.date ? datedTime(a) : nextFire(a, from)
        return t > 0 && t <= toMs && toMs - t <= grace
    })
}

// Alarms whose time came in (fromMs, toMs], however late it is now.
function passed(list, fromMs, toMs) {
    return due(list, fromMs, toMs, Number.MAX_VALUE)
}

// The soonest alarm: { alarm, at } or null.
function soonest(list, nowMs) {
    var best = null
    ;(list || []).forEach(function (a) {
        var t = nextFire(a, nowMs)
        if (t > 0 && (!best || t < best.at)) best = { alarm: a, at: t }
    })
    return best
}

function daysLabel(days) {
    var d = cleanDays(days)
    if (d.length === 0) return "Once"
    if (d.length === 7) return "Every day"
    if (d.join() === "1,2,3,4,5") return "Weekdays"
    if (d.join() === "0,6") return "Weekends"
    // Monday first.
    var order = [1, 2, 3, 4, 5, 6, 0]
    return order.filter(function (x) { return d.indexOf(x) >= 0 }).map(function (x) { return DAY_SHORT[x] }).join(", ")
}

// "in 7 h 20 min", "in 5 min", "in less than a minute".
function untilLabel(ms) {
    var m = Math.floor(Math.max(0, Number(ms) || 0) / 60000)
    if (m < 1) return "in less than a minute"
    var d = Math.floor(m / 1440), h = Math.floor((m % 1440) / 60), mm = m % 60
    var parts = []
    if (d) parts.push(d + (d === 1 ? " day" : " days"))
    if (h) parts.push(h + " h")
    if (mm && !d) parts.push(mm + " min")
    return "in " + parts.join(" ")
}

// Timer face: "4:05", "1:02:03". Rounds up, so 0:01 shows until the end.
function timerText(ms) {
    var s = Math.ceil(Math.max(0, Number(ms) || 0) / 1000)
    var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60
    return h ? h + ":" + pad(m) + ":" + pad(sec) : m + ":" + pad(sec)
}

// Stopwatch face: "0:07.4", "12:03.9", "1:02:03.9".
function stopwatchText(ms) {
    var t = Math.max(0, Math.floor(Number(ms) || 0))
    var tenths = Math.floor(t / 100) % 10
    var s = Math.floor(t / 1000)
    var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60
    return (h ? h + ":" + pad(m) : String(m)) + ":" + pad(sec) + "." + tenths
}

// ---------------------------------------------------------------- timer

// The timer as a plain object: { durationMs, endsAt (ms, running) or
// remainingMs (paused), running, label }.
function timerStart(durationMs, nowMs, label) {
    var d = Math.max(1000, Math.min(24 * 3600 * 1000, Math.floor(Number(durationMs) || 0)))
    return { durationMs: d, endsAt: Number(nowMs) + d, remainingMs: d, running: true, label: String(label || "") }
}

function timerRemaining(timer, nowMs) {
    if (!timer) return 0
    return timer.running ? Math.max(0, timer.endsAt - Number(nowMs)) : Math.max(0, timer.remainingMs)
}

function timerPause(timer, nowMs) {
    if (!timer || !timer.running) return timer
    return { durationMs: timer.durationMs, endsAt: 0, remainingMs: timerRemaining(timer, nowMs), running: false, label: timer.label }
}

function timerResume(timer, nowMs) {
    if (!timer || timer.running) return timer
    return { durationMs: timer.durationMs, endsAt: Number(nowMs) + timer.remainingMs, remainingMs: timer.remainingMs, running: true, label: timer.label }
}

// Add (or take away) time; never below one second while running.
function timerAdd(timer, ms, nowMs) {
    if (!timer) return timer
    var left = Math.max(1000, timerRemaining(timer, nowMs) + Number(ms))
    return timer.running
        ? { durationMs: timer.durationMs + Number(ms), endsAt: Number(nowMs) + left, remainingMs: left, running: true, label: timer.label }
        : { durationMs: timer.durationMs + Number(ms), endsAt: 0, remainingMs: left, running: false, label: timer.label }
}

// 0..1 of the timer gone, for the ring on the Island.
function timerProgress(timer, nowMs) {
    if (!timer || timer.durationMs <= 0) return 0
    return Math.max(0, Math.min(1, 1 - timerRemaining(timer, nowMs) / timer.durationMs))
}

// ---------------------------------------------------------------- stopwatch

// { startedAt (running) , elapsedMs (banked), running, laps: [ms of each lap, the last 99],
//   lapEnd (elapsed ms when the last lap ended), lapCount (laps taken, kept or not) }
function stopwatchElapsed(sw, nowMs) {
    if (!sw) return 0
    return sw.elapsedMs + (sw.running ? Math.max(0, Number(nowMs) - sw.startedAt) : 0)
}

function stopwatchStart(sw, nowMs) {
    var s = sw || { startedAt: 0, elapsedMs: 0, running: false, laps: [] }
    if (s.running) return s
    return { startedAt: Number(nowMs), elapsedMs: s.elapsedMs, running: true, laps: s.laps.slice(),
             lapEnd: lapEnd(s), lapCount: lapCount(s) }
}

function stopwatchPause(sw, nowMs) {
    if (!sw || !sw.running) return sw
    return { startedAt: 0, elapsedMs: stopwatchElapsed(sw, nowMs), running: false, laps: sw.laps.slice(),
             lapEnd: lapEnd(sw), lapCount: lapCount(sw) }
}

function lapEnd(sw) {
    return typeof sw.lapEnd === "number" ? sw.lapEnd : sw.laps.reduce(function (a, b) { return a + b }, 0)
}

function lapCount(sw) {
    return typeof sw.lapCount === "number" ? sw.lapCount : sw.laps.length
}

// A lap is the time since the last lap ended. At most 99 are kept; the time and numbering go on from the ones
// dropped (R67: lap 100 used to swallow lap 1's time, and the numbers stopped at 99).
function stopwatchLap(sw, nowMs) {
    if (!sw || !sw.running) return sw
    var total = stopwatchElapsed(sw, nowMs)
    var laps = sw.laps.concat([Math.max(0, total - lapEnd(sw))]).slice(-99)
    return { startedAt: sw.startedAt, elapsedMs: sw.elapsedMs, running: true, laps: laps,
             lapEnd: Math.max(lapEnd(sw), total), lapCount: lapCount(sw) + 1 }
}

// The number shown for laps[index]: lap 1 is the first ever taken, also once it is no longer kept.
function lapNumber(sw, index) {
    if (!sw) return index + 1
    return lapCount(sw) - (sw.laps.length - 1 - index)
}
