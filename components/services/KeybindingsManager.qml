import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../data/Keybindings.js" as Keybindings
import "../data/SystemShortcuts.js" as SystemShortcuts

// Shell keyboard shortcuts for Hyprland with a Lua config (0.55+). The stored
// text (a preference) is the source of truth. Every change is
//   1. written to <config>/keybinds.lua, which hyprland.lua can load, and
//   2. applied to the running Hyprland with `hyprctl eval` (hl.bind/hl.unbind).
// `hyprctl keyword` does not work with a Lua config, and a failed eval can
// still exit 0, so success is decided from hyprctl's output ("ok").
//
// A Hyprland reload discards runtime binds; the `configreloaded` event makes
// the manager bind everything again, so shortcuts survive a reload even if
// keybinds.lua is not loaded from hyprland.lua.
//
// If a hyprctl call fails or hangs, what Hyprland holds is unknown. The manager
// then remembers `needsResync`, shows the error with a retry, and the next
// change (or the retry) unbinds and binds EVERYTHING again instead of sending
// a diff against a state that never happened.
//
// Shortcut capture: while a Settings field listens for keys, Hyprland is put
// into an empty submap (Keybindings.CAPTURE_SUBMAP), so no Hyprland shortcut
// fires and the keys reach the field. Escape (a bind of that submap), the end
// of the capture, focus loss, a config reload, the capture watchdog, the shell
// stopping, or Hyprland's own safety timer all leave it. Hyprland's `submap`
// event tells the manager when the submap was really entered or left.
//
// Shortcuts for windows (Settings > Windows > Shortcuts, WindowShortcuts.js)
// are kept and bound together with the shell's own, so two never use the same
// keys; "Use suggested" and "Clear all" act on one of the two kinds. The ones
// that open apps, and the media keys (SystemShortcuts.js), count as the shell's.
//
// Clashes: a shortcut that another action or the person's own Hyprland config
// (read from `hyprctl binds` when a capture starts) already uses is not
// taken at once; `pending` holds it until the person confirms or cancels.
QtObject {
    id: root

    // JSON text from the preferences.
    property string bindingsText: "{}"

    // Set once the config directory exists.
    property bool ready: false
    property string configDirectory: ""

    // Location of this shell's shell.qml and the config home: they decide
    // which Quickshell instance a shortcut talks to (qs -c name / qs -p path).
    property string shellQmlPath: ""
    property string configHome: ""

    readonly property var ipcPrefix: Keybindings.ipcPrefix(root.shellQmlPath, root.configHome)

    // The terminal that "Open a terminal" opens: a program, or "" for the first
    // that is installed.
    property string terminal: ""
    signal terminalEdited(string terminal)

    // What a bind needs besides its keys. (No binding: it must be new already
    // when onTerminalChanged runs.)
    function context() {
        return { qs: root.ipcPrefix, terminal: root.terminal }
    }

    // The terminals that are installed, once someone asked (readTerminals).
    property var terminals: []

    // The apps that have a shortcut (Keybindings.actionsOf).
    readonly property var apps: Keybindings.actionsOf(root.bindings).filter(a => a.app === true)

    readonly property string luaFilePath: root.configDirectory + "/keybinds.lua"

    property string status: ""
    property bool statusIsError: false

    // The action the status is about ("" when it is about all of them), and
    // why a suggestion was skipped, { action id: reason }.
    property string statusId: ""
    property var skippedWhy: ({})

    signal bindingsEdited(string text)

    readonly property var bindings: Keybindings.parseBindings(root.bindingsText)

    readonly property var actions: Keybindings.ACTIONS

    // What the running Hyprland was last told.
    property var applied: ({})

    property var queue: []

    // Every shortcut this shell has handed to Hyprland in this session (only
    // grows): a full re-apply unbinds those that are no longer wanted.
    property var touched: ({})

    // True after a failed or timed-out hyprctl call: `applied` is not trusted.
    property bool needsResync: false

    // A hyprctl call that has not answered by then is given up (it would block
    // every later shortcut change).
    property int commandTimeoutMs: 8000

    // DynoShell is the Hyprland config (HyprlandConfigManager).
    property bool ownConfig: false

    // The person's own Hyprland shortcuts, { spec: label }, read when a
    // capture starts and before "Use suggested".
    property var foreign: ({})

    // A shortcut waiting for the person's answer:
    // { id, spec, kind: "action" | "hyprland", label, question } or null.
    property var pending: null

    // The action whose field is listening ("" when none).
    property string captureId: ""

    // True once Hyprland reported that it entered the capture submap.
    property bool captureEntered: false

    // True while Hyprland shortcuts are really paused for a capture.
    readonly property bool capturePaused: root.captureId !== "" && root.captureEntered

    // Set when the capture submap could not be entered (keys Hyprland uses
    // still go to Hyprland; they can be typed instead).
    property string captureProblem: ""

    // The submap exists in the running Hyprland (it is defined once per
    // config load).
    property bool captureDefined: false

    // A field that listens longer than this is stopped (the person walked away).
    property int captureTimeoutMs: 25000

    // Emitted when a capture ends from outside the field (Escape in Hyprland,
    // watchdog, reload): the field then stops listening.
    signal captureEnded()

    // `hyprctl` helper calls (capture submap, reading binds), one at a time.
    property var helperQueue: []
    property var helperCurrent: null

    // Submap changes this manager asked for whose `submap` event has not come
    // yet. Events are told apart this way: one that the shell caused is not
    // taken for Escape or the safety timer (switching fields quickly sends
    // end + begin, and the end's "reset" event must not stop the new capture).
    property int submapEventsExpected: 0

    // "Use suggested" waits for the binds read to finish: "shell", "windows"
    // or "" (nothing waits).
    property string suggestAfterRead: ""

    function report(message, isError, id) {
        root.status = message
        root.statusIsError = isError === true
        root.statusId = id || ""
    }

    function withoutWhy(id) {
        if (root.skippedWhy[id] === undefined)
            return

        const next = Object.assign({}, root.skippedWhy)
        delete next[id]
        root.skippedWhy = next
    }

    function specFor(id) {
        return root.bindings[id] || ""
    }

    // Returns true when the shortcut was stored. A clash sets `pending`
    // instead (answered with confirmPending or cancelPending).
    function setBinding(id, input) {
        root.pending = null

        const result = Keybindings.setBinding(
            root.bindingsText, id, input, { foreign: root.foreign })

        if (result.conflict) {
            const question = Keybindings.conflictQuestion(result.conflict, id, root.ownConfig)

            root.pending = {
                id: id,
                spec: result.conflict.spec,
                kind: result.conflict.kind,
                label: result.conflict.label,
                question: question
            }

            root.report(question, false, id)
            return false
        }

        if (!result.ok) {
            root.report(result.error, true, id)
            return false
        }

        root.report("", false)
        root.withoutWhy(id)
        root.bindingsEdited(result.text)
        return true
    }

    // "Use it anyway": takes the keys from the other action, or from the
    // person's Hyprland config (turned off while DynoShell runs).
    function confirmPending() {
        const p = root.pending

        if (!p)
            return false

        root.pending = null

        const result = Keybindings.setBinding(
            root.bindingsText, p.id, p.spec,
            { foreign: root.foreign, replace: true, allowForeign: true })

        if (!result.ok) {
            root.report(result.error, true, p.id)
            return false
        }

        root.report(
            p.kind === "action"
            ? p.spec + " moved from " + p.label + "."
            : p.spec + " now belongs to DynoShell.",
            false, p.id
        )

        root.withoutWhy(p.id)

        if (root.ownConfig && p.kind !== "action")
            root.run([Keybindings.evalCommand(Keybindings.TAKE_BACK_LUA)])

        root.bindingsEdited(result.text)
        return true
    }

    function cancelPending() {
        if (!root.pending)
            return

        root.pending = null
        root.report("", false)
    }

    // `kind`: "windows" for the shortcuts of Settings > Windows, else the
    // shell's own.
    function useSuggested(kind) {
        const which = kind === "windows" ? "windows" : "shell"

        root.pending = null

        // The person's own Hyprland shortcuts are read first, so a suggestion
        // never turns one of them off.
        if (root.ready) {
            root.suggestAfterRead = which
            root.readForeign()
            return
        }

        root.applySuggestedNow(which)
    }

    function applySuggestedNow(kind) {
        const windows = kind === "windows"
        const result = Keybindings.applySuggested(root.bindingsText, root.foreign, { windows: windows })

        root.skippedWhy = result.why

        if (windows)
            root.report(root.windowsWords(result), false, "windows")
        else
            root.report(
                result.skipped.length === 0
                ? "Suggested shortcuts applied."
                : "Suggested shortcuts applied, except "
                  + result.skipped.slice(0, 5).join(", ")
                  + (result.skipped.length > 5 ? " and " + (result.skipped.length - 5) + " more" : "")
                  + " (its keys are already used by another action or by your Hyprland config).",
                false,
                "shell"
            )

        root.bindingsEdited(result.text)
    }

    function suggestIfWaiting() {
        const kind = root.suggestAfterRead

        root.suggestAfterRead = ""

        if (kind !== "")
            root.applySuggestedNow(kind)
    }

    function windowsWords(result) {
        const n = result.skipped.length
        const shown = result.skipped.slice(0, 5).map(s => "\"" + s + "\"").join(", ")

        return (result.added === 0 ? "No shortcut added." : result.added === 1 ? "1 shortcut added." : result.added + " shortcuts added.")
            + (n === 0 ? "" : " Left out because the keys are in use: " + shown + (n > 5 ? " and " + (n - 5) + " more" : "") + ". Their rows say what uses them.")
    }

    function clearAll(kind) {
        root.pending = null
        root.skippedWhy = ({})
        root.report(kind === "windows" ? "All shortcuts for windows removed." : "All shortcuts removed.", false, kind === "windows" ? "windows" : "shell")
        root.bindingsEdited(Keybindings.cleared(root.bindingsText, kind === "windows"))
    }

    function run(commands) {
        root.queue = root.queue.concat(commands)
        root.next()
    }

    // The call that is running now (null when idle). Every call is its own
    // Process, so one that was given up on can never be mistaken for the next.
    property var current: null
    readonly property bool sending: root.current !== null || root.queue.length > 0

    function next() {
        if (root.current !== null || root.queue.length === 0)
            return

        const call = callTemplate.createObject(root, { command: root.queue[0] })

        root.queue = root.queue.slice(1)
        root.current = call

        root.watchdog.restart()
        call.running = true
    }

    function callExited(call, exitCode, output, errorText) {
        // A call that was given up on (see the watchdog) reports nothing.
        if (call !== root.current) {
            call.destroy(100)
            return
        }

        root.watchdog.stop()
        root.current = null
        call.destroy(100)

        if (!Keybindings.evalSucceeded(exitCode, output)) {
            const detail = String(output || errorText || "").trim()

            // The other shortcuts are still made; the reason is said at the end.
            if (Keybindings.onlyThisRefused(call.command, exitCode, output) && root.queue.length > 0) {
                root.refused = root.refused || detail
                root.next()
                return
            }

            root.failFor(root.refused || detail)
            return
        }

        if (root.queue.length === 0 && root.refused !== "") {
            root.failFor(root.refused)
            return
        }

        if (root.queue.length === 0 && root.needsResync) {
            root.needsResync = false

            // A question that waits keeps its words.
            if (root.pending === null)
                root.report("Shortcuts applied.", false)
        }

        root.next()
    }

    // What Hyprland said about the first shortcut it refused in this queue.
    property string refused: ""

    function failFor(detail) {
        root.fail(
            "Hyprland did not accept the shortcut"
            + (detail ? " (" + detail + ")" : "")
            + ". It needs Hyprland 0.55+ with a Lua config. The shortcut is saved; fix the problem and press Try again."
        )
    }

    function sync() {
        if (!root.ready)
            return

        // After a failure the state of Hyprland is unknown: redo everything.
        if (root.needsResync) {
            root.applyAll()
            return
        }

        confFile.setText(Keybindings.confText(root.bindings, root.context()))

        root.touch(root.applied)
        root.touch(root.bindings)

        root.run(Keybindings.packed(Keybindings.liveCommands(root.applied, root.bindings, root.context())))
        root.applied = root.bindings
    }

    function touch(bindings) {
        const merged = Object.assign({}, root.touched, Keybindings.specSet(bindings))

        root.touched = merged
    }

    // "Try again" in Settings: binds everything once more.
    function retry() {
        if (root.ready)
            root.applyAll()
    }

    // A hyprctl call failed or hung: drop the rest (the same failure would
    // repeat) and remember that Hyprland's binds are unknown.
    function fail(message) {
        root.queue = []
        root.refused = ""
        root.needsResync = true
        root.pending = null     // the error takes the place of a question that waits
        root.report(message, true)
    }

    // =================================
    // SHORTCUT CAPTURE
    // =================================

    // A field started listening: pause Hyprland's shortcuts and learn which
    // keys the person's Hyprland config uses.
    function beginCapture(id) {
        if (!Keybindings.action(id))
            return

        if (root.captureId === id)
            return

        root.captureId = id
        root.captureEntered = false
        root.captureProblem = ""
        root.captureWatchdog.restart()

        if (!root.ready)
            return

        root.readForeign()
        root.helper("begin", Keybindings.evalCommand(Keybindings.captureBeginLua(!root.captureDefined)))
    }

    // The field stopped listening (a shortcut was taken, Escape, focus lost).
    function endCapture() {
        if (root.captureId === "")
            return

        root.captureId = ""
        root.captureEntered = false
        root.captureWatchdog.stop()

        if (root.ready)
            root.helper("end", Keybindings.evalCommand(Keybindings.captureEndLua()))
    }

    // Ends the capture and tells the field to stop listening.
    function stopCapture() {
        if (root.captureId === "")
            return

        root.endCapture()
        root.captureEnded()
    }

    function readForeign() {
        root.helper("binds", Keybindings.BINDS_COMMAND)
    }

    function helper(kind, command) {
        root.helperQueue = root.helperQueue.concat([{ kind: kind, command: command }])
        root.nextHelper()
    }

    function nextHelper() {
        if (root.helperCurrent !== null || root.helperQueue.length === 0)
            return

        const job = root.helperQueue[0]
        const call = helperTemplate.createObject(root, { kind: job.kind, command: job.command })

        root.helperQueue = root.helperQueue.slice(1)
        root.helperCurrent = call

        if (job.kind === "begin" || job.kind === "end")
            root.submapEventsExpected++
        root.helperWatchdog.restart()
        call.running = true
    }

    function helperExited(call, exitCode, output, errorText) {
        if (call !== root.helperCurrent) {
            call.destroy(100)
            return
        }

        root.helperWatchdog.stop()
        root.helperCurrent = null
        call.destroy(100)

        // A failed submap change sends no event.
        if ((call.kind === "begin" || call.kind === "end")
            && !Keybindings.evalSucceeded(exitCode, output))
            root.submapEventsExpected = Math.max(0, root.submapEventsExpected - 1)

        root.helperDone(call.kind, exitCode, output, errorText)
        root.nextHelper()
    }

    function helperDone(kind, exitCode, output, errorText) {
        if (kind === "binds") {
            if (exitCode === 0)
                root.foreign = Keybindings.foreignBinds(output, root.bindings)
            else
                console.warn("[Keyboard] Could not read Hyprland's shortcuts: "
                    + String(errorText || output || "exit " + exitCode).trim())

            root.suggestIfWaiting()

            return
        }

        if (kind === "begin") {
            if (Keybindings.evalSucceeded(exitCode, output)) {
                root.captureDefined = true
                return
            }

            // Define it again next time (Hyprland may have lost it).
            root.captureDefined = false

            const detail = String(output || errorText || "").trim()

            console.warn("[Keyboard] Could not pause Hyprland shortcuts for capture: " + detail)

            if (root.captureId !== "")
                root.captureProblem =
                    "Hyprland's own shortcuts could not be paused, so keys that Hyprland uses do not reach this field. Type such a shortcut instead and press Enter."

            return
        }

        if (kind === "end" && !Keybindings.evalSucceeded(exitCode, output))
            console.warn("[Keyboard] Could not leave the shortcut capture mode: "
                + String(output || errorText || "").trim()
                + ". Press Escape to leave it.")

        if (kind === "check" && exitCode === 0
            && String(output || "").trim() === Keybindings.CAPTURE_SUBMAP) {
            // A previous run stopped while capturing: leave the submap.
            root.helper("end", Keybindings.evalCommand(Keybindings.captureEndLua()))
        }
    }

    Component.onDestruction: {
        // The shell is stopping during a capture: leave the submap without
        // waiting for an answer.
        if (root.captureId !== "" && root.ready)
            Quickshell.execDetached(Keybindings.evalCommand(Keybindings.captureEndLua()))
    }

    onBindingsChanged: root.sync()

    // The command of the binds changed, not their keys.
    onTerminalChanged: {
        if (root.ready && Keybindings.actionsOf(root.bindings).some(a => root.bindings[a.id] !== undefined && (a.terminal || a.inTerminal)))
            root.applyAll()
    }

    function readTerminals() {
        root.terminalQuery.running = true
    }

    readonly property var terminalQuery: Process {
        command: SystemShortcuts.INSTALLED_TERMINALS
        stdout: StdioCollector {
            onStreamFinished: root.terminals = this.text.split("\n").filter(t => t !== "")
        }
    }

    onReadyChanged: {
        if (!root.ready)
            return

        // First time: unbind before bind in case a sourced file set them.
        root.applyAll(true)

        // A previous run may have stopped in the middle of a capture.
        root.helper("check", ["hyprctl", "submap"])

        // A field that started listening before the shell was ready.
        if (root.captureId !== "") {
            const id = root.captureId

            root.captureId = ""
            root.beginCapture(id)
        }
    }

    // Writes the file and binds everything. `fresh`: Hyprland has just loaded
    // its config (a start, a reload), and maybe exactly this with it.
    function applyAll(fresh) {
        const text = Keybindings.confText(root.bindings, root.context())

        confFile.setText(text)

        root.touch(root.bindings)

        // Whatever was still queued is replaced by the full set.
        root.queue = []

        const all = Keybindings.packed(Keybindings.resyncCommands(root.touched, root.bindings, root.context()))
        const commands = fresh === true ? Keybindings.checked(all, text) : all

        if (commands.length === 0 && root.current === null) {
            // Nothing to send, so nothing can fail: the state is known.
            root.needsResync = false
        }

        root.run(commands)
        root.applied = root.bindings
    }

    // Hyprland discards runtime binds when its config is reloaded.
    property var reloadWatcher: Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (!root.ready)
                return

            if (event.name === "configreloaded") {
                // The reload dropped the capture submap and its Escape bind.
                root.captureDefined = false
                root.stopCapture()
                // It also dropped every key DynoShell had bound. Freeing one
                // now would take it from the config that was just loaded; only
                // a command that is still on its way may bind an old key again.
                if (root.current === null)
                    root.touched = {}
                root.applyAll(true)
                return
            }

            if (event.name !== "submap")
                return

            const submap = String(event.data || "")

            // A change this manager asked for: only the last one counts.
            if (root.submapEventsExpected > 0) {
                root.submapEventsExpected--

                if (root.submapEventsExpected === 0)
                    root.captureEntered = root.captureId !== "" && submap === Keybindings.CAPTURE_SUBMAP

                return
            }

            // Left the capture submap on Hyprland's side (Escape, or its
            // safety timer).
            if (root.captureId !== "" && root.captureEntered
                && submap !== Keybindings.CAPTURE_SUBMAP) {
                root.captureEntered = false
                root.stopCapture()
            }
        }
    }

    property var confFile: FileView {
        path: root.luaFilePath

        atomicWrites: true
    }

    property Component callTemplate: Component {
        Command {
            id: call

            stdout: StdioCollector {
                id: callOutput
            }

            stderr: StdioCollector {
                id: callError
            }

            onExited: (exitCode, exitStatus) =>
                root.callExited(call, exitCode, callOutput.text, callError.text)
        }
    }

    property var watchdog: Timer {
        interval: root.commandTimeoutMs
        repeat: false

        onTriggered: {
            const stuck = root.current

            if (stuck === null)
                return

            // Give up on it: ask it to stop, and forget it.
            root.current = null
            stuck.running = false
            stuck.destroy(2000)

            root.fail(
                "Hyprland did not answer within "
                + Math.round(root.commandTimeoutMs / 1000)
                + " seconds. The shortcut is saved; press Try again."
            )
        }
    }

    property Component helperTemplate: Component {
        Command {
            id: helperCall

            property string kind: ""

            stdout: StdioCollector {
                id: helperOutput
            }

            stderr: StdioCollector {
                id: helperError
            }

            onExited: (exitCode, exitStatus) =>
                root.helperExited(helperCall, exitCode, helperOutput.text, helperError.text)
        }
    }

    property var helperWatchdog: Timer {
        interval: root.commandTimeoutMs
        repeat: false

        onTriggered: {
            const stuck = root.helperCurrent

            if (stuck === null)
                return

            root.helperCurrent = null
            stuck.running = false
            stuck.destroy(2000)

            console.warn("[Keyboard] hyprctl did not answer (" + stuck.kind + ").")

            if (stuck.kind === "begin" || stuck.kind === "end")
                root.submapEventsExpected = Math.max(0, root.submapEventsExpected - 1)

            if (stuck.kind === "binds")
                root.suggestIfWaiting()

            root.nextHelper()
        }
    }

    property var captureWatchdog: Timer {
        interval: root.captureTimeoutMs
        repeat: false

        onTriggered: root.stopCapture()
    }
}
