import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../data/LockScreen.js" as LockScreen
import "../data/LockMotion.js" as LockMotion

// DynoShell's own lock screen (Settings > Lock Screen, on by default).
//
//   * The lock is the compositor's session lock (ext-session-lock-v1 through
//     Quickshell's WlSessionLock): while it holds, no other window is shown or
//     gets input. If DynoShell stops while locked, the screen stays locked.
//   * The password is checked by PAM (Quickshell's PamContext, the system's
//     "login" configuration in /etc/pam.d). The typed text is handed to PAM
//     and forgotten; it is never stored, logged or put on a command line.
//   * Before locking, Hyprland is told to accept a new lock if this one's
//     program dies (misc:allow_session_lock_restore), and a small state file in
//     $XDG_RUNTIME_DIR remembers the lock, so a restarted DynoShell locks again
//     at once instead of leaving Hyprland's "lock screen died" screen.
//
// The surfaces (components/lock/) only draw `phase`; every decision is here and
// in LockScreen.js.
QtObject {
    id: root

    // =================================
    // INPUTS
    // =================================

    // Settings > Lock Screen > Use DynoShell lock screen.
    property bool enabled: false

    // Runs the configured lock command (hyprlock) while this lock is off.
    property var systemActions: null

    // The WlSessionLockSurface component, injected by shell.qml (visual code
    // stays out of services). Set once, before the first lock.
    property Component surfaceComponent: null

    property bool motionEnabled: true

    // The Island on its screen ({x, y, w, h, r}), filled in by the shell on
    // aboutToLock: where it is when the lock starts (perhaps an open popup) and
    // its resting shape, which the lock pill replaces and grows back into.
    property var islandStart: ({ x: 0, y: 0, w: 0, h: 0, r: 0 })
    property var islandGeometry: ({ x: 0, y: 0, w: 0, h: 0, r: 0 })
    property string islandScreenName: ""

    property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || ""
    property string userName: Quickshell.env("USER") || ""
    property string homeDirectory: Quickshell.env("HOME") || ""

    // Limits. A PAM stack may wait for a fingerprint first, so the limit is
    // generous; a hung check is ended and the field is usable again.
    property int checkTimeoutMs: 60000
    property int commandTimeoutMs: 8000

    // =================================
    // STATE
    // =================================

    property string phase: "unlocked"
    readonly property bool active: LockScreen.isLockedPhase(phase)
    readonly property bool acceptsInput: LockScreen.acceptsInput(phase)

    // The compositor confirmed that every screen is covered.
    readonly property bool secure: sessionLock.secure

    property string fullName: userName
    readonly property string avatarPath: homeDirectory !== "" ? homeDirectory + "/.face" : ""

    // file:// URL of ~/.face, or "" while it does not exist (then the
    // initials are shown, without a warning about a missing image).
    property bool avatarFound: false
    readonly property string avatarSource: avatarFound && avatarPath !== "" ? "file://" + avatarPath : ""

    // Line under the password field (a system message or our own text).
    property string message: ""
    property bool messageIsError: false

    // What PAM asks for (shown as the field's placeholder).
    property string prompt: ""

    // Raised after every wrong password; the surfaces shake on change.
    property int failures: 0

    property string lastError: ""

    readonly property int lockMs: motionEnabled ? LockMotion.LOCK_MS : 0
    readonly property int unlockMs: motionEnabled ? LockMotion.UNLOCK_MS : 0

    readonly property string stateFilePath: LockScreen.stateFilePath(runtimeDir)

    // Emitted right before the lock is taken: the shell closes its popups and
    // fills in islandGeometry.
    signal aboutToLock()

    // The desktop behind the lock is a still copy taken as the lock starts, so
    // an open popup (Control Centre > Lock) would stay in it. While the shell
    // says the island is open or still moving (islandBusy), lock() first asks
    // it to close (prepareToLock), waits until it has settled and one more
    // short moment for the screen to show it, then locks. It never waits more
    // than prepareTimeoutMs: locking matters more than the picture.
    signal prepareToLock()

    property bool islandBusy: false
    property int prepareTimeoutMs: 1500
    property int settleFrameMs: 120
    property bool preparing: false

    // Takes a still picture of every screen just before the lock
    // (components/lock/LockBackdropCapture, injected by shell.qml: visual
    // code stays out of services). The lock surfaces draw it from their very
    // first frame; Hyprland draws black under a lock surface once all of them
    // have drawn once, so a copy that came a frame later showed as a black
    // flash. Without it, or when it fails or takes longer than
    // captureTimeoutMs, each surface copies its screen itself (as before).
    property var backdropCapture: null
    property int captureTimeoutMs: 600
    property bool capturing: false

    // The rest of the top bar around the Island ({x, y, w, h}: the Island, the
    // tray bubble, the notification pill), filled in by the shell on
    // aboutToLock. The desktop copy still shows them; the lock screen covers
    // this area so they do not stay as a smudge under the blur.
    property var islandCoverArea: ({ x: 0, y: 0, w: 0, h: 0 })

    // =================================
    // ACTIONS
    // =================================

    // Locks the session. With this lock screen off, runs the configured lock
    // command instead (Control Centre > Lock, the "lock" shortcut).
    function lock() {
        if (!root.enabled)
            return root.systemActions ? root.systemActions.runAction("lock") : false

        if (root.phase !== "unlocked" || root.preparing || root.capturing)
            return true

        if (!root.islandBusy)
            return root.captureThenLock()

        root.preparing = true
        root.lastError = ""
        root.prepareToLock()
        prepareTimeout.restart()
        root.checkPrepared()

        return true
    }

    function checkPrepared() {
        if (!root.preparing)
            return

        if (root.islandBusy)
            settleFrameTimer.stop()
        else if (!settleFrameTimer.running)
            settleFrameTimer.restart()
    }

    function finishPrepare() {
        if (!root.preparing)
            return

        root.preparing = false
        settleFrameTimer.stop()
        prepareTimeout.stop()
        root.captureThenLock()
    }

    // Pictures of the screens first (see backdropCapture), then the lock.
    function captureThenLock() {
        if (!root.backdropCapture)
            return root.startLock(true)

        // Set first: the picture may be finished before capture() returns.
        root.capturing = true
        captureTimeout.restart()

        let started = false

        try {
            started = root.backdropCapture.capture()
        } catch (error) {
            console.warn("[LockScreen] Could not copy the screens:", error)
        }

        if (!started) {
            root.capturing = false
            captureTimeout.stop()
            return root.startLock(true)
        }

        return true
    }

    function finishCapture(timedOut) {
        if (!root.capturing)
            return

        root.capturing = false
        captureTimeout.stop()

        if (timedOut) {
            console.warn("[LockScreen] The copy of the screens took too long; locking without it.")
            root.backdropCapture.cancel()
        }

        root.startLock(true)
    }

    // The picture of `screenName` taken for this lock, or "" (the surface
    // then copies its screen itself). Depends on nothing that changes while a
    // surface is shown, so a surface reads it once.
    function backdropUrl(screenName) {
        if (!root.backdropCapture)
            return ""

        return root.backdropCapture.urlFor(screenName)
    }

    function dropPictures() {
        if (root.backdropCapture)
            root.backdropCapture.clear()
    }

    property var captureWatch: Connections {
        target: root.backdropCapture
        ignoreUnknownSignals: true

        function onFinished(complete) {
            root.finishCapture(false)
        }
    }

    onIslandBusyChanged: root.checkPrepared()

    function startLock(announce) {
        if (root.phase !== "unlocked")
            return true

        if (!root.surfaceComponent) {
            root.lastError = "The lock screen is not ready."
            console.warn("[LockScreen]", root.lastError)
            root.dropPictures()
            return false
        }

        if (announce)
            root.aboutToLock()

        root.lastError = ""
        root.message = ""
        root.messageIsError = false
        root.prompt = ""
        root.failures = 0
        root.pendingResponse = null

        root.allowRestore()
        root.readFullName()

        // A picture added since the last lock is found now.
        if (root.avatarPath !== "")
            avatarFile.reload()

        root.phase = LockScreen.transition(root.phase, "lock")
        sessionLock.locked = true

        if (!sessionLock.locked) {
            // Another program holds the lock, or the compositor refused.
            root.phase = LockScreen.transition(root.phase, "lost")
            root.dropPictures()
            root.lastError = "The screen could not be locked (is another lock screen running?)."
            console.warn("[LockScreen]", root.lastError)
            return false
        }

        root.writeState(true)
        shownTimer.interval = Math.max(1, root.lockMs)
        shownTimer.restart()
        root.startPam()

        return true
    }

    // Sends the typed password. Returns false when it cannot be taken now.
    function submit(text) {
        if (!root.acceptsInput)
            return false

        const response = String(text === undefined || text === null ? "" : text)

        root.phase = LockScreen.transition(root.phase, "submit")
        root.message = ""
        root.messageIsError = false
        checkTimer.restart()

        if (pam.active && pam.responseRequired) {
            pam.respond(response)
            return true
        }

        // PAM is not asking yet (or is not running): answer as soon as it asks.
        root.pendingResponse = response

        if (!pam.active && !root.startPam()) {
            root.pendingResponse = null
            root.finishCheck("start-failed", "")
        }

        return true
    }

    // Sleep / Restart / Shut Down from the lock screen. A refusal, or a
    // command that fails later, is shown under the password field.
    function runPowerAction(id) {
        if (!root.active || LockScreen.powerAction(id) === null || !root.systemActions)
            return false

        if (root.systemActions.runAction(id))
            return true

        root.showPowerError(id, root.systemActions.lastError)
        return false
    }

    function showPowerError(id, details) {
        const action = LockScreen.powerAction(id)
        const text = String(details || "").trim()

        root.message = (action ? action.label : "The action") + " did not work"
            + (text !== "" ? ": " + text : ".")
        root.messageIsError = true
    }

    // =================================
    // INTERNALS
    // =================================

    // The password while PAM has not asked for it yet; null otherwise.
    property var pendingResponse: null

    function startPam() {
        if (pam.active)
            return true

        return pam.start()
    }

    function finishCheck(result, systemMessage) {
        checkTimer.stop()
        root.pendingResponse = null

        if (result === "success") {
            root.message = ""
            root.messageIsError = false
            root.phase = LockScreen.transition(root.phase, "success")

            if (root.phase === "unlocking") {
                shownTimer.stop()
                releaseTimer.interval = Math.max(1, root.unlockMs)
                releaseTimer.restart()
            }

            return
        }

        root.message = LockScreen.resultText(result, systemMessage)
        root.messageIsError = true

        if (root.phase === "checking") {
            root.failures++
            root.phase = LockScreen.transition(root.phase, "failure")
        }

        // Ready for the next attempt (a failed start is retried on submit).
        if (result !== "start-failed" && root.active)
            Qt.callLater(root.startPam)
    }

    function release() {
        if (root.phase !== "unlocking")
            return

        // Phase first, so the lock's change signal does not see a lost lock.
        root.phase = LockScreen.transition(root.phase, "released")
        root.writeState(false)
        sessionLock.locked = false

        // Only after the surfaces are gone (they no longer need them).
        root.dropPictures()
    }

    function allowRestore() {
        if (restoreProcess.running)
            return

        restoreProcess.command = ["hyprctl", "eval", LockScreen.RESTORE_LUA]
        restoreProcess.running = true
        restoreWatchdog.restart()
    }

    property bool fullNameRead: false

    function readFullName() {
        if (root.fullNameRead || root.userName === "" || nameProcess.running)
            return

        nameProcess.command = ["getent", "passwd", root.userName]
        nameProcess.running = true
    }

    function writeState(locked) {
        if (root.stateFilePath === "")
            return

        stateFile.setText(locked ? LockScreen.STATE_LOCKED + "\n" : "")
    }

    // A power action that started from the lock screen and then failed (for
    // example the system refused to sleep).
    property var powerActionWatch: Connections {
        target: root.systemActions
        ignoreUnknownSignals: true

        function onActionFinished(action, success, message) {
            if (!success && root.active && LockScreen.powerAction(action) !== null)
                root.showPowerError(action, message)
        }
    }

    // =================================
    // SESSION LOCK
    // =================================

    property var sessionLock: WlSessionLock {
        id: sessionLock

        surface: root.surfaceComponent

        // `locked` notifies with lockStateChanged.
        onLockStateChanged: {
            // Ended by the compositor: nothing is shown any more.
            if (!locked && root.phase !== "unlocked") {
                shownTimer.stop()
                releaseTimer.stop()
                checkTimer.stop()
                root.pendingResponse = null
                if (pam.active)
                    pam.abort()
                root.writeState(false)
                root.phase = LockScreen.transition(root.phase, "lost")
                root.dropPictures()
            }
        }
    }

    // =================================
    // PASSWORD CHECK
    // =================================

    property var pam: PamContext {
        id: pam

        onPamMessage: {
            if (pam.responseRequired) {
                root.prompt = pam.message

                if (root.pendingResponse !== null) {
                    const response = root.pendingResponse
                    root.pendingResponse = null
                    pam.respond(response)
                }

                return
            }

            // Information or a warning from the system (fingerprint, account locked).
            if (String(pam.message).trim() !== "") {
                root.message = pam.message
                root.messageIsError = pam.messageIsError
            }
        }

        onCompleted: result => {
            const systemMessage = pam.messageIsError ? pam.message : ""

            if (result === PamResult.Success)
                root.finishCheck("success", "")
            else if (result === PamResult.MaxTries)
                root.finishCheck("maxtries", systemMessage)
            else if (result === PamResult.Failed)
                root.finishCheck("failed", systemMessage)
            else
                root.finishCheck("error", systemMessage)
        }

        onError: error => console.warn("[LockScreen] PAM error:", PamError.toString(error))
    }

    // =================================
    // TIMERS
    // =================================

    property var settleFrameTimer: Timer {
        id: settleFrameTimer

        interval: Math.max(1, root.settleFrameMs)
        repeat: false

        onTriggered: root.finishPrepare()
    }

    property var captureTimeout: Timer {
        id: captureTimeout

        interval: Math.max(1, root.captureTimeoutMs)
        repeat: false

        onTriggered: root.finishCapture(true)
    }

    property var prepareTimeout: Timer {
        id: prepareTimeout

        interval: Math.max(1, root.prepareTimeoutMs)
        repeat: false

        onTriggered: {
            if (root.preparing)
                console.warn("[LockScreen] The island did not settle in time; locking anyway.")
            root.finishPrepare()
        }
    }

    property var shownTimer: Timer {
        id: shownTimer

        repeat: false

        onTriggered: root.phase = LockScreen.transition(root.phase, "shown")
    }

    property var releaseTimer: Timer {
        id: releaseTimer

        repeat: false

        onTriggered: root.release()
    }

    property var checkTimer: Timer {
        id: checkTimer

        interval: root.checkTimeoutMs
        repeat: false

        onTriggered: {
            if (root.phase !== "checking")
                return

            if (pam.active)
                pam.abort()

            root.finishCheck("timeout", "")
        }
    }

    // =================================
    // PROCESSES
    // =================================

    property var restoreProcess: Command {
        id: restoreProcess

        stderr: StdioCollector { id: restoreError }

        onExited: (exitCode, exitStatus) => {
            restoreWatchdog.stop()

            if (exitCode !== 0)
                console.warn("[LockScreen] Could not allow lock restore in Hyprland:",
                             String(restoreError.text || "").trim() || ("exit code " + exitCode))
        }
    }

    property var restoreWatchdog: Timer {
        id: restoreWatchdog

        interval: root.commandTimeoutMs
        repeat: false

        onTriggered: {
            if (restoreProcess.running) {
                console.warn("[LockScreen] hyprctl did not answer; lock restore may be off.")
                restoreProcess.running = false
            }
        }
    }

    property var nameProcess: Command {
        id: nameProcess

        stdout: StdioCollector { id: nameOutput }

        onExited: (exitCode, exitStatus) => {
            root.fullNameRead = true

            if (exitCode === 0)
                root.fullName = LockScreen.displayName(nameOutput.text, root.userName)
        }
    }

    // Only tells whether ~/.face exists; the picture itself is drawn by the
    // lock surfaces.
    property var avatarFile: FileView {
        id: avatarFile

        path: root.avatarPath
        printErrors: false

        onLoaded: root.avatarFound = true
        onLoadFailed: root.avatarFound = false
    }

    // =================================
    // RESTART WHILE LOCKED
    // =================================

    property bool stateChecked: false

    property var stateFile: FileView {
        id: stateFile

        path: root.stateFilePath
        printErrors: false

        onLoaded: {
            if (root.stateChecked)
                return

            root.stateChecked = true

            // DynoShell stopped while locked: lock again before anything else
            // (whether or not the setting is on, the session was locked).
            if (LockScreen.stateSaysLocked(stateFile.text()))
                Qt.callLater(() => root.startLock(true))
        }

        onLoadFailed: root.stateChecked = true
    }
}
