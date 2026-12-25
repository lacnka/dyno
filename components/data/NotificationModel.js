.pragma library

// Pure helpers for the notification centre: normalising what `makoctl list -j`
// returns, grouping history by application, per-application mute lists and
// action buttons. No I/O; unit-tested with Node (tests/unit/notification-model.test.cjs).

// The notification program that runs already (the first of them), or nothing.
// Read from /proc: it needs no other program, and asking one by D-Bus could
// start it. A name in /proc has at most 15 letters.
var PROBE_COMMAND = ["sh", "-c",
    'for f in /proc/[0-9]*/comm; do [ -O "$f" ] || continue; read -r n < "$f" 2>/dev/null || continue; '
    + 'case $n in mako|.mako-wrapped) echo mako; exit 0 ;; dunst|.dunst-wrapped) echo dunst; exit 0 ;; '
    + 'swaync|.swaync-wrapped) echo swaync; exit 0 ;; fnott) echo fnott; exit 0 ;; esac; done; exit 0']

// One of Quickshell's own notifications as `makoctl list -j` has it.
function fromServer(n) {
    var actions = {}

    Array.prototype.forEach.call(n.actions || [], function (a) { actions[a.identifier] = a.text })

    return { id: n.id, app_name: n.appName, app_icon: n.appIcon || n.image || n.desktopEntry || "",
        summary: n.summary, body: n.body, urgency: Number(n.urgency), actions: actions,
        kept: n.lastGeneration === true }
}

// The oldest ones above the number that is kept; urgent ones stay.
var KEPT = 100

function surplus(list) {
    return list.length <= KEPT ? [] : list.filter(function (n) { return !isCritical(n) })
        .sort(function (a, b) { return Number(a.id) - Number(b.id) })
        .slice(0, list.length - KEPT)
}

function appKey(name) {
    return String(name || "").trim().toLowerCase()
}

function appLabel(item) {
    var name = plainText(item && item.app_name).trim()
    return name.length > 0 ? name : "Application"
}

// Mako lists actions as an object { key: label }; other tools use an array of
// { key, label } or [key, label]. Anything else yields no actions. The
// implicit "default" action (a click on the body) is not shown as a button.
function normalizeActions(raw) {
    var actions = []

    if (Array.isArray(raw)) {
        for (var i = 0; i < raw.length; ++i) {
            var entry = raw[i]

            if (Array.isArray(entry) && entry.length >= 2)
                actions.push({ key: String(entry[0]), label: plainText(entry[1]) })
            else if (entry && typeof entry === "object" && entry.key !== undefined)
                actions.push({ key: String(entry.key), label: plainText(entry.label !== undefined ? entry.label : entry.key) })
        }
    } else if (raw && typeof raw === "object") {
        for (var key in raw)
            actions.push({ key: String(key), label: plainText(raw[key]) })
    }

    return actions.filter(function (action) {
        return action.key !== "default" && action.label.length > 0
    })
}

var NAMED_ENTITIES = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " " }

// Notification text may carry Pango/HTML markup (the notification spec allows
// <b>, <i>, <u>, <a>, <img>). It is shown as plain text: tags are removed
// (<br> becomes a line break) and entities are decoded afterwards, so an
// escaped "&lt;b&gt;" still reads as "<b>".
function plainText(text) {
    var out = String(text === undefined || text === null ? "" : text)
        .replace(/<\s*br\s*\/?\s*>/gi, "\n")
        .replace(/<\/?[a-zA-Z!][^>]*>/g, "")

    out = out.replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, function (whole, body) {
        if (body.charAt(0) === "#") {
            var code = body.charAt(1).toLowerCase() === "x"
                ? parseInt(body.slice(2), 16)
                : parseInt(body.slice(1), 10)

            return code > 0 && code < 0x110000 && !(code >= 0xd800 && code < 0xe000)
                ? String.fromCodePoint(code)
                : ""
        }

        var named = NAMED_ENTITIES[body.toLowerCase()]

        return named === undefined ? whole : named
    })

    return out
}

function normalize(item) {
    var copy = {}

    for (var field in item)
        copy[field] = item[field]

    copy.app = appLabel(item)
    copy.actions = normalizeActions(item && item.actions)

    copy.summary = plainText(item && item.summary)
    copy.body = plainText(item && item.body)
    copy.app_name = plainText(item && item.app_name)

    return copy
}

// Newest first (higher id = newer), grouped so that every application's
// notifications are adjacent, with the application that notified most
// recently on top.
function arrange(list) {
    var items = (Array.isArray(list) ? list : [])
        .filter(function (item) { return item && item.id !== undefined })
        .map(normalize)

    items.sort(function (a, b) { return Number(b.id) - Number(a.id) })

    var order = []
    // Null prototype: an application called "constructor" is only a name.
    var groups = Object.create(null)

    items.forEach(function (item) {
        var key = appKey(item.app)

        if (!groups[key]) {
            groups[key] = []
            order.push(key)
        }

        groups[key].push(item)
    })

    var result = []

    order.forEach(function (key) {
        groups[key].forEach(function (item) {
            item.groupCount = groups[key].length
            result.push(item)
        })
    })

    return result
}

// Number of group headers the list shows for its first `limit` notifications
// (one per run of the same application; `arrange` keeps an application together).
function sectionCount(list, limit) {
    var rows = Math.max(0, Math.floor(Number(limit)) || 0)
    var items = Array.isArray(list) ? list.slice(0, rows) : []
    var count = 0
    var previous

    items.forEach(function (item, index) {
        var app = item ? item.app : undefined

        if (index === 0 || app !== previous)
            count++

        previous = app
    })

    return count
}

// =================================
// MUTE LIST (stored as a JSON array string in the preferences)
// =================================

function parseMuted(text) {
    try {
        var parsed = JSON.parse(String(text || "[]"))

        if (!Array.isArray(parsed))
            return []

        return parsed
            .map(function (name) { return String(name).trim() })
            .filter(function (name) { return name.length > 0 })
    } catch (error) {
        return []
    }
}

function isMuted(text, app) {
    var key = appKey(app)

    return key.length > 0 && parseMuted(text).some(function (name) {
        return appKey(name) === key
    })
}

// Returns the new stored string with `app` muted or un-muted.
function toggleMuted(text, app) {
    var key = appKey(app)
    var list = parseMuted(text)

    if (key.length === 0)
        return JSON.stringify(list)

    var present = list.some(function (name) { return appKey(name) === key })

    list = present
        ? list.filter(function (name) { return appKey(name) !== key })
        : list.concat([String(app).trim()])

    return JSON.stringify(list)
}

// Every application that is muted or has a notification in the history, once
// each (names compare without case), sorted by name:
// [{ name, muted }]. The name keeps the spelling of the mute list first, then
// the first spelling seen in the history. Used by Settings > Notifications.
function knownApps(mutedText, items) {
    var seen = Object.create(null)
    var apps = []

    function add(name, muted) {
        var label = String(name || "").trim()
        var key = appKey(label)

        if (key.length === 0)
            return

        if (seen[key] === undefined) {
            seen[key] = apps.length
            apps.push({ name: label, muted: muted })
        } else if (muted) {
            apps[seen[key]].muted = true
        }
    }

    parseMuted(mutedText).forEach(function (name) { add(name, true) })

    var list = Array.isArray(items) ? items : []

    list.forEach(function (item) {
        add(item && (item.app || item.app_name), false)
    })

    apps.sort(function (a, b) {
        var x = appKey(a.name)
        var y = appKey(b.name)

        return x < y ? -1 : x > y ? 1 : 0
    })

    return apps
}

// `makoctl invoke -n <id> <action>`; a numeric id and a plain key (never starting with "-") are accepted.
function invokeCommand(id, key) {
    var number = Number(id)

    if (!isFinite(number) || number < 0 || Math.floor(number) !== number)
        return null

    var action = String(key || "")

    if (!/^[A-Za-z0-9._:][A-Za-z0-9._:-]*$/.test(action))
        return null

    return ["makoctl", "invoke", "-n", String(number), action]
}

// The new and the changed ones of a list: one that an application replaced keeps
// its id and says something else.
function changedItems(items, before) {
    var old = Object.create(null)

    before.forEach(function (item) { old[String(item.id)] = item })

    return items.filter(function (item) {
        var was = old[String(item.id)]

        return was === undefined || was.summary !== item.summary || was.body !== item.body
            || was.app_name !== item.app_name
    })
}

// One line of dbus-monitor about who owns the name of the notification daemon.
// `state` starts as 0 and is given back; `owner` is null until the line that
// tells it ("" when nobody does: the daemon ended).
function ownerLine(state, line) {
    if (line.indexOf("member=") >= 0)
        return { state: line.indexOf("member=NameOwnerChanged") >= 0 ? 1 : 0, owner: null }

    var m = state > 0 ? /^\s+string "(.*)"$/.exec(line) : null

    if (m === null)
        return { state: 0, owner: null }

    // The name, its old owner, its new owner.
    return state < 3 ? { state: state + 1, owner: null } : { state: 0, owner: m[1] }
}

// Mako mode that hides the daemon's own banners while DynoShell draws them.
var BANNER_MODE = "dynoshell"

function suppressCommand(enable) {
    return ["makoctl", "mode", enable ? "-a" : "-r", BANNER_MODE]
}

// Mako reports urgency as 0/1/2 or as a word, depending on the version.
function isCritical(item) {
    var urgency = item ? item.urgency : undefined

    return Number(urgency) === 2 || String(urgency || "").toLowerCase() === "critical"
}

// Which new notifications may raise a banner. Muted applications never do.
// While Do Not Disturb is on only critical ones do (they are meant to break
// through); everything still reaches the history.
// The new notifications that play the notification sound: not muted apps, and not DynoShell's own
// (reminders and battery notices), whose own sound already plays (R67: they played two sounds).
function audibleCandidates(items, mutedText) {
    return bannerCandidates(items, mutedText, false).filter(function (item) {
        return String(item.app || "").trim().toLowerCase() !== "dynoshell"
    })
}

function bannerCandidates(items, mutedText, dnd) {
    return (Array.isArray(items) ? items : []).filter(function (item) {
        // `kept`: it was there before DynoShell reloaded.
        if (item.kept === true || isMuted(mutedText, item.app))
            return false

        return !dnd || isCritical(item)
    })
}
