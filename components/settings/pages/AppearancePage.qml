import QtQuick
import "../../layout"
import ".."
import "../../theme/PaletteCatalog.js" as PaletteCatalog
import "../../theme/AccentGenerator.js" as AccentGenerator
import "../../theme/ShadowStyles.js" as ShadowStyles
import "../../data/OsLogoCatalog.js" as OsLogoCatalog

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "colours", label: "Colours" }, { id: "surfaces", label: "Surfaces & media" }, { id: "glass", label: "Glass" }, { id: "identity", label: "Island identity" }, { id: "motion", label: "Motion" }, { id: "shadows", label: "Shadows" }]
    property string currentTab: "colours"

    // Speed and preset only matter while animations play (Motion tab).
    readonly property bool motionOn: root.preferences.animationsEnabled && !root.preferences.reducedMotion

    readonly property var motionPresets: [
        { id: "snappy", label: "Snappy", icon: "speed" },
        { id: "smooth", label: "Smooth", icon: "wind" },
        { id: "gentle-spring", label: "Gentle spring", icon: "leaf" }
    ]

    // The theme under the pointer (its name is shown while hovering).
    property string hoveredTheme: ""

    readonly property string chosenTheme: root.preferences.accentThemeId

    SettingsChoice {
        settings: root.settings

        title: "Appearance mode"
        description: "Dark or light surfaces for the Island, popups and this window."
        icon: "palette"

        options: [
            { value: "dark", label: "Dark", icon: "moon" },
            { value: "light", label: "Light", icon: "sun" }
        ]
        value: root.preferences.appearanceMode

        onValueEdited: next => root.preferences.appearanceMode = next
    }

    SettingsTabPane {
        tab: "colours"

        SettingsTabIntro {
            settings: root.settings
            text: "The accent is the colour of switches, sliders, highlights and the Island's accents. Every theme is checked for readable text in dark and light mode."
        }

        // Caption with the name of the chosen (or hovered) theme. The text
        // "Accent theme" is what Settings search scrolls to.
        Row {
            spacing: 8

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Accent theme"
                color: root.settings.popupColors.common.text
                font.pixelSize: root.settings.textSize(12)
                font.weight: Font.Medium
            }

            Text {
                objectName: "accentThemeName"

                textFormat: Text.PlainText
                font.family: root.settings.fontFamily

                text: PaletteCatalog.themeLabel(root.hoveredTheme !== "" ? root.hoveredTheme : root.chosenTheme)

                color: root.settings.popupColors.common.secondaryText
                font.pixelSize: root.settings.textSize(12)
                font.weight: root.settings.normalFontWeight
            }
        }

        // One round swatch per theme, grouped by colour family.
        component ThemeSwatch: Item {
            id: swatch

            required property string themeId
            property string label: PaletteCatalog.themeLabel(themeId)

            readonly property bool chosen: root.chosenTheme === swatch.themeId

            // The theme's own accent with the current options and mode.
            readonly property color swatchColor:
                PaletteCatalog.getPalette(
                    PaletteCatalog.themeKey(swatch.themeId, { accent: root.preferences.customAccentColor }),
                    root.preferences.appearanceMode
                ).primary

            width: 34
            height: 34

            Accessible.role: Accessible.RadioButton
            Accessible.name: swatch.label
            Accessible.checked: swatch.chosen

            Rectangle {
                anchors.fill: parent

                radius: width / 2
                color: "transparent"

                border.width: swatch.chosen ? 2 : swatchArea.containsMouse ? 1 : 0
                border.color: root.settings.popupColors.common.accent
            }

            Rectangle {
                anchors.centerIn: parent

                width: swatch.chosen ? 24 : swatchArea.containsMouse ? 28 : 26
                height: width
                radius: width / 2

                color: swatch.swatchColor

                Behavior on width {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 120 }
                }

                AdaptiveIcon {
                    anchors.centerIn: parent

                    width: 12
                    height: 12
                    visible: swatch.chosen

                    settings: root.settings
                    source: root.settings.settingsIconSource("check")
                    tintColor: Qt.color(swatch.swatchColor).hslLightness > 0.55 ? "#101114" : "#FFFFFF"
                }
            }

            MouseArea {
                id: swatchArea

                anchors.fill: parent

                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onContainsMouseChanged: {
                    if (swatchArea.containsMouse)
                        root.hoveredTheme = swatch.themeId
                    else if (root.hoveredTheme === swatch.themeId)
                        root.hoveredTheme = ""
                }

                onClicked: root.preferences.accentThemeId = swatch.themeId
            }
        }

        Column {
            objectName: "themeFamilies"

            width: parent.width
            spacing: 10

            Repeater {
                model: PaletteCatalog.getFamilies()

                delegate: Column {
                    id: familyBlock

                    required property var modelData

                    width: parent.width
                    spacing: 4

                    Text {
                        textFormat: Text.PlainText
                        font.family: root.settings.fontFamily
                        text: familyBlock.modelData.label
                        color: root.settings.popupColors.common.secondaryText
                        font.pixelSize: root.settings.textSize(10)
                        font.weight: root.settings.normalFontWeight
                    }

                    Flow {
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: PaletteCatalog.themesIn(familyBlock.modelData.id)

                            delegate: ThemeSwatch {
                                required property var modelData

                                themeId: modelData.id
                                label: modelData.label
                            }
                        }
                    }
                }
            }

            // The person's own colour (set below).
            Column {
                width: parent.width
                spacing: 4

                Text {
                    textFormat: Text.PlainText
                    font.family: root.settings.fontFamily
                    text: "Your colour"
                    color: root.settings.popupColors.common.secondaryText
                    font.pixelSize: root.settings.textSize(10)
                    font.weight: root.settings.normalFontWeight
                }

                ThemeSwatch {
                    objectName: "customSwatch"
                    themeId: PaletteCatalog.CUSTOM_ID
                }
            }
        }

        Flow {
            width: parent.width
            spacing: 8

            // Any other theme, chosen at random.
            SettingsButton {
                objectName: "surpriseButton"

                settings: root.settings
                label: "Surprise me"
                icon: "repeat"

                onClicked: {
                    const list = PaletteCatalog.getThemeList().filter(t => t.id !== root.chosenTheme)

                    root.preferences.accentThemeId = list[Math.floor(Math.random() * list.length)].id
                }
            }
        }

        SettingsTextField {
            id: customField

            settings: root.settings

            title: "Custom colour"
            icon: "palette"
            description: "Any colour as #RRGGBB, for example #FF6F61. DynoShell builds a readable theme from its hue, so very dark or very light colours work too."
            placeholder: PaletteCatalog.DEFAULT_CUSTOM_ACCENT
            maximumLength: 7
            value: root.preferences.customAccentColor
            onValueChanged: customField.problem = ""

            problem: ""

            onValueEdited: nextValue => {
                const text = String(nextValue).trim()
                const hex = text.indexOf("#") === 0 ? text : "#" + text

                if (!/^#[0-9A-Fa-f]{6}$/.test(hex)) {
                    customField.problem = "Use six hexadecimal digits, for example #FF6F61."
                    return
                }

                customField.problem = ""
                root.preferences.customAccentColor = hex.toUpperCase()
                root.preferences.accentThemeId = PaletteCatalog.CUSTOM_ID
            }
        }

        // Hue of the custom colour, for people who do not think in hex.
        SettingsSlider {

            settings: root.settings

            title: "Custom colour hue"
            icon: "palette"
            description: "Turns the custom colour around the colour wheel and uses it."
            minimum: 0
            maximum: 359
            unit: "°"
            value: Math.round(AccentGenerator.hexToOklch(root.preferences.customAccentColor) !== null
                ? AccentGenerator.hexToOklch(root.preferences.customAccentColor).h
                : 0)

            onValueEdited: nextValue => {
                root.preferences.customAccentColor = AccentGenerator.oklchToHex(0.66, 0.16, nextValue)
                root.preferences.accentThemeId = PaletteCatalog.CUSTOM_ID
            }
        }
    }

    SettingsTabPane {
        tab: "surfaces"

        SettingsSection {
            settings: root.settings
            heading: "Surfaces"
            description: "How the backgrounds of the Island, popups and this window look."
            icon: "layers"
        }

        SettingsChoice {
            settings: root.settings

            title: "Surface tint"
            icon: "opacity"
            description: "Mixes a little of the accent into the backgrounds and outlines."

            options: [
                { value: "none", label: "None" },
                { value: "subtle", label: "Subtle" },
                { value: "strong", label: "Strong" }
            ]
            value: root.preferences.surfaceTint

            onValueEdited: next => root.preferences.surfaceTint = next
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Text contrast"
            page: "accessibility"
            tab: "vision"
            target: "Text contrast"
        }

        SettingsChoice {
            settings: root.settings

            title: "Dark surfaces"
            icon: "moon"
            description: "Black suits OLED screens and matches the hardware notch look; graphite is a softer dark grey. Light mode is not affected."

            options: [
                { value: "black", label: "Black" },
                { value: "graphite", label: "Graphite" }
            ]
            value: root.preferences.darkSurfaceStyle

            onValueEdited: next => root.preferences.darkSurfaceStyle = next
        }

        SettingsToggle {
            settings: root.settings

            title: "Outline around surfaces"
            icon: "shadow"
            description: "A thin line around the Island and its pills. It keeps them apart from a dark wallpaper or a black screen edge."

            value: root.preferences.surfaceOutlineEnabled

            onValueEdited: value =>
                root.preferences.surfaceOutlineEnabled = value
        }

        SettingsSlider {
            settings: root.settings

            enabled: root.preferences.surfaceOutlineEnabled

            title: "Outline width"
            icon: "size"
            value: root.preferences.surfaceOutlineWidth
            minimum: 0.5
            maximum: 2
            stepSize: 0.5
            decimals: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.surfaceOutlineWidth = value
        }

        SettingsSection {
            settings: root.settings
            heading: "Media colours"
            icon: "media"
        }

        SettingsToggle {
            settings: root.settings

            title: "Colours from the artwork"
            icon: "artwork"
            description: "While a track is playing, the system accent follows the colour of its cover. It returns to your accent theme when nothing plays."

            value: root.preferences.mediaAccentEnabled

            onValueEdited: value =>
                root.preferences.mediaAccentEnabled = value
        }
    }

    SettingsTabPane {
        tab: "glass"

        GlassOptions {
            settings: root.settings
            preferences: root.preferences
        }
    }

    SettingsTabPane {
        tab: "identity"

        // A long list of systems: a dropdown with each logo instead of a grid of
        // every logo on the page.
        SettingsDropdown {
            settings: root.settings

            title: "Operating System Logo"
            description: "The logo shown on the DynoShell island."
            icon: "logo"

            maxListHeight: 340

            options: OsLogoCatalog.entries.map(entry => ({
                value: entry.id,
                label: entry.label,
                icon: root.settings.osLogoSourceFor(entry.id),
                tint: true
            }))
            value: OsLogoCatalog.canonicalId(root.preferences.osLogoId)

            onValueEdited: next => root.preferences.osLogoId = next
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Interface font"
            page: "accessibility"
            tab: "vision"
            target: "Interface font"
        }
    }

    SettingsTabPane {
        tab: "motion"

        PageStage {
            settings: root.settings
            mode: "motion"
            speed: root.preferences.motionSpeed
            reduced: root.preferences.reducedMotion
        }

        SettingsToggle {
            settings: root.settings
            title: "Enable animations"
            icon: "animation"
            description: "Enable animated transitions throughout the shell."

            value: root.preferences.animationsEnabled

            onValueEdited: value =>
                root.preferences.animationsEnabled = value
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Reduced motion"
            page: "accessibility"
            tab: "motion"
            target: "Reduced motion"
        }

        SettingsToggle {
            settings: root.settings
            title: "Low resource mode"
            icon: "leaf"
            description: "Reduce visual effects and animation workload."

            value: root.preferences.lowResourceMode

            onValueEdited: value =>
                root.preferences.lowResourceMode = value
        }

        SettingsSlider {
            settings: root.settings

            title: "Animation speed"
            icon: "speed"
            enabled: root.motionOn

            value: root.preferences.motionSpeed

            minimum: 0.5
            maximum: 2.0
            stepSize: 0.05
            decimals: 2
            unit: "×"

            onValueEdited: value =>
                root.preferences.motionSpeed = value
        }

        SettingsChoice {
            settings: root.settings

            title: "Motion preset"
            description: "How movements start and settle."
            icon: "animation"

            enabled: root.motionOn
            opacity: enabled ? 1 : 0.45

            options: root.motionPresets.map(preset => ({
                value: preset.id,
                label: preset.label,
                icon: preset.icon
            }))
            value: root.preferences.motionPreset

            onValueEdited: next => root.preferences.motionPreset = next
        }

        // Older settings files can hold a preset that has no button here.
        SettingsHint {
            settings: root.settings
            size: 10
            visible: !root.motionPresets.some(preset => preset.id === root.preferences.motionPreset)
            text: root.preferences.motionPreset === "reduced-motion"
                ? "The current preset turns animations off. Pick a preset above to turn them back on."
                : "The current preset is \"" + root.preferences.motionPreset + "\". Pick a preset above to change it."
        }
    }

    SettingsTabPane {
        tab: "shadows"

        PageStage {
            settings: root.settings
            mode: "shadows"
            on: root.preferences.shadowEnabled
            shadowOpacity: root.preferences.shadowOpacity
            shadowBlur: root.preferences.shadowBlur / 48
            shadowOffsetX: root.preferences.shadowOffsetX / 2
            shadowOffsetY: root.preferences.shadowOffsetY / 2
            shadowColour: root.settings.shadowSettings.baseColor
        }

        SettingsToggle {
            settings: root.settings

            title: "Enable shadows"
            icon: "shadow"
            description: "Control shadows across all shared surfaces."

            value: root.preferences.shadowEnabled

            onValueEdited: value =>
                root.preferences.shadowEnabled = value
        }

        SettingsColour {
            settings: root.settings
            enabled: root.preferences.shadowEnabled

            title: "Shadow colour"
            tintable: true
            value: root.preferences.shadowColor

            onValueEdited: value =>
                root.preferences.shadowColor = value
        }

        SettingsChoice {
            settings: root.settings
            enabled: root.preferences.shadowEnabled

            title: "Shadow style"
            icon: "layers"
            description: "A ready-made shape. The sliders below change it further."
            dropdown: false
            options: ShadowStyles.STYLES.map(style => ({ value: style.id, label: style.label }))
            value: ShadowStyles.styleOf(root.preferences)

            onValueEdited: value =>
                ShadowStyles.apply(value, root.preferences)
        }

        SettingsMovedLink {
            settings: root.settings
            name: "The shadow of app windows"
            verb: "is set in"
            page: "windowlook"
            tab: "shadow"
            target: "Window shadow colour"
        }

        SettingsSlider {
            settings: root.settings
            enabled: root.preferences.shadowEnabled

            title: "Opacity"
            icon: "opacity"
            value: root.preferences.shadowOpacity

            minimum: 0
            maximum: 1
            stepSize: 0.01
            decimals: 2

            onValueEdited: value =>
                root.preferences.shadowOpacity = value
        }

        SettingsSlider {
            settings: root.settings
            enabled: root.preferences.shadowEnabled

            title: "Blur"
            icon: "shadow"
            value: root.preferences.shadowBlur

            minimum: 0
            maximum: 48
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.shadowBlur = value
        }

        // Fine shape and position, folded away: most people only change the
        // strength and blur.
        SettingsExpander {
            settings: root.settings

            title: "Shape and position"
            description: "Spread and offset of the shadow."
            icon: "layers"

            enabled: root.preferences.shadowEnabled

            SettingsSlider {
                settings: root.settings
                enabled: root.preferences.shadowEnabled

                title: "Spread"
                icon: "size"
                value: root.preferences.shadowSpread

                minimum: 0
                maximum: 16
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.shadowSpread = value
            }

            SettingsSlider {
                settings: root.settings
                enabled: root.preferences.shadowEnabled

                title: "Horizontal offset"
                icon: "swap"
                value: root.preferences.shadowOffsetX

                minimum: -24
                maximum: 24
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.shadowOffsetX = value
            }

            SettingsSlider {
                settings: root.settings
                enabled: root.preferences.shadowEnabled

                title: "Vertical offset"
                icon: "spacing"
                value: root.preferences.shadowOffsetY

                minimum: -24
                maximum: 24
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.shadowOffsetY = value
            }
        }
    }
}
