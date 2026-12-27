import QtQuick
import Quickshell
import Quickshell.Io
import "../data/UpdateModel.js" as UpdateModel

// DynoShell updates (Settings > Updates), R54. All the work is done by
// scripts/dynoshell-update; this service only asks it, at these moments:
//
//   * a few seconds after the shell starts: the status (no network), then
//     "started fine" when an update was just installed, and the daily check
//     when a day has passed (the script skips it on a metered connection);
//   * once a day after that (one timer set to the next due time);
//   * when you press Check now, Update now or Go back.
//
// Nothing is installed without a click. A restart never happens while the
// screen is locked or a full-screen app is open: it waits for that to end.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    required property var preferences
    // The DynoShell lock screen is showing.
    property bool locked: false

    readonly property string channel: UpdateModel.validChannel(root.preferences.updateChannel)
    readonly property bool autoCheck: root.preferences.updateAutoCheck !== false

    property var status: UpdateModel.emptyStatus()
    // "", "check", "install" or "rollback".
    property string busy: ""
    property string error: ""

    // "Update now" was pressed but a lock or full-screen app is in the way.
    property bool restartWaiting: false
    // An app is full screen, bound from FullscreenWatcher.
    property bool fullscreen: false
    readonly property string restartBlock: UpdateModel.restartBlock(root.locked, root.fullscreen)

    readonly property bool attention: UpdateModel.needsAttention(root.status)
    // The version the lock screen reminds of, "" when there is none.
    readonly property string reminder: UpdateModel.reminds(root.status) ? root.status.available.version : ""
    readonly property string headline: UpdateModel.headline(root.status, root.busy)

    // Tests replace the program and the start delays.
    property var program: ["python3", decodeURIComponent(String(Qt.resolvedUrl("../../scripts/dynoshell-update")).replace(/^file:\/\//, ""))]
    property int startDelay: UpdateModel.START_DELAY_MS
    property int startedFineDelay: UpdateModel.STARTED_FINE_MS

    function ask(args, kind) {
        if (query.running)
            return false
        root.busy = kind
        root.error = ""
        query.command = root.program.concat(args)
        query.running = true
        return true
    }

    function refresh() { root.ask(UpdateModel.STATUS_ARGS, "") }

    function checkNow() { root.ask(UpdateModel.checkArgs(root.channel, false), "check") }

    // restart: "now" or "login".
    function installNow(restart) {
        if (!root.status.ready || root.busy !== "")
            return
        if (restart === "login") {
            root.ask(UpdateModel.applyArgs("login"), "install")
            return
        }
        root.restartWaiting = true
        root.tryRestart()
    }

    // "At next login" was pressed and the person thinks better of it.
    function cancelAtLogin() {
        if (root.busy === "")
            root.ask(UpdateModel.applyArgs("never"), "")
    }

    function goBack(index) {
        if (root.busy !== "" || index < 1 || index > root.status.history.length)
            return
        root.busy = "rollback"
        // The shell restarts on the older version, so this must outlive it.
        Quickshell.execDetached(root.program.concat(UpdateModel.rollbackArgs(index)))
    }

    function cancelWaiting() { root.restartWaiting = false }

    // Runs "Update now" once nothing is in the way.
    function tryRestart() {
        // Computed here: in a change handler the restartBlock binding can
        // still hold the old value.
        if (!root.restartWaiting || UpdateModel.restartBlock(root.locked, root.fullscreen) !== "")
            return
        root.restartWaiting = false
        root.busy = "install"
        // The update restarts this shell, so it must outlive it.
        Quickshell.execDetached(root.program.concat(UpdateModel.applyArgs("now")))
    }

    onLockedChanged: root.tryRestart()
    onFullscreenChanged: root.tryRestart()

    readonly property var query: Command {
        stdout: StdioCollector { id: queryOutput }
        stderr: StdioCollector { id: queryErrors }
        onExited: exitCode => {
            const kind = root.busy
            const parsed = UpdateModel.parseStatus(queryOutput.text)
            root.busy = ""
            if (parsed.ok)
                root.status = parsed
            else
                root.error = "The updater did not answer: "
                    + (String(queryErrors.text || "").trim().split("\n").pop() || "exit code " + exitCode)
            root.afterAnswer(kind)
            root.checkChannel()
        }
    }

    // What follows an answer: at start, "started fine" and the jobs it left,
    // then the daily check is planned.
    property bool started: false
    property bool confirmed: false

    function afterAnswer(kind) {
        if (root.started) {
            if (root.status.pending && !root.confirmed) {
                root.confirmed = true
                root.ask(UpdateModel.CONFIRM_ARGS, "")
                return
            }
            root.started = false
            if (root.status.installAtLogin && root.status.ready)
                root.installNow("now")
            else if (root.autoCheck && UpdateModel.isDue(root.status.checkedAt, Date.now())
                     && root.ask(UpdateModel.checkArgs(root.channel, true), "check"))
                return
        }
        root.planDaily()
    }

    function planDaily() {
        if (!root.autoCheck) {
            daily.stop()
            return
        }
        daily.interval = UpdateModel.nextCheckMs(root.status.checkedAt, Date.now())
        daily.restart()
    }

    onAutoCheckChanged: root.planDaily()

    // Another channel was chosen: look there at once, or as soon as the answer
    // that is on its way is in. (Not when the stored settings arrive at start.)
    property bool channelChanged: false
    onChannelChanged: {
        if (!root.status.ok)
            return
        root.channelChanged = true
        root.checkChannel()
    }

    function checkChannel() {
        if (root.channelChanged && root.ask(UpdateModel.checkArgs(root.channel, false), "check"))
            root.channelChanged = false
    }

    Timer {
        interval: Math.max(root.startDelay, root.startedFineDelay)
        running: true
        onTriggered: {
            root.started = true
            root.refresh()
        }
    }

    // Update now and Go back restart the shell. If it is still here after a
    // while, the updater stopped with a problem: show it.
    Timer {
        interval: 90000
        running: root.busy === "install" || root.busy === "rollback"
        onTriggered: {
            root.busy = ""
            root.refresh()
        }
    }

    Timer {
        id: daily
        onTriggered: {
            if (!root.autoCheck)
                return
            // Busy with something else: try again in a minute.
            if (!root.ask(UpdateModel.checkArgs(root.channel, true), "check")) {
                daily.interval = 60000
                daily.restart()
            }
        }
    }
}
