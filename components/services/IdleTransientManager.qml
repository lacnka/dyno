import QtQuick
import "../data/IdleTransient.js" as IdleTransient

// Live idle states: the level HUD (short-lived: volume / brightness changed)
// and the mini media player (lasts while a track exists, playing or paused).
// The idle surface reads `mode` ("hud" or ""), `mediaVisible` and the matching
// data; nothing else here touches the layout.
QtObject {
    id: root

    required property var settings

    // ControlCentreManager: levels and media.
    required property var source

    // True while the island is closed (idle). Popups never get a HUD.
    property bool idleActive: true

    readonly property bool hudEnabled: settings.idleHudEnabled
    readonly property bool mediaEnabled: settings.idleMediaMiniEnabled

    // =================================
    // PUBLIC STATE
    // =================================

    property bool hudActive: false

    // A track exists (playing or paused): the player stays on the surface.
    readonly property bool mediaActive: IdleTransient.mediaPresent(root.mediaTitle)

    // Cover and waveform on the idle surface and the pill module.
    readonly property bool mediaVisible: root.mediaActive && root.mediaEnabled

    readonly property string mode: root.idleActive ? IdleTransient.pickMode(root.hudActive && root.hudEnabled) : ""

    property var hud: ({ kind: "volume", percent: 0, icon: "volume", label: "" })

    readonly property string mediaTitle: String(source.mediaTrackTitle || "")
    readonly property url mediaArtUrl: source.mediaTrackArtUrl
    readonly property bool mediaPlaying: source.mediaIsPlaying

    // =================================
    // LEVEL CHANGES
    // =================================

    // Nothing is shown during the first seconds: readings settle then.
    property bool armed: false

    readonly property var levelReading: ({
        volume: source.volumeLevel,
        muted: source.volumeMuted,
        brightness: source.brightnessLevel,
        volumeAvailable: source.volumeAvailable,
        output: source.volumeOutput || 0,
        screen: source.brightnessScreen || "",
        brightnessAvailable: source.brightnessAvailable
    })

    property var lastLevels: null

    // One look per event-loop turn (R57): a service sets a reading in steps
    // (value, availability, device), and each step alone looked like a change
    // (the volume HUD at every login). Qt.callLater runs this once per turn.
    onLevelReadingChanged: Qt.callLater(root.checkLevels)

    function checkLevels() {
        const kind = root.armed
            ? IdleTransient.levelChange(root.lastLevels, root.levelReading)
            : ""

        root.lastLevels = root.levelReading

        if (kind === "")
            return

        root.hud = IdleTransient.describeLevel(kind, root.levelReading)
        root.hudActive = true
        hudTimer.restart()
    }

    // =================================
    // TIMERS
    // =================================

    property var hudTimer: Timer {
        id: hudTimer
        interval: 1600
        onTriggered: root.hudActive = false
    }

    // How long the first readings settle before changes count (tests lower it).
    property int armDelay: 3000

    property var armTimer: Timer {
        interval: root.armDelay
        running: true

        onTriggered: {
            root.lastLevels = root.levelReading
            root.armed = true
        }
    }
}
