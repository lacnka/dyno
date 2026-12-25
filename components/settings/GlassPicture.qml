import QtQuick
import QtQuick.Effects
import "../theme"
import "../theme/Glass.js" as Glass

// A piece of a desktop with panes of liquid glass over it (R76), for a tile or,
// `big`, for the top of the tab. The panes are the shell's own; what Hyprland
// does behind the real ones, a blur in their shape, is done here with an effect.
Item {
    id: root

    required property var settings

    // What the glass looks like: the preferences, or the values of a look.
    required property var look

    property bool big: false
    property real radius: 7

    // For tests.
    readonly property alias paneSettings: panes
    readonly property alias islandItem: island
    readonly property alias popupItem: popup

    readonly property color accent: root.settings.popupColors.common.accent
    readonly property var solids: root.settings.popupColors.common
    readonly property var lights: Glass.onPane(root.settings.popupColors.resolvedPalette, root.settings.appearanceMode).common

    clip: true

    GlassSettings {
        id: panes

        preferences: root.look
        dark: root.settings.isDarkAppearance
        surface: root.settings.idleColors.surfaceColor
        palette: root.settings.popupColors.resolvedPalette
        accent: root.accent
        highContrast: root.settings.highContrast
    }

    // =================================
    // DESKTOP
    // =================================

    Rectangle {
        id: desk

        anchors.fill: parent
        radius: root.radius

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(root.accent.r * 0.6 + 0.35, root.accent.g * 0.6 + 0.35, root.accent.b * 0.6 + 0.35, 1) }
            GradientStop { position: 1; color: Qt.rgba(root.accent.r * 0.55, root.accent.g * 0.5, root.accent.b * 0.65 + 0.1, 1) }
        }

        Repeater {
            // Where, how big and which colour: something light, something dark
            // and something colourful for every pane to lie over.
            model: [[0.2, 0.5, 0.62, "#ffffff"], [0.42, 0.78, 0.4, "#14213d"], [0.58, 0.24, 0.36, "#ff4d6d"], [0.76, 0.66, 0.56, "#ffd166"], [0.94, 0.32, 0.42, "#2ec4b6"], [0.09, 0.78, 0.3, "#6c4ce0"]]

            Rectangle {
                required property var modelData

                width: desk.height * modelData[2]
                height: width
                radius: width / 2
                x: desk.width * modelData[0] - width / 2
                y: desk.height * modelData[1] - height / 2
                color: modelData[3]
            }
        }
    }

    // =================================
    // PANES
    // =================================

    component Pane: Item {
        id: pane

        // For GlassSettings.
        property string place: "island"
        property real radius: 12

        readonly property bool isGlass: panes.isGlass(pane.place)
        readonly property var colors: pane.isGlass ? root.lights : root.solids

        ShaderEffectSource {
            id: behind

            anchors.fill: parent
            visible: false
            sourceItem: desk
            sourceRect: Qt.rect(pane.x, pane.y, pane.width, pane.height)
        }

        SmoothRectangle {
            id: mask

            anchors.fill: parent
            visible: false
            layer.enabled: true
            radius: pane.radius
            smoothness: root.settings.cornerSmoothness
        }

        MultiEffect {
            anchors.fill: parent
            visible: pane.isGlass
            source: behind
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: root.big ? 28 : 14
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        SmoothRectangle {
            anchors.fill: parent
            radius: pane.radius
            smoothness: root.settings.cornerSmoothness
            color: panes.pane(panes.opacityOf(pane.place))
            glass: panes.lightOf(pane.place)
            pane: panes.rim
            shade: root.big ? root.settings.shadowSettings : null
        }
    }

    component Line: Rectangle {
        height: root.big ? 5 : 3
        radius: height / 2
    }

    // The Island at rest. In a tile it is the only pane, and a little higher.
    Pane {
        id: island

        x: Math.round(root.big ? root.width * 0.27 - width / 2 : (root.width - width) / 2)
        y: Math.round(root.big ? 26 : (root.height - height) / 2)
        width: Math.round(root.big ? 168 : root.width * 0.74)
        height: root.big ? 38 : 46
        radius: root.big ? height / 2 : 14

        Text {
            anchors.centerIn: parent
            visible: root.big
            textFormat: Text.PlainText
            text: "09" + root.settings.clockSeparator + "41"
            color: root.settings.idleColors.clockColor
            font.family: root.settings.fontFamily
            font.pixelSize: 15
            font.weight: Font.Medium
        }

        Line { visible: !root.big; x: 14; y: 14; width: parent.width * 0.36; color: island.colors.text }
        Line { visible: !root.big; x: 14; y: 22; width: parent.width * 0.6; color: island.colors.secondaryText; opacity: 0.8 }
        Line { visible: !root.big; x: 14; y: 30; width: parent.width * 0.48; color: island.colors.secondaryText; opacity: 0.8 }
    }

    // A pill beside it, and a menu under them.
    Pane {
        visible: root.big
        place: "pill"
        x: island.x + island.width + 8
        y: island.y
        width: 38
        height: 38
        radius: 19

        Rectangle {
            anchors.centerIn: parent
            width: 12
            height: 12
            radius: 6
            color: root.accent
        }
    }

    Pane {
        id: menu

        visible: root.big
        place: "menu"
        x: island.x
        y: island.y + island.height + 18
        width: 150
        height: 104
        radius: 16

        Rectangle {
            x: 6
            y: 6
            width: parent.width - 12
            height: 28
            radius: 10
            color: menu.colors.hover
        }

        Repeater {
            model: [0.5, 0.7, 0.4]

            Line {
                required property int index
                required property real modelData

                x: 18
                y: 18 + index * 29
                width: (menu.width - 36) * modelData
                color: menu.colors.text
            }
        }
    }

    // A popup.
    Pane {
        id: popup

        visible: root.big
        place: "popup"
        x: Math.round(Math.min(root.width - width - 24, root.width * 0.74 - width / 2))
        y: 26
        width: Math.min(236, root.width * 0.44)
        height: root.height - 52
        radius: 26

        Text {
            x: 20
            y: 16
            width: parent.width - 40
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: "Control Centre"
            color: popup.colors.text
            font.family: root.settings.fontFamily
            font.pixelSize: 15
        }

        Rectangle {
            id: card

            x: 14
            y: 46
            width: parent.width - 28
            height: 50
            radius: 14
            color: popup.colors.surfaceContainer

            Rectangle {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                radius: 13
                color: root.accent
            }

            Line { x: 50; y: 16; width: (card.width - 64) * 0.6; color: popup.colors.text }
            Line { x: 50; y: 29; width: (card.width - 64) * 0.85; color: popup.colors.secondaryText }
        }

        Repeater {
            model: 2

            Rectangle {
                required property int index

                readonly property real part: (popup.width - 36) / 2

                x: 14 + index * (part + 8)
                y: 104
                width: part
                height: popup.height - y - 14
                radius: 14
                color: index === 0 ? popup.colors.surfaceContainerHigh : root.accent

                Line { x: 12; anchors.verticalCenter: parent.verticalCenter; width: (parent.width - 24) * 0.7; color: parent.index === 0 ? popup.colors.text : popup.colors.textOnAccent }
            }
        }
    }
}
