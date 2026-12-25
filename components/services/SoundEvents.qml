import QtQuick

// Which event of the shell makes which sound. SoundManager decides whether it
// is heard. The first reads after the start are no events: `sounds.armed`.
QtObject {
    id: root

    // SoundManager.
    required property var sounds

    required property var notifications
    required property var reminders
    required property var power
    required property var automation
    required property var toggles
    required property var lockScreen
    required property var levels
    required property var updates

    // Taps in the interface (off by default): a soft one as a popup opens or
    // closes.
    property bool popupOpen: false
    property bool tapsWanted: false

    onPopupOpenChanged: if (root.tapsWanted) root.sounds.play("ui-click")

    // The volume last heard (-1: not watched), so a first read is no tick.
    property int heardVolume: -1

    readonly property list<QtObject> wiring: [
        Connections {
            target: root.notifications
            function onArrived(app) { root.sounds.play("notification", app) }
            function onBannerPutAway() { root.sounds.stopRing("reminder") }
        },
        Connections {
            target: root.reminders
            function onAlerted() { root.sounds.ringForReminder() }
            // Answered: a long ringtone does not play on (R75).
            function onAlertClosed() { root.sounds.stopRing("reminder") }
        },
        Connections {
            target: root.automation
            function onBatteryLow() { root.sounds.play("battery-low") }
        },
        Connections {
            target: root.power
            function onRunningOnBatteryChanged() {
                if (root.sounds.armed && root.power.batteryAvailable)
                    root.sounds.play(root.power.runningOnBattery ? "charger-off" : "charger-on")
            }
        },
        Connections {
            target: root.toggles
            function onScreenshotTaken() { root.sounds.play("screenshot") }
        },
        Connections {
            target: root.lockScreen
            function onPhaseChanged() {
                if (root.lockScreen.phase === "locking") {
                    root.sounds.stopRing("reminder")
                    root.sounds.play("lock")
                } else if (root.lockScreen.phase === "unlocking") {
                    root.sounds.play("unlock")
                }
            }
            function onFailuresChanged() {
                if (root.lockScreen.failures > 0)
                    root.sounds.play("wrong-password")
            }
        },
        Connections {
            target: root.levels
            function onVolumeChanged() {
                // A new output device's own volume is no change of the user's: no tick (R67).
                if (root.sounds.armed && root.heardVolume >= 0 && root.levels.volume !== root.heardVolume && !root.levels.volumeFromSwitch)
                    root.sounds.play("volume")

                root.heardVolume = root.levels.monitoring ? root.levels.volume : -1
            }
            function onMonitoringChanged() {
                if (!root.levels.monitoring)
                    root.heardVolume = -1
            }
        },
        Connections {
            target: root.updates
            function onAttentionChanged() {
                if (root.sounds.armed && root.updates.attention)
                    root.sounds.play("update-ready")
            }
        }
    ]
}
