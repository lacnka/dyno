import QtQuick
import QtCore
import Qt.labs.folderlistmodel
import ".."
import "../../data/NetworkSettings.js" as NetworkSettings

// Settings > VPN: the VPN and WireGuard connections that NetworkManager has
// saved. Connect, disconnect, start automatically, remove, and add a new one
// from a WireGuard (.conf) or OpenVPN (.ovpn) file. Everything goes through
// NetworkDetailsManager (nmcli); this page only shows it and asks it to act.
Column {
    id: root

    required property var settings

    // NetworkDetailsManager, or null when the window runs without it.
    property var detailsManager: null

    width: parent ? parent.width : 400
    spacing: 14

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "connections", label: "Connections" }, { id: "add", label: "Add a VPN" }]
    property string currentTab: "connections"

    // Where VPN files are looked for: the Downloads folder, as a plain path.
    property string filesFolder: {
        const url = String(StandardPaths.writableLocation(StandardPaths.DownloadLocation))
        return url.indexOf("file://") === 0 ? decodeURIComponent(url.slice(7)) : url
    }

    readonly property var activeVpn: root.vpns.find(v => v.active) || null

    readonly property bool hasService: root.detailsManager !== null
    readonly property bool unavailable: root.hasService && root.detailsManager.available === false

    // The rows are kept when only their state changes, so an open panel is
    // not thrown away by a refresh.
    property var vpnIds: []
    property string openUuid: ""
    property string confirmUuid: ""

    readonly property var vpns: root.hasService ? root.detailsManager.vpns : []

    // The type follows the file's name; it can still be changed below.
    function importFile(path) {
        if (path === root.importPath)
            return
        root.importPath = path
        root.importKind = NetworkSettings.vpnKindFromPath(path)
    }

    function idsOf(list) {
        return list.map(v => v.uuid)
    }

    function syncIds() {
        const next = root.idsOf(root.vpns)

        if (next.length === root.vpnIds.length && next.every((id, i) => id === root.vpnIds[i]))
            return

        root.vpnIds = next

        if (root.openUuid !== "" && next.indexOf(root.openUuid) < 0)
            root.openUuid = ""
    }

    function vpnFor(uuid) {
        return root.vpns.find(v => v.uuid === uuid) || null
    }

    onVpnsChanged: root.syncIds()

    onOpenUuidChanged: {
        if (root.openUuid === "" && root.hasService)
            root.detailsManager.closeDetails()
    }

    Component.onCompleted: {
        root.syncIds()

        if (root.hasService)
            root.detailsManager.refresh()
    }

    Component.onDestruction: {
        if (root.hasService)
            root.detailsManager.closeDetails()
    }


    // ---- VPN files in the Downloads folder (read only while the Add tab is open) ----

    property string importPath: ""
    property string importKind: "wireguard"

    // [{ name, kind }] of .conf and .ovpn files in `filesFolder`.
    property var foundFiles: []

    function readFound() {
        const names = []

        for (let i = 0; i < finder.count; ++i)
            names.push(String(finder.get(i, "fileName")))

        const next = NetworkSettings.vpnFilesIn(names)

        if (JSON.stringify(next) !== JSON.stringify(root.foundFiles))
            root.foundFiles = next
    }

    FolderListModel {
        id: finder

        // Not read at all until the Add tab is opened, and not after.
        folder: root.currentTab === "add" && root.filesFolder !== "" ? "file://" + root.filesFolder : ""
        nameFilters: ["*.conf", "*.ovpn"]
        caseSensitive: false
        showDirs: false
        showHidden: false
        sortField: FolderListModel.Name

        onCountChanged: root.readFound()
        onStatusChanged: root.readFound()
    }

    // The state at a glance, on every tab.
    ConnectionHero {
        settings: root.settings
        visible: root.hasService && !root.unavailable

        icon: "vpn"
        active: root.activeVpn !== null
        good: root.activeVpn !== null
        heading: root.activeVpn !== null ? root.activeVpn.name : "No VPN connected"
        detail: root.activeVpn !== null
            ? "Connected · " + NetworkSettings.vpnKindLabel(root.activeVpn.kind)
            : root.vpnIds.length > 0
                ? "Connect one of your VPNs below to send your traffic through it."
                : "Add a VPN from the file your provider gave you."
        facts: {
            const list = [{ icon: "shield", text: root.vpnIds.length === 1 ? "1 saved" : root.vpnIds.length + " saved" }]
            const wireguard = root.vpns.filter(v => v.kind === "wireguard").length

            if (wireguard > 0)
                list.push({ icon: "vpn", text: wireguard + " WireGuard" })

            if (root.vpns.length - wireguard > 0)
                list.push({ icon: "vpn", text: (root.vpns.length - wireguard) + " OpenVPN or other" })

            return list
        }
    }

    SettingsTabPane {
        tab: "connections"

        SettingsSection {
            settings: root.settings
            heading: "VPN connections"
            icon: "vpn"
            description: "Private tunnels that NetworkManager has saved."
        }

        SettingsHint {
            settings: root.settings
            visible: !root.hasService || root.unavailable
            text: root.hasService
                ? "VPN needs NetworkManager's nmcli program. Install NetworkManager and make sure it is running."
                : "VPN is not available in this window."
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasService && !root.unavailable && root.vpnIds.length === 0
            text: "No VPN is saved yet. Import a file below to add one."
        }

        Column {
            width: parent.width
            visible: root.vpnIds.length > 0

            Repeater {
                model: root.vpnIds

                SettingsListRow {
                    id: row

                    required property string modelData

                    readonly property var vpn: root.vpnFor(modelData)
                    readonly property bool open: root.openUuid === modelData
                    readonly property bool confirming: root.confirmUuid === modelData

                    visible: vpn !== null
                    settings: root.settings

                    title: vpn !== null ? vpn.name : ""

                    subtitle: confirming
                        ? "Remove this VPN? Its saved settings are deleted."
                        : vpn === null ? "" : NetworkSettings.vpnKindLabel(vpn.kind) + " · " + (vpn.active ? "Connected" : "Not connected")

                    actions: confirming
                        ? [
                            { id: "deleteYes", label: "Remove VPN", danger: true },
                            { id: "deleteNo", label: "Keep" }
                          ]
                        : [
                            vpn !== null && vpn.active
                                ? { id: "disconnect", label: "Disconnect" }
                                : { id: "connect", label: "Connect", prominent: true },
                            { id: "details", label: open ? "Hide details" : "Details" },
                            { id: "delete", label: "Remove", danger: true }
                          ]

                    onActionTriggered: actionId => {
                        if (actionId === "connect") {
                            root.detailsManager.connectTo(modelData)
                        } else if (actionId === "disconnect") {
                            root.detailsManager.disconnectFrom(modelData)
                        } else if (actionId === "details") {
                            if (open) {
                                root.openUuid = ""
                            } else {
                                root.openUuid = modelData
                                root.detailsManager.openDetails(modelData)
                            }
                        } else if (actionId === "delete") {
                            root.confirmUuid = modelData
                        } else if (actionId === "deleteNo") {
                            root.confirmUuid = ""
                        } else if (actionId === "deleteYes") {
                            root.confirmUuid = ""
                            root.detailsManager.forget(modelData)
                        }
                    }

                    Loader {
                        width: parent.width
                        active: row.open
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
            visible: root.hasService && !root.unavailable && root.openUuid === "" && root.detailsManager.status !== ""
            text: root.hasService ? root.detailsManager.status : ""
            color: root.hasService && root.detailsManager.statusIsError
                ? root.settings.popupColors.common.error
                : root.settings.popupColors.common.accent
        }
    }

    SettingsTabPane {
        tab: "add"

        // ---- files found in Downloads ------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.hasService && !root.unavailable && root.foundFiles.length > 0
            heading: "Found in Downloads"
            icon: "file"
            description: "VPN files in " + root.filesFolder + ". Pick one to fill in the form below."
        }

        Column {
            width: parent.width
            visible: root.hasService && !root.unavailable && root.foundFiles.length > 0

            Repeater {
                model: root.foundFiles

                SettingsListRow {
                    required property var modelData

                    settings: root.settings
                    title: modelData.name
                    subtitle: modelData.kind === "openvpn" ? "OpenVPN file" : "WireGuard file"
                    actions: [{ id: "use", label: root.importPath === NetworkSettings.joinPath(root.filesFolder, modelData.name) ? "Chosen" : "Use this file", prominent: true }]

                    onActionTriggered: actionId => {
                        if (actionId === "use") {
                            root.importPath = NetworkSettings.joinPath(root.filesFolder, modelData.name)
                            root.importKind = modelData.kind
                        }
                    }
                }
            }
        }

        // ---- import ---------------------------------------------------------------

        SettingsSection {
            settings: root.settings
            visible: root.hasService && !root.unavailable
            heading: "Import a file"
            icon: "import"
            description: "Import the file your VPN provider gave you."
        }

        SettingsTextField {
            settings: root.settings
            visible: root.hasService && !root.unavailable

            title: "Configuration file"
            icon: "file"
            description: "The full path of a WireGuard (.conf) or OpenVPN (.ovpn) file, for example /home/you/office.conf."
            placeholder: "/home/you/office.conf"
            maximumLength: 400

            value: root.importPath

            onTextTyped: text => root.importFile(text)
            onValueEdited: nextValue => root.importFile(nextValue)
        }

        SettingsChoice {
            settings: root.settings
            visible: root.hasService && !root.unavailable

            title: "VPN type"
            icon: "vpn"
            options: [
                { value: "wireguard", label: "WireGuard" },
                { value: "openvpn", label: "OpenVPN" }
            ]

            value: root.importKind

            onValueEdited: nextValue => root.importKind = nextValue
        }

        SettingsButton {
            settings: root.settings
            visible: root.hasService && !root.unavailable

            label: "Import VPN"
            icon: "import"
            prominent: true
            enabled: root.hasService && !root.detailsManager.applying && NetworkSettings.vpnFileProblem(root.importPath) === ""

            onClicked: {
                root.forceActiveFocus()
                // The path goes when the VPN is there; a wrong one stays to be corrected.
                root.detailsManager.importVpn(root.importKind, root.importPath, () => root.importPath = "")
            }
        }

        SettingsHint {
            settings: root.settings
            size: 10
            visible: root.hasService && !root.unavailable
            text: "WireGuard works with NetworkManager as it is. OpenVPN needs the NetworkManager OpenVPN plugin (often called networkmanager-openvpn). A VPN that needs a password asks for it in nm-connection-editor."
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasService && !root.unavailable && root.detailsManager.status !== ""
            text: root.hasService ? root.detailsManager.status : ""
            color: root.hasService && root.detailsManager.statusIsError
                ? root.settings.popupColors.common.error
                : root.settings.popupColors.common.accent
        }
    }
}
