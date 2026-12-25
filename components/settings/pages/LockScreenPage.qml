import QtQuick
import ".."
import "../../data/Keybindings.js" as Keybindings

// Settings > Lock Screen: DynoShell's own lock screen (on by default), its
// shortcut and what to do if DynoShell stops while the screen is locked.
Column {
    id: root

    required property var settings
    required property var preferences
    required property var keybindingsManager
    required property var lockScreenManager

    width: parent ? parent.width : 400
    spacing: 18

    readonly property string lockShortcut: root.keybindingsManager.specFor("lock")

    // Problem with the shortcut, shown under its field.
    property string shortcutProblem: ""

    // A question about keys that are already used, for this page's field.
    readonly property bool asking:
        root.keybindingsManager.pending !== null
        && root.keybindingsManager.pending.id === "lock"

    function setShortcut(text) {
        if (root.keybindingsManager.setBinding("lock", text)) {
            root.shortcutProblem = ""
            return true
        }

        // A clash is asked below the field, not shown as an error.
        root.shortcutProblem = root.asking ? "" : root.keybindingsManager.status
        return false
    }

    // The person's own Hyprland shortcuts (often SUPER+L for hyprlock), so a
    // typed shortcut that would turn one off is asked about first.
    Component.onCompleted: root.keybindingsManager.readForeign()

    PageStage {
        settings: root.settings
        mode: "lockscreen"
        on: root.preferences.lockScreenEnabled
    }

    SettingsSection {
        settings: root.settings
        heading: "What it looks like"
        icon: "lock"
        description: "A lock screen in the style of macOS: a large clock, your picture and a password field over a blurred copy of the desktop. While locked, the Island becomes a round pill with a padlock that opens when you unlock."
    }

    SettingsToggle {
        settings: root.settings

        title: "Use DynoShell lock screen"
        icon: "lock"
        description: "Off: locking runs hyprlock, as before. On: DynoShell locks the screen itself and checks your login password."
        value: root.preferences.lockScreenEnabled === true

        // No key is bound here: DynoShell cannot see the keys hyprland.lua
        // binds itself, and a second bind on the same key (often SUPER+L for
        // hyprlock) would start two lock programs at once.
        onValueEdited: nextValue => root.preferences.lockScreenEnabled = nextValue
    }

    // Moved here from Power (R53): every lock option on this page.
    SettingsToggle {
        settings: root.settings
        enabled: root.preferences.lockScreenEnabled === true

        title: "Lock before sleep"
        icon: "lock"
        description: root.preferences.lockScreenEnabled === true
            ? "Whenever DynoShell puts the computer to sleep: when idle, or from the Control Centre."
            : "Needs DynoShell's lock screen (above)."
        value: root.preferences.lockBeforeSleep === true

        onValueEdited: on => root.preferences.lockBeforeSleep = on
    }

    SettingsMovedLink {
        settings: root.settings
        name: "Locking after a few idle minutes"
        verb: "is set in"
        page: "power"
        tab: "idle"
        target: "Lock the screen"
    }

    SettingsTextField {
        settings: root.settings

        title: "Lock shortcut"
        icon: "keyboard"
        description: "Keys that lock the screen, for example SUPER+L. Leave empty for none. Also listed under Keyboard."
        placeholder: Keybindings.LOCK_SHORTCUT
        value: root.lockShortcut
        problem: root.shortcutProblem

        onValueEdited: nextValue => root.setShortcut(nextValue)
    }

    Column {
        objectName: "lockConflict"

        width: parent.width
        spacing: 8

        visible: root.asking

        SettingsHint {
            settings: root.settings
            text: root.asking ? root.keybindingsManager.pending.question : ""
            color: root.settings.popupColors.common.text
        }

        Row {
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Use it anyway"
                prominent: true

                onClicked: root.keybindingsManager.confirmPending()
            }

            SettingsButton {
                settings: root.settings
                label: "Cancel"

                onClicked: root.keybindingsManager.cancelPending()
            }
        }
    }

    SettingsButton {
        settings: root.settings

        label: "Lock now"
        icon: "lock"
        prominent: true
        enabled: root.preferences.lockScreenEnabled === true

        onClicked: root.lockScreenManager.lock()
    }

    SettingsHint {
        settings: root.settings
        visible: root.lockScreenManager.lastError !== ""
        text: root.lockScreenManager.lastError
        color: root.settings.popupColors.common.error
    }

    SettingsSection {
        settings: root.settings
        heading: "If something goes wrong"
        icon: "shield"
        description: "If DynoShell stops while the screen is locked, the screen stays locked: Hyprland shows its own warning instead of your desktop. Start DynoShell again and it locks at once and asks for your password. To do that, press Ctrl+Alt+F3, log in, and run:  hyprctl --instance 0 eval 'hl.exec_cmd(\"qs -c dynoshell --no-duplicate\")'  then go back with Ctrl+Alt+F1 (or the number your desktop was on)."
    }

    SettingsInfoRow {
        settings: root.settings

        label: "Password check"
        icon: "key"
        value: "The system's login check (PAM \"login\")"
    }

    SettingsInfoRow {
        settings: root.settings

        label: "Your picture"
        icon: "user"
        value: root.lockScreenManager.avatarPath !== "" ? root.lockScreenManager.avatarPath : "~/.face"
    }
}
