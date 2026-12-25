import QtQuick
import "../theme"
import "../theme/Glass.js" as Glass

SmoothRectangle {
    id: root

    required property var controller

    // A notch hangs from the edge of the screen, and its shadow has no upper
    // end either: it goes on above the edge, out of sight.
    readonly property real shadowRise: root.hang * (root.controller.settings.shadowBottomExtent + root.radius)

    // The Island at rest and the popup it grows into can be clear to a different
    // degree, or the popup solid: it changes on the way from one to the other.
    readonly property var paneSettings: root.controller.settings.glass
    readonly property string place: root.controller.moduleOpen ? "popup" : "island"

    property real clarity: root.paneSettings.opacityOf(root.place)

    Behavior on clarity {
        enabled: root.controller.settings.motion.global.motionEnabled
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    Behavior on glass {
        enabled: root.controller.settings.motion.global.motionEnabled
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    //Global shadow
    GlobalShadow {
        anchors.fill: parent
        anchors.topMargin: -root.shadowRise

        z: -1

        // Glass casts its shadow itself.
        visible: root.controller.settings.shadowSettings.enabled && root.glass <= 0

        shadowSettings: root.controller.settings.shadowSettings

        cornerRadius: root.roundRadius
    }

    // Surface appearance
    color: root.clarity < 1 ? root.paneSettings.pane(root.clarity) : controller.settings.idleColors.surfaceColor
    glass: root.paneSettings.lightOf(root.place)
    pane: root.paneSettings.rim || Glass.PLAIN_RIM
    shade: controller.settings.shadowSettings

    border.width: controller.settings.surfaceOutlineEnabled ? controller.settings.surfaceOutlineWidth : 0

    border.color: controller.settings.idleColors.outlineColor

    // =================================
    // UNIFIED MORPH CORNER RADIUS
    // =================================

    radius: controller.surfaceCornerRadius

    // =================================
    // SHAPE
    // =================================

    smoothness: controller.settings.cornerSmoothness
    hang: controller.settings.notchAmount
}