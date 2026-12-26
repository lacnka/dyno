pragma Singleton
import QtQuick
QtObject {
    id: root
    property int profile: Native.powerMode
    property bool hasPerformanceProfile: true
    onProfileChanged: if (root.profile !== Native.powerMode) Native.setPowerMode(root.profile)
    readonly property Connections link: Connections { target: Native; function onPowerModeChanged() { root.profile = Native.powerMode } }
}
