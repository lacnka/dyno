import QtQuick
import ".."
import "../../data/HyprlandSetup.js" as Setup
import "../../data/SystemShortcuts.js" as SystemShortcuts

// Settings > Hyprland (1.4.0): DynoShell as the Hyprland config and the way
// back, the apps that start with Hyprland, and environment variables.
// HyprlandConfigManager does the work.
Column {
    id: root

    required property var settings
    // HyprlandConfigManager, or null when the window runs without it.
    property var manager: null

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "config", label: "Config" }, { id: "startup", label: "Startup apps" }, { id: "environment", label: "Environment" }]
    property string currentTab: "config"

    readonly property var colors: root.settings.popupColors.common
    readonly property bool hasManager: root.manager !== null
    readonly property var status: root.hasManager ? root.manager.status : Setup.parseStatus("")
    readonly property string situation: root.hasManager ? root.manager.situation : ""
    readonly property bool ours: root.hasManager && root.manager.ours
    readonly property bool working: root.hasManager && (root.manager.busy || root.manager.asking)
    readonly property var record: root.hasManager ? root.manager.record : Setup.parseRecord("")
    readonly property string copied: Setup.copiedWords(root.record.copied)

    // "~/.config/hypr/hyprland.lua"
    function short(path) {
        const home = /^(.*)\/\.config\/|^(.*)\/\.local\//.exec(path)
        const base = home ? home[1] || home[2] || "" : ""
        return base !== "" && path.indexOf(base) === 0 ? "~" + path.slice(base.length) : path
    }

    onVisibleChanged: if (root.visible && root.hasManager && !root.working) root.manager.refresh()
    Component.onCompleted: if (root.hasManager && !root.working) root.manager.refresh()

    component Note: SettingsHint {
        readonly property bool boxedByItself: true

        settings: root.settings
        width: parent ? parent.width : 400
    }

    // The two lists count only while Hyprland loads them.
    component NotOurs: SettingsBanner {
        settings: root.settings
        visible: root.situation !== "" && !root.ours
        tone: "info"
        icon: "about"
        heading: "Not in use yet"
        detail: "Hyprland loads this list when DynoShell is your Hyprland config. Until then your own config decides."
        actionLabel: "Open Config"
        // Through the window, which goes to the top and remembers the tab.
        onActionClicked: {
            for (let p = root.parent; p; p = p.parent)
                if (typeof p.goTo === "function")
                    return p.goTo("hyprland", "", "config")
            root.currentTab = "config"
        }
    }

    // =================================
    // CONFIG
    // =================================

    SettingsTabPane {
        tab: "config"

        PageStage {
            settings: root.settings
            mode: "hyprland"
            on: root.ours
        }

        Note {
            visible: root.situation === ""
            text: root.hasManager && root.manager.ready ? "Looking at your Hyprland config…"
                : "Not available while your settings file cannot be read or saved. Settings > Backup & Reset says why."
        }

        SettingsBanner {
            objectName: "configCard"

            settings: root.settings
            visible: root.situation === "other" || root.situation === "none"
            tone: "info"
            icon: "system"
            heading: "Make DynoShell your Hyprland config"
            detail: root.situation === "none"
                ? "Hyprland then loads DynoShell's config: shortcuts, windows, screens and login apps are set here in Settings."
                : "Hyprland then loads DynoShell's config and no longer yours.\n\nCopied into Settings: your screens, the keyboard layout, environment variables and the list of login apps (switched off). Shortcuts, look and window rules start fresh.\n\nYour config is kept and can come back at any time. You also get 20 seconds to check that everything works."
            actionLabel: "Use DynoShell's config"
            busy: root.working
            onActionClicked: root.manager.takeOver()
        }

        SettingsBanner {
            objectName: "replacedCard"

            settings: root.settings
            visible: root.situation === "replaced"
            heading: "Another config took DynoShell's place"
            detail: root.short(root.status.main) + " is not DynoShell's any more, so what you set here is not loaded. Use DynoShell's again, and the other one is kept as a backup."
            actionLabel: "Use DynoShell's again"
            secondaryLabel: "Leave it"
            busy: root.working
            onActionClicked: root.manager.takeOver()
            onSecondaryClicked: root.manager.leaveOther()
        }

        SettingsBanner {
            objectName: "explicitCard"

            settings: root.settings
            visible: root.situation === "explicit"
            heading: "Hyprland was started with its own config file"
            detail: "It reads " + root.short(root.status.explicit) + " and nothing else, so DynoShell cannot take its place. Start Hyprland without --config (and without HYPRLAND_CONFIG) first."
        }

        SettingsBanner {
            objectName: "nextCard"

            settings: root.settings
            visible: root.situation === "next"
            tone: "info"
            icon: "reset"
            heading: "It starts after your next login"
            detail: "Hyprland runs your hyprland.conf now and cannot change that while it runs. Log out and in again, and DynoShell's config is loaded.\n\nIf something is wrong then, sign in to a text console (Ctrl+Alt+F3) and run:  sh \"" + root.status.script + "\" back"
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.situation === "own"
            icon: "check"
            label: "Hyprland loads"
            value: "DynoShell's config"
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.ours && root.copied !== ""
            icon: "import"
            label: "Copied"
            value: root.copied
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.ours
            icon: "backup"
            label: "From before"
            value: root.status.backup !== "" ? root.short(root.status.backup) : "There was no config"
        }

        Note {
            objectName: "unreadNote"

            visible: root.ours && root.record.unread.length > 0
            text: "Not copied, because it is worked out by code or not connected:\n" + root.record.unread.map(t => "•  " + t).join("\n")
        }

        Note {
            objectName: "configMessage"

            visible: root.hasManager && root.manager.message !== ""
            text: root.hasManager ? root.manager.message : ""
            color: root.hasManager && root.manager.messageIsError ? root.colors.error : root.colors.accent
        }

        Column {
            id: wayBack

            property bool sure: false

            readonly property bool boxedByItself: true

            visible: root.ours
            width: parent.width
            spacing: 8

            Note {
                visible: wayBack.sure
                text: root.status.backup !== ""
                    ? "Hyprland loads your config from before again. The shortcuts that came with DynoShell's config are switched off; the rest of your settings stays."
                    : "There was no config before, so Hyprland uses its own example config again."
            }

            Flow {
                width: parent.width
                spacing: 8

                SettingsButton {
                    objectName: "backButton"

                    settings: root.settings
                    label: wayBack.sure ? "Yes, go back" : "Go back to the config from before"
                    icon: wayBack.sure ? "" : "reset"
                    danger: wayBack.sure
                    enabled: !root.working

                    onClicked: {
                        if (wayBack.sure)
                            root.manager.goBack("")
                        wayBack.sure = !wayBack.sure
                    }
                }

                SettingsButton {
                    visible: wayBack.sure
                    settings: root.settings
                    label: "Cancel"
                    onClicked: wayBack.sure = false
                }
            }
        }

        SettingsSection {
            settings: root.settings
            visible: root.ours
            heading: "Your own lines"
            icon: "file"
            description: "For what Settings does not have. This file is loaded last, so it wins, and DynoShell never writes to it. Hyprland reads it as soon as you save."
        }

        SettingsListRow {
            objectName: "customRow"

            settings: root.settings
            visible: root.ours
            title: "custom.lua"
            subtitle: root.short(root.status.custom)
            actions: [{ id: "open", label: "Open" }]
            onActionTriggered: root.manager.openCustom()
        }
    }

    // =================================
    // STARTUP APPS
    // =================================

    SettingsTabPane {
        tab: "startup"

        SettingsTabIntro {
            settings: root.settings
            text: "What starts once when you log in. DynoShell itself always starts. A change counts from your next login."
        }

        NotOurs {}

        SettingsToggle {
            objectName: "adminToggle"

            settings: root.settings
            icon: "shield"
            title: "Administrator password window"
            description: root.status.admin !== "" ? "Apps can ask for the password with it (" + SystemShortcuts.programOf(root.status.admin) + ")."
                : root.status.known ? "None is installed. The package hyprpolkitagent has one." : ""
            enabled: root.hasManager
            value: root.hasManager && root.manager.adminWindow
            onValueEdited: next => root.manager.preferences.adminWindowEnabled = next
        }

        SettingsSection {
            settings: root.settings
            heading: "Apps"
            icon: "apps"
            description: root.record.copied && root.record.copied.apps > 0
                ? "Those from your config before are off, so an old bar or wallpaper does not get in DynoShell's way. Switch on what you need."
                : ""
        }

        Column {
            readonly property bool holdsSettingsRows: true

            visible: appRows.count > 0
            width: parent.width

            Repeater {
                id: appRows

                model: root.hasManager ? root.manager.startupApps : []

                Item {
                    id: appRow

                    required property var modelData
                    readonly property string title: appRow.modelData.name
                    readonly property alias toggle: appToggle
                    readonly property alias remove: appRemove

                    width: parent.width
                    height: appToggle.height

                    SettingsToggle {
                        id: appToggle

                        width: parent.width - 40
                        settings: root.settings
                        title: appRow.modelData.name
                        description: appRow.modelData.command + (appRow.modelData.terminal ? "  (in a terminal)" : "")
                        value: appRow.modelData.on
                        onValueEdited: next => root.manager.switchApp(appRow.modelData.command, next)
                    }

                    SettingsIconButton {
                        id: appRemove

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        settings: root.settings
                        icon: "trash"
                        label: "Remove"
                        danger: true
                        onClicked: root.manager.removeApp(appRow.modelData.command)
                    }
                }
            }
        }

        Note {
            visible: appRows.count === 0
            text: "No apps yet."
        }

        SettingsButton {
            objectName: "addStartupButton"

            visible: !picker.visible
            settings: root.settings
            label: "Add an app"
            icon: "apps"
            enabled: root.hasManager
            onClicked: picker.visible = true
        }

        AppPicker {
            id: picker

            objectName: "startupPicker"
            visible: false
            settings: root.settings
            onCancelled: picker.visible = false
            onPicked: app => {
                picker.visible = false
                root.manager.addApp({ name: app.name, command: app.command, terminal: app.terminal })
            }
        }
    }

    // =================================
    // ENVIRONMENT
    // =================================

    SettingsTabPane {
        tab: "environment"
        id: environmentPane

        // The name of the variable that is changed in the form, "" for a new one.
        property string editing: ""
        property string problem: ""

        function save() {
            const name = nameField.typedText.trim()
            environmentPane.problem = root.manager.setVariable(name, valueField.typedText, environmentPane.editing)

            if (environmentPane.problem === "")
                environmentPane.close()
        }

        function edit(entry) {
            environmentPane.editing = entry ? entry.name : ""
            environmentPane.problem = ""
            nameField.value = entry ? entry.name : ""
            valueField.value = entry ? entry.value : ""
            nameField.clear()
            valueField.clear()
            form.visible = true
        }

        function close() {
            form.visible = false
            environmentPane.editing = ""
            environmentPane.problem = ""
        }

        SettingsTabIntro {
            settings: root.settings
            text: "Settings that apps and drivers read when they start. A change counts from your next login."
        }

        NotOurs {}

        SettingsBanner {
            objectName: "nvidiaCard"

            settings: root.settings
            visible: root.status.nvidia && root.hasManager && Setup.missingNvidia(root.manager.environment).length > 0
            tone: "info"
            icon: "display"
            heading: "You have an NVIDIA card"
            detail: "Hyprland asks for these variables with it: " + (root.hasManager ? Setup.missingNvidia(root.manager.environment) : []).map(e => e.name + "=" + e.value).join(", ") + "."
            actionLabel: "Add them"
            onActionClicked: root.manager.addNvidia()
        }

        SettingsSection {
            settings: root.settings
            heading: "Variables"
            icon: "key"
        }

        Column {
            readonly property bool holdsSettingsRows: true

            visible: variableRows.count > 0
            width: parent.width

            Repeater {
                id: variableRows

                model: root.hasManager ? root.manager.environment : []

                Item {
                    id: variableRow

                    required property var modelData
                    readonly property string title: variableRow.modelData.name
                    readonly property alias toggle: variableToggle
                    readonly property alias remove: variableRemove
                    readonly property alias change: variableChange

                    width: parent.width
                    height: variableToggle.height

                    SettingsToggle {
                        id: variableToggle

                        width: parent.width - 74
                        settings: root.settings
                        title: variableRow.modelData.name
                        description: variableRow.modelData.value !== "" ? variableRow.modelData.value : "(empty)"
                        value: variableRow.modelData.off !== true
                        onValueEdited: next => root.manager.switchVariable(variableRow.modelData.name, next)
                    }

                    SettingsIconButton {
                        id: variableChange

                        anchors.right: variableRemove.left
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        settings: root.settings
                        icon: "text"
                        label: "Change"
                        onClicked: environmentPane.edit(variableRow.modelData)
                    }

                    SettingsIconButton {
                        id: variableRemove

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        settings: root.settings
                        icon: "trash"
                        label: "Remove"
                        danger: true
                        onClicked: {
                            if (environmentPane.editing === variableRow.modelData.name)
                                environmentPane.close()
                            root.manager.removeVariable(variableRow.modelData.name)
                        }
                    }
                }
            }
        }

        Note {
            visible: variableRows.count === 0
            text: "No variables yet."
        }

        SettingsButton {
            objectName: "addVariableButton"

            visible: !form.visible
            settings: root.settings
            label: "Add a variable"
            icon: "key"
            enabled: root.hasManager
            onClicked: environmentPane.edit(null)
        }

        Column {
            id: form

            objectName: "variableForm"
            readonly property bool holdsSettingsRows: true
            readonly property alias nameInput: nameField
            readonly property alias valueInput: valueField

            visible: false
            width: parent.width
            spacing: 10

            SettingsSection {
                settings: root.settings
                heading: environmentPane.editing !== "" ? "Change " + environmentPane.editing : "New variable"
            }

            Column {
                readonly property bool holdsSettingsRows: true

                width: parent.width

                SettingsTextField {
                    id: nameField

                    settings: root.settings
                    title: "Variable name"
                    placeholder: "QT_QPA_PLATFORM"
                    maximumLength: 100
                    value: ""
                    draft: true
                    problem: environmentPane.problem
                    onAccepted: environmentPane.save()
                }

                SettingsTextField {
                    id: valueField

                    settings: root.settings
                    title: "Variable value"
                    description: "$NAME stands for another variable, for example $HOME/bin:$PATH."
                    placeholder: "wayland"
                    maximumLength: 2000
                    value: ""
                    draft: true
                    onAccepted: environmentPane.save()
                }
            }

            Flow {
                width: parent.width
                spacing: 8

                SettingsButton {
                    objectName: "saveVariableButton"

                    settings: root.settings
                    label: environmentPane.editing !== "" ? "Save" : "Add"
                    prominent: true
                    enabled: nameField.typedText.trim() !== ""
                    onClicked: environmentPane.save()
                }

                SettingsButton {
                    settings: root.settings
                    label: "Cancel"
                    onClicked: environmentPane.close()
                }
            }
        }
    }
}
