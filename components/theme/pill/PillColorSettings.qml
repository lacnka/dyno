import QtQuick
import "PillPalette.js" as PillPalette

QtObject {
    id: root

    required property string themeId
    required property string appearanceMode

    // Colour of the playing cover and how strongly it tints the module
    // content (0 = theme colours only). Both are animated by IslandSettings.
    property color mediaAccent: "#808080"
    property real mediaStrength: 0

    // `base` moved towards the artwork colour by `weight` (0-1) of the
    // current strength. Palette values are strings, so they are converted.
    // Linear in RGB, so animating `mediaAccent` / `mediaStrength` glides.
    function tinted(base, weight) {
        const from = Qt.color(base)
        const k = Math.max(0, Math.min(1, root.mediaStrength * weight))

        return Qt.rgba(
            from.r + (root.mediaAccent.r - from.r) * k,
            from.g + (root.mediaAccent.g - from.g) * k,
            from.b + (root.mediaAccent.b - from.b) * k,
            from.a
        )
    }

    readonly property var resolvedPalette: PillPalette.getPillPalette(root.themeId, root.appearanceMode)

    // Base / clear surface
    readonly property color clearSurfaceColor: resolvedPalette.clearSurfaceColor

    // Module content
    readonly property color moduleIconColor: tinted(resolvedPalette.moduleIconColor, 0.9)

    readonly property color moduleLabelColor: tinted(resolvedPalette.moduleLabelColor, 0.9)

    // Clock and date
    readonly property color moduleClockColor: tinted(resolvedPalette.moduleClockColor, 0.9)

    readonly property color moduleSecondaryColor: tinted(resolvedPalette.moduleSecondaryColor, 0.6)

    // Interaction
    readonly property color activeColor: tinted(resolvedPalette.activeColor, 0.5)
}