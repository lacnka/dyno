import QtQuick
import ".."

// "Connect to Wi-Fi": asks for the password of a network.
ControlCentreDialog {
    id: root

    property string networkName: ""
    property bool submitting: false
    property bool passwordVisible: false

    property alias password: passwordInput.text

    signal cancelled()
    signal submitted(string password)
    // The owner of errorText clears it: setting it here would cut the tie to the
    // owner, and no later error would show (R75).
    signal passwordEdited()

    maximumWidth: 340
    title: "Connect to Wi-Fi"

    // A click beside it would throw away what was typed.
    closesOnOutsideClick: false

    focus: root.open

    function takeFocus() {
        if (!root.open)
            return

        root.passwordVisible = false

        Qt.callLater(() => {
            if (root.open)
                passwordInput.forceActiveFocus()
        })
    }

    onOpenChanged: root.takeFocus()
    Component.onCompleted: root.takeFocus()

    // The Connect button and Enter in the password field (R67: Enter did nothing).
    function submit() {
        if (root.open && passwordInput.text.trim().length > 0 && !root.submitting)
            root.submitted(passwordInput.text)
    }

    DialogText {
        settings: root.settings
        text: root.networkName
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }

    Rectangle {
        width: parent.width
        height: 34

        radius: root.settings.capsuleRadius(width, height)
        color: root.settings.popupColors.controlCentre.card

        border.width: 1
        border.color:
            passwordInput.activeFocus
            ? root.settings.popupColors.controlCentre.accent
            : root.settings.popupColors.controlCentre.outline

        TextInput {
            id: passwordInput

            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 52

            focus: root.open
            activeFocusOnPress: true
            selectByMouse: true
            cursorVisible: activeFocus
            clip: true

            echoMode: root.passwordVisible ? TextInput.Normal : TextInput.Password

            color: root.settings.popupColors.controlCentre.text
            selectionColor: root.settings.popupColors.controlCentre.accent
            selectedTextColor: root.settings.popupColors.common.textOnAccent

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.controlCentreDialogFontSize

            verticalAlignment: TextInput.AlignVCenter

            onTextEdited: root.passwordEdited()
            onAccepted: root.submit()
        }

        Text {
            textFormat: Text.PlainText
            anchors.fill: parent
            anchors.leftMargin: 10

            visible: passwordInput.text.length === 0
            text: "Password"

            color: root.settings.popupColors.controlCentre.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.controlCentreDialogFontSize

            verticalAlignment: Text.AlignVCenter
        }

        CapsuleButton {
            anchors.right: parent.right
            anchors.rightMargin: 5
            anchors.verticalCenter: parent.verticalCenter

            width: 42
            height: 24

            color: "transparent"
            settings: root.settings
            text: root.passwordVisible ? "Hide" : "Show"
            textColor: root.settings.popupColors.controlCentre.accent
            fontSize: root.settings.controlCentreDialogFontSize
            weight: Font.Medium
            tapEnabled: root.open && !root.submitting

            onTapped: {
                root.passwordVisible = !root.passwordVisible
                passwordInput.forceActiveFocus()
            }
        }
    }

    buttons: [
        DialogButton {
            settings: root.settings
            text: "Cancel"
            tapEnabled: root.open && !root.submitting
            onTapped: root.cancelled()
        },
        DialogButton {
            settings: root.settings
            prominent: true
            opacity: passwordInput.text.trim().length > 0 && !root.submitting ? 1 : 0.45
            text: root.submitting ? "Connecting..." : "Connect"
            tapEnabled: root.open && passwordInput.text.trim().length > 0 && !root.submitting
            onTapped: root.submit()
        }
    ]
}
