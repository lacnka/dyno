.pragma library

// R54 updater: what the Updates page and UpdateManager show and run. The
// work itself is done by scripts/dynoshell-update; this file reads its JSON
// answer, decides when the daily check is due and builds its argument lists
// (never a shell string).

var DAY_MS = 24 * 60 * 60 * 1000
var RETRY_MS = 60 * 60 * 1000
// The daily check waits this long after the shell starts.
var START_DELAY_MS = 8000
// The shell reports "started fine" after running this long.
var STARTED_FINE_MS = 6000
var CHANNELS = ["stable", "main"]
var MAX_NOTES = 40

function validChannel(channel) {
    return CHANNELS.indexOf(String(channel)) >= 0 ? String(channel) : "stable"
}

function shortCommit(commit) {
    var text = String(commit || "")
    return /^[0-9a-f]{7,40}$/.test(text) ? text.slice(0, 7) : ""
}

function versionLabel(version, commit) {
    var v = String(version || "")
    var c = shortCommit(commit)
    if (v === "" || v === "unknown")
        return c !== "" ? "build " + c : "unknown version"
    return c !== "" ? v + " (" + c + ")" : v
}

function emptyStatus() {
    return {
        ok: false, channel: "stable", current: { version: "", commit: "" }, checkedAt: 0,
        available: null, ready: false, selfTest: "", installAtLogin: false, problem: "",
        result: "", history: [], pending: false, declined: ""
    }
}

// The last JSON line of `dynoshell-update --json`, made safe to show.
function parseStatus(text) {
    var status = emptyStatus()
    var lines = String(text || "").trim().split("\n")
    var raw = null
    try {
        raw = JSON.parse(lines[lines.length - 1])
    } catch (e) {
        return status
    }
    if (!raw || typeof raw !== "object")
        return status
    status.ok = true
    status.channel = validChannel(raw.channel)
    if (raw.current && typeof raw.current === "object")
        status.current = { version: String(raw.current.version || ""), commit: String(raw.current.commit || "") }
    status.checkedAt = Number(raw.checkedAt) > 0 ? Number(raw.checkedAt) : 0
    var a = raw.available
    if (a && typeof a === "object" && a.version) {
        status.available = {
            version: String(a.version), commit: String(a.commit || ""), channel: validChannel(a.channel),
            notes: String(a.notes || ""), date: String(a.date || "")
        }
    }
    var p = raw.prepared
    status.ready = !!(p && status.available && p.version === status.available.version
                      && String(p.commit || "") === status.available.commit)
    status.selfTest = p && p.selfTest ? String(p.selfTest) : ""
    status.installAtLogin = raw.installAtLogin === true
    status.problem = String(raw.problem || "")
    status.result = String(raw.result || "")
    status.pending = raw.pending === true
    status.declined = String(raw.declined || "")
    status.history = Array.isArray(raw.history) ? raw.history.slice(0, 3).map(function (h) {
        return { version: String(h.version || ""), commit: String(h.commit || ""),
                 leftAt: Number(h.leftAt) || 0, reason: String(h.reason || "") }
    }) : []
    return status
}

// The daily check: due when never checked or a day has passed.
function isDue(checkedAtSeconds, nowMs) {
    var last = Number(checkedAtSeconds) * 1000
    return !(last > 0) || nowMs - last >= DAY_MS || last > nowMs + DAY_MS
}

function msUntilDue(checkedAtSeconds, nowMs) {
    if (isDue(checkedAtSeconds, nowMs))
        return 0
    return Math.max(60000, Number(checkedAtSeconds) * 1000 + DAY_MS - nowMs)
}

// When to look again: a check that got no answer (no internet yet) is tried again soon.
function nextCheckMs(checkedAtSeconds, nowMs) {
    return msUntilDue(checkedAtSeconds, nowMs) || RETRY_MS
}

// "What's new": the lines of the notes, bullets and blank lines dropped.
function noteLines(notes) {
    var out = []
    String(notes || "").split("\n").forEach(function (line) {
        var text = line.replace(/^\s*(?:[-*+]|\d+\.)\s+/, "").replace(/^#+\s*/, "").trim()
        if (text !== "" && out.length < MAX_NOTES)
            out.push(text)
    })
    return out
}

function timeAgo(seconds, nowMs) {
    var s = Number(seconds)
    if (!(s > 0))
        return "never"
    var minutes = Math.floor((nowMs - s * 1000) / 60000)
    if (minutes < 1)
        return "just now"
    if (minutes < 60)
        return minutes === 1 ? "1 minute ago" : minutes + " minutes ago"
    var hours = Math.floor(minutes / 60)
    if (hours < 24)
        return hours === 1 ? "1 hour ago" : hours + " hours ago"
    var days = Math.floor(hours / 24)
    return days === 1 ? "yesterday" : days + " days ago"
}

// The one line at the top of the Updates page.
function headline(status, busy) {
    if (busy === "check")
        return "Checking for updates…"
    if (busy === "install")
        return "Installing the update…"
    if (busy === "rollback")
        return "Going back…"
    if (!status || !status.ok)
        return "Update status is not known yet."
    if (status.installAtLogin && status.available)
        return "DynoShell " + status.available.version + " installs when you next log in."
    if (status.available && status.ready)
        return "DynoShell " + versionLabel(status.available.version, status.available.commit) + " is ready to install."
    if (status.available)
        return "DynoShell " + versionLabel(status.available.version, status.available.commit) + " is available."
    if (status.result === "skipped-metered")
        return "The daily check waits while your connection is metered."
    return "DynoShell is up to date."
}

// Whether the shell may restart itself now, and why not.
function restartBlock(locked, fullscreen) {
    if (locked)
        return "The screen is locked; DynoShell restarts after you unlock."
    if (fullscreen)
        return "A full-screen app is open; DynoShell restarts when it leaves full screen."
    return ""
}

// An update is ready and the person did not go back from it: the lock screen says so.
function reminds(status) {
    return !!status && status.ok && status.available !== null && status.ready
        && status.available.version !== status.declined
}

// The quiet dot on the Settings button: an update is ready or something went wrong.
function needsAttention(status) {
    return !!status && status.ok && (reminds(status) || status.problem !== "")
}

function checkArgs(channel, automatic) {
    var args = ["--channel", validChannel(channel)]
    if (automatic)
        args.push("--auto")
    return args.concat(["--json"])
}

// "now", "login", or "never": forget the wish for the next login.
function applyArgs(restart) {
    return ["--apply", "--restart", restart === "login" || restart === "never" ? restart : "now", "--json"]
}

function rollbackArgs(index) {
    var n = Math.max(1, Math.min(3, Math.floor(Number(index) || 1)))
    return ["--rollback", String(n), "--json"]
}

var STATUS_ARGS = ["--status", "--json"]
var CONFIRM_ARGS = ["--confirm", "--json"]
