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

    // Out of sight while the Island rests (Island.pillsTucked).
    property bool tucked: false

    // The pills go while the Island is open.
    property bool shownNow: pill.wanted && pill.systemTrayReady && !pill.moduleOpen && !pill.tucked

    // It keeps its place in the row while it fades out to be tucked away.
    readonly property bool placed: pill.enabled || (pill.tucked && pill.wanted)

    // Tucked away towards the island: 1 from its left side, -1 from its right.
    property int inward: 0

    readonly property bool pointerHovered: hover.hovered
    property alias pointerShape: hover.cursorShape

    height: pill.settings.systemTrayHeight
    z: 4

    enabled: pill.shownNow
    opacity: pill.shownNow ? 1 : 0

    // Kept while its fade-out runs.
    visible: (pill.wanted && !pill.tucked) || opacity > 0.001

    transform: Translate { x: pill.tucked || pill.shownNow ? (1 - pill.opacity) * pill.inward * pill.height * 0.6 : 0 }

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
