import QtQuick
import Quickshell.Io

// Stub of Quickshell.Wayland ScreencopyView: a grey stand-in for the copy of
// the screen. Like the real one it draws nothing until its frame has arrived
// (FakeSystem.screencopyReady; true unless a test holds it back).
Rectangle {
    property var captureSource: null
    property bool live: false
    property bool paintCursor: false
    readonly property bool hasContent: FakeSystem.screencopyReady
    readonly property size sourceSize: hasContent ? Qt.size(width, height) : Qt.size(0, 0)

    color: hasContent ? "#55606E" : "transparent"
}
