import QtQuick
import ".."
import "../../layout"
import "../../data/Displays.js" as Displays

// Settings > Display: a picture of the monitors (click to pick, drag to
// move), then the picked monitor's resolution, refresh rate, scale, rotation,
// variable refresh rate, 10-bit colour, mirroring and on/off (DisplayManager,
// which reads Hyprland only while this page is open), brightness
// (SystemLevelsManager, shared with the Control Centre) and the night light
// (NightLightManager with hyprsunset).
Column {
    id: root

    required property var settings
    property var preferences: null

    property var levelsService: null
    property var displayManager: null
    property string configDirectory: ""

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "displays", label: "Displays" }, { id: "light", label: "Brightness" }]
    property string currentTab: "displays"

    readonly property bool hasDisplays: root.displayManager !== null
    readonly property var monitors: root.hasDisplays ? root.displayManager.monitors : []
    readonly property bool usable: root.hasDisplays && root.displayManager.available

    // The picked monitor: the focused one until another is picked.
    property string pickedName: ""
    readonly property var current: {
        const list = root.monitors
        return list.find(m => m.name === root.pickedName)
            || list.find(m => m.focused)
            || list[0]
            || null
    }
    readonly property string currentResolution: root.current ? root.current.width + "x" + root.current.height : ""
    readonly property bool currentOn: root.current !== null && !root.current.disabled


    readonly property bool brightnessUsable:
        root.levelsService !== null && root.levelsService.brightnessAvailable === true

    // Each screen that can be set by itself, and the external ones that cannot.
    readonly property var screenLevels: (root.levelsService !== null && root.levelsService.screenLevels) || []
    readonly property var unreachableScreens: (root.levelsService !== null && root.levelsService.unreachableScreens) || []

    // An output as people know it: "Dell U2723QE (DP-1)".
    function screenName(output) {
        const m = root.monitors.find(m => m.name === output)
        return output === "" ? "One of the external monitors" : m ? Displays.label(m) + " (" + output + ")" : output
    }

    function monitorOptions(list) {
        return list.map(m => ({ value: m.name, label: Displays.label(m) + " (" + m.name + ")", icon: "display" }))
    }

    function details(m) {
        if (!m)
            return ""
        const parts = [m.name]
        const inches = Displays.diagonalInches(m)
        if (inches > 0)
            parts.push(inches + "″")
        if (Displays.isBuiltIn(m))
            parts.push("built-in")
        if (!m.disabled)
            parts.push(m.width + " × " + m.height + " at " + Displays.rateLabel(m.refresh) + ", " + Math.round(m.scale * 100) + " %")
        else
            parts.push("off")
        return parts.join(" · ")
    }

    Component.onCompleted: if (root.levelsService !== null) root.levelsService.refresh()

    // "Keep these settings?" after a change that could leave a screen unreadable.
    SettingsBanner {
        settings: root.settings
        visible: root.hasDisplays && root.displayManager.confirm !== null

        heading: "Keep these settings?"
        detail: root.hasDisplays
            ? "The previous settings come back in " + root.displayManager.secondsLeft + " s unless you keep these."
            : ""
        tone: "info"
        icon: "display"
        actionLabel: "Keep"
        secondaryLabel: "Revert"

        onActionClicked: root.displayManager.keep()
        onSecondaryClicked: root.displayManager.revert()
    }

    SettingsTabPane {
        tab: "displays"

        SettingsTabIntro {
            settings: root.settings
            text: root.monitors.length > 1 ? "Click a display to set it up; drag it to place it next to another." : ""
        }

        DisplayArrangement {
            settings: root.settings
            visible: root.usable

            title: "Arrangement"

            monitors: root.monitors
            selected: root.current ? root.current.name : ""

            onPicked: name => root.pickedName = name
            onMoved: (name, x, y) => root.displayManager.setPosition(name, x, y)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.monitors.length > 1

            title: "Display to set up"
            icon: "display"
            description: root.details(root.current)

            options: root.monitorOptions(root.monitors)
            value: root.current ? root.current.name : ""

            onValueEdited: next => root.pickedName = next
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.usable && root.monitors.length === 1

            label: root.current ? Displays.label(root.current) : ""
            value: root.details(root.current)
            icon: "display"
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable && root.monitors.length > 1

            title: "Use this display"
            icon: "display"
            description: "Off leaves the display dark; windows move to the others."

            value: root.currentOn
            enabled: !root.currentOn || Displays.canDisable(root.monitors, root.current ? root.current.name : "")

            onValueEdited: on => root.displayManager.setEnabled(root.current.name, on)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn && root.current.modes.length > 0

            title: "Resolution"
            icon: "size"

            options: Displays.resolutions(root.current)
            value: root.currentResolution

            onValueEdited: next => root.displayManager.setMode(root.current.name, next, Displays.closestRate(root.current, next, root.current.refresh))
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn && root.current.modes.length > 0

            title: "Refresh rate"
            icon: "speed"
            description: "Higher is smoother; it uses a little more power."

            options: Displays.refreshRates(root.current, root.currentResolution)
            value: root.current ? Displays.closestRate(root.current, root.currentResolution, root.current.refresh) : ""

            onValueEdited: next => root.displayManager.setMode(root.current.name, root.currentResolution, next)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn

            title: "Scale"
            icon: "text"
            description: "Makes text and windows bigger on a sharp screen."

            options: Displays.scaleOptions(root.current)
            value: root.current ? String(Math.round(root.current.scale * 10000) / 10000) : ""

            onValueEdited: next => root.displayManager.setScale(root.current.name, next)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn

            title: "Rotation"
            icon: "repeat"

            options: Displays.ROTATIONS
            value: root.current ? String(root.current.transform) : "0"

            onValueEdited: next => root.displayManager.setRotation(root.current.name, next)
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable && root.currentOn && (root.current.vrrCapable || root.current.vrr)

            title: "Variable refresh rate"
            icon: "speed"
            description: "Adaptive sync (FreeSync / G-Sync compatible): smoother games and video, no tearing."

            value: root.current ? root.current.vrr : false

            onValueEdited: on => root.displayManager.setVrr(root.current.name, on)
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable && root.currentOn

            title: "10-bit colour"
            icon: "palette"
            description: "Smoother gradients on displays that support it. Some screen recorders do not."

            value: root.current ? root.current.tenBit : false

            onValueEdited: on => root.displayManager.setTenBit(root.current.name, on)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn && root.monitors.length > 1

            title: "Mirror"
            icon: "layers"
            description: "Show the same picture as another display."

            options: [{ value: "", label: "Do not mirror" }].concat(
                root.monitorOptions(root.monitors.filter(m => root.current && m.name !== root.current.name && !m.disabled)))
            value: root.current ? root.current.mirrorOf : ""

            onValueEdited: next => root.displayManager.setMirror(root.current.name, next)
        }

        Row {
            visible: root.usable && root.current !== null && root.displayManager.rules[root.current.name] !== undefined
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Reset this display"
                icon: "reset"
                enabled: root.hasDisplays && !root.displayManager.busy

                onClicked: root.displayManager.resetDisplay(root.current.name)
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasDisplays && root.displayManager.status !== ""
            text: root.hasDisplays ? root.displayManager.status : ""
            color: root.hasDisplays && root.displayManager.statusIsError ? root.settings.popupColors.common.error : root.settings.popupColors.common.secondaryText
        }

        Text {
            visible: !root.usable
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: !root.hasDisplays ? "Display settings are not available in this window."
                : root.displayManager.loaded ? "Display settings are not available. " + root.displayManager.problem
                : "Reading the displays…"
            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
        }

        // =================================
        // BRIGHTNESS
        // =================================
    }

    SettingsTabPane {
        tab: "light"

        SettingsSection {
            settings: root.settings
            heading: "Screen brightness"
            icon: "brightness"
        }

        SettingsSlider {
            settings: root.settings
            visible: root.brightnessUsable

            title: "Brightness"
            icon: "brightness"
            description: root.screenLevels.length > 1 ? "All screens at once." : "The built-in screen, or an external monitor that supports DDC/CI."

            value: root.brightnessUsable ? root.levelsService.brightness : 0

            // The service never goes below 5 %, so the screen cannot be turned fully dark.
            minimum: 5
            maximum: 100
            stepSize: 1
            unit: " %"

            onValueEdited: value => root.levelsService.setBrightness(Math.round(value))
        }

        SettingsSection {
            settings: root.settings
            visible: root.screenLevels.length > 1
            heading: "Each screen"
            icon: "display"
            description: "The brightness keys keep the difference between them. The slider above makes them the same again."
        }

        Repeater {
            // By name: a level that is read must not take the slider out of the hand.
            model: KeyedRows {
                keys: root.screenLevels.length > 1 ? root.screenLevels.map(s => s.id) : []
            }

            delegate: SettingsSlider {
                id: screenRow

                required property string key

                readonly property var screen: root.screenLevels.find(s => s.id === screenRow.key) || { name: "", output: "", level: 5 }

                settings: root.settings

                title: screenRow.screen.name
                description: screenRow.screen.output
                icon: "brightness"

                value: screenRow.screen.level
                minimum: 5
                maximum: 100
                stepSize: 1
                unit: " %"

                onValueEdited: value => root.levelsService.setScreenBrightness(screenRow.key, Math.round(value))
            }
        }

        SettingsHint {
            settings: root.settings
            size: 10
            visible: root.brightnessUsable
                && root.screenLevels.length < 2
                && root.levelsService.externalDisplays !== undefined
                && root.levelsService.externalDisplays.length > 0
            text: {
                if (!visible)
                    return ""

                const names = root.levelsService.externalDisplays.map(d => d.name || "External monitor")
                return "External monitors: " + names.join(", ") + "."
            }
        }

        SettingsHint {
            settings: root.settings
            visible: !root.brightnessUsable && root.unreachableScreens.length === 0
            text: root.levelsService !== null
                ? "Brightness control is not available. It needs brightnessctl for a laptop screen, or ddcutil for an external monitor."
                : "Brightness control is not available in this window."
        }

        Repeater {
            model: root.unreachableScreens

            delegate: SettingsHint {
                required property var modelData

                settings: root.settings
                text: root.screenName(modelData.output) + ": " + modelData.reason
            }
        }

        SettingsMovedLink {
            settings: root.settings
            visible: root.preferences !== null
            name: "Night light"
            page: "accessibility"
            tab: "colour"
            target: "Turn on night light"
        }

        SettingsHint {
            settings: root.settings
            size: 10
            text: root.settings.hyprlandOurs ? "Display changes are applied at once, and Hyprland loads them itself, also when DynoShell does not run."
                : "Display changes are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and again after a reload while DynoShell runs. To keep them without DynoShell running, add  pcall(dofile, \"" + root.configDirectory + "/monitors.lua\")  to hyprland.lua, after your own monitor lines (pcall keeps a missing file from breaking the config)."
        }
    }
}
