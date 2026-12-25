import QtQuick
import "../../layout"
import "../../theme"

SmoothRectangle {
    id: root

    required property var settings
    required property string selectedTab

    property real sharedSurfaceRadius: settings.inputPopupRadius

    signal tabSelected(string tab)

    implicitWidth: settings.inputPopupSidebarWidth

    radius: root.sharedSurfaceRadius
    smoothness: root.settings.cornerSmoothness

    color: root.settings.islandColors.input.card

    // =================================
    // SIDEBAR HEADING
    // =================================

    Item {
        x: root.settings.inputSidebarInset

        y: root.settings.inputSidebarHeadingTop

        width: parent.width - root.settings.inputSidebarInset * 2

        height: root.settings.inputSidebarHeadingHeight

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            spacing: root.settings.inputSidebarHeadingSpacing

            Text {
                textFormat: Text.PlainText
                text: "Input"

                color: root.settings.islandColors.input.text

                font.family: root.settings.fontFamily

                font.pixelSize: root.settings.inputSidebarHeadingFontSize

                font.weight: Font.Bold

                font.letterSpacing: root.settings.inputSidebarHeadingLetterSpacing
            }
        }
    }

    // =================================
    // SEPARATOR
    // =================================

    Rectangle {
        x: root.settings.inputSidebarInset

        y: root.settings.inputSidebarDividerTop

        width: parent.width - root.settings.inputSidebarInset * 2

        height: root.settings.inputSidebarDividerHeight

        color: root.settings.islandColors.input.outline
    }

    // =================================
    // NAVIGATION ITEMS
    // =================================

    Column {
        id: navColumn

        x: root.settings.inputSidebarNavigationInset

        y: root.settings.inputSidebarNavigationTop

        width: parent.width - root.settings.inputSidebarNavigationInset * 2

        spacing: root.settings.inputSidebarNavigationSpacing

        Repeater {
            model: [
                {
                    id: "keyboard",
                    title: "Keyboard",
                    icon: root.settings.inputIconSource("keyboard")
                },
                {
                    id: "clipboard",
                    title: "Clipboard",
                    icon: root.settings.inputIconSource("clipboard")
                },
                {
                    id: "emoji",
                    title: "Emoji",
                    icon: root.settings.inputIconSource("emoji")
                }
            ]

            delegate: SmoothRectangle {
                id: navItem

                required property var modelData

                width: navColumn.width

                height: root.settings.inputPopupItemHeight

                // Concentric with the sidebar card it sits in.
                radius: root.settings.nestedRadius(root.sharedSurfaceRadius, root.settings.inputSidebarNavigationInset)
                smoothness: root.settings.cornerSmoothness

                readonly property bool selected: root.selectedTab === modelData.id

                color: selected
                    ? root.settings.islandColors.input.selected
                    : navHover.hovered
                        ? root.settings.islandColors.input.hover
                        : "transparent"

                // -------------------------
                // NAVIGATION CONTENT
                // -------------------------

                Row {
                    anchors.fill: parent

                    anchors.leftMargin: root.settings.inputSidebarItemContentInset

                    spacing: root.settings.inputSidebarItemContentSpacing

                    Item {
                        width: root.settings.inputSidebarIconColumnWidth

                        height: parent.height

                        AdaptiveIcon {
                            settings: root.settings

                            anchors.centerIn: parent

                            width: root.settings.inputPopupNavigationIconSize

                            height: width

                            source: navItem.modelData.icon

                            tintColor:
                                navItem.selected
                                ? root.settings.islandColors.input.text
                                : root.settings.islandColors.input.secondaryText

                            fillMode: Image.PreserveAspectFit
                        }
                    }

                    Text {
                        textFormat: Text.PlainText
                        height: parent.height

                        text: navItem.modelData.title

                        color: root.settings.islandColors.input.text

                        font.family: root.settings.fontFamily

                        font.pixelSize: root.settings.inputSidebarItemFontSize

                        verticalAlignment: Text.AlignVCenter
                    }
                }

                // -------------------------
                // INTERACTION
                // -------------------------

                HoverHandler {
                    id: navHover

                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    acceptedButtons: Qt.LeftButton

                    onTapped: root.tabSelected(navItem.modelData.id)
                }
            }
        }
    }
}
