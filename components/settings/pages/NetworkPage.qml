import QtQuick
import ".."
import "../../data/ConnectivityModel.js" as Model
import "../../data/NetworkSettings.js" as NetworkSettings

// Settings > Network: is the internet reachable, airplane mode, the
// Ethernet cable, and every connection NetworkManager has saved. Wi-Fi and
// Bluetooth have their own pages.
Column {
    id: root

    required property var settings

    // ConnectivityManager, or null when the window runs without it.
    property var connectivityManager: null

    // NetworkDetailsManager (nmcli), or null: the Details button is then not offered.
    property var detailsManager: null
    property string openWired: ""

    width: parent ? parent.width : 400
    spacing: 14

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "overview", label: "Overview" }, { id: "saved", label: "Saved connections" }]
    property string currentTab: "overview"

    readonly property bool hasService: root.connectivityManager !== null
    readonly property var wired: root.hasService ? root.connectivityManager.wiredDevices : []
    readonly property bool hasDetails: root.detailsManager !== null
    readonly property bool detailsUsable: root.hasDetails && root.detailsManager.available !== false

    // What carries the connection now, for the status card.
    readonly property var wifiNow: root.hasService && root.connectivityManager.connectedWifiNetwork !== undefined
        ? root.connectivityManager.connectedWifiNetwork : null
    readonly property var wiredNow: root.wired.find(device => root.connectivityManager.connectionWord(device.state) === "connected") || null
    readonly property var vpnNow: root.hasDetails ? (root.detailsManager.vpns || []).find(v => v.active) || null : null

    // ---- saved connections -------------------------------------------------------

    property string savedFilter: "all"
    property string openSaved: ""
    property string confirmSaved: ""

    readonly property var allConnections: root.hasDetails && Array.isArray(root.detailsManager.connections)
        ? root.detailsManager.connections : []
    readonly property var activeIds: root.hasDetails && Array.isArray(root.detailsManager.activeIds)
        ? root.detailsManager.activeIds : []
    readonly property var savedCounts: NetworkSettings.savedConnectionCounts(root.allConnections)
    readonly property var savedRows: NetworkSettings.savedConnections(root.allConnections, root.activeIds, root.savedFilter)

    // The list only changes shape when its set of rows changes, so a button
    // does not move under the pointer when a connection goes up or down.
    property var savedIds: []

    function syncSaved() {
        const next = root.savedRows.map(row => row.uuid)

        if (next.length !== root.savedIds.length || next.some((id, i) => id !== root.savedIds[i]))
            root.savedIds = next

        if (root.openSaved !== "" && next.indexOf(root.openSaved) < 0)
            root.openSaved = ""

        if (root.confirmSaved !== "" && next.indexOf(root.confirmSaved) < 0)
            root.confirmSaved = ""
    }

    onSavedRowsChanged: root.syncSaved()

    // Details that lose their row (removed, or filtered away) are closed.
    onOpenSavedChanged: {
        if (root.openSaved === "" && root.openWired === "" && root.hasDetails)
            root.detailsManager.closeDetails()
    }

    function savedRow(uuid) {
        return root.savedRows.find(row => row.uuid === uuid) || null
    }

    function savedSubtitle(row) {
        if (row === null)
            return ""

        if (root.confirmSaved === row.uuid)
            return row.active
                ? "Remove this connection? It is in use and disconnects now; its saved settings are deleted."
                : "Remove this connection? Its saved settings are deleted."

        const where = row.active
            ? (row.device !== "" ? "In use on " + row.device : "In use")
            : "Not in use"

        return row.label + " · " + where
    }

    function toggleSavedDetails(uuid) {
        if (root.openSaved === uuid) {
            root.openSaved = ""
            root.detailsManager.closeDetails()
            return
        }

        root.openWired = ""
        root.openSaved = uuid
        root.detailsManager.openDetails(uuid)
    }

    function filterLabel(id, label) {
        return label + " (" + (root.savedCounts[id] || 0) + ")"
    }

    function wiredSubtitle(device) {
        const status = Model.wiredStatusText(
            root.connectivityManager.connectionWord(device.state),
            device.hasLink === undefined ? undefined : device.hasLink === true
        )
        const speed = Model.linkSpeedText(device.linkSpeed)

        return speed !== "" ? status + " · " + speed : status
    }

    function wiredActions(device) {
        const word = root.connectivityManager.connectionWord(device.state)
        const list = []

        if (word === "connected")
            list.push({ id: "disconnect", label: "Disconnect" })
        else if (word === "disconnected" && device.hasLink !== false)
            list.push({ id: "connect", label: "Connect", prominent: true })

        if (root.detailsManager !== null)
            list.push({ id: "details", label: root.openWired === String(device.name) ? "Hide details" : "Details" })

        return list
    }

    function toggleWiredDetails(device) {
        const name = String(device.name)

        if (root.openWired === name) {
            root.openWired = ""
            root.detailsManager.closeDetails()
            return
        }

        root.openSaved = ""
        root.openWired = name

        const open = () => root.detailsManager.openDetails(root.detailsManager.uuidFor("ethernet", "", name))

        if (root.detailsManager.uuidFor("ethernet", "", name) !== "")
            open()
        else
            root.detailsManager.refresh(open)
    }

    Component.onCompleted: {
        root.syncSaved()

        if (root.detailsManager !== null)
            root.detailsManager.refresh()
    }

    Component.onDestruction: {
        if (root.detailsManager !== null)
            root.detailsManager.closeDetails()
    }

    // The state at a glance, on every tab.
    ConnectionHero {
        settings: root.settings
        visible: root.hasService

        icon: "network"
        active: root.hasService && root.connectivityManager.internetState !== "none"
            && root.connectivityManager.internetState !== "unknown"
        good: root.hasService && root.connectivityManager.internetState === "full"
        heading: root.hasService ? Model.internetHeading(root.connectivityManager.internetState) : ""
        detail: root.hasService ? Model.internetText(root.connectivityManager.internetState) : ""
        facts: {
            if (!root.hasService)
                return []

            const list = []

            if (root.wifiNow !== null)
                list.push({ icon: "wifi", text: String(root.wifiNow.name || "Wi-Fi") })

            if (root.wiredNow !== null) {
                const speed = Model.linkSpeedText(root.wiredNow.linkSpeed)
                list.push({ icon: "cable", text: speed !== "" ? "Ethernet · " + speed : "Ethernet" })
            }

            if (root.vpnNow !== null)
                list.push({ icon: "vpn", text: root.vpnNow.name })

            if (root.connectivityManager.airplaneMode === true)
                list.push({ icon: "plane", text: "Airplane mode" })

            return list
        }
    }

    SettingsTabPane {
        tab: "overview"

        SettingsSection {
            settings: root.settings
            heading: "Internet"
            icon: "network"
        }

        SettingsHint {
            settings: root.settings
            visible: !root.hasService
            text: "Network information is not available in this window."
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Internet status"
            icon: "network"
            value: root.hasService ? Model.internetText(root.connectivityManager.internetState) : ""
        }

        SettingsButton {
            settings: root.settings
            visible: root.hasService && root.connectivityManager.canCheckInternet === true

            label: "Check again"
            icon: "repeat"

            onClicked: root.connectivityManager.checkInternet()
        }

        SettingsToggle {
            settings: root.settings
            visible: root.hasService && root.connectivityManager.canCheckInternet === true
                && root.connectivityManager.internetCheckEnabled !== undefined

            title: "Check the internet connection"
            icon: "globe"
            description: "NetworkManager asks a web address now and then, to notice a sign-in page (as in hotels) or a lost connection. Turning it off stops those requests."

            value: root.hasService && root.connectivityManager.internetCheckEnabled === true

            onValueEdited: next => root.connectivityManager.setInternetCheckEnabled(next)
        }

        SettingsToggle {
            settings: root.settings
            visible: root.hasService

            title: "Airplane mode"
            icon: "plane"
            description: "Turns Wi-Fi and Bluetooth off. Turning it off switches them both back on."

            value: root.hasService && root.connectivityManager.airplaneMode === true

            onValueEdited: nextValue =>
                root.connectivityManager.setAirplaneMode(nextValue)
        }

        SettingsSection {
            settings: root.settings
            visible: root.hasService
            heading: "Cable"
            icon: "cable"
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasService && root.wired.length === 0
            text: "No Ethernet adapter was found."
        }

        Column {
            width: parent.width
            visible: root.wired.length > 0

            Repeater {
                model: root.wired

                SettingsListRow {
                    required property var modelData

                    // Open details follow the cable: read again once it is
                    // connected or disconnected (not while a change is applied;
                    // the manager reads them again itself then).
                    readonly property string word: root.connectivityManager.connectionWord(modelData.state)

                    onWordChanged: {
                        if (root.openWired === String(modelData.name) && root.detailsManager !== null
                            && !root.detailsManager.applying && (word === "connected" || word === "disconnected"))
                            root.detailsManager.reloadDetails()
                    }

                    settings: root.settings

                    title: String(modelData.name || "Ethernet")
                    subtitle: root.wiredSubtitle(modelData)
                    actions: root.wiredActions(modelData)

                    onActionTriggered: actionId => {
                        if (actionId === "connect")
                            root.connectivityManager.connectWired(modelData)
                        else if (actionId === "disconnect")
                            root.connectivityManager.disconnectWired(modelData)
                        else if (actionId === "details")
                            root.toggleWiredDetails(modelData)
                    }

                    Loader {
                        width: parent.width
                        active: root.detailsManager !== null && root.openWired === String(modelData.name)
                        // A Loader keeps its last height when switched off; hidden, the
                        // column leaves no gap where it was.
                        visible: active

                        sourceComponent: ConnectionDetails {
                            settings: root.settings
                            manager: root.detailsManager
                        }
                    }
                }
            }
        }

        SettingsHint {
            settings: root.settings
            size: 10
            text: "Wi-Fi and Bluetooth have their own pages in the Connections group."
        }
    }

    SettingsTabPane {
        tab: "saved"

        SettingsTabIntro {
            settings: root.settings
            text: "Every network setting NetworkManager keeps: Wi-Fi networks, cables, VPNs and more. Remove the ones you no longer use."
        }

        SettingsHint {
            settings: root.settings
            visible: !root.detailsUsable
            text: root.hasDetails
                ? "Saved connections need NetworkManager's nmcli program. Install NetworkManager and make sure it is running."
                : "Saved connections are not available in this window."
        }

        SettingsChoice {
            settings: root.settings
            visible: root.detailsUsable

            title: "Saved connections"
            icon: "layers"
            dropdown: true
            options: [
                { value: "all", label: root.filterLabel("all", "All connections"), icon: "network" },
                { value: "wifi", label: root.filterLabel("wifi", "Wi-Fi"), icon: "wifi" },
                { value: "ethernet", label: root.filterLabel("ethernet", "Ethernet"), icon: "cable" },
                { value: "vpn", label: root.filterLabel("vpn", "VPN"), icon: "vpn" },
                { value: "other", label: root.filterLabel("other", "Other"), icon: "system" }
            ]
            value: root.savedFilter

            onValueEdited: next => {
                root.confirmSaved = ""
                root.savedFilter = next
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.detailsUsable && root.savedIds.length === 0
            text: root.savedFilter === "all" ? "No connection is saved yet." : "No saved connection of this kind."
        }

        Column {
            width: parent.width
            visible: root.detailsUsable && root.savedIds.length > 0

            Repeater {
                model: root.savedIds

                SettingsListRow {
                    id: savedRowItem

                    required property string modelData

                    readonly property var row: root.savedRow(modelData)
                    readonly property bool confirming: root.confirmSaved === modelData

                    visible: row !== null
                    settings: root.settings

                    title: row !== null ? row.name : ""
                    subtitle: root.savedSubtitle(row)

                    actions: confirming
                        ? [
                            { id: "removeYes", label: "Remove connection", danger: true },
                            { id: "removeNo", label: "Keep" }
                          ]
                        : [
                            { id: "details", label: root.openSaved === modelData ? "Hide details" : "Details" },
                            { id: "remove", label: "Remove", danger: true }
                          ]

                    onActionTriggered: actionId => {
                        if (actionId === "details") {
                            root.toggleSavedDetails(modelData)
                        } else if (actionId === "remove") {
                            root.confirmSaved = modelData
                        } else if (actionId === "removeNo") {
                            root.confirmSaved = ""
                        } else if (actionId === "removeYes") {
                            root.confirmSaved = ""

                            if (root.openSaved === modelData) {
                                root.openSaved = ""
                                root.detailsManager.closeDetails()
                            }

                            root.detailsManager.forget(modelData)
                        }
                    }

                    Loader {
                        width: parent.width
                        active: root.openSaved === savedRowItem.modelData
                        // A Loader keeps its last height when switched off; hidden, the
                        // column leaves no gap where it was.
                        visible: active

                        sourceComponent: ConnectionDetails {
                            settings: root.settings
                            manager: root.detailsManager
                        }
                    }
                }
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.detailsUsable && root.openSaved === "" && root.detailsManager.status !== ""
            text: root.hasDetails ? root.detailsManager.status : ""
            color: root.hasDetails && root.detailsManager.statusIsError
                ? root.settings.popupColors.common.error
                : root.settings.popupColors.common.accent
        }
    }
}
