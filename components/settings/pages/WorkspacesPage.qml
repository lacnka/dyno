import QtQuick
import ".."
import "../../data/WindowOptions.js" as WindowOptions
import "../../data/WindowPlaces.js" as WindowPlaces

// Settings > Workspaces (R71): settings of their own for single workspaces and
// screens, switching between workspaces, and the scratchpad.
WindowPage {
    id: root

    readonly property var tabs: [{ id: "places", label: "Workspaces & screens" }, { id: "switching", label: "Switching & scratchpad" }]
    property string currentTab: "places"

    watchesOpen: root.visible && root.currentTab === "places"

    // =================================
    // WORKSPACES AND SCREENS
    // =================================

    SettingsTabPane {
        tab: "places"

        // The picture follows the place that is folded out.
        WindowPageStage {
            page: root
            effective: places.openAt === "" ? root.effective : WindowPlaces.picture(places.openAt, WindowPlaces.setOf(places.places, places.openAt), root.effective)
            alone: WindowPlaces.kindOf(places.openAt) === "alone"
        }

        WindowPlaceList {
            id: places

            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
        }

        WindowTabEnd {
            page: root
            words: "Use my config for workspaces and screens"
            keys: ["places"]
        }
    }

    // =================================
    // SWITCHING AND SCRATCHPAD
    // =================================

    SettingsTabPane {
        tab: "switching"

        WindowPageStage { page: root }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "switching"
        }

        WindowTabEnd {
            page: root
            words: "Use my config for switching"
            keys: WindowOptions.keysOf("switching")
        }
    }
}
