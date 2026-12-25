import QtQuick
import "../animations"
import "../layout/LayoutMath.js" as LayoutMath

Item {
    id: root

    signal surfaceMorphFinished()

    anchors.fill: parent

    required property var island
    required property var surfaceItem

    // =================================
    // MORPH STATE
    // =================================

    property real morphFromWidth: 0
    property real morphFromHeight: 0
    property real morphFromRadius: 0

    property real morphToWidth: 0
    property real morphToHeight: 0
    property real morphToRadius: 0

    property real morphProgress: 1
    onMorphProgressChanged: {
        // Only what a running morph has shown counts: at the moment of opening
        // the last morph, which is complete, still looks like this one.
        if (island.moduleOpen && morphAnimation.running)
            root.revealed = Math.max(root.revealed, root.openingReveal)

        root.updateSystemTrayReveal()
    }
    property bool morphReturningToCompact: false

    // =================================
    // RENDERED PROGRESS
    // =================================

    readonly property real renderedMorphProgress:
        morphReturningToCompact
        ? Math.max(0, Math.min(1 + island.settings.motion.morph.compactOvershootLimit, morphProgress))
        : morphProgress

    // =================================
    // RENDERED CORNER RADIUS
    // =================================

    // Radius follows the existing morph timeline.
    // Clamp overshoot to avoid corner distortion.

    readonly property real renderedRadiusProgress: Math.max(0, Math.min(1, morphProgress))

    readonly property real surfaceRadius: morphFromRadius + (morphToRadius - morphFromRadius) * renderedRadiusProgress

    // =================================
    // MODULE CONTENT REVEAL
    // =================================

    // Content that is there stays: a popup that changes its size while the Island
    // still opens starts another morph, and the modules blinked (R75).
    readonly property real moduleRevealProgress:
        island.moduleOpen ? Math.max(root.openingReveal, root.revealed) : 0

    property real revealed: 0
    readonly property bool opening: island.moduleOpen
    onOpeningChanged: root.revealed = 0

    readonly property real openingReveal: {
        if (!island.moduleOpen)
            return 0

        // Switching between popups keeps the module as it is.
        if (island.contentMode !== "transition")
            return 1

        // Opening straight into a popup morphs to the popup's size; opening
        // the module alone morphs to the module's size. Wait until the morph
        // that was started is the one that belongs to this opening.
        if (
            Math.abs(morphToWidth - island.targetSurfaceWidth) > 0.5
            || Math.abs(morphToHeight - island.targetSurfaceHeight) > 0.5
        )
            return 0

        // Content appears as the surface grows around it (the viewport is
        // clipped to the surface), and is complete when the morph arrives.
        return LayoutMath.revealWindow(morphProgress, island.settings.motion.pill.revealStartProgress)
    }

    // =================================
    // SURFACE GEOMETRY
    // =================================

    readonly property real surfaceWidth: morphFromWidth + (morphToWidth - morphFromWidth) * renderedMorphProgress

    readonly property real surfaceHeight: morphFromHeight + (morphToHeight - morphFromHeight) * renderedMorphProgress

    // =================================
    // SYNCHRONIZATION
    // =================================

    function scheduleSurfaceSync() {
        if (!island.surfaceSyncReady)
            return

        Qt.callLater(root.startSurfaceMorph)
    }

    function surfaceMatchesTarget() {
        return (
            Math.abs(morphToWidth - island.targetSurfaceWidth) <= 0.1
            &&
            Math.abs(morphToHeight - island.targetSurfaceHeight) <= 0.1
            &&
            Math.abs(morphToRadius - island.targetSurfaceRadius) <= 0.1
        )
    }

    // =================================
    // SYSTEM TRAY EARLY REVEAL
    // =================================

    function updateSystemTrayReveal() {
        if (
            !island.systemTrayRevealPending
            || island.moduleOpen
        )
            return

        if (
            morphProgress
            < island.settings.systemTrayRevealProgress
        )
            return

        // Begin revealing before the surface finishes morphing.
        island.systemTrayRevealPending = false
        island.systemTrayReady = true
    }

    // =================================
    // FINISH MORPH
    // =================================

    function finishSurfaceMorph() {
        if (!surfaceMatchesTarget()) {
            scheduleSurfaceSync()
            return
        }

        morphFromWidth = island.targetSurfaceWidth
        morphToWidth = island.targetSurfaceWidth

        morphFromHeight = island.targetSurfaceHeight
        morphToHeight = island.targetSurfaceHeight

        // Lock the completed corner radius before clearing closing states.
        morphFromRadius = island.targetSurfaceRadius
        morphToRadius = island.targetSurfaceRadius

        morphProgress = 1

        morphReturningToCompact = false

        island.clearSettledPopupClosingStates()

        if (island.contentMode === "transition") {
            island.contentMode = island.moduleOpen ? "module" : "idle"
        }

        if (
            !island.moduleOpen
            && island.contentMode === "idle"
        ) {
            // Fallback for reduced motion or skipped morph.
            island.systemTrayRevealPending = false
            island.systemTrayReady = true
        }

        surfaceMorphFinished()
    }

    // =================================
    // SNAP (NO ANIMATION)
    // =================================

    // Jump straight to a geometry. The radius must be set together with
    // width and height: finishSurfaceMorph() compares all three with the
    // island's targets and re-schedules a new morph on any mismatch.
    function snapSurfaceTo(width, height, radius) {
        morphFromWidth = width
        morphToWidth = width

        morphFromHeight = height
        morphToHeight = height

        morphFromRadius = radius
        morphToRadius = radius

        morphProgress = 1

        finishSurfaceMorph()
    }

    // =================================
    // START MORPH
    // =================================

    function startSurfaceMorph() {

        const nextWidth = island.targetSurfaceWidth

        const nextHeight = island.targetSurfaceHeight

        const nextRadius = island.targetSurfaceRadius

        // Capture actual rendered geometry first.
        const currentWidth = surfaceItem.width

        const currentHeight = surfaceItem.height

        const currentRadius = surfaceItem.radius

        // Limit overshoot only when returning to compact.
        morphReturningToCompact =
            nextHeight < currentHeight
            && (
                (island.moduleOpen && nextHeight <= island.settings.moduleHeight + 0.5 && island.anyPopupClosing)
                ||
                (!island.moduleOpen && !island.idleHovered && nextHeight <= island.settings.restingHeight + 0.5)
            )

        // Avoid restarting an identical active transition.
        if (
            morphAnimation.running
            && Math.abs(morphToWidth - nextWidth) < 0.1
            && Math.abs(morphToHeight - nextHeight) < 0.1
            && Math.abs(morphToRadius - nextRadius) < 0.1
        )
            return
        // Stop previous transition before retargeting.
        morphAnimation.stop()

        // No animation needed: reduced motion is active, or the surface
        // already has the target width and height. Snap every dimension,
        // radius included, so finishSurfaceMorph() can confirm the target.
        if (
            !island.settings.motion.global.motionEnabled
            || (
                Math.abs(currentWidth - nextWidth)
                    <= island.settings.motion.morph.geometryEpsilon
                && Math.abs(currentHeight - nextHeight)
                    <= island.settings.motion.morph.geometryEpsilon
            )
        ) {
            snapSurfaceTo(nextWidth, nextHeight, nextRadius)
            return
        }

        // Start from actual current geometry.
        morphFromWidth = currentWidth
        morphFromHeight = currentHeight
        morphFromRadius = currentRadius

        morphToWidth = nextWidth
        morphToHeight = nextHeight
        morphToRadius = nextRadius

        // Restart normalized progress.
        morphProgress = 0

        morphAnimation.from = 0
        morphAnimation.to = 1

        morphAnimation.start()
    }

    // =================================
    // ANIMATION
    // =================================

    IslandMorphAnimation {
        id: morphAnimation

        settings: root.island.settings
        compacting: root.morphReturningToCompact

        target: root
        property: "morphProgress"

        from: 0
        to: 1

        onFinished: root.finishSurfaceMorph()
    }
}