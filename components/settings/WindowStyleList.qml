import QtQuick
import "../data/WindowStyles.js" as WindowStyles

// The Styles tab of Settings > Windows (R70): complete looks to put on with
// one click, the way back, and the person's own looks (WindowStyles.js).
Column {
    id: root

    required property var settings
    // InputOptionsManager.
    required property var manager

    readonly property var values: root.manager ? root.manager.values : ({})
    readonly property var own: root.values.styles || []
    readonly property var past: root.visible ? WindowStyles.pastStyles(root.values) : []
    readonly property string current: root.visible ? WindowStyles.current(root.values) : ""

    // The look under the pointer as the big picture shows it, or null.
    property var picture: null

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    width: parent ? parent.width : 400
    spacing: 14

    component Tiles: Flow {
        id: tiles

        required property var styles
        property bool mine: false
        signal removed(int index)
        // As many equal tiles as fit, so the right edge lines up.
        readonly property int perRow: Math.max(2, Math.floor((tiles.width + tiles.spacing) / 166))

        // Pictures between the cards, not a row in one.
        readonly property bool boxedByItself: true

        width: parent.width
        spacing: 8

        Repeater {
            model: tiles.styles

            StyleTile {
                id: tile

                required property var modelData
                required property int index
                readonly property var values: tiles.mine ? tile.modelData.values : WindowStyles.valuesOf(tile.modelData)

                width: Math.floor((tiles.width - tiles.spacing * (tiles.perRow - 1)) / tiles.perRow)
                settings: root.settings
                look: WindowStyles.picture(tile.values)
                context: root.manager ? root.manager.colourContext : ({})
                name: tiles.mine ? tile.modelData.name : tile.modelData.label
                words: (tiles.mine ? "" : tile.modelData.help) + (missing !== "" ? " " + missing : "")
                selected: root.current === tile.modelData.id
                turning: WindowStyles.turns(tile.values)
                removable: tiles.mine

                readonly property string missing: WindowStyles.missing(tile.values, root.manager ? root.manager.hyprInfo : null)

                onHoveredChanged: {
                    if (tile.hovered)
                        root.picture = tile.look
                    else if (root.picture === tile.look)
                        root.picture = null
                }
                Component.onDestruction: {
                    if (root.picture === tile.look)
                        root.picture = null
                }
                onPicked: root.manager.putLook(tile.values)
                onRemoved: tiles.removed(tile.index)
            }
        }
    }

    SettingsTabIntro {
        settings: root.settings
        text: "One click sets gaps, borders, corners, shadow, glow, blur and animations together. Rest the pointer on a style to see it in the picture. Layout, shortcuts and rules stay as they are."
    }

    SettingsSection {
        settings: root.settings
        heading: "Ready-made styles"
        icon: "appearance"
    }

    Tiles {
        styles: WindowStyles.STYLES
    }

    SettingsButton {
        settings: root.settings
        label: "Mix a new style"
        icon: "palette"
        onClicked: root.manager.putLook(WindowStyles.mixed(Math.random))
    }

    SettingsButton {
        settings: root.settings
        label: "Back to the look before"
        icon: "swap"
        enabled: root.values.styleBefore !== undefined
        onClicked: root.manager.putLook(root.values.styleBefore)
    }

    SettingsSection {
        settings: root.settings
        visible: root.past.length > 0
        heading: "What you had set yourself"
        icon: "clock"
        description: "The looks you made by hand before you picked a style. The last five are kept."
    }

    Tiles {
        visible: root.past.length > 0
        styles: root.past
        mine: true
        onRemoved: index => root.manager.setBlock("stylePast", WindowStyles.withoutPast(root.values, index))
    }

    SettingsSection {
        settings: root.settings
        heading: "Your styles"
        icon: "user"
        description: "Keep the look you have now, and come back to it with one click."
    }

    Tiles {
        visible: root.own.length > 0
        styles: root.own
        mine: true
        onRemoved: index => root.manager.setBlock("styles", root.own.filter((s, i) => i !== index))
    }

    Column {
        width: parent.width

        SettingsTextField {
            id: nameField

            settings: root.settings
            title: "Keep this look"
            icon: "check"
            description: root.own.length >= WindowStyles.MAX_STYLES ? "Twelve styles are kept. Remove one first." : "Give it a name."
            placeholder: "My style"
            maximumLength: WindowStyles.MAX_NAME
            draft: true
            value: ""
            onAccepted: saveButton.go()
        }
    }

    SettingsButton {
        id: saveButton

        function go() {
            if (!saveButton.enabled)
                return
            root.manager.saveLook(nameField.typedText)
            nameField.clear()
        }

        settings: root.settings
        label: "Save style"
        icon: "check"
        prominent: true
        enabled: root.own.length < WindowStyles.MAX_STYLES && nameField.typedText.trim() !== ""
        onClicked: saveButton.go()
    }

    SettingsButton {
        settings: root.settings
        label: "Use my config for the whole look"
        icon: "reset"
        danger: true
        enabled: Object.keys(WindowStyles.lookOf(root.values)).length > 0
        onClicked: root.manager.putLook({})
    }
}
