pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "../data/ReminderModel.js" as Reminders

// Reminders of the Calendar popup (R55).
//
// Kept in <config>/reminders.json, apart from settings.json, so profiles,
// imports and Reset never touch them. One timer waits for the next alert
// only (at most a minute: the time asleep does not count for a timer, R75);
// without a reminder nothing runs. An alert is a normal shell
// notification (notify-send) with Snooze and Done buttons; reminders that
// fell due while the computer was off or asleep are shown once, together.
Item {
    id: root

    property string configDirectory: ""

    // Only once the config directory exists (see configPrepare in shell.qml).
    property bool ready: false

    // While locked nothing is checked; unlocking checks at once (the usual
    // way back from sleep, when the timer may be late).
    property bool locked: false

    property string clockFormat: "hh:mm"

    // The time source; tests replace it.
    property var clock: function () { return Date.now() }

    property var list: []
    property bool loaded: false

    // Shown on the Calendar popup when not empty.
    property string problem: ""

    // The file could not be read: it is left alone and nothing is saved.
    property bool saveBlocked: false

    readonly property string filePath:
        root.ready && root.configDirectory !== "" ? root.configDirectory + "/reminders.json" : ""

    function now() {
        return Number(root.clock())
    }

    // ---- what the popup calls -------------------------------------------

    // Adds a reminder, or replaces the one with form.id. Returns "" or what
    // is wrong, in words for the form.
    function save(form) {
        if (root.saveBlocked)
            return root.problem
        if (!root.loaded)
            return "Reminders are still loading. Try again in a moment."
        const result = Reminders.saved(root.list, form, root.now())
        if (result.error === "")
            root.commit(result.list)
        return result.error
    }

    function remove(id) {
        root.commit(Reminders.removed(root.list, id))
    }

    function setDone(id, done) {
        root.commit(Reminders.markedDone(root.list, id, done))
    }

    function snooze(id) {
        root.commit(Reminders.snoozed(root.list, id, root.now()))
    }

    function forDay(date) {
        return Reminders.onDay(root.list, date)
    }

    function dots(year, month) {
        return Reminders.monthDots(root.list, year, month)
    }

    function find(id) {
        const i = Reminders.find(root.list, id)
        return i < 0 ? null : root.list[i]
    }

    // ---- inner workings ---------------------------------------------------

    function commit(next) {
        if (next === root.list)
            return
        root.list = next
        root.write()
        root.plan()
    }

    function write() {
        if (!root.saveBlocked && root.filePath !== "")
            file.setText(Reminders.serialize(root.list))
    }

    function plan() {
        if (!root.loaded || root.locked || root.saveBlocked) {
            waitTimer.stop()
            return
        }
        const wait = Reminders.waitMs(root.list, root.now())
        if (wait === 0) {
            waitTimer.stop()
            return
        }
        waitTimer.interval = wait
        waitTimer.restart()
    }

    function check() {
        if (!root.loaded || root.locked || root.saveBlocked)
            return
        const result = Reminders.collect(root.list, root.now())
        let changed = false
        for (let i = 0; i < result.list.length && !changed; ++i)
            changed = result.list[i] !== root.list[i]
        if (changed) {
            root.list = result.list
            root.write()
        }
        for (const alert of result.show)
            root.notify(Reminders.notifyCommand(alert), alert.id)
        if (result.missed.length > 0)
            root.notify(Reminders.missedCommand(result.missed, root.clockFormat), "")
        root.plan()
    }

    // An alert is about to show (the ringtone service plays its tone).
    signal alerted()
    // Its notification was answered or closed.
    signal alertClosed()

    function notify(command, id) {
        root.alerted()
        const process = notifierTemplate.createObject(root, { command: command, reminderId: id })
        process.running = true
    }

    // The button pressed on a notification.
    function answered(id, action) {
        const r = root.find(id)
        if (r === null)
            return
        if (action === "snooze")
            root.snooze(id)
        else if (action === "done" && r.repeat === "none")
            root.setDone(id, true)
    }

    function loadText(text) {
        const trimmed = String(text || "").trim()
        let ok = trimmed === ""
        if (!ok) {
            try {
                ok = Array.isArray(JSON.parse(trimmed))
            } catch (error) {
                ok = false
            }
        }
        if (!ok) {
            root.saveBlocked = true
            root.problem = "reminders.json could not be read, so reminders are paused and the file is left as it is. "
                + "Fix or remove " + root.filePath + " and restart DynoShell."
            console.warn("[Reminders]", root.problem)
            return
        }
        root.list = Reminders.parse(trimmed === "" ? "[]" : trimmed)
        root.loaded = true
        root.check()
    }

    onLockedChanged: {
        if (root.locked)
            waitTimer.stop()
        else
            root.check()
    }

    Timer {
        id: waitTimer

        repeat: false
        onTriggered: root.check()
    }

    FileView {
        id: file

        path: root.filePath
        atomicWrites: true

        onLoaded: root.loadText(file.text())

        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                root.list = []
                root.loaded = true
                root.plan()
            } else {
                root.loadText("not readable")
            }
        }

        onSaveFailed: error => {
            root.problem = "Reminders could not be saved (" + FileViewError.toString(error) + ")."
            console.warn("[Reminders]", root.problem)
        }

        onSaved: {
            if (root.problem.indexOf("could not be saved") >= 0)
                root.problem = ""
        }
    }

    // One notify-send per alert. --wait keeps it until the notification
    // closes and prints the button pressed, if any.
    Component {
        id: notifierTemplate

        Command {
            id: notifier

            property string reminderId: ""

            stdout: StdioCollector { id: notifierOut }
            stderr: StdioCollector { id: notifierErr }

            onExited: (exitCode, exitStatus) => {
                if (exitCode === 0) {
                    root.alertClosed()
                    if (root.problem.indexOf("notify-send") >= 0 || root.problem.indexOf("could not be shown") >= 0)
                        root.problem = ""
                    if (notifier.reminderId !== "")
                        root.answered(notifier.reminderId, String(notifierOut.text || "").trim())
                } else {
                    root.problem = exitCode === 127
                        ? "notify-send is not installed, so reminders cannot be shown. It comes with libnotify."
                        : "A reminder could not be shown: " + (String(notifierErr.text || "").trim() || "notify-send failed.")
                    console.warn("[Reminders]", root.problem)
                }
                Qt.callLater(() => notifier.destroy())
            }
        }
    }
}
