import QtQuick
import "../animations"
import "../theme"

// The frame of the six small pills beside the resting island: its surface and
// shadow, when it is there, and its fade. Each pill says with `wanted` whether
// it has something to show and puts its content inside.
Item {
    id: pill

    required property var settings
    required property bool moduleOpen
    required property bool systemTrayReady

    // It has something to show.
    property bool wanted: false

    // The pills go while the Island is open.
    property bool shownNow: pill.wanted && pill.systemTrayReady && !pill.moduleOpen

    readonly property bool pointerHovered: hover.hovered
    property alias pointerShape: hover.cursorShape

    height: pill.settings.systemTrayHeight
    z: 4

    enabled: pill.shownNow
    opacity: pill.shownNow ? 1 : 0

    // Kept while its fade-out runs.
    visible: pill.wanted || opacity > 0.001

    ShellSurface {
        anchors.fill: parent

        settings: pill.settings
        solid: pill.settings.idleColors.surfaceColor
        place: "pill"

        radius: pill.settings.capsuleRadius(width, height)
        border.color: pill.settings.idleColors.outlineColor
    }

    HoverHandler {
        id: hover

        enabled: pill.enabled
        blocking: false
    }

    Behavior on opacity {
        enabled: pill.settings.motion.global.motionEnabled

        IslandTransitionAnimation {
            settings: pill.settings
            channel: "pill"
            durationOverride: pill.settings.systemTrayFadeDuration
        }
    }
}
