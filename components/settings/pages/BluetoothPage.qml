import QtQuick
import "../../layout"
import ".."
import "../../data/ConnectivityModel.js" as Model

// Settings > Bluetooth: switch the adapter, scan, pair, connect, disconnect
// and forget devices. Everything goes through ConnectivityManager
// (Quickshell.Bluetooth, that is BlueZ).
Column {
    id: root

    component DeviceRow: BluetoothDeviceRow {
        required property string key

        visible: device !== null
        settings: root.settings
        manager: root.connectivityManager
        device: root.deviceFor(key)
    }

    required property var settings

    // The saved preferences (hide unnamed devices), or null.
    property var preferences: null

    // ConnectivityManager, or null when the window runs without it.
    property var connectivityManager: null

    width: parent ? parent.width : 400
    spacing: 14

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "devices", label: "Devices" }, { id: "adapter", label: "Adapter" }]
    property string currentTab: "devices"

    readonly property bool hideUnnamed: root.preferences ? root.preferences.bluetoothHideUnnamed === true : false

    readonly property bool hasService: root.connectivityManager !== null
    readonly property bool adapterPresent: root.hasService && root.connectivityManager.bluetoothAvailable === true
    readonly property bool radioOn: root.adapterPresent && root.connectivityManager.bluetoothEnabled === true
    readonly property bool scanning: root.adapterPresent && root.connectivityManager.bluetoothScanning === true

    readonly property var items: {
        if (!root.radioOn)
            return []

        return root.connectivityManager.bluetoothDevices.map(device => ({
            name: Model.deviceTitle(device.name, device.deviceName, device.address),
            state: Model.bluetoothState(
                root.connectivityManager.bluetoothStateWord(device),
                device.paired === true,
                device.pairing === true
            ),
            paired: device.paired === true,
            named: Model.hasRealName(device.name, device.deviceName),
            device: device,
            key: String(device.address || device.dbusPath || device.name || "")
        }))
    }

    readonly property var allGroups: Model.groupBluetooth(root.items)

    // Nearby devices that only show an address are left out when asked.
    readonly property var groups: ({
        connected: root.allGroups.connected,
        paired: root.allGroups.paired,
        nearby: Model.visibleNearby(root.allGroups.nearby, root.hideUnnamed)
    })

    readonly property int hiddenUnnamed: root.allGroups.nearby.length - root.groups.nearby.length

    // The battery of the first connected device that reports one, 0..1 or -1.
    readonly property real firstBattery: {
        for (const item of root.allGroups.connected) {
            const level = root.connectivityManager.bluetoothBattery(item.device)

            if (level >= 0)
                return level
        }

        return -1
    }

    // Like the Wi-Fi page, the lists only change shape when the set of
    // devices changes, so a button the user is about to press does not move, and
    // the other rows stay as they are (an open name field, open details).
    property var connectedKeys: []
    property var pairedKeys: []
    property var nearbyKeys: []

    function keys(list) {
        return list.map(item => item.key)
    }

    function sameList(a, b) {
        return a.length === b.length && a.every((value, i) => value === b[i])
    }

    function syncKeys() {
        const connected = root.keys(root.groups.connected)
        const paired = root.keys(root.groups.paired)
        const nearby = root.keys(root.groups.nearby)

        if (!root.sameList(connected, root.connectedKeys)) root.connectedKeys = connected
        if (!root.sameList(paired, root.pairedKeys)) root.pairedKeys = paired
        if (!root.sameList(nearby, root.nearbyKeys)) root.nearbyKeys = nearby
    }

    function deviceFor(key) {
        const found = root.items.find(item => item.key === key)
        return found ? found.device : null
    }

    onGroupsChanged: root.syncKeys()

    function startScan() {
        if (root.radioOn && root.visible)
            root.connectivityManager.startBluetoothScan()
    }

    function stopScan() {
        if (root.hasService)
            root.connectivityManager.stopBluetoothScan()
    }

    onRadioOnChanged: root.startScan()
    onVisibleChanged: root.visible ? root.startScan() : root.stopScan()

    Component.onCompleted: {
        root.syncKeys()
        root.startScan()
    }

    Component.onDestruction: root.stopScan()

    // The state at a glance, on every tab.
    ConnectionHero {
        settings: root.settings
        visible: root.adapterPresent

        icon: "bluetooth"
        active: root.radioOn
        good: root.connectedKeys.length > 0
        heading: !root.radioOn ? "Bluetooth is off"
            : root.connectedKeys.length > 0 ? (root.connectedKeys.length === 1 ? "1 device connected" : root.connectedKeys.length + " devices connected")
            : "On"
        detail: !root.radioOn ? "Turn it on to use headphones, mice and other devices."
            : Model.connectedSummary(root.allGroups.connected.map(item => item.name))
            + (root.scanning ? ". Looking for devices..." : ".")
        facts: {
            if (!root.radioOn)
                return []

            const list = []

            if (root.firstBattery >= 0)
                list.push({ icon: "battery", text: Math.round(root.firstBattery * 100) + "%" })

            list.push({ icon: "shield", text: root.pairedKeys.length + root.connectedKeys.length + " paired" })
            list.push({ icon: "search", text: root.nearbyKeys.length + " nearby" })

            if (root.connectivityManager.bluetoothDiscoverable === true)
                list.push({ icon: "eye", text: "Visible" })

            return list
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Connection"
        icon: "bluetooth"
    }

    SettingsHint {
        settings: root.settings
        visible: !root.hasService || !root.adapterPresent
        text: root.hasService
            ? "No Bluetooth adapter was found. Bluetooth also needs the bluetooth service (BlueZ) to be running."
            : "Bluetooth is not available in this window."
    }

    SettingsToggle {
        settings: root.settings
        visible: root.adapterPresent

        title: "Bluetooth"
        icon: "bluetooth"
        description: root.adapterPresent && root.connectivityManager.bluetoothAdapterName !== ""
            ? "Turn the adapter \"" + root.connectivityManager.bluetoothAdapterName + "\" on or off."
            : "Turn the adapter on or off."

        value: root.radioOn

        onValueEdited: nextValue =>
            root.connectivityManager.setBluetoothEnabled(nextValue)
    }

    SettingsTabPane {
        tab: "devices"

        SettingsButton {
            settings: root.settings
            visible: root.radioOn

            label: "Scan for devices"
            icon: "search"
            enabled: !root.scanning

            onClicked: root.startScan()
        }

        Text {
            visible: root.scanning

            width: parent.width
            textFormat: Text.PlainText
            text: "Looking for devices..."

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(10)
            font.weight: root.settings.normalFontWeight
        }

        // ---- connected ---------------------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.connectedKeys.length > 0
            heading: "Connected devices"
            icon: "check"
        }

        Column {
            width: parent.width
            visible: root.connectedKeys.length > 0

            Repeater {
                model: KeyedRows { keys: root.connectedKeys }

                DeviceRow {}
            }
        }

        // ---- paired ------------------------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.pairedKeys.length > 0
            heading: "Paired devices"
            icon: "shield"
            description: "Devices you have set up before."
        }

        Column {
            width: parent.width
            visible: root.pairedKeys.length > 0

            Repeater {
                model: KeyedRows { keys: root.pairedKeys }

                DeviceRow {}
            }
        }

        // ---- nearby ------------------------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.radioOn
            heading: "Nearby devices"
            icon: "search"
            description: "Pairing works for devices that need no PIN code."
        }

        SettingsHint {
            settings: root.settings
            visible: root.radioOn && !root.scanning && root.nearbyKeys.length === 0
            text: "No new devices found. Put the device in pairing mode and press Scan for devices."
        }

        Column {
            width: parent.width
            visible: root.nearbyKeys.length > 0

            Repeater {
                model: KeyedRows { keys: root.nearbyKeys }

                DeviceRow {}
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.adapterPresent && !root.radioOn
            text: "Bluetooth is off. Turn it on to see devices."
        }

        SettingsHint {
            settings: root.settings
            size: 10
            visible: root.radioOn && root.hiddenUnnamed > 0
            text: root.hiddenUnnamed === 1
                ? "1 nearby device without a name is hidden."
                : root.hiddenUnnamed + " nearby devices without a name are hidden."
        }

        SettingsSection {
            settings: root.settings
            visible: root.adapterPresent && root.preferences !== null
            heading: "Device list"
            icon: "layers"
            description: "How the devices above are shown."
        }

        SettingsToggle {
            settings: root.settings
            visible: root.adapterPresent && root.preferences !== null

            title: "Hide devices without a name"
            icon: "eye"
            description: "Leave out nearby devices that only show an address, such as other people's phones, watches and beacons."

            value: root.hideUnnamed

            onValueEdited: next => root.preferences.bluetoothHideUnnamed = next
        }
    }

    SettingsTabPane {
        tab: "adapter"

        SettingsSection {
            settings: root.settings
            visible: root.adapterPresent
            heading: "This computer"
            icon: "system"
            description: "How other devices see this computer."
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.adapterPresent

            label: "Name"
            icon: "bluetooth"
            value: root.adapterPresent ? root.connectivityManager.bluetoothAdapterName : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.adapterPresent && root.connectivityManager.bluetoothAdapterId !== undefined
                && root.connectivityManager.bluetoothAdapterId !== ""

            label: "Adapter"
            icon: "system"
            value: root.adapterPresent && root.connectivityManager.bluetoothAdapterId !== undefined
                ? root.connectivityManager.bluetoothAdapterId : ""
        }

        SettingsToggle {
            settings: root.settings
            visible: root.radioOn

            title: "Visible to other devices"
            icon: "eye"
            description: "Lets nearby devices find this computer while you pair them."

            value: root.hasService && root.connectivityManager.bluetoothDiscoverable === true

            onValueEdited: nextValue =>
                root.connectivityManager.setBluetoothDiscoverable(nextValue)
        }

        SettingsChoice {
            settings: root.settings
            visible: root.radioOn && root.connectivityManager.bluetoothDiscoverableTimeout !== undefined

            title: "Visible for"
            icon: "timer"
            description: "How long this computer stays visible after you make it visible."
            dropdown: true

            options: Model.visibleTimeChoices(root.connectivityManager.bluetoothDiscoverableTimeout)
                .map(choice => ({ value: String(choice.value), label: choice.label }))
            value: root.radioOn && root.connectivityManager.bluetoothDiscoverableTimeout !== undefined
                ? String(root.connectivityManager.bluetoothDiscoverableTimeout) : "180"

            onValueEdited: next => root.connectivityManager.setBluetoothDiscoverableTimeout(Number(next))
        }

        SettingsToggle {
            settings: root.settings
            visible: root.radioOn && root.connectivityManager.bluetoothPairable !== undefined

            title: "Allow pairing requests"
            icon: "shield"
            description: "Let other devices ask to pair with this computer. Pairing that you start from this page always works."

            value: root.radioOn && root.connectivityManager.bluetoothPairable === true

            onValueEdited: next => root.connectivityManager.setBluetoothPairable(next)
        }

        SettingsHint {
            settings: root.settings
            visible: root.adapterPresent && !root.radioOn
            text: "Turn Bluetooth on to change how this computer is seen."
        }
    }
}
