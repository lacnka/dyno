import QtQuick
import ".."
import "../../data/ControlCentreLayout.js" as ControlCentreLayout

Column {
    id: root

    required property var settings
    required property var preferences

    readonly property var parts: ControlCentreLayout.parts(root.preferences.controlCentreParts)
    readonly property var buttons: ControlCentreLayout.buttons(root.preferences.controlCentreButtons)
    readonly property var otherParts: ControlCentreLayout.others(root.parts, ControlCentreLayout.PARTS)
    readonly property var otherButtons: ControlCentreLayout.others(root.buttons, ControlCentreLayout.BUTTONS)
    readonly property bool changed:
        ControlCentreLayout.write(root.parts) !== ControlCentreLayout.DEFAULT_PARTS
        || ControlCentreLayout.write(root.buttons) !== ControlCentreLayout.DEFAULT_BUTTONS

    // Rows for the lists. The round buttons wear the icons of the Control Centre.
    function rows(list, folder) {
        return list.map(entry => ({ key: entry.id, title: entry.title, subtitle: entry.subtitle, icon: folder + entry.icon }))
    }

    width: parent ? parent.width : 400
    spacing: 18

    PageStage {
        settings: root.settings
        mode: "controlcentre"
        on: root.preferences.controlCentreMediaLarge
    }

    SettingsSection {
        settings: root.settings
        heading: "What it shows"
        icon: "layouts"
    }

    SettingsReorderList {
        objectName: "partList"

        settings: root.settings
        width: root.width
        items: root.rows(root.parts, "")

        onMoveRequested: (id, toIndex) => root.preferences.controlCentreParts = ControlCentreLayout.moved(root.parts, id, toIndex)
        onRemoveRequested: id => root.preferences.controlCentreParts = ControlCentreLayout.removed(root.parts, id)
    }

    Flow {
        width: root.width
        spacing: 8
        visible: root.otherParts.length > 0

        Repeater {
            model: root.otherParts

            delegate: SettingsButton {
                required property var modelData

                objectName: "add-" + modelData.id
                settings: root.settings
                label: "Add " + modelData.title
                icon: modelData.icon

                onClicked: root.preferences.controlCentreParts = ControlCentreLayout.added(root.parts, modelData.id, ControlCentreLayout.PARTS)
            }
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Buttons"
        icon: "controlcentre"
    }

    SettingsHint {
        settings: root.settings
        visible: !root.parts.some(part => part.id === "buttons")
        text: "The buttons are not shown now. Add Buttons above to see them."
    }

    SettingsReorderList {
        objectName: "buttonList"

        settings: root.settings
        width: root.width
        items: root.rows(root.buttons, "control-centre/")

        onMoveRequested: (id, toIndex) => root.preferences.controlCentreButtons = ControlCentreLayout.moved(root.buttons, id, toIndex)
        onRemoveRequested: id => root.preferences.controlCentreButtons = ControlCentreLayout.removed(root.buttons, id)
    }

    Flow {
        width: root.width
        spacing: 8
        visible: root.otherButtons.length > 0

        Repeater {
            model: root.otherButtons

            delegate: SettingsButton {
                required property var modelData

                objectName: "add-" + modelData.id
                settings: root.settings
                label: "Add " + modelData.title
                icon: "control-centre/" + modelData.icon

                onClicked: root.preferences.controlCentreButtons = ControlCentreLayout.added(root.buttons, modelData.id, ControlCentreLayout.BUTTONS)
            }
        }
    }

    SettingsToggle {
        settings: root.settings

        title: "Names under the buttons"
        icon: "text"
        description: "Write what each button does below its icon."

        value: root.preferences.controlCentreButtonNames

        onValueEdited: value =>
            root.preferences.controlCentreButtonNames = value
    }

    SettingsButton {
        objectName: "usualLayout"
        settings: root.settings
        visible: root.changed
        label: "Back to the usual parts and buttons"
        icon: "reset"

        onClicked: {
            root.preferences.controlCentreParts = ControlCentreLayout.DEFAULT_PARTS
            root.preferences.controlCentreButtons = ControlCentreLayout.DEFAULT_BUTTONS
        }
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
