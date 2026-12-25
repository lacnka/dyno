import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../data/HyprEval.js" as HyprEval
import "../data/InputSettings.js" as InputSettings
import "../data/PointerTools.js" as PointerTools
import "../data/WindowAnimations.js" as WindowAnimations
import "../data/WindowModes.js" as WindowModes
import "../data/WindowOptions.js" as WindowOptions
import "../data/WindowPlaces.js" as WindowPlaces
import "../data/WindowRules.js" as WindowRules
import "../data/WindowStyles.js" as WindowStyles

// Keyboard, mouse and touchpad options (Settings > Keyboard, Mouse & Touchpad).
//
//   * The options a person changed are stored as JSON text in a preference
//     (`optionsText`); nothing else is stored.
//   * They are written to <config>/input-options.lua, which hyprland.lua can load,
//     and applied to the running Hyprland with `hyprctl eval` (Lua config,
//     0.55+). A removed option is dropped with `hyprctl reload`, because a
//     running Hyprland cannot "unset" one value.
//   * The real values come from `hyprctl getoption`, so a control shows what
//     Hyprland uses even when the person never changed it here.
//   * Nothing in the user's own Hyprland config is modified.
//
// A Hyprland reload discards what was applied at run time; the
// `configreloaded` event makes the manager apply it again.
//
// Mouse & Touchpad extras (R52):
//   * touchpad gestures (hl.gesture) and mice/touchpads with their own
//     settings (hl.device). Hyprland cannot take one of these back at run
//     time, so removing one reloads Hyprland first;
//   * the cursor theme and size (`hyprctl setcursor`), and "Find my cursor",
//     which makes the cursor big for a moment;
//   * the list of mice and touchpads (`hyprctl -j devices`) and of installed
//     cursor themes with a picture of each theme's arrow, read only when the
//     page asks (nothing is polled).
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // JSON text of the changed options (bound to a preference in shell.qml).
    property string optionsText: "{}"

    // DynoShell's config directory (the Lua file is written there).
    property string configDirectory: ""

    // True once the config directory exists.
    property bool ready: false

    // A call that has not answered by then is given up.
    property int commandTimeoutMs: 6000

    // The `qs` command for this shell (gestures that open a popup use it).
    property var ipcPrefix: ["qs"]

    // The cursor theme and size the session started with (XCURSOR_THEME /
    // XCURSOR_SIZE); used when the person has not chosen one, and to go back.
    property string sessionCursorTheme: ""
    property int sessionCursorSize: 24

    // How long "Find my cursor" keeps the cursor big.
    property int findCursorMs: 1500

    signal optionsEdited(string text)

    readonly property string luaFilePath: root.configDirectory + "/input-options.lua"

    // What the person changed, and what Hyprland really uses.
    readonly property var values: InputSettings.parse(root.optionsText)
    property var hyprValues: ({})

    // What the running Hyprland has and allows, from `hyprctl descriptions`:
    // { hyprName: { type, value, def, min, max } }, or null while unknown.
    property var hyprInfo: null

    // What a control shows.
    readonly property var effective: InputSettings.effective(root.values, root.hyprValues)

    readonly property int changedCount: InputSettings.count(root.values)

    property string status: ""
    property bool statusIsError: false
    property bool busy: false

    // Steps still to run, and the one running ({ command, label }).
    property var queue: []
    property var step: null

    // True when an option was removed and Hyprland must reload to forget it.
    property bool reloadPending: false

    // What colours that follow the theme are made from (Settings > Windows,
    // ThemeTints.js): the accent colour, and DynoShell's own shadow colour
    // ("#RRGGBB") and opacity (0..1).
    property string accentColour: ""
    property string shadowColour: ""
    property real shadowOpacity: 1

    // The Island and its menus are glass (Settings > Appearance, R76): Hyprland
    // then blurs what is behind them.
    property bool glass: false
    property bool glassLaid: false

    // Only the wallpaper shows through the glass, never a window.
    property bool glassXray: false

    onGlassChanged: root.scheduleApply()
    onGlassXrayChanged: if (root.glass) root.scheduleApply()

    // The folder with the colour-filter shaders (Settings > Accessibility).
    property string shaderDirectory: ""

    readonly property var colourContext: ({ accent: root.accentColour, shadow: root.shadowColour, shadowOpacity: root.shadowOpacity })

    // A new theme colour repaints the borders and shadows that follow it.
    onColourContextChanged: {
        if (InputSettings.followsTheme(root.values))
            root.scheduleApply()
    }

    // Gaming and Power saver (WindowModeManager.qml) turn effects off for a
    // while. They are laid over the options in Hyprland and taken off again,
    // never stored or written to the Lua file.
    property var modeManager: null
    readonly property var modeOverrides: root.ready && root.modeManager !== null ? root.modeManager.overrides : ({})
    readonly property string modeWanted: WindowModes.key(root.modeOverrides)
    // What Hyprland was told last: the overrides, and WindowModes.key of them
    // ("?" when it did not take them, so it is not known what counts there).
    property var modeLaid: ({})
    property var modeBefore: ({})
    property string modeSent: ""
    property int modeTries: 0

    onModeWantedChanged: {
        root.modeTries = 0
        root.sendMode()
    }

    // Only between two batches: one that waits or runs sends the mode itself, or calls this at its end.
    function sendMode() {
        if (!root.ready || root.modeWanted === root.modeSent || root.step !== null || root.phase !== "" || applyTimer.running || reader.running)
            return

        root.failures = []
        root.queue = [{ command: HyprEval.command(WindowModes.lua(root.modeOverrides)), label: "mode", mode: true }]
        root.layMode()
        root.runNext()
    }

    function layMode() {
        root.modeBefore = root.modeLaid
        root.modeLaid = root.modeOverrides
        root.modeSent = root.modeWanted
        root.modeDoubt = false
    }

    // The step that lays a mode over the options, or takes it off, failed: it
    // is sent again after a while, a few times, and with the next change.
    function modeFailed() {
        root.modeLaid = Object.assign({}, root.modeBefore, root.modeLaid)
        root.modeSent = "?"

        if (root.modeTries < 3) {
            root.modeTries++
            modeRetry.restart()
        }
    }

    Timer {
        id: modeRetry

        interval: root.commandTimeoutMs / 2
        repeat: false

        onTriggered: root.sendMode()
    }

    // Effects that are off must not stay off without DynoShell.
    Component.onDestruction: {
        if (root.modeSent !== "")
            Quickshell.execDetached(HyprEval.command(WindowModes.offLua()))
    }

    // "" normally; "clearing" while the Lua file is written before a reload,
    // "reloading" while Hyprland reloads and "reading" while the values are
    // read again afterwards. After a reload what Hyprland holds is the
    // person's own config again, so the Lua is built only from that.
    property string phase: ""

    // What this batch could not do ([{ label, message }]). One refused step
    // does not stop the others.
    property var failures: []

    // What luaFile holds; the same text is not written twice.
    property string writtenText: ""

    // =================================
    // EDITING
    // =================================

    function setOption(key, value) {
        return root.store(InputSettings.withValue(root.values, key, value))
    }

    // Settings > Windows: one of the lists or tables of InputSettings.BLOCKS
    // (window rules, animations, own curves, ...) as a whole.
    function setBlock(key, value) {
        return root.store(InputSettings.withBlock(root.values, key, value))
    }

    // Several options at once, as { key: value }.
    function setOptions(changes) {
        let next = root.values

        for (const key of Object.keys(changes))
            next = InputSettings.withValue(next, key, changes[key])

        return root.store(next)
    }

    // Keeps the new values and sends them, if anything changed.
    function store(next) {
        const text = InputSettings.serialize(next)

        if (text === InputSettings.serialize(root.values))
            return false

        // A longer text would be refused as a whole the next time it is read.
        if (text.length > InputSettings.MAX_JSON) {
            root.report("Too many settings to keep. Remove a rule or a style first.", true)
            return false
        }

        // Some things only leave Hyprland with a reload (InputSettings.needsReload).
        if (InputSettings.needsReload(root.values, next))
            root.reloadPending = true

        root.optionsEdited(text)
        root.scheduleApply()

        return true
    }

    // Back to what the person's own Hyprland config says for one option.
    function resetOption(key) {
        if (!Object.prototype.hasOwnProperty.call(root.values, key))
            return false

        root.optionsEdited(InputSettings.serialize(InputSettings.withoutValue(root.values, key)))
        root.reloadPending = true
        root.scheduleApply()

        return true
    }

    // A complete look for windows (WindowStyles.js); {} is the person's own
    // config. The one before is kept, so putting that on takes it back.
    function putLook(look) {
        return root.store(InputSettings.parse(InputSettings.serialize(WindowStyles.applied(root.values, look))))
    }

    function saveLook(name) {
        return root.store(InputSettings.parse(InputSettings.serialize(WindowStyles.saved(root.values, name, root.effective))))
    }

    // Back to the person's own config for a list of options (one page's worth).
    function resetOptions(keys) {
        let next = root.values
        let any = false

        for (const key of keys) {
            if (Object.prototype.hasOwnProperty.call(next, key)) {
                next = InputSettings.withoutValue(next, key)
                any = true
            }
        }

        if (!any)
            return false

        root.optionsEdited(InputSettings.serialize(next))
        root.reloadPending = true
        root.scheduleApply()

        return true
    }

    // Own settings of one mouse or touchpad (by Hyprland's device name).
    function setDeviceOption(name, key, value) {
        return root.store(InputSettings.withDeviceValue(root.values, name, key, value))
    }

    // The device follows the general settings again.
    function resetDevice(name) {
        const next = InputSettings.withoutDevice(root.values, name)

        if (InputSettings.serialize(next) === InputSettings.serialize(root.values))
            return false

        root.optionsEdited(InputSettings.serialize(next))
        root.reloadPending = true
        root.scheduleApply()

        return true
    }

    // =================================
    // APPLYING
    // =================================

    function scheduleApply() {
        root.fresh = false

        if (root.ready)
            applyTimer.restart()
    }

    // True while the next batch only follows a start or a reload: Hyprland has
    // just loaded its config, and maybe exactly these options with it.
    property bool fresh: false

    function scheduleReapply() {
        // An edit that waits is sent in any case.
        if (!applyTimer.running)
            root.fresh = true

        applyTimer.restart()
    }

    // One batch for a burst of edits (a slider drag).
    Timer {
        id: applyTimer

        interval: 250
        repeat: false

        onTriggered: root.applyNow()
    }

    // Hyprland's own `kb_options`, or null while they have not been read: a
    // Caps Lock or layout-switch choice is then left out, never written over
    // options from the person's own config (R53).
    function currentKbOptions() {
        const value = root.hyprValues["input:kb_options"]

        return typeof value === "string" ? value : null
    }

    function applyNow() {
        if (!root.ready || root.configDirectory === "")
            return

        if (root.step !== null || (reader.running && (root.currentKbOptions() === null || root.modeWanted !== root.modeSent))) {
            // Something is running, or Hyprland's own kb_options (and its
            // limits, read together) are still being read for the first
            // time, or a mode would change what is being read: try again
            // when it is done.
            applyTimer.restart()
            return
        }

        root.failures = []

        if (root.reloadPending) {
            root.reloadPending = false

            // The file first: hyprland.lua usually loads it, and the reload
            // must not bring back what was just removed. Without kb_options:
            // what Hyprland has now may be DynoShell's own choice, so the
            // person's are read after the reload and written then.
            root.phase = "clearing"
            root.fresh = true
            root.queue = [
                { label: "write", text: root.luaText(null) },
                { command: ["hyprctl", "reload"], label: "reload" }
            ]
            root.runNext()
            return
        }

        root.writeAndEval()
    }

    function luaText(kb) {
        return InputSettings.fileText(root.values, kb, root.ipcPrefix, {
            context: root.colourContext,
            shaderDir: root.shaderDirectory,
            info: root.hyprInfo,
            glass: root.glass,
            glassXray: root.glassXray
        })
    }

    // The options that were last sent. A change made from outside this
    // manager (Reset to defaults, an imported settings file) is noticed by
    // comparing with it: an option that disappeared needs a reload.
    property var appliedValues: ({})

    onOptionsTextChanged: {
        if (!root.ready)
            return

        // Read the new text itself: `values` may not have been re-evaluated yet.
        const now = InputSettings.parse(root.optionsText)

        const gone = Object.keys(root.appliedValues).some(key => !Object.prototype.hasOwnProperty.call(now, key))
            || InputSettings.needsReload(root.appliedValues, now)

        if (gone)
            root.reloadPending = true

        if (InputSettings.serialize(now) !== InputSettings.serialize(root.appliedValues))
            root.scheduleApply()
    }

    // True once a cursor theme or size was sent: going back to the session's
    // own cursor then needs one more `setcursor`.
    property bool cursorWasSet: false

    // Writes the Lua file and sends the same Lua to the running Hyprland:
    // options, then devices, then each gesture, then the cursor.
    function writeAndEval() {
        root.appliedValues = InputSettings.parse(root.optionsText)

        const kb = root.currentKbOptions()
        const text = root.luaText(kb)
        const once = root.fresh ? lua => InputSettings.unlessLoaded(text, lua) : lua => lua
        let lua = once(InputSettings.configLua(root.values, kb, root.hyprInfo, root.colourContext))

        root.fresh = false

        // The options belong under a mode that is on: off, changed, on again
        // in one go, so nothing of it is seen.
        const withMode = root.modeSent !== "" || root.modeWanted !== ""

        if (withMode) {
            lua = [WindowModes.offLua(), lua, root.modeWanted !== "" ? WindowModes.onLua(root.modeOverrides) : ""].filter(t => t !== "").join("\n")
            root.layMode()
        }

        const devices = InputSettings.deviceLua(root.values)
        const steps = [{ label: "write", text: text }]

        const windowLines = InputSettings.glassLua(root.glass, root.glassLaid, root.glassXray)
            .concat(InputSettings.windowLua(root.values, root.hyprInfo, root.colourContext))
            .concat(InputSettings.filterLua(root.values, root.shaderDirectory))

        root.glassLaid = root.glass

        if (lua !== "")
            steps.push({ command: HyprEval.command(lua), label: "eval", mode: withMode })

        if (devices.length > 0)
            steps.push({ command: HyprEval.command(once(devices.join("\n"))), label: "devices" })

        for (const gesture of InputSettings.gestureEvals(root.values, root.ipcPrefix))
            steps.push({ command: HyprEval.command(once(gesture)), label: "gesture" })

        // Animations, window rules and the colour filter.
        if (windowLines.length > 0)
            steps.push({ command: HyprEval.command(once(windowLines.join("\n"))), label: "windows" })

        let cursor = InputSettings.cursorChoice(root.values, root.sessionCursorTheme, root.sessionCursorSize)

        if (cursor === null && root.cursorWasSet)
            cursor = InputSettings.cursorChoice({ cursorSize: root.sessionCursorSize }, root.sessionCursorTheme, root.sessionCursorSize)

        if (cursor !== null) {
            steps.push({ command: ["hyprctl", "setcursor", cursor.theme, String(cursor.size)], label: "cursor" })
            root.cursorWasSet = InputSettings.cursorChoice(root.values, "", 24) !== null
        }

        root.queue = steps
        root.runNext()
    }

    function runNext() {
        if (root.queue.length === 0 && root.phase === "reloading") {
            // Hyprland has reloaded: read what it holds now before building the Lua.
            root.phase = "reading"
            root.step = { label: "read" }
            root.busy = true
            root.startReader(true)
            watchdog.restart()
            return
        }

        if (root.queue.length === 0) {
            const label = root.step !== null ? root.step.label : ""
            const onlyFile = label === "write"

            root.step = null
            root.busy = false
            root.phase = ""

            if (root.afterReload())
                return

            // A mode came or went: nothing the person did.
            if (label === "mode") {
                if (root.failures.length > 0) {
                    root.report(root.failureText(), true)
                    return
                }

                root.sendMode()
                return
            }

            if (root.failures.length > 0)
                root.report(root.failureText(), true)
            else
                root.report(onlyFile ? "Saved." : "Applied.", false)

            if (!onlyFile) {
                root.refresh()

                if (root.openRead)
                    root.readOpen()
            }

            root.sendMode()
            return
        }

        const next = root.queue[0]

        root.queue = root.queue.slice(1)
        root.step = next
        root.busy = true

        if (next.label === "write") {
            if (next.text === root.writtenText) {
                root.runNext()
                return
            }

            watchdog.restart()
            luaFile.setText(next.text)
            return
        }

        if (next.label === "reload") {
            root.phase = "reloading"
            root.ownReload = true
            root.modeDoubt = true
        }

        runner.command = next.command
        runner.running = true
        watchdog.restart()
    }

    // One step did not work. The next ones still run, unless Hyprland does
    // not answer at all (`giveUp`) or did not reload.
    function stepFailed(message, giveUp) {
        const label = root.step !== null ? root.step.label : ""

        watchdog.stop()
        root.failures = root.failures.concat([{ label: label, message: message }])

        // The mode, or the options together with it.
        if (root.step !== null && root.step.mode === true)
            root.modeFailed()

        if (!giveUp && label !== "reload") {
            root.runNext()
            return
        }

        root.queue = []
        root.step = null
        root.busy = false
        root.phase = ""
        root.report(root.failureText(), true)
        root.afterReload()
    }

    // The first thing that went wrong, and what to do about it.
    function failureText() {
        const first = root.failures[0]
        const rest = root.failures.length > 1 ? " (" + (root.failures.length - 1) + " more did not work either.)" : ""

        if (first.label === "gesture")
            return first.message + " A gesture in your own Hyprland config probably uses the same fingers and direction"
                + " (for example a \"swipe\" gesture). Turn that one off there, then reload Hyprland." + rest

        if (first.label === "cursor")
            return first.message + " The cursor theme may not be installed for Hyprland. The choice is saved." + rest

        if (first.label === "write")
            return first.message + " The change works until Hyprland restarts. Check that " + root.configDirectory + " can be written." + rest

        return first.message
            + " The choice is saved. It needs Hyprland 0.55+ with a Lua config. Press the button again once Hyprland answers." + rest
    }

    function report(text, isError) {
        root.status = text
        root.statusIsError = isError
    }

    Command {
        id: runner

        stdout: StdioCollector {
            id: runnerOutput
        }

        stderr: StdioCollector {
        }

        onExited: (exitCode, exitStatus) => {
            watchdog.stop()

            if (root.step === null)
                return

            const output = String(runnerOutput.text).trim()

            // A failed eval can still exit 0: the reply decides.
            if (exitCode !== 0 || output.indexOf("ok") !== 0) {
                const why = InputSettings.errorText(output)

                root.stepFailed("Hyprland did not accept the change" + (why !== "" ? " (" + why + ")." : "."), false)
                return
            }

            if (root.step.mode === true)
                root.modeTries = 0

            root.runNext()
        }
    }

    Timer {
        id: watchdog

        interval: root.commandTimeoutMs
        repeat: false

        onTriggered: {
            if (root.step === null)
                return

            // Give up first, then stop the programs (their exit is then ignored).
            root.stepFailed(root.step.label === "write" ? "The settings file was not written in time." : "Hyprland did not answer in time.", true)
            runner.running = false
            reader.running = false
        }
    }

    FileView {
        id: luaFile

        path: root.luaFilePath

        atomicWrites: true

        onSaved: {
            if (root.step === null || root.step.label !== "write")
                return

            watchdog.stop()
            root.writtenText = root.step.text
            root.runNext()
        }

        onSaveFailed: error => {
            root.writtenText = ""

            if (root.step !== null && root.step.label === "write")
                root.stepFailed("The settings file could not be written (error " + error + ").", false)
        }
    }

    // =================================
    // READING HYPRLAND
    // =================================

    readonly property var optionNames: InputSettings.hyprNames()

    function refresh() {
        root.readTries = 0
        root.startReader(false)
    }

    // Hyprland says nothing while it is very busy (at a login). That is no
    // reading: what was known stays, and it is asked again a few times.
    property int readTries: 0

    Timer {
        id: readRetry

        interval: 500 * root.readTries
        onTriggered: root.startReader(false)
    }

    // `fresh` marks a read that was started after a reload; one that was
    // already running (started before it) is read again.
    property bool readerFresh: false
    property bool readAgain: false

    // True when a mode may still be on in Hyprland that DynoShell does not
    // count on: from an earlier run, or after a reload (Hyprland keeps every
    // value when the config has a mistake in it). The next read ends it first.
    property bool modeDoubt: true

    function startReader(fresh) {
        if (!root.ready || reader.running)
            return

        root.readerFresh = fresh

        reader.command = [
            "sh",
            "-c",
            (root.modeDoubt ? "hyprctl eval '" + WindowModes.offLua() + "' >/dev/null 2>&1; " : "") + "for o in \"$@\"; do hyprctl -j getoption \"$o\" 2>/dev/null | tr -d '\\n'; echo; done;"
                + " echo " + InputSettings.DESCRIPTIONS_MARK + "; hyprctl descriptions 2>/dev/null; echo; echo " + InputSettings.VALUES_MARK + "; " + WindowOptions.valuesCommand() + " 2>/dev/null || :",
            "dynoshell"
        ].concat(root.optionNames)

        root.modeDoubt = false
        reader.running = true
        readerTimeout.restart()
    }

    // A read that never answers is stopped, so an apply waiting for it
    // (applyNow) goes on; its output is then ignored (non-zero exit).
    Timer {
        id: readerTimeout

        interval: root.commandTimeoutMs
        repeat: false

        onTriggered: {
            if (reader.running && root.phase !== "reading")
                reader.running = false
        }
    }

    Command {
        id: reader

        stdout: StdioCollector {
            id: readerOutput
        }

        onExited: (exitCode, exitStatus) => {
            if (root.phase === "reading" && !root.readerFresh || root.readAgain) {
                root.readAgain = false
                root.startReader(root.phase === "reading")
                return
            }

            const read = InputSettings.parseReading(readerOutput.text, root.optionNames)

            // A read that was stopped (the watchdog), failed or got no answer
            // leaves the values as they were rather than storing nothing.
            if (exitCode !== 0 || Object.keys(read.values).length === 0) {
                root.modeDoubt = true
                if (root.phase !== "reading" && root.readTries < 4) {
                    root.readTries++
                    readRetry.restart()
                }
            } else {
                root.readTries = 0

                // An answer without the descriptions keeps the limits known so far.
                if (read.info !== null)
                    root.hyprInfo = read.info

                // While a mode is on, what it turned off is not what counts.
                if (root.phase !== "reading") {
                    for (const name of WindowModes.names(root.modeLaid)) {
                        if (root.hyprValues[name] !== undefined)
                            read.values[name] = root.hyprValues[name]
                        else
                            delete read.values[name]
                    }
                }

                root.hyprValues = read.values
            }

            if (root.phase === "reading") {
                watchdog.stop()
                root.phase = ""
                root.step = null
                root.busy = false
                root.writeAndEval()
            } else {
                root.sendMode()
            }
        }
    }

    // =================================
    // WHAT IS OPEN
    // =================================

    // For Settings > Windows, read when the page asks: the apps and panels
    // that are open (to make a rule from), the animations that count now, and
    // the workspaces and screens.
    property var openApps: []
    property var openLayers: []
    property var liveAnimations: ({})
    property var openWorkspaces: []
    property var openScreens: []
    property bool openRead: false

    // Set by the page while it shows them: then they are read again whenever
    // Hyprland says that something opened, closed or changed.
    property bool watchOpen: false
    readonly property var openEvents: ["openwindow", "closewindow", "windowtitlev2", "movewindowv2", "changefloatingmode", "fullscreen", "openlayer", "closelayer",
        "createworkspacev2", "destroyworkspacev2", "moveworkspacev2", "renameworkspace", "monitoraddedv2", "monitorremovedv2"]

    onWatchOpenChanged: {
        if (root.watchOpen)
            root.readOpen()
    }

    // Events come in bursts, and one that comes while reading counts too.
    Timer {
        id: openAgain

        interval: 300
        onTriggered: openReader.running ? openAgain.restart() : root.readOpen()
    }

    function readOpen() {
        if (!root.ready || openReader.running)
            return

        openReader.running = true
    }

    Command {
        id: openReader

        command: ["sh", "-c", "hyprctl -j clients; echo \"$1\"; hyprctl -j layers; echo \"$1\"; hyprctl -j animations; echo \"$1\"; hyprctl -j workspaces; echo \"$1\"; hyprctl -j monitors", "dynoshell", InputSettings.PART_MARK]

        stdout: StdioCollector {
            id: openOutput
        }

        onExited: (exitCode, exitStatus) => {
            const parts = exitCode === 0 ? openOutput.text.split(InputSettings.PART_MARK) : []

            root.openApps = WindowRules.openApps(parts[0] || "")
            root.openLayers = WindowRules.openLayers(parts[1] || "")
            root.liveAnimations = WindowAnimations.parseLive(parts[2] || "")
            root.openWorkspaces = WindowPlaces.openWorkspaces(parts[3] || "")
            root.openScreens = WindowPlaces.openScreens(parts[4] || "")
            root.openRead = true
        }
    }

    // =================================
    // MICE AND TOUCHPADS
    // =================================

    // [{ name, touchpad }] from the last read; empty until read.
    property var devices: []
    property bool devicesRead: false

    function readDevices() {
        if (!root.ready || devicesReader.running)
            return

        devicesReader.running = true
    }

    Command {
        id: devicesReader

        command: ["hyprctl", "-j", "devices"]

        stdout: StdioCollector {
            id: devicesOutput
        }

        onExited: (exitCode, exitStatus) => {
            root.devices = exitCode === 0 ? InputSettings.parseDevices(devicesOutput.text) : []
            root.devicesRead = true
        }
    }

    // =================================
    // CURSOR
    // =================================

    // The theme and size the cursor has now (chosen, else the session's).
    readonly property var cursorNow:
        InputSettings.cursorNow(root.values, root.sessionCursorTheme, root.sessionCursorSize)

    // "Zoom the screen" (Settings > Accessibility, R53): zooms in around the
    // cursor to the chosen level, or back out.
    function toggleZoom() {
        if (!root.ready)
            return false

        return root.setOption("zoomFactor", InputSettings.zoomToggleTarget(root.values, root.effective))
    }

    // True while "Find my cursor" shows the big cursor.
    property bool findingCursor: false

    // Makes the cursor three times bigger for a moment, then puts it back.
    function findCursor() {
        if (!root.ready || root.findingCursor || cursorRunner.running)
            return false

        const now = root.cursorNow

        root.findingCursor = true
        cursorRunner.command = ["hyprctl", "setcursor", now.theme, String(Math.min(160, now.size * 3))]
        cursorRunner.running = true
        findTimer.restart()

        return true
    }

    Timer {
        id: findTimer

        interval: root.findCursorMs
        repeat: false

        onTriggered: {
            const now = root.cursorNow

            cursorRunner.running = false
            cursorRunner.command = ["hyprctl", "setcursor", now.theme, String(now.size)]
            cursorRunner.running = true
            root.findingCursor = false
        }
    }

    Process {
        id: cursorRunner
    }

    // Installed cursor themes, read when the Cursor tab asks:
    // [{ name, folder, kind, file, entries }], and { name: picture } for the
    // themes whose arrow could be read.
    property var cursorThemes: []
    property var cursorPreviews: ({})
    property bool scanningThemes: false
    property bool themesScanned: false

    // Looks in the person's icon folders first, then the system's.
    readonly property string themeScanScript:
        "set -- \"${XDG_DATA_HOME:-$HOME/.local/share}/icons\" \"$HOME/.icons\"\n"
        + "IFS=:; for x in ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do set -- \"$@\" \"$x/icons\"; done; unset IFS\n"
        + "for base in \"$@\"; do\n"
        + "  [ -d \"$base\" ] || continue\n"
        + "  for d in \"$base\"/*/; do\n"
        + "    d=${d%/}; n=${d##*/}; x=; h=; f=\n"
        + "    [ -d \"$d/cursors\" ] && x=1\n"
        + "    if [ -f \"$d/manifest.hl\" ] || [ -f \"$d/manifest.toml\" ] || [ -d \"$d/hyprcursors\" ]; then h=1; fi\n"
        + "    [ -n \"$x$h\" ] || continue\n"
        + "    kind=xcursor; [ -n \"$h\" ] && kind=hyprcursor; [ -n \"$x\" ] && [ -n \"$h\" ] && kind=both\n"
        + "    if [ -n \"$x\" ]; then for c in left_ptr default arrow top_left_arrow; do if [ -f \"$d/cursors/$c\" ]; then f=\"$d/cursors/$c\"; break; fi; done; fi\n"
        + "    printf 'T\\t%s\\t%s\\t%s\\t%s\\n' \"$n\" \"$d\" \"$kind\" \"$f\"\n"
        + "    if [ -n \"$f\" ]; then printf 'H\\t'; od -An -v -tu4 -N 784 \"$f\" | tr -s ' \\n' '  '; echo; fi\n"
        + "  done\n"
        + "done\n"

    // Reads one image of each theme: arguments are name, file, position, bytes.
    readonly property string themeReadScript:
        "while [ $# -ge 4 ]; do printf 'I\\t%s\\t' \"$1\"; od -An -v -tu4 -j \"$3\" -N \"$4\" \"$2\" | tr -s ' \\n' '  '; echo; shift 4; done\n"

    function scanCursorThemes() {
        if (!root.ready || root.scanningThemes)
            return

        root.scanningThemes = true
        themeScanner.command = ["sh", "-c", root.themeScanScript, "dynoshell"]
        themeScanner.running = true
    }

    Command {
        id: themeScanner

        stdout: StdioCollector {
            id: themeScanOutput
        }

        onExited: (exitCode, exitStatus) => {
            const themes = PointerTools.parseThemeScan(themeScanOutput.text)
            const asks = PointerTools.previewRequests(themes, 32)

            root.cursorThemes = themes

            if (asks.length === 0) {
                root.scanningThemes = false
                root.themesScanned = true
                return
            }

            let args = []

            for (const a of asks)
                args = args.concat([a.name, a.file, String(a.position), String(a.bytes)])

            themeReader.command = ["sh", "-c", root.themeReadScript, "dynoshell"].concat(args)
            themeReader.running = true
        }
    }

    Command {
        id: themeReader

        stdout: StdioCollector {
            id: themeReadOutput
        }

        onExited: (exitCode, exitStatus) => {
            root.cursorPreviews = PointerTools.parsePreviews(themeReadOutput.text)
            root.scanningThemes = false
            root.themesScanned = true
        }
    }

    onReadyChanged: {
        if (!root.ready)
            return

        root.refresh()

        // Make the file exist and apply what is stored (after an update).
        if (root.changedCount > 0)
            root.scheduleReapply()
    }

    property bool ownReload: false
    property bool reloadedMeanwhile: false

    // Hyprland was reloaded by someone else: everything is read and sent again.
    function reloaded() {
        root.modeSent = ""
        root.modeLaid = ({})
        root.modeDoubt = true

        if (reader.running)
            root.readAgain = true
        else
            root.refresh()

        if (root.changedCount > 0)
            root.scheduleReapply()
    }

    // At the end of a batch: true when there was such a reload.
    function afterReload() {
        const happened = root.reloadedMeanwhile

        root.ownReload = false
        root.reloadedMeanwhile = false

        if (happened)
            root.reloaded()

        return happened
    }

    // Hyprland discards run-time options when its config is reloaded.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (root.watchOpen && root.openEvents.indexOf(event.name) >= 0)
                openAgain.restart()

            if (!root.ready || event.name !== "configreloaded")
                return

            // The reload that a batch does itself is part of it. Another one
            // in the meantime is dealt with when the batch is done.
            if (root.step !== null && root.ownReload)
                root.ownReload = false
            else if (root.step !== null)
                root.reloadedMeanwhile = true
            else
                root.reloaded()
        }
    }
}
