import QtQuick
import Quickshell
import Quickshell.Io
import "../data/MakoConfig.js" as MakoConfig
import "../data/NotificationModel.js" as NotificationModel

QtObject {
    id: root

    // =================================
    // WHO RECEIVES THE NOTIFICATIONS
    // =================================

    // DynoShell does it itself (NotificationDaemon.qml). Only when Mako runs
    // already are they read from there, as before. The name of the one that was
    // found at the start; "none", or "" until that is known.
    property string program: ""
    readonly property bool usesMako: root.program === "mako"
    readonly property bool builtIn: root.program !== "" && !root.usesMako

    readonly property var daemonProbe: Command {
        command: NotificationModel.PROBE_COMMAND
        running: true

        stdout: StdioCollector {
            id: daemonFound
        }

        onExited: root.begin(String(daemonFound.text).trim() || "none")
    }

    readonly property var server: Loader {
        active: root.builtIn
        sourceComponent: NotificationDaemon {}
        // The first look: what is there already raises no banner.
        onLoaded: root.refresh()
    }

    readonly property var serverEvents: Connections {
        target: root.server.item

        function onChanged() {
            root.refreshDebounceTimer.restart()
        }
    }

    function begin(name) {
        if (root.program !== "")
            return

        root.program = name

        if (root.usesMako) {
            root.checkMakoConfig()
            root.applySuppression()
            root.notificationMonitor.running = true
        } else if (name !== "none") {
            console.warn("[NotificationCentre]", name + " receives the notifications. DynoShell does as soon as it is closed.")
        }

        Qt.callLater(root.refresh)
    }

    // =================================
    // NOTIFICATION STATE
    // =================================

    property var notifications: []

    readonly property int notificationCount: notifications.length

    readonly property bool hasNotifications: notificationCount > 0

    // =================================
    // PER-APPLICATION MUTE
    // =================================

    // JSON array of application names, owned by the preferences (bound in
    // shell.qml). A muted application never raises a banner; its history is
    // still listed.
    property string mutedAppsText: "[]"

    signal mutedAppsEdited(string text)
    // A new notification from an app that is not muted (after the first
    // read): the ringtone service decides whether it makes a sound.
    signal arrived(string app)

    function isAppMuted(app) {
        return NotificationModel.isMuted(root.mutedAppsText, app)
    }

    function toggleMuteApp(app) {
        root.mutedAppsEdited(NotificationModel.toggleMuted(root.mutedAppsText, app))
    }

    // =================================
    // DO NOT DISTURB
    // =================================

    // Bound to the Do Not Disturb toggle (manual or scheduled). While it is
    // on, only critical notifications raise a banner; the history still
    // collects everything.
    property bool dndActive: false

    onDndActiveChanged: {
        if (
            root.dndActive
            && root.bannerNotification
            && !NotificationModel.isCritical(root.bannerNotification)
        )
            root.closeBanner()
    }

    // =================================
    // DAEMON BANNER SUPPRESSION
    // =================================

    // The shell draws its own banner. While this is on, the Mako mode
    // "dynoshell" is active; the user's Mako config hides banners in that
    // mode (see docs/MAKO.md), so each notification appears only once.
    property bool suppressDaemonBanners: true

    // On a hot reload the old instance removes the mode while it is being
    // destroyed, which can land after this instance added it. The mode is
    // therefore asserted a second time shortly afterwards (it is idempotent).
    property int suppressionRecheckDelay: 1500

    // =================================
    // MAKO CONFIG CHECK
    // =================================

    // Without the [mode=dynoshell] section in Mako's config the daemon keeps
    // drawing its own banner (the "double banner"). Settings shows this state
    // and can append the missing sections after a backup.
    property string configHome: ""
    property string makoConfigState: "unknown"      // unknown | ok | missing | nofile
    property string makoConfigMissing: ""
    property string makoConfigMessage: ""
    readonly property string makoConfigPath: MakoConfig.configPath(root.configHome)

    function checkMakoConfig() {
        if (!root.usesMako || !root.configHome || makoConfigRead.running)
            return

        makoConfigRead.command = MakoConfig.readCommand(root.makoConfigPath)
        makoConfigRead.running = true
    }

    function installMakoConfig() {
        if (!root.configHome || makoConfigWrite.running || root.makoConfigState === "ok")
            return false

        makoConfigWrite.command = MakoConfig.installCommand(root.makoConfigPath, root.makoConfigMissing)
        makoConfigWrite.running = true

        return true
    }

    property var makoConfigRead: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = MakoConfig.parseRead(this.text)

                root.makoConfigState = parsed.state
                root.makoConfigMissing = parsed.missing
            }
        }
    }

    property var makoConfigWrite: Command {
        stderr: StdioCollector {
            id: makoConfigWriteError
        }

        onExited: (exitCode, exitStatus) => {
            root.makoConfigMessage = exitCode === 0
                ? "Added to " + root.makoConfigPath + " (a backup was kept next to it) and Mako was reloaded."
                : "Could not update the Mako config: "
                    + (String(makoConfigWriteError.text).trim() || "exit code " + exitCode)

            root.checkMakoConfig()
        }
    }

    onConfigHomeChanged: root.checkMakoConfig()

    function applySuppression() {
        Quickshell.execDetached(NotificationModel.suppressCommand(root.suppressDaemonBanners))

        root.planRecheck()
    }

    function planRecheck() {
        if (root.suppressDaemonBanners)
            suppressionRecheck.restart()
        else
            suppressionRecheck.stop()
    }

    property var suppressionRecheck: Timer {
        interval: root.suppressionRecheckDelay
        repeat: false

        onTriggered: {
            if (root.suppressDaemonBanners)
                Quickshell.execDetached(NotificationModel.suppressCommand(true))
        }
    }

    onSuppressDaemonBannersChanged: {
        if (root.usesMako)
            root.applySuppression()
    }

    // =================================
    // NOTIFICATION ACTIONS
    // =================================

    function invokeAction(notificationId, actionKey) {
        if (root.builtIn)
            return root.server.item !== null && root.server.item.invoke(notificationId, String(actionKey))

        const command = NotificationModel.invokeCommand(notificationId, actionKey)

        if (command === null || invokeProcess.running)
            return false

        invokeProcess.command = command
        invokeProcess.running = true

        return true
    }

    // =================================
    // NOTIFICATION BANNER STATE
    // =================================

    property bool initialSnapshotLoaded: false

    property var bannerNotification: null

    property bool bannerVisible: false
    property int bannerAutoHideDelay: 4000

    // Serialized individual dismiss operations.
    property var dismissQueue: []

    property bool refreshQueued: false

    // Bounded recovery for the event-driven D-Bus monitor.
    // Attempts reset only after the monitor delivers real output.
    property int monitorRestartAttempts: 0
    property int monitorMaxRestartAttempts: 3
    property bool monitorRecoveryEnabled: true

    // =================================
    // REFRESH
    // =================================

    function refresh() {
        if (!root.usesMako) {
            if (root.server.item)
                root.take(root.server.item.list())
            return
        }

        if (refreshProcess.running) {
            refreshQueued = true
            return
        }

        refreshProcess.running = true
    }
    
    // =================================
    // BANNER DISMISSAL
    // =================================

    // Closed by hand, not by its time.
    signal bannerPutAway()

    function putBannerAway() {
        root.bannerPutAway()
        root.closeBanner()
    }

    function closeBanner() {

        // Always stop pending auto-hide.
        bannerAutoHideTimer.stop()

        const shown = root.bannerNotification

        root.bannerVisible = false
        root.bannerNotification = null

        if (shown && root.server.item)
            root.server.item.dropTransient(shown.id)
    }

    function clearAll() {
        if (
            !root.hasNotifications
            || clearProcess.running
        )
            return

        root.closeBanner()

        root.dismissQueue = []

        if (root.builtIn) {
            root.server.item.dismissAll()
            return
        }

        clearProcess.running = true
    }

    function dismissNotification(notificationId) {

        const id = Number(notificationId)

        if (!Number.isInteger(id) || id < 0)
            return

        // Hide matching active banner.
        if (
            root.bannerNotification
            && Number(root.bannerNotification.id) === id
        ) {
            root.closeBanner()
        }

        if (root.builtIn) {
            root.server.item.dismiss(id)
            return
        }

        root.dismissQueue = root.dismissQueue.concat([id])

        root.startDismissQueue()
    }

    function startDismissQueue() {

        if (
            dismissProcess.running
            || root.dismissQueue.length === 0
        )
            return

        const id = Number(root.dismissQueue[0])

        root.dismissQueue = root.dismissQueue.slice(1)

        dismissProcess.notificationId = id
        dismissProcess.running = true
    }

    // =================================
    // BANNER AUTO HIDE
    // =================================

    property var bannerAutoHideTimer: Timer {
        interval: root.bannerAutoHideDelay
        repeat: false

        onTriggered: root.closeBanner()
    }

    // =================================
    // CHANGE DEBOUNCE
    // Event-driven, not periodic polling.
    // =================================

    property var refreshDebounceTimer: Timer {
        interval: 80
        repeat: false

        onTriggered: root.refresh()
    }

    // The whole list as it is now, from DynoShell's own server or from Mako.
    function take(list) {
        // Identify newly received notification IDs.
        const previousIds = new Set(root.notifications.map(item => String(item.id)))

        // History: newest first, grouped by application.
        const arranged = NotificationModel.arrange(list)

        const newNotifications = arranged.filter(item => !previousIds.has(String(item.id)))
        // An application may replace its notification: it shows again, without a sound.
        const changed = NotificationModel.changedItems(arranged, root.notifications)

        root.notifications = arranged

        // No banner for the initial snapshot or muted applications.
        const bannerCandidates = NotificationModel.bannerCandidates(
            changed,
            root.mutedAppsText,
            root.dndActive
        )

        if (
            root.initialSnapshotLoaded
            && bannerCandidates.length > 0
        ) {
            // `arranged` is newest first within an application;
            // show the highest id overall.
            root.bannerNotification = bannerCandidates.reduce(
                (latest, item) =>
                    Number(item.id) > Number(latest.id) ? item : latest
            )

            root.bannerVisible = true

            // Restart timeout for every incoming notification.
            root.bannerAutoHideTimer.restart()
        }

        if (root.initialSnapshotLoaded) {
            const audible = NotificationModel.audibleCandidates(newNotifications, root.mutedAppsText)
            if (audible.length > 0)
                root.arrived(String(audible[0].app || ""))
        }

        root.initialSnapshotLoaded = true
    }

    // =================================
    // LIST PROCESS
    // =================================

    property var refreshProcess: Command {

        command: ["makoctl", "list", "-j"]

        stdout: StdioCollector {
            id: notificationListOutput

            onStreamFinished: {
                try {
                    const parsed = JSON.parse(notificationListOutput.text || "[]")

                    if (!Array.isArray(parsed)) {
                        throw new Error("Mako returned an invalid notification list.")
                    }

                    root.take(parsed)

                } catch (error) {

                    console.warn("[NotificationCentre] Parse failed:", error)
                }
            }
        }

        stderr: StdioCollector {
            id: notificationListError
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                console.warn("[NotificationCentre]", String(notificationListError.text || "") || "Unable to retrieve notifications.")
            }

            if (root.refreshQueued) {
                root.refreshQueued = false
                Qt.callLater(root.refresh)
            }
        }
    }

    // =================================
    // CLEAR ALL PROCESS
    // =================================

    property var clearProcess: Command {

        command: ["makoctl", "dismiss", "-a"]

        stderr: StdioCollector {
            id: clearError
        }

        onExited: (exitCode, exitStatus) => {

            if (exitCode !== 0) {

                console.warn("[NotificationCentre:ClearAll]", String(clearError.text || "") || "Unable to clear notifications.")

                return
            }

            root.refreshDebounceTimer.stop()

            root.refresh()
        }
    }

    // =================================
    // ACTION INVOKE PROCESS
    // =================================

    property var invokeProcess: Command {
        stderr: StdioCollector {
            id: invokeError
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                console.warn("[NotificationCentre:Invoke]", String(invokeError.text || "") || "Unable to invoke the notification action.")
            }

            root.refresh()
        }
    }

    // =================================
    // INDIVIDUAL DISMISS PROCESS
    // =================================

    property var dismissProcess: Command {

        property int notificationId: 0

        command: ["makoctl", "dismiss", "-n", String(notificationId)]

        stderr: StdioCollector {
            id: dismissError
        }

        onExited: (exitCode, exitStatus) => {

            if (exitCode !== 0) {

                console.warn("[NotificationCentre]", String(dismissError.text || "") || "Unable to dismiss notification.")
            }

            root.refresh()

            Qt.callLater(root.startDismissQueue)
        }
    }

    // =================================
    // LIVE NOTIFICATION MONITOR
    // =================================

    // Mako was started again (it crashed, or its update restarted it): it
    // forgot its modes, and its ids begin at 1 again.
    signal daemonStarted()

    property int ownerState: 0

    function daemonChanged(owner) {
        root.closeBanner()
        root.notifications = []

        if (owner === "")
            return

        root.refreshDebounceTimer.restart()

        if (!root.suppressDaemonBanners) {
            root.daemonStarted()
            return
        }

        // One after the other: makoctl reads the modes, adds its own and writes
        // them all back, so of two at once one mode is lost (R75).
        root.suppressionProcess.command = NotificationModel.suppressCommand(true)
        root.suppressionProcess.running = true
        root.planRecheck()
    }

    property var suppressionProcess: Command {
        onExited: root.daemonStarted()
    }

    property var notificationMonitor: Command {

        command: [
            "dbus-monitor",
            "--session",
            "type='signal',sender='org.freedesktop.DBus',interface='org.freedesktop.DBus',member='NameOwnerChanged',arg0='org.freedesktop.Notifications'",
            "type='signal',sender='org.freedesktop.Notifications',path='/fr/emersion/Mako',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',arg0='fr.emersion.Mako'"
        ]

        // Started by begin(), and only for Mako.
        running: false

        stdout: SplitParser {
            onRead: data => {
                const line = String(data)

                // Real monitor traffic confirms the process is healthy.
                root.monitorRestartAttempts = 0
                root.notificationMonitorRestartTimer.stop()

                if (line.includes("member=PropertiesChanged"))
                    root.refreshDebounceTimer.restart()

                const said = NotificationModel.ownerLine(root.ownerState, line)
                root.ownerState = said.state
                if (said.owner !== null)
                    root.daemonChanged(said.owner)
            }
        }

        stderr: SplitParser {
            onRead: data => {
                console.warn("[NotificationCentre:DBus]", data)
            }
        }

        onExited: (exitCode, exitStatus) => {

            root.refreshDebounceTimer.stop()

            if (!root.monitorRecoveryEnabled)
                return

            root.refresh()

            if (root.monitorRestartAttempts >= root.monitorMaxRestartAttempts) {
                console.warn("[NotificationCentre:DBus]", "Notification D-Bus monitor stopped after " + root.monitorMaxRestartAttempts + " recovery attempts. Check dbus-monitor availability.")

                return
            }

            root.monitorRestartAttempts++

            // Exponential backoff: 1s, 2s, 4s. Bounded to three attempts.
            root.notificationMonitorRestartTimer.interval =
                Math.min(1000 * Math.pow(2, root.monitorRestartAttempts - 1), 4000)

            if (exitCode !== 0) {
                console.warn("[NotificationCentre:DBus]", "Notification D-Bus monitor exited with code " + exitCode + ". Retry " + root.monitorRestartAttempts + "/" + root.monitorMaxRestartAttempts + ".")
            }

            root.notificationMonitorRestartTimer.restart()
        }
    }

    // =================================
    // DBUS MONITOR RECOVERY
    // =================================

    property var notificationMonitorRestartTimer: Timer {

        interval: 1000

        repeat: false

        onTriggered: {
            if (
                root.monitorRecoveryEnabled
                && !root.notificationMonitor.running
                && root.monitorRestartAttempts <= root.monitorMaxRestartAttempts
            ) {
                console.info(
                    "[NotificationCentre:DBus]",
                    "Restarting notification monitor (attempt ",
                    root.monitorRestartAttempts,
                    ")."
                )

                root.notificationMonitor.running = true
            }
        }
    }

    // =================================
    // THE END
    // =================================

    Component.onDestruction: {
        // Give the banners back to Mako when the shell exits.
        if (root.usesMako)
            Quickshell.execDetached(NotificationModel.suppressCommand(false))

        root.suppressionRecheck.stop()
        root.monitorRecoveryEnabled = false
        root.notificationMonitorRestartTimer.stop()
        root.bannerAutoHideTimer.stop()
        root.refreshDebounceTimer.stop()
    }
}