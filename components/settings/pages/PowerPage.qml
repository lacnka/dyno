import QtQuick
import ".."
import "../../layout"
import "../../data/PowerRules.js" as PowerRules

// Settings > Power: the battery (and other devices' batteries), the power
// mode with its automatic rules, battery notices and what happens when the
// computer is left alone. Battery and mode come from PowerManager (UPower and
// power-profiles-daemon through Quickshell); the rules run in PowerAutomation.
Column {
    id: root

    required property var settings

    // Preferences, PowerManager and PowerAutomation, or null when the window
    // runs without them.
    property var preferences: null
    property var powerManager: null
    property var automation: null

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "battery", label: "Battery" }, { id: "mode", label: "Power mode" }, { id: "notices", label: "Notices" }, { id: "idle", label: "When idle" }]
    property string currentTab: "battery"

    readonly property var colors: root.settings.popupColors.common
    readonly property bool hasService: root.powerManager !== null
    readonly property bool hasPrefs: root.preferences !== null
    readonly property bool hasBattery: root.hasService && root.powerManager.batteryAvailable === true
    readonly property int percentage: root.hasBattery ? Math.max(0, root.powerManager.batteryPercentage) : 0
    readonly property bool modeAvailable: root.hasService && root.powerManager.activeMode !== "unknown"
    readonly property var otherDevices: root.hasService && root.powerManager.otherDevices ? root.powerManager.otherDevices : []

    readonly property int lockMinutes: root.hasPrefs ? root.preferences.idleLockMinutes : 0
    readonly property int screensMinutes: root.hasPrefs ? root.preferences.idleScreensOffMinutes : 0
    readonly property int sleepMinutes: root.hasPrefs ? root.preferences.idleSleepMinutes : 0
    readonly property bool anyIdleAction: root.lockMinutes > 0 || root.screensMinutes > 0 || root.sleepMinutes > 0

    // A line of text inside a card, with the same air as the other rows.
    component Note: Item {
        property alias text: noteText.text
        property alias color: noteText.color

        width: parent ? parent.width : 400
        height: noteText.implicitHeight + 16

        SettingsHint {
            settings: root.settings
            id: noteText
            y: 8
        }
    }

    // =================================
    // BATTERY
    // =================================

    SettingsTabPane {
        tab: "battery"

        // The charge level, large.
        Rectangle {
            readonly property bool boxedByItself: true
            property string title: "Battery status"

            width: parent.width
            height: root.hasBattery ? 112 : 64
            radius: 14
            color: root.colors.surfaceContainer
            border.width: 1
            border.color: root.colors.outlineVariant

            Note {
                visible: !root.hasBattery
                anchors.verticalCenter: parent.verticalCenter
                x: 18
                width: parent.width - 36
                text: "No battery found. This is normal on a desktop computer."
            }

            Row {
                visible: root.hasBattery
                anchors.verticalCenter: parent.verticalCenter
                x: 22
                spacing: 20

                BatteryIcon {
                    anchors.verticalCenter: parent.verticalCenter

                    settings: root.settings
                    height: 56

                    percent: root.hasBattery ? root.percentage : -1
                    charging: root.hasBattery && root.powerManager.batteryStatus === "Charging"
                    lowPower: root.hasBattery && root.powerManager.activeMode === "eco"

                    tintColor: root.colors.text
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        textFormat: Text.PlainText
                        text: root.percentage + "%"
                        color: root.colors.text
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(30)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        textFormat: Text.PlainText
                        text: root.hasBattery
                            ? root.powerManager.batteryStatus + (root.powerManager.batteryTimeText !== root.powerManager.batteryStatus ? "  ·  " + root.powerManager.batteryTimeText : "")
                            : ""
                        color: root.colors.secondaryText
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(12)
                        font.weight: root.settings.normalFontWeight
                    }
                }
            }
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasBattery

            label: "Status"
            icon: "battery"
            value: root.hasBattery ? root.powerManager.batteryStatus : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasBattery

            label: "Time"
            icon: "timer"
            value: root.hasBattery ? root.powerManager.batteryTimeText : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasBattery

            label: "Battery health"
            icon: "heart"
            value: root.hasBattery ? root.powerManager.batteryHealthText : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasBattery

            label: "Energy"
            icon: "bolt"
            value: root.hasBattery ? root.powerManager.batteryEnergyText : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasBattery

            label: "Power flow"
            icon: "bolt"
            value: root.hasBattery ? root.powerManager.batteryRateText : ""
        }

        SettingsSection {
            settings: root.settings
            heading: "Other devices"
            description: "Mice, keyboards, headphones and other things whose battery the system can read."
            icon: "bluetooth"
        }

        Repeater {
            model: root.otherDevices

            SettingsInfoRow {
                required property var modelData

                settings: root.settings
                label: modelData.name
                icon: "battery"
                value: modelData.percent + "%" + (modelData.charging ? ", charging" : "")
                    + (modelData.name !== modelData.kind ? "  ·  " + modelData.kind : "")
            }
        }

        Note {
            visible: root.otherDevices.length === 0
            text: "No other device reports a battery right now."
        }
    }

    // =================================
    // POWER MODE
    // =================================

    SettingsTabPane {
        tab: "mode"

        SettingsChoice {
            settings: root.settings
            visible: root.modeAvailable

            title: "Power mode"
            icon: "power"
            options: root.hasService && root.powerManager.maxModeAvailable
                ? [
                    { value: "eco", label: "Power saver" },
                    { value: "lite", label: "Balanced" },
                    { value: "max", label: "Performance" }
                ]
                : [
                    { value: "eco", label: "Power saver" },
                    { value: "lite", label: "Balanced" }
                ]

            value: root.hasService ? root.powerManager.activeMode : ""

            onValueEdited: nextValue =>
                root.powerManager.setMode(nextValue)
        }

        Note {
            visible: !root.modeAvailable
            text: "The power mode is not available. It needs the power-profiles-daemon service."
        }

        SettingsSection {
            settings: root.settings
            heading: "Automatic power saver"
            description: "Picking another mode by hand always wins until the charger is plugged in again."
            icon: "leaf"
        }

        SettingsToggle {
            settings: root.settings
            enabled: root.hasBattery && root.modeAvailable && root.hasPrefs

            title: "Power saver on battery"
            icon: "battery"
            description: "Turns on Power saver when the charger is unplugged, and the previous mode back when it is plugged in."
            value: root.hasPrefs && root.preferences.powerSaverOnBattery

            onValueEdited: on => root.preferences.powerSaverOnBattery = on
        }

        SettingsDropdown {
            settings: root.settings
            enabled: root.hasBattery && root.modeAvailable && root.hasPrefs

            title: "Power saver below"
            icon: "leaf"
            description: "On battery, turns on Power saver when the charge falls this low."
            options: [{ value: "0", label: "Never" }].concat([10, 15, 20, 25, 30, 40, 50].map(p => ({ value: String(p), label: p + "%" })))
            value: root.hasPrefs ? String(root.preferences.powerSaverBelow) : "0"

            onValueEdited: next => root.preferences.powerSaverBelow = Number(next)
        }

        Note {
            visible: !root.hasBattery
            text: "These rules need a battery."
        }

        Note {
            visible: root.automation !== null && root.automation.saverActive
            text: "Power saver is on because of these rules."
        }
    }

    // =================================
    // NOTICES
    // =================================

    SettingsTabPane {
        tab: "notices"

        SettingsToggle {
            settings: root.settings
            enabled: root.hasPrefs

            title: "Low battery notice"
            icon: "battery"
            description: "A notification when the battery runs low, and another one at " + PowerRules.CRITICAL_PERCENT + "%."
            value: root.hasPrefs && root.preferences.batteryLowNotice

            onValueEdited: on => root.preferences.batteryLowNotice = on
        }

        SettingsSlider {
            settings: root.settings
            enabled: root.hasPrefs && root.preferences.batteryLowNotice

            title: "Notify at"
            icon: "warning"
            unit: "%"
            minimum: PowerRules.LOW_MIN
            maximum: PowerRules.LOW_MAX
            stepSize: 5
            value: root.hasPrefs ? root.preferences.batteryLowLevel : 15

            onValueEdited: next => root.preferences.batteryLowLevel = Math.round(next)
        }

        SettingsToggle {
            settings: root.settings
            enabled: root.hasPrefs

            title: "Fully charged notice"
            icon: "bolt"
            description: "A notification when the battery is full, so the charger can be unplugged."
            value: root.hasPrefs && root.preferences.batteryFullNotice

            onValueEdited: on => root.preferences.batteryFullNotice = on
        }

        Row {
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Send a test notice"
                icon: "notifications"
                enabled: root.automation !== null

                onClicked: root.automation.testNotice()
            }
        }

        Note {
            visible: root.automation !== null && root.automation.problem !== ""
            text: root.automation ? root.automation.problem : ""
            color: root.colors.error
        }

        Note {
            visible: !root.hasBattery
            text: "No battery found, so no notice will come."
        }
    }

    // =================================
    // WHEN IDLE
    // =================================

    SettingsTabPane {
        tab: "idle"

        SettingsTabIntro {
            settings: root.settings
            text: PowerRules.idleSummary(root.lockMinutes, root.screensMinutes, root.sleepMinutes)
        }

        SettingsBanner {
            settings: root.settings
            visible: root.automation !== null && root.automation.hypridleRunning && root.anyIdleAction

            heading: "hypridle is also running"
            detail: "It has its own idle actions. Use either these or hypridle's, or the screen may lock or sleep twice."
        }

        SettingsDropdown {
            settings: root.settings
            enabled: root.hasPrefs

            title: "Lock the screen"
            icon: "lock"
            options: PowerRules.idleOptions("After")
            value: String(root.lockMinutes)

            onValueEdited: next => root.preferences.idleLockMinutes = Number(next)
        }

        SettingsDropdown {
            settings: root.settings
            enabled: root.hasPrefs

            title: "Turn the screens off"
            icon: "display"
            description: "Any key or mouse movement turns them on again."
            options: PowerRules.idleOptions("After")
            value: String(root.screensMinutes)

            onValueEdited: next => root.preferences.idleScreensOffMinutes = Number(next)
        }

        SettingsDropdown {
            settings: root.settings
            enabled: root.hasPrefs

            title: "Go to sleep"
            icon: "moon"
            options: PowerRules.idleOptions("After")
            value: String(root.sleepMinutes)

            onValueEdited: next => root.preferences.idleSleepMinutes = Number(next)
        }

        SettingsToggle {
            settings: root.settings
            enabled: root.hasPrefs && root.sleepMinutes > 0

            title: "Sleep only on battery"
            icon: "battery"
            description: "While the charger is plugged in (or on a desktop computer), the computer stays awake."
            value: root.hasPrefs && root.preferences.idleSleepOnBatteryOnly

            onValueEdited: on => root.preferences.idleSleepOnBatteryOnly = on
        }

        // Lock options have one home: Settings > Lock Screen (R53).
        SettingsMovedLink {
            settings: root.settings
            name: "Lock before sleep"
            page: "lockscreen"
            target: "Lock before sleep"
        }

        Note {
            text: "Video players and games that keep the screen awake are respected. While Keep awake is on in the Control Centre, nothing here happens."
        }
    }
}
