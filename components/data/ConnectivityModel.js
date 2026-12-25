.pragma library

// Pure helpers for the Wi-Fi, Bluetooth and Network pages of Settings and for
// the lists in the Control Centre.
//
// They never see Quickshell's enums. ConnectivityManager turns them into
// short words ("connected", "psk", "needs-password"); everything here works on
// those words and on plain numbers, so it can be unit-tested without Qt.

// ---------------------------------------------------------------------------
// Signal

// 0..1 from the system to a whole percentage (0..100). Anything that is not a
// number counts as no signal.
function signalPercent(strength) {
    var value = Number(strength)

    if (!isFinite(value))
        return 0

    return Math.round(Math.max(0, Math.min(1, value)) * 100)
}

function signalWord(percent) {
    var p = Number(percent)

    if (p >= 75) return "Excellent"
    if (p >= 50) return "Good"
    if (p >= 25) return "Fair"
    return "Weak"
}

// 0..4 bars for the signal icon.
function signalBars(percent) {
    var p = Number(percent)

    if (!isFinite(p) || p <= 0) return 0
    if (p < 25) return 1
    if (p < 50) return 2
    if (p < 75) return 3
    return 4
}

// ---------------------------------------------------------------------------
// Wi-Fi

var SECURITY_LABELS = {
    open: "Open",
    owe: "Enhanced Open",
    wep: "WEP",
    psk: "WPA/WPA2",
    sae: "WPA3",
    eap: "Enterprise",
    unknown: "Unknown security"
}

function securityLabel(kind) {
    return Object.prototype.hasOwnProperty.call(SECURITY_LABELS, kind)
        ? SECURITY_LABELS[kind]
        : SECURITY_LABELS.unknown
}

// Whether a network needs a password the first time it is used.
function needsPassword(kind, known) {
    if (known === true)
        return false

    return kind === "psk" || kind === "sae" || kind === "wep"
}

// Enterprise networks need a user name, certificates and so on. NetworkManager
// has to save those once (nmtui or nm-connection-editor); after that they are
// "saved" and connect like any other.
function needsExternalSetup(kind, known) {
    return kind === "eap" && known !== true
}

// "" when the password can be sent, otherwise a short sentence for the user.
function passwordProblem(kind, text) {
    var password = String(text === undefined || text === null ? "" : text)

    if (password.length === 0)
        return "Enter the password."

    if (kind === "psk") {
        if (/^[0-9a-fA-F]{64}$/.test(password))
            return ""

        if (password.length < 8)
            return "A WPA password has at least 8 characters."

        if (password.length > 63)
            return "A WPA password has at most 63 characters."

        return ""
    }

    if (kind === "wep") {
        var length = password.length

        if (length === 5 || length === 13 || length === 10 || length === 26)
            return ""

        return "A WEP key has 5 or 13 characters, or 10 or 26 hex digits."
    }

    // WPA3 (SAE) accepts any non-empty passphrase.
    return ""
}

// "connected" | "connecting" | "disconnecting" | "saved" | "available"
function wifiState(connectionState, known) {
    if (connectionState === "connected") return "connected"
    if (connectionState === "connecting") return "connecting"
    if (connectionState === "disconnecting") return "disconnecting"
    return known === true ? "saved" : "available"
}

var FAILURE_TEXT = {
    "needs-password": "The password was not accepted.",
    "auth-timeout": "Authentication timed out.",
    "client-disconnected": "The Wi-Fi adapter disconnected.",
    "client-failed": "The connection failed.",
    "network-lost": "The network is no longer in range.",
    unknown: "Could not connect."
}

function failureText(kind) {
    return Object.prototype.hasOwnProperty.call(FAILURE_TEXT, kind)
        ? FAILURE_TEXT[kind]
        : FAILURE_TEXT.unknown
}

var WIFI_STATE_WORDS = {
    connected: "Connected",
    connecting: "Connecting...",
    disconnecting: "Disconnecting...",
    saved: "Saved"
}

// One line under the network name: "Connected · WPA/WPA2 · Excellent".
function wifiStatusText(state, kind, percent, failure) {
    var first = failure || WIFI_STATE_WORDS[state] || ""
    var rest = [securityLabel(kind), signalWord(percent) + " (" + percent + " %)"]

    return (first !== "" ? [first] : []).concat(rest).join(" · ")
}

// The same for the narrow list of the Control Centre: "Saved · WPA · 60%".
function wifiShortText(state, kind, percent, failure) {
    if (needsExternalSetup(kind, state !== "available"))
        return securityLabel(kind) + " · see Settings"

    return [
        failure || WIFI_STATE_WORDS[state] || "Available",
        kind === "psk" ? "WPA" : securityLabel(kind),
        percent + "%"
    ].join(" · ")
}

// The buttons a Wi-Fi row offers, in order: ["connect", "forget"].
function wifiActions(state, kind, known) {
    if (state === "connecting" || state === "disconnecting")
        return state === "connecting" ? ["cancel"] : []

    if (state === "connected")
        return ["disconnect"]

    if (needsExternalSetup(kind, known))
        return []

    return known === true ? ["connect", "forget"] : ["connect"]
}

// Splits the networks into the connected one, saved ones and the rest. Each
// group is sorted: strongest signal first, then by name. A network without a
// name (hidden) is left out. A name that appears twice keeps its stronger or
// connected entry.
// `items` is [{ name, connected, known, signal (0..100) }, ...] and the result
// holds the same objects.
// `sortBy` is "signal" (strongest first, the default) or "name" (A to Z).
function groupWifi(items, sortBy) {
    var list = Array.isArray(items) ? items : []
    var best = Object.create(null)
    var order = []

    list.forEach(function (item) {
        var name = String((item && item.name) || "").trim()

        if (name === "")
            return

        var current = best[name]

        if (current === undefined) {
            best[name] = item
            order.push(name)
            return
        }

        var better = (item.connected && !current.connected)
            || (item.connected === current.connected && item.signal > current.signal)

        if (better)
            best[name] = item
    })

    function byName(a, b) {
        return String(a.name).localeCompare(String(b.name))
    }

    function byStrength(a, b) {
        if (b.signal !== a.signal)
            return b.signal - a.signal

        return byName(a, b)
    }

    var sorter = sortBy === "name" ? byName : byStrength

    var all = order.map(function (name) { return best[name] })

    return {
        connected: all.filter(function (n) { return n.connected }).sort(sorter),
        saved: all.filter(function (n) { return !n.connected && n.known }).sort(sorter),
        available: all.filter(function (n) { return !n.connected && !n.known }).sort(sorter)
    }
}

// ---------------------------------------------------------------------------
// Bluetooth

// A device always has something to show: its name, its model name, or its address.
function deviceTitle(name, deviceName, address) {
    var first = String(name || "").trim()
    if (first !== "") return first

    var second = String(deviceName || "").trim()
    if (second !== "") return second

    var third = String(address || "").trim()
    return third !== "" ? third : "Unknown device"
}

// "connected" | "connecting" | "disconnecting" | "pairing" | "paired" | "available"
function bluetoothState(connectionState, paired, pairing) {
    if (connectionState === "connected") return "connected"
    if (connectionState === "connecting") return "connecting"
    if (connectionState === "disconnecting") return "disconnecting"
    if (pairing === true) return "pairing"
    return paired === true ? "paired" : "available"
}

// "Connected · Battery 80 %". `battery` is 0..1, or -1 when unknown.
function bluetoothStatusText(state, battery) {
    var words = {
        connected: "Connected",
        connecting: "Connecting...",
        disconnecting: "Disconnecting...",
        pairing: "Pairing...",
        paired: "Paired",
        available: "Available"
    }

    var parts = [words[state] || "Available"]
    var level = Number(battery)

    if (isFinite(level) && level >= 0)
        parts.push("Battery " + Math.round(Math.min(1, level) * 100) + " %")

    return parts.join(" · ")
}

function bluetoothActions(state) {
    if (state === "connected") return ["disconnect"]
    if (state === "paired") return ["connect", "forget"]
    if (state === "available") return ["pair"]
    if (state === "pairing") return ["cancel"]
    return []
}

// The kind of device in words, from the BlueZ icon name ("audio-headset").
var BLUETOOTH_KINDS = [
    ["audio-headset", "Headset"],
    ["audio-headphones", "Headphones"],
    ["audio-card", "Speaker"],
    ["audio", "Audio device"],
    ["input-keyboard", "Keyboard"],
    ["input-mouse", "Mouse"],
    ["input-tablet", "Drawing tablet"],
    ["input-gaming", "Game controller"],
    ["input", "Input device"],
    ["phone", "Phone"],
    ["computer", "Computer"],
    ["camera", "Camera"],
    ["printer", "Printer"],
    ["video-display", "Display"],
    ["multimedia-player", "Media player"],
    ["network-wireless", "Network device"]
]

function bluetoothKind(icon) {
    var name = String(icon || "").trim().toLowerCase()
    if (name === "") return "Unknown"

    for (var i = 0; i < BLUETOOTH_KINDS.length; i++) {
        var prefix = BLUETOOTH_KINDS[i][0]
        if (name === prefix || name.indexOf(prefix + "-") === 0 || (prefix.indexOf("-") === -1 && name.indexOf(prefix) === 0))
            return BLUETOOTH_KINDS[i][1]
    }

    return "Other"
}

// "Battery 80 %" level as "80 %", or "" when unknown. `battery` is 0..1 or -1.
function batteryText(battery) {
    var level = Number(battery)
    if (battery === null || battery === undefined || !isFinite(level) || level < 0) return ""
    return Math.round(Math.min(1, level) * 100) + " %"
}

// Why a new device name cannot be used, or "".
function deviceNameProblem(text) {
    var name = String(text === undefined || text === null ? "" : text).trim()
    if (name === "") return "Type a name."
    if (name.length > 64) return "Use at most 64 characters."
    return ""
}

// "Paired · Trusted" style summary of the pairing flags.
function bluetoothPairingText(paired, bonded, trusted, blocked) {
    if (blocked === true) return "Blocked"
    var parts = [paired === true ? (bonded === true ? "Paired and bonded" : "Paired") : "Not paired"]
    if (trusted === true) parts.push("trusted")
    return parts.join(", ")
}

// items: [{ name, state, paired, connected }, ...]
function groupBluetooth(items) {
    var list = Array.isArray(items) ? items : []

    function byName(a, b) {
        return String(a.name).localeCompare(String(b.name))
    }

    return {
        connected: list.filter(function (d) { return d.state === "connected" }).sort(byName),
        paired: list.filter(function (d) { return d.state !== "connected" && d.paired }).sort(byName),
        nearby: list.filter(function (d) { return d.state !== "connected" && !d.paired }).sort(byName)
    }
}

// ---------------------------------------------------------------------------
// Network

// A short word for the status card: "Online", "Offline", ...
function internetHeading(kind) {
    switch (kind) {
    case "full": return "Online"
    case "limited": return "Limited connection"
    case "portal": return "Sign-in needed"
    case "none": return "Offline"
    default: return "Status unknown"
    }
}

function internetText(kind) {
    switch (kind) {
    case "full": return "Connected to the internet"
    case "limited": return "Connected, but the internet may not be reachable"
    case "portal": return "Sign-in needed (captive portal)"
    case "none": return "Not connected"
    default: return "Not checked"
    }
}

// "1 Gbit/s", "100 Mbit/s", or "" when the speed is not known.
function linkSpeedText(mbit) {
    var speed = Number(mbit)

    if (!isFinite(speed) || speed <= 0)
        return ""

    if (speed >= 1000)
        return (Math.round(speed / 100) / 10) + " Gbit/s"

    return speed + " Mbit/s"
}

// "Connected", "Cable unplugged", "Connecting...", "Not connected".
function wiredStatusText(connectionState, hasLink) {
    if (connectionState === "connected") return "Connected"
    if (connectionState === "connecting") return "Connecting..."
    if (connectionState === "disconnecting") return "Disconnecting..."
    return hasLink === false ? "Cable unplugged" : "Not connected"
}

// ---------------------------------------------------------------------------
// List options (R51)

// Below this signal a new network is "weak": joining it rarely works well.
var WEAK_SIGNAL = 25

// The new networks worth showing: all of them, or only those with a usable
// signal when `hideWeak` is on. Saved and connected networks are never hidden.
function visibleAvailable(list, hideWeak) {
    var items = Array.isArray(list) ? list.filter(function (n) { return n }) : []

    if (hideWeak !== true)
        return items

    return items.filter(function (n) { return Number(n.signal) >= WEAK_SIGNAL })
}

// How many new networks the weak filter hides, for the note under the list.
function hiddenWeakCount(list, hideWeak) {
    var items = Array.isArray(list) ? list.filter(function (n) { return n }) : []
    return hideWeak === true ? items.length - visibleAvailable(items, true).length : 0
}

// A device has a real name when it gives one; otherwise only its address is
// known, which is what most nearby phones, watches and beacons show.
function hasRealName(name, deviceName) {
    return String(name || "").trim() !== "" || String(deviceName || "").trim() !== ""
}

// The nearby devices worth showing: all, or only named ones when
// `namedOnly` is on. `list` items carry `named` (true / false).
function visibleNearby(list, namedOnly) {
    var items = Array.isArray(list) ? list.filter(function (d) { return d }) : []

    if (namedOnly !== true)
        return items

    return items.filter(function (d) { return d.named !== false })
}

// "Buds is connected", "Buds and Mouse are connected", "Buds, Mouse and 2
// more are connected", or "No device is connected".
function connectedSummary(names) {
    var list = (Array.isArray(names) ? names : [])
        .map(function (n) { return String(n || "").trim() })
        .filter(function (n) { return n !== "" })

    if (list.length === 0) return "No device is connected"
    if (list.length === 1) return list[0] + " is connected"
    if (list.length === 2) return list[0] + " and " + list[1] + " are connected"
    return list[0] + ", " + list[1] + " and " + (list.length - 2) + " more are connected"
}

// Choices for how long Bluetooth stays visible after it is made visible.
// 0 means "until switched off". A value the adapter already has that is not
// in the list is added, so the dropdown always shows the truth.
function visibleTimeChoices(current) {
    var list = [
        { value: 60, label: "1 minute" },
        { value: 180, label: "3 minutes" },
        { value: 300, label: "5 minutes" },
        { value: 600, label: "10 minutes" },
        { value: 0, label: "Until I switch it off" }
    ]
    var now = Math.round(Number(current))

    if (isFinite(now) && now > 0 && !list.some(function (c) { return c.value === now })) {
        var minutes = now % 60 === 0 ? (now / 60) + (now === 60 ? " minute" : " minutes") : now + " seconds"
        list.splice(list.length - 1, 0, { value: now, label: minutes })
    }

    return list
}

// "Excellent signal · 82%"
function signalSummary(percent) {
    var p = Math.max(0, Math.min(100, Math.round(Number(percent) || 0)))
    return signalWord(p) + " signal · " + p + "%"
}
