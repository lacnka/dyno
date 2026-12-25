.pragma library

// R55 reminders: pure logic for the Calendar's reminders and ReminderManager.
// A reminder is stored as plain JSON in reminders.json:
//
//   { id, title, notes, at: "2026-12-24T09:00" (local time), allDay,
//     repeat: none|daily|weekly|monthly|yearly, early: 0|5|15|60 (minutes),
//     colour, done, created (ms), handled (ms of the last occurrence alerted),
//     earlyHandled (ms of the last occurrence whose early alert was shown),
//     snoozeUntil (ms, 0 = none) }
//
// Times are local wall-clock times, so "every day at 09:00" stays 09:00
// across daylight-saving changes. Nothing here reads the clock: callers pass
// `now` in milliseconds.

var REPEATS = ["none", "daily", "weekly", "monthly", "yearly"]
var EARLY = [0, 5, 15, 60]
var COLOURS = ["accent", "red", "orange", "yellow", "green", "blue", "purple"]
var MAX_REMINDERS = 200
var MAX_TITLE = 120
var MAX_NOTES = 500
var ALL_DAY_HOUR = 9
var SNOOZE_MINUTES = 10
// A due alert later than this is reported as missed instead of shown alone.
var LATE_MS = 2 * 60 * 1000
// An early alert later than this is skipped.
var EARLY_LATE_MS = 15 * 60 * 1000
// The service's timer never waits longer than this: the time asleep does not
// count for a timer, so it has to look at the clock again.
var MAX_WAIT_MS = 60 * 1000
var MAX_STEPS = 20000

function pad(n) { return (n < 10 ? "0" : "") + n }

function validAt(text) {
    var m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$/.exec(String(text || ""))
    if (!m)
        return false
    var y = +m[1], mo = +m[2], d = +m[3], h = +m[4], mi = +m[5]
    if (y < 1970 || y > 9999 || mo < 1 || mo > 12 || d < 1 || h > 23 || mi > 59)
        return false
    return d <= new Date(y, mo, 0).getDate()
}

function parts(at) {
    var m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$/.exec(at)
    return { y: +m[1], mo: +m[2] - 1, d: +m[3], h: +m[4], mi: +m[5] }
}

function formatAt(date) {
    return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
        + "T" + pad(date.getHours()) + ":" + pad(date.getMinutes())
}

// The day of a month, clamped to its length (31 Jan -> 28/29 Feb).
function clampedDate(y, mo, d, h, mi) {
    var last = new Date(y, mo + 1, 0).getDate()
    return new Date(y, mo, Math.min(d, last), h, mi, 0, 0)
}

function text(value, max) {
    return String(value === undefined || value === null ? "" : value).replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, "").trim().slice(0, max)
}

function number(value) {
    var n = Number(value)
    return isFinite(n) && n > 0 ? Math.floor(n) : 0
}

// One reminder made safe, or null when it cannot be used.
function clean(raw) {
    if (!raw || typeof raw !== "object")
        return null
    var title = text(raw.title, MAX_TITLE)
    var at = String(raw.at || "")
    if (title === "" || !validAt(at))
        return null
    var id = text(raw.id, 40)
    if (!/^[A-Za-z0-9_-]{1,40}$/.test(id))
        return null
    return {
        id: id,
        title: title,
        notes: text(raw.notes, MAX_NOTES),
        at: at,
        allDay: raw.allDay === true,
        repeat: REPEATS.indexOf(raw.repeat) >= 0 ? raw.repeat : "none",
        early: EARLY.indexOf(Number(raw.early)) >= 0 ? Number(raw.early) : 0,
        colour: COLOURS.indexOf(raw.colour) >= 0 ? raw.colour : "accent",
        done: raw.done === true,
        created: number(raw.created),
        handled: number(raw.handled),
        earlyHandled: number(raw.earlyHandled),
        snoozeUntil: number(raw.snoozeUntil)
    }
}

function parse(json) {
    var raw
    try {
        raw = JSON.parse(String(json || "[]"))
    } catch (e) {
        return []
    }
    if (!Array.isArray(raw))
        return []
    var out = [], seen = {}
    for (var i = 0; i < raw.length && out.length < MAX_REMINDERS; ++i) {
        var r = clean(raw[i])
        if (r && !seen[r.id]) {
            seen[r.id] = true
            out.push(r)
        }
    }
    return out
}

function serialize(list) {
    return JSON.stringify(list, null, 1)
}

// The occurrence number `n` (0 = the first) of a reminder, as a Date.
function nth(r, n) {
    var p = parts(r.at)
    var h = r.allDay ? ALL_DAY_HOUR : p.h, mi = r.allDay ? 0 : p.mi
    switch (r.repeat) {
    case "daily": return new Date(p.y, p.mo, p.d + n, h, mi, 0, 0)
    case "weekly": return new Date(p.y, p.mo, p.d + 7 * n, h, mi, 0, 0)
    case "monthly": return clampedDate(p.y, p.mo + n, p.d, h, mi)
    case "yearly": return clampedDate(p.y + n, p.mo, p.d, h, mi)
    default: return n === 0 ? new Date(p.y, p.mo, p.d, h, mi, 0, 0) : null
    }
}

// Until when a one-off can still be made: one for all day until that day ends.
function lastMoment(r) {
    var p = parts(r.at)
    return r.allDay ? new Date(p.y, p.mo, p.d + 1).getTime() - 1 : nth(r, 0).getTime()
}

// The first occurrence at or after `fromMs` (ms), or 0 when there is none.
function occurrenceFrom(r, fromMs) {
    if (r.repeat === "none") {
        var only = nth(r, 0).getTime()
        return only >= fromMs ? only : 0
    }
    // Jump close first, then step: never more than a few steps.
    var first = nth(r, 0).getTime()
    var step = { daily: 864e5, weekly: 7 * 864e5, monthly: 28 * 864e5, yearly: 365 * 864e5 }[r.repeat]
    var n = fromMs > first ? Math.max(0, Math.floor((fromMs - first) / (step * 1.1)) - 1) : 0
    for (var i = 0; i < MAX_STEPS; ++i, ++n) {
        var t = nth(r, n).getTime()
        if (t >= fromMs)
            return t
    }
    return 0
}

// The latest occurrence at or before `toMs`, or 0.
function occurrenceUntil(r, toMs) {
    var first = nth(r, 0).getTime()
    if (first > toMs)
        return 0
    if (r.repeat === "none")
        return first
    var step = { daily: 864e5, weekly: 7 * 864e5, monthly: 28 * 864e5, yearly: 365 * 864e5 }[r.repeat]
    var n = Math.max(0, Math.floor((toMs - first) / (step * 1.1)) - 1)
    for (var i = 0; i < MAX_STEPS; ++i, ++n) {
        if (nth(r, n + 1).getTime() > toMs)
            return nth(r, n).getTime()
    }
    return 0
}

// The occurrence the reminder is waiting for next (not yet alerted), or 0.
function pendingOccurrence(r) {
    if (r.done && r.repeat === "none")
        return 0
    var from = Math.max(r.handled + 1, r.created > 0 ? r.created - 60000 : 0)
    return occurrenceFrom(r, from)
}

// Every alert this reminder still owes: [{ id, kind: early|due|snooze, time, occurrence }].
function pendingAlerts(r) {
    var out = []
    if (r.snoozeUntil > 0)
        out.push({ id: r.id, kind: "snooze", time: r.snoozeUntil, occurrence: r.handled })
    var occ = pendingOccurrence(r)
    if (occ > 0) {
        var earlyAt = occ - r.early * 60000
        if (r.early > 0 && r.earlyHandled < occ && earlyAt >= r.created)
            out.push({ id: r.id, kind: "early", time: earlyAt, occurrence: occ })
        out.push({ id: r.id, kind: "due", time: occ, occurrence: occ })
    }
    return out
}

// How long the service's one timer should wait from `now` (ms), at most
// MAX_WAIT_MS; 0 when there is nothing to wait for.
function waitMs(list, now) {
    var next = 0
    for (var i = 0; i < list.length; ++i) {
        var alerts = pendingAlerts(list[i])
        for (var j = 0; j < alerts.length; ++j)
            if (next === 0 || alerts[j].time < next)
                next = alerts[j].time
    }
    if (next === 0)
        return 0
    return Math.max(1000, Math.min(MAX_WAIT_MS, next - now))
}

function copy(r, changes) {
    var out = {}
    for (var k in r) out[k] = r[k]
    for (var c in changes) out[c] = changes[c]
    return out
}

// Everything due at `now`: what to show and the list with them marked.
// Returns { list, show: [{ id, kind: early|due|snooze, title, notes, occurrence }],
//           missed: [{ id, title, occurrence }] }.
function collect(list, now) {
    var out = [], show = [], missed = []
    for (var i = 0; i < list.length; ++i) {
        var r = list[i]
        var changes = {}
        if (r.snoozeUntil > 0 && r.snoozeUntil <= now) {
            show.push({ id: r.id, kind: "snooze", title: r.title, notes: r.notes, occurrence: r.handled })
            changes.snoozeUntil = 0
        }
        var occ = pendingOccurrence(r)
        if (occ > 0 && occ <= now) {
            // Late by more than LATE_MS: only the latest missed occurrence counts.
            if (now - occ > LATE_MS) {
                var latest = occurrenceUntil(r, now)
                missed.push({ id: r.id, title: r.title, occurrence: latest })
                changes.handled = latest
                changes.earlyHandled = latest
            } else {
                show.push({ id: r.id, kind: "due", title: r.title, notes: r.notes, occurrence: occ })
                changes.handled = occ
                changes.earlyHandled = occ
            }
        } else if (occ > 0 && r.early > 0 && r.earlyHandled < occ) {
            var earlyAt = occ - r.early * 60000
            if (earlyAt <= now && earlyAt >= r.created) {
                if (now - earlyAt <= EARLY_LATE_MS)
                    show.push({ id: r.id, kind: "early", title: r.title, notes: r.notes, occurrence: occ, early: r.early })
                changes.earlyHandled = occ
            }
        }
        var touched = false
        for (var key in changes) { touched = true; break }
        out.push(touched ? copy(r, changes) : r)
    }
    return { list: out, show: show, missed: missed }
}

function find(list, id) {
    for (var i = 0; i < list.length; ++i)
        if (list[i].id === id)
            return i
    return -1
}

function snoozed(list, id, now) {
    var i = find(list, id)
    if (i < 0)
        return list
    var out = list.slice()
    out[i] = copy(list[i], { snoozeUntil: now + SNOOZE_MINUTES * 60000 })
    return out
}

// Done: a one-off reminder is ticked off; a repeating one just waits for the next time.
function markedDone(list, id, done) {
    var i = find(list, id)
    if (i < 0)
        return list
    var out = list.slice()
    out[i] = copy(list[i], { done: done !== false, snoozeUntil: 0 })
    return out
}

function removed(list, id) {
    var i = find(list, id)
    if (i < 0)
        return list
    var out = list.slice()
    out.splice(i, 1)
    return out
}

// Adds or replaces (by id) a reminder from a form. Returns { list, error }.
// A changed time starts the reminder afresh (nothing alerted yet); other words
// for one that has passed change nothing about its alerts.
function saved(list, form, now) {
    var r = clean({
        id: form.id || ("r" + now.toString(36) + Math.floor(Math.random() * 1e6).toString(36)),
        title: form.title, notes: form.notes, at: form.at, allDay: form.allDay === true,
        repeat: form.repeat, early: form.early, colour: form.colour, created: now
    })
    if (!r) {
        if (text(form.title, MAX_TITLE) === "")
            return { list: list, error: "Give the reminder a title." }
        return { list: list, error: "Use a real date and time." }
    }
    var i = find(list, r.id)
    if (i < 0 && list.length >= MAX_REMINDERS)
        return { list: list, error: "There are already " + MAX_REMINDERS + " reminders. Remove some first." }
    var old = i < 0 ? null : list[i]
    if (old !== null && old.at === r.at && old.allDay === r.allDay && old.repeat === r.repeat)
        r = copy(r, { created: old.created, handled: old.handled, snoozeUntil: old.snoozeUntil, done: old.done,
            earlyHandled: old.early === r.early ? old.earlyHandled : 0 })
    else if (r.repeat === "none" && lastMoment(r) < now - 60000)
        return { list: list, error: "That time has already passed." }
    var out = list.slice()
    if (i < 0)
        out.push(r)
    else
        out[i] = r
    return { list: out, error: "" }
}

// The reminders that happen on a day (a Date), each with its time there,
// sorted by time: [{ reminder, time (ms) }].
function onDay(list, day) {
    var start = new Date(day.getFullYear(), day.getMonth(), day.getDate()).getTime()
    var end = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 1).getTime()
    var out = []
    for (var i = 0; i < list.length; ++i) {
        var r = list[i]
        var t = occurrenceFrom(r, start)
        if (t > 0 && t < end)
            out.push({ reminder: r, time: t })
    }
    out.sort(function (a, b) { return a.time - b.time || (a.reminder.title < b.reminder.title ? -1 : 1) })
    return out
}

// The colours of up to three reminders on every day of a month: { day: [colour, ...] }.
function monthDots(list, year, month) {
    var out = {}
    var days = new Date(year, month + 1, 0).getDate()
    for (var d = 1; d <= days; ++d) {
        var items = onDay(list, new Date(year, month, d))
        if (items.length > 0)
            out[d] = items.slice(0, 3).map(function (x) { return x.reminder.colour })
    }
    return out
}

// The text of a reminder's time: "09:00", "All day", plus how it repeats.
function whenLabel(r, time, clockFormat) {
    var base = r.allDay ? "All day" : Qt.formatTime(new Date(time), clockFormat || "hh:mm")
    var repeat = { none: "", daily: "Every day", weekly: "Every week", monthly: "Every month", yearly: "Every year" }[r.repeat]
    return repeat === "" ? base : base + " · " + repeat
}

// notify-send for an alert. The Snooze and Done buttons print their name
// when clicked (--wait keeps the process until the notification closes).
// "--" ends the options: a title or note starting with "-" is text, not an option (R67: such a reminder never
// showed).
function notifyCommand(alert) {
    var head = ["notify-send", "--app-name=DynoShell", "--icon=appointment-soon", "--wait"]
    if (alert.kind === "early")
        return head.concat(["--urgency=normal", "--action=done=Done", "--",
            "In " + alert.early + " min: " + alert.title, alert.notes || "Coming up soon."])
    return head.concat(["--urgency=critical", "--action=snooze=Snooze " + SNOOZE_MINUTES + " min", "--action=done=Done", "--",
        alert.title, alert.notes || "Reminder"])
}

function missedCommand(missed, clockFormat) {
    var lines = missed.slice(0, 5).map(function (m) {
        return m.title + " (" + Qt.formatDateTime(new Date(m.occurrence), "ddd d MMM " + (clockFormat || "hh:mm")) + ")"
    })
    if (missed.length > 5)
        lines.push("and " + (missed.length - 5) + " more")
    return ["notify-send", "--app-name=DynoShell", "--icon=appointment-missed", "--wait", "--urgency=normal", "--",
            missed.length === 1 ? "Missed reminder" : missed.length + " missed reminders", lines.join("\n")]
}

// A form for a new reminder on a day: the next whole hour today, else 09:00.
// The colour of a reminder's mark: "" for "accent" (the theme's accent).
// System-like hues, a darker step on light surfaces; the title always goes
// with the mark, so colour is never the only cue.
var HUES = {
    red:    { light: "#e0342b", dark: "#ff453a" },
    orange: { light: "#c26400", dark: "#ff9f0a" },
    yellow: { light: "#9c7500", dark: "#ffd60a" },
    green:  { light: "#1e8f3e", dark: "#30d158" },
    blue:   { light: "#1a6fe0", dark: "#0a84ff" },
    purple: { light: "#9a3fd0", dark: "#bf5af2" }
}

function colourValue(name, dark) {
    var hue = HUES[name]
    return hue ? (dark ? hue.dark : hue.light) : ""
}

// A new reminder on a later day starts at 09:00. Today it starts at the
// first whole hour strictly after now; past 23:00 at the next five minutes,
// and from 23:55 at 00:00 tomorrow. A day before today starts today, since a
// past time can never be saved.
function newForm(day, now) {
    var n = new Date(now)
    var today = new Date(n.getFullYear(), n.getMonth(), n.getDate())
    var picked = new Date(day.getFullYear(), day.getMonth(), day.getDate())
    var d
    if (picked > today) {
        d = new Date(picked.getFullYear(), picked.getMonth(), picked.getDate(), ALL_DAY_HOUR, 0)
    } else {
        var minute = n.getHours() * 60 + n.getMinutes() + 1
        var next = Math.ceil(minute / 60) * 60
        if (next >= 1440)
            next = Math.ceil(minute / 5) * 5
        // Date carries minute 1440 over to 00:00 the next day.
        d = new Date(today.getFullYear(), today.getMonth(), today.getDate(), 0, next)
    }
    return { id: "", title: "", notes: "", at: formatAt(d), allDay: false, repeat: "none", early: 0, colour: "accent" }
}

function formOf(r) {
    return { id: r.id, title: r.title, notes: r.notes, at: r.at, allDay: r.allDay, repeat: r.repeat, early: r.early, colour: r.colour }
}
