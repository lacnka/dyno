import QtQuick
import "../data/ConnectivityModel.js" as Model

// One Bluetooth device: name, state and the buttons that fit that state.
// Forgetting a paired device asks first, in the same row.
SettingsListRow {
    id: row

    required property var device
    required property var manager

    readonly property string connectionWord: manager.bluetoothStateWord(device)
    readonly property string rowState: Model.bluetoothState(connectionWord, device !== null && device.paired === true, device !== null && device.pairing === true)

    property bool confirmingForget: false

    // A paired device has a Details button that opens its details under it.
    readonly property bool known: rowState === "connected" || rowState === "paired" || rowState === "connecting" || rowState === "disconnecting"
    property bool showingDetails: false

    readonly property var actionLabels: ({
        connect: "Connect",
        disconnect: "Disconnect",
        pair: "Pair",
        cancel: "Cancel",
        forget: "Forget"
    })

    title: device !== null ? Model.deviceTitle(device.name, device.deviceName, device.address) : ""

    subtitle: confirmingForget
        ? "Forget this device? You will have to pair it again."
        : Model.bluetoothStatusText(rowState, manager.bluetoothBattery(device))

    actions: confirmingForget
        ? [
            { id: "forgetYes", label: "Forget device", danger: true },
            { id: "forgetNo", label: "Keep" }
          ]
        : Model.bluetoothActions(rowState).map(id => ({
            id: id,
            label: actionLabels[id],
            danger: id === "forget",
            prominent: id === "pair" || (id === "connect")
          })).concat(known
            ? [{ id: "details", label: showingDetails ? "Hide details" : "Details" }]
            : [])

    onActionTriggered: actionId => {
        if (actionId === "connect")
            manager.connectBluetooth(device)
        else if (actionId === "disconnect")
            manager.disconnectBluetooth(device)
        else if (actionId === "pair")
            manager.pairBluetooth(device)
        else if (actionId === "cancel")
            manager.cancelBluetoothPair(device)
        else if (actionId === "forget")
            confirmingForget = true
        else if (actionId === "forgetYes") {
            confirmingForget = false
            manager.forgetBluetooth(device)
        } else if (actionId === "forgetNo")
            confirmingForget = false
        else if (actionId === "details")
            showingDetails = !showingDetails
    }

    // A device that is no longer paired has no details to show.
    onKnownChanged: if (!known) showingDetails = false

    Loader {
        width: parent.width
        active: row.showingDetails && row.known && row.device !== null
        // A Loader keeps its last height when switched off; hidden, the
        // column leaves no gap where it was.
        visible: active

        sourceComponent: BluetoothDeviceDetails {
            settings: row.settings
            manager: row.manager
            device: row.device
        }
    }
}
