
import QtQuick

Item {
    id: root

    signal recordingOptionsRequested()

    required property var settings
    required property var manager

    readonly property var toggleItems: settings.controlCentreQuickToggleItems

    implicitHeight: settings.controlCentreQuickToggleHeight

    // =================================
    // STATE RESOLUTION
    // =================================

    function isActive(toggleId) {

        switch (toggleId) {

        case "dnd": return manager.quickToggleDndEnabled

        case "caffeine": return manager.quickToggleCaffeineEnabled

        case "recording": return manager.quickToggleRecordingActive

        case "darkmode": return settings.appearanceMode !== "light"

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
        }
    }

    // =================================
    // QUICK TOGGLE ROW
    // =================================

    Row {
        id: toggleRow

        anchors.fill: parent

        spacing: root.settings.controlCentreQuickToggleSpacing

        Repeater {
            model: root.toggleItems

            delegate: QuickToggleButton {

                required property var modelData

                settings: root.settings

                iconName: modelData.icon

                offIconName: modelData.offIcon || ""

                accessibleName: modelData.accessibleName

                width: Math.max( 0, (root.width - toggleRow.spacing * (root.toggleItems.length - 1)) / root.toggleItems.length)

                height: toggleRow.height

                active: root.isActive(modelData.id)

                countdown: modelData.id === "recording" ? root.manager.quickToggleRecordingCountdown : 0

                busy: root.isBusy(modelData.id)

                // Re-evaluated when program detection finishes.
                note: root.manager.toggleNote(modelData.id)

                enabled: root.enabled && note === ""

                onActivated: root.activate(modelData.id)

                onContextRequested: {
                    if (modelData.id === "recording")
                        root.recordingOptionsRequested()
                }
            }
        }
    }
}
