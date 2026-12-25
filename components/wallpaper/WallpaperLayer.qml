import QtQuick
import QtQml
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../data/Wallpaper.js" as Wallpaper

// One background-layer window per screen with that screen's wallpaper.
// No window exists while the wallpaper is off.
Item {
    id: root

    property bool turnedOn: false
    property var manager: null
    property string fillName: "fill"
    property color backgroundColor: "#101014"
    property real dim: 0
    property bool animate: true

    // Parallax: each screen's picture slides with that screen's workspace
    // (Hyprland's own events through Quickshell; nothing is polled).
    property bool parallax: false
    property int parallaxAmount: 10
    property int parallaxWorkspaces: 10
    property string parallaxDirection: "horizontal"
    // How many wallpaper windows exist now (0 while off). Counted from the
    // add/remove signals: Instantiator does not announce `count` going to 0.
    property int windowCount: 0

    width: 0
    height: 0
    visible: false

    // For tests: the wallpaper window of screen number `index`.
    function windowAt(index) {
        return windows.objectAt(index)
    }

    Instantiator {
        id: windows

        onObjectAdded: root.windowCount++
        onObjectRemoved: root.windowCount--
        model: root.turnedOn && root.manager !== null ? Quickshell.screens : []

        delegate: PanelWindow {
            required property var modelData

            id: wallpaperWindow

            screen: modelData

            // This screen's workspace, only while parallax is on.
            readonly property var hyprMonitor: root.parallax ? Hyprland.monitorFor(modelData) : null
            readonly property int workspaceId: hyprMonitor && hyprMonitor.activeWorkspace ? hyprMonitor.activeWorkspace.id : 0
            // A special workspace (scratchpad) keeps the last place.
            property real lastPosition: 0
            readonly property real position: {
                const p = Wallpaper.parallaxPosition(wallpaperWindow.workspaceId, root.parallaxWorkspaces)
                return p >= 0 ? p : wallpaperWindow.lastPosition
            }
            onPositionChanged: wallpaperWindow.lastPosition = wallpaperWindow.position

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusionMode: ExclusionMode.Ignore
            color: root.backgroundColor

            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "dynoshell-wallpaper"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            WallpaperView {
                anchors.fill: parent

                path: root.manager ? root.manager.pathFor(modelData.name) : ""
                fillName: root.fillName
                backgroundColor: root.backgroundColor
                dim: root.dim
                pixelRatio: modelData.devicePixelRatio || 1
                animate: root.animate
                parallaxAmount: root.parallax ? root.parallaxAmount : 0
                parallaxDirection: root.parallaxDirection
                parallaxPosition: wallpaperWindow.position
            }
        }
    }
}
