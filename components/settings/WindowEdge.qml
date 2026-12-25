import QtQuick
import QtQuick.Shapes
import "../data/WindowPicture.js" as WindowPicture

// The border of a drawn window (R70): the outline of its frame with the window
// cut out of it, in one colour or a gradient at Hyprland's angle.
Shape {
    id: root

    // The two outlines (WindowPicture.outline).
    required property string frame
    required property string body
    required property var shades
    property real angle: 0

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        fillGradient: LinearGradient {
            readonly property var line: WindowPicture.gradientLine(root.width, root.height, root.angle)
            x1: line.x1; y1: line.y1; x2: line.x2; y2: line.y2
            stops: edgeStops.list
        }
        PathSvg { path: root.frame + root.body }
    }

    QtObject {
        id: edgeStops

        property list<GradientStop> list

        function rebuild() {
            const old = Array.from(list)
            list = root.shades.map((c, i) => stopMaker.createObject(root, { position: root.shades.length === 1 ? 0 : i / (root.shades.length - 1), color: c }))
            old.forEach(s => s.destroy())
        }

        Component.onCompleted: rebuild()
    }

    onShadesChanged: edgeStops.rebuild()

    Component {
        id: stopMaker
        GradientStop {}
    }
}
