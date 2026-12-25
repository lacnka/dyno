import QtQuick
import "../data/TitleBars.js" as TitleBars

// The Title bar tab of Settings > Window Look (R71): the switch, what became of
// building the plugin, how the bars look, and the apps that differ.
Column {
    id: root

    required property var settings
    required property var preferences
    // TitleBarManager; null in a window without the shell.
    required property var manager
    // InputOptionsManager, for the open apps.
    property var optionsManager: null

    readonly property string stored: root.preferences.titleBarsJson
    readonly property var chosen: TitleBars.parse(root.stored)
    readonly property var values: TitleBars.values(root.stored)

    readonly property string phase: root.manager ? root.manager.phase : "off"
    readonly property bool known: root.manager === null || root.manager.supported

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    function set(key, value) {
        root.preferences.titleBarsJson = TitleBars.withValue(root.stored, key, value)
    }

    width: parent ? parent.width : 400
    spacing: 14

    SettingsTabIntro {
        settings: root.settings
        text: "Red closes a window, yellow minimises it, and green opens a menu: halves and quarters of the screen, floating, fullscreen, always on top, another workspace. Drag the bar to move the window."
    }

    SettingsBanner {
        objectName: "titleBarProblem"
        visible: root.values.on && (root.phase === "problem" || root.phase === "waiting")
        settings: root.settings
        tone: root.phase === "waiting" ? "info" : "warning"
        icon: root.phase === "waiting" ? "repeat" : "warning"
        heading: root.phase === "waiting" ? "Log out and in again for title bars" : "Title bars could not be started"
        detail: root.manager ? root.manager.problem : ""
        actionLabel: root.phase === "waiting" ? "" : "Try again"
        onActionClicked: root.manager.retry()
    }

    SettingsBanner {
        visible: root.values.on && !root.preferences.windowPillEnabled
        settings: root.settings
        tone: "info"
        icon: "apps"
        heading: "Minimised windows are out of sight"
        detail: "The window pill beside the Island shows them, but it is turned off."
        actionLabel: "Turn on the window pill"
        onActionClicked: root.preferences.windowPillEnabled = true
    }

    SettingsToggle {
        objectName: "titleBarSwitch"
        settings: root.settings
        title: "Title bars on all windows"
        icon: "windows"
        description: root.manager === null ? "Not available in this window."
            : TitleBars.switchWords(root.values.on, root.phase, root.manager.hyprlandVersion, "On. Fullscreen windows and apps that draw their own bar have none.")
        enabled: root.manager !== null
        value: root.values.on
        onValueEdited: next => root.set("on", next ? true : undefined)
    }

    Repeater {
        model: TitleBars.SECTIONS

        Column {
            id: section

            required property var modelData

            readonly property bool holdsSettingsRows: true

            width: root.width
            spacing: 14

            SettingsSection {
                settings: root.settings
                heading: section.modelData.heading
                icon: section.modelData.icon
            }

            Column {
                width: parent.width

                Repeater {
                    model: TitleBars.rowsOf(section.modelData.id)

                    OptionRow {
                        id: row

                        required property var modelData

                        settings: root.settings
                        option: row.modelData
                        now: root.values[row.modelData.key]
                        changed: root.chosen[row.modelData.key] !== undefined
                        usable: row.modelData.needs === undefined || root.values[row.modelData.needs] === true
                        note: row.modelData.help || ""
                        undoWords: "Back to the default"
                        onEdited: next => root.set(row.modelData.key, next)
                        onUndone: root.set(row.modelData.key, undefined)
                    }
                }
            }
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Apps with another title bar"
        icon: "apps"
        description: "No bar for an app, always one, or another colour."
    }

    AppChoiceList {
        settings: root.settings
        openClasses: root.optionsManager ? root.optionsManager.openApps.map(a => a.app) : []
        named: root.values.apps.map(a => a.app)
        choices: TitleBars.APP_CHOICES
        usual: "auto"
        choiceFor: app => TitleBars.appChoice(root.stored, app)
        onPicked: (app, value) => root.preferences.titleBarsJson = TitleBars.withApp(root.stored, app, value)
    }

    // Under the rows, as on the other tabs.
    SettingsConfirmButton {
        settings: root.settings
        label: "Usual title bars again"
        sure: "Forget my title bars"
        icon: "reset"
        enabled: Object.keys(root.chosen).some(k => k !== "on")
        onConfirmed: root.preferences.titleBarsJson = root.values.on ? '{"on":true}' : "{}"
    }
}
