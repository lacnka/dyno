import QtQuick
import QtQuick.Window

// Stub of Quickshell's FloatingWindow (an ordinary app window): a plain Qt
// window that counts the moves its content asked for.
Window {
    id: root

    property size minimumSize: Qt.size(0, 0)
    property size maximumSize: Qt.size(16777215, 16777215)
    property bool minimized: false
    property bool maximized: false
    property bool fullscreen: false
    property var parentWindow: null
    property var mask: null
    property real implicitWidth: 0
    property real implicitHeight: 0
    property int systemMoves: 0

    // The compositor closed it.
    signal closed()

    function startSystemMove() {
        root.systemMoves++
        return true
    }

    width: implicitWidth > 0 ? implicitWidth : 640
    height: implicitHeight > 0 ? implicitHeight : 480
    visible: false
}
