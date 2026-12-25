import QtQuick
import ".."
import "../../data/WindowOptions.js" as WindowOptions

// Settings > Window Look (R71): complete styles, gaps and corners, borders,
// shadow, glow and blur of app windows.
WindowPage {
    id: root

    readonly property var tabs: [{ id: "styles", label: "Styles" }, { id: "look", label: "Gaps & corners" }, { id: "titlebar", label: "Title bar" }, { id: "borders", label: "Borders" }, { id: "shadow", label: "Shadow & glow" }, { id: "blur", label: "Blur" }]
    property string currentTab: "styles"

    required property var preferences
    property var titleBarManager: null

    watchesOpen: root.visible && ["titlebar", "borders", "shadow"].indexOf(root.currentTab) >= 0

    // =================================
    // STYLES
    // =================================

    SettingsTabPane {
        tab: "styles"

        WindowPageStage {
            page: root
            effective: styleList.picture || root.effective
            animation: styleList.picture ? styleList.picture.windowAnimation : root.shell("windowAnimation", "hyprland")
            speed: styleList.picture ? styleList.picture.animationSpeed : root.shell("animationSpeed", 5)
            curve: root.curveOf(styleList.picture ? styleList.picture.animationCurve : root.shell("animationCurve", "dynoshell"))
        }

        WindowStyleList {
            id: styleList

            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
        }

        WindowStatusLine { page: root }
    }

    // =================================
    // LOOK
    // =================================

    SettingsTabPane {
        tab: "look"

        WindowPageStage { page: root; fade: root.preferences.windowFadeEnabled ? root.preferences.windowFadeAmount / 100 : 0 }

        SettingsTabIntro {
            settings: root.settings
            text: "Each control shows what Hyprland uses now. Only what you change here is kept; the rest stays as " + (root.settings.hyprlandOurs ? "DynoShell's config has it" : "your hyprland.lua says") + ". The arrow beside a changed row gives it back to " + (root.settings.hyprlandOurs ? "that." : "your config.")
        }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "look"
        }

        WindowFadeSettings {
            settings: root.settings
            preferences: root.preferences
            manager: root.titleBarManager
        }

        WindowTabEnd {
            page: root
            words: "Use my config for the look"
            keys: WindowOptions.keysOf("look")
        }
    }

    // =================================
    // TITLE BAR
    // =================================

    SettingsTabPane {
        tab: "titlebar"

        TitleBarStage {
            settings: root.settings
            values: titleBars.values
            radius: 18
        }

        TitleBarSettings {
            id: titleBars

            settings: root.settings
            preferences: root.preferences
            manager: root.titleBarManager
            optionsManager: root.inputOptionsManager
        }
    }

    // =================================
    // BORDERS
    // =================================

    SettingsTabPane {
        tab: "borders"

        WindowPageStage { page: root; scene: "zoom" }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "borders"
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Living border"
            icon: "repeat"
            description: "The colours of the border run around the window."
        }

        LivingColours {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            leafId: "borderangle"
            gradient: root.effective.borderActive || null
        }

        WindowTabEnd {
            page: root
            words: "Use my config for borders"
            keys: WindowOptions.keysOf("borders")
            leaves: ["borderangle"]
        }
    }

    // =================================
    // SHADOW AND GLOW
    // =================================

    SettingsTabPane {
        tab: "shadow"

        WindowPageStage { page: root; scene: "zoom" }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "shadow"
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Living shadow and glow"
            icon: "repeat"
            description: "Their colours run around the window."
        }

        LivingColours {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            leafId: "shadowangle"
            gradient: root.effective.shadowColours || null
        }

        LivingColours {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            leafId: "glowangle"
            gradient: root.effective.glowColours || null
        }

        SettingsMovedLink {
            settings: root.settings
            name: "DynoShell's own shadow"
            verb: "is set in"
            page: "appearance"
            tab: "shadows"
            target: "Shadow colour"
        }

        WindowTabEnd {
            page: root
            words: "Use my config for shadow and glow"
            keys: WindowOptions.keysOf("shadow")
            leaves: ["shadowangle", "glowangle"]
        }
    }

    // =================================
    // BLUR
    // =================================

    SettingsTabPane {
        tab: "blur"

        WindowPageStage { page: root; scene: "zoom"; glassy: true }

        SettingsTabIntro {
            settings: root.settings
            text: "Blur is only seen through windows that are see-through. The picture shows both windows half clear."
        }

        WindowOptionSections {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
            tab: "blur"
        }

        WindowTabEnd {
            page: root
            words: "Use my config for blur"
            keys: WindowOptions.keysOf("blur")
        }
    }
}
