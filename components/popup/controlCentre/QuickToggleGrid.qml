
import QtQuick
import "../../data/ControlCentreLayout.js" as ControlCentreLayout

Item {
    id: root

    signal recordingOptionsRequested()
    signal lockRequested()

    required property var settings
    required property var manager

    readonly property var toggleItems: settings.controlCentreQuickToggleItems

    implicitHeight: settings.controlCentreButtonsHeight

    // =================================
    // STATE RESOLUTION
    // =================================

    function isActive(toggleId) {

        switch (toggleId) {

        case "dnd": return manager.quickToggleDndEnabled

        case "caffeine": return manager.quickToggleCaffeineEnabled

        case "recording": return manager.quickToggleRecordingActive

        case "darkmode": return settings.appearanceMode !== "light"

        case "nightlight": return settings.nightLightEnabled

        case "mute": return manager.volumeMuted

        default: return false
        }
    }

    function isBusy(toggleId) {

        switch (toggleId) {

        case "dnd":
            return manager.quickToggleDndBusy

        case "screenshot":
            return manager.quickToggleScreenshotBusy

        case "recording":
            return manager.quickToggleRecordingStopping

        default:
            return false
        }
    }

    // =================================
    // ACTION ROUTING
    // =================================

    function activate(toggleId) {

        switch (toggleId) {

        case "dnd":
            manager.toggleQuickDnd()
            break

        case "caffeine":
            manager.toggleQuickCaffeine()
            break

        case "screenshot":
            manager.captureQuickScreenshot()
            break

        case "recording":
            manager.toggleQuickRecording()
            break

        case "localsend":
            manager.openQuickLocalSend()
            break

        case "darkmode":
            settings.setAppearanceMode(settings.appearanceMode === "light" ? "dark" : "light")
            break

        case "nightlight":
            settings.toggleNightLight()
            break

        case "mute":
            manager.toggleMute()
            break

        case "lock":
            root.lockRequested()
            break

        case "settings":
            manager.settingsRequested("")
            break
        }
    }

    // =================================
    // THE BUTTONS
    // =================================

    readonly property int spacing: settings.controlCentreQuickToggleSpacing
    readonly property int columns: settings.controlCentreQuickToggleGrid.columns
    readonly property real cellWidth: Math.max(0, (root.width - root.spacing * (root.columns - 1)) / root.columns)

    Repeater {
        model: root.toggleItems

        delegate: QuickToggleButton {

            required property var modelData
            required property int index

            readonly property var place: ControlCentreLayout.place(index, root.toggleItems.length)

            objectName: "button-" + modelData.id

            settings: root.settings

            iconName: modelData.icon

            offIconName: modelData.offIcon || ""

            accessibleName: modelData.title

            label: root.settings.controlCentreButtonNames ? modelData.label : ""

            // A shorter last row is centred.
            x: (place.column + place.empty / 2) * (root.cellWidth + root.spacing)
            y: place.row * (root.settings.controlCentreQuickToggleRowHeight + root.spacing)

            width: root.cellWidth

            height: root.settings.controlCentreQuickToggleRowHeight

            active: root.isActive(modelData.id)

            countdown: modelData.id === "recording" ? root.manager.quickToggleRecordingCountdown : 0

            busy: root.isBusy(modelData.id)

            // Re-evaluated when program detection finishes. Without sound there is nothing to mute.
            note: modelData.id === "mute" && !root.manager.volumeAvailable
                ? "The volume cannot be read"
                : root.manager.toggleNote(modelData.id)

            enabled: root.enabled && note === ""

            onActivated: root.activate(modelData.id)

            onContextRequested: {
                if (modelData.id === "recording")
                    root.recordingOptionsRequested()
            }
        }
    }
}
