import QtQuick
import "../data/ConnectivityModel.js" as Model

// What a paired Bluetooth device is and how it may behave: its kind, address,
// battery and pairing, a name of your own, and whether it may connect by
// itself, is blocked, or may wake the computer. Changes go through the
// connectivity service (`manager`), which BlueZ then stores on the device.
Column {
    id: root

    required property var settings
    required property var manager
    required property var device

    width: parent ? parent.width : 400
    spacing: 2

    readonly property bool present: root.device !== null && root.device !== undefined
    readonly property string battery: root.present ? Model.batteryText(root.manager.bluetoothBattery(root.device)) : ""

    // The adapter name is shown when the service has one.
    readonly property string adapterName: root.manager.bluetoothAdapterName !== undefined ? String(root.manager.bluetoothAdapterName) : ""

    SettingsInfoRow {
        settings: root.settings
        label: "Type"
        value: root.present ? Model.bluetoothKind(root.device.icon) : ""
    }

    SettingsInfoRow {
        settings: root.settings
        label: "Address"
        value: root.present ? String(root.device.address || "") : ""
    }

    SettingsInfoRow {
        settings: root.settings
        label: "Model name"
        visible: root.present && String(root.device.deviceName || "") !== ""
        value: root.present ? String(root.device.deviceName || "") : ""
    }

    SettingsInfoRow {
        settings: root.settings
        label: "Battery"
        visible: root.battery !== ""
        value: root.battery
    }

    SettingsInfoRow {
        settings: root.settings
        label: "Pairing"
        value: root.present
            ? Model.bluetoothPairingText(root.device.paired === true, root.device.bonded === true, root.device.trusted === true, root.device.blocked === true)
            : ""
    }

    SettingsInfoRow {
        settings: root.settings
        label: "Adapter"
        visible: root.adapterName !== ""
        value: root.adapterName
    }

    Item { width: 1; height: 8 }

    SettingsTextField {
        id: nameField

        settings: root.settings
        title: "Name"
        description: "Shown in DynoShell and in other apps on this computer."
        value: root.present ? Model.deviceTitle(root.device.name, root.device.deviceName, root.device.address) : ""
        maximumLength: 64

        onValueEdited: nextValue => {
            const problem = Model.deviceNameProblem(nextValue)
            nameField.problem = problem

            if (problem === "" && !root.manager.renameBluetooth(root.device, nextValue))
                nameField.problem = "The name could not be changed."
        }
    }

    SettingsToggle {
        settings: root.settings
        title: "Connect automatically"
        description: "Trust this device so it can connect by itself when it is near."
        value: root.present && root.device.trusted === true
        onValueEdited: nextValue => root.manager.setBluetoothTrusted(root.device, nextValue)
    }

    SettingsToggle {
        settings: root.settings
        title: "Allow waking the computer"
        description: "Useful for keyboards and mice."
        value: root.present && root.device.wakeAllowed === true
        onValueEdited: nextValue => root.manager.setBluetoothWakeAllowed(root.device, nextValue)
    }

    SettingsToggle {
        settings: root.settings
        title: "Block this device"
        description: "A blocked device cannot connect until it is unblocked."
        value: root.present && root.device.blocked === true
        onValueEdited: nextValue => root.manager.setBluetoothBlocked(root.device, nextValue)
    }
}
