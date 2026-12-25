import QtQuick
import Quickshell
import Quickshell.Wayland
import "../data/WindowActions.js" as WindowActions
import "../data/WindowRules.js" as WindowRules

// Shows the menu of a window, or one of the pill's small menus, over
// everything at a point of the screen (R71). A click beside it or Escape
// closes it. The menu belongs to one screen, the one with the point.
PanelWindow {
    id: root

    required property var settings
    // WindowManager.
    required property var manager
    // InputOptionsManager: its window rules keep how an app always opens.
    property var optionsManager: null
    // WindowModeManager.
    property var modeManager: null

    // "window", "layout", "mode" or "" (closed).
    property string kind: ""
    readonly property bool open: root.kind !== ""

    // The window, and where the menu hangs, on this screen.
    property string address: ""
    property point at: Qt.point(0, 0)

    // Kept while the menu is open: the list may lose the window for a moment.
    readonly property var client: root.open ? root.manager.byAddress(root.address) : null

    // For tests.
    readonly property var menu: loader.item

    signal settingsRequested(string page, string tab)

    function screenAt(x, y) {
        return Quickshell.screens.filter(s => x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height)[0] || Quickshell.screens[0]
    }

    // `x`, `y`: in Hyprland's coordinates, over all screens.
    function openAt(kind, address, x, y) {
        const screen = root.screenAt(x, y)

        root.kind = ""
        root.screen = screen
        root.at = Qt.point(x - screen.x, y - screen.y)
        root.address = address
        root.kind = kind
        root.manager.refresh()
    }

    function close() {
        root.kind = ""
    }

    visible: root.open

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    surfaceFormat.opaque: false
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dynoshell-menu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
        onWheel: wheel => wheel.accepted = true
    }

    Loader {
        id: loader

        active: root.open
        focus: true

        readonly property real edge: 8
        readonly property real wantedX: root.kind === "window" ? root.at.x - 24 : root.at.x - width / 2

        // All of it on the screen; above the point when there is no room below.
        x: Math.round(Math.max(edge, Math.min(wantedX, root.width - width - edge)))
        y: Math.round(root.at.y + 4 + height <= root.height - edge ? root.at.y + 4 : Math.max(edge, Math.min(root.at.y - height - 4, root.height - height - edge)))

        sourceComponent: root.kind === "window" ? windowMenu : root.kind === "layout" ? layoutMenu : modeMenu

        opacity: status === Loader.Ready ? 1 : 0

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }

    Component {
        id: windowMenu

        WindowMenu {
            focus: true
            settings: root.settings
            client: root.client
            always: root.optionsManager !== null && root.client !== null ? WindowRules.modeOf(root.optionsManager.values.windowRules || [], root.client.app) : ""

            onPicked: what => {
                const address = root.address
                root.close()
                root.manager.run(address, what)
            }

            onAlwaysPicked: mode => {
                if (root.optionsManager !== null && root.client !== null)
                    root.optionsManager.setBlock("windowRules", WindowRules.withMode(root.optionsManager.values.windowRules || [], root.client.app, mode))
            }

            onCloseRequested: root.close()
        }
    }

    Component {
        id: layoutMenu

        ChoiceMenu {
            focus: true
            settings: root.settings
            heading: "Layout of this workspace"
            choices: WindowActions.LAYOUTS.map(l => ({ id: l.id, label: l.label, note: l.help, checked: root.manager.layout === l.id }))

            onPicked: id => {
                root.close()
                root.manager.send(WindowActions.layoutLua(id))
            }

            onCloseRequested: root.close()
        }
    }

    Component {
        id: modeMenu

        ChoiceMenu {
            focus: true
            settings: root.settings
            heading: "Modes for windows"
            choices: root.modeManager === null ? [] : [
                { id: "gaming", label: "Gaming", icon: "play", checked: root.modeManager.active.some(m => m.id === "gaming"), note: root.modeManager.reason("gaming") },
                { id: "saver", label: "Power saver", icon: "battery", checked: root.modeManager.active.some(m => m.id === "saver"), note: root.modeManager.reason("saver") },
                { id: "", label: "Settings of both", icon: "timer" }
            ]

            onPicked: id => {
                root.close()
                if (id === "")
                    root.settingsRequested("windows", "automatic")
                else
                    root.modeManager.toggle(id)
            }

            onCloseRequested: root.close()
        }
    }
}
