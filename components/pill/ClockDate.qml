
import QtQuick
import "../animations"

Item {
    id: root

    // =================================
    // PROPERTIES
    // =================================

    required property var settings
    required property var timeSource

    // Active popup state.
    property bool active: false

    signal activated()

    // Combined interaction state.
    readonly property bool highlighted: root.active || pointerHover.hovered || pointerTap.pressed

    // =================================
    // DIMENSIONS
    // =================================

    implicitWidth: clockDateRow.implicitWidth + settings.moduleItemPadding * 2

    implicitHeight: settings.moduleHeight

    width: implicitWidth
    height: implicitHeight

    z: root.highlighted ? 1 : 0

    // =================================
    // CLOCK & DATE CONTENT
    // =================================

    Row {
        id: clockDateRow

        anchors.centerIn: parent

        spacing: root.settings.moduleSpacing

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

        // ---------------------------------
        // CLOCK
        // ---------------------------------

        Text {
            textFormat: Text.PlainText
            text: Qt.formatDateTime(root.timeSource.date, root.settings.moduleClockFormat)

            color: root.highlighted ? root.settings.pillColors.activeColor : root.settings.pillColors.moduleClockColor

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.moduleClockFontSize
            font.weight: root.settings.mediumFontWeight
            font.letterSpacing: root.settings.letterSpacing
            font.features: { "tnum": 1 }

            anchors.verticalCenter: parent.verticalCenter

            Behavior on color {
                enabled: root.settings.motion.global.motionEnabled && root.settings.motion.colors.enabled

                IslandColorAnimation {
                    settings: root.settings
                    channel: "pill-color"
                }
            }
        }

        // ---------------------------------
        // DATE
        // ---------------------------------

        Text {
            textFormat: Text.PlainText
            text: Qt.formatDateTime(root.timeSource.date, root.settings.moduleDateFormat)

            color:
                root.highlighted
                ? root.settings.pillColors.activeColor
                : root.settings.glass.on ? root.settings.islandDateColor : root.settings.pillColors.moduleSecondaryColor

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.moduleDateFontSize
            font.weight: root.settings.normalFontWeight
            font.letterSpacing: root.settings.letterSpacing

            anchors.verticalCenter: parent.verticalCenter

            Behavior on color {
                enabled: root.settings.motion.global.motionEnabled && root.settings.motion.colors.enabled

                IslandColorAnimation {
                    settings: root.settings
                    channel: "pill-color"
                }
            }
        }
    }

    // =================================
    // INTERACTION
    // =================================

    HoverHandler {
        id: pointerHover

        blocking: false

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: pointerTap

        enabled: root.enabled


        onTapped: root.activated()
    }
}
