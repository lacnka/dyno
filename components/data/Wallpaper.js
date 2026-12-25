.pragma library

// Wallpaper drawn by DynoShell (Settings > Wallpaper): which picture each
// screen shows, how it is fitted, the folder of pictures (listed with one
// `find`), the slideshow order, and other wallpaper programs that would draw
// at the same time.

var EXTENSIONS = ["jpg", "jpeg", "png", "webp", "bmp", "gif"]

var FILL_OPTIONS = [
    { value: "fill", label: "Fill the screen (crop)" },
    { value: "fit", label: "Fit inside (bars)" },
    { value: "stretch", label: "Stretch" },
    { value: "center", label: "Centre, actual size" },
    { value: "tile", label: "Tile" }
]

var SLIDESHOW_OPTIONS = [
    { value: "0", label: "Never" },
    { value: "5", label: "Every 5 minutes" },
    { value: "15", label: "Every 15 minutes" },
    { value: "30", label: "Every 30 minutes" },
    { value: "60", label: "Every hour" },
    { value: "180", label: "Every 3 hours" },
    { value: "1440", label: "Every day" }
]

// Programs that draw a wallpaper too (process names).
var OTHER_TOOLS = ["swww-daemon", "awww-daemon", "hyprpaper", "swaybg", "mpvpaper", "wpaperd"]

function isImage(path) {
    var m = /\.([A-Za-z0-9]+)$/.exec(String(path || ""))
    return m !== null && EXTENSIONS.indexOf(m[1].toLowerCase()) >= 0
}

// An absolute path without control characters; "~/" becomes the home folder.
function expandHome(path, home) {
    var p = String(path || "").trim()

    if (p === "~" || p.indexOf("~/") === 0)
        p = String(home || "") + p.slice(1)

    return cleanPath(p)
}

function cleanPath(path) {
    var p = String(path || "")

    if (p.charAt(0) !== "/" || /[\u0000-\u001f]/.test(p) || p.length > 1024)
        return ""

    return p.length > 1 ? p.replace(/\/+$/, "") : p
}

// A path as a file URL an Image can load (# and ? would cut it short).
function fileUrl(path) {
    var p = cleanPath(path)

    if (p === "")
        return ""

    return "file://" + p.split("/").map(encodeURIComponent).join("/")
}

function fileName(path) {
    var p = String(path || "")
    return p.slice(p.lastIndexOf("/") + 1)
}

// The most pictures read from one folder (the grid shows a page at a time).
var MAX_PICTURES = 2000

// How deep `find` looks: the folder and up to 3 levels of folders inside it.
var MAX_DEPTH = 4

// What `find` printed (one path per line) -> the pictures, by path inside the
// folder (so the pictures of one subfolder stay together). Pictures inside a
// hidden folder (".thumbnails", ".cache") are left out.
function parseList(output, folder) {
    var base = cleanPath(folder)
    var seen = {}
    var out = []
    var lines = String(output || "").split("\n")

    for (var i = 0; i < lines.length && out.length < MAX_PICTURES; ++i) {
        var p = cleanPath(lines[i])

        if (p === "" || !isImage(p) || seen[p])
            continue

        var inside = base !== "" && p.indexOf(base + "/") === 0 ? p.slice(base.length + 1) : fileName(p)
        if (/(^|\/)\./.test(inside))
            continue

        seen[p] = true
        out.push(p)
    }

    function key(path) {
        return (base !== "" && path.indexOf(base + "/") === 0 ? path.slice(base.length + 1) : fileName(path)).toLowerCase()
    }

    out.sort(function (a, b) { return key(a).localeCompare(key(b)) || a.localeCompare(b) })
    return out
}

// Lists the pictures in `folder` and its folders (up to MAX_DEPTH), following
// links to pictures and folders kept elsewhere.
function listCommand(folder) {
    var f = cleanPath(folder)

    if (f === "")
        return []

    var names = []
    for (var i = 0; i < EXTENSIONS.length; ++i) {
        if (i > 0)
            names.push("-o")
        names.push("-iname", "*." + EXTENSIONS[i])
    }

    return ["find", "-L", f + "/", "-maxdepth", String(MAX_DEPTH), "-type", "f", "("].concat(names).concat([")"])
}

// The Pictures folder of ~/.config/user-dirs.dirs (it has the language's
// name, for example ~/Gambar or ~/Bilder), or "".
function picturesDir(userDirsText, home) {
    var m = /^\s*XDG_PICTURES_DIR\s*=\s*"([^"\n]*)"/m.exec(String(userDirsText || ""))

    if (!m)
        return ""

    var p = m[1].replace(/^\$HOME(?=\/|$)/, String(home || ""))
    p = cleanPath(p)
    return p === cleanPath(home) ? "" : p
}

// The usual wallpaper folders, most likely first.
function folderGuesses(home, pictures) {
    var h = cleanPath(home)

    if (h === "" || h === "/")
        return []

    var bases = []
    if (cleanPath(pictures) !== "")
        bases.push(cleanPath(pictures))
    bases.push(h + "/Pictures")

    var out = []
    function add(p) { if (cleanPath(p) !== "" && out.indexOf(p) < 0) out.push(p) }

    bases.forEach(function (b) { ["Wallpapers", "wallpapers", "Wallpaper", "wallpaper", "Backgrounds", "backgrounds"].forEach(function (n) { add(b + "/" + n) }) })
    ;["Wallpapers", "wallpapers", "Wallpaper", "wallpaper", ".local/share/wallpapers", ".local/share/backgrounds"].forEach(function (n) { add(h + "/" + n) })
    bases.forEach(add)
    return out
}

// Which of the guesses exist (one `find`; missing ones only print an error).
function guessCommand(guesses) {
    var list = (guesses || []).filter(function (p) { return cleanPath(p) !== "" })
    return list.length === 0 ? [] : ["find", "-L"].concat(list).concat(["-maxdepth", "0", "-type", "d"])
}

// The first guess that `find` printed, or "".
function chooseFolder(output, guesses) {
    var found = String(output || "").split("\n").map(cleanPath)

    for (var i = 0; i < (guesses || []).length; ++i) {
        if (found.indexOf(cleanPath(guesses[i])) >= 0)
            return cleanPath(guesses[i])
    }
    return ""
}

// "/home/me/Pictures/Wallpapers" -> "~/Pictures/Wallpapers".
function tildePath(path, home) {
    var p = String(path || "")
    var h = cleanPath(home)

    if (h !== "" && h !== "/" && (p === h || p.indexOf(h + "/") === 0))
        return "~" + p.slice(h.length)
    return p
}

// The slideshow's next picture after `current` (the first when unknown).
function nextPath(list, current) {
    if (!list || list.length === 0)
        return ""

    var i = list.indexOf(current)
    return list[(i + 1) % list.length]
}

// A random picture for the shuffled slideshow, never the current one when
// there is another. `random` is a number in [0, 1) (Math.random() in the
// shell; fixed in tests).
function shufflePath(list, current, random) {
    if (!list || list.length === 0)
        return ""

    var r = Math.max(0, Math.min(0.999999, Number(random) || 0))
    var i = list.indexOf(current)
    if (i < 0 || list.length === 1)
        return list[Math.floor(r * list.length)]

    // Pick among the others: skip over the current one.
    var j = Math.floor(r * (list.length - 1))
    return list[j >= i ? j + 1 : j]
}

// The slideshow's turn that `ms` is in, counted in local time, so that a picture
// for each day changes at midnight.
function turnAt(ms, minutes, zoneMinutes) {
    return Math.floor((ms - (Number(zoneMinutes) || 0) * 60000) / (Math.max(1, minutes) * 60000))
}

// The picture a slideshow starts with. It depends only on the time: a computer
// that is started every day still gets another picture each day. Shuffled, every
// picture has its turn before one comes again.
function startPath(list, turn, shuffled) {
    var n = list ? list.length : 0
    if (n === 0)
        return ""

    var at = ((turn % n) + n) % n
    if (!shuffled)
        return list[at]

    // The order of this round: the pictures sorted by a number made of name and round.
    var round = Math.floor(turn / n)
    var order = list.map(function (path) { return { path: path, key: mixed(round + "|" + path) } })
    order.sort(function (a, b) { return a.key - b.key || (a.path < b.path ? -1 : 1) })

    return order[at].path
}

// A number that says nothing about the text it was made of (FNV-1a, then stirred).
function mixed(text) {
    var h = 2166136261

    for (var i = 0; i < text.length; ++i)
        h = Math.imul(h ^ text.charCodeAt(i), 16777619)

    h = Math.imul(h ^ (h >>> 16), 2246822507)
    return (h ^ (h >>> 13)) >>> 0
}

// Whether the slideshow timer may run: on, more than one picture, and not
// paused for running on battery.
function slideshowRuns(on, count, pauseOnBattery, onBattery) {
    return !!on && count > 1 && !(pauseOnBattery && onBattery)
}

function safeScreen(name) {
    return typeof name === "string" && /^[A-Za-z0-9][A-Za-z0-9._-]{0,47}$/.test(name)
}

// The stored per-screen pictures -> { screen: path }; bad entries are dropped.
function parsePerScreen(text) {
    var raw

    try {
        raw = JSON.parse(String(text || ""))
    } catch (e) {
        return {}
    }

    var out = {}

    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out

    for (var key in raw) {
        var p = cleanPath(raw[key])
        if (safeScreen(key) && p !== "")
            out[key] = p
    }

    return out
}

// `map` with `screen` set to `path` ("" removes it), as sorted JSON text.
function withScreen(map, screen, path) {
    var next = parsePerScreen(JSON.stringify(map || {}))

    if (!safeScreen(screen))
        return serialize(next)

    var p = cleanPath(path)

    if (p === "")
        delete next[screen]
    else
        next[screen] = p

    return serialize(next)
}

function serialize(map) {
    var keys = Object.keys(map || {}).sort()
    var out = {}

    for (var i = 0; i < keys.length; ++i)
        out[keys[i]] = map[keys[i]]

    return JSON.stringify(out)
}

// The picture a screen shows: its own one, else the slideshow's, else the
// common one.
function pathFor(screen, perScreen, slideshowPath, path) {
    if (perScreen && perScreen[screen])
        return perScreen[screen]

    return slideshowPath || path || ""
}

// How an Image draws: Qt's fill mode name and whether it is decoded at the
// screen's size (fill, fit and stretch need no more pixels than the screen
// has; centre and tile show the picture at its own size).
function fill(mode) {
    switch (mode) {
    case "fit": return { fillMode: "PreserveAspectFit", screenSized: true }
    case "stretch": return { fillMode: "Stretch", screenSized: true }
    case "center": return { fillMode: "Pad", screenSized: false }
    case "tile": return { fillMode: "Tile", screenSized: false }
    default: return { fillMode: "PreserveAspectCrop", screenSized: true }
    }
}

// `pgrep -l -x 'a|b'` prints "1234 name" lines -> the names, once each.
function parseRunning(output) {
    var out = []
    var lines = String(output || "").split("\n")

    for (var i = 0; i < lines.length; ++i) {
        var m = /^\s*\d+\s+(\S+)\s*$/.exec(lines[i])

        if (m && OTHER_TOOLS.indexOf(m[1]) >= 0 && out.indexOf(m[1]) < 0)
            out.push(m[1])
    }

    return out
}

var RUNNING_COMMAND = ["pgrep", "-l", "-x", OTHER_TOOLS.join("|")]

function stopCommand(name) {
    return OTHER_TOOLS.indexOf(name) >= 0 ? ["pkill", "-x", name] : []
}

// ---------------------------------------------------------------------------
// Parallax: the picture is a little larger than the screen and slides as the
// screen's workspace changes (workspace 1 at one end, the last at the other).
// ---------------------------------------------------------------------------

var PARALLAX_DEFAULT_WORKSPACES = 10

// Where workspace `id` sits on the slide, 0..1; -1 for a special workspace
// (a scratchpad, id <= 0) or no workspace: the picture then stays put.
// Workspaces past `count` sit at the far end.
function parallaxPosition(id, count) {
    var n = Math.round(Number(count))
    var w = Number(id)
    if (!isFinite(w) || w <= 0)
        return -1
    if (!(n >= 2))
        n = PARALLAX_DEFAULT_WORKSPACES
    return Math.max(0, Math.min(1, (Math.min(Math.round(w), n) - 1) / (n - 1)))
}

// The picture's box for a screen of width x height: `amount` is how much
// larger it is, in percent of the screen (0 = no parallax), `position` 0..1.
function parallaxBox(width, height, amount, direction, position) {
    var w = Math.max(0, Number(width) || 0)
    var h = Math.max(0, Number(height) || 0)
    var extra = Math.max(0, Math.min(50, Number(amount) || 0)) / 100
    var p = Math.max(0, Math.min(1, Number(position) || 0))

    if (direction === "vertical")
        return { x: 0, y: -Math.round(p * h * extra), width: w, height: Math.round(h * (1 + extra)) }
    return { x: -Math.round(p * w * extra), y: 0, width: Math.round(w * (1 + extra)), height: h }
}
