import QtQuick
QtObject {
    id: root
    property bool enabled: true
    property real timeout: 0
    property bool respectInhibitors: true
    property bool isIdle: false
    readonly property Timer poll: Timer {
        interval: root.isIdle ? 500 : 2000
        repeat: true
        running: root.enabled && root.timeout > 0
        onRunningChanged: if (!running) root.isIdle = false
        onTriggered: root.isIdle = Native.idleSeconds() >= root.timeout
    }
}
