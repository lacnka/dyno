.pragma library

// Decisions for the live idle states: the level HUD (short-lived: volume or
// brightness changed) and the mini media player (lasts while a track exists).
// Pure and unit-tested; the manager only feeds it readings.

function clampPercent(value) {
    var n = Number(value)

    if (!isFinite(n))
        return 0

    return Math.max(0, Math.min(100, Math.round(n)))
}

// Which level moved between two readings: "volume", "brightness" or "".
// A reading only counts as a baseline once its tool has answered
// (`*Available`), so starting the shell, or a tool appearing late, is silent.
function levelChange(prev, next) {
    if (!prev || !next)
        return ""

    // A new output device (R57) is a new baseline, not a change.
    if (prev.volumeAvailable && next.volumeAvailable
        && (prev.output || 0) === (next.output || 0)
        && (prev.volume !== next.volume || prev.muted !== next.muted))
        return "volume"

    // Another screen leads (a monitor was found or unplugged, R78): the same.
    if (prev.brightnessAvailable && next.brightnessAvailable
        && (prev.screen || "") === (next.screen || "")
        && prev.brightness !== next.brightness)
        return "brightness"

    return ""
}

// What the HUD draws for a kind.
function describeLevel(kind, reading) {
    if (kind === "volume") {
        var muted = reading.muted === true
        var percent = clampPercent(reading.volume)

        return {
            kind: "volume",
            percent: muted ? 0 : percent,
            icon: muted || percent === 0 ? "volume-muted" : "volume",
            label: muted ? "Muted" : percent + "%"
        }
    }

    var level = clampPercent(reading.brightness)

    return { kind: "brightness", percent: level, icon: "brightness", label: level + "%" }
}

// A player has a track (playing or paused) when it reports a title.
function mediaPresent(title) {
    return String(title || "").trim() !== ""
}

// Only the level HUD replaces the idle content. The media player is not a
// mode: its cover and waveform decorate the idle surface (see IdleContent).
function pickMode(hudActive) {
    return hudActive ? "hud" : ""
}
