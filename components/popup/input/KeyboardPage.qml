
import QtQuick
import "../../layout"
import "../../animations"
import ".."
import "../../theme/Oklch.js" as Oklch
import "../../theme"

Item {
    id: pageRoot

    required property var controller

    anchors.fill: parent

    visible: controller.selectedTab === "keyboard"

    // One hue per layout, from the accent's OKLCH family (equal lightness).
    readonly property var layoutHues:
        Oklch.family(controller.settings.islandColors.input.accent, controller.settings.isDarkAppearance, 6)

    enabled: !controller.layoutPickerOpen

    opacity: controller.layoutPickerOpen ? 0 : 1

    Behavior on opacity {
        enabled: controller.settings.motion.global.motionEnabled && controller.settings.motion.inputPopup.enabled

        IslandTransitionAnimation {
            settings: controller.settings
            channel: "input-popup-fade"
        }
    }
    // =================================
    // KEYBOARD INPUT PAGE
    // =================================
    // It scrolls with more layouts than fit (R75).
    Flickable {
        id: scroller
        objectName: "keyboardScroller"

        anchors.fill: parent
        contentHeight: page.implicitHeight
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        layer.enabled: edgeMask.active
        layer.effect: edgeMask.effect

    Column {
        id: page

        width: scroller.width
        spacing: 12

        // Heading
        Column {
        width: parent.width
        spacing: 3

            Text {
                textFormat: Text.PlainText
                text: "Keyboard input"

                color: controller.settings.islandColors.input.text

                font.family: controller.settings.fontFamily
                font.pixelSize: 17
                font.weight: Font.Medium
            }

            Text {
                textFormat: Text.PlainText
                text: "Manage your active keyboard layout"

                color: controller.settings.islandColors.input.secondaryText

                font.family: controller.settings.fontFamily
                font.pixelSize: 11
            }
        }

        // Active layout: the popup's coloured header card (R56).
        PopupHero {
            id: activeCard

            width: parent.width
            height: 94

            accent: controller.settings.islandColors.input.accent
            // Concentric with the popup's corner, less the content padding.
            radius: controller.cardRadius
            smoothness: controller.settings.cornerSmoothness

            Row {
                anchors.fill: parent
                anchors.margins: 16

                spacing: 14

                // The layout's code on a frosted key cap.
                SmoothRectangle {
                    width: 58
                    height: 58

                    radius: controller.settings.rowRadius(activeCard.radius, 16)
                    smoothness: controller.settings.cornerSmoothness

                    color: activeCard.chip
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.28)

                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent

                        text: controller.inputManager.keyboardLayoutCode

                        color: activeCard.ink

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 21
                        font.weight: Font.Bold
                        font.letterSpacing: 0.4
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter

                    width: parent.width - 58 - parent.spacing

                    spacing: 2

                    Text {
                        textFormat: Text.PlainText
                        text: "Active layout"

                        color: activeCard.inkSoft

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        text: controller.inputManager.activeLayoutLabel

                        color: activeCard.ink

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                    }

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        text: controller.inputManager.keyboardName || "Keyboard device"

                        color: activeCard.inkSoft

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11
                    }
                }
            }
        }

    Text {
        textFormat: Text.PlainText
        text: "Available layouts"

        color: controller.settings.islandColors.input.text

        font.family: controller.settings.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    // Layout options
    Column {
        width: parent.width
        spacing: 7

        Repeater {
            model: controller.inputManager.configuredLayouts

            delegate: SmoothRectangle {
                id: layoutItem

                required property string modelData
                required property int index

                width: parent.width
                height: 50

                radius: controller.cardRadius
                smoothness: controller.settings.cornerSmoothness

                readonly property bool selected:
                index === controller.inputManager.activeLayoutIndex

                color: selected
                    ? controller.settings.islandColors.input.selected
                    : layoutHover.hovered
                    ? controller.settings.islandColors.input.hover
                    : controller.settings.islandColors.input.card

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    spacing: 10

                    // The layout's code on a badge in its own hue from the
                    // accent's family, so each layout is easy to spot.
                    Rectangle {
                        readonly property color hue: pageRoot.layoutHues[layoutItem.index % pageRoot.layoutHues.length]

                        width: 35
                        height: 24
                        radius: height / 2
                        anchors.verticalCenter: parent.verticalCenter

                        color: Oklch.withAlpha(hue, controller.settings.isDarkAppearance ? 0.24 : 0.18)

                        Text {
                            textFormat: Text.PlainText
                            anchors.centerIn: parent

                            text: controller.inputManager.codeForLayout(layoutItem.modelData)

                            color: Oklch.readable(parent.hue, controller.settings.glass.on ? controller.settings.popupColors.input.card : layoutItem.color, 4.5)

                            font.family: controller.settings.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }
                    }

                    // Fills the row, so the check mark sits at the right edge.
                    Text {
                        textFormat: Text.PlainText
                        width: Math.max(0, parent.width - 35 - 15 - parent.spacing * 2)
                        height: parent.height

                        text:
                        controller.inputManager.layoutTitle(layoutItem.modelData)

                        color: controller.settings.islandColors.input.text

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 13
                        font.weight: layoutItem.selected ? Font.Medium : Font.Normal
                        elide: Text.ElideRight

                        verticalAlignment: Text.AlignVCenter
                    }

                    AdaptiveIcon {
                        settings: controller.settings
                        tintColor: controller.settings.islandColors.input.text

                        width: 15
                        height: 15

                        anchors.verticalCenter: parent.verticalCenter

                        visible: layoutItem.selected

                        source: controller.settings.inputIconSource("check")
                    }
                }

                HoverHandler {
                    id: layoutHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: controller.inputManager.switchToLayout(layoutItem.index)
                    }
                }
            }
        }

        // ADD KEYBOARD INPUT
        SmoothRectangle {
            width: parent.width
            height: 38

            radius: controller.cardRadius
            smoothness: controller.settings.cornerSmoothness

            color: controller.settings.islandColors.input.card

            opacity: controller.inputManager.layoutConfigBusy ? 0.5 : 1

            Row {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12

                spacing: 9

                Item {
                    width: controller.settings.inputPopupSearchIconSize
                    height: parent.height

                    AdaptiveIcon {
                        settings: controller.settings

                        anchors.centerIn: parent

                        width: controller.settings.inputPopupSearchIconSize
                        height: controller.settings.inputPopupSearchIconSize

                        source: controller.settings.inputIconSource("add")

                        tintColor: controller.settings.islandColors.input.accent

                    }
                }

                Text {
                    textFormat: Text.PlainText
                    height: parent.height

                    text: "Add keyboard input"

                    color: controller.settings.islandColors.input.accent

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium

                    verticalAlignment: Text.AlignVCenter
                }
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: !controller.inputManager.layoutConfigBusy

                onTapped: {
                    controller.layoutSearch = ""
                    controller.layoutPickerOpen = true
                }
            }
        }

        Item {
            width: 1
            height: 1
        }

        // Only a result or a problem of the last change; the button above
        // already says what it does.
        Text {
            textFormat: Text.PlainText
            visible: text !== ""
            text: controller.inputManager.layoutUpdateMessage || ""

            color: controller.settings.islandColors.input.secondaryText

            font.family: controller.settings.fontFamily
            font.pixelSize: 12

            wrapMode: Text.WordWrap
            width: parent.width
        }
    }
    }

    ScrollEdgeMask {
        id: edgeMask

        view: scroller
        fadeSize: controller.settings.inputPopupEdgeFadeSize
        strength: controller.settings.inputPopupEdgeFadeStrength
    }
}

