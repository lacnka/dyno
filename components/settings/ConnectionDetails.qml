import QtQuick
import "../data/NetworkSettings.js" as NetworkSettings

// What a saved connection uses and how to change it: address, router, DNS,
// hardware address, automatic joining, low data mode, a private Wi-Fi address,
// the saved Wi-Fi password. It shows whatever NetworkDetailsManager has open
// (`manager.details`); the row that holds it asks the manager to open one.
//
// A value that is typed is checked as it is typed and only sent when it is
// valid. The manager checks the internet after a change to the address or DNS
// and puts the old settings back if the internet stopped working.
Column {
    id: root

    required property var settings
    required property var manager

    width: parent ? parent.width : 400
    spacing: 10

    readonly property var details: manager.details
    readonly property var profile: details.profile === undefined ? null : details.profile
    readonly property var live: details.live === undefined ? null : details.live
    readonly property var accessPoint: details.accessPoint === undefined ? null : details.accessPoint
    readonly property bool ready: details.found === true && profile !== null
    readonly property bool isWifi: details.kind === "wifi"
    readonly property bool addressable: details.kind === "wifi" || details.kind === "ethernet"
    readonly property bool working: manager.busy || manager.applying || details.loading === true

    // What the person is typing (the fields below send it on Enter).
    property string ipMode: "auto"
    property string dnsMode: "automatic"
    property string draftAddress: ""
    property string draftMask: "255.255.255.0"
    property string draftRouter: ""
    property string draftDns: ""
    property string draftSearch: ""
    property string draftMtu: ""

    // Why the typed values cannot be used yet, or "".
    readonly property string ipProblem: root.ipMode === "manual"
        ? NetworkSettings.ipv4Problem(root.draftAddress, root.draftMask, root.draftRouter) : ""
    readonly property var dnsParsed: NetworkSettings.parseDnsServers(root.draftDns)
    readonly property var searchParsed: NetworkSettings.parseDomains(root.draftSearch)
    readonly property var mtuParsed: NetworkSettings.parseMtu(root.draftMtu)

    // The stored values the fields were last filled from, and whose.
    property var loadedValues: null
    property string loadedUuid: ""

    // Takes the stored values as the starting point of the fields. When the
    // same connection is read again (after any change, or when it connects),
    // only a field whose stored value changed is refilled, so what the person
    // is still typing elsewhere stays.
    function loadDrafts() {
        if (!root.ready)
            return

        const p = root.profile
        const next = {
            ipMode: p.ipv4Method === "manual" ? "manual" : "auto",
            dnsMode: NetworkSettings.dnsChoice(p),
            draftAddress: p.ipv4Address,
            draftMask: NetworkSettings.maskText(p.ipv4Prefix) || "255.255.255.0",
            draftRouter: p.ipv4Gateway,
            draftDns: p.dns4.concat(p.dns6).join(", "),
            draftSearch: p.dnsSearch.join(", "),
            draftMtu: p.mtu > 0 ? String(p.mtu) : ""
        }
        const same = root.loadedUuid === root.details.uuid && root.loadedValues !== null

        for (const key in next) {
            if (!same || root.loadedValues[key] !== next[key])
                root[key] = next[key]
        }

        // A DNS choice other than Custom is applied at once, so it always
        // shows what is stored (also after a change that failed).
        if (root.dnsMode !== "custom")
            root.dnsMode = next.dnsMode

        root.loadedValues = next
        root.loadedUuid = root.details.uuid
    }

    // Moves the typing cursor out of a field, so what was typed there is
    // taken before a button reads it.
    function takeTyping() {
        root.forceActiveFocus()
    }

    onReadyChanged: root.loadDrafts()
    onProfileChanged: root.loadDrafts()
    Component.onCompleted: root.loadDrafts()

    function addressText() {
        return root.live !== null && root.live.address !== ""
            ? root.live.address + "/" + root.live.prefix : ""
    }

    function channelText() {
        const ap = root.accessPoint

        if (ap === null || ap.channel === 0)
            return ""

        return String(ap.channel) + (ap.band !== "" ? " (" + ap.band + ")" : "")
    }

    function applyAddress() {
        root.takeTyping()

        if (root.ipMode === "auto") {
            root.manager.applyChanges({ ipv4: { method: "auto" } })
            return
        }

        if (root.ipProblem !== "")
            return

        root.manager.applyChanges({ ipv4: {
            method: "manual",
            address: root.draftAddress.trim(),
            prefix: NetworkSettings.prefixFrom(root.draftMask),
            gateway: root.draftRouter.trim()
        } })
    }

    function chooseDns(choice) {
        root.dnsMode = choice

        if (choice === "custom")
            return

        const servers = choice === "automatic" ? [] : NetworkSettings.DNS_PRESETS[choice].servers

        root.manager.applyChanges({ dns: { v4: servers, v6: [] } })
    }

    function applyCustomDns() {
        root.takeTyping()

        if (!root.dnsParsed.ok || (root.dnsParsed.v4.length === 0 && root.dnsParsed.v6.length === 0))
            return

        root.manager.applyChanges({ dns: { v4: root.dnsParsed.v4, v6: root.dnsParsed.v6 } })
    }

    Text {
        visible: root.details.loading === true && !root.ready

        width: parent.width
        textFormat: Text.PlainText
        text: "Reading the details..."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
    }

    SettingsHint {
        settings: root.settings
        visible: root.details.loading !== true && !root.ready
        text: root.manager.available
            ? "The details of this connection could not be read."
            : "Details need NetworkManager's nmcli program. Install NetworkManager and make sure it is running."
    }

    // ---- what it uses now --------------------------------------------------

    Column {
        width: parent.width
        visible: root.ready && root.addressable

        SettingsHint {
            settings: root.settings
            visible: root.live === null
            topPadding: 6
            bottomPadding: 6
            text: "Not connected. Connect to see the address and the router."
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.live !== null && root.addressText() !== ""

            label: "IP address"
            value: root.addressText()
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.live !== null && root.live.prefix > 0

            label: "Subnet mask"
            value: root.live !== null ? NetworkSettings.maskText(root.live.prefix) : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.live !== null && root.live.gateway !== ""

            label: "Router"
            value: root.live !== null ? root.live.gateway : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.live !== null && root.live.dns.length > 0

            label: "DNS servers in use"
            value: root.live !== null ? root.live.dns.join(", ") : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.live !== null && root.live.hardwareAddress !== ""

            label: "Hardware address"
            value: root.live !== null ? root.live.hardwareAddress : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.isWifi && root.channelText() !== ""

            label: "Channel"
            value: root.channelText()
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.isWifi && root.accessPoint !== null && root.accessPoint.rate !== ""

            label: "Speed"
            value: root.accessPoint !== null ? root.accessPoint.rate : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.isWifi && root.accessPoint !== null && root.accessPoint.security !== ""

            label: "Security"
            value: root.accessPoint !== null ? root.accessPoint.security : ""
        }
    }

    // ---- joining and privacy -----------------------------------------------

    SettingsToggle {
        settings: root.settings
        visible: root.ready
        enabled: !root.working
        opacity: enabled ? 1 : 0.6

        title: "Connect automatically"
        description: "Join this connection by itself when it is available."

        value: root.ready && root.profile.autoconnect

        onValueEdited: nextValue => root.manager.applyChanges({ autoconnect: nextValue })
    }

    SettingsChoice {
        settings: root.settings
        visible: root.ready && root.addressable
        enabled: !root.working
        opacity: enabled ? 1 : 0.6

        title: "Priority"

        options: [
            { value: "high", label: "Preferred" },
            { value: "normal", label: "Normal" },
            { value: "low", label: "Last" }
        ]

        value: root.ready ? NetworkSettings.priorityChoice(root.profile.priority) : "normal"

        onValueEdited: nextValue =>
            root.manager.applyChanges({ priority: NetworkSettings.priorityValue(nextValue) })
    }

    SettingsToggle {
        settings: root.settings
        visible: root.ready && root.addressable
        enabled: !root.working
        opacity: enabled ? 1 : 0.6

        title: "Low data mode"
        description: "Tells apps this connection has a data limit, so they download less."

        value: root.ready && root.profile.metered === "yes"

        onValueEdited: nextValue =>
            root.manager.applyChanges({ metered: nextValue ? "yes" : "no" })
    }

    SettingsChoice {
        settings: root.settings
        visible: root.ready && root.isWifi
        enabled: !root.working
        opacity: enabled ? 1 : 0.6

        title: "Private Wi-Fi address"

        options: [
            { value: "default", label: "System default" },
            { value: "random", label: "Random" },
            { value: "stable", label: "Fixed" },
            { value: "permanent", label: "Off" }
        ]

        value: root.ready && ["random", "stable", "permanent"].indexOf(root.profile.macMode) >= 0
            ? root.profile.macMode : "default"

        onValueEdited: nextValue => root.manager.applyChanges({ macMode: nextValue })
    }

    SettingsHint {
        settings: root.settings
        size: 10
        visible: root.ready && root.isWifi
        text: "A private address stops networks from following this computer by its hardware address. Random uses a new one each time, Fixed keeps one per network, Off uses the real one. The connection restarts when you change it."
    }

    // ---- IP address ---------------------------------------------------------

    SettingsChoice {
        settings: root.settings
        visible: root.ready && root.addressable && ["auto", "manual"].indexOf(root.profile.ipv4Method) >= 0
        enabled: !root.working
        opacity: enabled ? 1 : 0.6

        title: "Configure IPv4"

        options: [
            { value: "auto", label: "Automatic" },
            { value: "manual", label: "Manual" }
        ]

        value: root.ipMode

        onValueEdited: nextValue => root.ipMode = nextValue
    }

    SettingsHint {
        settings: root.settings
        size: 10
        visible: root.ready && root.addressable && ["auto", "manual"].indexOf(root.profile.ipv4Method) < 0
        text: "This connection shares or limits its IPv4 address in a way this page does not change."
    }

    Column {
        width: parent.width
        spacing: 8
        visible: root.ready && root.addressable && root.ipMode === "manual"

        SettingsTextField {
            settings: root.settings

            title: "Manual address"
            placeholder: "192.168.1.50"
            maximumLength: 15

            value: root.draftAddress

            onTextTyped: text => root.draftAddress = text
            onValueEdited: nextValue => root.draftAddress = nextValue
        }

        SettingsTextField {
            settings: root.settings

            title: "Manual subnet mask"
            placeholder: "255.255.255.0"
            maximumLength: 15

            value: root.draftMask

            onTextTyped: text => root.draftMask = text
            onValueEdited: nextValue => root.draftMask = nextValue
        }

        SettingsTextField {
            settings: root.settings

            title: "Manual router"
            placeholder: "192.168.1.1"
            maximumLength: 15

            value: root.draftRouter

            onTextTyped: text => root.draftRouter = text
            onValueEdited: nextValue => root.draftRouter = nextValue
        }

        SettingsHint {
            settings: root.settings
            size: 10
            visible: root.ipProblem !== ""
            text: root.ipProblem
            color: root.settings.popupColors.common.error
        }
    }

    Row {
        spacing: 6
        visible: root.ready && root.addressable && ["auto", "manual"].indexOf(root.profile.ipv4Method) >= 0

        SettingsButton {
            settings: root.settings

            label: "Apply address"
            prominent: true
            enabled: !root.working && root.ipProblem === ""

            onClicked: root.applyAddress()
        }

        SettingsButton {
            settings: root.settings

            label: "Back to automatic"
            enabled: !root.working

            onClicked: {
                root.takeTyping()
                root.manager.backToAutomatic()
            }
        }
    }

    // ---- DNS ----------------------------------------------------------------

    SettingsChoice {
        settings: root.settings
        visible: root.ready && root.addressable
        enabled: !root.working
        opacity: enabled ? 1 : 0.6

        title: "DNS servers"

        options: {
            const list = [{ value: "automatic", label: "Automatic" }]

            NetworkSettings.dnsPresetIds().forEach(id =>
                list.push({ value: id, label: NetworkSettings.dnsPresetLabel(id) }))

            list.push({ value: "custom", label: "Custom" })

            return list
        }

        value: root.dnsMode

        onValueEdited: nextValue => root.chooseDns(nextValue)
    }

    Column {
        width: parent.width
        spacing: 8
        visible: root.ready && root.addressable && root.dnsMode === "custom"

        SettingsTextField {
            settings: root.settings

            title: "DNS addresses"
            description: "Separate several with commas. IPv4 and IPv6 both work."
            placeholder: "1.1.1.1, 9.9.9.9"
            maximumLength: 200

            value: root.draftDns

            onTextTyped: text => root.draftDns = text
            onValueEdited: nextValue => root.draftDns = nextValue
        }

        SettingsHint {
            settings: root.settings
            size: 10
            visible: !root.dnsParsed.ok
            text: root.dnsParsed.problem
            color: root.settings.popupColors.common.error
        }

        SettingsButton {
            settings: root.settings

            label: "Apply DNS"
            prominent: true
            enabled: !root.working && root.dnsParsed.ok
                && (root.dnsParsed.v4.length + root.dnsParsed.v6.length) > 0

            onClicked: root.applyCustomDns()
        }
    }

    SettingsTextField {
        settings: root.settings
        visible: root.ready && root.addressable

        title: "Search domains"
        description: "Names that are tried after a short host name, for example home.lan. Used the next time the connection starts."
        placeholder: "home.lan"
        maximumLength: 200

        value: root.draftSearch

        onValueEdited: nextValue => {
            root.draftSearch = nextValue

            const parsed = NetworkSettings.parseDomains(nextValue)

            if (parsed.ok)
                root.manager.applyChanges({ dnsSearch: parsed.domains })
        }
    }

    SettingsHint {
        settings: root.settings
        size: 10
        visible: root.ready && root.addressable && !root.searchParsed.ok
        text: root.searchParsed.problem
        color: root.settings.popupColors.common.error
    }

    SettingsTextField {
        settings: root.settings
        visible: root.ready && root.addressable

        title: "MTU"
        description: "The biggest packet this connection sends. Leave empty for automatic."
        placeholder: "Automatic"
        maximumLength: 4

        value: root.draftMtu

        onValueEdited: nextValue => {
            root.draftMtu = nextValue

            const parsed = NetworkSettings.parseMtu(nextValue)

            if (parsed.ok)
                root.manager.applyChanges({ mtu: parsed.mtu })
        }
    }

    SettingsHint {
        settings: root.settings
        size: 10
        visible: root.ready && root.addressable && !root.mtuParsed.ok
        text: root.mtuParsed.problem
        color: root.settings.popupColors.common.error
    }

    // ---- saved password -------------------------------------------------------

    Column {
        width: parent.width
        spacing: 8
        visible: root.ready && root.isWifi

        SettingsInfoRow {
            settings: root.settings
            visible: root.manager.passwordUuid === root.details.uuid && root.manager.savedPassword !== ""

            label: "Saved password"
            value: root.manager.passwordUuid === root.details.uuid ? root.manager.savedPassword : ""
        }

        Row {
            spacing: 6

            SettingsButton {
                settings: root.settings
                visible: root.manager.passwordUuid !== root.details.uuid

                label: "Show password"
                enabled: !root.working

                onClicked: root.manager.showPassword(root.details.uuid)
            }

            SettingsButton {
                settings: root.settings
                visible: root.manager.passwordUuid === root.details.uuid

                label: "Copy password"

                onClicked: root.manager.copyPassword()
            }

            SettingsButton {
                settings: root.settings
                visible: root.manager.passwordUuid === root.details.uuid

                label: "Hide"

                onClicked: root.manager.hidePassword()
            }
        }
    }

    // ---- result -----------------------------------------------------------------

    Text {
        visible: root.working

        width: parent.width
        textFormat: Text.PlainText
        text: "Working..."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }

    SettingsHint {
        settings: root.settings
        visible: !root.working && root.manager.status !== ""
        text: root.manager.status
        color: root.manager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent
    }
}
