import QtQuick
import "../data/SpecialCharacters.js" as SpecialCharacters

// Characters that are hard to type: pick a group or search by name
// ("euro", "e acute", "arrow"), then click one to copy it.
Column {
    id: root

    required property var settings

    // The heading of the card (the page names it, so search finds it).
    property string title: ""

    signal characterPicked(string text)

    readonly property var colors: settings.popupColors.common
    readonly property var groups: SpecialCharacters.groups()

    property string groupId: "accents"
    // The character copied last (shown for a moment).
    property string copied: ""

    readonly property var shown: searchField.text.trim() !== ""
        ? SpecialCharacters.search(searchField.text, 120)
        : (SpecialCharacters.group(root.groupId) || { items: [] }).items

    // For tests.
    readonly property alias searchField: searchField

    width: parent ? parent.width : 560
    spacing: 10

    Item {
        width: parent.width
        height: Math.max(titleColumn.implicitHeight, 30)

        Column {
            id: titleColumn

            anchors.left: parent.left
            anchors.right: copiedBadge.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                textFormat: Text.PlainText
                text: root.title
                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: Font.Medium
            }

            SettingsHint {
                settings: root.settings
                text: "Click a character to copy it, then paste it anywhere with Ctrl + V."
            }
        }

        Rectangle {
            id: copiedBadge

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: copiedText.implicitWidth + 18
            height: 26
            radius: 13
            color: root.colors.accentContainer

            opacity: copiedTimer.running ? 1 : 0
            visible: opacity > 0
            scale: copiedTimer.running ? 1 : 0.85

            Behavior on opacity {
                enabled: root.settings.motion.global.motionEnabled
                NumberAnimation { duration: 160 }
            }
            Behavior on scale {
                enabled: root.settings.motion.global.motionEnabled
                NumberAnimation { duration: 220; easing.type: Easing.OutBack }
            }

            Text {
                id: copiedText
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: "Copied " + root.copied
                color: root.colors.textOnAccentContainer
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(11)
                font.weight: Font.DemiBold
            }
        }
    }

    SettingsSearchField {
        id: searchField

        width: parent.width
        settings: root.settings
        placeholder: "Search characters: euro, e acute, arrow, degree…"
    }

    Flow {
        width: parent.width
        spacing: 6
        visible: searchField.text.trim() === ""

        Repeater {
            model: root.groups

            SettingsPill {
                required property var modelData

                settings: root.settings
                label: modelData.title
                selected: root.groupId === modelData.id

                onClicked: root.groupId = modelData.id
            }
        }
    }

    Flow {

        width: parent.width
        spacing: 4

        Repeater {
            model: root.shown

            Rectangle {
                id: cell

                required property var modelData

                width: 38
                height: 38
                radius: 9

                color: cellArea.pressed ? root.colors.pressed
                    : cellArea.containsMouse ? root.colors.accentContainer
                    : root.colors.surfaceContainerHigh
                scale: cellArea.pressed ? 0.92 : 1

                Behavior on scale {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 110 }
                }

                Accessible.role: Accessible.Button
                Accessible.name: "Copy " + modelData.name

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: cell.modelData.text
                    color: cellArea.containsMouse ? root.colors.textOnAccentContainer : root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: cell.modelData.text.length > 1 ? 12 : 16
                }

                MouseArea {
                    id: cellArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: {
                        root.copied = cell.modelData.text
                        copiedTimer.restart()
                        root.characterPicked(cell.modelData.text)
                    }
                }
            }
        }
    }

    // How many characters are shown.
    Text {
        width: parent.width
        textFormat: Text.PlainText
        elide: Text.ElideRight
        text: root.shown.length === 0 ? "No character matches “" + searchField.text + "”."
            : root.shown.length + " characters"
        color: root.colors.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }

    Timer {
        id: copiedTimer
        interval: 1600
    }
}
