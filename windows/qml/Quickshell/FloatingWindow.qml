import QtQuick
import QtQuick.Window

Window {
    id: root
    // A window declared inside another belongs to it, and then stays above it.
    transientParent: null

    property size minimumSize: Qt.size(0, 0)
    property size maximumSize: Qt.size(16777215, 16777215)
    property bool minimized: false
    property bool maximized: false
    property bool fullscreen: false
    property var parentWindow: null
    property var mask: null
    property real implicitWidth: 640
    property real implicitHeight: 480

    signal closed()

    minimumWidth: minimumSize.width
    minimumHeight: minimumSize.height
    flags: Qt.Window | Qt.FramelessWindowHint
    visible: false

    function toggleMaximised() {
        root.visibility = root.visibility === Window.Maximized ? Window.Windowed : Window.Maximized
    }

    onVisibleChanged: {
        if (!visible) return
        const s = Native.screens[0]
        width = Math.min(implicitWidth, s.width - 40)
        height = Math.min(implicitHeight, s.height - 100)
        x = s.x + (s.width - width) / 2
        y = s.y + (s.height - height) / 2
        Native.windowShown(root)
    }
    onClosing: closed()
}
