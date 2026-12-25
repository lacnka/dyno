.pragma library

// Pure parsing and maths for the live dashboard metrics. The collector script
// prints sections introduced by "--name" lines; nothing here touches the
// system, so everything is unit-tested.

var SECTION = /^--(\w+)$/

function sections(text) {
    var out = {}
    var current = null

    String(text || "").split("\n").forEach(function (line) {
        var match = SECTION.exec(line.trim())

        if (match) {
            current = match[1]
            out[current] = []
        } else if (current !== null && line.trim() !== "") {
            out[current].push(line.trim())
        }
    })

    return out
}

function parseCpu(lines) {
    var parts = (lines && lines[0] ? lines[0] : "").split(/\s+/)

    if (parts[0] !== "cpu" || parts.length < 5)
        return null

    var values = parts.slice(1, 9).map(Number)

    if (values.some(function (v) { return !isFinite(v) }))
        return null

    var total = values.reduce(function (a, b) { return a + b }, 0)

    // idle + iowait
    return { total: total, idle: values[3] + (values[4] || 0) }
}

function parseLoad(lines) {
    var parts = (lines && lines[0] ? lines[0] : "").split(/\s+/).map(Number)

    if (parts.length < 3 || parts.slice(0, 3).some(function (v) { return !isFinite(v) }))
        return null

    return parts.slice(0, 3)
}

function parseMem(lines) {
    var map = {}

    ;(lines || []).forEach(function (line) {
        var match = /^(\w+):\s+(\d+)/.exec(line)
        if (match) map[match[1]] = Number(match[2])
    })

    if (!(map.MemTotal > 0))
        return null

    return {
        total: map.MemTotal,
        available: map.MemAvailable || 0,
        swapTotal: map.SwapTotal || 0,
        swapFree: map.SwapFree || 0
    }
}

// Highest plausible sensor reading in degrees Celsius (millidegree input).
function parseTemp(lines) {
    var best = null

    ;(lines || []).forEach(function (line) {
        var value = Number(line)

        if (isFinite(value) && value > 0 && value < 150000)
            best = best === null ? value / 1000 : Math.max(best, value / 1000)
    })

    return best
}

// Sum of all physical-looking interfaces: loopback and the virtual links of
// containers, bridges, VPNs and bonds are skipped, because their traffic also
// passes a real interface and would be counted twice.
var VIRTUAL = /^(lo|veth|docker|podman|cni|br-|br\d|virbr|vnet|lxc|ifb|dummy|tun|tap|wg|tailscale|zt|proton|nordlynx|nordtun|mullvad|outline|ipv6leak|pvpn|bond|team|vmnet|vboxnet|waydroid)/
function parseNet(lines) {
    var rx = 0
    var tx = 0
    var found = false

    ;(lines || []).forEach(function (line) {
        var colon = line.indexOf(":")

        if (colon < 0)
            return

        var name = line.slice(0, colon).trim()
        var fields = line.slice(colon + 1).trim().split(/\s+/).map(Number)

        if (VIRTUAL.test(name) || fields.length < 9 || !isFinite(fields[0]) || !isFinite(fields[8]))
            return

        rx += fields[0]
        tx += fields[8]
        found = true
    })

    return found ? { rx: rx, tx: tx } : null
}

function parseSnapshot(text) {
    var s = sections(text)

    return {
        cpu: parseCpu(s.cpu),
        load: parseLoad(s.load),
        mem: parseMem(s.mem),
        temp: parseTemp(s.temp),
        net: parseNet(s.net)
    }
}

// 0..100 from two cumulative CPU counters; null when it cannot be told.
function cpuPercent(prev, cur) {
    if (!prev || !cur)
        return null

    var total = cur.total - prev.total

    if (!(total > 0))
        return null

    var idle = cur.idle - prev.idle

    return Math.max(0, Math.min(100, (1 - idle / total) * 100))
}

// Bytes per second; a counter that went backwards (interface reset) reads 0.
function netRate(prev, cur, seconds) {
    if (!prev || !cur || !(seconds > 0))
        return { down: 0, up: 0 }

    return {
        down: Math.max(0, (cur.rx - prev.rx) / seconds),
        up: Math.max(0, (cur.tx - prev.tx) / seconds)
    }
}

function formatRate(bytesPerSecond) {
    var n = Number(bytesPerSecond)

    if (!isFinite(n) || n < 1)
        return "0 B/s"

    if (n < 1024)
        return Math.round(n) + " B/s"

    if (n < 1048576)
        return (n / 1024 < 100 ? (n / 1024).toFixed(1).replace(/\.0$/, "") : Math.round(n / 1024)) + " KB/s"

    return (n / 1048576 < 100 ? (n / 1048576).toFixed(1).replace(/\.0$/, "") : Math.round(n / 1048576)) + " MB/s"
}

// Fixed-length history: appends and drops the oldest.
function pushSample(history, value, max) {
    var list = (Array.isArray(history) ? history : []).concat([Number(value) || 0])

    return list.length > max ? list.slice(list.length - max) : list
}

function swapPercent(mem) {
    if (!mem || !(mem.swapTotal > 0))
        return null

    return Math.max(0, Math.min(100, (mem.swapTotal - mem.swapFree) / mem.swapTotal * 100))
}
