
import QtQuick
import "../../layout"
import ".."
import "../../theme"

Item {

    required property var controller

    anchors.fill: parent

    visible: controller.selectedTab === "clipboard"

    // =================================
    // PUBLIC SEARCH FOCUS
    // =================================

    function focusSearch() {
        if (
            !controller.active
            || controller.selectedTab !== "clipboard"
            || controller.layoutPickerOpen
        ) {
            return
        }

        clipboardSearchInput.forceActiveFocus()
    }

    // CLIPBOARD CONTENT
    Column {
        anchors.fill: parent

        spacing: 10

        // Heading
        Item {
            width: parent.width
            height: 34

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                spacing: 2

                Text {
                    textFormat: Text.PlainText
                    text: "Clipboard"
                    color: controller.settings.islandColors.input.text
                    font.family: controller.settings.fontFamily
                    font.pixelSize: 17
                    font.weight: Font.Medium
                }

                Text {
                    textFormat: Text.PlainText
                    text: controller.inputManager.clipboardItems.length
                        + " saved items"

                    color: controller.settings.islandColors.input.secondaryText

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 11
                }
            }

            SmoothRectangle {

                width: 48
                height: 26

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                radius: controller.cardRadius
                smoothness: controller.settings.cornerSmoothness

                color: clearHover.hovered
                    ? controller.settings.islandColors.input.hover
                    : "transparent"

                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent

                    text: "Clear"

                    color: controller.settings.islandColors.input.accent

                    font.family: controller.settings.fontFamily
                    font.pixelSize: 11
                }

                HoverHandler {
                    id: clearHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: controller.inputManager.clearClipboardHistory()
                }
            }
        }

        // Search
        SmoothRectangle {
            width: parent.width
            height: 34

            radius: controller.cardRadius
            smoothness: controller.settings.cornerSmoothness

            color: controller.settings.islandColors.input.card

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10

                    spacing: 7

                    Item {
                        width: controller.settings.inputPopupSearchIconSize
                        height: parent.height

                        AdaptiveIcon {
                            settings: controller.settings

                            anchors.centerIn: parent

                            width: controller.settings.inputPopupSearchIconSize
                            height: controller.settings.inputPopupSearchIconSize

                            source: controller.settings.inputIconSource("search")

                            tintColor: controller.settings.islandColors.input.secondaryText

                        }
                    }
                            
                    Item {
                        width: 1
                        height: 1
                    }

                    TextInput {
                        id: clipboardSearchInput

                        focus:
                            controller.active
                            && controller.selectedTab === "clipboard"
                            && !controller.layoutPickerOpen

                        selectionColor: controller.settings.islandColors.input.accent
                        selectedTextColor: controller.settings.textOnAccentColor

                        activeFocusOnPress: true
                        selectByMouse: true
                        cursorVisible: activeFocus

                        width: parent.width - 25
                        height: parent.height

                        text: controller.clipboardSearch

                        color: controller.settings.islandColors.input.text

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11

                        verticalAlignment: TextInput.AlignVCenter

                        onTextChanged:
                        controller.clipboardSearch = text

                        Text {
                            textFormat: Text.PlainText
                            anchors.fill: parent

                            text: "Search clipboard"

                            color: controller.settings.islandColors.input.secondaryText

                            font: clipboardSearchInput.font

                            verticalAlignment: Text.AlignVCenter

                            visible: clipboardSearchInput.text.length === 0
                        }
                    }
                }
            }

            // Clipboard history
            Item {
                width: parent.width
                height: parent.height - 92

                ListView {
                    id: clipboardListView

                    layer.enabled: clipboardListViewEdgeMask.active
                    layer.effect: clipboardListViewEdgeMask.effect

                    anchors.fill: parent

                    spacing: 6
                    clip: true

                    readonly property ListPlace place: ListPlace {
                        view: clipboardListView
                        items: controller.filteredClipboardItems
                    }

                    // Another search starts at the top.
                    Connections {
                        target: controller

                        function onClipboardSearchChanged() {
                            Qt.callLater(clipboardListView.positionViewAtBeginning)
                        }
                    }

                    delegate: SmoothRectangle {
                        id: clipboardItem

                        required property var modelData

                        width: clipboardListView.width
                        height: 55

                        radius: controller.cardRadius
                        smoothness: controller.settings.cornerSmoothness

                        color: clipboardHover.hovered
                            ? controller.settings.islandColors.input.hover
                            : controller.settings.islandColors.input.card

                        Row {
                            anchors.fill: parent

                            anchors.leftMargin: 10
                            anchors.rightMargin: 10

                            spacing: 9

                            SmoothRectangle {
                                width: 34
                                height: 34

                                // Concentric with its row (10 px in from the row edge).
                                radius: controller.settings.rowRadius(clipboardItem.radius, 10)
                                smoothness: controller.settings.cornerSmoothness

                                color: controller.settings.islandColors.input.hover

                                anchors.verticalCenter: parent.verticalCenter

                                AdaptiveIcon {
                                    settings: controller.settings

                                    anchors.centerIn: parent

                                    width: 18
                                    height: 18

                                    source: controller.settings.inputIconSource(
                                        clipboardItem.modelData.isImage
                                        ? "image"
                                        : "text"
                                    )

                                    tintColor: controller.settings.islandColors.input.secondaryText

                                }
                            }

                            Column {
                                // 30 px at the right are reserved for the delete button.
                                width: parent.width - 95
                                height: parent.height

                                spacing: 2

                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    textFormat: Text.PlainText
                                    width: parent.width
                                    height: 28

                                    text: clipboardItem.modelData.preview

                                    color: controller.settings.islandColors.input.text

                                    font.family: controller.settings.fontFamily
                                    font.pixelSize: 11

                                    elide: Text.ElideRight
                                    wrapMode: Text.NoWrap

                                    verticalAlignment: Text.AlignVCenter
                                }

                                Text {
                                    textFormat: Text.PlainText
                                    width: parent.width

                                    text: clipboardItem.modelData.mime

                                    color: controller.settings.islandColors.input.secondaryText

                                    font.family: controller.settings.fontFamily
                                    font.pixelSize: 10

                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Delete one history entry (shown while the row is hovered).
                        Item {
                            id: deleteButton

                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter

                            width: 26
                            height: 26

                            visible: clipboardHover.hovered

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: controller.settings.islandColors.input.accent
                                opacity: deleteHover.hovered ? 0.22 : 0
                            }

                            AdaptiveIcon {
                                settings: controller.settings

                                anchors.centerIn: parent

                                width: 14
                                height: 14

                                source: controller.settings.inputIconSource("trash")

                                tintColor: controller.settings.islandColors.input.secondaryText

                            }

                            HoverHandler {
                                id: deleteHover
                                cursorShape: Qt.PointingHandCursor
                            }
                        }

                        HoverHandler {
                            id: clipboardHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        // One handler decides between "delete" and "paste" so
                        // the two never fire together.
                        TapHandler {
                            onTapped: (eventPoint) => {
                                if (deleteButton.visible && deleteButton.contains(
                                        deleteButton.mapFromItem(
                                            clipboardItem,
                                            eventPoint.position.x,
                                            eventPoint.position.y))) {
                                    controller.inputManager.deleteClipboardItem(clipboardItem.modelData.id)
                                    return
                                }

                                controller.inputManager.restoreClipboardItem(clipboardItem.modelData)
                            }
                        }
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent

                        visible:
                            controller.filteredClipboardItems.length === 0
                            && !controller.inputManager.clipboardLoading

                        text: controller.inputManager.clipboardError
                            || "No clipboard items"

                        color: controller.settings.islandColors.input.secondaryText

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11
                    }
                }

                // Alpha mask (R57): dissolves into any background, unlike the old
                // painted strips of one surface colour.
                ScrollEdgeMask {
                    id: clipboardListViewEdgeMask

                    view: clipboardListView
                    fadeSize: controller.settings.inputPopupEdgeFadeSize
                    strength: controller.settings.inputPopupEdgeFadeStrength
                }
            }
        }
}    

