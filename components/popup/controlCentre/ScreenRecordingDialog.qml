import QtQuick

// The options of a screen recording (a right click on its tile).
ControlCentreDialog {
    id: root

    required property bool microphoneEnabled
    required property bool recordingBusy

    signal microphoneToggled(bool enabled)
    signal closeRequested()

    title: "Screen Recording"

    onOutsideClicked: root.closeRequested()

    Item {
        width: parent.width
        height: Math.max(label.implicitHeight, microphoneSwitch.height)

        DialogText {
            id: label

            anchors.verticalCenter: parent.verticalCenter

            settings: root.settings
            text: "Microphone"
            color: root.settings.popupColors.controlCentre.text
        }

        ConnectivityToggle {
            id: microphoneSwitch

            anchors.right: parent.right

            settings: root.settings
            checked: root.microphoneEnabled
            available: !root.recordingBusy

            onToggled: root.microphoneToggled(checked)
        }
    }

    DialogText {
        settings: root.settings
        text: root.recordingBusy
            ? "Stop the current recording before changing this setting."
            : "Include microphone audio in your screen recordings."
    }

    buttons: DialogButton {
        settings: root.settings
        prominent: true
        text: "Done"
        onTapped: root.closeRequested()
    }
}
