import QtQuick
import "config"

QtObject {
    property MotionGlobal global: MotionGlobal {}
    property MotionMorph morph: MotionMorph {}
    property MotionPill pill: MotionPill {
        lowResourceMode: global.lowResourceMode
    }
    property MotionPopup popup: MotionPopup {}
    property MotionDialog dialog: MotionDialog {}
    property MotionColor colors: MotionColor {}
    property MotionInputPopup inputPopup: MotionInputPopup {}
    property MotionControlCentre controlCentre: MotionControlCentre {}

    // The base duration of each animation channel, before speed and motion settings.
    readonly property var baseDurations: ({
        "pill": pill.hoverDuration,
        "pill-color": pill.colorDuration,
        "pill-pressed": pill.pressedDuration,
        "popup-reveal": popup.revealDuration,
        "dialog": dialog.revealDuration,
        "dialog-fade": dialog.fadeDuration,
        "color": colors.duration,
        "input-popup": inputPopup.revealDuration,
        "input-popup-fade": inputPopup.fadeDuration,
        "control-centre": controlCentre.revealDuration,
        "control-centre-fade": controlCentre.fadeDuration,
        "control-centre-color": controlCentre.colorDuration
    })

    function durationFor(channel) {
        const base = baseDurations[channel]
        return global.durationFor(base === undefined ? global.defaultDuration : base)
    }

    // Every channel follows the preset's easing; only the gentle spring overshoots.
    function easingFor(channel) {
        return global.resolvedEasing
    }

    function overshootFor(channel) {
        return global.preset === "gentle-spring" ? Math.max(0, Math.min(0.8, morph.bounceIntensity)) : 0
    }
}
