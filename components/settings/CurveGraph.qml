import QtQuick
import QtQuick.Shapes
import "../data/WindowAnimations.js" as WindowAnimations

// The line of an animation curve (R70): time from left to right, the way from
// bottom to top. The ends of the way are drawn as two faint lines; a curve
// that overshoots goes past them.
Item {
    id: root

    // A curve of WindowAnimations.js.
    required property var curve
    required property color ink
    property real thickness: 2
    property bool guides: false
    property int steps: 48

    // How much of the way the height shows.
    property real low: -0.35
    property real high: 1.35

    function yOf(way) {
        return root.height * (1 - (way - root.low) / (root.high - root.low))
    }

    readonly property var line: root.curve && root.width > 0 && root.height > 0
        ? WindowAnimations.samples(root.curve, root.steps).map(p => Qt.point(p[0] * root.width, root.yOf(Math.max(root.low, Math.min(root.high, p[1])))))
        : []

    Repeater {
        model: root.guides ? [0, 1] : []

        Rectangle {
            required property var modelData
            y: root.yOf(modelData)
            width: root.width
            height: 1
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.22)
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: root.thickness
            strokeColor: root.ink
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: root.line }
        }
    }
}
