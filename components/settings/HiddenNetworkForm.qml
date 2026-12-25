import QtQuick
import "../data/NetworkSettings.js" as NetworkSettings

// Join a Wi-Fi network that does not announce its name: its name, whether it
// has a password, and the password. The password is only ever given to
// NetworkManager through standard input (see NetworkDetailsManager).
Column {
    id: root

    required property var settings
    required property var manager

    // The Wi-Fi adapter to use ("" = any).
    property string device: ""

    width: parent ? parent.width : 400
    spacing: 10

    // Even air above and below inside its card, as in every settings row
    // (a text field at the top brings its own).
    topPadding: 0
    bottomPadding: 8

    property string networkName: ""
    property string security: "wpa"
    property bool submitted: false

    readonly property string nameProblem: root.networkName.trim() === "" ? "" : NetworkSettings.ssidProblem(root.networkName.trim())

    function join() {
        root.forceActiveFocus()

        if (root.manager.joinHidden(root.networkName.trim(), root.security === "wpa", root.security === "wpa" ? password.text : "", root.device))
            root.submitted = true
    }

    // A password is forgotten as soon as it was used successfully.
    Connections {
        target: root.manager

        function onApplyingChanged() {
            if (root.manager.applying || !root.submitted)
                return

            root.submitted = false

            if (!root.manager.statusIsError) {
                password.clear()
                root.networkName = ""
            }
        }
    }

    SettingsTextField {
        settings: root.settings

        title: "Network name"
        placeholder: "Name of the hidden network"
        maximumLength: 32

        value: root.networkName

        onTextTyped: text => root.networkName = text
        onValueEdited: nextValue => root.networkName = nextValue
    }

    SettingsHint {
        settings: root.settings
        size: 10
        visible: root.nameProblem !== ""
        text: root.nameProblem
        color: root.settings.popupColors.common.error
    }

    SettingsChoice {
        settings: root.settings

        title: "Security"

        options: [
            { value: "wpa", label: "Password" },
            { value: "open", label: "Open" }
        ]

        value: root.security

        onValueEdited: nextValue => root.security = nextValue
    }

    SettingsPasswordInput {
        id: password

        settings: root.settings
        visible: root.security === "wpa"

        placeholder: "Wi-Fi password"
        takesFocus: false

        onSubmitted: root.join()
    }

    SettingsButton {
        settings: root.settings

        label: root.manager.applying ? "Connecting..." : "Join hidden network"
        prominent: true
        enabled: !root.manager.applying && root.networkName.trim() !== "" && root.nameProblem === ""

        onClicked: root.join()
    }
}
