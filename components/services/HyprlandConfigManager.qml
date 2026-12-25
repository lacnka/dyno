import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import "../data/HyprlandSetup.js" as Setup
import "../data/Keybindings.js" as Keybindings

// DynoShell as the Hyprland config (1.4.0, Settings > Hyprland): changing over
// to it and back, and the two parts of it that have no other service, the
// environment variables and the apps that start with Hyprland.
//
// scripts/hyprland-config.sh does what touches ~/.config/hypr; this service
// decides when. A change goes like this:
//   1. the config from before is read, and its screens, keyboard, variables and
//      login apps are stored in the preferences (HyprlandSetup.takeOver),
//   2. the other services write their files from those preferences,
//   3. the script puts DynoShell's config in place and Hyprland reloads,
//   4. "Keep this?" (`asking`). Without an answer everything goes back. The
//      script counts as well, in case DynoShell is what does not work.
// A Hyprland that runs a hyprland.conf cannot change over while it runs: then
// the new config counts from the next login, and nothing is asked.
//
// Another config that takes the place of DynoShell's is never replaced again by
// itself: `situation` is "replaced" and Settings offers the button.
QtObject {
    id: root

    // The shell's preferences (JsonAdapter).
    property var preferences: null
    // Set once the config directory exists.
    property bool ready: false
    property string configDirectory: ""
    property string scriptPath: ""

    // What the script says (HyprlandSetup.parseStatus, stateOf); "" until it has.
    property var status: Setup.parseStatus("")
    readonly property string situation: root.status.known ? Setup.stateOf(root.status) : ""
    // Hyprland loads DynoShell's config, now or after the next login.
    readonly property bool ours: root.situation === "own" || root.situation === "next"

    readonly property var environment: Setup.parseEnvironment(root.preferences ? root.preferences.environmentJson : "[]")
    readonly property var startupApps: Setup.parseStartup(root.preferences ? root.preferences.startupAppsJson : "[]")
    readonly property bool adminWindow: root.preferences === null || root.preferences.adminWindowEnabled
    readonly property string terminal: root.preferences ? root.preferences.terminalApp : ""

    // What came along, and which shortcuts were added (HyprlandSetup.parseRecord).
    readonly property var record: Setup.parseRecord(root.preferences ? root.preferences.hyprlandConfigJson : "{}")

    // A change is on its way.
    property bool busy: false
    property string message: ""
    property bool messageIsError: false

    // "Keep this?" is waiting for an answer, this many seconds more.
    property bool asking: false
    property int secondsLeft: 0

    // How long the other services get to write their files.
    property int settleMs: 900

    // The script only moves small files and asks Hyprland; it is given up on after this.
    property int scriptTimeoutMs: 60000

    // The preferences as they were before the change that is asked about.
    property var before: null

    // What a change stores in the preferences.
    readonly property var stored: ["environmentJson", "startupAppsJson", "displaySettingsJson", "keybindingsJson", "inputOptionsJson", "hyprlandConfigJson"]

    function say(message, isError) {
        root.message = message
        root.messageIsError = isError === true
    }

    // =================================
    // THE TWO LISTS
    // =================================

    function setVariable(name, value, was) {
        const old = root.environment.find(e => e.name === (was || name)) || {}
        const text = String(value)
        const problem = Setup.variableProblem(name, text, root.environment, was || "")

        if (problem === "")
            root.preferences.environmentJson = JSON.stringify(Setup.withVariable(root.environment, Object.assign({}, old, { name: name, value: text }), was))

        return problem
    }

    function switchVariable(name, on) {
        root.preferences.environmentJson = JSON.stringify(root.environment.map(e =>
            e.name !== name ? e : Object.assign({}, e, { off: !on })))
    }

    function removeVariable(name) {
        root.preferences.environmentJson = JSON.stringify(Setup.withoutVariable(root.environment, name))
    }

    function addNvidia() {
        root.preferences.environmentJson = JSON.stringify(root.environment.concat(Setup.missingNvidia(root.environment)))
    }

    function addApp(app) {
        root.preferences.startupAppsJson = JSON.stringify(Setup.withStartupApp(root.startupApps, app, true))
    }

    function switchApp(command, on) {
        root.preferences.startupAppsJson = JSON.stringify(Setup.switchStartupApp(root.startupApps, command, on))
    }

    function removeApp(command) {
        root.preferences.startupAppsJson = JSON.stringify(Setup.withoutStartupApp(root.startupApps, command))
    }

    // =================================
    // THE SCRIPT
    // =================================

    readonly property var commands: CommandQueue { name: "HyprlandConfig" }

    // Runs one command of the script after the other. `done(ok, output, error)`.
    function script(args, done) {
        root.commands.run(["env", "DYNOSHELL_RUNS=1", "sh", root.scriptPath].concat(args), root.scriptTimeoutMs,
                          (code, output, errors) => done(code === 0, output, errors.trim()))
    }

    function refresh(then) {
        root.script(["status"], (ok, output) => {
            if (ok)
                root.status = Setup.parseStatus(output)
            if (then)
                then()
        })
    }

    // Shortcuts are still being sent to Hyprland (KeybindingsManager).
    property bool sending: false

    // Waits until the other services have written their files and sent what
    // they have to say.
    property var afterSettling: null

    function settle(then) {
        root.afterSettling = then
        settling.restart()
    }

    property var settling: Timer {
        interval: root.settleMs

        onTriggered: {
            if (root.sending)
                return settling.restart()

            const then = root.afterSettling
            root.afterSettling = null
            if (then)
                then()
        }
    }

    // =================================
    // CHANGING OVER
    // =================================

    function snapshot() {
        const out = {}
        root.stored.forEach(key => out[key] = root.preferences[key])
        return out
    }

    function putBack(values) {
        Object.keys(values).forEach(key => root.preferences[key] = values[key])
    }

    // Stores what the config from before says, and what works from the start.
    // `current`: the screens still are as that config has set them.
    function store(readText, current) {
        const p = root.preferences
        const got = Setup.takeOver(readText, { environment: p.environmentJson, startup: p.startupAppsJson, displays: p.displaySettingsJson }, current)

        p.environmentJson = got.environment
        p.startupAppsJson = got.startup
        p.displaySettingsJson = got.displays
        keptFile.setText(got.kept)
        if (got.layout !== "")
            layoutFile.setText(Keybindings.layoutFileText(got.layout, got.variant))

        root.start({ copied: got.copied, unread: got.unread })
    }

    // The shortcuts and the gesture that work from the start.
    function start(also) {
        const p = root.preferences
        const shortcuts = Setup.startingShortcuts(p.keybindingsJson)

        p.keybindingsJson = shortcuts.text
        p.inputOptionsJson = Setup.startingGestures(p.inputOptionsJson)
        p.hyprlandConfigJson = JSON.stringify(Object.assign({ started: true, added: shortcuts.added }, also))
    }

    function takeOver() {
        if (root.busy || root.asking || !root.ready)
            return

        root.busy = true
        root.say("Reading the config you have now…")
        root.refresh(() => {
            // Then nobody could be asked "Keep this?" in time either.
            if (root.status.provider === "silent")
                return root.failed("Hyprland does not answer right now. Try it again in a moment.")

            root.script(["read"], (ok, output, error) => {
                if (!ok || output.indexOf("@@dynoshell end") < 0)
                    return root.failed("The config you have now could not be read" + (error === "" ? "." : ": " + error))

                root.before = root.snapshot()
                root.store(output, true)
                root.say("Changing over…")
                root.settle(root.place)
            })
        })
    }

    function place() {
        const live = root.status.provider === "lua"

        root.script(["take"].concat(live ? [String(Setup.GUARD_SECONDS)] : []), (ok, output, error) => {
            if (!ok) {
                root.putBack(root.before)
                return root.failed(error || "DynoShell's config could not be put in place.")
            }

            root.settle(() => root.refresh(() => {
                // So slow that the script went back by itself in the meantime.
                if (live && !root.ours)
                    return root.goBack("This computer took too long, so your config from before is already back. Try it again.")

                // Nobody has to answer when Hyprland does not use it.
                if (live && root.status.provider === "lua" && !root.status.loaded)
                    return root.goBack("Hyprland did not load DynoShell's config, so yours is back.")

                root.busy = false
                root.say("")
                if (live)
                    root.ask()
            }))
        })
    }

    function failed(message) {
        root.busy = false
        root.before = null
        root.say(message, true)
        root.refresh()
    }

    // =================================
    // "KEEP THIS?"
    // =================================

    function ask() {
        root.secondsLeft = Setup.ANSWER_SECONDS
        root.asking = true
    }

    property var countdown: Timer {
        interval: 1000
        repeat: true
        running: root.asking

        onTriggered: {
            root.secondsLeft--
            if (root.secondsLeft <= 0)
                root.goBack("Nobody answered, so your config from before is back.")
        }
    }

    function keep() {
        if (!root.asking)
            return

        root.asking = false
        root.script(["keep"], (ok, output, error) => {
            // Too late: the script went back by itself.
            if (!ok)
                return root.goBack(error)

            root.before = null
            root.refresh(root.reconcile)
        })
        root.say("DynoShell is your Hyprland config now.")
    }

    // The config from before counts again. The shortcuts that came with
    // DynoShell's go first: DynoShell would take their keys from it otherwise.
    function goBack(words) {
        if (!root.ready)
            return

        const now = root.snapshot()

        root.asking = false
        root.busy = true
        root.say("Going back…")
        root.forget()
        root.before = null

        root.settle(() => root.script(["back"], (ok, output, error) => {
            if (!ok) {
                root.putBack(now)
                return root.failed(error || "The config from before could not be put back.")
            }

            root.busy = false
            root.say(words || "Your config from before is back.")
            // It was back before, and DynoShell's keys went after that.
            if (output.trim() !== "back")
                reload.running = true
            root.refresh()
        }))
    }

    // DynoShell's shortcuts go while another config is loaded already. Freeing
    // a key takes it from that config too, so it is loaded once more (R75).
    function forgetLate() {
        root.forget()
        root.settle(() => reload.running = true)
    }

    function forget() {
        if (root.before !== null)
            root.putBack(root.before)
        else {
            root.preferences.keybindingsJson = Setup.withoutAdded(root.preferences.keybindingsJson, root.record.added)
            root.preferences.hyprlandConfigJson = "{}"
        }
    }

    // Another config has taken the place, and that is fine.
    function leaveOther() {
        root.say("")
        root.script(["release"], () => root.refresh(root.reconcile))
    }

    // The person's own lines, in the program that opens such files.
    function openCustom() {
        opener.running = false
        opener.command = ["xdg-open", root.status.custom]
        opener.running = true
    }

    property var opener: Command {
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.say("No program opened it. The file is " + root.status.custom + ".", true)
        }
    }

    // =================================
    // AT THE START, AND WHEN HYPRLAND RELOADS
    // =================================

    onReadyChanged: {
        if (!root.ready)
            return

        root.writeEnvironment()
        root.writeStartup()
        // After an update DynoShell's part is written again.
        root.script(["refresh"], () => root.refresh(root.reconcile))
    }

    function reconcile() {
        if (root.busy || root.asking || !root.status.known)
            return

        // The installer asked for it. Once: when it cannot be done, Settings says why.
        if (root.status.request) {
            if (root.status.provider === "silent" && root.waited < 20) {
                root.waited++
                later.restart()
                return
            }
            root.script(["unrequest"], () => root.refresh(root.reconcile))
            return root.ours ? undefined : root.takeOver()
        }

        if (root.situation === "own" && root.status.waiting)
            return root.ask()

        if (root.ours && root.status["import"])
            return root.copyFirstTime()

        // Also after "Reset to defaults": those are the defaults here.
        if (root.ours && !root.record.started)
            root.start({})
        else if (!root.ours && root.situation !== "replaced" && root.record.started)
            root.forgetLate()
    }

    // Hyprland is too busy to answer, right after the login for example.
    property int waited: 0

    property var later: Timer {
        interval: 3 * root.settleMs
        onTriggered: root.refresh(root.reconcile)
    }

    // The installer put the config in place while Hyprland did not run.
    function copyFirstTime() {
        root.busy = true
        root.script(["old"], (ok, output) => {
            root.store(ok ? output : "", false)
            root.settle(() => root.script(["imported"], () => {
                root.busy = false
                root.refresh()
                reload.running = true
            }))
        })
    }

    property var reload: Process {
        command: ["hyprctl", "reload"]
    }

    readonly property bool recordStarted: root.record.started
    onRecordStartedChanged: {
        if (root.ready && !root.recordStarted)
            Qt.callLater(root.reconcile)
    }

    property var reloadWatcher: Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (root.ready && event.name === "configreloaded")
                reloaded.restart()
        }
    }

    // Several reloads in a row count as one.
    property var reloaded: Timer {
        interval: root.settleMs

        onTriggered: {
            if (root.busy)
                return

            root.refresh(() => {
                // The script went back by itself.
                if (root.asking && root.situation !== "own") {
                    root.asking = false
                    root.forgetLate()
                    root.before = null
                    root.say("Your config from before is back.")
                }
                root.reconcile()
            })
        }
    }

    // =================================
    // FILES (loaded by config/hyprland.lua)
    // =================================

    function writeEnvironment() {
        environmentFile.setText(Setup.environmentLua(root.environment))
    }

    function writeStartup() {
        startupFile.setText(Setup.startupLua(root.startupApps, root.adminWindow, root.terminal))
    }

    onEnvironmentChanged: if (root.ready) root.writeEnvironment()
    onStartupAppsChanged: if (root.ready) root.writeStartup()
    onAdminWindowChanged: if (root.ready) root.writeStartup()
    onTerminalChanged: if (root.ready) root.writeStartup()

    property var environmentFile: FileView {
        path: root.configDirectory + "/environment.lua"
        preload: false
        atomicWrites: true
    }

    property var startupFile: FileView {
        path: root.configDirectory + "/startup.lua"
        preload: false
        atomicWrites: true
    }

    property var keptFile: FileView {
        path: root.configDirectory + "/kept.lua"
        preload: false
        atomicWrites: true
    }

    // The languages of Settings > Keyboard (InputManager writes it as well).
    property var layoutFile: FileView {
        path: root.configDirectory + "/input.lua"
        preload: false
        atomicWrites: true
    }
}
