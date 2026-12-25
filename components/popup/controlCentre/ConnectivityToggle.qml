
import QtQuick
import "../../animations"

Rectangle {
    id: root

    required property var settings
    required property bool checked
    required property bool available

    signal toggled(bool checked)

    width: root.settings.controlCentreRadioToggleWidth

    height: root.settings.controlCentreRadioToggleHeight

    z: 3
    visible: true
    opacity: 1

    radius: root.settings.capsuleRadius(width, height)

    // ON: accent surface.
    // OFF: elevated surface, distinguishable from OLED background.
    color:
        root.checked
        ? root.settings.islandColors.controlCentre.accent
        : root.settings.islandColors.controlCentre.elevated

    border.width: root.settings.controlCentreRadioToggleBorderWidth

    border.color:
        root.checked
        ? root.settings.islandColors.controlCentre.accent
        : root.settings.islandColors.controlCentre.outline

    antialiasing: true

    ControlCentreColorBehavior on color { settings: root.settings }

    // =================================
    // SWITCH THUMB
    // =================================

    Rectangle {

        z: 1

        width: root.settings.controlCentreRadioToggleThumbSize

        height: width

        y: (root.height - height) / 2

        x:
            root.checked
            ? root.width
                - width
                - root.settings.controlCentreRadioToggleInset
            : root.settings.controlCentreRadioToggleInset

        radius: root.settings.capsuleRadius(width, height)

        color:
            root.checked
            ? root.settings.islandColors.common.textOnAccent
            : root.settings.islandColors.controlCentre.text

        antialiasing: true

        Behavior on x {
            enabled: root.settings.motion.global.motionEnabled && root.settings.motion.controlCentre.enabled

            IslandTransitionAnimation {
                settings: root.settings
                channel: "control-centre"
            }
        }

        ControlCentreColorBehavior on color { settings: root.settings }
    }

    // =================================
    // INTERACTION
    // =================================

    HoverHandler {
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
        enabled: root.available


        onTapped: root.toggled(!root.checked)
    }
}
