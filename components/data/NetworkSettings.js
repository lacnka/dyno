.pragma library

// Pure helpers for the detailed network settings: reading what `nmcli`
// prints, checking what a person typed, and building the exact `nmcli`
// argument lists. Nothing here runs a program; NetworkDetailsManager does.
//
// Every command is a list of arguments (never one string for a shell), and a
// value only reaches a command after it was checked here. Names of settings
// and the words nmcli accepts were read from NetworkManager's manual
// (man/nmcli.xml); the programs are always run with LC_ALL=C.UTF-8, so the output
// is in English.

// ---------------------------------------------------------------------------
// Reading nmcli's terse output (`-t`): fields are separated by ":" and a ":"
// or "\" inside a value is written "\:" or "\\".

function splitTerse(line) {
    var parts = []
    var current = ""
    var text = String(line === undefined || line === null ? "" : line)

    for (var i = 0; i < text.length; i++) {
        var c = text[i]

        if (c === "\\" && i + 1 < text.length) {
            current += text[i + 1]
            i++
        } else if (c === ":") {
            parts.push(current)
            current = ""
        } else {
            current += c
        }
    }

    parts.push(current)

    return parts
}

// `-t -f a,b,c` output with one record per line.
function parseRecords(text, fieldCount) {
    var out = []

    String(text || "").split("\n").forEach(function (line) {
        if (line.trim() === "")
            return

        var parts = splitTerse(line)

        if (parts.length < fieldCount)
            return

        out.push(parts.slice(0, fieldCount))
    })

    return out
}

// `nmcli -t -f NAME,UUID,TYPE,DEVICE connection show`
var UUID_PATTERN = /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/

function kindOfType(type) {
    var t = String(type || "").toLowerCase()

    if (t === "wifi" || t === "802-11-wireless") return "wifi"
    if (t === "ethernet" || t === "802-3-ethernet") return "ethernet"
    if (t === "vpn") return "vpn"
    if (t === "wireguard") return "wireguard"

    return "other"
}

function parseConnections(text) {
    return parseRecords(text, 4)
        .filter(function (r) { return UUID_PATTERN.test(r[1]) })
        .map(function (r) {
            return { name: r[0], uuid: r[1], type: r[2], kind: kindOfType(r[2]), device: r[3] }
        })
}

// A saved Wi-Fi network is named like its SSID when NetworkManager made it.
// Prefers the one that is active on `device`, then the exact name.
function findProfile(connections, kind, name, device) {
    var list = (Array.isArray(connections) ? connections : []).filter(function (c) { return c.kind === kind })

    if (kind === "ethernet" && device) {
        var onDevice = list.filter(function (c) { return c.device === device })

        if (onDevice.length > 0)
            return onDevice[0]

        // An unplugged cable has no active profile. With only one saved
        // Ethernet profile, that one is the cable's.
        if (!name && list.length === 1)
            return list[0]
    }

    var named = list.filter(function (c) { return c.name === name })

    // NetworkManager names a second profile for the same network "Home 1",
    // "Home 2" and so on; take one of those when no profile has the bare name.
    if (named.length === 0 && kind === "wifi" && String(name || "") !== "") {
        named = list.filter(function (c) {
            var n = String(c.name)
            return n.indexOf(name + " ") === 0 && /^\d{1,3}$/.test(n.slice(String(name).length + 1))
        })
    }

    if (named.length === 0)
        return null

    var active = named.filter(function (c) { return c.device !== "" })

    return active.length > 0 ? active[0] : named[0]
}

// ---------------------------------------------------------------------------
// Profile settings

var PROFILE_FIELDS = [
    "connection.autoconnect",
    "connection.autoconnect-priority",
    "connection.metered",
    "802-11-wireless.cloned-mac-address",
    "802-11-wireless.mtu",
    "802-3-ethernet.mtu",
    "ipv4.method",
    "ipv4.addresses",
    "ipv4.gateway",
    "ipv4.dns",
    "ipv4.dns-search",
    "ipv4.ignore-auto-dns",
    "ipv6.dns",
    "ipv6.ignore-auto-dns"
]

function profileFieldList() {
    return PROFILE_FIELDS.join(",")
}

// "key:value" lines. A key that appears with an index ("IP4.DNS[1]") is
// collected into one list under the key without the index.
function parseFields(text) {
    var out = {}

    String(text || "").split("\n").forEach(function (line) {
        if (line.trim() === "")
            return

        var parts = splitTerse(line)

        if (parts.length < 2)
            return

        var key = parts[0]
        var value = parts.slice(1).join(":")
        var indexed = /^(.*)\[\d+\]$/.exec(key)

        if (indexed) {
            if (!Array.isArray(out[indexed[1]]))
                out[indexed[1]] = []

            out[indexed[1]].push(value)
        } else {
            out[key] = value
        }
    })

    return out
}

function splitList(value) {
    return String(value || "")
        .split(/[,\s]+/)
        .map(function (s) { return s.trim() })
        .filter(function (s) { return s !== "" && s !== "--" })
}

function yes(value) {
    var v = String(value || "").toLowerCase()

    return v === "yes" || v === "true" || v === "on" || v === "1"
}

// One address "192.168.1.50/24" -> { address, prefix }.
function splitAddress(text) {
    var m = /^([^\/\s]+)\/(\d{1,3})$/.exec(String(text || "").trim())

    return m ? { address: m[1], prefix: Number(m[2]) } : null
}

function parseProfile(text) {
    var f = parseFields(text)
    var first = splitAddress(splitList(f["ipv4.addresses"])[0])
    var priority = parseInt(f["connection.autoconnect-priority"], 10)
    var mtuText = f["802-11-wireless.mtu"] !== undefined && f["802-11-wireless.mtu"] !== ""
        && f["802-11-wireless.mtu"] !== "auto" ? f["802-11-wireless.mtu"] : f["802-3-ethernet.mtu"]
    var mtu = parseInt(mtuText, 10)
    var method = String(f["ipv4.method"] || "auto")

    return {
        autoconnect: f["connection.autoconnect"] === undefined ? true : yes(f["connection.autoconnect"]),
        priority: isFinite(priority) ? priority : 0,
        metered: ["yes", "no"].indexOf(String(f["connection.metered"] || "").toLowerCase()) >= 0
            ? String(f["connection.metered"]).toLowerCase() : "unknown",
        macMode: String(f["802-11-wireless.cloned-mac-address"] || ""),
        mtu: isFinite(mtu) && mtu > 0 ? mtu : 0,
        ipv4Method: method === "manual" ? "manual" : method === "auto" ? "auto" : method,
        ipv4Address: first ? first.address : "",
        ipv4Prefix: first ? first.prefix : 24,
        ipv4Gateway: String(f["ipv4.gateway"] || "") === "--" ? "" : String(f["ipv4.gateway"] || ""),
        dns4: splitList(f["ipv4.dns"]),
        dns6: splitList(f["ipv6.dns"]),
        dnsSearch: splitList(f["ipv4.dns-search"]),
        ignoreAutoDns: yes(f["ipv4.ignore-auto-dns"]) || yes(f["ipv6.ignore-auto-dns"])
    }
}

// ---------------------------------------------------------------------------
// What a device is using right now (`nmcli -t -f ... device show <dev>`)

var DEVICE_FIELDS = "GENERAL.DEVICE,GENERAL.HWADDR,GENERAL.MTU,GENERAL.CONNECTION,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP4.DOMAIN,IP6.ADDRESS"

function parseDevice(text) {
    var f = parseFields(text)
    var addresses = (f["IP4.ADDRESS"] || []).map(splitAddress).filter(function (a) { return a !== null })
    var mtu = parseInt(f["GENERAL.MTU"], 10)

    return {
        device: String(f["GENERAL.DEVICE"] || ""),
        hardwareAddress: String(f["GENERAL.HWADDR"] || ""),
        mtu: isFinite(mtu) ? mtu : 0,
        connection: String(f["GENERAL.CONNECTION"] || "") === "--" ? "" : String(f["GENERAL.CONNECTION"] || ""),
        address: addresses.length > 0 ? addresses[0].address : "",
        prefix: addresses.length > 0 ? addresses[0].prefix : 0,
        gateway: String(f["IP4.GATEWAY"] || "") === "--" ? "" : String(f["IP4.GATEWAY"] || ""),
        dns: (f["IP4.DNS"] || []).filter(function (d) { return d !== "" }),
        domains: (f["IP4.DOMAIN"] || []).filter(function (d) { return d !== "" }),
        address6: (f["IP6.ADDRESS"] || []).filter(function (a) { return a !== "" })
    }
}

// `nmcli -t -f IN-USE,SSID,CHAN,FREQ,RATE,SIGNAL,SECURITY,BSSID device wifi list ifname <dev>`
var WIFI_LIST_FIELDS = "IN-USE,SSID,CHAN,FREQ,RATE,SIGNAL,SECURITY,BSSID"

function bandFromFrequency(mhz) {
    var f = parseInt(mhz, 10)

    if (!isFinite(f)) return ""
    if (f >= 2400 && f < 2500) return "2.4 GHz"
    if (f >= 4900 && f < 5900) return "5 GHz"
    if (f >= 5900 && f < 7200) return "6 GHz"

    return ""
}

// The access point the device is using, or null.
function parseActiveAccessPoint(text) {
    var rows = parseRecords(text, 8)

    for (var i = 0; i < rows.length; i++) {
        if (rows[i][0].trim() !== "*")
            continue

        var channel = parseInt(rows[i][2], 10)
        var signal = parseInt(rows[i][5], 10)

        return {
            ssid: rows[i][1],
            channel: isFinite(channel) ? channel : 0,
            band: bandFromFrequency(String(rows[i][3]).replace(/\D.*$/, "")),
            rate: String(rows[i][4]).replace(/\s+/g, " ").trim(),
            signal: isFinite(signal) ? signal : 0,
            security: rows[i][6],
            bssid: rows[i][7]
        }
    }

    return null
}

// ---------------------------------------------------------------------------
// Checking what a person typed

function validIPv4(text) {
    var t = String(text === undefined || text === null ? "" : text)
    var m = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(t)

    if (!m)
        return false

    for (var i = 1; i <= 4; i++) {
        // No leading zeros ("010" would be read as octal by some tools).
        if (m[i].length > 1 && m[i][0] === "0")
            return false

        if (Number(m[i]) > 255)
            return false
    }

    return true
}

function validIPv6(text) {
    var t = String(text === undefined || text === null ? "" : text)

    if (t === "" || !/^[0-9a-fA-F:]+$/.test(t))
        return false

    var doubles = t.split("::").length - 1

    if (doubles > 1 || t.indexOf(":::") >= 0)
        return false

    var groups = t.split(":")

    if (doubles === 0)
        return groups.length === 8 && groups.every(function (g) { return /^[0-9a-fA-F]{1,4}$/.test(g) })

    var filled = groups.filter(function (g) { return g !== "" })

    return filled.length <= 7 && filled.every(function (g) { return /^[0-9a-fA-F]{1,4}$/.test(g) })
}

// A usable host address is not 0.0.0.0, a multicast or the broadcast address.
function usableIPv4(text) {
    if (!validIPv4(text))
        return false

    var first = Number(String(text).split(".")[0])

    return first !== 0 && first !== 127 && first < 224
}

// "24" or "/24" or "255.255.255.0" -> 24, else -1.
function prefixFrom(text) {
    var t = String(text === undefined || text === null ? "" : text).trim().replace(/^\//, "")

    if (/^\d{1,2}$/.test(t)) {
        var n = Number(t)

        return n >= 1 && n <= 32 ? n : -1
    }

    if (!validIPv4(t))
        return -1

    var bits = String(t).split(".").map(function (o) {
        var s = Number(o).toString(2)

        return "00000000".slice(s.length) + s
    }).join("")

    // Ones, then zeros.
    if (!/^1+0*$/.test(bits))
        return -1

    return bits.indexOf("0") < 0 ? 32 : bits.indexOf("0")
}

function sameSubnet(a, b, prefix) {
    function number(text) {
        return String(text).split(".").reduce(function (n, o) { return n * 256 + Number(o) }, 0)
    }

    var size = Math.pow(2, 32 - prefix)

    return Math.floor(number(a) / size) === Math.floor(number(b) / size)
}

// Returns "" when the manual IPv4 setup is usable, else a plain sentence.
function ipv4Problem(address, mask, gateway) {
    if (!usableIPv4(address))
        return "Enter the address as four numbers from 0 to 255, for example 192.168.1.50."

    var prefix = prefixFrom(mask)

    if (prefix < 0)
        return "Enter the subnet mask like 255.255.255.0 (or just 24)."

    var g = String(gateway === undefined || gateway === null ? "" : gateway).trim()

    if (g !== "") {
        if (!usableIPv4(g))
            return "Enter the router address as four numbers, for example 192.168.1.1."

        if (g === address)
            return "The router address must be different from this computer's address."

        if (!sameSubnet(address, g, prefix))
            return "The router must be in the same network as the address."
    }

    return ""
}

// DNS servers written separated by commas, spaces or semicolons. Returns
// { ok, v4: [], v6: [], problem }.
function parseDnsServers(text) {
    var items = String(text === undefined || text === null ? "" : text)
        .split(/[,;\s]+/)
        .filter(function (s) { return s !== "" })

    var out = { ok: true, v4: [], v6: [], problem: "" }

    if (items.length > 6) {
        out.ok = false
        out.problem = "Enter at most 6 DNS servers."
        return out
    }

    for (var i = 0; i < items.length; i++) {
        var item = items[i]

        if (validIPv4(item) && item !== "0.0.0.0" && item !== "255.255.255.255") {
            if (out.v4.indexOf(item) < 0)
                out.v4.push(item)
        } else if (validIPv6(item) && !/^(0*:)+0*$/.test(item)) {
            if (out.v6.indexOf(item) < 0)
                out.v6.push(item)
        } else {
            out.ok = false
            out.problem = "\"" + item.slice(0, 40) + "\" is not a DNS server address."
            return out
        }
    }

    return out
}

// Search domains: example.com, home.lan
function parseDomains(text) {
    var items = String(text === undefined || text === null ? "" : text)
        .split(/[,;\s]+/)
        .filter(function (s) { return s !== "" })

    if (items.length > 6)
        return { ok: false, domains: [], problem: "Enter at most 6 search domains." }

    for (var i = 0; i < items.length; i++) {
        var d = items[i]
        var labels = d.split(".")

        if (d.length > 253 || !labels.every(function (l) { return /^[A-Za-z0-9_]([A-Za-z0-9_-]{0,61}[A-Za-z0-9_])?$/.test(l) }))
            return { ok: false, domains: [], problem: "\"" + d.slice(0, 40) + "\" is not a valid domain name." }
    }

    return { ok: true, domains: items, problem: "" }
}

// "" or "auto" -> 0 (automatic). Otherwise 576..9000.
function parseMtu(text) {
    var t = String(text === undefined || text === null ? "" : text).trim().toLowerCase()

    if (t === "" || t === "auto" || t === "automatic")
        return { ok: true, mtu: 0, problem: "" }

    if (!/^\d{3,4}$/.test(t) || Number(t) < 576 || Number(t) > 9000)
        return { ok: false, mtu: 0, problem: "Enter a number from 576 to 9000, or leave it empty for automatic." }

    return { ok: true, mtu: Number(t), problem: "" }
}

// A network name is 1 to 32 bytes and has no control characters.
function ssidProblem(text) {
    var t = String(text === undefined || text === null ? "" : text)

    if (t.trim() === "")
        return "Enter the network name."

    if (/[\u0000-\u001f\u007f]/.test(t))
        return "The network name has characters that cannot be used."

    var bytes = 0

    for (var i = 0; i < t.length; i++) {
        var code = t.charCodeAt(i)

        bytes += code < 0x80 ? 1 : code < 0x800 ? 2 : (code >= 0xd800 && code <= 0xdbff) ? 2 : 3
    }

    return bytes > 32 ? "A network name can be at most 32 bytes long." : ""
}

// A Wi-Fi (WPA) password is 8 to 63 characters, or exactly 64 hex digits.
function wifiPasswordProblem(password) {
    var p = String(password === undefined || password === null ? "" : password)

    if (/[\r\n\u0000]/.test(p))
        return "The password cannot contain a line break."

    if (/^[0-9a-fA-F]{64}$/.test(p))
        return ""

    if (p.length < 8)
        return "A Wi-Fi password needs at least 8 characters."

    if (p.length > 63)
        return "A Wi-Fi password can have at most 63 characters."

    return ""
}

// Where a VPN file is, and what kind it probably is.
function vpnFileProblem(path) {
    var p = String(path === undefined || path === null ? "" : path).trim()

    if (p === "")
        return "Enter the full path of the file."

    if (p[0] !== "/")
        return "Enter the full path, starting with /."

    if (p.length > 4096 || /[\u0000-\u001f\u007f]/.test(p))
        return "This path cannot be used."

    return ""
}

function vpnKindFromPath(path) {
    var p = String(path || "").toLowerCase()

    return /\.ovpn$/.test(p) ? "openvpn" : "wireguard"
}

// ---------------------------------------------------------------------------
// DNS choices

var DNS_PRESETS = {
    cloudflare: { label: "Cloudflare", servers: ["1.1.1.1", "1.0.0.1"] },
    google: { label: "Google", servers: ["8.8.8.8", "8.8.4.4"] },
    quad9: { label: "Quad9", servers: ["9.9.9.9", "149.112.112.112"] }
}

function dnsPresetIds() {
    return Object.keys(DNS_PRESETS)
}

function dnsPresetLabel(id) {
    return Object.prototype.hasOwnProperty.call(DNS_PRESETS, id) ? DNS_PRESETS[id].label : ""
}

// automatic, cloudflare, google, quad9 or custom, from a parsed profile.
function dnsChoice(profile) {
    var p = profile || {}
    var v4 = Array.isArray(p.dns4) ? p.dns4 : []
    var v6 = Array.isArray(p.dns6) ? p.dns6 : []

    if (v4.length === 0 && v6.length === 0)
        return "automatic"

    if (v6.length === 0) {
        var ids = Object.keys(DNS_PRESETS)

        for (var i = 0; i < ids.length; i++) {
            var s = DNS_PRESETS[ids[i]].servers

            if (s.length === v4.length && s.every(function (x, k) { return x === v4[k] }))
                return ids[i]
        }
    }

    return "custom"
}

// ---------------------------------------------------------------------------
// Building commands. Each returns an argument list for nmcli, or null when a
// value did not pass its check.

function nm(args) {
    return ["nmcli"].concat(args)
}

function uuidOk(uuid) {
    return UUID_PATTERN.test(String(uuid))
}

var METERED_VALUES = ["yes", "no", "unknown"]
var MAC_MODES = ["permanent", "stable", "random", "default"]

// Changes that need the connection to be started again to take effect.
var REACTIVATE_KEYS = ["macMode", "mtu", "ipv4", "dns"]

// `changes` can hold: autoconnect (bool), priority (int -999..999), metered
// (yes|no|unknown), macMode (permanent|stable|random), mtu (0 or 576..9000,
// with `kind`), ipv4 ({ method: "auto" } or { method: "manual", address, prefix,
// gateway }), dns ({ v4: [], v6: [], ignoreAuto: bool }), dnsSearch ([]).
function modifyCommand(uuid, kind, changes) {
    if (!uuidOk(uuid))
        return null

    var c = changes || {}
    var args = ["connection", "modify", "uuid", String(uuid)]
    var any = false

    function add(key, value) {
        args.push(key, String(value))
        any = true
    }

    if (c.autoconnect !== undefined) {
        if (typeof c.autoconnect !== "boolean")
            return null

        add("connection.autoconnect", c.autoconnect ? "yes" : "no")
    }

    if (c.priority !== undefined) {
        if (typeof c.priority !== "number" || Math.round(c.priority) !== c.priority || c.priority < -999 || c.priority > 999)
            return null

        add("connection.autoconnect-priority", c.priority)
    }

    if (c.metered !== undefined) {
        if (METERED_VALUES.indexOf(c.metered) < 0)
            return null

        add("connection.metered", c.metered)
    }

    if (c.macMode !== undefined) {
        if (kind !== "wifi" || MAC_MODES.indexOf(c.macMode) < 0)
            return null

        add("802-11-wireless.cloned-mac-address", c.macMode === "default" ? "" : c.macMode)
    }

    if (c.mtu !== undefined) {
        if (typeof c.mtu !== "number" || !(c.mtu === 0 || (c.mtu >= 576 && c.mtu <= 9000)) || Math.round(c.mtu) !== c.mtu)
            return null

        if (kind === "wifi")
            add("802-11-wireless.mtu", c.mtu === 0 ? "auto" : c.mtu)
        else if (kind === "ethernet")
            add("802-3-ethernet.mtu", c.mtu === 0 ? "auto" : c.mtu)
        else
            return null
    }

    if (c.ipv4 !== undefined) {
        var v = c.ipv4

        if (!v || v.method === "auto") {
            add("ipv4.method", "auto")
            add("ipv4.addresses", "")
            add("ipv4.gateway", "")
        } else if (v.method === "manual") {
            var prefix = prefixFrom(v.prefix)
            var gateway = String(v.gateway || "").trim()

            if (ipv4Problem(v.address, String(prefix), gateway) !== "")
                return null

            add("ipv4.method", "manual")
            add("ipv4.addresses", v.address + "/" + prefix)
            add("ipv4.gateway", gateway)
        } else {
            return null
        }
    }

    if (c.dns !== undefined) {
        var d = c.dns || {}
        var v4 = Array.isArray(d.v4) ? d.v4 : []
        var v6 = Array.isArray(d.v6) ? d.v6 : []

        if (!v4.every(validIPv4) || !v6.every(validIPv6))
            return null

        add("ipv4.dns", v4.join(" "))
        add("ipv6.dns", v6.join(" "))
        add("ipv4.ignore-auto-dns", v4.length > 0 && d.ignoreAuto !== false ? "yes" : "no")
        add("ipv6.ignore-auto-dns", v6.length > 0 && d.ignoreAuto !== false ? "yes" : "no")
    }

    if (c.dnsSearch !== undefined) {
        // Each entry must be one domain by itself ("a b" is two).
        if (!Array.isArray(c.dnsSearch) || c.dnsSearch.length > 6
            || !c.dnsSearch.every(function (d) { return typeof d === "string" && parseDomains(d).domains.length === 1 && parseDomains(d).domains[0] === d }))
            return null

        add("ipv4.dns-search", c.dnsSearch.join(" "))
    }

    return any ? nm(args) : null
}

// True when applying these changes needs the connection started again.
function needsReactivate(changes) {
    var c = changes || {}

    return REACTIVATE_KEYS.some(function (k) { return c[k] !== undefined })
}

// The changes that put a profile back as it was before `changes` (only the
// ones that can stop a connection from working), or null.
function revertChanges(changes, before) {
    var c = changes || {}
    var b = before || {}
    var out = {}
    var any = false

    if (c.ipv4 !== undefined && (b.ipv4Method === "auto" || b.ipv4Method === "manual")) {
        out.ipv4 = b.ipv4Method === "auto"
            ? { method: "auto" }
            : { method: "manual", address: b.ipv4Address, prefix: b.ipv4Prefix, gateway: b.ipv4Gateway }
        any = true
    }

    if (c.dns !== undefined) {
        out.dns = { v4: b.dns4 || [], v6: b.dns6 || [], ignoreAuto: b.ignoreAutoDns === true }
        any = true
    }

    if (c.mtu !== undefined) {
        out.mtu = b.mtu || 0
        any = true
    }

    if (c.macMode !== undefined) {
        out.macMode = ["permanent", "stable", "random"].indexOf(b.macMode) >= 0 ? b.macMode : "default"
        any = true
    }

    return any ? out : null
}

// How long nmcli waits for a connection to start (its own default is 90
// seconds). NetworkDetailsManager gives up a little later than this, so nmcli
// always answers first and never has to be stopped half-way.
var UP_WAIT_SECONDS = 40

function upCommand(uuid) {
    return uuidOk(uuid) ? nm(["-w", String(UP_WAIT_SECONDS), "connection", "up", "uuid", String(uuid)]) : null
}

function downCommand(uuid) {
    return uuidOk(uuid) ? nm(["connection", "down", "uuid", String(uuid)]) : null
}

function deleteCommand(uuid) {
    return uuidOk(uuid) ? nm(["connection", "delete", "uuid", String(uuid)]) : null
}

function showCommand(uuid) {
    return uuidOk(uuid) ? nm(["-t", "-f", profileFieldList(), "connection", "show", "uuid", String(uuid)]) : null
}

function listCommand() {
    return nm(["-t", "-f", "NAME,UUID,TYPE,DEVICE", "connection", "show"])
}

function deviceShowCommand(device) {
    return deviceNameOk(device) ? nm(["-t", "-f", DEVICE_FIELDS, "device", "show", String(device)]) : null
}

function wifiListCommand(device) {
    // --rescan no: the list NetworkManager already has is enough to find the
    // access point in use; a scan would make the details wait seconds.
    return deviceNameOk(device) ? nm(["-t", "-f", WIFI_LIST_FIELDS, "device", "wifi", "list", "--rescan", "no", "ifname", String(device)]) : null
}

// Interface names: letters, digits and . _ - : up to 15 characters, never
// starting with a dash.
function deviceNameOk(name) {
    return /^[A-Za-z0-9_.][A-Za-z0-9_.:-]{0,14}$/.test(String(name === undefined || name === null ? "" : name))
}

// The saved Wi-Fi password, printed by nmcli only with --show-secrets.
function passwordCommand(uuid) {
    return uuidOk(uuid) ? nm(["--show-secrets", "-g", "802-11-wireless-security.psk", "connection", "show", "uuid", String(uuid)]) : null
}

function connectivityCommand() {
    return nm(["networking", "connectivity", "check"])
}

// Creates the profile of a hidden network without a password in the command.
// The password is given later through a file (see passwordFileScript).
function addHiddenCommand(ssid, secured, device) {
    if (ssidProblem(ssid) !== "" || (device !== "" && !deviceNameOk(device)))
        return null

    var args = ["connection", "add", "type", "wifi", "con-name", String(ssid), "ssid", String(ssid), "wifi.hidden", "yes"]

    if (device)
        args.push("ifname", String(device))

    if (secured)
        args.push("wifi-sec.key-mgmt", "wpa-psk")

    return nm(args)
}

// Starts a connection with a password that is read from the first line of
// standard input and handed to nmcli in a file that only this user can read.
// The password never appears in a command line, and the file is removed
// also when the script is stopped.
var PASSWORD_UP_SCRIPT =
    "umask 077; f=$(mktemp) || exit 1; " +
    "trap 'rm -f \"$f\"' EXIT; trap 'exit 143' HUP INT TERM; " +
    "IFS= read -r line; " +
    "printf '802-11-wireless-security.psk:%s\\n' \"$line\" > \"$f\"; " +
    "nmcli -w " + UP_WAIT_SECONDS + " connection up uuid \"$1\" passwd-file \"$f\""

function upWithPasswordCommand(uuid) {
    return uuidOk(uuid) ? ["sh", "-c", PASSWORD_UP_SCRIPT, "dynoshell", String(uuid)] : null
}

// The text sent on standard input for upWithPasswordCommand: one line.
function passwordLine(password) {
    var p = String(password === undefined || password === null ? "" : password)

    return /[\r\n\u0000]/.test(p) ? null : p + "\n"
}

var HOTSPOT_NAME = "DynoShell Hotspot"

function hotspotCommand(ssid, device) {
    if (ssidProblem(ssid) !== "" || !deviceNameOk(device))
        return null

    // The password is made by nmcli itself.
    return nm(["-w", String(UP_WAIT_SECONDS), "device", "wifi", "hotspot", "ifname", String(device), "con-name", HOTSPOT_NAME, "ssid", String(ssid)])
}

function importCommand(kind, path) {
    if (["wireguard", "openvpn"].indexOf(kind) < 0 || vpnFileProblem(path) !== "")
        return null

    return nm(["connection", "import", "type", kind, "file", String(path).trim()])
}

// Which connections are active right now.
function activeCommand() {
    return nm(["-t", "-f", "UUID", "connection", "show", "--active"])
}

// Copies the first line of standard input to the clipboard, so a password
// is never part of a command line.
var COPY_SCRIPT = "IFS= read -r line; printf '%s' \"$line\" | wl-copy"

function copyCommand() {
    return ["sh", "-c", COPY_SCRIPT, "dynoshell"]
}

// `nmcli connection add` prints: Connection 'Name' (uuid) successfully added.
function addedUuid(text) {
    var m = /\(([0-9a-fA-F-]{36})\)/.exec(String(text || ""))

    return m && UUID_PATTERN.test(m[1]) ? m[1] : ""
}

// ---------------------------------------------------------------------------
// Words for people

// nmcli's English error text -> one plain sentence.
function failureText(stderr, fallback) {
    var t = String(stderr || "").toLowerCase()

    if (t.indexOf("networkmanager is not running") >= 0 || t.indexOf("could not create nmclient") >= 0)
        return "NetworkManager is not running."

    if (t.indexOf("not authorized") >= 0 || t.indexOf("insufficient privileges") >= 0 || t.indexOf("authorization") >= 0)
        return "This system did not allow the change. A password prompt for administrators may be needed."

    if (t.indexOf("secrets were required") >= 0 || t.indexOf("no secrets provided") >= 0 || t.indexOf("password") >= 0 && t.indexOf("required") >= 0)
        return "A password is needed. Set it once in nm-connection-editor."

    if (t.indexOf("no suitable device") >= 0 || t.indexOf("device not found") >= 0 || t.indexOf("unknown device") >= 0 || t.indexOf("no device found") >= 0)
        return "No suitable network adapter was found."

    if (t.indexOf("no network with ssid") >= 0 || t.indexOf("not found") >= 0 && t.indexOf("ssid") >= 0)
        return "The network was not found. Check the name and that it is in range."

    if (t.indexOf("unknown connection") >= 0 || t.indexOf("not a valid") >= 0 && t.indexOf("connection") >= 0)
        return "That saved connection no longer exists."

    if (t.indexOf("activation failed") >= 0 || t.indexOf("timeout expired") >= 0)
        return "The connection could not be started."

    if (t.indexOf("plugin") >= 0 && t.indexOf("not") >= 0)
        return "The program for this kind of VPN is not installed."

    if (t.indexOf("failed to import") >= 0 || t.indexOf("unable to import") >= 0 || t.indexOf("could not import") >= 0)
        return "The file could not be imported. Check that it is a valid VPN file and that its NetworkManager plugin is installed."

    return fallback || "NetworkManager did not accept the change."
}

// nmcli networking connectivity check -> good | bad | unknown.
function connectivityState(output) {
    var t = String(output || "").trim().toLowerCase()

    if (t === "full" || t === "portal") return "good"
    if (t === "none" || t === "limited") return "bad"

    return "unknown"
}

// After a change: revert only when it made a working connection stop working.
function shouldRevert(before, after) {
    return before === "good" && after === "bad"
}

function priorityChoice(priority) {
    var p = Number(priority)

    return p > 0 ? "high" : p < 0 ? "low" : "normal"
}

function priorityValue(choice) {
    return choice === "high" ? 10 : choice === "low" ? -10 : 0
}

function maskText(prefix) {
    var n = Number(prefix)

    if (!isFinite(n) || n < 0 || n > 32)
        return ""

    var bits = ""

    for (var i = 0; i < 32; i++)
        bits += i < n ? "1" : "0"

    return [0, 8, 16, 24].map(function (o) { return parseInt(bits.slice(o, o + 8), 2) }).join(".")
}

// VPN rows: only VPN and WireGuard profiles, with whether each is active.
// `active` is the list of UUIDs of active connections.
function vpnList(connections, active) {
    var on = Array.isArray(active) ? active : []

    return (Array.isArray(connections) ? connections : [])
        .filter(function (c) { return c.kind === "vpn" || c.kind === "wireguard" })
        .map(function (c) {
            return { name: c.name, uuid: c.uuid, kind: c.kind, active: on.indexOf(c.uuid) >= 0 }
        })
        .sort(function (a, b) { return a.name < b.name ? -1 : a.name > b.name ? 1 : 0 })
}

function vpnKindLabel(kind) {
    return kind === "wireguard" ? "WireGuard" : "VPN"
}

// `nmcli -t -f UUID connection show --active`
function activeUuids(text) {
    return String(text || "").split("\n").map(function (l) { return l.trim() }).filter(function (l) { return UUID_PATTERN.test(l) })
}

// ---------------------------------------------------------------------------
// Saved connections (Settings > Network, R51)

var OTHER_TYPE_LABELS = {
    "bridge": "Bridge",
    "bond": "Bond",
    "vlan": "VLAN",
    "gsm": "Mobile broadband",
    "cdma": "Mobile broadband",
    "bluetooth": "Bluetooth network",
    "tun": "Tunnel",
    "ip-tunnel": "Tunnel",
    "wifi-p2p": "Wi-Fi Direct",
    "pppoe": "DSL (PPPoE)",
    "infiniband": "InfiniBand"
}

// "Wi-Fi", "Ethernet", "VPN", "WireGuard", or a name for another type.
function connectionKindLabel(kind, type) {
    if (kind === "wifi") return "Wi-Fi"
    if (kind === "ethernet") return "Ethernet"
    if (kind === "vpn") return "VPN"
    if (kind === "wireguard") return "WireGuard"

    var t = String(type || "").toLowerCase()
    return OTHER_TYPE_LABELS[t] || "Other"
}

// Which filter a connection falls under: "wifi", "ethernet", "vpn" (VPN and
// WireGuard) or "other".
function connectionGroup(kind) {
    if (kind === "wifi" || kind === "ethernet") return kind
    if (kind === "vpn" || kind === "wireguard") return "vpn"
    return "other"
}

// The rows of the saved connections list: every profile except the
// loopback one (it is part of the system and not something to remove),
// matching `filter` ("all" or a group), active ones first, then A to Z.
// Each row: { name, uuid, kind, type, device, active, group, label }.
function savedConnections(connections, active, filter) {
    var on = Array.isArray(active) ? active : []
    var wanted = String(filter || "all")

    return (Array.isArray(connections) ? connections : [])
        .filter(function (c) { return c && UUID_PATTERN.test(String(c.uuid || "")) })
        .filter(function (c) { return String(c.type || "").toLowerCase() !== "loopback" })
        .map(function (c) {
            var group = connectionGroup(c.kind)
            return {
                name: String(c.name || ""),
                uuid: c.uuid,
                kind: c.kind,
                type: String(c.type || ""),
                device: String(c.device || ""),
                active: on.indexOf(c.uuid) >= 0,
                group: group,
                label: connectionKindLabel(c.kind, c.type)
            }
        })
        .filter(function (c) { return wanted === "all" || c.group === wanted })
        .sort(function (a, b) {
            if (a.active !== b.active)
                return a.active ? -1 : 1

            // Without case, the same order in every locale.
            var x = a.name.toLowerCase(), y = b.name.toLowerCase()
            return x < y ? -1 : x > y ? 1 : 0
        })
}

// How many saved connections fall under each filter, for the filter labels.
function savedConnectionCounts(connections) {
    var counts = { all: 0, wifi: 0, ethernet: 0, vpn: 0, other: 0 }

    savedConnections(connections, [], "all").forEach(function (c) {
        counts.all++
        counts[c.group]++
    })

    return counts
}

// ---------------------------------------------------------------------------
// VPN files found in a folder (Settings > VPN, R51)

// The VPN configuration files among `names` (plain file names): .conf and
// .ovpn, A to Z, at most `limit` (default 20). Each: { name, kind }.
function vpnFilesIn(names, limit) {
    var max = Number(limit) > 0 ? Math.floor(Number(limit)) : 20

    return (Array.isArray(names) ? names : [])
        .map(function (n) { return String(n || "") })
        .filter(function (n) { return n !== "" && n.indexOf("/") < 0 && /\.(conf|ovpn)$/i.test(n) })
        .filter(function (n) { return !/[\u0000-\u001f\u007f]/.test(n) })
        .sort(function (a, b) { return a.localeCompare(b) })
        .slice(0, max)
        .map(function (n) { return { name: n, kind: vpnKindFromPath(n) } })
}

// `folder` and `name` joined with exactly one slash.
function joinPath(folder, name) {
    var f = String(folder || "").replace(/\/+$/, "")
    return f + "/" + String(name || "")
}
