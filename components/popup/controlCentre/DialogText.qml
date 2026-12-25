import QtQuick

// A line of text in a ControlCentreDialog, as wide as the box.
Text {
    required property var settings

    width: parent ? parent.width : 0

    textFormat: Text.PlainText
    wrapMode: Text.WordWrap

    color: settings.popupColors.controlCentre.secondaryText

    font.family: settings.fontFamily
    font.pixelSize: settings.controlCentreDialogFontSize
}
