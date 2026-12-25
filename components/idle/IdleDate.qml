import QtQuick

Item {
    id: root

    required property var settings
    required property var timeSource
    required property real revealProgress

    readonly property real naturalWidth: dateText.implicitWidth

    implicitWidth: naturalWidth

    implicitHeight: Math.max(root.settings.dateFontSize + 2, 12)

    width: implicitWidth
    height: implicitHeight

    clip: true

    // No independent animation.
    // Opacity follows the Island morph progress.
    opacity: Math.max(0.0, Math.min(1.0, root.revealProgress))

    Text {
        textFormat: Text.PlainText
        id: dateText

        anchors.fill: parent

        text: Qt.formatDateTime(root.timeSource.date, root.settings.dateFormat)

        horizontalAlignment: Text.AlignHCenter

        verticalAlignment: Text.AlignVCenter

        color: root.settings.islandDateColor

        font.family: root.settings.fontFamily

        font.pixelSize: root.settings.dateFontSize

        font.weight: root.settings.normalFontWeight

        font.letterSpacing: root.settings.letterSpacing

        font.capitalization: Font.AllUppercase

        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }
}