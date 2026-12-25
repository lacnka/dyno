import QtQuick
// Stand-in for Quickshell's IdleMonitor (ext-idle-notify): tests set isIdle.
// Each live monitor is listed in IdleMonitors.live so a test can find it.
QtObject {
    id: monitor
    property bool enabled: true
    property real timeout: 0
    property bool respectInhibitors: true
    property bool isIdle: false
    Component.onCompleted: IdleMonitors.live = IdleMonitors.live.concat([monitor])
    Component.onDestruction: IdleMonitors.live = IdleMonitors.live.filter(m => m !== monitor)
}
