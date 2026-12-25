import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    PageStage {
        settings: root.settings
        mode: "controlcentre"
        on: root.preferences.controlCentreMediaLarge
    }

    SettingsSection {
        settings: root.settings
        heading: "Media"
        icon: "media"
    }

    SettingsToggle {
        settings: root.settings

        title: "Large media card"
        icon: "artwork"
        description: "Show the track artwork as a blurred, darkened background."

        value: root.preferences.controlCentreMediaLarge

        onValueEdited: value =>
            root.preferences.controlCentreMediaLarge = value
    }

    SettingsSection {
        settings: root.settings
        heading: "Stay awake"
        icon: "timer"
    }

    SettingsChoice {
        settings: root.settings

        title: "Caffeine turns itself off after"
        icon: "timer"
        options: [
            { value: "0", label: "Never" },
            { value: "30", label: "30 min" },
            { value: "60", label: "1 hour" },
            { value: "120", label: "2 hours" }
        ]

        value: String(root.preferences.caffeineAutoStopMinutes)

        onValueEdited: nextValue =>
            root.preferences.caffeineAutoStopMinutes = Number(nextValue)
    }

    SettingsSection {
        settings: root.settings
        heading: "Privacy"
        icon: "shield"
    }

    SettingsToggle {
        settings: root.settings

        title: "Record clipboard history"
        icon: "layers"
        description: "Keeps what you copy (text and images) in the Input popup. Password-manager copies are skipped. Turn off to stop recording; existing history stays until you clear it."

        value: root.preferences.clipboardRecordingEnabled

        onValueEdited: value =>
            root.preferences.clipboardRecordingEnabled = value
    }
}
