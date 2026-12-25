import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth

Item {
    id: root

    required property var settings

    property string activeScanType: ""

    // The adapter the running scan was started on: a refresh of the device
    // list that hands back the same adapter must not end the scan.
    property var scanTarget: null

    // Explicit device state for reliable QML notifications.
    property var wifiDevice: null
    property bool wifiAvailable: false

    property var bluetoothAdapter: null
    property bool bluetoothAvailable: false

    Component.onDestruction: stopActiveScan()

    // =================================
    // REACTIVE DEVICE MODELS
    // =================================

    ScriptModel {
        id: wifiDeviceModel

        values: Networking.devices.values.filter(device => device.type === DeviceType.Wifi)

        onValuesChanged: root.syncWifiDevice()
    }

    ScriptModel {
        id: wiredDeviceModel

        values: Networking.devices.values.filter(device => device.type === DeviceType.Wired)
    }

    ScriptModel {
        id: wifiNetworkModel

        values: root.wifiDevice
            ? root.wifiDevice.networks.values
            : []
    }

    ScriptModel {
        id: bluetoothAdapterModel

        values: Bluetooth.adapters.values

        onValuesChanged: root.syncBluetoothAdapter()
    }

    // =================================
    // DEVICE STATE SYNCHRONIZATION
    // =================================

    function syncWifiDevice() {
        const devices = wifiDeviceModel.values

        const nextDevice = devices.find(device => device.type === DeviceType.Wifi) ?? null

        wifiDevice = nextDevice
        wifiAvailable = nextDevice !== null
    }

    function syncBluetoothAdapter() {
        const adapters = bluetoothAdapterModel.values

        const nextAdapter =
            Bluetooth.defaultAdapter
            ?? adapters.find(adapter => adapter.adapterId === "hci0")
            ?? adapters[0]
            ?? null

        bluetoothAdapter = nextAdapter
        bluetoothAvailable = nextAdapter !== null
    }

    width: 0
    height: 0
    visible: false

    // =================================
    // SCAN TIMEOUT
    // =================================

    Timer {
        id: scanTimeout

        interval: Math.max(1, root.settings.controlCentreScanTimeout)

        repeat: false

        onTriggered: root.stopActiveScan()
    }

    // A scan is the shell's own session (R57): it starts when asked and ends
    // after the timeout, on a stop, or when its radio goes off or away. The
    // system's flag (NetworkManager's scanner, BlueZ's Discovering) cannot
    // keep it running or cut its timeout short: BlueZ drops Discovering for a
    // moment while it restarts discovery, and another app can keep it on,
    // and either used to leave "Looking..." on forever.
    function stopActiveScan() {

        const scanType = activeScanType
        const target = scanTarget

        activeScanType = ""
        scanTarget = null

        scanTimeout.stop()

        if (
            scanType === "wifi"
            && target
        ) {
            target.scannerEnabled = false
        }

        if (
            scanType === "bluetooth"
            && target
        ) {
            target.discovering = false
        }
    }

    // The radio went off or the adapter went away: the session is over.
    onWifiEnabledChanged: if (!wifiEnabled && activeScanType === "wifi") stopActiveScan()
    onWifiDeviceChanged: if (activeScanType === "wifi" && wifiDevice !== scanTarget) stopActiveScan()
    onBluetoothEnabledChanged: if (!bluetoothEnabled && activeScanType === "bluetooth") stopActiveScan()
    onBluetoothAdapterChanged: if (activeScanType === "bluetooth" && bluetoothAdapter !== scanTarget) stopActiveScan()

    // =================================
    // WI-FI
    // =================================

    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled

    readonly property bool wifiEnabled: Networking.wifiEnabled

    readonly property bool wifiScanning: activeScanType === "wifi"

    readonly property var wifiNetworks: wifiNetworkModel.values

    readonly property var connectedWifiNetwork: {
        return wifiNetworks.find(network => network.connected) ?? null
    }

    function setWifiEnabled(enabled) {
        if (!wifiHardwareEnabled)
            return false

        if (!enabled)
            stopWifiScan()

        Networking.wifiEnabled = enabled
        return true
    }

    function startWifiScan() {

        if (
            !wifiAvailable
            || !wifiEnabled
            || !wifiDevice
        ) {
            return false
        }

        stopActiveScan()

        activeScanType = "wifi"
        scanTarget = wifiDevice

        wifiDevice.scannerEnabled = true

        scanTimeout.restart()

        return true
    }

    function stopWifiScan() {

        if (activeScanType === "wifi")
            stopActiveScan()

        if (wifiDevice)
            wifiDevice.scannerEnabled = false
    }

    function connectWifi(network, password) {
        if (!network || network.stateChanging)
            return false

        const psk = String(password || "")

        if (psk.length > 0)
            network.connectWithPsk(psk)
        else
            network.connect()

        return true
    }

    function disconnectWifi(network) {
        if (!network)
            return false

        network.disconnect()
        return true
    }

    function removeSavedWifiNetwork(network) {
        if (
            !network
            || !network.known
            || network.connected
            || network.stateChanging
        ) {
            return false
        }

        network.forget()
        return true
    }

    // =================================
    // BLUETOOTH
    // =================================

    readonly property bool bluetoothEnabled: bluetoothAdapter ? bluetoothAdapter.enabled : false

    readonly property bool bluetoothScanning: activeScanType === "bluetooth"

    readonly property var bluetoothDevices: bluetoothAdapter ? bluetoothAdapter.devices.values : []

    readonly property var connectedBluetoothDevices: bluetoothDevices.filter(device => device.connected)

    function setBluetoothEnabled(enabled) {
        if (!bluetoothAvailable)
            return false

        if (!enabled)
            stopBluetoothScan()

        bluetoothAdapter.enabled = enabled
        return true
    }

    function startBluetoothScan() {
        if (
            !bluetoothAvailable
            || !bluetoothEnabled
            || !bluetoothAdapter
        ) {
            return false
        }

        stopActiveScan()

        activeScanType = "bluetooth"
        scanTarget = bluetoothAdapter

        bluetoothAdapter.discovering = true

        scanTimeout.restart()

        return true
    }

    function stopBluetoothScan() {
        if (activeScanType === "bluetooth")
            stopActiveScan()

        if (bluetoothAdapter)
            bluetoothAdapter.discovering = false
    }

    function connectBluetooth(device) {
        if (!device || !bluetoothEnabled)
            return false

        device.connect()
        return true
    }

    function disconnectBluetooth(device) {
        if (!device)
            return false

        device.disconnect()
        return true
    }

    function pairBluetooth(device) {
        if (!device || !bluetoothEnabled)
            return false

        device.pair()
        return true
    }

    function forgetBluetooth(device) {
        if (
            !device
            || !device.paired
            || device.connected
            || device.pairing
        )
            return false

        device.forget()
        return true
    }

    // Device details (Settings > Bluetooth > Details). BlueZ keeps these on
    // the device; a device that is not paired has nothing worth changing.

    // A new name for a paired device. The text is checked by the page; this
    // only refuses what BlueZ would refuse.
    function renameBluetooth(device, name) {
        const text = String(name === undefined || name === null ? "" : name).trim()

        if (!device || !device.paired || text === "" || text.length > 64)
            return false

        device.name = text
        return true
    }

    // A trusted device may connect by itself.
    function setBluetoothTrusted(device, on) {
        if (!device || !device.paired)
            return false

        device.trusted = on === true
        return true
    }

    // A blocked device cannot connect until it is unblocked.
    function setBluetoothBlocked(device, on) {
        if (!device)
            return false

        device.blocked = on === true
        return true
    }

    // The device may wake the computer from sleep (keyboards, mice).
    function setBluetoothWakeAllowed(device, on) {
        if (!device || !device.paired)
            return false

        device.wakeAllowed = on === true
        return true
    }

    // =================================
    // PLAIN WORDS FOR THE SETTINGS PAGES
    // =================================

    // The Settings pages never see Quickshell's enums. These turn them into
    // short words that components/data/ConnectivityModel.js understands.
    // Older Quickshell versions may lack a property: an unknown value maps to
    // the neutral word ("disconnected", "unknown"), never to an error.

    function connectionWord(state) {
        if (state === ConnectionState.Connected) return "connected"
        if (state === ConnectionState.Connecting) return "connecting"
        if (state === ConnectionState.Disconnecting) return "disconnecting"
        return "disconnected"
    }

    function networkState(network) {
        return network ? connectionWord(network.state) : "disconnected"
    }

    function bluetoothStateWord(device) {
        if (!device) return "disconnected"
        if (device.state === BluetoothDeviceState.Connected) return "connected"
        if (device.state === BluetoothDeviceState.Connecting) return "connecting"
        if (device.state === BluetoothDeviceState.Disconnecting) return "disconnecting"
        return "disconnected"
    }

    // "open" | "owe" | "wep" | "psk" | "sae" | "eap" | "unknown"
    function wifiSecurity(network) {
        if (!network) return "unknown"

        const security = network.security

        if (security === WifiSecurityType.Open) return "open"
        if (security === WifiSecurityType.Owe) return "owe"
        if (security === WifiSecurityType.StaticWep
            || security === WifiSecurityType.DynamicWep) return "wep"
        if (security === WifiSecurityType.WpaPsk
            || security === WifiSecurityType.Wpa2Psk) return "psk"
        if (security === WifiSecurityType.Sae) return "sae"
        if (security === WifiSecurityType.WpaEap
            || security === WifiSecurityType.Wpa2Eap
            || security === WifiSecurityType.Wpa3SuiteB192
            || security === WifiSecurityType.Leap) return "eap"

        return "unknown"
    }

    function failureKind(reason) {
        if (reason === ConnectionFailReason.NoSecrets) return "needs-password"
        if (reason === ConnectionFailReason.WifiAuthTimeout) return "auth-timeout"
        if (reason === ConnectionFailReason.WifiClientDisconnected) return "client-disconnected"
        if (reason === ConnectionFailReason.WifiClientFailed) return "client-failed"
        if (reason === ConnectionFailReason.WifiNetworkLost) return "network-lost"
        return "unknown"
    }

    // =================================
    // WI-FI DETAILS
    // =================================

    readonly property string wifiAdapterName: wifiDevice ? String(wifiDevice.name || "") : ""

    readonly property string wifiAdapterAddress: wifiDevice ? String(wifiDevice.address || "") : ""

    // The adapter's "may connect on its own" switch (needs a recent Quickshell).
    readonly property bool wifiAutoconnectSupported: wifiDevice !== null && typeof wifiDevice.autoconnect === "boolean"

    readonly property bool wifiAutoconnect: wifiAutoconnectSupported && wifiDevice.autoconnect

    function setWifiAutoconnect(enabled) {
        if (!wifiAutoconnectSupported)
            return false

        wifiDevice.autoconnect = enabled
        return true
    }

    // =================================
    // WIRED
    // =================================

    readonly property var wiredDevices: wiredDeviceModel.values

    // A cable needs a link before it can be joined; the device then offers
    // its one network.
    function connectWired(device) {
        if (!device || !device.network || device.network.stateChanging)
            return false

        device.network.connect()
        return true
    }

    function disconnectWired(device) {
        if (!device)
            return false

        device.disconnect()
        return true
    }

    // =================================
    // INTERNET AND AIRPLANE MODE
    // =================================

    // "unknown" | "none" | "portal" | "limited" | "full"
    readonly property string internetState: {
        const value = Networking.connectivity

        if (value === NetworkConnectivity.None) return "none"
        if (value === NetworkConnectivity.Portal) return "portal"
        if (value === NetworkConnectivity.Limited) return "limited"
        if (value === NetworkConnectivity.Full) return "full"
        return "unknown"
    }

    readonly property bool canCheckInternet: Networking.canCheckConnectivity === true

    function checkInternet() {
        if (!canCheckInternet)
            return false

        Networking.checkConnectivity()
        return true
    }

    // NetworkManager's own internet check (it asks a web address now and
    // then). Only offered when the system has an address configured.
    readonly property bool internetCheckEnabled: Networking.connectivityCheckEnabled === true

    function setInternetCheckEnabled(enabled) {
        if (!canCheckInternet)
            return false

        Networking.connectivityCheckEnabled = enabled === true
        return true
    }

    // Airplane mode means every radio is off. Wi-Fi counts through the
    // system's rfkill switch; Bluetooth through its adapter.
    readonly property bool airplaneMode: !Networking.wifiEnabled && (!bluetoothAvailable || !bluetoothEnabled)

    function setAirplaneMode(on) {
        if (on) {
            stopActiveScan()
            Networking.wifiEnabled = false

            if (bluetoothAdapter)
                bluetoothAdapter.enabled = false
        } else {
            if (wifiHardwareEnabled)
                Networking.wifiEnabled = true

            if (bluetoothAdapter)
                bluetoothAdapter.enabled = true
        }

        return true
    }

    // =================================
    // BLUETOOTH DETAILS
    // =================================

    readonly property string bluetoothAdapterName: bluetoothAdapter ? String(bluetoothAdapter.name || "") : ""

    readonly property bool bluetoothDiscoverable: bluetoothAdapter ? bluetoothAdapter.discoverable === true : false

    function setBluetoothDiscoverable(enabled) {
        if (!bluetoothAvailable || !bluetoothEnabled)
            return false

        bluetoothAdapter.discoverable = enabled
        return true
    }

    // The adapter's short system name, such as "hci0".
    readonly property string bluetoothAdapterId: bluetoothAdapter ? String(bluetoothAdapter.adapterId || "") : ""

    // Seconds the adapter stays visible after it is made visible; 0 = until
    // it is switched off by hand.
    readonly property int bluetoothDiscoverableTimeout:
        bluetoothAdapter ? Number(bluetoothAdapter.discoverableTimeout || 0) : 0

    function setBluetoothDiscoverableTimeout(seconds) {
        const value = Math.round(Number(seconds))

        if (!bluetoothAvailable || !isFinite(value) || value < 0 || value > 3600)
            return false

        bluetoothAdapter.discoverableTimeout = value
        return true
    }

    // Other devices may ask to pair with this computer.
    readonly property bool bluetoothPairable: bluetoothAdapter ? bluetoothAdapter.pairable !== false : false

    function setBluetoothPairable(enabled) {
        if (!bluetoothAvailable || !bluetoothEnabled)
            return false

        bluetoothAdapter.pairable = enabled === true
        return true
    }

    function cancelBluetoothPair(device) {
        if (!device || !device.pairing)
            return false

        device.cancelPair()
        return true
    }

    // A device's battery as 0..1, or -1 when it does not report one.
    function bluetoothBattery(device) {
        return device && device.batteryAvailable === true
            ? device.battery
            : -1
    }

    Component.onCompleted: {
        syncWifiDevice()
        syncBluetoothAdapter()
    }
}
