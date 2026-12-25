import QtQuick
import "../layout"

// The search box at the top of the Settings sidebar. It only holds the text;
// the window decides what the text finds.
Rectangle {
    id: root

    required property var settings

    property string placeholder: "Search settings"

    // A Settings icon name, and how much can be typed.
    property string icon: "search"
    property alias maximumLength: input.maximumLength

    // The typed text (read it, or set it to "" to clear).
    property alias text: input.text

    // Up and Down move through the results; Enter opens the chosen one.
    signal moveRequested(int delta)
    signal activated()

    // For tests.
    readonly property alias input: input

    function clear() {
        input.text = ""
    }

    function focusField() {
        input.forceActiveFocus()
    }

    height: 32
    radius: 10

    color: root.settings.popupColors.common.surfaceContainer

    border.width: input.activeFocus ? 1 : 0
    border.color: root.settings.popupColors.common.accent

    AdaptiveIcon {
        id: glass

        x: 10
        anchors.verticalCenter: parent.verticalCenter

        width: 14
        height: 14

        settings: root.settings
        source: root.settings.settingsIconSource(root.icon)
        tintColor: root.settings.popupColors.common.secondaryText
        tintEnabled: true
    }

    TextInput {
        id: input

        anchors.left: glass.right
        anchors.leftMargin: 8
        anchors.right: clearButton.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter

        maximumLength: 64
        clip: true
        selectByMouse: true

        color: root.settings.popupColors.common.text
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(12)

        // Escape clears the text first; with nothing typed it reaches the
        // window-wide Escape shortcut, which closes Settings.
        Keys.onShortcutOverride: event => {
            if (event.key === Qt.Key_Escape && input.text !== "")
                event.accepted = true
        }

        Keys.onEscapePressed: event => {
            if (input.text !== "")
                input.text = ""
            else
                event.accepted = false
        }

        Keys.onDownPressed: root.moveRequested(1)
        Keys.onUpPressed: root.moveRequested(-1)
        Keys.onReturnPressed: root.activated()
        Keys.onEnterPressed: root.activated()

        Text {
            textFormat: Text.PlainText
            visible: input.text.length === 0

            text: root.placeholder

            color: root.settings.popupColors.common.secondaryText
            font: input.font
        }
    }

    Item {
        id: clearButton

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter

        width: input.text !== "" ? 22 : 0
        height: 22
        visible: input.text !== ""

        AdaptiveIcon {
            anchors.centerIn: parent
            width: 14
            height: 14
            settings: root.settings
            source: root.settings.inputIconSource("close")
            tintColor: root.settings.popupColors.common.secondaryText
        }

        MouseArea {
            objectName: "clearSearch"
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            onClicked: {
                input.text = ""
                input.forceActiveFocus()
            }
        }
    }
}
