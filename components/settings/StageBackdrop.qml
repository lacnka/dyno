import QtQuick
import QtQuick.Shapes
import "../theme/Oklch.js" as Oklch
import "../layout/Plot.js" as Plot

// The shared background of the Settings pictures (R56): the surface washed
// with the accent, and soft glows placed on a golden-ratio lattice
// (Plot.goldenSpots), so they spread evenly on any size. The glows are
// analogous hues (Oklch.glows), so where they overlap they blend into one
// colour family. Everything comes from the palette. Drawn once per colour or
// size change; `drift` (0 at the start of a scene, 1 at rest) moves the glows
// a few pixels while a scene plays and nothing at all at rest.
Item {
    id: root

    required property var settings

    property color accent: root.settings.popupColors.common.accent
    property real radius: 18
    property real drift: 1
    property int glows: 3

    readonly property bool dark: root.settings.isDarkAppearance
    readonly property var hues: Oklch.glows(root.accent, root.dark, Math.max(1, root.glows))
    readonly property var spots: Plot.goldenSpots(root.glows)
    readonly property color base:
        Oklch.wash(root.settings.popupColors.common.surfaceContainer, root.accent, root.dark, root.dark ? 0.02 : 0.01)
    readonly property real glowAlpha: root.dark ? 0.3 : 0.24
    readonly property real reach: Math.max(root.width, root.height)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: root.base
            PathRectangle { width: root.width; height: root.height; radius: root.radius }
        }
    }

    Repeater {
        model: root.glows

        Shape {
            id: glow

            required property int index

            readonly property var spot: root.spots[glow.index]
            // Alternate sides of travel, at most 14 px, gone at rest.
            readonly property real shift: (1 - root.drift) * 14 * (glow.index % 2 === 0 ? 1 : -1)

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: glow.spot.x * root.width + glow.shift
                    centerY: glow.spot.y * root.height
                    centerRadius: root.reach * 0.42
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0; color: Oklch.withAlpha(root.hues[glow.index], root.glowAlpha) }
                    GradientStop { position: 1; color: "transparent" }
                }
                PathRectangle { width: root.width; height: root.height; radius: root.radius }
            }
        }
    }
}
