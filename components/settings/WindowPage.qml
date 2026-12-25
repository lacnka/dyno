import QtQuick
import "../data/WindowAnimations.js" as WindowAnimations

// What the pages of the Windows group have in common (R53, R70, R71): Windows,
// Window Look, Window Motion, Workspaces and App Rules. They set how Hyprland
// draws, places and handles windows; the rows of most tabs come from
// WindowOptions.js, the one list of the options.
//
// Every control shows the value Hyprland has now. Only a value the person
// changes here is sent and kept; "Use my config" takes a tab's values away
// again and reloads Hyprland, so hyprland.lua decides.
//
// A page adds its `tabs`, `currentTab` and one SettingsTabPane per tab.
Column {
    id: root

    required property var settings

    property var inputOptionsManager: null
    property var keybindingsManager: null

    // True while the open tab shows open apps or panels, or the animations
    // Hyprland has now: the Settings window has them read only then.
    property bool watchesOpen: false

    // True on the tab that says what the modes (Gaming, Power saver) turn off.
    property bool aboutModes: false

    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property var effective: root.hasOptions ? root.inputOptionsManager.effective : ({})
    readonly property var values: root.hasOptions ? root.inputOptionsManager.values : ({})
    readonly property var ownCurves: root.values.curves || []

    function shell(key, fallback) {
        const v = root.values[key]
        return v !== undefined ? v : fallback
    }

    function set(key, value) {
        root.inputOptionsManager.setOption(key, value)
    }

    // A curve by its id; DynoShell's own for one that is gone.
    function curveOf(id) {
        return WindowAnimations.curveOf(id, root.ownCurves) || WindowAnimations.curveOf("dynoshell", [])
    }

    // The Settings window gives its page loader a goTo(page, title, tab).
    function goTo(page, title, tab) {
        for (let p = root.parent; p; p = p.parent) {
            if (typeof p.goTo === "function") {
                p.goTo(page, title, tab)
                return
            }
        }
    }

    width: parent ? parent.width : 400
    spacing: 14

    SettingsTabIntro {
        settings: root.settings
        visible: !root.hasOptions
        text: "Window settings need DynoShell's Hyprland options service, which is not running in this window."
    }

    // The controls show the settings, not what a mode has turned off for now.
    SettingsBanner {
        readonly property var modes: root.hasOptions && root.inputOptionsManager.modeManager !== null ? root.inputOptionsManager.modeManager.active : []

        settings: root.settings
        visible: modes.length > 0 && !root.aboutModes
        tone: "info"
        icon: "bolt"
        heading: modes.map(m => m.label).join(" and ") + (modes.length > 1 ? " are on" : " is on")
        detail: modes.map(m => m.why).join(" ") + " Some effects are off until it ends."
        secondaryLabel: "Show"
        onSecondaryClicked: root.goTo("windows", "", "automatic")
    }
}
