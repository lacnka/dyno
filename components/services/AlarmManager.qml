import QtQuick
import "../data/Alarms.js" as Alarms

// Alarms, the timer and the stopwatch (R63). All rules live in Alarms.js;
// this keeps the state and rings through SoundManager. One timer waits for
// the next alarm; without an alarm nothing runs. The time asleep does not
// count for such a timer, so it looks at the clock once a minute: an alarm
// rings within a minute of waking (R75). Alarms ring on the lock
// screen too (the ring stops by itself after the set minutes, or with Stop
// or Snooze on the Island after unlocking). Faces that tick (the Island,
// the Calendar popup) run their own timer only while they are shown.
QtObject {
    id: root

    // The saved settings (alarmsJson, alarmSnoozeMinutes) and the sound service.
    property var preferences: null
    property var sounds: null
    property var clock: function () { return Date.now() }

    readonly property var alarms: Alarms.parse(root.preferences ? root.preferences.alarmsJson : "[]")
    readonly property var next: Alarms.soonest(root.alarms, root.plannedAt)
    property real plannedAt: root.clock()

    // ---------------------------------------------------------------- editing

    // Returns "" or the problem in words.
    // An edit first settles what was due under the old list, then checks only from now on: an alarm set at 07:05
    // for 07:00 means tomorrow, not "missed five minutes ago" (it used to ring at once and, if one-off, turn
    // itself off; R67).
    function save(alarm) {
        root.check()
        const r = Alarms.save(root.preferences.alarmsJson, alarm, root.clock())
        if (r.problem === "") {
            root.forget(alarm.id)
            root.preferences.alarmsJson = r.text
            root.checkedTo = root.clock()
        }
        return r.problem
    }

    function remove(id) {
        root.forget(id)
        root.preferences.alarmsJson = Alarms.remove(root.preferences.alarmsJson, id)
    }

    function setOn(id, on) {
        root.check()
        root.forget(id)
        root.writeOn(id, on)
        root.checkedTo = root.clock()
    }

    function writeOn(id, on) {
        root.preferences.alarmsJson = Alarms.setOn(root.preferences.alarmsJson, id, on, root.clock())
    }

    // An alarm that is changed, turned off or removed does not come back from a
    // snooze, and stops if it rings now (R75).
    function forget(id) {
        root.snoozes = root.snoozes.filter(s => s.id !== id)
        root.waiting = root.waiting.filter(w => w.kind !== "alarm" || w.id !== id)
        if (root.ringing && root.ringing.kind === "alarm" && root.ringing.id === id)
            root.dismiss()
        root.plan()
    }

    function snoozedUntil(id) {
        const found = root.snoozes.find(s => s.id === id)
        return found ? found.at : 0
    }

    // ---------------------------------------------------------------- alarms

    // What rings now: { kind: "alarm" | "timer", id, label, tone } or null.
    property var ringing: null
    // What is due while something else rings: it rings once that is answered.
    property var waiting: []
    // Snoozed alarms, the first one first: { id, label, tone, at }.
    property var snoozes: []
    readonly property var snoozed: root.snoozes.length > 0 ? root.snoozes[0] : null
    // The longest wait of one timer.
    readonly property int longestWait: 60000
    // Alarms are checked from here to now.
    property real checkedTo: root.clock()

    function plan() {
        const now = root.clock()
        root.plannedAt = now
        const soon = Alarms.soonest(root.alarms, now)
        // A one-off alarm whose time went by while nothing ran is settled now.
        const late = Alarms.passed(root.alarms, now, now).length > 0
        if (!soon && !root.snoozed && !late) {
            root.alarmTimer.stop()
            return
        }
        const wait = late ? 0 : Math.min(soon ? soon.at - now : Infinity, root.snoozed ? root.snoozed.at - now : Infinity)
        root.alarmTimer.interval = Math.max(500, Math.min(root.longestWait, wait + 250))
        root.alarmTimer.restart()
    }

    function check() {
        const now = root.clock()
        const from = root.checkedTo
        root.checkedTo = now
        // Alarms are always looked at, so a snooze due at the same time does not swallow one (R67). The alarm
        // rings; a snooze due with it is dropped (its alarm rang already, and one ring is enough).
        const due = Alarms.due(root.alarms, from, now)
        const back = root.snoozes.filter(s => s.at <= now)
        if (back.length > 0)
            root.snoozes = root.snoozes.filter(s => s.at > now)
        // A one-off alarm turns itself off once its time came, also when it is
        // too late to ring: it must not ring the next day instead.
        for (const a of Alarms.passed(root.alarms, from, now))
            if (a.days.length === 0)
                root.writeOn(a.id, false)
        for (const a of due.length > 0 ? due : back)
            root.startRing({ kind: "alarm", id: a.id, label: a.label, tone: a.tone })
        root.plan()
    }

    function sameRing(a, b) {
        return a !== null && a.kind === b.kind && a.id === b.id
    }

    function startRing(what) {
        if (root.sameRing(root.ringing, what) || root.waiting.some(w => root.sameRing(w, what)))
            return
        if (root.ringing && root.isHeard(root.ringing)) {
            root.waiting = root.waiting.concat([what])
            return
        }
        // One that makes no sound (its event is off, its tone cannot play) does
        // not keep an alarm quiet: it comes back after it (R75).
        if (root.ringing)
            root.waiting = [root.ringing].concat(root.waiting)
        root.ringing = { kind: what.kind, id: what.id, label: what.label || (what.kind === "timer" ? "Timer" : "Alarm"), tone: what.tone || "" }
        root.ringLimit.restart()
        if (root.sounds)
            root.sounds.ring(root.ringKey(what), what.kind, what.tone || "")
    }

    function ringKey(what) {
        return what.kind === "timer" ? "timer" : "alarm:" + what.id
    }

    function isHeard(what) {
        return !!root.sounds && root.sounds.ringKey === root.ringKey(what)
    }

    function stopSound() {
        if (root.sounds && root.ringing)
            root.sounds.stopRing(root.ringKey(root.ringing))
    }

    // Nobody answers: it ends after the set minutes, whether it can be heard or
    // not, or the next alarm would wait for ever (R75).
    readonly property var ringLimit: Timer {
        interval: Math.max(1, Number(root.preferences ? root.preferences.alarmRingMinutes : 0) || 10) * 60000
        onTriggered: root.dismiss()
    }

    // The ring was answered, or nobody did: the next one that waits.
    function ringOver() {
        root.ringing = null
        root.ringLimit.stop()
        if (root.waiting.length === 0)
            return
        const next = root.waiting[0]
        root.waiting = root.waiting.slice(1)
        root.startRing(next)
    }

    // The timer is used again before its ring had its turn.
    function dropWaitingTimer() {
        root.waiting = root.waiting.filter(w => w.kind !== "timer")
    }

    // Stop: the ring ends; a timer that rang is cleared.
    function dismiss() {
        if (!root.ringing)
            return
        root.stopSound()
        if (root.ringing.kind === "timer")
            root.timer = null
        root.ringOver()
    }

    // Snooze: the alarm rings again after the set minutes; a timer gets one more minute.
    function snooze() {
        const r = root.ringing
        if (!r)
            return
        root.stopSound()
        if (r.kind === "timer") {
            root.timer = Alarms.timerStart(60000, root.clock(), root.timer ? root.timer.label : "")
            root.planTimer()
            root.ringOver()
            return
        }
        const minutes = root.preferences ? Number(root.preferences.alarmSnoozeMinutes || 9) : 9
        const alarm = root.alarms.find(a => a.id === r.id)
        const again = { id: r.id, label: r.label, tone: alarm ? alarm.tone : "", at: root.clock() + minutes * 60000 }
        root.snoozes = root.snoozes.filter(s => s.id !== r.id).concat([again]).sort((a, b) => a.at - b.at)
        root.plan()
        root.ringOver()
    }

    // SoundManager stopped it first (its clock counts sleep): the Island lets go too.
    readonly property var ringEnd: Connections {
        target: root.sounds
        function onRingTimedOut(key) {
            if (root.ringing && key === root.ringKey(root.ringing))
                root.dismiss()
        }
    }

    readonly property var alarmTimer: Timer {
        onTriggered: root.wake()
    }

    // Without an alarm nothing looked at the clock: new ones (an import) count
    // from now, not from the last look (R75).
    onAlarmsChanged: {
        if (!root.alarmTimer.running)
            root.checkedTo = root.clock()
        root.plan()
    }
    // Back from sleep, timers fire late or not at all: a check catches up
    // (Alarms.due skips alarms more than ten minutes late).
    function wake() {
        root.check()
        root.catchUp()
    }

    // Qt's timers do not count time asleep, so a timer or snooze that ran out during sleep would end late by the
    // whole sleep. The Island's timer pill calls this on each tick it shows, and wake() on unlock (R67).
    function catchUp() {
        if (root.snoozed && root.snoozed.at <= root.clock())
            root.check()
        if (root.timer && root.timer.running && !(root.ringing && root.ringing.kind === "timer")
                && Alarms.timerRemaining(root.timer, root.clock()) <= 50)
            root.timerDone()
        else
            root.planTimer()
    }
    Component.onCompleted: root.plan()

    // ---------------------------------------------------------------- timer

    // Alarms.js timer object, or null.
    property var timer: null
    readonly property bool timerRunning: root.timer !== null && root.timer.running

    function startTimer(ms, label) {
        root.dropWaitingTimer()
        root.timer = Alarms.timerStart(ms, root.clock(), label)
        root.planTimer()
    }

    function pauseTimer() {
        root.timer = Alarms.timerPause(root.timer, root.clock())
        root.timerEnd.stop()
    }

    function resumeTimer() {
        root.timer = Alarms.timerResume(root.timer, root.clock())
        root.planTimer()
    }

    function addToTimer(ms) {
        // It has run out and rings: one more minute from now, and quiet.
        if (root.ringing && root.ringing.kind === "timer") {
            root.snooze()
            return
        }
        root.dropWaitingTimer()
        root.timer = Alarms.timerAdd(root.timer, ms, root.clock())
        if (root.timer && root.timer.running)
            root.planTimer()
    }

    function cancelTimer() {
        root.dropWaitingTimer()
        if (root.ringing && root.ringing.kind === "timer")
            root.dismiss()
        root.timer = null
        root.timerEnd.stop()
    }

    function timerRemaining() { return Alarms.timerRemaining(root.timer, root.clock()) }

    function planTimer() {
        root.timerEnd.stop()
        if (!root.timer || !root.timer.running)
            return
        root.timerEnd.interval = Math.max(1, Math.min(root.longestWait, Alarms.timerRemaining(root.timer, root.clock())))
        root.timerEnd.start()
    }

    function timerDone() {
        root.timerEnd.stop()
        root.timer = Alarms.timerPause(root.timer, root.clock())
        root.startRing({ kind: "timer", id: "timer", label: root.timer.label || "Timer" })
    }

    readonly property var timerEnd: Timer {
        onTriggered: {
            if (!root.timer)
                return
            // A clock change or a late timer: wait for the rest.
            const left = Alarms.timerRemaining(root.timer, root.clock())
            if (left > 50) {
                root.planTimer()
                return
            }
            root.timerDone()
        }
    }

    // ---------------------------------------------------------------- stopwatch

    property var stopwatch: null
    readonly property bool stopwatchRunning: root.stopwatch !== null && root.stopwatch.running

    function startStopwatch() { root.stopwatch = Alarms.stopwatchStart(root.stopwatch, root.clock()) }
    function pauseStopwatch() { root.stopwatch = Alarms.stopwatchPause(root.stopwatch, root.clock()) }
    function lap() { root.stopwatch = Alarms.stopwatchLap(root.stopwatch, root.clock()) }
    function resetStopwatch() { root.stopwatch = null }
    function stopwatchElapsed() { return Alarms.stopwatchElapsed(root.stopwatch, root.clock()) }
}
