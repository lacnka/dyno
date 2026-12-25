import QtQuick
import ".."
import "../../data/TimeWindow.js" as TimeWindow

// Settings > Accessibility (R53): everything that makes the shell easier to
// see, hear and use, in one place. Options that used to be spread over other
// pages live here now; their old places show a "has moved" link.
//
//   Vision        zoom, text size and weight, contrast, font, cursor
//   Colour        colour filters (a screen shader) and night light
//   Hearing       the Island flashes for notifications, speaker balance
//   Typing        key repeat; links to the mouse and popup timings
//   Motion        reduced motion
//
// Hyprland options are sent through InputOptionsManager, only when changed.
Column {
    id: root

    required property var settings

    property var preferences: null
    property var inputOptionsManager: null
    property var nightLight: null
    property var audioService: null

    width: parent ? parent.width : 400
    spacing: 14

    readonly property var tabs: [{ id: "vision", label: "Vision" }, { id: "colour", label: "Colour & light" }, { id: "hearing", label: "Hearing" }, { id: "typing", label: "Typing" }, { id: "motion", label: "Motion" }]
    property string currentTab: "vision"

    readonly property var colors: root.settings.popupColors.common
    readonly property bool hasPrefs: root.preferences !== null
    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property var effective: root.hasOptions ? root.inputOptionsManager.effective : ({})
    readonly property var values: root.hasOptions ? root.inputOptionsManager.values : ({})
    readonly property bool nightOn: root.hasPrefs && root.preferences.nightLightEnabled

    readonly property var currentOutput:
        root.audioService !== null && root.audioService.available === true ? root.audioService.currentOutput : null

    function number(source, key, fallback) {
        const v = source[key]
        return typeof v === "number" ? v : fallback
    }

    // The words under the status of the last Hyprland change.
    component StatusLine: Text {
        visible: root.hasOptions && root.inputOptionsManager.status.length > 0

        width: parent ? parent.width : 400
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasOptions ? root.inputOptionsManager.status : ""

        color:
            root.hasOptions && root.inputOptionsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight

        readonly property bool boxedByItself: true
    }

    // =================================
    // VISION
    // =================================

    SettingsTabPane {
        tab: "vision"

        AccessibilityStage {
            settings: root.settings
            mode: "vision"
            textScale: root.settings.textScale
            boldText: root.settings.boldText
            highContrast: root.hasPrefs && root.preferences.contrastLevel === "high"
            cursorScale: root.hasOptions ? root.inputOptionsManager.cursorNow.size / 24 : 1
            zoom: root.number(root.effective, "zoomFactor", 1)
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Zoom"
            icon: "search"
            description: "The screen is magnified around the cursor."
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsSlider {
                settings: root.settings

                title: "Screen zoom"
                icon: "search"
                description: "1 is no zoom. Changes at once."
                value: root.number(root.effective, "zoomFactor", 1)
                minimum: 1
                maximum: 5
                stepSize: 0.25
                unit: "×"

                onValueEdited: next => root.inputOptionsManager.setOption("zoomFactor", Math.round(next * 4) / 4)
            }

            SettingsSlider {
                settings: root.settings

                title: "Shortcut zoom level"
                icon: "size"
                description: "How far the \"Zoom the screen\" shortcut zooms in. Pressed again, it zooms back out."
                value: root.number(root.values, "zoomLevel", 2)
                minimum: 1.5
                maximum: 5
                stepSize: 0.5
                unit: "×"

                onValueEdited: next => root.inputOptionsManager.setOption("zoomLevel", Math.round(next * 2) / 2)
            }

            SettingsToggle {
                settings: root.settings

                title: "Keep the cursor centred"
                icon: "cursor"
                description: "The zoomed picture moves with the cursor instead of only at the edges."
                value: root.effective.zoomRigid === true

                onValueEdited: next => root.inputOptionsManager.setOption("zoomRigid", next)
            }
        }

        SettingsMovedLink {
            visible: root.hasOptions
            settings: root.settings
            name: "Zoom the screen"
            verb: "gets a shortcut in"
            page: "keyboard"
            tab: "shortcuts"
            target: "Zoom the screen"
        }

        SettingsSection {
            visible: root.hasPrefs
            settings: root.settings
            heading: "Text"
            icon: "text"
            description: "Larger and bold text apply to this window and the Island's clock."
        }

        Column {
            visible: root.hasPrefs
            width: parent.width

            SettingsSlider {
                settings: root.settings

                title: "Larger text"
                icon: "text"
                description: "Text size in this window."
                value: root.hasPrefs ? Math.round(root.preferences.textScale * 100) : 100
                minimum: 100
                maximum: 130
                stepSize: 5
                unit: " %"

                onValueEdited: next => root.preferences.textScale = Math.round(next / 5) * 5 / 100
            }

            SettingsToggle {
                settings: root.settings

                title: "Bold text"
                icon: "text"
                description: "Thin text becomes a little heavier."
                value: root.hasPrefs && root.preferences.boldText

                onValueEdited: next => root.preferences.boldText = next
            }

            SettingsChoice {
                settings: root.settings

                title: "Text contrast"
                icon: "eye"
                description: "High makes text, secondary text and outlines stronger."

                options: [
                    { value: "standard", label: "Standard" },
                    { value: "high", label: "High" }
                ]
                value: root.hasPrefs ? root.preferences.contrastLevel : "standard"

                onValueEdited: next => root.preferences.contrastLevel = next
            }

            // Every installed family once, without hidden (dot) names; the list
            // is read when the page is built, not kept up to date.
            SettingsDropdown {
                id: fontDropdown

                settings: root.settings

                title: "Interface font"
                description: "The font of the Island, its popups and this window. Type a few letters to jump in the list."
                icon: "text"

                maxListHeight: 340

                readonly property var families: {
                    const seen = {}
                    return Qt.fontFamilies().filter(name => {
                        if (name === "" || name[0] === "." || seen[name])
                            return false
                        seen[name] = true
                        return true
                    })
                }

                options: [{ value: "", label: "System default" }]
                    .concat(fontDropdown.families.map(name => ({ value: name, label: name })))
                value: root.hasPrefs ? root.preferences.interfaceFont : ""

                onValueEdited: next => root.preferences.interfaceFont = next
            }
        }

        // A sample in the chosen font, as the Island would show it.
        Rectangle {
            visible: root.hasPrefs

            readonly property bool boxedByItself: true

            width: parent ? parent.width : 400
            height: sample.implicitHeight + 28
            radius: 16
            color: root.colors.surfaceContainer
            border.width: 1
            border.color: root.colors.outlineVariant

            Column {
                id: sample

                x: 18
                y: 14
                width: parent.width - 36
                spacing: 4

                Text {
                    textFormat: Text.PlainText
                    text: "12.59  Sun 21 Dec"
                    color: root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: 22
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    text: "The quick brown fox jumps over the lazy dog. 0123456789"
                    elide: Text.ElideRight
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(13)
                    font.weight: root.settings.normalFontWeight
                }
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Cursor"
            icon: "cursor"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsSlider {
                settings: root.settings

                title: "Cursor size"
                icon: "cursor"
                description: "Changes at once. 24 is the usual size; larger is easier to see."
                value: root.hasOptions ? root.inputOptionsManager.cursorNow.size : 24
                minimum: 12
                maximum: 96
                stepSize: 4
                unit: " px"

                onValueEdited: next => root.inputOptionsManager.setOption("cursorSize", next)
            }

            SettingsToggle {
                settings: root.settings

                title: "Hide the cursor while typing"
                icon: "keyboard"
                description: "It comes back as soon as the mouse moves."
                value: root.effective.cursorHideOnKey === true

                onValueEdited: next => root.inputOptionsManager.setOption("cursorHideOnKey", next)
            }

            SettingsSlider {
                settings: root.settings

                title: "Hide when not moved"
                icon: "timer"
                description: "Seconds without movement before the cursor hides. 0 never hides it."
                value: root.number(root.effective, "cursorHideAfter", 0)
                minimum: 0
                maximum: 20
                stepSize: 1
                unit: " s"

                onValueEdited: next => root.inputOptionsManager.setOption("cursorHideAfter", next)
            }
        }

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings

            label: "Find my cursor now"
            icon: "search"

            onClicked: root.inputOptionsManager.findCursor()
        }

        SettingsMovedLink {
            visible: root.hasOptions
            settings: root.settings
            name: "The cursor theme"
            verb: "is chosen in"
            page: "pointer"
            tab: "cursor"
        }

        StatusLine {}
    }

    // =================================
    // COLOUR & LIGHT
    // =================================

    SettingsTabPane {
        tab: "colour"

        AccessibilityStage {
            settings: root.settings
            mode: "colour"
            filter: root.values.colourFilter !== undefined ? root.values.colourFilter : "off"
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Colour filters"
            icon: "palette"
            description: "Changes the colours of the whole screen. The picture shows the same colours before and after."
        }

        SettingsDropdown {
            visible: root.hasOptions
            settings: root.settings

            title: "Colour filter"
            icon: "palette"

            options: [
                { value: "off", label: "Off" },
                { value: "greyscale", label: "Greyscale" },
                { value: "invert", label: "Inverted colours" },
                { value: "protan", label: "Red-green (protanopia)" },
                { value: "deutan", label: "Green-red (deuteranopia)" },
                { value: "tritan", label: "Blue-yellow (tritanopia)" }
            ]
            value: root.values.colourFilter !== undefined ? root.values.colourFilter : "off"

            onValueEdited: next => {
                if (next === "off")
                    root.inputOptionsManager.resetOption("colourFilter")
                else
                    root.inputOptionsManager.setOption("colourFilter", next)
            }
        }

        StatusLine {}

        SettingsSection {
            settings: root.settings
            visible: root.hasPrefs
            heading: "Night light"
            description: "A warmer screen in the evening is easier on the eyes. Uses hyprsunset."
            icon: "moon"
        }

        Column {
            visible: root.hasPrefs
            width: parent.width

            SettingsToggle {
                settings: root.settings

                title: "Turn on night light"
                icon: "moon"

                value: root.nightOn

                onValueEdited: on => root.preferences.nightLightEnabled = on
            }

            SettingsChoice {
                settings: root.settings
                enabled: root.nightOn

                title: "Night light schedule"
                icon: "clock"

                options: [{ value: "always", label: "Always on" }, { value: "schedule", label: "From – to" }]
                value: root.hasPrefs ? root.preferences.nightLightMode : "always"

                onValueEdited: next => root.preferences.nightLightMode = next
            }

            SettingsTextField {
                settings: root.settings
                enabled: root.nightOn && root.preferences.nightLightMode === "schedule"

                title: "Night light turns on at"
                icon: "moon"
                description: "24-hour time, e.g. 20:00."
                placeholder: "20:00"
                maximumLength: 5

                value: root.hasPrefs ? root.preferences.nightLightFrom : ""
                // What was typed, not what is stored, decides the message (R67: a bad time vanished unexplained).
                property string typedProblem: ""
                problem: typedProblem

                onValueEdited: next => {
                    const t = TimeWindow.normal(next)
                    typedProblem = t === "" ? "Use HH:MM, e.g. 20:00." : ""
                    if (t !== "") root.preferences.nightLightFrom = t
                }
            }

            SettingsTextField {
                settings: root.settings
                enabled: root.nightOn && root.preferences.nightLightMode === "schedule"

                title: "Night light turns off at"
                icon: "sun"
                description: "If this is earlier than the start, the night light stays on past midnight."
                placeholder: "07:00"
                maximumLength: 5

                value: root.hasPrefs ? root.preferences.nightLightTo : ""
                property string typedProblem: ""
                problem: typedProblem

                onValueEdited: next => {
                    const t = TimeWindow.normal(next)
                    typedProblem = t === "" ? "Use HH:MM, e.g. 07:00." : ""
                    if (t !== "") root.preferences.nightLightTo = t
                }
            }

            SettingsSlider {
                settings: root.settings
                enabled: root.nightOn

                title: "Warmth"
                icon: "thermometer"
                description: "Lower is warmer (more orange). 6500 K is no change."

                value: root.hasPrefs ? root.preferences.nightLightTemperature : 4000
                minimum: 1500
                maximum: 6500
                stepSize: 100
                unit: " K"

                onValueEdited: value => root.preferences.nightLightTemperature = Math.round(value / 100) * 100
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.nightLight !== null && root.nightLight.problem !== ""
            text: root.nightLight ? root.nightLight.problem : ""
            color: root.colors.error
        }
    }

    // =================================
    // HEARING
    // =================================

    SettingsTabPane {
        tab: "hearing"

        AccessibilityStage {
            settings: root.settings
            mode: "hearing"
            flash: root.settings.visualAlert
            balance: root.currentOutput !== null ? root.currentOutput.balance : 0
        }

        SettingsSection {
            visible: root.hasPrefs
            settings: root.settings
            heading: "See sounds"
            icon: "notifications"
        }

        SettingsToggle {
            visible: root.hasPrefs
            settings: root.settings

            title: "Flash the Island for notifications"
            icon: "notifications"
            description: "The Island's edge blinks twice when a notification arrives, so it is not missed without sound."
            value: root.hasPrefs && root.preferences.visualAlert

            onValueEdited: next => root.preferences.visualAlert = next
        }

        SettingsSection {
            visible: root.currentOutput !== null
            settings: root.settings
            heading: "Speakers"
            icon: "sound"
        }

        SettingsSlider {
            settings: root.settings
            visible: root.currentOutput !== null && root.currentOutput.stereo && !root.currentOutput.dummy

            title: "Balance"
            icon: "balance"
            description: "Left or right. 0 plays both sides equally."

            value: root.currentOutput ? Math.round(root.currentOutput.balance * 100) : 0

            minimum: -100
            maximum: 100
            stepSize: 5
            unit: ""

            onValueEdited: value => root.audioService.setOutputBalance(Math.round(value) / 100)
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Volume and the output device"
            verb: "are set in"
            page: "sound"
        }
    }

    // =================================
    // TYPING
    // =================================

    SettingsTabPane {
        tab: "typing"

        AccessibilityStage {
            settings: root.settings
            mode: "motor"
            repeatRate: root.number(root.effective, "repeatRate", 25)
            repeatDelay: root.number(root.effective, "repeatDelay", 600)
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Key repeat"
            icon: "repeat"
            description: "A longer delay keeps a slow press from typing a letter twice."
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsSlider {
                settings: root.settings

                title: "Repeat rate"
                icon: "repeat"
                description: "How many characters per second appear while a key is held."

                value: root.number(root.effective, "repeatRate", 25)
                minimum: 1
                maximum: 100
                stepSize: 1
                unit: " /s"

                onValueEdited: next => root.inputOptionsManager.setOption("repeatRate", next)
            }

            SettingsSlider {
                settings: root.settings

                title: "Repeat delay"
                icon: "timer"
                description: "How long a key is held before it starts repeating."

                value: root.number(root.effective, "repeatDelay", 600)
                minimum: 100
                maximum: 1000
                stepSize: 50
                unit: " ms"

                onValueEdited: next => root.inputOptionsManager.setOption("repeatDelay", next)
            }
        }

        StatusLine {}

        SettingsMovedLink {
            settings: root.settings
            name: "How long popups wait before closing"
            verb: "is set in"
            page: "island"
            tab: "popups"
            target: "Close delay"
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Mouse speed and tap to click"
            verb: "are set in"
            page: "pointer"
        }
    }

    // =================================
    // MOTION
    // =================================

    SettingsTabPane {
        tab: "motion"

        AccessibilityStage {
            settings: root.settings
            mode: "motion"
            reducedMotion: root.hasPrefs && root.preferences.reducedMotion
        }

        SettingsToggle {
            visible: root.hasPrefs
            settings: root.settings
            title: "Reduced motion"
            icon: "eye"
            description: "Minimize animated movement: things fade instead of sliding."

            value: root.hasPrefs && root.preferences.reducedMotion

            onValueEdited: value => root.preferences.reducedMotion = value
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Animation speed and style"
            verb: "are set in"
            page: "appearance"
            tab: "motion"
        }
    }
}
