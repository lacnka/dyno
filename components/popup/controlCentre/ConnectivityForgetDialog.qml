import QtQuick

// "Forget network?" and "Forget device?": a Wi-Fi network and a Bluetooth
// device share it (only Bluetooth devices have "paired").
ControlCentreDialog {
    id: root

    required property var manager

    // What is to be forgotten, or null.
    required property var network

    signal closeRequested()
    signal errorOccurred(string message)

    readonly property bool bluetoothTarget: root.network !== null && root.network.paired !== undefined

    open: root.network !== null && !root.closing

    maximumWidth: 300
    title: root.bluetoothTarget ? "Forget device?" : "Forget network?"

    onOutsideClicked: root.closeRequested()

    function forget() {
        const target = root.network

        if (!target || (root.bluetoothTarget ? root.manager.forgetBluetooth(target) : root.manager.removeSavedWifiNetwork(target)))
            root.closeRequested()
        else
            root.errorOccurred(root.bluetoothTarget ? "Unable to forget this device." : "Unable to forget this network.")
    }

    DialogText {
        settings: root.settings
        text: !root.network ? ""
            : root.bluetoothTarget ? `Remove "${root.network.name || root.network.deviceName}" from paired devices?`
            : `Remove "${root.network.name}" from saved networks?`
    }

    buttons: [
        DialogButton {
            settings: root.settings
            text: "Cancel"
            tapEnabled: root.open
            onTapped: root.closeRequested()
        },
        DialogButton {
            settings: root.settings
            prominent: true
            text: "Forget"
            tapEnabled: root.open
            onTapped: root.forget()
        }
    ]
}
