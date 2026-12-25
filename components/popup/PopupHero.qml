import QtQuick
import QtQuick.Shapes
import "../layout/CornerShape.js" as CornerShape
import "../theme/Oklch.js" as Oklch

// The coloured header card of a popup (R56): a diagonal gradient in the
// palette's accent, lit from the top left, a second hue glowing in the far
// corner and a thin light rim. The colours come from Oklch.hero(), which
// keeps white text readable on every palette (tests/unit/oklch.test.cjs).
// Use `ink` and `inkSoft` for text on it and `chip` for buttons.
//
// Drawn once per colour or size change: no timer and no animation.
Item {
    id: root

    property color accent: "#0A84FF"
    property real radius: 18

    // The corners of Settings > Island > Shape, as in SmoothRectangle.
    property real smoothness: 0

    readonly property var tones: Oklch.hero(root.accent)
    readonly property color ink: root.tones.ink
    readonly property color inkSoft: root.tones.inkSoft
    readonly property color chip: root.tones.chip

    // The rim is one device pixel inside the edge, with a concentric corner.
    readonly property real rimWidth: 1

    readonly property real reach: Math.max(root.width, root.height)

    readonly property string outline: CornerShape.path(0, 0, root.width, root.height, root.radius, root.smoothness)
    readonly property string innerOutline: CornerShape.path(root.rimWidth, root.rimWidth,
                                                            root.width - 2 * root.rimWidth, root.height - 2 * root.rimWidth,
                                                            Math.max(0, root.radius - root.rimWidth), root.smoothness)

    default property alias content: contentItem.data

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // The gradient, top left to bottom right.
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: root.width; y2: root.height
                GradientStop { position: 0; color: root.tones.top }
                GradientStop { position: 1; color: root.tones.bottom }
            }
            PathSvg { path: root.outline }
        }

        // A soft light falling from above the top-left corner.
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: root.width * 0.15; centerY: -root.height * 0.25
                centerRadius: root.reach * 0.8
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: root.tones.light }
                GradientStop { position: 1; color: "transparent" }
            }
            PathSvg { path: root.outline }
        }

        // The second hue glowing in the bottom-right corner.
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: root.width; centerY: root.height * 1.1
                centerRadius: root.reach * 0.7
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: root.tones.glow }
                GradientStop { position: 1; color: "transparent" }
            }
            PathSvg { path: root.outline }
        }

        // The rim: the ring between the edge and a concentric inner edge,
        // bright at the top and gone by the middle.
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: 0; y2: root.height * 0.6
                GradientStop { position: 0; color: root.tones.rim }
                GradientStop { position: 1; color: "transparent" }
            }
            PathSvg { path: root.outline }
            PathSvg { path: root.innerOutline }
        }
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
