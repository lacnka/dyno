import QtQuick
import "../data/NewWindows.js" as NewWindows
import "../data/WindowRules.js" as WindowRules

// The New windows tab of Settings > Windows (R71): how windows open, for every
// app at once, and the apps that open differently. What an app has is an
// ordinary rule of App Rules.
Column {
    id: root

    required property var settings
    // InputOptionsManager.
    required property var manager

    readonly property var opening: root.manager && root.manager.values.opening || ({})
    readonly property var rules: root.manager && root.manager.values.windowRules || []
    readonly property string mode: NewWindows.modeOf(root.opening)

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    function keep(mode, size) {
        root.manager.setBlock("opening", NewWindows.clean({ mode: mode, size: size }))
    }

    width: parent ? parent.width : 400
    spacing: 14

    SettingsSection {
        settings: root.settings
        heading: "Every app"
        icon: "windows"
        description: "Counts for windows you open from now on, on every workspace."
    }

    Column {
        width: parent.width

        SettingsChoice {
            settings: root.settings
            title: "How new windows open"
            icon: "windows"
            description: NewWindows.MODES.filter(m => m.value === root.mode)[0].help
            options: NewWindows.MODES
            value: root.mode
            onValueEdited: next => root.keep(next, root.opening.size || "")
        }

        SettingsChoice {
            enabled: root.mode === "float"
            settings: root.settings
            title: "Size of floating windows"
            icon: "size"
            options: NewWindows.SIZES
            value: root.opening.size || ""
            onValueEdited: next => root.keep("float", next)
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Apps that open differently"
        icon: "apps"
        description: "An app you choose something for here does not follow the choice above. The green button of a title bar has the same under \"Always open like this\"."
    }

    AppChoiceList {
        settings: root.settings
        openClasses: root.manager ? root.manager.openApps.map(a => a.app) : []
        named: root.rules.filter(r => !r.off && r.match.app !== undefined && r.set.mode !== undefined).map(r => r.match.app)
        choices: NewWindows.APP_MODES
        choiceFor: app => WindowRules.modeOf(root.rules, app)
        onPicked: (app, value) => root.manager.setBlock("windowRules", WindowRules.withMode(root.rules, app, value))
    }
}
