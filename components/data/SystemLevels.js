.pragma library

// Pure helpers for the volume and brightness sliders: parsing the output of
// `wpctl` (PipeWire) and `brightnessctl`, and building the set commands.
// No I/O; unit-tested with Node (tests/unit/system-levels.test.cjs).

// Never let the slider turn the screen fully off.
var MINIMUM_BRIGHTNESS = 5

function clampPercent(value, minimum, maximum) {
    var number = Math.round(Number(value))

    if (!isFinite(number))
        return minimum

    return Math.max(minimum, Math.min(maximum, number))
}

// `wpctl get-volume @DEFAULT_AUDIO_SINK@` -> "Volume: 0.45" or "Volume: 0.45 [MUTED]".
// Returns { percent, muted } or null. Boosted volumes (> 100 %) are capped for display.
function parseVolume(text) {
    var match = /Volume:\s*([0-9]*\.?[0-9]+)/.exec(String(text || ""))

    if (!match)
        return null

    return {
        percent: clampPercent(Number(match[1]) * 100, 0, 100),
        muted: /\[MUTED\]/.test(String(text))
    }
}

// Why `wpctl get-volume` gave no volume, in one line for the log: its error
// message (first line), else what it printed instead, else its exit code.
function volumeProblem(exitCode, errorText, outputText) {
    var firstLine = function (text) {
        var lines = String(text || "").split("\n").map(function (l) { return l.trim() })
        for (var i = 0; i < lines.length; ++i)
            if (lines[i] !== "")
                return lines[i].slice(0, 200)
        return ""
    }

    var error = firstLine(errorText)
    var output = firstLine(outputText)
    var code = Number(exitCode)

    if (error !== "")
        return error + (code !== 0 ? " (exit code " + code + ")" : "")
    if (output !== "")
        return "unexpected answer: " + output
    return code !== 0 ? "wpctl exited with code " + code : "wpctl printed nothing"
}

// Only real backlight devices are controlled. Without `--class=backlight`
// brightnessctl also lists keyboard LEDs and other classes first.
var BRIGHTNESS_QUERY_COMMAND = ["brightnessctl", "--class=backlight", "-m"]

// `brightnessctl --class=backlight -m` -> "intel_backlight,backlight,4800,50%,9600".
// Fields: device, class, current, percent, max. Returns the percentage (0-100)
// of the first backlight device or null. Lines of another class are ignored.
function parseBrightness(text) {
    var lines = String(text || "").split("\n")

    for (var i = 0; i < lines.length; ++i) {
        var fields = lines[i].trim().split(",")

        if (fields.length < 5 || fields[1] !== "backlight")
            continue

        var match = /^([0-9]+)%$/.exec(fields[3])

        if (match)
            return clampPercent(Number(match[1]), 0, 100)
    }

    return null
}

// =================================
// EVENTS (no polling for volume)
// =================================

var PACTL_SUBSCRIBE_COMMAND = ["pactl", "subscribe"]

// `pactl subscribe` prints "Event 'change' on sink #52". Only the output
// device (sink) and server defaults matter; streams ("sink-input") and
// sources are ignored so playback does not cause constant re-reads.
function isVolumeEvent(line) {
    return /^Event '(change|new|remove)' on (sink|server)(\s|$)/.test(String(line || "").trim())
}

// The output device changed (R57): a sink appeared or went away, or the
// server's default moved. The next readings belong to a new device, so a
// level that differs from the old device's is not a change the user made.
function isOutputSwitchEvent(line) {
    return /^Event '(new|remove)' on sink(\s|$)|^Event 'change' on server(\s|$)/.test(String(line || "").trim())
}

// Readings this soon after a switch still belong to it: WirePlumber restores
// the new device's saved volume a moment after the device appears.
var OUTPUT_SETTLE_MS = 1500

function withinSettle(now, switchedAt) {
    return switchedAt > 0 && now >= switchedAt && now - switchedAt < OUTPUT_SETTLE_MS
}

// Backlight changes (R53): the kernel sends a "change" uevent each time a
// backlight's brightness is written (also by brightnessctl or a hotkey), so
// the brightness is read again only then instead of on a timer.
var BACKLIGHT_EVENTS_COMMAND = ["udevadm", "monitor", "--kernel", "--subsystem-match=backlight"]

// `udevadm monitor` prints "KERNEL[1234.56] change   /devices/.../backlight/intel_backlight (backlight)"
// for each event, after a few header lines.
function isBacklightEvent(line) {
    return /^KERNEL\[[0-9.]+\]\s+change\s+\S+\s+\(backlight\)\s*$/.test(String(line || "").trim())
}

// Delay before restarting a stopped `pactl subscribe`: 1 s, 2 s, 4 s ... 30 s.
function restartDelay(failures) {
    var count = Math.max(0, Math.min(10, Math.round(Number(failures) || 0)))

    return Math.min(30000, 1000 * Math.pow(2, count))
}

function volumeSetCommand(percent) {
    var level = clampPercent(percent, 0, 100) / 100

    return ["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", level.toFixed(2)]
}

function brightnessSetCommand(percent) {
    return ["brightnessctl", "--class=backlight", "set", clampPercent(percent, MINIMUM_BRIGHTNESS, 100) + "%"]
}

// =================================
// EXTERNAL MONITORS (DDC/CI via ddcutil)
// =================================

// The outputs that are built in: eDP, LVDS and DSI.
function isBuiltIn(output) {
    return /^(eDP|LVDS|DSI)/i.test(String(output))
}

// Of the screens that are on ("eDP-1", "DP-1"), those with a cable. A headless
// one has nothing that could answer.
function externalScreens(screens) {
    return (screens || []).filter(function (name) { return String(name) !== "" && !isBuiltIn(name) && !/^(HEADLESS|FALLBACK)/i.test(String(name)) })
}

// Is the built-in screen one of them? While they are not known, it may be.
function builtInIsOn(screens) {
    return !screens || screens.length === 0 || screens.some(isBuiltIn)
}

// The blocks of `ddcutil detect --brief`: "Display N" can be used, "Invalid
// display" (3.x also "Busy display", "DDC_disabled") cannot, and a "Phantom
// display" is another name for one that is listed anyway. Each has "I2C bus:
// /dev/i2c-N" and mostly "DRM connector: card1-DP-1" and "Monitor:
// MFG:MODEL:SERIAL".
function ddcBlocks(text) {
    var lines = String(text || "").split("\n")
    var blocks = []
    var current = null

    for (var i = 0; i < lines.length; ++i) {
        var line = lines[i]

        if (/^\S/.test(line)) {
            current = { usable: /^Display\s+\d+/i.test(line), phantom: /^Phantom/i.test(line), bus: -1, name: "", output: "" }
            blocks.push(current)
            continue
        }

        if (!current)
            continue

        var bus = /I2C bus:\s*\/dev\/i2c-(\d+)/i.exec(line)
        if (bus)
            current.bus = Number(bus[1])

        var connector = /DRM connector:\s*card\d+-([A-Za-z0-9-]+)/i.exec(line)
        if (connector)
            current.output = connector[1]

        var monitor = /Monitor:\s*(.+)$/i.exec(line)
        if (monitor) {
            var parts = monitor[1].trim().split(":")
            current.name = (parts.length > 1 ? parts[1] : parts[0]).trim()
        }
    }

    return blocks.filter(function (block) { return block.bus >= 0 && !block.phantom })
}

// Returns [{ bus, name, output }] for the displays that can be used (`output`
// is "" where the driver does not say it).
function parseDdcDisplays(text) {
    return ddcBlocks(text).filter(function (block) { return block.usable })
        .map(function (block) { return { bus: block.bus, name: block.name, output: block.output } })
}

// Why `ddcutil detect` may have found less than there is: "missing" (not
// installed), "module" (i2c-dev is not loaded), "permission", or "".
function ddcProblem(exitCode, errorText) {
    var text = String(errorText || "")

    if (Number(exitCode) === 127)
        return "missing"
    if (/i2c_permissions|not readable and writable|EACCES|permission denied/i.test(text))
        return "permission"
    if (/No \/dev\/i2c|i2c[-_]dev/i.test(text))
        return "module"

    return ""
}

var DDC_REASONS = {
    missing: "Install ddcutil to set its brightness here.",
    module: "The part of Linux that talks to monitors (i2c-dev) is not loaded. Restart the computer once after installing ddcutil, or run  sudo modprobe i2c-dev",
    permission: "Your account may not talk to monitors. Restart the computer once after installing ddcutil. If that does not help, add yourself to the group i2c.",
    silent: "It does not answer. Turn on DDC/CI in the monitor's own menu. Some adapters, docks and TVs do not pass it on.",
    refused: "It answers, but its brightness cannot be set over the cable. Use the buttons on the monitor."
}

// The external screens whose brightness cannot be set, and why:
// [{ output, reason }]. `refused`: the outputs that answered without a
// brightness. With a display whose output is not known, nobody can say which
// one is left ("" then).
function unreachableScreens(external, displays, problem, refused) {
    var known = displays.map(function (d) { return d.output })
    var nameless = known.indexOf("") >= 0
    var left = external.filter(function (output) { return known.indexOf(output) < 0 })

    if (nameless)
        left = displays.length < external.length ? [""] : []

    return left.map(function (output) {
        var why = problem !== "" ? problem : (refused || []).indexOf(output) >= 0 ? "refused" : "silent"
        return { output: output, reason: DDC_REASONS[why] || DDC_REASONS.silent }
    })
}

// `ddcutil getvcp 10 --brief` -> "VCP 10 C 40 100" (current 40 of max 100).
// Returns { percent (0-100), max } or null ("VCP 10 ERR", empty output, max 0).
function parseDdcBrightness(text) {
    var match = /^VCP\s+10\s+C\s+(\d+)\s+(\d+)/m.exec(String(text || ""))

    if (!match || Number(match[2]) <= 0)
        return null

    return {
        percent: clampPercent(Number(match[1]) / Number(match[2]) * 100, 0, 100),
        max: Number(match[2])
    }
}

var DDC_DETECT_COMMAND = ["ddcutil", "detect", "--brief"]

function ddcGetCommand(bus) {
    return ["ddcutil", "--bus", String(Math.round(Number(bus))), "getvcp", "10", "--brief"]
}

// One process sets every display in turn, each to its own `percent` ([{ bus,
// max, percent }]) or all to the one given, scaled to the display's own
// maximum. Arguments are passed as "bus:value" positional parameters, never
// interpolated into the script. It fails when one of them did.
function ddcSetCommand(displays, percent) {
    var script = 'r=0; for a in "$@"; do ddcutil --bus "${a%%:*}" setvcp 10 "${a#*:}" --noverify || r=1; done; exit $r'
    var command = ["sh", "-c", script, "sh"]

    for (var i = 0; i < displays.length; ++i) {
        var max = Math.max(1, Math.round(Number(displays[i].max) || 100))
        var level = clampPercent(percent !== undefined ? percent : displays[i].percent, MINIMUM_BRIGHTNESS, 100)

        command.push(Math.round(Number(displays[i].bus)) + ":" + Math.round(level * max / 100))
    }

    return command
}
