import QtQuick

// "Shut down?" and the like: nothing that ends the session happens without it.
ControlCentreDialog {
    id: root

    required property string action
    required property bool busy

    signal confirmRequested()
    signal cancelRequested()

    readonly property var actionCopy: {
        const copy = root.settings.controlCentrePowerDialogCopy

        return copy[root.action] || copy.fallback
    }

    readonly property color confirmColor:
        action === "shutdown" ? settings.popupColors.common.error
        : action === "reboot" ? settings.popupColors.common.warning
        : settings.popupColors.controlCentre.accent

    readonly property color confirmForeground:
        action === "shutdown" ? settings.popupColors.common.textOnError
        : action === "reboot" ? settings.popupColors.common.textOnWarning
        : settings.popupColors.common.textOnAccent

    card.objectName: "powerDialogCard"

    title: actionCopy.title

    closesOnOutsideClick: !busy
    onOutsideClicked: root.cancelRequested()

    DialogText {
        settings: root.settings
        visible: text !== ""
        text: root.actionCopy.message
    }

    buttons: [
        DialogButton {
            settings: root.settings
            text: "Cancel"
            tapEnabled: !root.busy
            onTapped: root.cancelRequested()
        },
        DialogButton {
            settings: root.settings
            prominent: true
            color: root.busy ? root.settings.popupColors.controlCentre.card : root.confirmColor
            text: root.busy ? "Working..." : root.actionCopy.confirm
            textColor: root.busy ? root.settings.popupColors.controlCentre.text : root.confirmForeground
            tapEnabled: !root.busy
            onTapped: root.confirmRequested()
        }
    ]
}
