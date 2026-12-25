import QtQuick
import "../layout"
import "../theme/IconStyles.js" as IconStyles

// The icon styles as cards (Settings > Look > Icons > Style): each card
// draws a few icons the way that style does. A click picks the style.
// With `key` set the cards show only that one icon (the Catalogue's
// "which drawing for this icon" row), and `current` is the style it uses.
Column {
    id: root

    required property var settings

    // The chosen style id.
    property string current: "lucide"
    // One icon key, or "" for the sample icons.
    property string key: ""
    // Shows a "Same as the style" card first (for one icon).
    property bool offerDefault: false
    // Corner of each card (smaller when the grid sits inside another card).
    property real cardRadius: 14

    signal picked(string styleId)

    readonly property var samples: ["control-centre/wifi", "control-centre/bluetooth", "control-centre/volume",
        "control-centre/notifications", "settings/search", "weather/partly-cloudy"]

    // Draws its own boxes; search skips the style names.
    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: settings.popupColors.common

    width: parent ? parent.width : 400

    readonly property real minCard: root.key === "" ? 168 : 92
    readonly property int columns: Math.max(2, Math.floor((root.width + 8) / (root.minCard + 8)))
    readonly property real cardWidth: (root.width - (root.columns - 1) * 8) / root.columns

    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: (root.offerDefault ? [{ id: "", label: "Same as the style", kind: "" }] : []).concat(IconStyles.STYLES)

            delegate: Rectangle {
                id: card

                required property var modelData

                readonly property bool selected: card.modelData.id === root.current

                objectName: "iconStyleCard-" + (card.modelData.id !== "" ? card.modelData.id : "default")
                width: root.cardWidth
                height: root.key === "" ? 92 : 76
                radius: root.cardRadius

                color: card.selected
                    ? Qt.rgba(root.colors.accent.r, root.colors.accent.g, root.colors.accent.b, 0.16)
                    : hover.containsMouse ? root.colors.hover : root.colors.surfaceContainer
                border.width: card.selected ? 2 : 1
                border.color: card.selected ? root.colors.accent : root.colors.outlineVariant

                Behavior on color {
                    enabled: root.settings.motion.global.motionEnabled
                    ColorAnimation { duration: 140 }
                }

                Row {
                    id: icons

                    readonly property var keys: root.key !== "" ? [root.key] : root.samples
                    readonly property int size: root.key !== "" ? 24 : 20

                    x: (card.width - width) / 2
                    y: root.key !== "" ? 14 : 18
                    spacing: root.key !== "" ? 0 : Math.max(4, Math.min(10, (card.width - 24 - keys.length * size) / Math.max(1, keys.length - 1)))

                    Repeater {
                        model: icons.keys

                        delegate: AdaptiveIcon {
                            required property string modelData

                            settings: root.settings
                            width: icons.size
                            height: icons.size
                            tintEnabled: true
                            tintColor: card.selected ? root.colors.accent : root.colors.text
                            source: card.modelData.id === ""
                                ? root.settings.iconUrlIn(root.settings.iconStyles ? root.settings.iconStyles.activeStyle : "lucide", modelData)
                                : root.settings.iconUrlIn(card.modelData.id, modelData)
                        }
                    }
                }

                Text {
                    x: 8
                    y: card.height - (root.key === "" ? 46 : 30)
                    width: card.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: card.modelData.label
                    color: root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(root.key === "" ? 11 : 9)
                    font.weight: card.selected ? Font.DemiBold : Font.Normal
                }

                Text {
                    visible: root.key === ""
                    x: 8
                    y: card.height - 28
                    width: card.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: (card.modelData.kind === "fill" ? "Filled" : card.modelData.kind === "duotone" ? "Two tones" : "Lines")
                        + " · " + card.modelData.licence
                        + (card.modelData.builtIn ? " · built in" : "")
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(9)
                    font.weight: root.settings.normalFontWeight
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(card.modelData.id)
                }
            }
        }
    }
}
