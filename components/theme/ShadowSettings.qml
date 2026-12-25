import QtQuick
import "Glass.js" as Glass
import "ThemeTints.js" as ThemeTints

QtObject {

    required property var preferences

    // The active theme's accent, which the shadow follows by default (R70).
    property color accent: "#000000"

    readonly property bool enabled: preferences.shadowEnabled

    // Black while the colour cannot be told.
    readonly property color baseColor: ThemeTints.hexOf(preferences.shadowColor, { accent: accent }) || "#000000"

    readonly property color color:
        Qt.rgba(baseColor.r, baseColor.g, baseColor.b, Math.max(0, Math.min(1, preferences.shadowOpacity)))

    // Around a pane of glass: too faint for Hyprland to blur what is behind it.
    readonly property color glassColor: Qt.rgba(color.r, color.g, color.b, Math.min(color.a, Glass.THRESHOLD - 0.01))

    readonly property real blur: preferences.shadowBlur

    readonly property real spread: preferences.shadowSpread

    readonly property real offsetX: preferences.shadowOffsetX

    readonly property real offsetY: preferences.shadowOffsetY
}
