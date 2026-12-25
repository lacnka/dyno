import QtQuick
import Quickshell.Io
import "../data/SystemLevels.js" as SystemLevels

// Output volume (PipeWire, `wpctl`) and screen brightness (`brightnessctl` for
// the built-in panel, `ddcutil` / DDC-CI for external monitors).
//
// One brightness value (`setBrightness`) drives every screen: the built-in
// panel and each external monitor that answers DDC/CI. Each screen also has
// its own level (`setScreenBrightness`), and the brightness keys
// (`stepBrightness`) move each from where it is (R78). `brightness` is the
// level of the screen that leads: the built-in one while it is on, otherwise
// the first external one.
//
// Asking for the monitors takes ddcutil seconds and talks to each cable, so it
// happens once for the screens that are there, and again only when one is added
// or one stopped answering.
//
// While `monitoring` is true, changes made elsewhere are noticed without
// polling the volume: `pactl subscribe` reports sink events and the volume is
// re-read once per burst of events. If pactl is missing or keeps failing, the
// volume falls back to the slow timer. The panel brightness is re-read when
// the kernel reports a backlight change (`udevadm monitor`, R53); only when
// that is not available is it re-read on the slow timer (only while
// monitoring and only if a backlight answered). Slider drags are coalesced: at
// most one set command runs at a time and only the newest requested value is
// applied after it finishes. Each feature is "available" only after its tool
// answered. A backlight that never answered is not polled again; a volume
// that cannot be read (PipeWire not running yet, no output device) is tried
// again on the slow timer while monitoring, and the reason is logged once.
QtObject {
    id: root

    property bool monitoring: false

    property int volume: 0
    property bool muted: false
    property bool volumeAvailable: false

    // Output device generation (R57): goes up for each reading that belongs
    // to a device switch or to the volume coming online, so the HUD treats
    // that reading as a new baseline instead of a change.
    property int volumeOutput: 0
    // True while the volume just read belongs to an output switch (the new device's own volume), not to a change
    // the user made: the shell plays no volume tick for it (R67).
    property bool volumeFromSwitch: false
    property double outputSwitchedAt: 0

    // Why the volume cannot be read ("" while it can). Logged when it changes.
    property string volumeProblem: ""

    // The screens that are on ("eDP-1", "DP-1"); empty while that is not known.
    property var screens: []

    // Built-in panel (brightnessctl) and external monitors (ddcutil).
    property bool internalBrightnessAvailable: false
    property int internalBrightness: 0
    property var externalDisplays: []          // [{ bus, name, output, max, percent }]

    readonly property bool brightnessAvailable: internalBrightnessAvailable || externalDisplays.length > 0

    // A laptop on a desk with its own screen off: the monitor is what is looked at.
    readonly property bool panelLeads: root.internalBrightnessAvailable
        && (root.externalDisplays.length === 0 || SystemLevels.builtInIsOn(root.screens))
    readonly property string brightnessScreen: root.panelLeads ? "panel" : root.externalDisplays.length > 0 ? String(root.externalDisplays[0].bus) : ""
    readonly property int brightness: root.panelLeads ? root.internalBrightness
        : root.externalDisplays.length > 0 ? root.externalDisplays[0].percent : 0

    // Every screen that can be set: [{ id, name, output, level }].
    readonly property var screenLevels: (root.internalBrightnessAvailable && SystemLevels.builtInIsOn(root.screens)
            ? [{ id: "panel", name: "Built-in screen", output: "", level: root.internalBrightness }] : [])
        .concat(root.monitorLevels)
    readonly property var monitorLevels: root.externalDisplays.map(d => ({ id: String(d.bus), name: d.name || "External monitor", output: d.output, level: d.percent }))

    // The external screens that cannot, and why: [{ output, reason }].
    readonly property var unreachableScreens: root.lastDdcDetect === 0 || root.probedKey !== root.externalKey || (root.probing && root.externalDisplays.length === 0) ? []
        : SystemLevels.unreachableScreens(root.externalScreens, root.externalDisplays, root.ddcProblem, root.refusedOutputs)

    readonly property var externalScreens: SystemLevels.externalScreens(root.screens)
    readonly property string externalKey: root.externalScreens.join(" ")

    property double lastDdcDetect: 0
    // What the last look for monitors was for, and what it said.
    property string probedKey: ""
    property string ddcProblem: ""
    property var refusedOutputs: []
    property bool probing: false
    property bool started: false

    // Slow poll for what has no event source (milliseconds; tests lower it).
    property int pollInterval: 4000
    property real backoffScale: 1.0         // tests shorten the restart delay

    // Volume events. While none come (pactl is missing or keeps failing) the
    // volume joins the slow poll.
    readonly property bool pactlLive: root.volumeEvents.live

    // Newest value waiting for the running set command; -1 = none.
    property int pendingVolume: -1
    // The same for each screen ("panel" or the bus of a monitor).
    property var pendingLevels: ({})

    function refreshVolume() {
        if (!volumeQuery.running && !volumeSet.running && root.pendingVolume < 0)
            volumeQuery.running = true
    }

    function refreshBrightness() {
        if (!brightnessQuery.running && !brightnessSet.running && root.pendingLevels.panel === undefined)
            brightnessQuery.running = true
    }

    function refresh() {
        root.refreshVolume()
        root.refreshBrightness()
        root.detectExternalDisplays(false)
    }

    // What the slow timer re-reads: brightness if a backlight answered and no
    // backlight events arrive, and volume only while no event source is
    // delivering changes.
    function pollTick() {
        if (root.internalBrightnessAvailable && !root.backlightLive)
            root.refreshBrightness()

        if (!root.volumeAvailable || !root.pactlLive)
            root.refreshVolume()
    }

    function reportVolumeProblem(problem) {
        if (problem === root.volumeProblem)
            return

        if (problem !== "")
            console.warn("[Levels] The volume cannot be read (wpctl get-volume @DEFAULT_AUDIO_SINK@):", problem)
        else
            console.log("[Levels] The volume can be read again.")

        root.volumeProblem = problem
    }

    // =================================
    // LOOKING FOR EXTERNAL MONITORS
    // =================================

    // Once; `force` looks again.
    function detectExternalDisplays(force) {
        // (While this object is still being made, `screens` may not be set yet.)
        if (!root.started || root.probing || (!force && root.lastDdcDetect !== 0))
            return

        // Only a built-in screen: there is nobody to ask.
        if (root.screens.length > 0 && root.externalScreens.length === 0) {
            root.externalDisplays = []
            root.probedKey = ""
            return
        }

        root.startProbe()
        root.probedKey = root.externalKey
        ddcDetect.running = true
    }

    // The levels are on the screen again: a monitor has buttons of its own. One
    // that is known is only asked for its level.
    function lookAgain() {
        if (root.probing || Date.now() - root.lastDdcDetect <= 60000)
            return

        if (root.externalDisplays.length === 0 || root.externalKey !== root.probedKey)
            return root.detectExternalDisplays(true)

        root.startProbe()
        root.rereading = true
        root.ddcProbeQueue = root.externalDisplays
        root.probeNextDisplay()
    }

    // The screens changed, and what is there had a moment to wake up.
    function screensSettled() {
        if (root.probing)
            return screensSettle.restart()

        const before = root.probedKey.split(" ")

        if (root.externalKey === root.probedKey)
            return

        if (root.externalScreens.some(name => before.indexOf(name) < 0) || root.externalDisplays.some(d => d.output === ""))
            return root.detectExternalDisplays(true)

        // Only fewer.
        root.probedKey = root.externalKey
        root.externalDisplays = root.externalDisplays.filter(d => root.externalScreens.indexOf(d.output) >= 0)
    }

    // The detected displays are asked for their level one after another.
    property var ddcProbeQueue: []
    property var ddcProbeResults: []
    property bool rereading: false

    // What was asked for meanwhile: a monitor that is found gets it too.
    property int askedLevel: -1
    property int askedStep: 0
    property var askedScreens: ({})

    function startProbe() {
        const busy = {}

        // What a monitor says while it is being set may be the old level.
        if (ddcSet.running)
            root.externalDisplays.forEach(d => { busy[d.bus] = true })

        root.lastDdcDetect = Date.now()
        root.probing = true
        root.rereading = false
        root.ddcProbeQueue = []
        root.ddcProbeResults = []
        root.askedLevel = -1
        root.askedStep = 0
        root.askedScreens = busy
    }

    function probeNextDisplay() {
        if (root.ddcProbeQueue.length === 0)
            return root.probed()

        const display = root.ddcProbeQueue[0]
        root.ddcProbeQueue = root.ddcProbeQueue.slice(1)

        ddcGet.display = display
        ddcGet.command = SystemLevels.ddcGetCommand(display.bus)
        ddcGet.running = true
    }

    function probed() {
        const lost = root.rereading && root.ddcProbeResults.length < root.externalDisplays.length
        const wanted = []

        // (A level set meanwhile counts: it was read before or after that.)
        const displays = root.ddcProbeResults.map(found => {
            const known = root.externalDisplays.find(d => d.bus === found.bus)

            if (known && root.askedScreens[found.bus])
                return Object.assign({}, found, { percent: known.percent })

            const level = root.askedLevel >= 0 ? root.askedLevel : found.percent + root.askedStep

            if (level !== found.percent)
                wanted.push([String(found.bus), level])
            return found
        })

        root.probing = false

        // One that was known does not answer any more.
        if (lost)
            return root.detectExternalDisplays(true)

        root.externalDisplays = displays
        wanted.forEach(w => root.putLevel(w[0], w[1]))
        root.flushBrightness()
    }

    // =================================
    // VOLUME
    // =================================

    function setVolume(percent) {
        if (!root.volumeAvailable)
            return false

        root.volume = Math.max(0, Math.min(100, Math.round(Number(percent) || 0)))
        root.pendingVolume = root.volume
        root.flushVolume()

        return true
    }

    function flushVolume() {
        if (volumeSet.running || root.pendingVolume < 0)
            return

        volumeSet.command = SystemLevels.volumeSetCommand(root.pendingVolume)
        root.pendingVolume = -1
        volumeSet.running = true
    }

    function toggleMute() {
        if (!root.volumeAvailable || muteToggle.running)
            return false

        root.muted = !root.muted
        muteToggle.running = true

        return true
    }

    // =================================
    // BRIGHTNESS
    // =================================

    // Every screen to the same level.
    function setBrightness(percent) {
        const level = Math.round(Number(percent) || 0)

        if (root.probing) {
            root.askedLevel = root.clampLevel(level)
            root.askedStep = 0
        }

        if (!root.brightnessAvailable)
            return false

        root.controlled().forEach(screen => root.putLevel(screen.id, level))
        root.flushBrightness()

        return true
    }

    // A brightness key: every screen so much brighter or darker than it is.
    function stepBrightness(step) {
        // A monitor may have been asleep, or without DDC/CI, at the last look.
        if (root.externalDisplays.length === 0 && root.externalScreens.length > 0)
            root.lookAgain()

        if (root.probing) {
            if (root.askedLevel >= 0)
                root.askedLevel = root.clampLevel(root.askedLevel + step)
            else
                root.askedStep += step
        }

        if (!root.brightnessAvailable)
            return false

        // Nobody watches the built-in screen: another program may have changed
        // it, so the step is made from what it says now.
        const unread = root.internalBrightnessAvailable && !root.monitoring && !brightnessSet.running && root.pendingLevels.panel === undefined

        if (unread) {
            root.unreadStep += step
            brightnessQuery.running = true
        }

        root.controlled().filter(screen => !unread || screen.id !== "panel").forEach(screen => root.putLevel(screen.id, screen.level + step))
        root.flushBrightness()

        return true
    }

    // The step that waits for the level of the built-in screen.
    property int unreadStep: 0

    // One screen (an `id` of `screenLevels`).
    function setScreenBrightness(id, percent) {
        if (!root.controlled().some(screen => screen.id === id))
            return false

        root.putLevel(id, Math.round(Number(percent) || 0))
        root.flushBrightness()

        return true
    }

    // What the levels go to. A built-in panel whose screen is off is set too:
    // it has the right level when it comes back.
    function controlled() {
        return (root.internalBrightnessAvailable ? [{ id: "panel", level: root.internalBrightness }] : []).concat(root.monitorLevels)
    }

    function clampLevel(percent) {
        return Math.max(SystemLevels.MINIMUM_BRIGHTNESS, Math.min(100, percent))
    }

    function putLevel(id, percent) {
        const level = root.clampLevel(percent)

        if (id === "panel")
            root.internalBrightness = level
        else
            root.externalDisplays = root.externalDisplays.map(d => String(d.bus) === id ? Object.assign({}, d, { percent: level }) : d)

        root.askedScreens[id] = true
        root.pendingLevels[id] = level
    }

    function flushBrightness() {
        if (!brightnessSet.running && root.pendingLevels.panel !== undefined) {
            brightnessSet.command = SystemLevels.brightnessSetCommand(root.pendingLevels.panel)
            delete root.pendingLevels.panel
            brightnessSet.running = true
        }

        if (!ddcSet.running) {
            const due = root.externalDisplays.filter(d => root.pendingLevels[d.bus] !== undefined)

            if (due.length > 0) {
                ddcSet.command = SystemLevels.ddcSetCommand(due)
                due.forEach(d => { delete root.pendingLevels[d.bus] })
                ddcSet.running = true
            }
        }
    }

    // =================================
    // PROCESSES
    // =================================

    readonly property var volumeQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]

        stderr: StdioCollector {
            id: volumeQueryError
        }

        onExited: (exitCode, exitStatus) => {
            const parsed = SystemLevels.parseVolume(volumeQueryOutput.text)

            root.reportVolumeProblem(parsed !== null ? ""
                : SystemLevels.volumeProblem(exitCode, volumeQueryError.text, volumeQueryOutput.text))
        }

        stdout: StdioCollector {
            id: volumeQueryOutput

            onStreamFinished: {
                const parsed = SystemLevels.parseVolume(this.text)
                const now = Date.now()

                if (parsed && !root.volumeAvailable)
                    root.outputSwitchedAt = now

                // Do not fight a drag that is still being applied.
                if (parsed && root.pendingVolume < 0 && !volumeSet.running) {
                    root.volumeFromSwitch = SystemLevels.withinSettle(now, root.outputSwitchedAt)
                    if (root.volumeFromSwitch)
                        root.volumeOutput += 1

                    root.volume = parsed.percent
                    root.muted = parsed.muted
                }

                root.volumeAvailable = parsed !== null
            }
        }
    }

    readonly property var volumeSet: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        onExited: Qt.callLater(() => {
            root.flushVolume()
            root.refresh()
        })
    }

    readonly property var muteToggle: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]

        onExited: Qt.callLater(root.refresh)
    }

    readonly property var brightnessQuery: Process {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: SystemLevels.BRIGHTNESS_QUERY_COMMAND

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = SystemLevels.parseBrightness(this.text)

                root.internalBrightnessAvailable = parsed !== null

                if (parsed !== null && root.pendingLevels.panel === undefined && !brightnessSet.running)
                    root.internalBrightness = parsed

                if (parsed !== null && root.unreadStep !== 0) {
                    root.putLevel("panel", root.internalBrightness + root.unreadStep)
                    Qt.callLater(root.flushBrightness)
                }
                root.unreadStep = 0
            }
        }
    }

    readonly property var brightnessSet: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        onExited: Qt.callLater(() => {
            root.flushBrightness()
            root.refresh()
        })
    }

    readonly property var ddcDetect: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: SystemLevels.DDC_DETECT_COMMAND

        stdout: StdioCollector { id: ddcFound }
        stderr: StdioCollector { id: ddcErrors }

        // Continue only once the process is gone: a Process cannot be
        // restarted from inside its own stream callback.
        onExited: exitCode => {
            root.ddcProblem = SystemLevels.ddcProblem(exitCode, ddcErrors.text)
            root.refusedOutputs = []
            root.ddcProbeQueue = SystemLevels.parseDdcDisplays(ddcFound.text)
            root.probeNextDisplay()
        }
    }

    readonly property var ddcGet: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        property var display: null

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = SystemLevels.parseDdcBrightness(this.text)

                if (parsed !== null && ddcGet.display) {
                    root.ddcProbeResults = root.ddcProbeResults.concat([{
                        bus: ddcGet.display.bus,
                        name: ddcGet.display.name,
                        output: ddcGet.display.output,
                        max: parsed.max,
                        percent: parsed.percent
                    }])
                } else if (ddcGet.display) {
                    root.refusedOutputs = root.refusedOutputs.concat([ddcGet.display.output])
                }
            }
        }

        onExited: root.probeNextDisplay()
    }

    // Writing to a monitor takes a while; later drags are coalesced.
    readonly property var ddcSet: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        onExited: exitCode => {
            Qt.callLater(root.flushBrightness)

            // Unplugged, asleep, or it has another bus now.
            if (exitCode !== 0 && Date.now() - root.lastDdcDetect > 60000)
                Qt.callLater(root.detectExternalDisplays, true)
        }
    }

    // One read follows a burst of events (a slider drag in another app emits
    // dozens).
    readonly property var volumeEvents: PactlEvents {
        wanted: root.monitoring && root.volumeAvailable
        backoffScale: root.backoffScale

        onLine: text => {
            if (!SystemLevels.isVolumeEvent(text))
                return

            if (SystemLevels.isOutputSwitchEvent(text))
                root.outputSwitchedAt = Date.now()

            root.volumeEvents.retry()
            volumeEventDebounce.restart()
        }
    }

    readonly property var volumeEventDebounce: Timer {
        interval: 120
        repeat: false

        onTriggered: root.refreshVolume()
    }

    // Backlight events: one read per burst of changes (a held brightness key
    // sends many). If udevadm is missing or stops, the slow timer reads the
    // brightness instead until monitoring starts again.
    property bool backlightLive: false
    property bool backlightAbandoned: false

    function backlightStopped() {
        root.backlightLive = false

        if (root.monitoring)
            root.backlightAbandoned = true
    }

    readonly property var backlightEvents: Command {
        // The event lines are read as English text (as for every tool here).
        environment: ({ LC_ALL: "C" })

        command: SystemLevels.BACKLIGHT_EVENTS_COMMAND
        running: root.monitoring && root.internalBrightnessAvailable && !root.backlightAbandoned

        stdout: SplitParser {
            onRead: data => {
                if (SystemLevels.isBacklightEvent(data))
                    backlightEventDebounce.restart()
            }
        }

        onRunningChanged: {
            if (running)
                root.backlightLive = true
            else if (root.backlightLive)
                root.backlightStopped()
        }

        onExited: {
            if (root.backlightLive)
                root.backlightStopped()
        }
    }

    readonly property var backlightEventDebounce: Timer {
        interval: 120
        repeat: false

        onTriggered: root.refreshBrightness()
    }

    readonly property var pollTimer: Timer {
        interval: root.pollInterval
        repeat: true
        running: root.monitoring
            && ((root.internalBrightnessAvailable && !root.backlightLive) || !root.volumeAvailable || !root.pactlLive)

        onTriggered: root.pollTick()
    }

    // The brightness and the volume are on the screen (the Control Centre or a
    // page of Settings). The levels can be watched all the time for the
    // Island, so that alone is no moment to look for new monitors (R75).
    property bool shown: false

    onShownChanged: {
        if (!root.shown)
            return
        if (root.volumeEvents.abandoned)
            root.volumeEvents.retry()
        root.lookAgain()
    }

    // A monitor needs a moment before it answers. (The first look is made at
    // the start.)
    onExternalKeyChanged: {
        if (root.started)
            screensSettle.restart()
    }

    readonly property var screensSettle: Timer {
        interval: 3000 * root.backoffScale

        onTriggered: root.screensSettled()
    }

    onMonitoringChanged: {
        if (!root.monitoring)
            return

        // A new monitoring session gives udevadm a fresh chance (and pactl).
        root.backlightAbandoned = false
        root.refresh()
    }

    Component.onCompleted: {
        root.started = true
        root.refresh()
    }
}
