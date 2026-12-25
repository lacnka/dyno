import QtQuick
import Quickshell.Io
import Quickshell.Wayland
import "../data/PowerRules.js" as PowerRules

// Settings > Power, the parts that act by themselves:
//   * the automatic power saver (on battery, or below a battery level);
//   * battery notices (low, almost empty, fully charged) through notify-send;
//   * idle actions: lock, screens off (Hyprland DPMS) and sleep, each after
//     its own idle time.
//
// Nothing polls. The power saver and the notices are steps run when UPower
// changes a value; the idle actions use the compositor's idle notification
// (ext-idle-notify through Quickshell's IdleMonitor), and an idle monitor
// exists only while its action is chosen. Everything is off by default.
//
// Pure rules: components/data/PowerRules.js (tests/unit/power-rules.test.cjs).
Item {
    id: root

    // PowerManager (battery, power mode) and the lock and sleep actions.
    property var powerManager: null
    property var systemActions: null
    property var lockScreen: null

    // From the preferences (shell.qml).
    property bool saverOnBattery: false
    property int saverBelow: 0
    property bool lowNotice: false
    property int lowLevel: 15
    property bool fullNotice: false
    property int lockMinutes: 0
    property int screensMinutes: 0
    property int sleepMinutes: 0
    property bool sleepOnBatteryOnly: true

    // While something keeps the computer awake (the Control Centre's Keep
    // awake), no idle action runs.
    property bool keepAwake: false

    // Settings > Power is open: look for hypridle once each time.
    property bool monitoring: false

    // A problem to show on the page ("" when none).
    property string problem: ""
    property bool hypridleRunning: false

    readonly property bool hasBattery: root.powerManager !== null && root.powerManager.batteryAvailable === true
    readonly property string mode: root.powerManager ? root.powerManager.activeMode : "unknown"

    // =================================
    // AUTOMATIC POWER SAVER
    // =================================

    // False until the stored settings are read.
    property bool ready: true

    // The mode from before the saver, kept in the settings: the system keeps the
    // power mode over a restart, so the reason to change it back must be kept too.
    property string saverPrevious: ""
    signal saverPreviousEdited(string mode)
    property bool saverRestored: false

    property var saverState: PowerRules.freshSaver()
    readonly property bool saverActive: root.saverState.auto

    readonly property bool saverWanted: PowerRules.saverWanted({
        available: root.hasBattery,
        onBattery: root.powerManager !== null && root.powerManager.runningOnBattery,
        percent: root.powerManager ? root.powerManager.batteryPercentage : -1,
        onBatteryRule: root.saverOnBattery,
        belowPercent: root.saverBelow
    })

    function saverStep() {
        // Not before the battery and the mode are known.
        if (!root.powerManager || !root.ready || !root.hasBattery || root.mode === "unknown" && !root.saverActive)
            return
        if (!root.saverRestored) {
            root.saverRestored = true
            root.saverState = PowerRules.keptSaver(root.saverPrevious)
        }
        const step = PowerRules.saverStep(root.saverState, root.saverWanted, root.mode)
        root.saverState = step.state
        if (step.state.previous !== root.saverPrevious)
            root.saverPreviousEdited(step.state.previous)
        if (step.setMode !== "") {
            root.powerManager.setMode(step.setMode)
        }
    }

    onReadyChanged: root.saverStep()
    onHasBatteryChanged: root.saverStep()
    onSaverWantedChanged: root.saverStep()
    onModeChanged: root.saverStep()

    // =================================
    // BATTERY NOTICES
    // =================================

    property var noticeState: PowerRules.freshNotices()

    readonly property var noticeInput: ({
        available: root.hasBattery,
        discharging: root.powerManager !== null && root.powerManager.discharging === true,
        percent: root.powerManager ? root.powerManager.batteryPercentage : -1,
        lowEnabled: root.lowNotice,
        level: root.lowLevel,
        fullEnabled: root.fullNotice,
        full: root.powerManager !== null && root.powerManager.fullyCharged === true
    })

    function noticeStep() {
        const step = PowerRules.noticeStep(root.noticeState, root.noticeInput)
        root.noticeState = step.state
        if (step.notify === "low" || step.notify === "critical")
            root.batteryLow()
        if (step.notify !== "")
            root.notify(PowerRules.noticeCommand(step.notify, root.noticeInput.percent,
                root.powerManager ? root.powerManager.batteryTimeText : ""))
    }

    onNoticeInputChanged: root.noticeStep()

    // The low battery notice was just given (the ringtone service plays its tone).
    signal batteryLow()

    function notify(command) {
        if (command.length === 0)
            return
        if (notifier.running) {
            notifier.queued = command
            return
        }
        notifier.command = command
        notifier.running = true
    }

    // A test notice for the page.
    function testNotice() {
        root.notify(PowerRules.noticeCommand("low", root.hasBattery ? root.powerManager.batteryPercentage : 15,
            root.hasBattery ? root.powerManager.batteryTimeText : ""))
    }

    Command {
        id: notifier

        property var queued: []

        stderr: StdioCollector { id: notifierErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 127) {
                root.problem = "notify-send is not installed, so battery notices cannot be shown. It comes with libnotify."
                console.warn("[Power]", root.problem)
            } else if (exitCode !== 0) {
                root.problem = "The battery notice could not be shown: " + (String(notifierErrors.text || "").trim() || "notify-send failed.")
                console.warn("[Power]", root.problem)
            } else {
                root.problem = ""
            }
            if (notifier.queued.length > 0) {
                notifier.command = notifier.queued
                notifier.queued = []
                notifier.running = true
            }
        }
    }

    // =================================
    // IDLE ACTIONS
    // =================================

    readonly property bool idleAllowed: !root.keepAwake

    property bool screensOff: false

    function screens(on) {
        root.screensOff = !on
        screensProcess.command = PowerRules.screensCommand(on)
        screensProcess.running = true
    }

    Command {
        id: screensProcess

        stdout: StdioCollector { id: screensOutput }

        onExited: (exitCode, exitStatus) => {
            const reply = String(screensOutput.text || "").trim()
            if (exitCode !== 0 || /error/i.test(reply)) {
                root.problem = "Hyprland did not turn the screens " + (root.screensOff ? "off" : "on") + (reply !== "" ? ": " + reply : ".")
                console.warn("[Power]", root.problem)
            }
        }
    }

    // Each idle monitor exists only while its action is chosen.
    Loader {
        active: root.lockMinutes > 0 && root.idleAllowed
        sourceComponent: IdleMonitor {
            timeout: root.lockMinutes * 60
            respectInhibitors: true
            onIsIdleChanged: {
                if (!isIdle || (root.lockScreen && root.lockScreen.active))
                    return
                if (root.systemActions)
                    root.systemActions.runAction("lock")
            }
        }
    }

    Loader {
        active: root.screensMinutes > 0 && root.idleAllowed
        sourceComponent: IdleMonitor {
            timeout: root.screensMinutes * 60
            respectInhibitors: true
            onIsIdleChanged: {
                if (isIdle) {
                    root.screens(false)
                } else if (root.screensOff) {
                    root.screens(true)
                }
            }
        }
    }

    Loader {
        active: root.sleepMinutes > 0 && root.idleAllowed
        sourceComponent: IdleMonitor {
            id: sleepMonitor

            timeout: root.sleepMinutes * 60
            respectInhibitors: true
            onIsIdleChanged: sleepMonitor.maybeSleep()

            // The charger may be pulled out while nobody is there.
            readonly property bool onBattery: root.powerManager !== null && root.powerManager.runningOnBattery === true
            onOnBatteryChanged: if (sleepMonitor.onBattery) sleepMonitor.maybeSleep()

            function maybeSleep() {
                if (!sleepMonitor.isIdle)
                    return
                if (!PowerRules.suspendAllowed(root.powerManager && root.powerManager.runningOnBattery, root.sleepOnBatteryOnly, root.hasBattery))
                    return
                if (root.systemActions)
                    root.systemActions.runAction("suspend")
            }
        }
    }

    // Turning an action off while the screens are off brings them back.
    onScreensMinutesChanged: if (root.screensMinutes === 0 && root.screensOff) root.screens(true)
    onIdleAllowedChanged: if (!root.idleAllowed && root.screensOff) root.screens(true)

    // =================================
    // HYPRIDLE (another idle tool)
    // =================================

    onMonitoringChanged: if (root.monitoring) hypridleFinder.running = true

    Command {
        id: hypridleFinder

        command: ["pgrep", "-x", "hypridle"]

        onExited: (exitCode, exitStatus) => root.hypridleRunning = exitCode === 0
    }

    Component.onCompleted: {
        root.saverStep()
        root.noticeStep()
        if (root.monitoring)
            hypridleFinder.running = true
    }
}
