import QtQuick
import "../theme/Glass.js" as Glass

// The Glass tab of Settings > Appearance (R76): the Island, its pills, popups
// and menus as panes of liquid glass, with ready-made looks to start from.
Column {
    id: root

    required property var settings
    required property var preferences

    readonly property var glass: root.settings.glass
    readonly property bool wanted: root.preferences.glassEnabled

    // The ready-made look that is on, or "" for an own one.
    readonly property string look: Glass.currentLook(root.preferences)
    readonly property var ownLook: Glass.parseLook(root.preferences.glassOwnLook)

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    // Puts on a look. An own one is kept, to come back to.
    function putLook(values) {
        if (root.look === "")
            root.preferences.glassOwnLook = Glass.lookText(root.preferences)

        for (const key in values)
            root.preferences[key] = values[key]

        root.preferences.glassEnabled = true
    }

    width: parent ? parent.width : 400
    spacing: 14

    component Slide: SettingsSlider {
        id: slide

        // The preference it sets.
        required property string key

        settings: root.settings
        enabled: root.wanted
        minimum: 0
        maximum: 100
        stepSize: 5
        unit: " %"
        value: root.preferences[slide.key]

        onValueEdited: next => root.preferences[slide.key] = next
    }

    component Switch: SettingsToggle {
        id: toggle

        required property string key

        settings: root.settings
        enabled: root.wanted
        value: root.preferences[toggle.key]

        onValueEdited: next => root.preferences[toggle.key] = next
    }

    component Tile: PictureTile {
        id: tile

        required property var look

        width: Math.floor((looks.width - looks.spacing * (looks.perRow - 1)) / looks.perRow)
        settings: root.settings

        onPicked: root.putLook(tile.look)

        GlassPicture {
            anchors.fill: parent
            settings: root.settings
            look: Object.assign({ glassEnabled: true }, tile.look)
        }
    }

    GlassPicture {
        id: stage

        readonly property bool boxedByItself: true
        readonly property bool skippedBySearch: true

        width: parent.width
        height: 216
        radius: 18
        big: true
        settings: root.settings
        look: root.preferences
    }

    Column {
        width: parent.width

        SettingsToggle {
            settings: root.settings

            title: "Liquid glass"
            icon: "layers"
            description: "The Island, its pills, popups and menus as panes of glass over your desktop. This window and the weather stay solid. More work for the graphics card."

            value: root.preferences.glassEnabled

            onValueEdited: next => root.preferences.glassEnabled = next
        }
    }

    SettingsHint {
        settings: root.settings

        visible: text !== ""
        text: !root.wanted || root.glass.on ? ""
            : root.glass.highContrast ? "Everything stays solid while Text contrast is High (Accessibility)."
            : root.glass.lowResource ? "Everything stays solid while Low resource mode is on (Accessibility)."
            : root.glass.resting ? "Everything stays solid until the computer is plugged in again."
            : "Everything stays solid while Hyprland does not blur: turn on Blur behind windows in Window Look, or wait until Gaming or Power saver ends."
    }

    // =================================
    // LOOKS
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Ready-made glass"
        icon: "appearance"
        description: "One click sets everything under it. Change what you like from there."
    }

    Flow {
        id: looks

        // As many equal tiles as fit, so the right edge lines up.
        readonly property int perRow: Math.max(2, Math.floor((looks.width + looks.spacing) / 166))

        // Pictures between the cards, not a row in one.
        readonly property bool boxedByItself: true

        width: parent.width
        spacing: 8

        Repeater {
            model: Glass.LOOKS

            Tile {
                required property var modelData

                look: Glass.lookValues(modelData.id)
                name: modelData.label
                words: modelData.help
                selected: root.wanted && root.look === modelData.id
            }
        }

        Tile {
            visible: root.look === "" || root.ownLook !== null
            look: root.look === "" ? Glass.lookOf(root.preferences) : root.ownLook || Glass.DEFAULTS
            name: "Yours"
            words: root.look === "" ? "What you have set yourself." : "What you had set yourself."
            selected: root.wanted && root.look === ""
        }
    }

    // =================================
    // WHERE
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Where"
        icon: "island"
        description: "The Island itself is always glass. The others can stay solid."
    }

    Column {
        width: parent.width

        Switch {
            key: "glassPopups"
            title: "Glass popups"
            icon: "popups"
            description: "Control Centre, calendar, notifications and the others."
        }

        Switch {
            key: "glassPills"
            title: "Glass pills"
            icon: "hud"
            description: "The pills beside the Island: workspaces, tray, waveform and notifications."
        }

        Switch {
            key: "glassMenus"
            title: "Glass menus"
            icon: "apps"
            description: "The menus of tray icons and windows."
        }
    }

    // =================================
    // THE PANE
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "The pane"
        icon: "opacity"
    }

    Column {
        width: parent.width

        Slide {
            key: "glassClearness"
            title: "How clear the glass is"
            icon: "eye"
            description: "The Island and its pills."
        }

        Slide {
            key: "glassPopupClearness"
            enabled: root.wanted && (root.preferences.glassPopups || root.preferences.glassMenus)
            title: "How clear popups are"
            icon: "popups"
            description: "Popups and menus, which have more to read."
        }

        Switch {
            key: "glassReadable"
            title: "Keep text readable"
            icon: "text"
            description: "The glass gets no clearer than its text needs over the brightest and the darkest desktop."
        }

        SettingsColour {
            settings: root.settings
            enabled: root.wanted
            title: "Colour in the glass"
            tintable: true
            value: root.preferences.glassColour
            onValueEdited: next => {
                root.preferences.glassColour = next
                if (root.preferences.glassColourStrength === 0)
                    root.preferences.glassColourStrength = 50
            }
        }

        Slide {
            key: "glassColourStrength"
            title: "How much colour"
            icon: "palette"
        }

        Slide {
            key: "glassGrain"
            title: "Grain"
            icon: "grip"
            description: "Fine specks, as on frosted glass."
        }
    }

    SettingsHint {
        settings: root.settings

        visible: root.glass.held
        text: "Now held at " + Math.round((Glass.MOST - root.glass.least) / (Glass.MOST - Glass.LEAST) * 100) + " % so that text can be read. Turn off Keep text readable for clearer glass."
    }

    // =================================
    // THE RIM
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "The rim"
        icon: "brightness"
        description: "Light that catches the edge is what makes it look like glass."
    }

    Column {
        width: parent.width

        Slide {
            key: "glassLight"
            title: "Light on the rim"
            icon: "brightness"
        }

        Slide {
            key: "glassLightAngle"
            enabled: root.wanted && root.preferences.glassLight > 0
            title: "Where the light comes from"
            icon: "sun"
            description: "0° is the top, 90° the right."
            maximum: 355
            unit: "°"
        }

        Slide {
            key: "glassFarLight"
            enabled: root.wanted && root.preferences.glassLight > 0
            title: "Light on the far side"
            icon: "swap"
            description: "What comes out again on the other side of the pane."
        }

        Slide {
            key: "glassRimWidth"
            enabled: root.wanted && root.preferences.glassLight > 0
            title: "Width of the rim"
            icon: "size"
            minimum: 50
            maximum: 300
            stepSize: 10
        }

        Slide {
            key: "glassThickness"
            title: "Thickness of the glass"
            icon: "layers"
            description: "How deep the shade and the glow reach into the pane."
        }

        Slide {
            key: "glassRainbow"
            enabled: root.wanted && root.preferences.glassLight > 0
            title: "Rainbow on the rim"
            icon: "artwork"
            description: "Splits the light into its colours, as a prism does."
        }

        SettingsColour {
            settings: root.settings
            enabled: root.wanted && root.preferences.glassLight > 0
            title: "Colour of the light"
            tintable: true
            value: root.preferences.glassRimColour
            onValueEdited: next => root.preferences.glassRimColour = next
        }
    }

    // =================================
    // BEHIND IT
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Behind the glass"
        icon: "wallpaper"
        description: "Hyprland blurs what is behind the panes, as strongly as behind windows."
    }

    Column {
        width: parent.width

        Switch {
            key: "glassXray"
            title: "Only the wallpaper shows through"
            icon: "wallpaper"
            description: "Windows under the glass are left out. Calmer, and less work."
        }

        Switch {
            key: "glassSolidOnBattery"
            title: "Solid on battery power"
            icon: "battery"
            description: "Rests the glass while the computer is unplugged."
        }
    }

    SettingsMovedLink {
        settings: root.settings
        name: "The strength of the blur"
        verb: "is set in"
        page: "windowlook"
        tab: "blur"
        target: "Blur size"
    }

    SettingsMovedLink {
        settings: root.settings
        name: "Liquid glass for app windows"
        verb: "is a style in"
        page: "windowlook"
        tab: "styles"
        target: "Window styles"
    }

    SettingsButton {
        settings: root.settings
        label: "Back to regular glass"
        icon: "reset"
        danger: true
        enabled: root.look !== "regular"
        onClicked: root.putLook(Glass.lookValues("regular"))
    }
}
