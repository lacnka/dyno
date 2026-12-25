import QtQuick
import "../layout"

// The small tinted tile at the start of a settings row: a Settings icon
// (assets/icons/settings/<name>.svg) in the accent colour on a soft accent
// square, so a row is found by its picture as well as by its words.
Rectangle {
    id: root

    required property var settings
    property string icon: ""

    readonly property color accent: settings.popupColors.common.accent

    width: 30
    height: 30
    radius: 9

    visible: root.icon !== ""

    color: Qt.rgba(accent.r, accent.g, accent.b, settings.isDarkAppearance ? 0.18 : 0.12)
    antialiasing: true

    AdaptiveIcon {
        anchors.centerIn: parent

        width: 16
        height: 16

        settings: root.settings
        source: root.icon !== "" ? root.settings.settingsIconSource(root.icon) : ""
        // The accent is too light on the pale light-mode tile; the darker
        // "on accent container" tone reads better there.
        tintColor: root.settings.isDarkAppearance
            ? root.accent
            : root.settings.popupColors.common.textOnAccentContainer
    }
}
