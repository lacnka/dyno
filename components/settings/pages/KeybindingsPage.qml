import QtQuick
import "../../layout"
import ".."
import "../../data/SystemShortcuts.js" as SystemShortcuts

// Settings > Keyboard: the shortcuts that open apps, one per shell action, and
// the media keys. Click a field and press the keys, or type e.g.
// SUPER+SHIFT+space and press Enter (ShortcutField). The shortcuts for windows
// are in Settings > Windows (WindowShortcutList).
Column {
    id: root

    required property var settings
    required property var keybindingsManager
    required property string configDirectory

    width: parent ? parent.width : 400
    spacing: 12

    // Each shortcut is its own rounded box, so the Keyboard page that shows
    // this page draws no card behind it (see SettingsBoxedLists).
    readonly property bool drawsOwnRows: true

    // Which programs are installed (CapabilityManager), or null.
    property var capabilities: null

    // For tests.
    readonly property alias rows: rowRepeater
    readonly property alias appRowsShown: appRepeater
    readonly property alias keyRows: keyRepeater
    readonly property alias terminalRows: terminalRepeater

    // An app is kept with its shortcut, so one that has none yet is only here:
    // its row listens for the keys.
    property var adding: null
    readonly property var appRows: root.keybindingsManager.apps.concat(
        root.adding !== null && !root.keybindingsManager.apps.some(a => a.id === root.adding.id) ? [root.adding] : [])

    // The chosen terminal stays in the list when it is no longer installed.
    readonly property var terminalNames: {
        const list = root.keybindingsManager.terminals
        const chosen = root.keybindingsManager.terminal
        return chosen === "" || list.indexOf(chosen) >= 0 ? list : [chosen].concat(list)
    }

    function add(app) {
        root.adding = SystemShortcuts.appAction(SystemShortcuts.appId(app.name, app.command, app.terminal))
    }

    function remove(id) {
        root.keybindingsManager.setBinding(id, "")

        if (root.adding !== null && root.adding.id === id)
            root.adding = null
    }

    // One action: its name and its field.
    component ShortcutRow: Rectangle {
        id: row

        required property var modelData
        property bool app: false

        // For tests.
        readonly property alias fieldInput: field.input
        readonly property alias clearItem: clearButton

        // Programs of which one has to be there.
        readonly property var needs: row.modelData.needs || []
        // A question, a refusal and what to press stand under the field they
        // are about, not at the top of a long page (R75).
        readonly property bool asked: root.keybindingsManager.pending !== null && root.keybindingsManager.pending.id === row.modelData.id
        readonly property bool listening: root.keybindingsManager.captureId === row.modelData.id
        readonly property string said:
            row.listening
            ? (root.keybindingsManager.captureProblem !== "" ? root.keybindingsManager.captureProblem
               : root.keybindingsManager.capturePaused ? "Hyprland shortcuts are paused. Press the new shortcut, or Escape to cancel."
               : "Press the new shortcut, or Escape to cancel.")
            : root.keybindingsManager.statusId === row.modelData.id ? root.keybindingsManager.status
            : ""
        readonly property bool wrong: row.listening ? root.keybindingsManager.captureProblem !== "" : root.keybindingsManager.statusIsError

        readonly property string note:
            row.app ? row.modelData.exec
            : row.needs.length > 0 && root.capabilities !== null && row.needs.every(name => root.capabilities.isMissing(name))
                ? "Needs " + row.needs.join(" or ") + ", which is not installed."
            : ""

        width: root.width
        height: line.height + (notice.visible ? notice.height + 10 : 0)
        radius: 12

        color: root.settings.popupColors.common.surfaceContainerHigh

        Item {
            id: line

            width: parent.width
            height: row.note !== "" ? 54 : 44
        }

        Column {
            id: notice

            // For tests.
            objectName: "rowNotice"
            readonly property bool asked: row.asked
            readonly property bool listening: row.listening
            readonly property string text: row.said

            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.top: line.bottom
            spacing: 8

            visible: row.said !== ""

            SettingsHint {
                settings: root.settings
                size: 10
                text: row.said
                color: row.wrong ? root.settings.popupColors.common.error : root.settings.popupColors.common.accent
            }

            Row {
                visible: row.asked
                spacing: 8

                SettingsButton {
                    objectName: row.asked ? "useAnywayButton" : ""

                    settings: root.settings
                    label: "Use it anyway"
                    prominent: true

                    onClicked: root.keybindingsManager.confirmPending()
                }

                SettingsButton {
                    objectName: row.asked ? "cancelConflictButton" : ""

                    settings: root.settings
                    label: "Cancel"

                    onClicked: root.keybindingsManager.cancelPending()
                }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.right: field.left
            anchors.rightMargin: 10
            anchors.verticalCenter: line.verticalCenter

            Text {
                width: parent.width
                textFormat: Text.PlainText

                text: row.modelData.label

                color: root.settings.popupColors.common.text

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: root.settings.normalFontWeight

                elide: Text.ElideRight
            }

            Text {
                visible: row.note !== ""
                width: parent.width
                textFormat: Text.PlainText

                text: row.note

                color: root.settings.popupColors.common.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(10)

                elide: Text.ElideRight
            }
        }

        ShortcutField {
            id: field

            anchors.right: clearButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: line.verticalCenter

            settings: root.settings
            keybindingsManager: root.keybindingsManager
            action: row.modelData

            // A new app: press its keys.
            Component.onCompleted: if (root.adding !== null && root.adding.id === row.modelData.id && field.current === "") Qt.callLater(() => field.input.forceActiveFocus())
        }

        SettingsButton {
            id: clearButton

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: line.verticalCenter

            settings: root.settings
            label: row.app ? "Remove" : "Clear"
            enabled: row.app || field.current !== ""

            onClicked: root.remove(row.modelData.id)
        }
    }

    // The person's own Hyprland shortcuts, for the clash question of a typed
    // shortcut (a capture reads them again).
    Component.onCompleted: {
        root.keybindingsManager.readForeign()
        root.keybindingsManager.readTerminals()
    }

    SettingsHint {
        settings: root.settings
        size: 10
        text: (root.settings.hyprlandOurs ? "Shortcuts are applied at once, and Hyprland loads them itself, also when DynoShell does not run."
            : "Shortcuts are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and re-applied after a reload while DynoShell runs. To have them without DynoShell running, add  pcall(dofile, \"" + root.configDirectory + "/keybinds.lua\")  to hyprland.lua (pcall keeps a missing file from breaking the config).")
            + "\n\nClick a field and press the keys. While a field listens, Hyprland's own shortcuts are paused, so keys like SUPER+Q or SUPER+L reach the field instead of closing a window or locking the screen; Escape cancels. You can also type a shortcut, for example SUPER+SHIFT+space, and press Enter.\n\nA shortcut needs SUPER, CTRL or ALT; Print and the media keys work alone. If another action or your own Hyprland config already uses the keys, DynoShell asks before it takes them."
    }

    SettingsHint {
        settings: root.settings
        // What is about one action stands in its row.
        visible: root.keybindingsManager.status.length > 0 && ["", "shell"].indexOf(root.keybindingsManager.statusId) >= 0
        text: root.keybindingsManager.status
        color:
            root.keybindingsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent
    }

    Flow {
        width: parent.width
        spacing: 8

        SettingsButton {
            settings: root.settings
            label: "Use suggested"
            prominent: true

            onClicked: root.keybindingsManager.useSuggested()
        }

        SettingsConfirmButton {
            settings: root.settings
            label: "Clear all"
            sure: "Clear all shortcuts"

            onConfirmed: root.keybindingsManager.clearAll()
        }

        // Shown when Hyprland did not take a change (or did not answer).
        SettingsButton {
            objectName: "retryButton"

            settings: root.settings
            label: "Try again"
            visible: root.keybindingsManager.needsResync === true

            onClicked: root.keybindingsManager.retry()
        }
    }

    // =================================
    // APPS
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Open apps"
        icon: "apps"
        description: root.settings.hyprlandOurs ? "They work while DynoShell is not running too." : "They work while DynoShell is not running too, once Hyprland loads your shortcuts."
    }

    Column {
        width: root.width
        spacing: 4

        Repeater {
            id: terminalRepeater

            model: SystemShortcuts.inGroup("apps")

            delegate: ShortcutRow {}
        }

        // Which one that is.
        Rectangle {
            visible: root.keybindingsManager.terminals.length > 0
            width: root.width
            height: terminalChoice.height
            radius: 12
            color: root.settings.popupColors.common.surfaceContainerHigh

            SettingsDropdown {
                id: terminalChoice

                x: 14
                width: parent.width - 22
                settings: root.settings
                title: "Which terminal"
                options: [{ value: "", label: "Automatic" }].concat(root.terminalNames.map(t => ({ value: t, label: t })))
                value: root.keybindingsManager.terminal
                onValueEdited: next => root.keybindingsManager.terminalEdited(next)
            }
        }

        Repeater {
            id: appRepeater

            // A change of one app leaves the other rows as they are.
            model: KeyedRows {
                keys: root.appRows.map(a => a.id)
            }

            delegate: ShortcutRow {
                id: appRow

                required property string key

                modelData: root.appRows.find(a => a.id === appRow.key) || { id: "", label: "", exec: "" }
                app: true
            }
        }
    }

    SettingsButton {
        objectName: "addAppButton"

        visible: !picker.visible
        settings: root.settings
        label: "Add an app"
        icon: "apps"

        onClicked: picker.visible = true
    }

    AppPicker {
        id: picker

        objectName: "appPicker"

        visible: false
        width: root.width
        settings: root.settings

        onCancelled: picker.visible = false
        onPicked: app => {
            picker.visible = false
            root.add(app)
        }
    }

    // =================================
    // DYNOSHELL
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "DynoShell"
        icon: "island"
    }

    Column {
        width: root.width
        spacing: 4

        Repeater {
            id: rowRepeater

            model: root.keybindingsManager.actions

            delegate: ShortcutRow {}
        }
    }

    // =================================
    // MEDIA KEYS
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Volume, brightness and media keys"
        icon: "sound"
        description: "The keys on your keyboard for these need no Super, Ctrl or Alt. They also work on the lock screen."
    }

    Column {
        width: root.width
        spacing: 4

        Repeater {
            id: keyRepeater

            model: SystemShortcuts.inGroup("keys")

            delegate: ShortcutRow {}
        }
    }

    SettingsMovedLink {
        settings: root.settings
        name: "Moving, resizing and arranging windows"
        verb: "gets shortcuts in"
        page: "windows"
        tab: "shortcuts"
    }
}
