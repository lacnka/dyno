import QtQuick
import "../data/ConnectivityModel.js" as Model

// One Wi-Fi network in the Wi-Fi page: its name, signal, state and the
// buttons that fit that state. A new secured network opens a password box
// right under it; forgetting a saved network asks first, in the same row.
SettingsListRow {
    id: row

    required property var network
    required property var manager

    // Set by the page: only one row has its password box open at a time.
    property bool expanded: false

    // NetworkDetailsManager, or null: a saved network then has a Details button.
    property var detailsManager: null
    property bool showingDetails: false

    signal expandRequested()
    signal collapseRequested()

    readonly property string kind: manager.wifiSecurity(network)
    readonly property bool known: network !== null && network.known === true
    readonly property int percent: network !== null ? Model.signalPercent(network.signalStrength) : 0
    readonly property string rowState: Model.wifiState(manager.networkState(network), known)
    readonly property bool needsSetup: Model.needsExternalSetup(kind, known)

    property string failure: ""
    property bool submitting: false
    property bool confirmingForget: false

    // The saved password was refused (it was changed at the router): the box is
    // offered for a saved network too (R75).
    property bool passwordRefused: false
    readonly property bool wantsPassword: Model.needsPassword(kind, known && !passwordRefused)

    readonly property var actionLabels: ({
        connect: "Connect",
        disconnect: "Disconnect",
        cancel: "Cancel",
        forget: "Forget"
    })

    title: network !== null ? String(network.name || "") : ""
    bars: Model.signalBars(percent)

    subtitle: confirmingForget
        ? "Forget this network? Its saved password is removed."
        : Model.wifiStatusText(rowState, kind, percent, failure)

    actions: confirmingForget
        ? [
            { id: "forgetYes", label: "Forget network", danger: true },
            { id: "forgetNo", label: "Keep" }
          ]
        : Model.wifiActions(rowState, kind, known).map(id => ({
            id: id,
            label: actionLabels[id],
            danger: id === "forget",
            prominent: id === "connect" && !known
          })).concat(known && detailsManager !== null
            ? [{ id: "details", label: showingDetails ? "Hide details" : "Details" }]
            : [])

    onActionTriggered: actionId => {
        if (actionId === "connect") {
            failure = ""

            if (wantsPassword)
                expandRequested()
            else
                manager.connectWifi(network, "")
        } else if (actionId === "disconnect" || actionId === "cancel") {
            submitting = false
            manager.disconnectWifi(network)
        } else if (actionId === "forget") {
            confirmingForget = true
        } else if (actionId === "forgetYes") {
            confirmingForget = false
            manager.removeSavedWifiNetwork(network)
        } else if (actionId === "forgetNo") {
            confirmingForget = false
        } else if (actionId === "details") {
            toggleDetails()
        }
    }

    function toggleDetails() {
        if (showingDetails) {
            showingDetails = false
            detailsManager.closeDetails()
            collapseRequested()
            return
        }

        showingDetails = true
        expandRequested()

        const uuid = detailsManager.uuidFor("wifi", title, "")

        if (uuid !== "") {
            detailsManager.openDetails(uuid)
            return
        }

        // The saved connections were not read yet.
        detailsManager.refresh(() => {
            if (showingDetails)
                detailsManager.openDetails(detailsManager.uuidFor("wifi", title, ""))
        })
    }

    function submitPassword() {
        const problem = Model.passwordProblem(kind, passwordBox.text)

        if (problem !== "") {
            passwordBox.problem = problem
            return
        }

        passwordBox.problem = ""
        failure = ""
        submitting = true
        manager.connectWifi(network, passwordBox.text)
    }

    function closePasswordBox() {
        submitting = false
        passwordBox.clear()
        passwordBox.problem = ""
        collapseRequested()
    }

    // A row that goes away (its network left the list) closes its details,
    // so no connection, and no shown password, stays open in the manager.
    Component.onDestruction: {
        if (showingDetails && detailsManager !== null)
            detailsManager.closeDetails()
    }

    onExpandedChanged: {
        if (!expanded) {
            if (showingDetails && detailsManager !== null)
                detailsManager.closeDetails()

            showingDetails = false
            submitting = false
            passwordBox.clear()
            passwordBox.problem = ""
        }
    }

    // A connected network closes its own password box.
    onRowStateChanged: {
        if (rowState === "connected") {
            failure = ""
            passwordRefused = false

            // The details stay open: changing the address restarts the connection.
            if (expanded && !showingDetails)
                closePasswordBox()
        }

        // Open details follow the connection: the address, router and
        // adapter appear once it is connected and go when it is not. While a
        // change of the details is applied, the manager reads them again itself.
        if (showingDetails && detailsManager !== null && !detailsManager.applying
            && (rowState === "connected" || rowState === "saved"))
            detailsManager.reloadDetails()
    }

    Connections {
        target: row.network
        ignoreUnknownSignals: true

        function onConnectionFailed(reason) {
            const reasonKind = row.manager.failureKind(reason)

            row.failure = Model.failureText(reasonKind)

            if (row.submitting && reasonKind === "needs-password")
                passwordBox.problem = "The password was not accepted. Check it and try again."

            row.submitting = false

            if (reasonKind !== "needs-password")
                return

            row.passwordRefused = true

            if (!row.expanded && row.wantsPassword)
                row.expandRequested()
        }
    }

    // Enterprise networks need a one-time setup outside Settings.
    Text {
        width: parent.width
        visible: row.needsSetup

        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "This is an enterprise network (it needs a user name or a certificate). Save it once with nmtui or nm-connection-editor. After that it appears here as saved and connects like the others."

        color: row.settings.popupColors.common.secondaryText
        font.family: row.settings.fontFamily
        font.pixelSize: row.settings.textSize(10)
        font.weight: row.settings.normalFontWeight
    }

    Column {
        width: parent.width
        spacing: 8
        visible: row.expanded && row.wantsPassword && !row.showingDetails

        SettingsPasswordInput {
            id: passwordBox

            settings: row.settings
            placeholder: "Password for " + row.title

            onSubmitted: row.submitPassword()
        }

        Row {
            spacing: 6

            SettingsButton {
                settings: row.settings

                label: row.submitting ? "Connecting..." : "Join network"
                prominent: true
                enabled: !row.submitting

                onClicked: row.submitPassword()
            }

            SettingsButton {
                settings: row.settings

                label: "Cancel"

                onClicked: row.closePasswordBox()
            }
        }
    }

    Loader {
        width: parent.width
        active: row.showingDetails && row.expanded && row.detailsManager !== null
        // A Loader keeps its last height when switched off; hidden, the
        // column leaves no gap where it was.
        visible: active

        sourceComponent: ConnectionDetails {
            settings: row.settings
            manager: row.detailsManager
        }
    }
}
