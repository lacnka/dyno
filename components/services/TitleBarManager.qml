import QtQuick
import Quickshell.Io
import "../data/HyprEval.js" as HyprEval
import "../data/TitleBars.js" as TitleBars

// Title bars for every app window (R71, Settings > Window Look > Title bar):
// DynoShell's own Hyprland plugin. It also takes colour out of windows without
// focus (R77). Off until a person turns one of the two on.
//
// plugins/titlebars/titlebars.sh builds it for the Hyprland that runs (again
// after an update of Hyprland), loads it, and keeps it from being loaded after
// a crash. The plugin only draws; how the bars look is sent from here, so a
// new theme or option shows at once. gtk.sh moves the buttons of apps that draw
// their own bar, and gives them back.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    property bool ready: true

    // The preference (TitleBars.parse).
    property string stored: "{}"
    // { bar, idle, text, dim, island, islandText }, each a colour.
    property var theme: ({})
    property string font: "Sans"
    // How much larger or smaller DynoShell's text is.
    property real textScale: 1
    property int doubleTime: 400
    // How much colour windows without focus lose, in percent.
    property int fade: 0

    readonly property var values: TitleBars.values(root.stored)
    readonly property bool bars: root.ready && root.values.on
    // The plugin is wanted, for whatever.
    readonly property bool on: root.bars || (root.ready && root.fade > 0)

    // "off", "building", "loading", "on", "waiting" (for a new login), "problem".
    property string phase: "off"
    property string problem: ""
    readonly property bool busy: root.phase === "building" || root.phase === "loading"

    // The version of the Hyprland that runs, and whether title bars exist for it.
    property string hyprlandVersion: ""
    readonly property bool supported: root.hyprlandVersion === "" || TitleBars.supported(root.hyprlandVersion)

    readonly property string folder: decodeURIComponent(String(Qt.resolvedUrl("../../plugins/titlebars")).replace(/^file:\/\//, ""))

    readonly property string command: TitleBars.command(root.stored, root.plainTheme, { font: root.font, scale: root.textScale, doubleTime: root.doubleTime, fade: root.fade })
    readonly property var plainTheme: {
        const plain = {}
        for (const key of ["bar", "idle", "text", "dim", "island", "islandText"]) {
            // A palette may hold a colour or its name: Qt.darker takes both.
            const c = Qt.darker(root.theme[key] || "black", 1)
            plain[key] = String(Qt.rgba(c.r, c.g, c.b, 1))
        }
        return plain
    }

    // "" while the buttons of GTK apps are left alone.
    readonly property string gtkLayout: root.bars && root.values.gtk ? TitleBars.gtkLayout(root.stored) : ""
    readonly property var gtkCss: root.gtkLayout !== "" ? [TitleBars.gtkCss(root.stored, 3), TitleBars.gtkCss(root.stored, 4)] : []

    // Once more after a problem, also after a crash.
    function retry() {
        root.start(true)
    }

    function start(again) {
        if (!root.on || root.busy)
            return

        root.phase = "loading"
        root.problem = ""
        loader.next = ["sh", root.folder + "/titlebars.sh", "up"].concat(again ? ["again"] : [])

        // The script stays a while after "ready": that one ends first.
        if (loader.running)
            loader.running = false
        else
            loader.begin()
    }

    onOnChanged: root.follow()
    Component.onCompleted: {
        if (root.on)
            root.follow()
        else
            Qt.callLater(root.clean)
    }

    // Turned off while DynoShell did not run (another settings file, say):
    // Hyprland still shows what the last start left there.
    function clean() {
        if (root.ready && !root.on && !taker.running)
            root.takeAway()
    }

    function takeAway() {
        taker.running = false
        taker.command = ["sh", root.folder + "/titlebars.sh", "down"]
        taker.running = true
    }

    function follow() {
        if (root.on) {
            // Still asking a busy Hyprland to take them away: not any more.
            taker.running = false
            version.running = true
            root.start(false)
            return
        }

        loader.next = null
        loader.running = false
        root.phase = "off"
        root.problem = ""
        root.takeAway()
    }

    Command {
        id: loader

        // The command to start when the one before has ended, or null.
        property var next: null

        function begin() {
            loader.command = loader.next
            loader.next = null
            loader.running = true
        }

        stdout: SplitParser {
            onRead: line => {
                const next = root.on && loader.next === null ? TitleBars.progress(line, root.hyprlandVersion) : null

                if (next === null)
                    return

                root.problem = next.problem
                root.phase = next.phase
                if (next.phase === "on")
                    root.send()
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (loader.next !== null) {
                loader.begin()
            } else if (root.busy && root.on) {
                root.phase = "problem"
                root.problem = TitleBars.buildProblem(1, "")
            }
        }
    }

    Process {
        id: taker
    }

    Command {
        id: version

        command: ["hyprctl", "version", "-j"]

        stdout: StdioCollector {
            id: versionText
        }

        onExited: (exitCode, exitStatus) => {
            const found = exitCode === 0 ? TitleBars.hyprland(versionText.text) : null
            root.hyprlandVersion = found ? found.version : ""
        }
    }

    // A slider or a fading theme changes the command many times.
    onCommandChanged: sending.restart()

    Timer {
        id: sending

        interval: 60
        onTriggered: root.send()
    }

    function send() {
        if (root.phase !== "on" || !root.on)
            return

        if (sender.running) {
            sending.restart()
            return
        }

        const sent = "/dynotitlebars " + root.command
        sender.command = ["hyprctl", "dynotitlebars", HyprEval.pad(root.command, sent)]
        sender.running = true
    }

    Timer {
        id: late

        interval: 1000
        onTriggered: root.send()
    }

    Command {
        id: sender

        property int misses: 0

        stdout: StdioCollector {
            id: answer
        }

        // Someone took the plugin out of Hyprland.
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                // Hyprland was too busy to answer.
                if (sender.misses++ < 5)
                    late.restart()
                return
            }

            sender.misses = 0
            if (root.phase === "on" && root.on && answer.text.trim() !== "ok") {
                root.phase = "problem"
                root.problem = "DynoShell's plugin is not in Hyprland any more."
            }
        }
    }

    // Apps that draw their own title bar. Only when something changes: what
    // the person has is theirs.
    readonly property string gtkWanted: [root.gtkLayout].concat(root.gtkCss).join("\n")

    onGtkWantedChanged: gtkWait.restart()

    Timer {
        id: gtkWait

        interval: 400
        running: true
        onTriggered: {
            if (!root.ready)
                return
            if (gtk.running) {
                gtkWait.restart()
                return
            }
            gtk.command = root.gtkLayout !== "" ? ["sh", root.folder + "/gtk.sh", "on", root.gtkLayout].concat(root.gtkCss) : ["sh", root.folder + "/gtk.sh", "off"]
            gtk.running = true
        }
    }

    onReadyChanged: {
        gtkWait.restart()
        // Later: `on` follows `ready` too.
        Qt.callLater(root.clean)
    }

    Process {
        id: gtk
    }
}
