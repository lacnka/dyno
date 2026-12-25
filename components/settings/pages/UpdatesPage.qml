import QtQuick
import ".."
import "../../data/UpdateModel.js" as UpdateModel

// Settings > Updates (R54): the version you have, the one on offer and what
// is new in it, one button to install it, and a way back. Nothing installs
// without a click.
Column {
    id: root

    required property var settings
    required property var preferences
    property var updateManager: null

    width: parent ? parent.width : 400
    spacing: 18

    readonly property var status: root.updateManager ? root.updateManager.status : UpdateModel.emptyStatus()
    readonly property string busy: root.updateManager ? root.updateManager.busy : ""
    readonly property var available: root.status.available
    readonly property var notes: root.available ? UpdateModel.noteLines(root.available.notes) : []
    // Refreshed when the page opens so "Checked … ago" is current.
    property real nowMs: Date.now()

    Component.onCompleted: {
        root.nowMs = Date.now()
        if (root.updateManager && root.busy === "")
            root.updateManager.refresh()
    }

    PageStage {
        settings: root.settings
        mode: "updates"
        label: root.status.current.version !== "" ? root.status.current.version : "Installed"
        nextLabel: root.available && root.status.ready ? root.available.version : ""
    }

    // The state in one line, and the buttons that act on it.
    Text {
        objectName: "updateHeadline"
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.updateManager ? root.updateManager.headline : "The updater is not running."
        color: root.settings.popupColors.common.text
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(14)
        font.weight: root.settings.mediumFontWeight
    }

    SettingsBanner {
        settings: root.settings
        visible: root.status.problem !== "" || (root.updateManager !== null && root.updateManager.error !== "")
        tone: "error"
        icon: "warning"
        heading: "The last update step did not work"
        detail: root.status.problem !== "" ? root.status.problem : (root.updateManager ? root.updateManager.error : "")
    }

    SettingsBanner {
        settings: root.settings
        visible: root.updateManager !== null && root.updateManager.restartWaiting
        tone: "warning"
        icon: "timer"
        heading: "Waiting to restart"
        detail: root.updateManager ? root.updateManager.restartBlock : ""
        actionLabel: "Cancel"
        onActionClicked: root.updateManager.cancelWaiting()
    }

    Row {
        spacing: 8

        SettingsButton {
            objectName: "updateNow"
            settings: root.settings
            visible: root.available !== null && root.status.ready
            prominent: true
            icon: "reset"
            label: "Update now"
            enabled: root.busy === ""
            onClicked: root.updateManager.installNow("now")
        }

        SettingsButton {
            objectName: "updateAtLogin"
            settings: root.settings
            visible: root.available !== null && root.status.ready && !root.status.installAtLogin
            label: "At next login"
            enabled: root.busy === ""
            onClicked: root.updateManager.installNow("login")
        }

        SettingsButton {
            objectName: "notAtLogin"
            settings: root.settings
            visible: root.status.installAtLogin
            label: "Not at next login"
            enabled: root.busy === ""
            onClicked: root.updateManager.cancelAtLogin()
        }

        SettingsButton {
            objectName: "checkNow"
            settings: root.settings
            icon: "search"
            label: root.busy === "check" ? "Checking…" : "Check now"
            enabled: root.updateManager !== null && root.busy === ""
            onClicked: {
                root.nowMs = Date.now()
                root.updateManager.checkNow()
            }
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "This computer"
        icon: "about"
    }

    SettingsInfoRow {
        settings: root.settings
        icon: "about"
        label: "Installed version"
        value: UpdateModel.versionLabel(root.status.current.version, root.status.current.commit)
    }

    SettingsInfoRow {
        settings: root.settings
        icon: "clock"
        label: "Last checked"
        value: UpdateModel.timeAgo(root.status.checkedAt, root.nowMs)
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.status.selfTest !== "" && root.available !== null
        icon: "shield"
        label: "Self-test of the new version"
        value: root.status.selfTest
    }

    SettingsSection {
        settings: root.settings
        visible: root.notes.length > 0
        heading: "What's new in " + (root.available ? root.available.version : "")
        icon: "compose"
    }

    Column {
        objectName: "whatsNew"
        visible: root.notes.length > 0
        width: parent.width
        spacing: 4

        Repeater {
            model: root.notes

            delegate: Text {
                required property string modelData
                width: root.width
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                text: "•  " + modelData
                color: root.settings.popupColors.common.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(11)
                font.weight: root.settings.normalFontWeight
            }
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "How to update"
        icon: "layers"
    }

    SettingsChoice {
        settings: root.settings
        title: "Update channel"
        icon: "layers"
        description: root.preferences.updateChannel === "main"
            ? "Every change as soon as it is on GitHub. Newer, and sometimes rough."
            : "Finished releases only, each checked against its published SHA-256."
        options: [
            { value: "stable", label: "Stable releases" },
            { value: "main", label: "Follow main" }
        ]
        value: UpdateModel.validChannel(root.preferences.updateChannel)
        onValueEdited: nextValue => root.preferences.updateChannel = nextValue
    }

    SettingsToggle {
        settings: root.settings
        title: "Check once a day"
        icon: "clock"
        description: "A few seconds after you log in, and not on a metered connection. Nothing is installed without you."
        value: root.preferences.updateAutoCheck
        onValueEdited: nextValue => root.preferences.updateAutoCheck = nextValue
    }

    SettingsSection {
        settings: root.settings
        visible: root.status.history.length > 0
        heading: "Earlier versions"
        icon: "backup"
    }

    Repeater {
        model: root.status.history

        delegate: SettingsListRow {
            required property var modelData
            required property int index
            settings: root.settings
            title: UpdateModel.versionLabel(modelData.version, modelData.commit)
            subtitle: "Used until " + UpdateModel.timeAgo(modelData.leftAt, root.nowMs)
                + (modelData.reason === "did not start" ? " (the newer one did not start)" : "")
            actions: root.busy === "" ? [{ id: "back", label: "Go back" }] : []
            onActionTriggered: actionId => root.updateManager.goBack(index + 1)
        }
    }

    Text {
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "Updates come only from github.com/falaaaaaaafel/dynoshell. Your settings are backed up before each one, "
            + "and if the new version does not start within 30 seconds the one before comes back by itself. "
            + "In a terminal: dynoshell-update, dynoshell-update --status, dynoshell-update --rollback."
        color: root.settings.popupColors.common.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }
}
