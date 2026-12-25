import QtQuick
import "IdlePalette.js" as IdlePalette

QtObject {
    id: root

    required property string themeId
    required property string appearanceMode

    readonly property var resolvedPalette: IdlePalette.getIdlePalette(root.themeId, root.appearanceMode)

    readonly property color surfaceColor: resolvedPalette.surface

    readonly property color outlineColor: resolvedPalette.outline

    readonly property color clockColor: resolvedPalette.clock

    readonly property color dateColor: resolvedPalette.date
}