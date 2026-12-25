import QtQuick
import "../../layout"
import "../../animations/containers"
import ".."
import "../../theme"

MotionReveal {
    id: pickerRoot

    required property var controller

    settings: controller.settings

    active: controller.active && controller.layoutPickerOpen

    profile: "dialog"

    z: 20

    // =================================
    // PUBLIC SEARCH FOCUS
    // =================================

    function focusSearch() {

        if (
            !controller.active
            || !controller.layoutPickerOpen
        ) {
            return
        }

        layoutSearchInput.forceActiveFocus()
    }

    // The picker's cards sit 12 px in from the popup edge.
    readonly property real cardRadius: controller.settings.nestedRadius(controller.sharedSurfaceRadius, 12)

    Column {
                anchors.fill: parent
                anchors.margins: 12

                spacing: 9

                // Header
                Item {
                    width: parent.width
                    height: 32

                    Text {
                        textFormat: Text.PlainText
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        text: "Add keyboard input"

                        color: controller.settings.islandColors.input.text

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 15
                        font.weight: Font.Medium
                    }

                    IconButton {
                        width: 30
                        height: 30
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        radius: pickerRoot.cardRadius
                        settings: controller.settings
                        hoverColor: controller.settings.islandColors.input.hover
                        icon.width: 16
                        icon.height: 16
                        icon.source: controller.settings.inputIconSource("close")
                        icon.tintColor: controller.settings.islandColors.input.text
                        onTapped: controller.layoutPickerOpen = false
                    }
                }

                // Search
                SmoothRectangle {
                    width: parent.width
                    height: 34

                    radius: pickerRoot.cardRadius
                    smoothness: controller.settings.cornerSmoothness

                    color: controller.settings.islandColors.input.card

                    TextInput {
                        id: layoutSearchInput

                        focus: controller.active && controller.layoutPickerOpen

                        selectionColor: controller.settings.islandColors.input.accent
                        selectedTextColor: controller.settings.textOnAccentColor

                        activeFocusOnPress: true
                        selectByMouse: true
                        cursorVisible: activeFocus

                        anchors.fill: parent

                        anchors.leftMargin: 10
                        anchors.rightMargin: 10

                        text: controller.layoutSearch

                        color: controller.settings.islandColors.input.text

                        font.family: controller.settings.fontFamily
                        font.pixelSize: 11

                        verticalAlignment: TextInput.AlignVCenter

                        onTextChanged: controller.layoutSearch = text

                        Text {
                            textFormat: Text.PlainText
                            anchors.fill: parent

                            text: "Search language..."

                            color: controller.settings.islandColors.input.secondaryText

                            font: layoutSearchInput.font

                            verticalAlignment: Text.AlignVCenter

                            visible: layoutSearchInput.text.length === 0
                        }
                    }
                }

                // Available layouts viewport
                Item {

                    width: parent.width
                    height: parent.height - 95

                    ListView {
                        id: layoutOptionList

                        layer.enabled: layoutOptionListEdgeMask.active
                        layer.effect: layoutOptionListEdgeMask.effect

                        anchors.fill: parent

                        clip: true
                        spacing: 5

                        model: controller.addableLayouts

                        delegate: SmoothRectangle {
                            id: layoutOption

                            required property var modelData

                            width: layoutOptionList.width
                            height: 42

                            radius: pickerRoot.cardRadius
                            smoothness: controller.settings.cornerSmoothness

                            color: optionHover.hovered
                                ? controller.settings.islandColors.input.hover
                                : controller.settings.islandColors.input.card

                            Row {
                                anchors.fill: parent

                                anchors.leftMargin: 11
                                anchors.rightMargin: 11

                                spacing: 10

                                Text {
                                    textFormat: Text.PlainText
                                    width: 32
                                    height: parent.height

                                    text: layoutOption.modelData.code.toUpperCase()

                                    color: controller.settings.islandColors.input.accent

                                    font.family: controller.settings.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.Bold

                                    verticalAlignment: Text.AlignVCenter
                                }

                                Text {
                                    textFormat: Text.PlainText
                                    height: parent.height

                                    text: layoutOption.modelData.name

                                    color: controller.settings.islandColors.input.text

                                    font.family: controller.settings.fontFamily
                                    font.pixelSize: 11

                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            HoverHandler {
                                id: optionHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                enabled: !controller.inputManager.layoutConfigBusy

                                onTapped: {
                                    if (
                                        controller.inputManager.addKeyboardLayout(layoutOption.modelData.code)
                                    ) {
                                        controller.layoutPickerOpen = false
                                    }
                                }
                            }
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.centerIn: parent

                            visible: controller.addableLayouts.length === 0

                            text: "No matching layouts"

                            color: controller.settings.islandColors.input.secondaryText

                            font.family: controller.settings.fontFamily
                            font.pixelSize: 11
                        }
                    }                                                  

                    // Alpha mask (R57): dissolves into any background, unlike the old
                    // painted strips of one surface colour.
                    ScrollEdgeMask {
                        id: layoutOptionListEdgeMask

                        view: layoutOptionList
                        fadeSize: controller.settings.inputPopupEdgeFadeSize
                        strength: controller.settings.inputPopupEdgeFadeStrength
                    }
                }
            }
}