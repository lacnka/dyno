import QtQuick
import "../animations"
import "../layout"

Item {
    id: root

    required property var settings

    property string moduleId: ""
    property url imageSource: ""
    property string label: ""

    // Optional custom glyph; see AdaptivePillContent.iconContent.
    property Component iconContent: null
    property real iconSlotWidth: -1

    readonly property color iconColor: buttonContent.iconTintColor
    readonly property real glyphHeight: buttonContent.geometry.iconSize * 0.92

    property bool tintIcon: true
    property bool active: false

    signal activated(string moduleId)

    readonly property bool highlighted: active || pointerHover.hovered || pointerTap.pressed

    implicitWidth: buttonContent.implicitWidth
    implicitHeight: settings.moduleHeight

    width: implicitWidth
    height: implicitHeight

    // Bring hovered module above neighbouring modules.
    z: root.highlighted ? 1 : 0

    // =================================
    // CONTENT
    // =================================

    AdaptivePillContent {
        id: buttonContent

        settings: root.settings

        x: (root.width - width) / 2
        y: (root.height - height) / 2

        tintEnabled: root.tintIcon

        iconContainerColor: root.settings.pillColors.clearSurfaceColor

        iconTintColor:
            root.highlighted
            ? root.settings.pillColors.activeColor
            : root.settings.pillColors.moduleIconColor

        textColor: root.highlighted ? root.settings.pillColors.activeColor : root.settings.pillColors.moduleLabelColor

        label: root.label
        iconSource: root.imageSource

        iconContent: root.iconContent

        iconSlotWidth: root.iconSlotWidth >= 0 ? root.iconSlotWidth : geometry.iconSize

        iconPlacement: "start"

        fontPixelSize: root.settings.moduleTextFontSize

        fontWeight: root.settings.mediumFontWeight

        maximumWidth: root.settings.adaptivePillMaximumWidth

        // ---------------------------------
        // COLOR MOTION
        // ---------------------------------

        Behavior on iconTintColor {
            enabled: root.settings.motion.global.motionEnabled && root.settings.motion.colors.enabled

            IslandColorAnimation {
                settings: root.settings
                channel: "pill-color"
            }
        }

        Behavior on textColor {
            enabled: root.settings.motion.global.motionEnabled && root.settings.motion.colors.enabled

            IslandColorAnimation {
                settings: root.settings
                channel: "pill-color"
            }
        }

        // ---------------------------------
        // INTERACTION SCALE
        // ---------------------------------

        scale:
            pointerTap.pressed
            ? root.settings.motion.pill.resolvedPressedScale
            : pointerHover.hovered
                ? root.settings.motion.pill.resolvedHoverScale
                : 1.0

        transformOrigin: Item.Center

        Behavior on scale {
            enabled: root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                settings: root.settings

                channel: pointerTap.pressed ? "pill-pressed" : "pill"
            }
        }
    }

    // =================================
    // INTERACTION
    // =================================

    HoverHandler {
        id: pointerHover

        enabled: root.enabled

        blocking: false

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: pointerTap

        enabled: root.enabled


        onTapped: root.activated(root.moduleId)
    }
}