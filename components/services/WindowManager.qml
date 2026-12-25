import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import "../data/HyprEval.js" as HyprEval
import "../data/WindowActions.js" as WindowActions
import "../data/WindowShortcuts.js" as WindowShortcuts

// The windows Hyprland has open and what can be done with one of them (R71):
// for the window pill, the menu of the green title bar button and the Settings
// window. The rules and the Lua are in WindowActions.js.
//
// The list is read with `hyprctl` when Hyprland says that something changed,
// and only while someone needs it (`wanted`): nothing is polled.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // Someone shows the windows (the pill, the menu, the Settings window).
    property bool wanted: false

    // A taskbar or dock may hide a window: with title bars, as their yellow
    // button does, or while there is a pill to get it back from. (The buttons
    // of the apps themselves are the plugin's: Hyprland says nothing of them.)
    property bool minimises: false

    // DynoShell's own strip at the top: its screen and height. Places like
    // "Left half" need them on Hyprland 0.55 (WindowShortcuts.reservedLua).
    property string stripScreen: ""
    property int stripHeight: 0
    readonly property string stripLua: WindowShortcuts.reservedLua(root.stripScreen, root.stripHeight)

    property bool ready: false
    onStripLuaChanged: root.tellStrip()

    function tellStrip() {
        if (root.ready && root.stripLua !== "")
            root.send(root.stripLua)
    }

    property var windows: []
    property string workspacesText: ""

    readonly property var focused: Hyprland.focusedWorkspace
    readonly property var focusedPlace: root.focused ? { name: String(root.focused.name), "id": root.focused.id } : null

    readonly property var active: WindowActions.active(root.windows, root.focusedPlace)
    readonly property var minimised: WindowActions.minimised(root.windows)

    // The tiling layout of the workspace that is shown ("" until read).
    readonly property string layout: root.focusedPlace ? WindowActions.layoutOf(root.workspacesText, root.focusedPlace.id) : ""

    // The menu of a window was asked for on its title bar: where its button is,
    // in Hyprland's coordinates.
    signal menuRequested(string address, real x, real y)

    // Read after everything that was going on.
    signal refreshed()

    function byAddress(address) {
        return WindowActions.byAddress(root.windows, address)
    }

    // One of the things of WindowActions.lua().
    function run(address, what) {
        const lua = WindowActions.lua(address, what)

        if (lua === "")
            return false

        root.send(lua)
        return true
    }

    // `hyprctl eval`, one after the other.
    readonly property var commands: CommandQueue { name: "WindowManager" }

    function send(lua) {
        root.commands.run(HyprEval.command(lua), 5000, code => {
            if (code !== 0)
                console.warn("[WindowManager] hyprctl eval failed")
            again.restart()
        })
    }

    function refresh() {
        if (!root.wanted)
            return
        if (reader.running)
            again.restart()
        else
            reader.running = true
    }

    onWantedChanged: root.refresh()
    Component.onCompleted: {
        root.ready = true
        root.tellStrip()
        root.refresh()
    }

    // Events come in bursts.
    Timer {
        id: again

        interval: 60
        onTriggered: root.refresh()
    }

    Command {
        id: reader

        readonly property string mark: "@@dynoshell@@"
        property int misses: 0

        command: ["sh", "-c", "hyprctl -j clients; echo \"$1\"; hyprctl -j workspaces", "dynoshell-windows", reader.mark]

        stdout: StdioCollector {
            id: output
        }

        onExited: (exitCode, exitStatus) => {
            const parts = output.text.split(reader.mark)

            // A busy Hyprland gives hyprctl no answer: what was known stays,
            // and it is asked again.
            if (exitCode !== 0 || parts.length < 2 || parts[0].trim()[0] !== "[") {
                if (reader.misses < 5) {
                    reader.misses++
                    later.restart()
                    return
                }
                parts.length = 0
            }

            reader.misses = 0
            root.workspacesText = parts[1] || ""
            root.windows = WindowActions.windows(parts[0] || "")
            root.refreshed()
        }
    }

    Timer {
        id: later

        interval: 1000
        onTriggered: root.refresh()
    }

    readonly property var events: ["activewindowv2", "openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen", "pin",
        "workspacev2", "focusedmonv2", "activespecialv2", "moveworkspacev2", "createworkspacev2", "configreloaded"]

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            // The new config starts with a new Lua.
            if (event.name === "configreloaded")
                root.tellStrip()

            if (root.events.indexOf(event.name) >= 0) {
                if (root.wanted)
                    again.restart()
                return
            }

            // "5581,1": a taskbar asked for it (foreign-toplevel protocol).
            if (event.name === "minimized" && root.minimises) {
                const parts = String(event.data).split(",")
                if (parts[1] === "1")
                    root.run(parts[0], "minimise")
                return
            }

            // "menu,0x5581,100,200" from DynoShell's title bars.
            if (event.name === "dynotitlebar") {
                const parts = String(event.data).split(",")
                if (parts[0] === "menu" && WindowActions.address(parts[1]) !== "")
                    root.menuRequested(WindowActions.address(parts[1]), Number(parts[2]) || 0, Number(parts[3]) || 0)
            }
        }
    }
}
