.pragma library

// Pure helpers for Settings > Sound & Display: output and input devices, the
// microphone level and the volume of each app that plays sound. They read what
// `pactl --format=json ...` prints (PulseAudio 16+ or PipeWire's pipewire-pulse)
// and build the `pactl` commands that change it. No I/O; unit-tested with Node
// (tests/unit/audio-devices.test.cjs).
//
// Field names were read from PulseAudio's src/utils/pactl.c: `info` has
// default_sink_name / default_source_name; sinks and sources have index, name,
// description, mute, volume { <channel>: { value_percent: "50%" } },
// monitor_source (a source that only mirrors a sink names that sink) and
// properties; a sink input has index, sink, corked, mute, volume, properties
// (application.name, application.icon_name, media.name ...).

// Highest volume offered (PulseAudio allows boosting past 100 %).
var MAXIMUM_PERCENT = 150

function parseJson(text) {
    try {
        var value = JSON.parse(String(text === undefined || text === null ? "" : text))
        return value
    } catch (error) {
        return null
    }
}

// The loudest channel's percentage, as pavucontrol shows it; -1 if unknown.
function volumePercent(volume) {
    if (!volume || typeof volume !== "object")
        return -1

    var best = -1

    for (var key in volume) {
        var channel = volume[key]
        var text = channel && channel.value_percent !== undefined ? String(channel.value_percent) : ""
        var match = /^(\d+)%$/.exec(text.trim())

        if (match)
            best = Math.max(best, parseInt(match[1], 10))
    }

    return best
}

function property(object, key) {
    var props = object && object.properties
    var value = props && typeof props === "object" ? props[key] : undefined

    return text(value)
}

// Some versions of pactl write "(null)" for a name with letters outside ASCII.
function text(value) {
    return value === undefined || value === null || value === "(null)" ? "" : String(value)
}

// What a device is called, for people.
function deviceLabel(item) {
    return text(item.description) || property(item, "device.description") || property(item, "node.nick")
        || property(item, "alsa.card_name") || text(item.name)
}

// { defaultSink, defaultSource } from `pactl --format=json info`.
function parseInfo(jsonText) {
    var info = parseJson(jsonText)

    if (!info || typeof info !== "object" || Array.isArray(info))
        return { defaultSink: "", defaultSource: "" }

    return {
        defaultSink: text(info.default_sink_name),
        defaultSource: text(info.default_source_name)
    }
}

// A source that only mirrors an output ("Monitor of ...") is not a microphone.
function isMonitorSource(source) {
    var monitorOf = text(source && source.monitor_source)

    if (monitorOf !== "" && monitorOf !== "n/a")
        return true

    if (property(source, "device.class") === "monitor")
        return true

    return /\.monitor$/.test(text(source && source.name))
}

// Devices from `pactl --format=json list sinks` (or `sources`):
// [{ index, name, label, volume, muted, isDefault, icon }], monitors left out,
// the default first and the rest by label.
function parseDevices(jsonText, defaultName, kind) {
    var list = parseJson(jsonText)

    if (!Array.isArray(list))
        return []

    var devices = []

    for (var i = 0; i < list.length; ++i) {
        var item = list[i]

        if (!item || typeof item !== "object" || text(item.name) === "")
            continue

        if (kind === "source" && isMonitorSource(item))
            continue

        var name = text(item.name)

        devices.push({
            index: Number(item.index),
            name: name,
            label: deviceLabel(item),
            volume: volumePercent(item.volume),
            muted: item.mute === true,
            isDefault: name === String(defaultName || ""),
            icon: deviceIcon(item, kind),
            ports: parsePorts(item.ports),
            activePort: text(item.active_port),
            stereo: isStereo(item.channel_map),
            balance: isFinite(Number(item.balance)) ? Number(item.balance) : 0,
            dummy: isDummy(item),
            card: property(item, "device.name") || property(item, "alsa.card_name")
        })
    }

    devices.sort(function (a, b) {
        if (a.isDefault !== b.isDefault)
            return a.isDefault ? -1 : 1

        return a.label.localeCompare(b.label)
    })

    return devices
}

// A device's ports (speakers, headphones, line out...): [{ name, label, available }].
// "available" is false only when pactl says the port is unplugged.
function parsePorts(ports) {
    if (!Array.isArray(ports))
        return []

    var out = []

    for (var i = 0; i < ports.length; ++i) {
        var port = ports[i]

        if (!port || typeof port !== "object" || text(port.name) === "")
            continue

        out.push({
            name: text(port.name),
            label: text(port.description) || text(port.name),
            available: text(port.availability) !== "not available"
        })
    }

    return out
}

// Two channels, left then right: the only layout the balance control drives.
function isStereo(channelMap) {
    return text(channelMap).replace(/\s/g, "") === "front-left,front-right"
}

// The stand-in output PipeWire makes when it finds no real one.
function isDummy(device) {
    var name = text(device && device.name)

    return name === "auto_null" || name === "auto_null.monitor"
        || property(device, "factory.name") === "support.null-audio-sink" && /dummy|null/i.test(text(device.description) + name)
}

// A Settings icon name for a device: headphones / headset for those, a
// microphone for inputs, speakers otherwise.
function deviceIcon(device, kind) {
    var hint = (property(device, "device.form_factor") + " " + property(device, "device.icon_name")
                + " " + text(device && device.active_port)).toLowerCase()

    if (/head(phone|set)|earbud|hands-?free|bluez/.test(hint))
        return "headphones"

    return kind === "source" ? "mic" : "sound"
}

// Apps playing sound, from `pactl --format=json list sink-inputs`:
// [{ index, label, detail, volume, muted, paused, icon }]. Event sounds
// (media.role "event", a click or a notification) are left out.
function parseStreams(jsonText) {
    var list = parseJson(jsonText)

    if (!Array.isArray(list))
        return []

    var streams = []

    for (var i = 0; i < list.length; ++i) {
        var item = list[i]

        if (!item || typeof item !== "object" || !isFinite(Number(item.index)))
            continue

        if (property(item, "media.role") === "event")
            continue

        var app = property(item, "application.name")
            || property(item, "application.process.binary")
            || property(item, "node.name")
            || "Unknown app"
        var media = property(item, "media.name")

        streams.push({
            index: Number(item.index),
            label: app,
            detail: media !== "" && media !== app ? media : "",
            volume: volumePercent(item.volume),
            muted: item.mute === true,
            paused: item.corked === true,
            iconName: property(item, "application.icon_name"),
            sink: safeIndex(item.sink) === "" ? -1 : Number(item.sink)
        })
    }

    streams.sort(function (a, b) {
        var byLabel = a.label.localeCompare(b.label)
        return byLabel !== 0 ? byLabel : a.index - b.index
    })

    return streams
}

// One line of `pactl subscribe` that changes what the Sound page shows.
function isDeviceEvent(line) {
    return /^Event '(new|change|remove)' on (sink|source|sink-input|server|card) #\d+/.test(String(line).trim())
}

function clampPercent(value) {
    var number = Math.round(Number(value))

    if (!isFinite(number))
        return -1

    return Math.max(0, Math.min(MAXIMUM_PERCENT, number))
}

// A device name as pactl reports it; anything that could be read as an
// option, or holds spaces or control characters, is refused.
function safeName(name) {
    var value = text(name)

    return /^[A-Za-z0-9_][A-Za-z0-9_.:@+-]*$/.test(value) ? value : ""
}

// The name of a port or a profile. ALSA's newer profiles are written for people:
// "[Out] Speaker", "HiFi (HDMI1, HDMI2, Mic1, Speaker)".
function safeLabel(name) {
    var value = text(name)

    return /^[^-\u0000-\u001f\u007f][^\u0000-\u001f\u007f]{0,300}$/.test(value) ? value : ""
}

function safeIndex(index) {
    var number = Number(index)

    return Number.isInteger(number) && number >= 0 ? String(number) : ""
}

// Commands; [] when the input is not usable.
function setDefaultCommand(kind, name) {
    var value = safeName(name)

    if (value === "" || (kind !== "sink" && kind !== "source"))
        return []

    return ["pactl", "set-default-" + kind, value]
}

function setDeviceVolumeCommand(kind, name, percent) {
    var value = safeName(name)
    var level = clampPercent(percent)

    if (value === "" || level < 0 || (kind !== "sink" && kind !== "source"))
        return []

    return ["pactl", "set-" + kind + "-volume", value, level + "%"]
}

function setDeviceMuteCommand(kind, name, muted) {
    var value = safeName(name)

    if (value === "" || (kind !== "sink" && kind !== "source"))
        return []

    return ["pactl", "set-" + kind + "-mute", value, muted ? "1" : "0"]
}

function setStreamVolumeCommand(index, percent) {
    var value = safeIndex(index)
    var level = clampPercent(percent)

    if (value === "" || level < 0)
        return []

    return ["pactl", "set-sink-input-volume", value, level + "%"]
}

function setStreamMuteCommand(index, muted) {
    var value = safeIndex(index)

    if (value === "")
        return []

    return ["pactl", "set-sink-input-mute", value, muted ? "1" : "0"]
}

// The device to show as chosen: the default, or the first one.
function chosen(devices) {
    if (!devices || devices.length === 0)
        return null

    for (var i = 0; i < devices.length; ++i) {
        if (devices[i].isDefault)
            return devices[i]
    }

    return devices[0]
}

// =================================
// CARDS AND PROFILES
// =================================

// Sound cards from `pactl --format=json list cards` (field names read in
// pactl.c: profiles is an object keyed by profile name with description,
// sinks, sources, priority, available; active_profile is a name or null):
// [{ index, name, label, profiles: [{ name, label, sinks, sources, available, priority }],
//    activeProfile, off, bestProfile }], profiles by priority, highest first.
function parseCards(jsonText) {
    var list = parseJson(jsonText)

    if (!Array.isArray(list))
        return []

    var cards = []

    for (var i = 0; i < list.length; ++i) {
        var item = list[i]

        if (!item || typeof item !== "object" || text(item.name) === "")
            continue

        var profiles = []
        var raw = item.profiles && typeof item.profiles === "object" && !Array.isArray(item.profiles) ? item.profiles : {}

        for (var key in raw) {
            var p = raw[key] || {}
            profiles.push({
                name: key,
                label: text(p.description) || key,
                sinks: Number(p.sinks) || 0,
                sources: Number(p.sources) || 0,
                available: p.available !== false,
                priority: Number(p.priority) || 0
            })
        }

        profiles.sort(function (a, b) { return b.priority - a.priority || a.label.localeCompare(b.label) })

        var active = text(item.active_profile)
        var best = ""

        for (var j = 0; j < profiles.length && best === ""; ++j) {
            if (profiles[j].available && profiles[j].sinks > 0 && profiles[j].name !== "off")
                best = profiles[j].name
        }

        cards.push({
            index: Number(item.index),
            name: text(item.name),
            label: property(item, "device.description") || property(item, "alsa.card_name") || text(item.name),
            profiles: profiles,
            activeProfile: active,
            off: active === "" || active === "off",
            bestProfile: best
        })
    }

    cards.sort(function (a, b) { return a.label.localeCompare(b.label) })
    return cards
}

function setCardProfileCommand(card, profile) {
    var c = safeName(card)
    var p = safeLabel(profile)

    return c === "" || p === "" ? [] : ["pactl", "set-card-profile", c, p]
}

function setPortCommand(kind, device, port) {
    var d = safeName(device)
    var p = safeLabel(port)

    if (d === "" || p === "" || (kind !== "sink" && kind !== "source"))
        return []

    return ["pactl", "set-" + kind + "-port", d, p]
}

// Plays an app on another output.
function moveStreamCommand(index, sinkName) {
    var i = safeIndex(index)
    var d = safeName(sinkName)

    return i === "" || d === "" ? [] : ["pactl", "move-sink-input", i, d]
}

// The left and right levels for `percent` with `balance` (-1 left only, 0
// even, 1 right only), as pavucontrol does it: the far side is turned down.
function balanceLevels(percent, balance) {
    var level = clampPercent(percent)
    var b = Math.max(-1, Math.min(1, Number(balance) || 0))

    if (level < 0)
        return null

    return {
        left: Math.round(level * (b > 0 ? 1 - b : 1)),
        right: Math.round(level * (b < 0 ? 1 + b : 1))
    }
}

function setBalanceCommand(kind, name, percent, balance) {
    var d = safeName(name)
    var levels = balanceLevels(percent, balance)

    if (d === "" || levels === null || (kind !== "sink" && kind !== "source"))
        return []

    return ["pactl", "set-" + kind + "-volume", d, levels.left + "%", levels.right + "%"]
}

// =================================
// WHY THERE IS NO SOUND
// =================================

// The services the sound system needs, read in one call.
var SERVICES = ["pipewire.service", "pipewire-pulse.service", "wireplumber.service"]
var SERVICE_STATUS_COMMAND = ["systemctl", "--user", "is-active"].concat(SERVICES)
var RESTART_COMMAND = ["systemctl", "--user", "restart"].concat(SERVICES)

// `systemctl --user is-active a b c` prints one word per line, in order.
function parseServiceStatus(output) {
    var lines = String(output || "").split("\n").map(function (l) { return l.trim() }).filter(function (l) { return l !== "" })
    var out = {}

    for (var i = 0; i < SERVICES.length; ++i)
        out[SERVICES[i].replace(".service", "")] = lines[i] || "unknown"

    return out
}

// /proc/asound/cards -> how many sound cards the kernel found.
function alsaCardCount(text) {
    var count = 0
    var lines = String(text || "").split("\n")

    for (var i = 0; i < lines.length; ++i) {
        if (/^\s*\d+\s+\[/.test(lines[i]))
            count++
    }

    return count
}

// What is wrong when there is no real output, and what can fix it:
// { code, title, detail, action } with action "" | "restart" | "profile"
// ("profile" turns on `card`'s `profile`). `state`: { available, problem,
// outputs, cards, services, alsaCards (-1 unknown) }. null when sound is fine.
function diagnose(state) {
    var s = state || {}
    var outputs = s.outputs || []
    var real = outputs.filter(function (d) { return !d.dummy })
    var services = s.services || {}

    if (s.available && real.length > 0)
        return null

    if (/not installed/.test(String(s.problem || "")))
        return { code: "no-pactl", title: "pactl is missing",
                 detail: "Install pipewire-pulse (or pulseaudio) so DynoShell can read the sound devices.", action: "" }

    if (!s.available) {
        if (services.pipewire && services.pipewire !== "active" || services["pipewire-pulse"] && services["pipewire-pulse"] !== "active")
            return { code: "server-down", title: "The sound system is not running",
                     detail: "PipeWire is " + (services.pipewire || "unknown") + " and its PulseAudio part is " + (services["pipewire-pulse"] || "unknown")
                             + ". Starting them usually brings the sound back.", action: "restart" }
        return { code: "server-unreadable", title: "The sound system does not answer",
                 detail: String(s.problem || "pactl could not reach the sound server."), action: "restart" }
    }

    if (services.wireplumber && services.wireplumber !== "active")
        return { code: "wireplumber-down", title: "WirePlumber is not running",
                 detail: "WirePlumber is the part of PipeWire that finds the sound cards; without it only a Dummy Output exists.", action: "restart" }

    var cards = s.cards || []
    for (var i = 0; i < cards.length; ++i) {
        if (cards[i].off && cards[i].bestProfile !== "")
            return { code: "card-off", title: cards[i].label + " is switched off",
                     detail: "Its profile is Off, so it has no output. Turning it on picks “"
                             + cards[i].profiles.filter(function (p) { return p.name === cards[i].bestProfile })[0].label + "”.",
                     action: "profile", card: cards[i].name, profile: cards[i].bestProfile }
    }

    if (cards.length === 0 && s.alsaCards > 0)
        return { code: "cards-hidden", title: "The sound card is not used",
                 detail: "The kernel found " + s.alsaCards + " sound card" + (s.alsaCards === 1 ? "" : "s")
                         + " but PipeWire lists none. Restarting the sound system usually fixes this; if not, another program may hold the card.",
                 action: "restart" }

    if (cards.length === 0 && s.alsaCards === 0)
        return { code: "no-hardware", title: "No sound card was found",
                 detail: "The kernel found no sound card. Many laptops need the sof-firmware package (and alsa-ucm-conf); install them and restart the computer.",
                 action: "" }

    return { code: "only-dummy", title: "Only a Dummy Output is available",
             detail: "No card offers an output right now. Try another profile below, or restart the sound system.", action: "restart" }
}

// Short sounds for "Test" (left, then right).
var TEST_SOUND = "assets/sounds/speaker-test.wav"

function testSoundCommand(sinkName, path) {
    var d = safeName(sinkName)
    var file = String(path || "")

    if (d === "" || file === "" || file.indexOf("\n") >= 0)
        return []

    return ["paplay", "--device=" + d, "--", file]
}

// Records `seconds` from a microphone into `path` (parecord closes the file
// on the interrupt `timeout` sends; exit code 124 then means it worked).
function recordCommand(sourceName, path, seconds) {
    var d = safeName(sourceName)
    var file = String(path || "")
    var time = Math.max(1, Math.min(10, Math.round(Number(seconds) || 0)))

    if (d === "" || file === "" || file.indexOf("\n") >= 0)
        return []

    return ["timeout", "-s", "INT", String(time), "parecord", "--device=" + d, "--file-format=wav", "--", file]
}
