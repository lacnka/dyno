import QtQuick
import "../data/TitleBars.js" as TitleBars

// Settings > Window Look, Gaps & corners (R77): windows without focus lose
// some of their colour. Hyprland has no option for it; the plugin that draws
// the title bars does it (plugins/titlebars, TitleBarManager.qml).
Column {
    id: root

    required property var settings
    required property var preferences
    // TitleBarManager; null in a window without the shell.
    required property var manager

    readonly property bool wanted: root.preferences.windowFadeEnabled
    readonly property string phase: root.manager ? root.manager.phase : "off"
    // A mode (Gaming, Power saver) lets it rest.
    readonly property bool resting: root.wanted && root.manager !== null && root.manager.fade === 0

    // The default (ConfigSchema.js).
    readonly property int usual: 40

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    width: parent ? parent.width : 400
    spacing: 14

    SettingsSection {
        settings: root.settings
        heading: "Faded colours"
        icon: "palette"
    }

    SettingsBanner {
        objectName: "windowFadeProblem"
        visible: root.wanted && (root.phase === "problem" || root.phase === "waiting")
        settings: root.settings
        tone: root.phase === "waiting" ? "info" : "warning"
        icon: root.phase === "waiting" ? "repeat" : "warning"
        heading: root.phase === "waiting" ? "Log out and in again for faded colours" : "Colours could not be faded"
        detail: root.manager ? root.manager.problem : ""
        actionLabel: root.phase === "waiting" ? "" : "Try again"
        onActionClicked: root.manager.retry()
    }

    Column {
        width: parent.width

        OptionRow {
            settings: root.settings
            option: ({ type: "bool", title: "Fade the colours of other windows", icon: "windows" })
            note: root.manager === null ? "Not available in this window."
                : root.resting ? "Resting while a mode keeps windows as they are."
                : TitleBars.switchWords(root.wanted, root.phase, root.manager.hyprlandVersion, "The window you use keeps its own, and so do fullscreen apps and those with the rule Never dimmed.")
            usable: root.manager !== null
            now: root.wanted
            changed: root.wanted
            undoWords: "Back to the default"
            onEdited: next => root.preferences.windowFadeEnabled = next
            onUndone: root.preferences.windowFadeEnabled = false
        }

        OptionRow {
            settings: root.settings
            option: ({ type: "int", title: "Colour they lose", icon: "opacity", min: 5, max: 100, step: 5, unit: " %" })
            note: "At 100 % they are black and white."
            usable: root.manager !== null && root.wanted
            now: root.preferences.windowFadeAmount
            changed: root.preferences.windowFadeAmount !== root.usual
            undoWords: "Back to the default"
            onEdited: next => root.preferences.windowFadeAmount = next
            onUndone: root.preferences.windowFadeAmount = root.usual
        }
    }
}
