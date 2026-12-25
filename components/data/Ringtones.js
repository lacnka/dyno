.pragma library
.import "TimeWindow.js" as TimeWindow

// Ringtones (R63): which sound plays for which event, from which pack, how
// loud, and when DynoShell keeps quiet. Pure logic; SoundManager plays.
//
// A tone is written as a string:
//   ""                    the event's default: its long ringtone for alarms
//                         and the timer, else the pack's own sound
//   "pack:<pack>/<sound>" a built-in sound, e.g. "pack:bells/reminder"
//   "ring:<ringtone>"     a long ringtone (R66): alarms, timer, reminders only
//   "alert:<sound>"       one of the 60 single alert sounds (R66)
//   "file:<absolute path>" a sound file of your own
//   "none"                silent
//
// The sounds are made by scripts/make-tones.py (the classic six packs) and
// scripts/make-sounds.py (everything else); both are original.

var PACKS = [
    { id: "glass", name: "Glass", family: "classic", blurb: "Clear and sparkling, like a tapped glass." },
    { id: "wood", name: "Wood", family: "classic", blurb: "A soft marimba: warm and round." },
    { id: "bubbles", name: "Bubbles", family: "classic", blurb: "Playful rising blips." },
    { id: "bells", name: "Bells", family: "classic", blurb: "Warm chimes with a long ring." },
    { id: "kalimba", name: "Kalimba", family: "classic", blurb: "A plucked thumb piano." },
    { id: "aurora", name: "Aurora", family: "classic", blurb: "Soft, airy chords." },
    { id: "acorn", name: "Acorn", family: "mallets", blurb: "Round marimba taps." },
    { id: "timber", name: "Timber", family: "mallets", blurb: "Hollow wood with a marimba underneath." },
    { id: "lilac", name: "Lilac", family: "mallets", blurb: "A soft vibraphone shimmer." },
    { id: "tropic", name: "Tropic", family: "mallets", blurb: "A sunny steel drum." },
    { id: "felt", name: "Felt", family: "keys", blurb: "Warm electric piano chords." },
    { id: "parlor", name: "Parlor", family: "keys", blurb: "A tiny celesta, bright and polite." },
    { id: "lullaby", name: "Lullaby", family: "keys", blurb: "A wind-up music box." },
    { id: "nocturne", name: "Nocturne", family: "keys", blurb: "Electric piano at night, with a soft haze." },
    { id: "belfry", name: "Belfry", family: "chimes", blurb: "Big bells ringing out." },
    { id: "windchime", name: "Wind Chime", family: "chimes", blurb: "Tubes swaying in the breeze." },
    { id: "halo", name: "Halo", family: "chimes", blurb: "Glass chords over a breath of air." },
    { id: "prism", name: "Prism", family: "chimes", blurb: "Bright glockenspiel runs." },
    { id: "lyre", name: "Lyre", family: "strings", blurb: "A harp rippling upwards." },
    { id: "sakura", name: "Sakura", family: "strings", blurb: "A koto with a gentle echo." },
    { id: "mbira", name: "Mbira", family: "strings", blurb: "Thumb piano in pairs." },
    { id: "willow", name: "Willow", family: "strings", blurb: "A harp and a flute together." },
    { id: "reed", name: "Reed", family: "airy", blurb: "A breathy flute." },
    { id: "mist", name: "Mist", family: "airy", blurb: "Soft choir-like chords." },
    { id: "cumulus", name: "Cumulus", family: "airy", blurb: "A warm cloud of a pad with a bell on top." },
    { id: "dewdrop", name: "Dewdrop", family: "airy", blurb: "Water drops, rising." },
    { id: "pixel", name: "Pixel", family: "digital", blurb: "Clean little beeps." },
    { id: "neon", name: "Neon", family: "digital", blurb: "Synth plucks with an echo." },
    { id: "byte", name: "Byte", family: "digital", blurb: "Pure tones in octaves." },
    { id: "orbit", name: "Orbit", family: "digital", blurb: "Glassy synth sparkles." }
]

var FAMILIES = [
    { id: "classic", label: "Classic" }, { id: "mallets", label: "Mallets" }, { id: "keys", label: "Keys" },
    { id: "chimes", label: "Chimes" }, { id: "strings", label: "Strings" }, { id: "airy", label: "Airy" },
    { id: "digital", label: "Digital" }
]

// Long ringtones (R66): about 25 seconds each, looping, starting softly.
var RINGTONES = [
    { id: "first-light", name: "First Light", mood: "gentle", blurb: "A music box over warm keys, waking slowly." },
    { id: "sunroom", name: "Sunroom", mood: "gentle", blurb: "Vibraphone and a flute in morning light." },
    { id: "meadow", name: "Meadow", mood: "gentle", blurb: "A harp in three-four, with a soft flute." },
    { id: "lantern", name: "Lantern", mood: "gentle", blurb: "A celesta and a low chime glowing in the dark." },
    { id: "orchard", name: "Orchard", mood: "bright", blurb: "A cheerful marimba with bass and shaker." },
    { id: "kite", name: "Kite", mood: "bright", blurb: "A glockenspiel tune riding over a harp." },
    { id: "copper", name: "Copper", mood: "bright", blurb: "A sunny steel drum with a skipping beat." },
    { id: "sparkler", name: "Sparkler", mood: "bright", blurb: "Fast shining arpeggios and a glassy tune." },
    { id: "origami", name: "Origami", mood: "playful", blurb: "Tiptoeing plucks and a hollow woodblock." },
    { id: "firefly", name: "Firefly", mood: "playful", blurb: "A music box with little drops of light." },
    { id: "paper-boat", name: "Paper Boat", mood: "playful", blurb: "A kalimba rocking over a low marimba." },
    { id: "hopscotch", name: "Hopscotch", mood: "playful", blurb: "A bouncing celesta and a skipping bass." },
    { id: "tidepool", name: "Tidepool", mood: "dreamy", blurb: "Floating bells, falling drops and a warm haze." },
    { id: "lagoon", name: "Lagoon", mood: "dreamy", blurb: "Vibraphone ripples on a calm, open sea." },
    { id: "comet-tail", name: "Comet Tail", mood: "dreamy", blurb: "Glassy arpeggios trailing over a deep chime." },
    { id: "velvet", name: "Velvet", mood: "dreamy", blurb: "Smooth seventh chords on electric piano." },
    { id: "driftwood", name: "Driftwood", mood: "groove", blurb: "A laid-back marimba groove." },
    { id: "clockwork", name: "Clockwork", mood: "groove", blurb: "Ticking plucks and a ringing bell." },
    { id: "saltwater", name: "Saltwater", mood: "groove", blurb: "Off-beat keys and a rolling bass." },
    { id: "skyline", name: "Skyline", mood: "groove", blurb: "Night-time soul chords with a flute on top." },
    { id: "ember", name: "Ember", mood: "bold", blurb: "Driving plucks and bell stabs for deep sleepers." },
    { id: "momentum", name: "Momentum", mood: "bold", blurb: "Rushing marimba runs that build and build." },
    { id: "quartz", name: "Quartz", mood: "bold", blurb: "Bright pulses of glockenspiel and bell." },
    { id: "zephyr", name: "Zephyr", mood: "bold", blurb: "Racing plucks under a soaring flute." }
]

var MOODS = [
    { id: "gentle", label: "Gentle" }, { id: "bright", label: "Bright" }, { id: "playful", label: "Playful" },
    { id: "dreamy", label: "Dreamy" }, { id: "groove", label: "Groove" }, { id: "bold", label: "Bold" }
]

// What alarms and the timer ring with until you choose something else.
var DEFAULT_RINGTONE = "first-light"

// 60 single alert sounds (R66), in six groups.
var ALERTS = [
    { id: "glint", name: "Glint", group: "chimes" }, { id: "lumen", name: "Lumen", group: "chimes" },
    { id: "steeple", name: "Steeple", group: "chimes" }, { id: "vesper", name: "Vesper", group: "chimes" },
    { id: "spire", name: "Spire", group: "chimes" }, { id: "gleam", name: "Gleam", group: "chimes" },
    { id: "carillon", name: "Carillon", group: "chimes" }, { id: "aurum", name: "Aurum", group: "chimes" },
    { id: "solstice", name: "Solstice", group: "chimes" }, { id: "tinsel", name: "Tinsel", group: "chimes" },
    { id: "knock", name: "Knock", group: "mallets" }, { id: "tumble", name: "Tumble", group: "mallets" },
    { id: "hopper", name: "Hopper", group: "mallets" }, { id: "cascade", name: "Cascade", group: "mallets" },
    { id: "amber", name: "Amber", group: "mallets" }, { id: "shoal", name: "Shoal", group: "mallets" },
    { id: "tapper", name: "Tapper", group: "mallets" }, { id: "mallow", name: "Mallow", group: "mallets" },
    { id: "cocoa", name: "Cocoa", group: "mallets" }, { id: "rattan", name: "Rattan", group: "mallets" },
    { id: "velour", name: "Velour", group: "keys" }, { id: "foyer", name: "Foyer", group: "keys" },
    { id: "reverie", name: "Reverie", group: "keys" }, { id: "salon", name: "Salon", group: "keys" },
    { id: "hush", name: "Hush", group: "keys" }, { id: "windup", name: "Wind-up", group: "keys" },
    { id: "gala", name: "Gala", group: "keys" }, { id: "etude", name: "Etude", group: "keys" },
    { id: "lounge", name: "Lounge", group: "keys" }, { id: "postcard", name: "Postcard", group: "keys" },
    { id: "lyric", name: "Lyric", group: "plucks" }, { id: "petal", name: "Petal", group: "plucks" },
    { id: "tine", name: "Tine", group: "plucks" }, { id: "bramble", name: "Bramble", group: "plucks" },
    { id: "zither", name: "Zither", group: "plucks" }, { id: "thimble", name: "Thimble", group: "plucks" },
    { id: "quill", name: "Quill", group: "plucks" }, { id: "fable", name: "Fable", group: "plucks" },
    { id: "lute", name: "Lute", group: "plucks" }, { id: "sprig", name: "Sprig", group: "plucks" },
    { id: "drift", name: "Drift", group: "soft" }, { id: "breath", name: "Breath", group: "soft" },
    { id: "dew", name: "Dew", group: "soft" }, { id: "plume", name: "Plume", group: "soft" },
    { id: "feather", name: "Feather", group: "soft" }, { id: "murmur", name: "Murmur", group: "soft" },
    { id: "wavelet", name: "Wavelet", group: "soft" }, { id: "lull", name: "Lull", group: "soft" },
    { id: "mellow", name: "Mellow", group: "soft" }, { id: "nimbus", name: "Nimbus", group: "soft" },
    { id: "blip", name: "Blip", group: "digital" }, { id: "glyph", name: "Glyph", group: "digital" },
    { id: "relay", name: "Relay", group: "digital" }, { id: "beam", name: "Beam", group: "digital" },
    { id: "vector", name: "Vector", group: "digital" }, { id: "arcade", name: "Arcade", group: "digital" },
    { id: "holo", name: "Holo", group: "digital" }, { id: "uplink", name: "Uplink", group: "digital" },
    { id: "downlink", name: "Downlink", group: "digital" }, { id: "notch", name: "Notch", group: "digital" }
]

var ALERT_GROUPS = [
    { id: "chimes", label: "Chimes" }, { id: "mallets", label: "Mallets" }, { id: "keys", label: "Keys" },
    { id: "plucks", label: "Plucks" }, { id: "soft", label: "Soft" }, { id: "digital", label: "Digital" }
]

// Every pack has each of these, made by scripts/make-tones.py.
var SOUNDS = [
    { id: "notification", name: "Notification" },
    { id: "message", name: "Message" },
    { id: "reminder", name: "Reminder" },
    { id: "alarm", name: "Alarm" },
    { id: "timer", name: "Timer" },
    { id: "done", name: "Done" },
    { id: "charger-on", name: "Plugged in" },
    { id: "charger-off", name: "Unplugged" },
    { id: "battery-low", name: "Battery low" },
    { id: "volume", name: "Tick" },
    { id: "screenshot", name: "Shutter" },
    { id: "lock", name: "Lock" },
    { id: "unlock", name: "Unlock" },
    { id: "device-added", name: "Connected" },
    { id: "device-removed", name: "Disconnected" },
    { id: "click", name: "Tap" },
    { id: "error", name: "Oops" }
]

// group: alerts ring through Do Not Disturb, quiet hours and full screen;
// only they may use a long ringtone. tone: the default when none is chosen.
var EVENTS = [
    { id: "notification", group: "notifications", label: "New notification", sound: "notification", on: true },
    { id: "reminder", group: "alerts", label: "Reminder", sound: "reminder", on: true },
    { id: "alarm", group: "alerts", label: "Alarm", sound: "alarm", on: true, tone: "ring:" + DEFAULT_RINGTONE },
    { id: "timer", group: "alerts", label: "Timer done", sound: "timer", on: true, tone: "ring:" + DEFAULT_RINGTONE },
    { id: "charger-on", group: "system", label: "Charger plugged in", sound: "charger-on", on: true },
    { id: "charger-off", group: "system", label: "Charger unplugged", sound: "charger-off", on: true },
    { id: "battery-low", group: "system", label: "Battery low", sound: "battery-low", on: true },
    { id: "volume", group: "system", label: "Volume changed", sound: "volume", on: false },
    { id: "screenshot", group: "system", label: "Screenshot taken", sound: "screenshot", on: true },
    { id: "lock", group: "system", label: "Screen locked", sound: "lock", on: true },
    { id: "unlock", group: "system", label: "Screen unlocked", sound: "unlock", on: true },
    { id: "wrong-password", group: "system", label: "Wrong password", sound: "error", on: true },
    { id: "device-added", group: "system", label: "Device connected", sound: "device-added", on: true },
    { id: "device-removed", group: "system", label: "Device removed", sound: "device-removed", on: true },
    { id: "update-ready", group: "system", label: "Update ready", sound: "done", on: true },
    { id: "ui-click", group: "interface", label: "Taps in the interface", sound: "click", on: true }
]

var GROUPS = [
    { id: "alerts", label: "Alarms, timers and reminders" },
    { id: "notifications", label: "Notifications" },
    { id: "system", label: "System" },
    { id: "interface", label: "Interface" }
]

var AUDIO_FILE = /\.(ogg|oga|opus|wav|flac|mp3)$/i

function packIds() { return PACKS.map(function (p) { return p.id }) }
function soundIds() { return SOUNDS.map(function (s) { return s.id }) }
function ringtoneIds() { return RINGTONES.map(function (r) { return r.id }) }
function alertIds() { return ALERTS.map(function (a) { return a.id }) }

function findIn(list, id) {
    for (var i = 0; i < list.length; i++)
        if (list[i].id === id) return list[i]
    return null
}

function ringtone(id) { return findIn(RINGTONES, id) }
function alert(id) { return findIn(ALERTS, id) }

function pack(id) {
    for (var i = 0; i < PACKS.length; i++)
        if (PACKS[i].id === id) return PACKS[i]
    return null
}

function sound(id) {
    for (var i = 0; i < SOUNDS.length; i++)
        if (SOUNDS[i].id === id) return SOUNDS[i]
    return null
}

function event(id) {
    for (var i = 0; i < EVENTS.length; i++)
        if (EVENTS[i].id === id) return EVENTS[i]
    return null
}

function validPack(id) { return pack(id) ? id : "glass" }

function isAlert(eventId) {
    var e = event(eventId)
    return !!e && e.group === "alerts"
}

// Long ringtones are for what rings until you answer it.
function allowsRingtone(eventId) { return isAlert(eventId) }

// Lists grouped for showing: [{ id, label, items: [...] }], empty groups
// left out. query keeps the items whose name, blurb or group matches.
function matches(item, label, query) {
    var q = String(query || "").trim().toLowerCase()
    if (q === "")
        return true
    return [item.name, item.blurb || "", label].join(" ").toLowerCase().indexOf(q) >= 0
}

function grouped(list, groups, field, query) {
    var out = []
    groups.forEach(function (g) {
        var items = list.filter(function (it) { return it[field] === g.id && matches(it, g.label, query) })
        if (items.length)
            out.push({ id: g.id, label: g.label, items: items })
    })
    return out
}

function ringtonesByMood(query) { return grouped(RINGTONES, MOODS, "mood", query) }
function alertsByGroup(query) { return grouped(ALERTS, ALERT_GROUPS, "group", query) }
function packsByFamily(query) { return grouped(PACKS, FAMILIES, "family", query) }

function ringTone(id) { return "ring:" + id }
function alertTone(id) { return "alert:" + id }

// ---------------------------------------------------------------- tones

// "" | "none" | "pack:<pack>/<sound>" | "file:/abs/path.ext"; anything else "".
function cleanTone(tone) {
    var t = String(tone === undefined || tone === null ? "" : tone).trim()
    if (t === "" || t === "none")
        return t
    var m = /^pack:([a-z]+)\/([a-z-]+)$/.exec(t)
    if (m)
        return pack(m[1]) && sound(m[2]) ? t : ""
    m = /^ring:([a-z-]+)$/.exec(t)
    if (m)
        return ringtone(m[1]) ? t : ""
    m = /^alert:([a-z-]+)$/.exec(t)
    if (m)
        return alert(m[1]) ? t : ""
    if (t.indexOf("file:") === 0) {
        var path = t.slice(5)
        if (path.charAt(0) === "/" && path.length < 1024 && AUDIO_FILE.test(path) && path.indexOf("\n") < 0)
            return t
    }
    return ""
}

// A tone as an event may use it: a ringtone only where ringtones belong.
function toneFor(eventId, tone) {
    var t = cleanTone(tone)
    return t.indexOf("ring:") === 0 && !allowsRingtone(eventId) ? "" : t
}

function packTone(packId, soundId) { return "pack:" + packId + "/" + soundId }

function fileTone(path) { return cleanTone("file:" + String(path || "").trim()) }

// A problem with a file of your own, in words; "" when fine.
function fileProblem(path) {
    var p = String(path || "").trim()
    if (p === "")
        return ""
    if (p.charAt(0) !== "/")
        return "Give the full path, starting with /."
    if (!AUDIO_FILE.test(p))
        return "Use an OGG, Opus, WAV, FLAC or MP3 file."
    return ""
}

// The path of a tone, relative to the sounds folder for built-in ones
// ("glass/notification.ogg") or absolute for your own; "" for none.
function tonePath(tone, packId, eventId, soundsDir) {
    var t = cleanTone(tone)
    var ev = event(eventId)
    if (t === "" && ev && ev.tone)
        t = ev.tone
    if (t === "none")
        return ""
    if (t.indexOf("file:") === 0)
        return t.slice(5)
    var dir = String(soundsDir || "")
    var base = dir ? dir.replace(/\/+$/, "") + "/" : ""
    if (t.indexOf("ring:") === 0)
        return base + "ringtones/" + t.slice(5) + ".ogg"
    if (t.indexOf("alert:") === 0)
        return base + "alerts/" + t.slice(6) + ".ogg"
    var p, s
    if (t === "") {
        var e = event(eventId)
        p = validPack(packId)
        s = e ? e.sound : (sound(eventId) ? eventId : "notification")
    } else {
        var parts = t.slice(5).split("/")
        p = parts[0]
        s = parts[1]
    }
    return base + p + "/" + s + ".ogg"
}

// What to show for a tone: "Glass · Reminder", "my-song.ogg", "Silent".
function toneLabel(tone, packId, eventId) {
    var t = cleanTone(tone)
    if (t === "none")
        return "Silent"
    if (t.indexOf("file:") === 0) {
        var path = t.slice(5)
        return path.slice(path.lastIndexOf("/") + 1)
    }
    if (t === "") {
        var e = event(eventId)
        if (e && e.tone)
            return "Default (" + toneLabel(e.tone) + ")"
        var s = sound(e ? e.sound : eventId)
        return "Pack sound" + (s ? " (" + s.name + ")" : "")
    }
    if (t.indexOf("ring:") === 0)
        return ringtone(t.slice(5)).name
    if (t.indexOf("alert:") === 0)
        return alert(t.slice(6)).name
    var parts = t.slice(5).split("/")
    return pack(parts[0]).name + " · " + sound(parts[1]).name
}

// ---------------------------------------------------------------- per event

function parseJson(text, fallback) {
    try {
        var v = JSON.parse(String(text || ""))
        return v && typeof v === "object" ? v : fallback
    } catch (e) {
        return fallback
    }
}

// {eventId: {on: bool, tone: string}} with defaults filled in, unknown dropped.
function events(text) {
    var raw = parseJson(text, {})
    var out = {}
    EVENTS.forEach(function (e) {
        var r = raw[e.id] && typeof raw[e.id] === "object" ? raw[e.id] : {}
        out[e.id] = {
            on: typeof r.on === "boolean" ? r.on : e.on,
            tone: toneFor(e.id, r.tone)
        }
    })
    return out
}

// Only what differs from the defaults is saved.
function setEvent(text, eventId, patch) {
    if (!event(eventId))
        return String(text || "{}")
    var all = events(text)
    var cur = all[eventId]
    if (patch && typeof patch.on === "boolean") cur.on = patch.on
    if (patch && patch.tone !== undefined) cur.tone = toneFor(eventId, patch.tone)
    var out = {}
    EVENTS.forEach(function (e) {
        var v = all[e.id]
        var item = {}
        if (v.on !== e.on) item.on = v.on
        if (v.tone !== "") item.tone = v.tone
        if (Object.keys(item).length) out[e.id] = item
    })
    return JSON.stringify(out)
}

// ---------------------------------------------------------------- per app

function cleanApp(name) {
    return String(name || "").trim().slice(0, 120)
}

// [{app, tone}] sorted by name; empty names and bad tones dropped.
function appTones(text) {
    var raw = parseJson(text, {})
    var out = []
    Object.keys(raw).forEach(function (k) {
        var app = cleanApp(k)
        var tone = toneFor("notification", raw[k])
        if (app && tone !== "")
            out.push({ app: app, tone: tone })
    })
    out.sort(function (a, b) { return a.app.toLowerCase() < b.app.toLowerCase() ? -1 : a.app.toLowerCase() > b.app.toLowerCase() ? 1 : 0 })
    return out
}

// tone "" removes the app's own tone.
function setAppTone(text, app, tone) {
    var name = cleanApp(app)
    var map = {}
    appTones(text).forEach(function (a) { map[a.app] = a.tone })
    if (!name)
        return JSON.stringify(map)
    // "telegram" is the app that was saved as "Telegram".
    Object.keys(map).forEach(function (saved) {
        if (saved.toLowerCase() === name.toLowerCase()) delete map[saved]
    })
    var t = toneFor("notification", tone)
    if (t !== "")
        map[name] = t
    return JSON.stringify(map)
}

function appTone(text, app) {
    var name = cleanApp(app).toLowerCase()
    var list = appTones(text)
    for (var i = 0; i < list.length; i++)
        if (list[i].app.toLowerCase() === name) return list[i].tone
    return ""
}

// ---------------------------------------------------------------- quiet

function volume(percent) {
    var v = Number(percent)
    if (!isFinite(v)) v = 70
    return Math.max(0, Math.min(100, Math.round(v))) / 100
}

// Should this event make a sound now, and which file?
// ctx: { prefs: {soundsEnabled, soundPack, soundVolume, soundEventsJson,
//        soundAppTonesJson, soundUiClicks, soundQuietHours, soundQuietFrom,
//        soundQuietTo, soundQuietFullscreen, soundDndMutes},
//        app, dnd, fullscreen, nowMinutes, soundsDir, tone (a preview) }
// -> { play, path, volume, reason }
function decide(eventId, ctx) {
    var c = ctx || {}
    var p = c.prefs || {}
    var e = event(eventId)
    var no = function (reason) { return { play: false, path: "", volume: 0, reason: reason } }
    if (!e) return no("unknown event")
    if (p.soundsEnabled === false) return no("sounds are off")
    var ev = events(p.soundEventsJson)[eventId]
    if (!ev.on) return no("this event is off")
    if (eventId === "ui-click" && p.soundUiClicks !== true) return no("interface taps are off")
    if (e.group !== "alerts") {
        if (c.dnd && p.soundDndMutes !== false) return no("Do Not Disturb")
        if (p.soundQuietHours === true && TimeWindow.contains(c.nowMinutes, p.soundQuietFrom, p.soundQuietTo))
            return no("quiet hours")
        if (c.fullscreen && p.soundQuietFullscreen !== false) return no("an app is full screen")
    }
    var tone = ev.tone
    if (eventId === "notification" && c.app) {
        var own = appTone(p.soundAppTonesJson, c.app)
        if (own !== "") tone = own
    }
    var path = tonePath(tone, p.soundPack, eventId, c.soundsDir)
    if (path === "") return no("silent")
    var level = volume(p.soundVolume)
    // Interface taps sit well under everything else.
    if (eventId === "ui-click" || eventId === "volume") level = level * 0.5
    return { play: level > 0, path: path, volume: level, reason: level > 0 ? "" : "volume is 0" }
}

// One line of `udevadm monitor --udev --subsystem-match=usb/usb_device`:
// "UDEV  [123.45] add      /devices/.../usb1/1-2 (usb)" -> the event id.
function usbEvent(line) {
    var m = /^UDEV\s+\[[0-9.]+\]\s+(add|remove)\s+\S+\s+\(usb\)\s*$/.exec(String(line || ""))
    return m ? (m[1] === "add" ? "device-added" : "device-removed") : ""
}

var USB_EVENTS_COMMAND = ["udevadm", "monitor", "--udev", "--subsystem-match=usb/usb_device"]

// An alarm that rings louder and louder: from a fifth of the volume to all
// of it over riseSeconds, smoothly.
function riseVolume(elapsedMs, riseSeconds, target) {
    var t = Number(target)
    if (!isFinite(t)) t = 1
    var rise = Number(riseSeconds)
    if (!isFinite(rise) || rise <= 0) return t
    var k = Math.max(0, Math.min(1, Number(elapsedMs) / (rise * 1000)))
    k = k * k * (3 - 2 * k)
    return t * (0.2 + 0.8 * k)
}
