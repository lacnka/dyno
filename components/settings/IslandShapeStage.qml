import QtQuick
import "../theme"

// The picture at the top of the Shape tab (Settings > Island, R72): the top of
// a screen with the resting Island between two pills, and an open popup beside
// them. Drawn with the Island's own SmoothRectangle at its real sizes, so it
// changes with the settings the way the Island does.
Rectangle {
    id: root

    required property var settings

    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: root.settings.popupColors.common
    readonly property color surface: root.settings.idleColors.surfaceColor
    readonly property color ink: root.settings.idleColors.clockColor

    // The offset is shortened: it is not what this picture is about.
    readonly property real above: 14 * (1 - root.settings.notchAmount)

    // For tests.
    readonly property alias islandItem: island
    readonly property alias popupItem: popup
    readonly property alias pillItem: leftPill

    width: parent ? parent.width : 400
    height: 216
    radius: 18
    clip: true

    // The shared backdrop paints the face; the border stays on top.
    color: "transparent"
    border.width: 1
    border.color: root.colors.outlineVariant

    StageBackdrop {
        z: -1
        anchors.fill: parent
        settings: root.settings
        radius: root.radius
    }

    component Surface: SmoothRectangle {
        color: root.surface
        smoothness: root.settings.cornerSmoothness
        border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0
        border.color: root.settings.idleColors.outlineColor

        GlobalShadow {
            anchors.fill: parent
            anchors.topMargin: -parent.hang * (root.settings.shadowBottomExtent + parent.radius)
            z: -1
            shadowSettings: root.settings.shadowSettings
            cornerRadius: parent.roundRadius
        }
    }

    component Line: Rectangle {
        height: 5
        radius: 2.5
        color: root.ink
        opacity: 0.32
    }

    // =================================
    // AT REST
    // =================================

    Surface {
        id: island

        x: root.width * 0.27 - width / 2
        y: root.above
        width: 112
        height: root.settings.pillHeight + 2 * root.settings.pillInset
        radius: root.settings.pillHeight * root.settings.pillRadiusRatio
        hang: root.settings.notchAmount

        Rectangle {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            radius: 7
            color: root.colors.accent
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 13
            anchors.verticalCenter: parent.verticalCenter

            textFormat: Text.PlainText
            text: "10" + root.settings.clockSeparator + "30"
            color: root.ink
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.clockFontSize
            font.weight: Font.DemiBold
        }
    }

    Surface {
        id: leftPill

        x: island.x - island.shoulder - root.settings.systemTrayGap - width
        y: root.above + root.settings.pillInset
        width: 58
        height: root.settings.pillHeight
        radius: height / 2

        Row {
            anchors.centerIn: parent
            spacing: 6

            Repeater {
                model: 3

                Rectangle {
                    required property int index

                    anchors.verticalCenter: parent.verticalCenter
                    width: index === 1 ? 12 : 5
                    height: width
                    radius: width / 2
                    color: index === 1 ? root.colors.accent : root.ink
                    opacity: index === 1 ? 1 : 0.5
                }
            }
        }
    }

    Surface {
        x: island.x + island.width + island.shoulder + root.settings.systemTrayGap
        y: leftPill.y
        width: 46
        height: root.settings.pillHeight
        radius: height / 2

        Row {
            anchors.centerIn: parent
            spacing: 3

            Repeater {
                model: [8, 14, 10, 6]

                Rectangle {
                    required property int modelData

                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: modelData
                    radius: 1.5
                    color: root.colors.accent
                }
            }
        }
    }

    // =================================
    // AN OPEN POPUP
    // =================================

    Surface {
        id: popup

        readonly property real pad: 14
        readonly property real cardRadius: root.settings.nestedRadius(radius, pad)

        x: Math.min(root.width - width - 40, root.width * 0.76 - width / 2)
        y: root.above
        width: Math.min(230, root.width * 0.42)
        height: 168
        radius: root.settings.calendarPopupRadius * root.settings.popupCornerScale
        hang: root.settings.notchAmount

        PopupCard {
            y: popup.pad
            height: 58
            color: root.colors.accentContainer

            Line { x: 16; y: 18; width: 46; height: 8; radius: 4; color: root.colors.textOnAccentContainer; opacity: 0.85 }
            Line { x: 16; y: 34; width: 84; color: root.colors.textOnAccentContainer; opacity: 0.5 }
        }

        PopupCard {
            y: popup.pad + 66
            height: parent.height - y - popup.pad

            Repeater {
                model: [0.6, 0.42, 0.5]

                Line {
                    required property int index
                    required property real modelData

                    x: 16
                    y: 18 + index * 16
                    width: (parent.width - 32) * modelData
                }
            }
        }
    }

    component PopupCard: SmoothRectangle {
        x: popup.pad
        width: popup.width - 2 * popup.pad
        radius: popup.cardRadius
        smoothness: root.settings.cornerSmoothness
        color: root.colors.surfaceContainerHigh
    }
}
