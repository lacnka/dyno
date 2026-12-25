pragma Singleton
import QtQuick
// Stand-in for Quickshell's PowerProfiles service: only what PowerManager reads and writes.
QtObject {
    property int profile: 1
    property bool hasPerformanceProfile: true
}
