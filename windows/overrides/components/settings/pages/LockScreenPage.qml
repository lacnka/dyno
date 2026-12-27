import QtQuick
import ".."

// Settings > Lock Screen on Windows: DynoShell's lock screen comes after the one of Windows.
Column {
    id: root

    required property var settings
    required property var preferences
    required property var keybindingsManager
    required property var lockScreenManager

    width: parent ? parent.width : 400
    spacing: 18

    property string problem: ""
    property string done: ""

    function clearFields() {
        current.clear()
        first.clear()
        again.clear()
    }

    function save() {
        root.done = ""
        root.problem = first.typedText === "" ? "Type a passcode first."
            : first.typedText !== again.typedText ? "The two do not match."
            : SecondLock.setPasscode(current.typedText, first.typedText)
        if (root.problem !== "")
            return
        root.clearFields()
        root.done = "Saved. The lock screen asks for it from now on."
    }

    function remove() {
        root.done = ""
        root.problem = SecondLock.setPasscode(current.typedText, "")
        if (root.problem !== "")
            return
        root.clearFields()
        root.done = "Removed. Enter opens the lock screen now."
    }

    PageStage {
        settings: root.settings
        mode: "lockscreen"
        on: root.preferences.lockScreenEnabled
    }

    SettingsSection {
        settings: root.settings
        heading: "A second lock"
        icon: "lock"
        description: "Windows locks first and checks who you are. After you sign in, DynoShell's own lock screen is there: a large clock, your music, your picture and its own passcode. It also comes after Win+L and after sleep."
    }

    SettingsToggle {
        settings: root.settings

        title: "Use DynoShell lock screen"
        icon: "lock"
        description: "Off: only Windows locks."
        value: root.preferences.lockScreenEnabled === true

        onValueEdited: nextValue => root.preferences.lockScreenEnabled = nextValue
    }

    SettingsToggle {
        settings: root.settings
        enabled: root.preferences.lockScreenEnabled === true

        title: "Lock before sleep"
        icon: "lock"
        description: "Whenever DynoShell puts the computer to sleep: when idle, or from the Control Centre."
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
        heading: "Passcode"
        icon: "key"
        description: SecondLock.passcodeSet
            ? "The lock screen asks for your passcode."
            : "There is none yet: Enter opens the lock screen. Choose one that is not your Windows password."
    }

    SettingsTextField {
        id: current

        settings: root.settings
        visible: SecondLock.passcodeSet
        title: "Current passcode"
        icon: "key"
        value: ""
        draft: true
        hidden: true
    }

    SettingsTextField {
        id: first

        settings: root.settings
        title: SecondLock.passcodeSet ? "New passcode" : "Passcode"
        icon: "key"
        description: "Letters, digits or both; at least 4."
        value: ""
        draft: true
        hidden: true
        onAccepted: root.save()
    }

    SettingsTextField {
        id: again

        settings: root.settings
        title: "The same again"
        icon: "key"
        value: ""
        draft: true
        hidden: true
        problem: root.problem
        onAccepted: root.save()
    }

    Row {
        spacing: 8

        SettingsButton {
            settings: root.settings
            label: SecondLock.passcodeSet ? "Change passcode" : "Set passcode"
            prominent: true

            onClicked: root.save()
        }

        SettingsButton {
            settings: root.settings
            visible: SecondLock.passcodeSet
            label: "Remove passcode"

            onClicked: root.remove()
        }
    }

    SettingsHint {
        settings: root.settings
        visible: root.done !== ""
        text: root.done
        color: root.settings.popupColors.common.accent
    }

    SettingsSection {
        settings: root.settings
        heading: "If something goes wrong"
        icon: "shield"
        description: "Forgot the passcode? Click \"Forgot passcode?\" on the lock screen: Windows locks, and after you sign in to it the old passcode is gone. Windows is the lock that protects this computer. DynoShell's comes on top: it is an ordinary program, and someone who can already sign in to your Windows can end it or reset the passcode."
    }
}
