.pragma library

// Pure helpers that turn the raw SystemInfoManager snapshot into short,
// glanceable values for the dashboard.

function clampPercent(value) {
    const n = Number(value)
    return Number.isFinite(n) ? Math.max(0, Math.min(100, n)) : 0
}

// "Arch Linux" stays, "Ubuntu 24.04.1 LTS" -> "Ubuntu 24.04", "Fedora Linux 40 (Workstation Edition)" -> "Fedora 40".
function shortOs(name) {
    let s = String(name || "").trim()
    if (!s) return "Linux"
    s = s.replace(/\s*\(.*\)\s*$/, "")
    s = s.replace(/\s+GNU\/Linux\b/i, "")
    s = s.replace(/^(Fedora|openSUSE|Pop!_OS)\s+Linux\b/i, "$1")
    s = s.replace(/\s+LTS$/i, "")
    s = s.replace(/(\d+\.\d+)\.\d+(?:\.\d+)*/, "$1")
    return s.trim() || "Linux"
}

// "6.8.9-arch1-1" -> "6.8.9"
function shortKernel(kernel) {
    const m = String(kernel || "").match(/^\d+(?:\.\d+){0,2}/)
    return m ? m[0] : (String(kernel || "") || "--")
}

// "AMD Ryzen 7 5800H with Radeon Graphics" -> "Ryzen 7 5800H"
function shortCpu(name) {
    let s = String(name || "").trim()
    if (!s || s === "Unavailable") return "--"
    s = s.replace(/\(R\)|\(TM\)|\(tm\)|®|™/g, "")
    s = s.replace(/\bwith\s+.*$/i, "")
    s = s.replace(/\b\d+(?:th|st|nd|rd)\s+Gen\b/i, "")
    s = s.replace(/\s+@\s*[\d.]+\s*GHz.*$/i, "")
    s = s.replace(/\s+(CPU|Processor)\b/ig, "")
    s = s.replace(/^(AMD|Intel)\s+/i, "")
    s = s.replace(/^Core\s+(?=i\d)/i, "")
    s = s.replace(/\s+/g, " ").trim()
    return s || "--"
}

// "NVIDIA Corporation GA106M [GeForce RTX 3060 Mobile]" -> "GeForce RTX 3060 Mobile"
function shortGpu(name) {
    let s = String(name || "").trim()
    if (!s || s === "Unavailable") return "--"
    const bracket = s.match(/\[([^\]]+)\]/g)
    if (bracket && bracket.length)
        s = bracket[bracket.length - 1].slice(1, -1)
    s = s.replace(/\s*\(rev [0-9a-f]+\)\s*$/i, "")
    s = s.replace(/\b(Corporation|Corp\.?|Inc\.?|Advanced Micro Devices,?|\[AMD\/ATI\])\b/ig, "")
    s = s.replace(/\s+/g, " ").trim()
    return s || "--"
}

// Parses "used|total" (memory) or "used|total|NN%" (disk).
function parseUsage(raw) {
    const parts = String(raw || "").split("|")
    if (parts.length < 2) return { available: false, used: 0, total: 0, percent: 0 }
    const used = Number(parts[0])
    const total = Number(parts[1])
    if (!Number.isFinite(used) || !Number.isFinite(total) || total <= 0)
        return { available: false, used: 0, total: 0, percent: 0 }
    return {
        available: true,
        used: used,
        total: total,
        percent: clampPercent(used / total * 100)
    }
}

function gib(value) {
    const n = Number(value)
    if (!Number.isFinite(n)) return "--"
    return n >= 100 ? String(Math.round(n)) : n.toFixed(1).replace(/\.0$/, "")
}

// "7.9 / 15.6 GB"
function usageText(usage) {
    return usage.available ? gib(usage.used) + " / " + gib(usage.total) + " GB" : "--"
}

// ---------------------------------------------------------------------------
// Colours and levels of the dashboard graphics (R39)

// One colour per metric, the same in every card, so a metric is recognised by
// its colour. Picked from a colour-blind-checked categorical palette (OKLab
// separation between neighbours >= 12, checked for both modes); every
// coloured mark also has a text label, so colour is never the only cue.
var SERIES = {
    memory:  { light: "#257de0", dark: "#338ced" },
    storage: { light: "#00b894", dark: "#00a888" },
    cpu:     { light: "#f47230", dark: "#e76624" },
    down:    { light: "#6a4ce2", dark: "#9887ef" },
    up:      { light: "#ee7fac", dark: "#e24d8b" }
}

function seriesColor(name, dark) {
    var entry = SERIES[name]
    if (!entry) return dark ? "#9c9c9c" : "#666666"
    return dark ? entry.dark : entry.light
}

// "good" | "warning" | "critical" for a CPU temperature in °C ("" unknown).
function temperatureLevel(celsius) {
    if (celsius === null || celsius === undefined || celsius === "") return ""
    var t = Number(celsius)
    if (!isFinite(t)) return ""
    if (t >= 85) return "critical"
    if (t >= 70) return "warning"
    return "good"
}

// Where a temperature sits on a 30..100 °C bar (0..1); 0 when unknown.
function temperatureFraction(celsius) {
    var t = Number(celsius)
    if (celsius === null || celsius === undefined || !isFinite(t)) return 0
    return Math.max(0, Math.min(1, (t - 30) / 70))
}

// The three load averages as bar heights (0..1) against the thread count: a
// load equal to the number of threads fills the bar. [] when unknown.
function loadBars(load, threads) {
    if (!Array.isArray(load) || load.length === 0) return []
    var capacity = Number(threads)
    if (!isFinite(capacity) || capacity <= 0) capacity = 1

    return load.slice(0, 3).map(function (v) {
        var n = Number(v)
        return isFinite(n) && n > 0 ? Math.min(1, n / capacity) : 0
    })
}
