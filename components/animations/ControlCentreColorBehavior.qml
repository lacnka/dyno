import QtQuick

// The Control Centre's colour fade: "Behavior on color" with its channel and motion switches.
Behavior {
    id: root

    required property var settings

    enabled: settings.motion.global.motionEnabled && settings.motion.controlCentre.enabled

    IslandColorAnimation {
        settings: root.settings
        channel: "control-centre-color"
    }
}
