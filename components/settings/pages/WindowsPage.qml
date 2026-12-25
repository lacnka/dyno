import QtQuick
import ".."
import "../../data/WindowOptions.js" as WindowOptions

// Settings > Windows (R53, R70, R71): where windows open and stand, how they
// are moved and focused, their shortcuts, and the modes that save power. How
// they look, move, and the workspaces and rules have pages of their own.
WindowPage {
    id: root

    readonly property var tabs: [{ id: "new", label: "New windows" }, { id: "layout", label: "Layout" }, { id: "moving", label: "Moving" }, { id: "behaviour", label: "Focus & apps" }, { id: "groups", label: "Groups" }, { id: "shortcuts", label: "Shortcuts" }, { id: "automatic", label: "Automatic" }]
    property string currentTab: "new"

    watchesOpen: root.visible && root.currentTab === "new"
    aboutModes: root.currentTab === "automatic"

    // =================================
    // NEW WINDOWS
    // =================================

    SettingsTabPane {
        tab: "new"

        WindowPageStage { page: root; floating: newWindows.mode === "float"; alone: newWindows.mode === "maximize" || newWindows.mode === "fullscreen" }

        NewWindowSettings {
            id: newWindows

            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
        }

        WindowStatusLine { page: root }
    }

    // =================================
    // LAYOUT
    // =================================

    SettingsTabPane {
        tab: "layout"

        WindowPageStage { page: root }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "layout"
        }

        WindowTabEnd {
            page: root
            words: "Use my config for layout"
            keys: WindowOptions.keysOf("layout")
        }
    }

    // =================================
    // MOVING
    // =================================

    SettingsTabPane {
        tab: "moving"

        WindowPageStage { page: root; floating: true }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "moving"
        }

        WindowTabEnd {
            page: root
            words: "Use my config for moving"
            keys: WindowOptions.keysOf("moving")
        }
    }

    // =================================
    // BEHAVIOUR
    // =================================

    SettingsTabPane {
        tab: "behaviour"

        WindowPageStage { page: root }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "behaviour"
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Focus follows mouse"
            verb: "is set in"
            page: "pointer"
            tab: "mouse"
            target: "Focus follows mouse"
        }

        WindowTabEnd {
            page: root
            words: "Use my config for focus and apps"
            keys: WindowOptions.keysOf("behaviour")
        }
    }

    // =================================
    // GROUPS
    // =================================

    SettingsTabPane {
        tab: "groups"

        WindowPageStage { page: root; scene: "zoom"; grouped: true }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "groups"
        }

        WindowTabEnd {
            page: root
            words: "Use my config for groups"
            keys: WindowOptions.keysOf("groups")
        }
    }

    // =================================
    // SHORTCUTS
    // =================================

    SettingsTabPane {
        tab: "shortcuts"

        Loader {
            width: parent.width
            active: root.keybindingsManager !== null

            sourceComponent: WindowShortcutList {
                settings: root.settings
                keybindingsManager: root.keybindingsManager
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.keybindingsManager === null
            text: "Shortcuts are not available in this window."
        }
    }

    // =================================
    // AUTOMATIC
    // =================================

    SettingsTabPane {
        tab: "automatic"

        WindowModeList {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
        }

        WindowStatusLine { page: root }
    }
}
