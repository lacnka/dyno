import QtQuick

// One line or two at the top of a tab that says what the tab is for.
Text {
    id: root

    required property var settings

    width: parent ? parent.width : 400
    visible: root.text !== ""

    // A caption between cards, not a row.
    readonly property bool boxedByItself: true

    textFormat: Text.PlainText
    wrapMode: Text.WordWrap

    color: root.settings.popupColors.common.secondaryText
    font.family: root.settings.fontFamily
    font.pixelSize: root.settings.textSize(11)
    font.weight: root.settings.normalFontWeight
}
