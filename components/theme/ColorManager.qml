import QtQuick
import "PaletteCatalog.js" as PaletteCatalog

// The chosen theme's palette, plus the few colours read by name.
QtObject {
    property string themeId: "pixel-blue"
    property string appearanceMode: "dark"

    readonly property var palette: PaletteCatalog.getPalette(themeId, appearanceMode)

    readonly property color surface: palette.surface
    readonly property color surfaceContainerHigh: palette.surfaceContainerHigh
    readonly property color surfaceOutline: palette.surfaceOutline
    readonly property color textOnSurface: palette.textOnSurface
    readonly property color primary: palette.primary
}
