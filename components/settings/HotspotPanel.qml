import QtQuick
import "../data/NetworkSettings.js" as NetworkSettings

// Share this computer's connection by Wi-Fi. NetworkManager makes the
// password; it is shown on request and can be copied.
Column {
    id: root

    required property var settings
    required property var manager

    // The Wi-Fi adapter that carries the hotspot.
    property string device: ""

    width: parent ? parent.width : 400
    spacing: 10

    // Even air above and below inside its card, as in every settings row
    // (a text field at the top brings its own).
    topPadding: 8
    bottomPadding: 8

    property string hotspotName: "DynoShell"

    readonly property bool active: root.manager.hotspotActive
    readonly property bool passwordShown: root.manager.hotspotUuid !== "" && root.manager.passwordUuid === root.manager.hotspotUuid
    readonly property string nameProblem: NetworkSettings.ssidProblem(root.hotspotName.trim())

    SettingsHint {
        settings: root.settings
        size: 10
        text: root.active
            ? "The hotspot is on. Other devices can join it with the name and password."
            : "Starting a hotspot uses the Wi-Fi adapter, so this computer leaves its current Wi-Fi network unless it has a second adapter. Share an Ethernet connection to give the devices internet."
    }

    SettingsTextField {
        settings: root.settings
        visible: !root.active

        title: "Hotspot name"
        placeholder: "DynoShell"
        maximumLength: 32

        value: root.hotspotName

        onTextTyped: text => root.hotspotName = text
        onValueEdited: nextValue => root.hotspotName = nextValue
    }

    SettingsHint {
        settings: root.settings
        size: 10
        visible: !root.active && root.nameProblem !== ""
        text: root.nameProblem
        color: root.settings.popupColors.common.error
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.active && root.passwordShown

        label: "Hotspot password"
        value: root.passwordShown ? root.manager.savedPassword : ""
    }

    Row {
        spacing: 6

        SettingsButton {
            settings: root.settings
            visible: !root.active

            label: root.manager.applying ? "Starting..." : "Start hotspot"
            prominent: true
            enabled: !root.manager.applying && root.device !== "" && root.nameProblem === ""

            onClicked: {
                root.forceActiveFocus()
                root.manager.startHotspot(root.hotspotName.trim(), root.device)
            }
        }

        SettingsButton {
            settings: root.settings
            visible: root.active

            label: "Stop hotspot"
            danger: true
            enabled: !root.manager.busy

            onClicked: {
                root.manager.hidePassword()
                root.manager.stopHotspot()
            }
        }

        SettingsButton {
            settings: root.settings
            visible: root.active && !root.passwordShown

            label: "Show password"

            onClicked: root.manager.showPassword(root.manager.hotspotUuid)
        }

        SettingsButton {
            settings: root.settings
            visible: root.active && root.passwordShown

            label: "Copy password"

            onClicked: root.manager.copyPassword()
        }

        SettingsButton {
            settings: root.settings
            visible: root.active && root.passwordShown

            label: "Hide"

            onClicked: root.manager.hidePassword()
        }
    }

    SettingsHint {
        settings: root.settings
        size: 10
        visible: root.device === "" && !root.active
        text: "No Wi-Fi adapter was found."
    }
}
