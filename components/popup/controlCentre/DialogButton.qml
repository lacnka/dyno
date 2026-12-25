import QtQuick
import ".."

// A button of a ControlCentreDialog; `prominent` for the one that does it.
CapsuleButton {
    property bool prominent: false

    width: settings.controlCentreDialogButtonWidth
    height: settings.controlCentreDialogButtonHeight

    color: prominent ? settings.popupColors.controlCentre.accent : settings.popupColors.controlCentre.card
    textColor: prominent ? settings.popupColors.common.textOnAccent : settings.popupColors.controlCentre.text

    fontSize: settings.controlCentreDialogFontSize
    weight: prominent ? Font.Medium : Font.Normal
}
