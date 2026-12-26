pragma Singleton
import QtQuick
QtObject {
    id: root
    readonly property var displayDevice: Native.battery.present ? root.battery : null
    readonly property var devices: ({ values: Native.battery.present ? [root.battery] : [] })
    readonly property bool onBattery: Native.battery.onBattery === true
    readonly property QtObject battery: QtObject {
        readonly property bool ready: true
        readonly property bool isPresent: true
        readonly property bool isLaptopBattery: true
        readonly property int type: 2
        readonly property string model: ""
        readonly property real percentage: Native.battery.percentage || 0
        readonly property int state: Native.battery.state || 0
        readonly property real timeToEmpty: Native.battery.timeToEmpty || 0
        readonly property real timeToFull: Native.battery.timeToFull || 0
        readonly property real energy: Native.battery.energy || 0
        readonly property real energyCapacity: Native.battery.energyCapacity || 0
        readonly property real changeRate: Native.battery.changeRate || 0
        readonly property bool healthSupported: Native.battery.health !== undefined
        readonly property real healthPercentage: Native.battery.health || 0
    }
}
