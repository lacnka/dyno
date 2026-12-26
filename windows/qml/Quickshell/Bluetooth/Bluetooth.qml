pragma Singleton
import QtQuick
QtObject {
    id: root
    property var adapters: ({ values: Native.bluetooth.present ? [root.adapter] : [] })
    property var defaultAdapter: Native.bluetooth.present ? root.adapter : null

    readonly property Component deviceType: Component {
        QtObject {
            property string address: ""
            property string name: ""
            property string deviceName: ""
            property string icon: ""
            property bool connected: false
            property bool paired: false
            property bool pairing: false
            property bool trusted: true
            property bool blocked: false
            property bool wakeAllowed: false
            property bool batteryAvailable: false
            property real battery: 0
            property int state: connected ? 1 : 0
            function connect() { Native.bluetoothOpen() }
            function disconnect() { Native.bluetoothOpen() }
            function pair() { pairing = true; Native.bluetoothPair(address) }
            function cancelPair() { pairing = false }
            function forget() { Native.bluetoothForget(address) }
        }
    }

    readonly property QtObject adapter: QtObject {
        readonly property string adapterId: "hci0"
        readonly property string name: Native.bluetooth.name || ""
        property bool enabled: false
        property bool discovering: false
        property bool discoverable: false
        property int discoverableTimeout: 0
        property bool pairable: true
        property var devices: ({ values: [] })
        onEnabledChanged: if (enabled !== (Native.bluetooth.enabled === true)) Native.setRadio("bluetooth", enabled)
        onDiscoveringChanged: Native.bluetoothScan(discovering)
    }

    function sync() {
        const b = Native.bluetooth
        adapter.enabled = b.enabled === true
        const old = adapter.devices.values
        const next = (b.devices || []).map(d => {
            const item = old.find(o => o.address === d.address) || deviceType.createObject(root, { address: d.address })
            item.name = d.name; item.deviceName = d.name; item.icon = d.icon || ""
            item.connected = d.connected; item.paired = d.paired
            if (d.paired || d.pairFailed) item.pairing = false
            return item
        })
        if (next.length !== old.length || next.some((n, i) => n !== old[i]))
            adapter.devices = { values: next }
    }
    readonly property Connections link: Connections { target: Native; function onBluetoothChanged() { root.sync() } }
    Component.onCompleted: sync()
}
