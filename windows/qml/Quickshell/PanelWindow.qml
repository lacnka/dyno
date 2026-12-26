import QtQuick
import QtQuick.Window

// A frameless window at the edges of a screen. What Wayland's layer shell does
// (above everything, no focus, clicks that fall through) is in native.py.
Window {
    id: root

    readonly property PanelAnchors anchors: PanelAnchors {}
    readonly property PanelMargins margins: PanelMargins {}
    readonly property PanelSurfaceFormat surfaceFormat: PanelSurfaceFormat {}

    property var screen: Native.screens[0] || null
    readonly property var area: root.screen || Native.screens[0] || ({ x: 0, y: 0, width: 1280, height: 800 })

    property int exclusiveZone: 0
    property int exclusionMode: 0
    property bool focusable: false
    property var mask: null
    property real implicitWidth: 0
    property real implicitHeight: 0

    readonly property bool wide: anchors.left && anchors.right
    readonly property bool tall: anchors.top && anchors.bottom

    width: Math.max(1, wide ? area.width - margins.left - margins.right : implicitWidth)
    // (A window exactly as big as the screen would count as a fullscreen game.)
    height: Math.max(1, tall ? area.height - margins.top - margins.bottom - 1 : implicitHeight)
    x: area.x + (anchors.right && !anchors.left ? area.width - width - margins.right : anchors.left ? margins.left : (area.width - width) / 2)
    y: area.y + (anchors.bottom && !anchors.top ? area.height - height - margins.bottom : anchors.top ? margins.top : (area.height - height) / 2)

    flags: Qt.FramelessWindowHint | Qt.Tool | Qt.NoDropShadowWindowHint | Qt.WindowStaysOnTopHint
    visible: true
    // A window declared inside another belongs to it, and then stays above it.
    transientParent: null

    function takes(px, py) {
        return !root.mask || root.mask.contains(px, py)
    }

    onVisibleChanged: Native.panelChanged(root)
    onExclusiveZoneChanged: Native.panelChanged(root)
    onWidthChanged: Native.panelChanged(root)
    Component.onCompleted: Native.panelAdded(root)
    Component.onDestruction: Native.panelGone(root)
}
