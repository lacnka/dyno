import QtQuick
import Quickshell
import Quickshell.Io
import "../data/AudioDevices.js" as AudioDevices

// Sound devices for Settings > Sound & Display: which speakers or headphones
// play and which microphone records, the microphone's level and mute, and the
// volume of every app that plays sound.
//
// It runs only while `monitoring` is true (the Sound & Display page is open).
// No polling: `pactl subscribe` reports changes, and then everything is read
// once (`pactl --format=json info`, `list sinks`, `list sources`, `list
// sink-inputs`). That needs PulseAudio 16+ or PipeWire's pipewire-pulse; with
// an older pactl, or none, `available` stays false and the page says why.
// If pactl subscribe keeps exiting, the watch stops after a few tries with a
// growing delay; what was read last stays shown.
//
// Changes run one command at a time; while one runs, only the newest value
// for each control waits (a slider drag sends dozens).
QtObject {
    id: root

    property bool monitoring: false

    // Tests shorten the restart delay.
    property real backoffScale: 1.0

    // Read at least once with the JSON format.
    property bool available: false
    property bool loaded: false
    property string problem: ""

    property string defaultSink: ""
    property string defaultSource: ""

    // [{ index, name, label, volume, muted, isDefault, icon }]
    property var outputs: []
    property var inputs: []

    // [{ index, label, detail, volume, muted, paused, iconName }]
    property var streams: []

    // Sound cards and their profiles (turn a card on, pick HDMI or analog...).
    property var cards: []

    // Why there is no real output, read only when there is none:
    // { pipewire, "pipewire-pulse", wireplumber } and the kernel's card count.
    property var services: ({})
    property int alsaCards: -1
    readonly property var diagnosis: AudioDevices.diagnose({
        available: root.available, problem: root.problem, outputs: root.outputs,
        cards: root.cards, services: root.services, alsaCards: root.alsaCards
    })
    property bool restarting: false
    property string message: ""

    // Speaker test ("" or the output name playing) and microphone test
    // ("", "recording", "playing").
    property string testingOutput: ""
    property string micTest: ""
    property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || ""
    readonly property string micTestFile: root.runtimeDir !== "" ? root.runtimeDir + "/dynoshell-mic-test.wav" : ""
    readonly property string testSoundFile: {
        const url = String(Qt.resolvedUrl("../../" + AudioDevices.TEST_SOUND))
        return url.indexOf("file://") === 0 ? decodeURIComponent(url.slice(7)) : ""
    }

    // The output level and balance last asked for, until the next read.
    property var outputLevel: ({ name: "", volume: -1, balance: 0 })

    readonly property var currentInput: AudioDevices.chosen(root.inputs)
    readonly property var currentOutput: AudioDevices.chosen(root.outputs)

    readonly property int maximumPercent: AudioDevices.MAXIMUM_PERCENT

    // `pactl subscribe` state.
    readonly property bool live: root.events.live

    // What the running read has collected so far.
    property string infoText: ""
    property string sinksText: ""
    property string sourcesText: ""
    property string streamsText: ""
    property bool readAgain: false

    // Waiting changes: key -> command; `pendingOrder` keeps their order.
    property var pendingCommands: ({})
    property var pendingOrder: []

    // =================================
    // ACTIONS
    // =================================

    function refresh() {
        if (!root.monitoring)
            return

        if (infoQuery.running || sinksQuery.running || sourcesQuery.running || streamsQuery.running || cardsQuery.running) {
            root.readAgain = true
            return
        }

        root.readAgain = false
        infoQuery.running = true
    }

    function setDefaultOutput(name) {
        return root.queue("default-sink", AudioDevices.setDefaultCommand("sink", name))
    }

    function setDefaultInput(name) {
        return root.queue("default-source", AudioDevices.setDefaultCommand("source", name))
    }

    // A stereo output with a balance keeps it: both levels are sent. Volume
    // and balance share one queue slot, so the newest of either wins.
    function setOutputVolume(percent) {
        const output = root.currentOutput
        if (output === null)
            return false

        const balance = root.outputLevel.name === output.name ? root.outputLevel.balance : output.balance
        const command = output.stereo && balance !== 0
            ? AudioDevices.setBalanceCommand("sink", output.name, percent, balance)
            : AudioDevices.setDeviceVolumeCommand("sink", output.name, percent)

        if (!root.queue("sink-volume", command))
            return false
        root.outputLevel = { name: output.name, volume: AudioDevices.clampPercent(percent), balance: balance }
        return true
    }

    // -1 left only .. 1 right only, at the output's volume.
    function setOutputBalance(balance) {
        const output = root.currentOutput
        if (output === null || !output.stereo)
            return false

        // The level just asked for, not the one read before it was sent.
        const volume = root.outputLevel.name === output.name ? root.outputLevel.volume : output.volume
        const b = Math.max(-1, Math.min(1, Number(balance) || 0))

        if (!root.queue("sink-volume", AudioDevices.setBalanceCommand("sink", output.name, volume, b)))
            return false
        root.outputLevel = { name: output.name, volume: volume, balance: b }
        return true
    }

    function setPort(kind, deviceName, portName) {
        return root.queue(kind + "-port-" + deviceName, AudioDevices.setPortCommand(kind, deviceName, portName))
    }

    function setCardProfile(cardName, profileName) {
        return root.queue("card-" + cardName, AudioDevices.setCardProfileCommand(cardName, profileName))
    }

    function moveStream(index, sinkName) {
        return root.queue("stream-move-" + index, AudioDevices.moveStreamCommand(index, sinkName))
    }

    // Does what the diagnosis offers: turn a card on, or restart PipeWire,
    // its PulseAudio part and WirePlumber (the user's own services).
    function fix() {
        const d = root.diagnosis
        if (d === null)
            return false
        if (d.action === "profile")
            return root.setCardProfile(d.card, d.profile)
        if (d.action === "restart")
            return root.restartSoundSystem()
        return false
    }

    function restartSoundSystem() {
        if (restarter.running)
            return false
        root.restarting = true
        root.message = "Restarting the sound system…"
        restarter.running = true
        return true
    }

    function testOutput(name) {
        const command = AudioDevices.testSoundCommand(name, root.testSoundFile)
        if (command.length === 0 || tester.running)
            return false
        root.testingOutput = name
        tester.command = command
        tester.running = true
        return true
    }

    // Records three seconds from the microphone, then plays them back.
    function testMicrophone(sourceName) {
        const command = AudioDevices.recordCommand(sourceName, root.micTestFile, 3)
        if (command.length === 0 || root.micTest !== "")
            return false
        root.micTest = "recording"
        recorder.command = command
        recorder.running = true
        return true
    }

    function setInputVolume(percent) {
        const input = root.currentInput
        return input !== null
            && root.queue("source-volume", AudioDevices.setDeviceVolumeCommand("source", input.name, percent))
    }

    function setInputMuted(muted) {
        const input = root.currentInput
        return input !== null
            && root.queue("source-mute", AudioDevices.setDeviceMuteCommand("source", input.name, muted))
    }

    function setStreamVolume(index, percent) {
        return root.queue("stream-volume-" + index, AudioDevices.setStreamVolumeCommand(index, percent))
    }

    function setStreamMuted(index, muted) {
        return root.queue("stream-mute-" + index, AudioDevices.setStreamMuteCommand(index, muted))
    }

    function queue(key, command) {
        if (!command || command.length === 0)
            return false

        const next = Object.assign({}, root.pendingCommands)

        if (next[key] === undefined)
            root.pendingOrder = root.pendingOrder.concat([key])

        next[key] = command
        root.pendingCommands = next

        root.runNext()
        return true
    }

    function runNext() {
        if (setter.running || root.pendingOrder.length === 0)
            return

        const key = root.pendingOrder[0]
        const next = Object.assign({}, root.pendingCommands)
        const command = next[key]

        delete next[key]
        root.pendingCommands = next
        root.pendingOrder = root.pendingOrder.slice(1)

        setter.command = command
        setter.running = true
    }

    function readFailed(exitCode, errorText) {
        const detail = String(errorText || "").trim()

        root.available = false
        root.loaded = true
        root.problem = exitCode === 127 || detail.indexOf("not found") >= 0
            ? "pactl is not installed (it comes with pipewire-pulse or pulseaudio)."
            : detail.indexOf("format") >= 0 || detail.indexOf("Invalid") >= 0 || detail.indexOf("unrecognized") >= 0
              ? "This pactl is too old to list devices (PulseAudio 16 or newer is needed)."
              : "The sound server could not be read" + (detail !== "" ? ": " + detail.split("\n")[0] : ".")
        root.checkSystem()
    }

    // The services and the kernel's sound cards (only when something is wrong).
    function checkSystem() {
        if (!serviceQuery.running)
            serviceQuery.running = true
    }

    // =================================
    // PROCESSES
    // =================================

    readonly property var events: PactlEvents {
        wanted: root.monitoring
        backoffScale: root.backoffScale

        onLine: text => {
            if (AudioDevices.isDeviceEvent(text))
                debounce.restart()
        }

        onGaveUp: console.warn("[Audio] pactl subscribe keeps stopping; the device lists are no longer updated.")
    }

    readonly property var infoQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["pactl", "--format=json", "info"]

        stdout: StdioCollector { id: infoOutput }
        stderr: StdioCollector { id: infoErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.readFailed(exitCode, infoErrors.text)
                return
            }

            root.infoText = String(infoOutput.text || "")
            sinksQuery.running = true
        }
    }

    readonly property var sinksQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["pactl", "--format=json", "list", "sinks"]

        stdout: StdioCollector { id: sinksOutput }
        stderr: StdioCollector { id: sinksErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.readFailed(exitCode, sinksErrors.text)
                return
            }

            root.sinksText = String(sinksOutput.text || "")
            sourcesQuery.running = true
        }
    }

    readonly property var sourcesQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["pactl", "--format=json", "list", "sources"]

        stdout: StdioCollector { id: sourcesOutput }
        stderr: StdioCollector { id: sourcesErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.readFailed(exitCode, sourcesErrors.text)
                return
            }

            root.sourcesText = String(sourcesOutput.text || "")
            streamsQuery.running = true
        }
    }

    readonly property var streamsQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["pactl", "--format=json", "list", "sink-inputs"]

        stdout: StdioCollector { id: streamsOutput }
        stderr: StdioCollector { id: streamsErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.readFailed(exitCode, streamsErrors.text)
                return
            }

            root.streamsText = String(streamsOutput.text || "")
            cardsQuery.running = true
        }
    }

    readonly property var cardsQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["pactl", "--format=json", "list", "cards"]

        stdout: StdioCollector { id: cardsOutput }
        stderr: StdioCollector { id: cardsErrors }

        onExited: (exitCode, exitStatus) => {
            // An old pactl without cards in JSON still lists devices.
            root.cards = exitCode === 0 ? AudioDevices.parseCards(String(cardsOutput.text || "")) : []

            const info = AudioDevices.parseInfo(root.infoText)

            root.defaultSink = info.defaultSink
            root.defaultSource = info.defaultSource
            root.outputs = AudioDevices.parseDevices(root.sinksText, info.defaultSink, "sink")
            root.inputs = AudioDevices.parseDevices(root.sourcesText, info.defaultSource, "source")
            root.streams = AudioDevices.parseStreams(root.streamsText)
            if (root.pendingOrder.indexOf("sink-volume") < 0 && !setter.running)
                root.outputLevel = { name: "", volume: -1, balance: 0 }

            root.available = true
            root.loaded = true
            root.problem = ""

            // Look for the reason only when there is no real output.
            if (root.outputs.every(d => d.dummy))
                root.checkSystem()
            else
                root.services = ({})

            if (root.readAgain)
                Qt.callLater(root.refresh)
        }
    }

    readonly property var setter: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        stderr: StdioCollector { id: setterErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("[Audio] A change was refused:", (setter.command || []).join(" "), String(setterErrors.text || "").trim())

            Qt.callLater(root.runNext)

            // Without a live event stream, read the result once.
            if (!root.live)
                debounce.restart()
        }
    }

    readonly property var serviceQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: AudioDevices.SERVICE_STATUS_COMMAND

        stdout: StdioCollector { id: serviceOutput }

        // `is-active` exits non-zero when a service is not active; the words
        // are what count.
        onExited: (exitCode, exitStatus) => {
            root.services = AudioDevices.parseServiceStatus(String(serviceOutput.text || ""))
            alsaQuery.running = true
        }
    }

    readonly property var alsaQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["cat", "/proc/asound/cards"]

        stdout: StdioCollector { id: alsaOutput }

        onExited: (exitCode, exitStatus) => {
            root.alsaCards = exitCode === 0 ? AudioDevices.alsaCardCount(String(alsaOutput.text || "")) : -1
        }
    }

    readonly property var restarter: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: AudioDevices.RESTART_COMMAND

        stderr: StdioCollector { id: restartErrors }

        onExited: (exitCode, exitStatus) => {
            root.restarting = false
            root.message = exitCode === 0
                ? "The sound system was restarted."
                : "Restarting the sound system failed: " + (String(restartErrors.text || "").trim().split("\n")[0] || "exit code " + exitCode)
            if (exitCode !== 0)
                console.warn("[Audio] Restarting the sound system failed:", String(restartErrors.text || "").trim())
            // The services need a moment before pactl answers again.
            afterRestart.restart()
        }
    }

    readonly property var afterRestart: Timer {
        interval: 1500
        onTriggered: {
            root.events.retry()
            root.refresh()
        }
    }

    readonly property var tester: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        stderr: StdioCollector { id: testerErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.message = "The test sound could not be played: " + (String(testerErrors.text || "").trim().split("\n")[0] || "exit code " + exitCode)
                console.warn("[Audio] Test sound failed:", String(testerErrors.text || "").trim())
            }
            root.testingOutput = ""
        }
    }

    readonly property var recorder: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        stderr: StdioCollector { id: recorderErrors }

        // `timeout` stops parecord with an interrupt and exits 124.
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && exitCode !== 124) {
                root.message = "The microphone could not be recorded: " + (String(recorderErrors.text || "").trim().split("\n")[0] || "exit code " + exitCode)
                console.warn("[Audio] Microphone test failed:", String(recorderErrors.text || "").trim())
                remover.command = ["rm", "-f", "--", root.micTestFile]
                remover.running = true
                return
            }
            root.micTest = "playing"
            player.command = ["paplay", "--", root.micTestFile]
            player.running = true
        }
    }

    readonly property var player: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        stderr: StdioCollector { id: playerErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.message = "The recording could not be played: " + (String(playerErrors.text || "").trim().split("\n")[0] || "exit code " + exitCode)
                console.warn("[Audio] Playing the microphone test failed:", String(playerErrors.text || "").trim())
            }
            // The recording is the user's voice: it is not kept.
            remover.command = ["rm", "-f", "--", root.micTestFile]
            remover.running = true
        }
    }

    readonly property var remover: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("[Audio] The microphone test recording could not be removed:", root.micTestFile)
            root.micTest = ""
        }
    }

    // One read follows a burst of events.
    readonly property var debounce: Timer {
        interval: 150
        repeat: false

        onTriggered: root.refresh()
    }

    onMonitoringChanged: {
        // (A new look at the page gives pactl a fresh chance, too.)
        if (root.monitoring)
            root.refresh()
        else
            debounce.stop()
    }

    Component.onCompleted: root.refresh()
}
