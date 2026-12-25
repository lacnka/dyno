import QtQuick
import QtQuick.Window

// Stub of Quickshell's PanelWindow (a layer-shell window) for the shell start
// test: a plain Qt window with the layer-shell settings stored as values.
Window {
    id: root

    readonly property PanelAnchors anchors: PanelAnchors {}
    readonly property PanelMargins margins: PanelMargins {}
    readonly property PanelSurfaceFormat surfaceFormat: PanelSurfaceFormat {}

    // Quickshell's PanelWindow takes one of Quickshell.screens (here plain
    // objects), not a Qt screen.
    property var screen: null

    property int exclusiveZone: 0
    property int exclusionMode: 0
    property bool focusable: false
    property var mask: null
    property real implicitWidth: 0
    property real implicitHeight: 0

    width: implicitWidth > 0 ? implicitWidth : 1280
    height: implicitHeight > 0 ? implicitHeight : 800

    // A PanelWindow is shown unless told otherwise (a hidden Qt window would
    // leave its content area at size 0).
    visible: true
}
