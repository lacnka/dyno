import QtQuick

// The small grey note under a setting. It sits between cards, never in one.
Text {
    required property var settings
    property int size: 11
    readonly property bool boxedByItself: true

    width: parent ? parent.width : 0
    textFormat: Text.PlainText
    wrapMode: Text.WordWrap
    color: settings.popupColors.common.secondaryText
    font.family: settings.fontFamily
    font.pixelSize: settings.textSize(size)
    font.weight: settings.normalFontWeight
}
