import QtQuick
import ".."

// Settings > Backup & Reset: reset, export / import and profiles.
Column {
    id: root

    required property var settings
    required property var configManager
    required property string configDirectory

    signal importRequested()

    width: parent ? parent.width : 400
    spacing: 14

    // Reset asks once more before it changes anything.
    property bool confirmingReset: false

    readonly property bool replaces: root.configManager.profileNames.indexOf(profileName.typedText.trim()) >= 0

    // What was done is said once; a problem stays.
    Component.onDestruction: {
        if (!root.configManager.statusIsError)
            root.configManager.report("", false)
    }

    function saveProfile() {
        const name = profileName.typedText.trim()

        if (name === "")
            return

        if (root.configManager.saveProfile(name))
            profileName.clear()
    }

    PageStage {
        settings: root.settings
        mode: "backup"
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        text: "Settings are stored in " + root.configDirectory + "/settings.json and saved automatically."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
        wrapMode: Text.WordWrap
    }

    // Result of the last action.
    SettingsHint {
        settings: root.settings
        visible: root.configManager.status.length > 0
        text: root.configManager.status
        color:
            root.configManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent
    }

    // =================================
    // PROFILES
    // =================================

    Text {
        textFormat: Text.PlainText
        text: "Profiles"

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(12)
        font.weight: Font.Medium
    }

    SettingsHint {
        settings: root.settings
        size: 10
        text: "A profile stores how DynoShell looks and moves: appearance, wallpaper, layout, motion, sounds and popup sizes. Your place, clocks, alarms, shortcuts, screens, quiet hours, night light, lock and battery settings stay as they are."
    }

    Repeater {
        model: root.configManager.profileNames

        delegate: Rectangle {
            id: profileRow

            required property string modelData

            // Delete asks once more, in the same row.
            property bool confirmingDelete: false

            width: root.width
            height: 44
            radius: 12

            color: root.settings.popupColors.common.surfaceContainerHigh

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: applyButton.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                text: profileRow.confirmingDelete ? "Delete \"" + profileRow.modelData + "\"?" : profileRow.modelData

                color:
                    profileRow.confirmingDelete
                    ? root.settings.popupColors.common.error
                    : root.settings.popupColors.common.text

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: root.settings.normalFontWeight

                elide: Text.ElideRight
            }

            SettingsButton {
                id: applyButton

                anchors.right: deleteButton.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: profileRow.confirmingDelete ? "Keep" : "Apply"
                prominent: !profileRow.confirmingDelete

                onClicked: {
                    if (profileRow.confirmingDelete)
                        profileRow.confirmingDelete = false
                    else
                        root.configManager.applyProfile(profileRow.modelData)
                }
            }

            SettingsButton {
                id: deleteButton

                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: profileRow.confirmingDelete ? "Delete profile" : "Delete"
                danger: true

                onClicked: {
                    if (!profileRow.confirmingDelete) {
                        profileRow.confirmingDelete = true
                        return
                    }

                    profileRow.confirmingDelete = false
                    root.configManager.deleteProfile(profileRow.modelData)
                }
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        visible: root.configManager.profileNames.length === 0

        text: "No profiles yet."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }

    SettingsTextField {
        id: profileName

        settings: root.settings

        title: "Save current settings as"
        icon: "backup"
        description: root.replaces ? "There is a profile with this name. Saving replaces it." : ""
        placeholder: "Profile name, e.g. Work"
        maximumLength: 32

        value: ""
        draft: true

        // Saved with the button below; Enter saves as well.
        onAccepted: root.saveProfile()
    }

    SettingsButton {
        settings: root.settings

        label: root.replaces ? "Replace profile" : "Save profile"
        icon: "backup"
        prominent: true
        enabled: profileName.typedText.trim() !== ""

        onClicked: root.saveProfile()
    }

    // =================================
    // EXPORT / IMPORT / RESET
    // =================================

    Text {
        textFormat: Text.PlainText
        text: "Backup"

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(12)
        font.weight: Font.Medium
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        text: "Export writes " + root.configDirectory + "/export.json (settings only; saved profiles stay on this machine). To import, place a file named import.json in the same folder."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
        wrapMode: Text.WordWrap
    }

    Flow {
        width: parent.width
        spacing: 8

        SettingsButton {
            settings: root.settings
            label: "Export"
            icon: "export"

            // The shell reports the result once the file is written.
            onClicked: root.configManager.exportNow()
        }

        SettingsButton {
            settings: root.settings
            label: "Import"
            icon: "import"

            onClicked: root.importRequested()
        }

        SettingsButton {
            settings: root.settings
            label: "Reset to defaults"
            icon: "reset"
            danger: true
            visible: !root.confirmingReset

            onClicked: root.confirmingReset = true
        }
    }

    // Shown after "Reset to defaults": nothing changes until it is confirmed.
    Column {
        width: parent.width
        spacing: 8
        visible: root.confirmingReset

        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.WordWrap

            text: "Reset every setting to its default? Your shortcuts, screens, startup apps, environment, app rules, window styles, curves, world clocks and wallpaper choice go too. Saved profiles and alarms are kept. Export first if you may want the current settings back."

            color: root.settings.popupColors.common.error

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
        }

        Row {
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Reset everything"
                icon: "reset"
                danger: true

                onClicked: {
                    root.confirmingReset = false
                    root.configManager.resetToDefaults()
                }
            }

            SettingsButton {
                settings: root.settings
                label: "Cancel"

                onClicked: root.confirmingReset = false
            }
        }
    }
}
