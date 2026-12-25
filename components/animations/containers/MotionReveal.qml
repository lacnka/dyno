
import QtQuick
import "../behaviors"

Item {
    id: root

    // All child components belong to this motion group.
    default property alias contentData: contentLayer.data

    required property var settings

    // Motion state.
    property bool active: false

    // Supported profiles:
    // popup, dialog, input-popup, control-centre
    property string profile: "popup"
    signal transitionFinished(bool isActive)
    property bool transitionReported: true

    // Tracks animations outside the content layer,
    // such as dialog backdrops.
    property bool externalTransitionRunning: false

    // Optional closing duration.
    // -1 keeps the original profile duration.
    property int closingDurationOverride: -1

    // =========================================
    // PROFILE RESOLUTION
    // =========================================

    readonly property string geometryChannel:
        profile === "input-popup" ? "input-popup"
        : profile === "dialog" ? "dialog"
        : profile === "control-centre" ? "control-centre"
        : "popup-reveal"

    readonly property string opacityChannel:
        profile === "input-popup" ? "input-popup-fade"
        : profile === "dialog" ? "dialog-fade"
        : profile === "control-centre" ? "control-centre-fade"
        : "popup-reveal"

    // Scale when content is inactive.
    readonly property real closedScale: {
        switch (profile) {
        case "input-popup":
            return settings.motion.inputPopup.startScale

        case "dialog":
            return settings.motion.dialog.startScale

        case "control-centre":
            return settings.motion.controlCentre.revealScale

        default:
            return settings.motion.popup.revealScale
        }
    }

    // Vertical offset when content is inactive.
    readonly property real closedOffsetY: {
        switch (profile) {
        case "input-popup":
            return settings.motion.inputPopup.offsetY

        case "dialog":
            return settings.motion.dialog.offsetY

        case "control-centre":
            return settings.motion.controlCentre.revealOffsetY

        default:
            return settings.motion.popup.revealOffsetY
        }
    }

    // Global and profile-specific motion switches.
    readonly property bool motionEnabled:
        settings.motion.global.motionEnabled
        && (profile !== "input-popup" || settings.motion.inputPopup.enabled)
        && (profile !== "control-centre" || settings.motion.controlCentre.enabled)

    onActiveChanged: {
        transitionReported = false
        scheduleTransitionReport()
    }

    onExternalTransitionRunningChanged: {
        scheduleTransitionReport()
    }

    // Schedule a single completion check per event-loop cycle.
    property bool transitionReportQueued: false

    function scheduleTransitionReport() {

        if (transitionReportQueued)
            return

        transitionReportQueued = true

        Qt.callLater(() => {

            transitionReportQueued = false

            root.reportTransitionFinished()
        })
    }

    function reportTransitionFinished() {

        if (transitionReported)
            return

        const targetScale = active ? 1 : closedScale

        const targetY = active ? 0 : closedOffsetY

        const targetOpacity = active ? 1 : 0

        // Wait for all properties to reach their targets.
        if (
            Math.abs(contentLayer.scale - targetScale) > 0.0001
            || Math.abs(contentLayer.y - targetY) > 0.01
            || Math.abs(contentLayer.opacity - targetOpacity) > 0.0001
        )
            return

        // Wait until every animation has stopped.
        // Wait until all internal and external animations stop.
        if (
            externalTransitionRunning
            || yMotion.running
            || opacityMotion.running
            || scaleMotion.running
        )
            return

        transitionReported = true

        transitionFinished(active)
    }

    // =========================================
    // CONTENT LAYER
    // =========================================

    Item {
        id: contentLayer

        x: 0

        y: root.active ? 0 : root.closedOffsetY

        width: root.width
        height: root.height

        enabled: root.active

        opacity: root.active ? 1 : 0

        scale: root.active ? 1 : root.closedScale

        transformOrigin: Item.Center

        onYChanged: root.scheduleTransitionReport()

        onOpacityChanged: root.scheduleTransitionReport()

        onScaleChanged: root.scheduleTransitionReport()

        // -------------------------------------
        // POSITION
        // -------------------------------------

        Behavior on y {
            enabled: root.motionEnabled

            TimedMotionAnimation {
                id: yMotion

                durationOverride: !root.active && root.closingDurationOverride >= 0 ? root.closingDurationOverride : -1

                motion: root.settings.motion
                channel: root.geometryChannel

                onRunningChanged: {
                    if (!running)
                        root.scheduleTransitionReport()
                }
            }
        }

        // -------------------------------------
        // OPACITY
        // -------------------------------------

        Behavior on opacity {
            enabled: root.motionEnabled

            TimedMotionAnimation {
                id: opacityMotion

                durationOverride: !root.active && root.closingDurationOverride >= 0 ? root.closingDurationOverride : -1

                motion: root.settings.motion
                channel: root.opacityChannel

                onRunningChanged: {
                    if (!running)
                        root.scheduleTransitionReport()
                }
            }
        }

        // -------------------------------------
        // SCALE
        // -------------------------------------

       Behavior on scale {
            enabled: root.motionEnabled

            TimedMotionAnimation {
                id: scaleMotion

                durationOverride: !root.active && root.closingDurationOverride >= 0 ? root.closingDurationOverride : -1

                motion: root.settings.motion
                channel: root.geometryChannel

                onRunningChanged: {
                    if (!running)
                        root.scheduleTransitionReport()
                }
            }
        }
    }
}
