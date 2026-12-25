import QtQuick
import "../layout"

// The status card at the top of a Connections page (Wi-Fi, Bluetooth,
// Network, VPN): a large icon tile, a title, a line under it and a row of
// small facts. The tile turns to the accent colour (or green when `good`)
// while the thing is on, and greys out while it is off. Nothing moves while
// the state stays the same: only a change of state is animated, so an open
// page costs nothing.
Rectangle {
    id: root

    required property var settings

    property string icon: "network"
    property string heading: ""
    property string detail: ""

    // The thing is on or working: the tile is coloured.
    property bool active: false

    // Everything is fine: the tile is green rather than accent-coloured.
    property bool good: false

    // Small facts under the text: [{ icon: "lock", text: "WPA3" }, ...]
    property var facts: []

    // Optional signal bars (0..4) beside the heading; -1 hides them.
    property int bars: -1

    // Draws its own box: the page puts no card around it.
    readonly property bool boxedByItself: true

    // It repeats names that belong to the rows below; search skips it.
    readonly property bool skippedBySearch: true

    readonly property var colors: settings.popupColors.common
    readonly property bool motionOn: root.settings.motion.global.motionEnabled
    readonly property color tone: !root.active
        ? root.colors.secondaryText
        : root.good ? root.colors.success : root.colors.accent

    width: parent ? parent.width : 400
    height: Math.max(92, body.implicitHeight + 32)
    radius: 18

    // The shared backdrop (R56) paints the face; the border stays on top.
    color: "transparent"
    border.width: 1
    border.color: root.colors.outlineVariant

    StageBackdrop {
        z: -1
        anchors.fill: parent
        settings: root.settings
        radius: root.radius
    }

    // A soft wash of the tone behind the tile, so the card carries the state
    // at a glance.
    Rectangle {
        x: 0
        y: 0
        width: parent.height * 1.6
        height: parent.height
        radius: parent.radius

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, root.active ? 0.16 : 0.06) }
            GradientStop { position: 1; color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0) }
        }
    }

    Rectangle {
        id: tile

        x: 18
        y: (parent.height - height) / 2
        width: 56
        height: 56
        radius: 17
        antialiasing: true

        color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, root.active ? 0.22 : 0.10)
        border.width: 1
        border.color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, root.active ? 0.45 : 0.18)

        scale: root.active ? 1 : 0.94

        Behavior on color {
            enabled: root.motionOn
            ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        Behavior on scale {
            enabled: root.motionOn
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        AdaptiveIcon {
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2
            width: 28
            height: 28

            settings: root.settings
            source: root.settings.settingsIconSource(root.icon)
            tintColor: root.active ? root.tone : root.colors.secondaryText
        }
    }

    Column {
        id: body

        x: tile.x + tile.width + 16
        y: (parent.height - height) / 2
        width: parent.width - x - 18
        spacing: 4

        Row {
            width: parent.width
            spacing: 8

            Text {
                id: headingText

                width: Math.min(implicitWidth, parent.width - (bars.visible ? bars.width + 8 : 0))
                textFormat: Text.PlainText
                elide: Text.ElideRight
                text: root.heading

                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(17)
                font.weight: Font.DemiBold
            }

            SignalBars {
                id: bars

                anchors.verticalCenter: headingText.verticalCenter
                visible: root.bars >= 0
                settings: root.settings
                bars: Math.max(0, root.bars)
            }
        }

        Text {
            width: parent.width
            visible: text !== ""
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            text: root.detail

            color: root.colors.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(12)
            font.weight: root.settings.normalFontWeight
        }

        Flow {
            width: parent.width
            visible: root.facts.length > 0
            spacing: 6
            topPadding: 4

            Repeater {
                model: root.facts

                Rectangle {
                    required property var modelData

                    height: 22
                    width: factRow.implicitWidth + 16
                    radius: 11
                    color: root.colors.surfaceContainerHigh

                    Row {
                        id: factRow

                        x: 8
                        y: (parent.height - height) / 2
                        spacing: 5

                        AdaptiveIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: String(modelData.icon || "") !== ""
                            width: 12
                            height: 12

                            settings: root.settings
                            source: visible ? root.settings.settingsIconSource(modelData.icon) : ""
                            tintColor: root.colors.secondaryText
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText
                            text: String(modelData.text || "")

                            color: root.colors.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.textSize(11)
                            font.weight: root.settings.normalFontWeight
                        }
                    }
                }
            }
        }
    }
}
