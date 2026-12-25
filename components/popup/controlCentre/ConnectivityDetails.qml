import QtQuick
import "../../data/ConnectivityModel.js" as Model
import "../../theme"

// The list of Wi-Fi networks or Bluetooth devices in the Control Centre, with
// its switch, its scan button and the questions it asks. What a network is, how
// it is sorted and what can be done with it comes from ConnectivityModel.js, the
// same as in Settings (R75: this list had rules of its own).
Item {
    id: root

    required property var settings

    // ConnectivityManager.
    required property var manager

    property real sharedSurfaceRadius: settings.controlCentreRadius

    property string section: "wifi"
    property bool active: false

    readonly property bool isWifi: section === "wifi"

    // =================================
    // THE LIST
    // =================================

    // [{ key, target }]: connected first, then saved or paired, then the rest.
    readonly property var wifiEntries: {
        const groups = Model.groupWifi((manager.wifiNetworks || []).map(network => ({
            name: String(network.name || "").trim(),
            connected: network.connected === true,
            known: network.known === true,
            signal: Model.signalPercent(network.signalStrength),
            target: network
        })))

        return groups.connected.concat(groups.saved, groups.available)
            .map(item => ({ key: item.name, target: item.target }))
    }

    readonly property var bluetoothEntries: {
        const groups = Model.groupBluetooth((manager.bluetoothDevices || []).map(device => ({
            name: Model.deviceTitle(device.name, device.deviceName, device.address),
            state: manager.bluetoothStateWord(device),
            paired: device.paired === true,
            target: device
        })))

        return groups.connected.concat(groups.paired, groups.nearby)
            .map(item => ({ key: String(item.target.address || item.target.dbusPath || item.name), target: item.target }))
    }

    readonly property var entries: isWifi ? wifiEntries : bluetoothEntries

    function targetOf(key) {
        const entry = root.entries.find(item => item.key === key)

        return entry ? entry.target : null
    }

    // =================================
    // WHAT A BUTTON DOES
    // =================================

    function run(action, target) {
        if (action === "forget")
            root.openForgetDialog(target)
        else if (root.isWifi && action === "connect")
            root.connectWifi(target)
        else if (root.isWifi)
            root.manager.disconnectWifi(target)
        else if (action === "connect")
            root.manager.connectBluetooth(target)
        else if (action === "pair")
            root.manager.pairBluetooth(target)
        else if (action === "cancel")
            root.manager.cancelBluetoothPair(target)
        else
            root.manager.disconnectBluetooth(target)
    }

    // =================================
    // CONNECTING TO A NETWORK
    // =================================

    // The network being connected to, and what went wrong with which one.
    property var pendingWifiNetwork: null
    property var failedWifiNetwork: null
    property string wifiFailureText: ""

    property bool wifiPasswordDialogVisible: false
    property bool wifiPasswordDialogClosing: false
    property bool wifiPasswordSubmitting: false
    property string wifiPasswordError: ""

    function connectWifi(network) {
        root.failedWifiNetwork = null
        root.wifiFailureText = ""
        root.pendingWifiNetwork = network

        if (Model.needsPassword(root.manager.wifiSecurity(network), network.known === true))
            root.openWifiPasswordDialog("")
        else
            root.manager.connectWifi(network, "")
    }

    function submitWifiPassword(password) {
        const network = root.pendingWifiNetwork

        if (!network) {
            root.closeWifiPasswordDialog()
            return
        }

        root.wifiPasswordError = Model.passwordProblem(root.manager.wifiSecurity(network), password)

        if (root.wifiPasswordError !== "")
            return

        root.wifiPasswordSubmitting = true

        if (!root.manager.connectWifi(network, password)) {
            root.wifiPasswordSubmitting = false
            root.wifiPasswordError = "Unable to start connection."
        }
    }

    function openWifiPasswordDialog(problem) {
        root.wifiPasswordError = problem
        root.wifiPasswordSubmitting = false
        root.wifiPasswordDialogClosing = false
        root.wifiPasswordDialogVisible = true
    }

    function closeWifiPasswordDialog() {
        if (root.wifiPasswordDialogClosing)
            return

        if (!root.wifiPasswordDialogVisible) {
            root.finishWifiPasswordDialogClose()
            return
        }

        root.wifiPasswordDialogVisible = false
        root.wifiPasswordDialogClosing = true
    }

    function finishWifiPasswordDialogClose() {
        root.wifiPasswordDialogVisible = false
        root.wifiPasswordDialogClosing = false
        root.wifiPasswordSubmitting = false
        root.wifiPasswordError = ""
        root.pendingWifiNetwork = null

        wifiPasswordDialog.password = ""
        wifiPasswordDialog.passwordVisible = false
    }

    Connections {
        target: root.pendingWifiNetwork
        ignoreUnknownSignals: true

        function onConnectionFailed(reason) {
            const kind = root.manager.failureKind(reason)

            // Also for a saved network: its password was changed at the router.
            if (kind === "needs-password") {
                root.openWifiPasswordDialog(root.wifiPasswordSubmitting ? "Incorrect password. Try again." : "")
                return
            }

            root.failedWifiNetwork = root.pendingWifiNetwork
            root.wifiFailureText = Model.failureText(kind)
            root.closeWifiPasswordDialog()
        }

        function onConnectedChanged() {
            if (root.pendingWifiNetwork && root.pendingWifiNetwork.connected)
                root.closeWifiPasswordDialog()
        }
    }

    // =================================
    // FORGETTING
    // =================================

    property var pendingForgetNetwork: null
    property bool forgetDialogClosing: false
    property string forgetError: ""

    function openForgetDialog(network) {
        root.forgetError = ""
        root.forgetDialogClosing = false
        root.pendingForgetNetwork = network
    }

    function closeForgetDialog() {
        if (root.pendingForgetNetwork !== null)
            root.forgetDialogClosing = true
    }

    function finishForgetDialogClose() {
        root.forgetDialogClosing = false
        root.pendingForgetNetwork = null
        root.forgetError = ""
    }

    // =================================
    // OPEN AND CLOSED
    // =================================

    // A dialog owns interaction while visible
    // or while its closing animation is running.
    readonly property bool modalDialogOpen:
        wifiPasswordDialogVisible
        || wifiPasswordDialogClosing
        || pendingForgetNetwork !== null
        || forgetDialogClosing

    function stopScans() {
        root.manager.stopWifiScan()
        root.manager.stopBluetoothScan()
    }

    // Only the scan of the list that is left behind.
    onSectionChanged: {
        if (root.isWifi)
            root.manager.stopBluetoothScan()
        else
            root.manager.stopWifiScan()
    }

    onActiveChanged: {
        if (active)
            return

        root.stopScans()
        root.finishWifiPasswordDialogClose()
        root.finishForgetDialogClose()
    }

    Component.onDestruction: root.stopScans()

    SmoothRectangle {
        anchors.fill: parent

        radius: root.settings.popupContentRadius(root.sharedSurfaceRadius, root.settings.controlCentrePadding, 0, width, height)
        smoothness: root.settings.cornerSmoothness

        // On glass the Island behind it is the surface.
        color: root.settings.glass.on ? "transparent" : root.settings.idleColors.surfaceColor

        antialiasing: true

        Column {
            id: content

            anchors.fill: parent
            anchors.margins: root.settings.controlCentrePadding

            enabled: !root.modalDialogOpen

            spacing: root.settings.controlCentreDetailsContentSpacing

            ConnectivityHeader {
                id: header

                width: parent.width
                height: root.settings.controlCentreDetailsHeaderHeight

                settings: root.settings
                title: root.isWifi ? "Wi-Fi" : "Bluetooth"
            }

            ConnectivityActions {
                id: actions

                width: parent.width
                height: root.settings.controlCentreDetailsActionsHeight

                settings: root.settings
                manager: root.manager
                isWifi: root.isWifi
            }

            ConnectivityDeviceList {
                width: parent.width

                height: Math.min(
                    implicitHeight,
                    Math.max(0, parent.height - header.height - actions.height - content.spacing * 2)
                )

                settings: root.settings
                controller: root
            }
        }

        WifiPasswordDialog {
            id: wifiPasswordDialog

            anchors.fill: parent
            z: 10

            settings: root.settings
            sharedSurfaceRadius: root.sharedSurfaceRadius

            open: root.wifiPasswordDialogVisible
            closing: root.wifiPasswordDialogClosing

            networkName: root.pendingWifiNetwork ? String(root.pendingWifiNetwork.name || "") : ""
            errorText: root.wifiPasswordError
            submitting: root.wifiPasswordSubmitting

            onCancelled: root.closeWifiPasswordDialog()
            onPasswordEdited: root.wifiPasswordError = ""
            onSubmitted: password => root.submitWifiPassword(password)
            onCloseAnimationFinished: root.finishWifiPasswordDialogClose()
        }

        ConnectivityForgetDialog {
            anchors.fill: parent
            z: 20

            settings: root.settings
            manager: root.manager
            sharedSurfaceRadius: root.sharedSurfaceRadius

            network: root.pendingForgetNetwork
            closing: root.forgetDialogClosing
            errorText: root.forgetError

            onCloseRequested: root.closeForgetDialog()
            onErrorOccurred: message => root.forgetError = message
            onCloseAnimationFinished: root.finishForgetDialogClose()
        }
    }
}
