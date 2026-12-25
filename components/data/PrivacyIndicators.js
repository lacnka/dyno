.pragma library

// Pure helpers for the microphone-in-use dot: which `pactl subscribe` events
// matter and whether any app records from a microphone. No I/O; unit-tested
// with Node (tests/unit/privacy-indicators.test.cjs).

var SOURCES_COMMAND = ["pactl", "list", "short", "sources"]
var RECORDERS_COMMAND = ["pactl", "list", "short", "source-outputs"]

// "Event 'new' on source-output #91". A recording stream that starts or stops,
// a source that comes or goes, or a new server (PipeWire restarted).
function isRecorderEvent(line) {
    return /^Event '(new|remove|change)' on (source-output|source|server)(\s|$)/.test(String(line || "").trim())
}

function rows(text) {
    return String(text || "")
        .split("\n")
        .map(function (line) { return line.trim() })
        .filter(function (line) { return line !== "" })
        .map(function (line) { return line.split("\t") })
}

// `pactl list short sources`: "52<TAB>alsa_output.pci-0000.analog-stereo.monitor<TAB>...".
// Returns the indexes of monitor sources (what the speakers play, not a microphone).
function monitorSources(sourcesText) {
    var monitors = {}

    rows(sourcesText).forEach(function (fields) {
        if (fields.length >= 2 && /\.monitor$/.test(fields[1]))
            monitors[fields[0]] = true
    })

    return monitors
}

// `pactl list short source-outputs`: "91<TAB>59<TAB>64<TAB>PipeWire<TAB>float32le 1ch 48000Hz".
// The second field is the source the app records from (R75). Streams from a monitor
// source (audio visualisers, level meters of the speakers) do not count.
function microphoneInUse(sourcesText, recordersText) {
    var monitors = monitorSources(sourcesText)

    return rows(recordersText).some(function (fields) {
        if (fields.length < 4) return false
        return monitors[fields[1]] !== true
    })
}
