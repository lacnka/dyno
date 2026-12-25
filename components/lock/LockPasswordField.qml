import QtQuick
import "../layout"

// Rounded, translucent password field. Enter (or the arrow button) emits
// `submitted` with the text and clears the field at once, so the password is
// not kept in the field while it is checked. A spinner replaces the arrow
// while the check runs.
Item {
    id: root

    required property var settings

    property bool acceptsInput: true
    property bool checking: false
    property string placeholderText: "Enter Password"
    property string fontFamily: "sans-serif"

    signal submitted(string text)
    signal escapePressed()

    readonly property bool hasText: input.length > 0
    readonly property alias inputItem: input

    implicitWidth: 220
    implicitHeight: 34

    function clear() {
        input.clear()
    }

    function focusInput() {
        input.forceActiveFocus()
    }

    function submit() {
        if (!root.acceptsInput || input.length === 0)
            return

        const text = input.text
        input.clear()
        root.submitted(text)
    }

    Rectangle {

        anchors.fill: parent

        radius: height / 2
        color: Qt.rgba(1, 1, 1, input.activeFocus ? 0.26 : 0.2)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, input.activeFocus ? 0.32 : 0.18)

        Behavior on color { ColorAnimation { duration: 140 } }
    }

    Text {
        textFormat: Text.PlainText

        anchors.centerIn: parent
        // A prompt of the system's own can be long.
        width: Math.min(implicitWidth, parent.width - 32)
        elide: Text.ElideRight

        visible: input.length === 0 && !root.checking
        text: root.placeholderText
        color: Qt.rgba(1, 1, 1, 0.62)

        font.family: root.fontFamily
        font.pixelSize: 13
    }

    TextInput {
        id: input

        anchors.left: parent.left
        anchors.right: action.left
        anchors.leftMargin: 16
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter

        echoMode: TextInput.Password
        passwordCharacter: "\u2022"
        passwordMaskDelay: 0

        // Nothing from here may reach the clipboard or other programs.
        selectByMouse: false
        persistentSelection: false
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhHiddenText

        readOnly: root.checking
        horizontalAlignment: TextInput.AlignHCenter
        clip: true

        color: "white"
        selectionColor: Qt.rgba(1, 1, 1, 0.3)
        font.family: root.fontFamily
        font.pixelSize: 15
        font.letterSpacing: 1.5

        Keys.onReturnPressed: root.submit()
        Keys.onEnterPressed: root.submit()
        Keys.onEscapePressed: {
            input.clear()
            root.escapePressed()
        }

        // No copy or cut of the hidden text.
        Keys.onPressed: event => {
            if (event.matches(StandardKey.Copy) || event.matches(StandardKey.Cut) || event.matches(StandardKey.SelectAll))
                event.accepted = true
        }
    }

    Item {
        id: action

        width: 24
        height: 24

        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
            anchors.fill: parent

            radius: width / 2
            color: Qt.rgba(1, 1, 1, arrowArea.containsMouse ? 0.42 : 0.3)

            opacity: root.hasText && !root.checking ? 1 : 0
            scale: root.hasText && !root.checking ? 1 : 0.6

            Behavior on opacity { NumberAnimation { duration: 140 } }
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            AdaptiveIcon {
                settings: root.settings

                anchors.centerIn: parent
                width: 14
                height: 14

                source: root.settings.iconUrl("lock/arrow")
                tintColor: "white"
            }

            MouseArea {
                id: arrowArea

                anchors.fill: parent
                enabled: root.hasText && !root.checking
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: root.submit()
            }
        }

        AdaptiveIcon {
            settings: root.settings

            anchors.centerIn: parent
            width: 16
            height: 16

            visible: root.checking
            source: root.settings.iconUrl("control-centre/spinner")
            tintColor: "white"

            RotationAnimation on rotation {
                running: root.checking
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
            }
        }
    }
}
