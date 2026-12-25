
import QtQuick

Text {
    textFormat: Text.PlainText
    id: root

    required property var settings
    required property string title

    text: root.title

    color: root.settings.islandColors.controlCentre.text

    font.family: root.settings.fontFamily

    font.pixelSize: root.settings.controlCentreDetailsHeaderFontSize

    font.weight: Font.Medium

    verticalAlignment: Text.AlignVCenter

    elide: Text.ElideRight
}
