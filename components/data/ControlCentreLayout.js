.pragma library

// What the Control Centre shows and in which order (Settings > Control Centre).
// Both lists are kept in the settings as names with commas between them:
// "media,levels,connections,buttons". Pure; tested in
// tests/unit/control-centre-layout.test.cjs.

var PARTS = [
    { id: "media", title: "Music", subtitle: "The playing song with its cover and buttons", icon: "media" },
    { id: "levels", title: "Volume and brightness", subtitle: "Two sliders", icon: "sound" },
    { id: "connections", title: "Wi-Fi and Bluetooth", subtitle: "Two cards that open into lists", icon: "wifi" },
    { id: "buttons", title: "Buttons", subtitle: "The round buttons, chosen below", icon: "controlcentre" }
]

// `label` is the short name under a button; `offIcon` is drawn while it is off.
var BUTTONS = [
    { id: "dnd", title: "Do Not Disturb", label: "Silence", subtitle: "Holds notifications back", icon: "dnd", offIcon: "dnd-off" },
    { id: "caffeine", title: "Caffeine", label: "Caffeine", subtitle: "Keeps the computer awake", icon: "caffeine", offIcon: "caffeine-off" },
    { id: "screenshot", title: "Screenshot", label: "Screenshot", subtitle: "A picture of the whole screen", icon: "screenshot" },
    { id: "recording", title: "Screen Recording", label: "Record", subtitle: "Right click it for the microphone", icon: "screen-recording" },
    { id: "localsend", title: "LocalSend", label: "LocalSend", subtitle: "Opens the LocalSend app", icon: "network" },
    { id: "darkmode", title: "Dark Mode", label: "Dark Mode", subtitle: "Dark or light", icon: "darkmode" },
    { id: "nightlight", title: "Night Light", label: "Night Light", subtitle: "Warmer colours, as set in Settings > Display", icon: "night-light" },
    { id: "mute", title: "Mute", label: "Mute", subtitle: "Turns the sound off and on", icon: "volume-muted", offIcon: "volume" },
    { id: "lock", title: "Lock", label: "Lock", subtitle: "Locks the screen at once", icon: "lock" },
    { id: "settings", title: "Settings", label: "Settings", subtitle: "Opens the Settings window", icon: "settings" }
]

var DEFAULT_PARTS = "media,levels,connections,buttons"
var DEFAULT_BUTTONS = "dnd,caffeine,screenshot,recording,localsend,darkmode"

// At most this many buttons beside each other; more go in two rows.
var MOST_IN_A_ROW = 6

function find(known, id) {
    for (var i = 0; i < known.length; ++i)
        if (known[i].id === id)
            return known[i]
    return null
}

// The chosen entries, in order. Unknown and repeated names are skipped; when
// nothing is left it is the usual list, so the popup is never empty.
function chosen(text, known, usual) {
    var out = []
    String(text).split(",").forEach(function (name) {
        var entry = find(known, name.trim())
        if (entry && out.indexOf(entry) < 0)
            out.push(entry)
    })
    return out.length > 0 || text === usual ? out : chosen(usual, known, usual)
}

function parts(text) { return chosen(text, PARTS, DEFAULT_PARTS) }
function buttons(text) { return chosen(text, BUTTONS, DEFAULT_BUTTONS) }

// Those that can still be added.
function others(list, known) {
    return known.filter(function (entry) { return !find(list, entry.id) })
}

function write(list) {
    return list.map(function (entry) { return entry.id }).join(",")
}

// Each returns the new text.
function moved(list, id, toIndex) {
    var entry = find(list, id)
    if (!entry)
        return write(list)
    var out = list.filter(function (other) { return other !== entry })
    out.splice(Math.max(0, Math.min(out.length, toIndex)), 0, entry)
    return write(out)
}

function added(list, id, known) {
    var entry = find(known, id)
    return write(entry && !find(list, id) ? list.concat([entry]) : list)
}

// The last one stays.
function removed(list, id) {
    var out = list.filter(function (entry) { return entry.id !== id })
    return write(out.length > 0 ? out : list)
}

// How `count` buttons are put: the rows, and the columns of the fullest one.
function grid(count) {
    var rows = Math.max(1, Math.ceil(count / MOST_IN_A_ROW))
    return { rows: rows, columns: Math.max(1, Math.ceil(count / rows)) }
}

// The place of a button: its row, its column, and how many columns are empty in
// that row (a shorter last row is centred).
function place(index, count) {
    var columns = grid(count).columns
    var row = Math.floor(index / columns)
    return { row: row, column: index % columns, empty: columns - Math.min(columns, count - row * columns) }
}
