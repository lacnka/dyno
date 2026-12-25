.pragma library

// The system's time and time zone (systemd-timedated, `timedatectl`) and the
// world clocks of Settings > Date & Time. Pure and unit-tested
// (tests/unit/time-date.test.cjs); TimeDateManager.qml runs the commands.
//
// `timedatectl show` prints the properties of org.freedesktop.timedate1 as
// Name=value lines; booleans are "yes" / "no" (read in timedatectl.c).

var MAX_WORLD_CLOCKS = 6

// `timedatectl show` -> { timezone, localRtc, ntp, canNtp, synced }.
function parseShow(text) {
    var values = {}
    var lines = String(text || "").split("\n")

    for (var i = 0; i < lines.length; ++i) {
        var cut = lines[i].indexOf("=")
        if (cut > 0)
            values[lines[i].slice(0, cut).trim()] = lines[i].slice(cut + 1).trim()
    }

    function yes(name) { return values[name] === "yes" }

    return {
        timezone: isZone(values.Timezone) ? values.Timezone : "",
        localRtc: yes("LocalRTC"),
        ntp: yes("NTP"),
        canNtp: yes("CanNTP"),
        synced: yes("NTPSynchronized")
    }
}

// A time zone name as the tz database writes it ("Asia/Jakarta", "UTC",
// "America/Argentina/Buenos_Aires", "Etc/GMT+7"); nothing that could be read
// as an option or a path.
function isZone(name) {
    return typeof name === "string" && name.length <= 64
        && /^[A-Za-z][A-Za-z0-9_+-]*(\/[A-Za-z0-9_+-]+)*$/.test(name)
}

// `timedatectl list-timezones` -> the valid names, sorted, once each.
function parseZones(text) {
    var seen = {}
    var out = []
    var lines = String(text || "").split("\n")

    for (var i = 0; i < lines.length; ++i) {
        var z = lines[i].trim()
        if (isZone(z) && !seen[z]) {
            seen[z] = true
            out.push(z)
        }
    }

    out.sort()
    return out
}

// "America/Argentina/Buenos_Aires" -> "Buenos Aires".
function city(zone) {
    var z = String(zone || "")
    return z.slice(z.lastIndexOf("/") + 1).replace(/_/g, " ")
}

// "America/Argentina/Buenos_Aires" -> "America / Argentina".
function region(zone) {
    var parts = String(zone || "").split("/")
    return parts.length > 1 ? parts.slice(0, -1).join(" / ").replace(/_/g, " ") : ""
}

// Zones whose name, city or region holds every word typed, cities that start
// with the words first. At most `limit`.
function searchZones(zones, query, limit) {
    var words = String(query || "").toLowerCase().replace(/[_/]/g, " ").split(/\s+/).filter(function (w) { return w !== "" })

    if (words.length === 0)
        return []

    var hits = []
    for (var i = 0; i < (zones || []).length; ++i) {
        var z = zones[i]
        var hay = z.toLowerCase().replace(/[_/]/g, " ")

        if (words.every(function (w) { return hay.indexOf(w) >= 0 })) {
            var c = city(z).toLowerCase()
            var rank = c.indexOf(words.join(" ")) === 0 ? 0 : c.indexOf(words[0]) >= 0 ? 1 : 2
            hits.push({ zone: z, rank: rank })
        }
    }

    hits.sort(function (a, b) { return a.rank - b.rank || a.zone.localeCompare(b.zone) })
    return hits.slice(0, Math.max(1, limit || 12)).map(function (h) { return h.zone })
}

// ---- commands -------------------------------------------------------------

function setTimezoneArgs(zone) {
    return isZone(zone) ? ["timedatectl", "set-timezone", zone] : []
}

function setNtpArgs(on) {
    return ["timedatectl", "set-ntp", on ? "true" : "false"]
}

// A real date "YYYY-MM-DD" and time "HH:MM" (or "HH:MM:SS") -> the command,
// or [] when either is not valid.
function setTimeArgs(dateText, timeText) {
    var d = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(dateText || "").trim())
    var t = /^([01]\d|2[0-3]):([0-5]\d)(?::([0-5]\d))?$/.exec(String(timeText || "").trim())

    if (!d || !t)
        return []

    var year = Number(d[1]), month = Number(d[2]), day = Number(d[3])
    var check = new Date(year, month - 1, day)

    if (year < 1970 || year > 2100 || check.getFullYear() !== year || check.getMonth() !== month - 1 || check.getDate() !== day)
        return []

    return ["timedatectl", "set-time", d[0] + " " + t[1] + ":" + t[2] + ":" + (t[3] || "00")]
}

// timedatectl's error text -> what to tell the user.
function errorMessage(stderr) {
    var e = String(stderr || "")

    if (/Interactive authentication required|Access denied|not authorized|Authorization not available/i.test(e))
        return "The change was not allowed: the administrator password was not given."
    if (/Automatic time synchronization is enabled/i.test(e))
        return "Turn off Set the time automatically first."
    if (/NTP not supported|NTP.*not.*available/i.test(e))
        return "No time sync service is installed (systemd-timesyncd, chrony or ntpd)."
    if (/Invalid or not installed time zone|Invalid time zone/i.test(e))
        return "That time zone is not installed."
    if (/timed out/i.test(e))
        return "No answer from the password window or the time service."
    if (/Failed to connect to bus|not found|No such file/i.test(e))
        return "timedatectl is not available (systemd-timedated is needed)."

    var first = e.trim().split("\n")[0]
    return first !== "" ? first : "The change failed."
}

// ---- world clocks ---------------------------------------------------------

// The stored world clocks -> ["Asia/Tokyo", ...] (valid, once each, at most 6).
function parseClocks(text) {
    var raw

    try {
        raw = JSON.parse(String(text || "[]"))
    } catch (e) {
        return []
    }

    if (!Array.isArray(raw))
        return []

    var out = []
    for (var i = 0; i < raw.length && out.length < MAX_WORLD_CLOCKS; ++i) {
        if (isZone(raw[i]) && out.indexOf(raw[i]) < 0)
            out.push(raw[i])
    }
    return out
}

function withClock(list, zone) {
    var out = parseClocks(JSON.stringify(list || []))
    if (isZone(zone) && out.indexOf(zone) < 0 && out.length < MAX_WORLD_CLOCKS)
        out.push(zone)
    return JSON.stringify(out)
}

function withoutClock(list, zone) {
    return JSON.stringify(parseClocks(JSON.stringify(list || [])).filter(function (z) { return z !== zone }))
}

function movedClock(list, zone, step) {
    var out = parseClocks(JSON.stringify(list || []))
    var i = out.indexOf(zone)
    var j = i + step

    if (i < 0 || j < 0 || j >= out.length)
        return JSON.stringify(out)

    out.splice(i, 1)
    out.splice(j, 0, zone)
    return JSON.stringify(out)
}

// The zone's offset from UTC now, read with `date` in that zone (coreutils,
// always there): `env TZ=Asia/Tokyo date +%z` prints "+0900".
function offsetCommand(zone) {
    return isZone(zone) ? ["env", "TZ=" + zone, "date", "+%z"] : []
}

// "+0900" -> 540, "-0330" -> -210; NaN when not an offset.
function parseOffset(text) {
    var m = /^([+-])(\d{2})(\d{2})$/.exec(String(text || "").trim())
    if (!m)
        return NaN
    var minutes = Number(m[2]) * 60 + Number(m[3])
    return m[1] === "-" ? -minutes : minutes
}

// 420 -> "UTC+7", 330 -> "UTC+5:30", 0 -> "UTC", -210 -> "UTC−3:30".
function offsetLabel(minutes) {
    if (!isFinite(minutes))
        return ""
    if (minutes === 0)
        return "UTC"
    var a = Math.abs(minutes)
    var text = String(Math.floor(a / 60)) + (a % 60 !== 0 ? ":" + ("0" + (a % 60)).slice(-2) : "")
    return "UTC" + (minutes < 0 ? "\u2212" : "+") + text
}

// The local wall time moved to a zone `zoneOffset` minutes from UTC. `now`
// is a Date; its own offset comes from getTimezoneOffset().
function zoneDate(now, zoneOffset) {
    // Read the zone's wall clock from UTC fields, then build a local date with it. Shifting by our own offset of
    // today was an hour off for the hours around our own daylight-saving change (R67).
    var t = new Date(now.getTime() + zoneOffset * 60000)
    return new Date(t.getUTCFullYear(), t.getUTCMonth(), t.getUTCDate(),
                    t.getUTCHours(), t.getUTCMinutes(), t.getUTCSeconds(), t.getUTCMilliseconds())
}

// How far the zone is from here: "+2 h", "−5 h 30 min", "Same time".
function differenceLabel(zoneOffset, localOffset) {
    var d = zoneOffset - localOffset

    if (!isFinite(d))
        return ""
    if (d === 0)
        return "Same time"

    var a = Math.abs(d)
    var text = (Math.floor(a / 60) > 0 ? Math.floor(a / 60) + " h" : "") + (a % 60 !== 0 ? (a >= 60 ? " " : "") + (a % 60) + " min" : "")
    return (d < 0 ? "\u2212" : "+") + text
}

// "Today", "Tomorrow" or "Yesterday" for a zone's date against ours.
// Whole calendar days from `now`'s date to `there`'s date (DST-safe).
function dayDifference(now, there) {
    var a = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate())
    var b = Date.UTC(there.getFullYear(), there.getMonth(), there.getDate())
    return Math.round((b - a) / 86400000)
}

// "Today", "Tomorrow" or "Yesterday" for a selected day; "" for any other day.
function nearDayLabel(now, there) {
    var days = dayDifference(now, there)
    return days === 0 ? "Today" : days === 1 ? "Tomorrow" : days === -1 ? "Yesterday" : ""
}

function dayLabel(now, there) {
    var a = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate())
    var b = Date.UTC(there.getFullYear(), there.getMonth(), there.getDate())
    var days = Math.round((b - a) / 86400000)
    return days > 0 ? "Tomorrow" : days < 0 ? "Yesterday" : "Today"
}

// ISO 8601 week number: the week with the year's first Thursday is week 1,
// weeks start on Monday. Computed on the calendar date alone (UTC arithmetic,
// so a daylight-saving change cannot shift it).
function isoWeek(date) {
    var d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
    var weekday = (d.getUTCDay() + 6) % 7
    d.setUTCDate(d.getUTCDate() - weekday + 3)
    var firstThursday = new Date(Date.UTC(d.getUTCFullYear(), 0, 4))
    var firstWeekday = (firstThursday.getUTCDay() + 6) % 7
    firstThursday.setUTCDate(firstThursday.getUTCDate() - firstWeekday + 3)
    return 1 + Math.round((d - firstThursday) / (7 * 86400000))
}

// The ISO week of row `row` (0-5) of a month grid that starts on `firstDayOfWeek` (0 Sunday .. 6 Saturday; 7 is
// read as Sunday) and whose first row holds the 1st. Read from the Monday in that row: Qt's own week numbers use
// the row's first cell, so a grid starting on Sunday showed one week too low (R67).
function rowWeek(year, month, row, firstDayOfWeek) {
    var first = Number(firstDayOfWeek) % 7
    var start = new Date(year, month, 1, 12)
    start.setDate(start.getDate() - ((start.getDay() - first + 7) % 7) + row * 7)
    var monday = new Date(start.getFullYear(), start.getMonth(), start.getDate() + (1 - first + 7) % 7, 12)
    return isoWeek(monday)
}

// 1 on 1 January, 365 or 366 on 31 December.
function dayOfYear(date) {
    var start = Date.UTC(date.getFullYear(), 0, 1)
    var today = Date.UTC(date.getFullYear(), date.getMonth(), date.getDate())
    return 1 + Math.round((today - start) / 86400000)
}

function daysInYear(year) {
    return (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0 ? 366 : 365
}
