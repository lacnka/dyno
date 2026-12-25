import QtQuick
import "PopupPalette.js" as PopupPalette

QtObject {
    id: root

    required property string themeId
    required property string appearanceMode
    required property color sharedSurfaceColor

    // Colour of the cover that is playing and how far the accent has moved
    // towards it (0 = the chosen theme). Animated by IslandSettings.
    property color mediaAccent: "#808080"
    property real mediaStrength: 0

    // =================================
    // RESOLVED PALETTE
    // =================================

    readonly property var resolvedPalette:
    PopupPalette.getPopupPalette(
        root.themeId,
        root.appearanceMode,
        root.sharedSurfaceColor,
        root.mediaAccent.toString(),
        root.mediaStrength
    )

    // =================================
    // SHARED COLORS
    // =================================

    readonly property var common: resolvedPalette.common

    // =================================
    // POPUP MODULES
    // =================================

    readonly property var calendar: resolvedPalette.calendar

    readonly property var power: resolvedPalette.power

    readonly property var input: resolvedPalette.input

    readonly property var controlCentre: resolvedPalette.controlCentre
}