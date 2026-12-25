import QtQuick
import "../pill"

// The media waveform as its own small pill, right of the resting island
// (the notification pill goes right of it). Shown while a player is
// present; the bars move only while it plays. A click opens the Control
// Centre with the media controls. It fades out while the pill module is
// open, which shows the player itself.
SidePill {
    id: root

    property bool mediaVisible: false
    property bool mediaPlaying: false

    signal activated()

    readonly property alias waveform: waveform

    wanted: root.mediaVisible
    pointerShape: Qt.PointingHandCursor

    // R59: the waveform's end air equals its air above and below its
    // tallest bars, so the block sits concentric in the capsule.
    readonly property real horizontalPadding: Math.max(0, (root.height - waveform.maxHeight) / 2)

    width: waveform.implicitWidth + root.horizontalPadding * 2

    Waveform {
        id: waveform

        settings: root.settings

        // Exact centre (anchors would snap it to whole pixels).
        x: (root.width - width) / 2
        y: (root.height - height) / 2

        barCount: root.settings.mediaWaveBars
        barWidth: root.settings.mediaWaveBarWidth
        barSpacing: root.settings.mediaWaveBarSpacing
        maxHeight: Math.round(root.height * 0.5)
        restHeight: 2.5

        // The bars stop (and cost nothing) while the pill is hidden.
        playing: root.mediaPlaying && root.shownNow

        color: root.pointerHovered || tap.pressed
            ? root.settings.pillColors.activeColor
            : root.settings.mediaTinted(root.settings.idleColors.clockColor, 1.0)
    }

    TapHandler {
        id: tap

        enabled: root.enabled
        gesturePolicy: TapHandler.ReleaseWithinBounds

        onTapped: root.activated()
    }
}
