pragma Singleton
import QtQuick
// Test helper (not a Quickshell type): the IdleMonitor stand-ins that exist now.
QtObject {
    property var live: []
    function withTimeout(seconds) { return live.filter(m => m.timeout === seconds) }
}
