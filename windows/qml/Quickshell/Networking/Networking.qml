pragma Singleton
import QtQuick
QtObject {
    id: root
    property var devices: ({ values: [] })
    readonly property bool wifiHardwareEnabled: Native.wifi.present === true
    property bool wifiEnabled: false
    property int backend: 1
    readonly property int connectivity: Native.internet
    property bool canCheckConnectivity: true
    property bool connectivityCheckEnabled: true
    function checkConnectivity() { Native.checkInternet() }

    onWifiEnabledChanged: if (root.wifiEnabled !== (Native.wifi.enabled === true)) Native.setRadio("wifi", root.wifiEnabled)

    readonly property Component networkType: Component {
        QtObject {
            property string name: ""
            property bool connected: false
            property bool known: false
            property real signalStrength: 0
            property int security: 0
            property int state: 0
            property bool stateChanging: false
            signal connectionFailed(int reason)
            function connect() { stateChanging = true; state = 1; Native.wifiConnect(name, "") }
            function connectWithPsk(psk) { stateChanging = true; state = 1; Native.wifiConnect(name, psk) }
            function disconnect() { Native.wifiDisconnect() }
            function forget() { Native.wifiForget(name) }
        }
    }

    readonly property QtObject wifiDevice: QtObject {
        readonly property int type: 2
        readonly property string name: Native.wifi.name || "Wi-Fi"
        readonly property string address: Native.wifi.address || ""
        readonly property bool connected: Native.wifi.connected === true
        property var networks: ({ values: [] })
        property bool scannerEnabled: false
        onScannerEnabledChanged: if (scannerEnabled) Native.wifiScan()
        function disconnect() { Native.wifiDisconnect() }
    }

    readonly property QtObject wiredDevice: QtObject {
        readonly property int type: 1
        readonly property string name: Native.wired.name || "Ethernet"
        readonly property string address: Native.wired.address || ""
        readonly property bool connected: Native.wired.connected === true
        readonly property bool hasLink: connected
        readonly property int linkSpeed: Native.wired.speed || 0
        readonly property int state: connected ? 2 : 0
        readonly property var network: null
        function disconnect() {}
    }

    function sync() {
        const w = Native.wifi
        const old = wifiDevice.networks.values
        const next = (w.networks || []).map(n => {
            const item = old.find(o => o.name === n.name) || networkType.createObject(root, { name: n.name })
            const failed = item.stateChanging && n.failed
            item.connected = n.connected
            item.known = n.known
            item.signalStrength = n.signal
            item.security = n.security
            if (!n.connecting) { item.stateChanging = false; item.state = n.connected ? 2 : 0 }
            if (failed) item.connectionFailed(n.failed)
            return item
        })
        if (next.length !== old.length || next.some((n, i) => n !== old[i]))
            wifiDevice.networks = { values: next }
        root.wifiEnabled = w.enabled === true
        const list = (w.present ? [wifiDevice] : []).concat(Native.wired.present ? [wiredDevice] : [])
        if (list.length !== root.devices.values.length || list.some((d, i) => d !== root.devices.values[i]))
            root.devices = { values: list }
    }

    readonly property Connections link: Connections {
        target: Native
        function onWifiChanged() { root.sync() }
        function onWiredChanged() { root.sync() }
    }
    Component.onCompleted: sync()
}
