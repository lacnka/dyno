import QtQuick
import ".."
import "../../data/WindowPlaces.js" as WindowPlaces

// Settings > App Rules (R71): what happens to the windows of one app, and to
// bars, launchers and other panels.
WindowPage {
    id: root

    readonly property var tabs: [{ id: "rules", label: "Apps" }, { id: "panels", label: "Panels" }]
    property string currentTab: "rules"

    watchesOpen: root.visible

    // =================================
    // WINDOW RULES
    // =================================

    SettingsTabPane {
        tab: "rules"

        // The picture shows windows as the rule that is folded out makes them.
        WindowPageStage {
            readonly property var chosen: rules.rules[rules.openRule] !== undefined ? rules.rules[rules.openRule].set : ({})

            page: root
            effective: WindowPlaces.picture("workspace:1", chosen, root.effective)
            floating: chosen.mode === "float"
            alone: chosen.mode === "maximize" || chosen.mode === "fullscreen"
        }

        SettingsTabIntro {
            settings: root.settings
            text: "A rule says what happens to the windows of one app: where they open, how they look, how they behave. Where it opens counts for windows opened later; most of the rest changes open windows at once."
        }

        WindowRuleList {
            id: rules

            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            kind: "window"
        }

        WindowStatusLine { page: root }
    }

    // =================================
    // PANELS
    // =================================

    SettingsTabPane {
        tab: "panels"

        SettingsTabIntro {
            settings: root.settings
            text: "Bars, launchers, notifications and menus are not windows. Hyprland calls them layers, and they have rules of their own."
        }

        WindowRuleList {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            kind: "layer"
        }

        WindowStatusLine { page: root }
    }
}
