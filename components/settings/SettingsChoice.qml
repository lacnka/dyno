import QtQuick
import "../layout"

// Pick one of a few options.
// options: [{ value: "celsius", label: "Celsius", icon: "sun" }, ...]
//
// Up to three options show as a row of buttons; more than that (or with
// `dropdown: true`) show as a dropdown menu, so long lists never fill the
// page. `icon` (optional) puts an icon tile before the title; an option's
// `icon` (optional) shows inside its button or menu row.
Column {
    id: root

    required property var settings
    required property string title
    required property var options
    required property string value

    property string description: ""
    property string icon: ""

    // null = automatic (more than three options).
    property var dropdown: null

    readonly property bool usesDropdown:
        root.dropdown === null
        ? (root.options ? root.options.length > 3 : false)
        : root.dropdown === true

    // For tests.
    readonly property alias dropdownItem: dropdownLoader.item

    signal valueEdited(string nextValue)

    width: parent ? parent.width : 360
    spacing: 8

    // Like every other row that does nothing now (a dropdown dims itself).
    opacity: root.enabled || root.usesDropdown ? 1 : 0.45

    // The same 8 px of air above and below as every other settings row (the
    // dropdown form already has it inside its own 48 px line).
    topPadding: root.usesDropdown ? 0 : 8
    bottomPadding: root.usesDropdown ? 0 : 8

    readonly property var colors: root.settings.popupColors.common

    Item {
        width: parent.width
        height: Math.max(iconTile.visible ? iconTile.height : 0, titleColumn.implicitHeight)

        visible: !root.usesDropdown

        SettingsRowIcon {
            id: iconTile

            settings: root.settings
            icon: root.icon

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
        }

        Column {
            id: titleColumn

            anchors.left: iconTile.visible ? iconTile.right : parent.left
            anchors.leftMargin: iconTile.visible ? 12 : 0
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            spacing: 3

            Text {
                width: parent.width

                textFormat: Text.PlainText
                text: root.title

                color: root.colors.text

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: Font.Medium

                elide: Text.ElideRight
            }

            SettingsHint {
                settings: root.settings
                size: 10
                visible: root.description !== ""
                text: root.description
            }
        }
    }

    Flow {
        // The buttons line up with the title, not with the icon tile.
        x: iconTile.visible ? iconTile.width + 12 : 0
        width: parent.width - x
        spacing: 8

        visible: !root.usesDropdown

        Repeater {
            model: root.usesDropdown ? [] : root.options

            delegate: Rectangle {
                id: option

                required property var modelData

                readonly property bool selected: root.value === modelData.value
                readonly property string optionIcon: modelData.icon || ""

                width: Math.max(96, optionRow.implicitWidth + 24)
                height: 34

                radius: 10

                color: option.selected
                    ? root.colors.accentContainer
                    : optionArea.containsMouse
                        ? Qt.tint(root.colors.surfaceContainerHigh, root.colors.hover)
                        : root.colors.surfaceContainerHigh

                Behavior on color {
                    enabled: root.settings.motion.global.motionEnabled
                    ColorAnimation { duration: 140 }
                }

                Row {
                    id: optionRow

                    anchors.centerIn: parent
                    spacing: 6

                    AdaptiveIcon {
                        anchors.verticalCenter: parent.verticalCenter

                        width: 14
                        height: 14
                        visible: option.optionIcon !== ""

                        settings: root.settings
                        source: option.optionIcon !== ""
                            ? root.settings.settingsIconSource(option.optionIcon)
                            : ""
                        tintColor: option.selected
                            ? root.colors.textOnAccentContainer
                            : root.colors.secondaryText
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter

                        textFormat: Text.PlainText
                        text: option.modelData.label

                        color: option.selected
                            ? root.colors.textOnAccentContainer
                            : root.colors.text
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: option.selected ? Font.Medium : Font.Normal
                    }
                }

                KeyFocus {
                    settings: root.settings
                    role: Accessible.RadioButton
                    words: root.title + ": " + option.modelData.label
                    Accessible.checked: option.selected
                    onActivated: root.valueEdited(option.modelData.value)
                }

                MouseArea {
                    id: optionArea

                    anchors.fill: parent

                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: root.valueEdited(option.modelData.value)
                }
            }
        }
    }

    Loader {
        id: dropdownLoader

        width: parent.width
        active: root.usesDropdown
        visible: active

        sourceComponent: SettingsDropdown {
            width: dropdownLoader.width

            settings: root.settings
            title: root.title
            description: root.description
            icon: root.icon
            options: root.options
            value: root.value

            onValueEdited: next => root.valueEdited(next)
        }
    }
}
