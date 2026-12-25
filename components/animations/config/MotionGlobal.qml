import QtQuick

QtObject {
    property bool animationsEnabled: true
    property bool reducedMotion: false
    property bool lowResourceMode: false

    property real speed: 1.15
    property string preset: "snappy"

    property int defaultDuration: 120

    readonly property bool motionEnabled: animationsEnabled && !reducedMotion && preset !== "reduced-motion"

    readonly property real resolvedSpeed: Math.max(0.5, Math.min(2.0, speed))

    readonly property int resolvedEasing: {
        switch (preset) {
        case "snappy":
            return Easing.OutCubic

        case "gentle-spring":
            return Easing.OutBack

        case "smooth":
            return Easing.InOutCubic

        default:
            return Easing.OutCubic
        }
    }

    function durationFor(baseDuration) {
        if (!motionEnabled)
            return 0

        let duration = Math.round(baseDuration / resolvedSpeed)

        if (lowResourceMode)
            duration = Math.min(duration, 100)

        return Math.max(1, duration)
    }
}