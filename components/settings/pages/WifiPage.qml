import QtQuick
import "../../layout"
import ".."
import "../../data/ConnectivityModel.js" as Model

// Settings > Wi-Fi: switch the radio, scan, join, leave and forget networks.
// Everything goes through ConnectivityManager (Quickshell.Networking, that is
// NetworkManager); this page only shows it and asks it to act.
Column {
    id: root

    component NetworkRow: WifiNetworkRow {
        required property string key

        readonly property var live: root.networkNamed(key)

        visible: live !== null
        settings: root.settings
        manager: root.connectivityManager
        detailsManager: root.detailsManager
        network: live
        expanded: root.expandedName === key

        onExpandRequested: root.expandedName = key
        onCollapseRequested: root.expandedName = ""
    }

    required property var settings

    // The saved preferences (sort order, weak networks), or null: the
    // defaults are used then.
    property var preferences: null

    // ConnectivityManager, or null when the window runs without it.
    property var connectivityManager: null

    // NetworkDetailsManager (nmcli), or null: details, hidden networks and the hotspot are then not offered.
    property var detailsManager: null

    width: parent ? parent.width : 400
    spacing: 14

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "networks", label: "Networks" }, { id: "more", label: "Adapter & hotspot" }]
    property string currentTab: "networks"

    readonly property bool hasService: root.connectivityManager !== null
    readonly property bool adapterPresent: root.hasService && root.connectivityManager.wifiAvailable === true
    readonly property bool hardwareOn: root.adapterPresent && root.connectivityManager.wifiHardwareEnabled === true
    readonly property bool radioOn: root.adapterPresent && root.connectivityManager.wifiEnabled === true
    readonly property bool scanning: root.adapterPresent && root.connectivityManager.wifiScanning === true

    // The network objects by name, rebuilt whenever one of them changes.
    readonly property var items: {
        if (!root.radioOn)
            return []

        return root.connectivityManager.wifiNetworks.map(network => ({
            name: String(network.name || "").trim(),
            connected: network.connected === true,
            known: network.known === true,
            signal: Model.signalPercent(network.signalStrength),
            network: network
        }))
    }

    readonly property string sortOrder: root.preferences ? root.preferences.wifiSortOrder : "signal"
    readonly property bool hideWeak: root.preferences ? root.preferences.wifiHideWeak === true : false

    readonly property var allGroups: Model.groupWifi(root.items, root.sortOrder)

    // Weak new networks are left out when asked; saved and connected ones
    // always show.
    readonly property var groups: ({
        connected: root.allGroups.connected,
        saved: root.allGroups.saved,
        available: Model.visibleAvailable(root.allGroups.available, root.hideWeak)
    })

    readonly property int hiddenWeak: Model.hiddenWeakCount(root.allGroups.available, root.hideWeak)

    // The network in use, for the status card.
    readonly property var current: root.allGroups.connected.length > 0 ? root.allGroups.connected[0] : null

    // The rows of each list are only rebuilt when nothing is being typed:
    // a scan moves signal strengths all the time, and a reshuffle must not
    // throw away a half-typed password.
    property string expandedName: ""
    property var connectedNames: []
    property var savedNames: []
    property var availableNames: []

    function names(list) {
        return list.map(item => item.name)
    }

    function sameList(a, b) {
        return a.length === b.length && a.every((value, i) => value === b[i])
    }

    function syncNames() {
        if (root.expandedName !== "") {
            if (root.hasName(root.expandedName)) {
                goneTimer.stop()
                return
            }

            // The open network left the list. A connection that restarts
            // (a new address or a private Wi-Fi address) can vanish from the
            // scan for a few seconds: keep its password box or details until
            // it has been gone for a while.
            if (!goneTimer.expired) {
                if (!goneTimer.running)
                    goneTimer.start()

                return
            }
        }

        goneTimer.stop()
        goneTimer.expired = false

        const connected = root.names(root.groups.connected)
        const saved = root.names(root.groups.saved)
        const available = root.names(root.groups.available)

        if (!root.sameList(connected, root.connectedNames)) root.connectedNames = connected
        if (!root.sameList(saved, root.savedNames)) root.savedNames = saved
        if (!root.sameList(available, root.availableNames)) root.availableNames = available

        if (root.expandedName !== "")
            root.expandedName = ""
    }

    function hasName(name) {
        return root.items.some(item => item.name === name)
    }

    function networkNamed(name) {
        const found = root.items.find(item => item.name === name)
        return found ? found.network : null
    }

    // How long an open network may be missing from the scan before its box
    // or details close.
    property int goneGraceMs: 15000

    Timer {
        id: goneTimer

        property bool expired: false

        interval: root.goneGraceMs
        repeat: false

        onTriggered: {
            goneTimer.expired = true
            root.syncNames()
        }
    }

    onGroupsChanged: root.syncNames()
    onExpandedNameChanged: root.syncNames()

    // Look for networks while the page is open and Wi-Fi is on.
    function startScan() {
        if (root.radioOn && root.visible)
            root.connectivityManager.startWifiScan()
    }

    function stopScan() {
        if (root.hasService)
            root.connectivityManager.stopWifiScan()
    }

    onRadioOnChanged: root.startScan()
    onVisibleChanged: root.visible ? root.startScan() : root.stopScan()

    Component.onCompleted: {
        root.syncNames()
        root.startScan()

        if (root.hasDetails)
            root.detailsManager.refresh()
    }

    readonly property bool hasDetails: root.detailsManager !== null
    readonly property string adapterDevice: root.adapterPresent ? root.connectivityManager.wifiAdapterName : ""

    Component.onDestruction: {
        root.stopScan()

        if (root.hasDetails)
            root.detailsManager.closeDetails()
    }

    // The state at a glance, on every tab.
    ConnectionHero {
        settings: root.settings
        visible: root.adapterPresent

        icon: "wifi"
        active: root.radioOn
        good: root.current !== null
        heading: !root.hardwareOn ? "Wi-Fi is switched off"
            : !root.radioOn ? "Wi-Fi is off"
            : root.current !== null ? root.current.name
            : "Not connected"
        detail: !root.radioOn ? "Turn it on to see networks nearby."
            : root.current !== null ? Model.signalSummary(root.current.signal)
            : root.scanning ? "Looking for networks..."
            : "Pick a network below to join it."
        bars: root.current !== null ? Model.signalBars(root.current.signal) : -1
        facts: {
            if (!root.radioOn)
                return []

            const list = []

            if (root.current !== null)
                list.push({ icon: "lock", text: Model.securityLabel(root.connectivityManager.wifiSecurity(root.current.network)) })

            list.push({ icon: "shield", text: root.savedNames.length + root.connectedNames.length + " saved" })
            list.push({ icon: "search", text: root.availableNames.length + " nearby" })

            if (root.adapterDevice !== "")
                list.push({ icon: "system", text: root.adapterDevice })

            return list
        }
    }

    SettingsTabPane {
        tab: "networks"

        SettingsSection {
            settings: root.settings
            heading: "Connection"
            icon: "wifi"
        }

        SettingsHint {
            settings: root.settings
            visible: !root.hasService || !root.adapterPresent
            text: root.hasService
                ? "No Wi-Fi adapter was found. This is normal on a desktop computer without a Wi-Fi card. Wi-Fi also needs NetworkManager to be running."
                : "Wi-Fi is not available in this window."
        }

        SettingsToggle {
            settings: root.settings
            visible: root.adapterPresent

            title: "Wi-Fi"
            icon: "wifi"
            description: root.hardwareOn
                ? "Turn the wireless radio on or off."
                : "Switched off by a hardware switch or a key on this computer. Switch it on there first."

            enabled: root.hardwareOn
            opacity: enabled ? 1 : 0.5

            value: root.radioOn

            onValueEdited: nextValue =>
                root.connectivityManager.setWifiEnabled(nextValue)
        }

        SettingsToggle {
            settings: root.settings
            visible: root.adapterPresent && root.connectivityManager.wifiAutoconnectSupported === true

            title: "Connect automatically"
            icon: "repeat"
            description: "Join a saved network by itself when it is in range."

            value: root.hasService && root.connectivityManager.wifiAutoconnect === true

            onValueEdited: nextValue =>
                root.connectivityManager.setWifiAutoconnect(nextValue)
        }

        SettingsButton {
            settings: root.settings
            visible: root.radioOn

            label: "Scan for networks"
            icon: "search"
            enabled: !root.scanning

            onClicked: root.startScan()
        }

        Text {
            visible: root.scanning

            width: parent.width
            textFormat: Text.PlainText
            text: "Looking for networks..."

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(10)
            font.weight: root.settings.normalFontWeight
        }

        // ---- connected ---------------------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.connectedNames.length > 0
            heading: "Connected network"
            icon: "check"
        }

        Column {
            width: parent.width
            visible: root.connectedNames.length > 0

            Repeater {
                model: KeyedRows { keys: root.connectedNames }

                NetworkRow {}
            }
        }

        // ---- saved -------------------------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.savedNames.length > 0
            heading: "Saved networks"
            icon: "lock"
            description: "Networks you have joined before."
        }

        Column {
            width: parent.width
            visible: root.savedNames.length > 0

            Repeater {
                model: KeyedRows { keys: root.savedNames }

                NetworkRow {}
            }
        }

        // ---- available ---------------------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.radioOn
            heading: "Available networks"
            icon: "wifi"
        }

        SettingsHint {
            settings: root.settings
            visible: root.radioOn && !root.scanning && root.availableNames.length === 0
            text: "No other networks found. Press Scan for networks to look again."
        }

        Column {
            width: parent.width
            visible: root.availableNames.length > 0

            Repeater {
                model: KeyedRows { keys: root.availableNames }

                NetworkRow {}
            }
        }

        SettingsHint {
            settings: root.settings
            size: 10
            visible: root.radioOn && root.hiddenWeak > 0
            text: root.hiddenWeak === 1
                ? "1 network with a weak signal is hidden."
                : root.hiddenWeak + " networks with a weak signal are hidden."
        }

        // ---- list options ------------------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.adapterPresent && root.preferences !== null
            heading: "Network list"
            icon: "layers"
            description: "How the networks above are shown."
        }

        SettingsChoice {
            settings: root.settings
            visible: root.adapterPresent && root.preferences !== null

            title: "Sort networks"
            icon: "speed"
            options: [
                { value: "signal", label: "Strongest first", icon: "wifi" },
                { value: "name", label: "A to Z", icon: "text" }
            ]
            value: root.sortOrder

            onValueEdited: next => root.preferences.wifiSortOrder = next
        }

        SettingsToggle {
            settings: root.settings
            visible: root.adapterPresent && root.preferences !== null

            title: "Hide weak networks"
            icon: "eye"
            description: "Leave out new networks with a weak signal (under 25%); joining them rarely works well. Saved networks always show."

            value: root.hideWeak

            onValueEdited: next => root.preferences.wifiHideWeak = next
        }

        SettingsHint {
            settings: root.settings
            visible: root.adapterPresent && !root.radioOn
            text: "Wi-Fi is off. Turn it on to see networks."
        }

        // ---- adapter -----------------------------------------------------------
    }

    SettingsTabPane {
        tab: "more"

        SettingsSection {
            settings: root.settings
            visible: root.adapterPresent
            heading: "Adapter"
            icon: "system"
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.adapterPresent

            label: "Adapter name"
            icon: "wifi"
            value: root.adapterPresent ? root.connectivityManager.wifiAdapterName : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.adapterPresent

            label: "Hardware address"
            icon: "system"
            value: root.adapterPresent ? root.connectivityManager.wifiAdapterAddress : ""
        }

        // ---- hidden network and hotspot ---------------------------------------

        SettingsHint {
            settings: root.settings
            visible: root.hasDetails && root.detailsManager.available === false
            text: "Network details, hidden networks and the hotspot need NetworkManager's nmcli program. Install NetworkManager and make sure it is running."
        }

        // What became of the last change: the hidden network's or the hotspot's.
        SettingsHint {
            objectName: "networkStatus"
            settings: root.settings
            visible: root.hasDetails && root.detailsManager.status !== "" && !root.detailsManager.applying
            text: root.hasDetails ? root.detailsManager.status : ""
            color: root.hasDetails && root.detailsManager.statusIsError
                ? root.settings.popupColors.common.error
                : root.settings.popupColors.common.accent
        }

        SettingsSection {
            settings: root.settings
            visible: root.hasDetails && root.adapterPresent && root.detailsManager.available
            heading: "Join a hidden network"
            icon: "eye"
            description: "For a network that does not show its name in the list."
        }

        Loader {
            width: parent.width
            active: root.hasDetails && root.adapterPresent && root.detailsManager.available
            // A Loader keeps its last height when switched off; hidden, the
            // column leaves no gap where it was.
            visible: active

            sourceComponent: HiddenNetworkForm {
                settings: root.settings
                manager: root.detailsManager
                device: root.adapterDevice
            }
        }

        SettingsSection {
            settings: root.settings
            visible: root.hasDetails && root.adapterPresent && root.detailsManager.available
            heading: "Personal hotspot"
            icon: "network"
            description: "Let other devices join a Wi-Fi network made by this computer."
        }

        Loader {
            width: parent.width
            active: root.hasDetails && root.adapterPresent && root.detailsManager.available
            // A Loader keeps its last height when switched off; hidden, the
            // column leaves no gap where it was.
            visible: active

            sourceComponent: HotspotPanel {
                settings: root.settings
                manager: root.detailsManager
                device: root.adapterDevice
            }
        }
    }
}
