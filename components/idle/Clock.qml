import QtQuick

Item {
    id: root

    required property var settings
    required property var timeSource

    // The text shown (for tests).
    readonly property alias text: clockText.text

    implicitWidth: clockText.implicitWidth
    implicitHeight: settings.pillHeight

    width: implicitWidth
    height: implicitHeight
    Text {
        textFormat: Text.PlainText
        id: clockText

        anchors.centerIn: parent

        text: Qt.formatDateTime(root.timeSource.date, root.settings.idleClockFormat)

        color: root.settings.idleColors.clockColor

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.clockFontSize
        font.weight: root.settings.mediumFontWeight
        font.letterSpacing: root.settings.letterSpacing
        font.features: { "tnum": 1 }
    }
}
