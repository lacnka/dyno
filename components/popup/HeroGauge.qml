import QtQuick
import QtQuick.Shapes
import "../layout/Plot.js" as Plot
import "../animations/Spring.js" as Spring

// A 270-degree gauge for a coloured header card (R56): a faint white track
// and a white arc from seven-thirty, clockwise, filling `fraction` of it.
// The geometry is Plot.js's (tests/unit/plot.test.cjs). Put the reading in
// the middle as children. The arc moves to a new value on a spring and then
// rests; it never loops.
Item {
    id: root

    property real fraction: 0
    property real stroke: 7
    property color ink: "#FFFFFF"
    property real trackAlpha: 0.24
    property bool motionEnabled: true

    readonly property real span: 270
    readonly property real start: Plot.qtAngle(Plot.gaugeStart(root.span))
    readonly property real r: (Math.min(width, height) - stroke) / 2

    property real shown: Plot.clamp(root.fraction, 0, 1)
    // A critically damped spring, timed by how far the arc's end travels.
    Behavior on shown {
        enabled: root.motionEnabled

        NumberAnimation {
            duration: Spring.duration(Plot.arcLength(root.r, Plot.sweep(Math.abs(root.fraction - root.shown), root.span)))
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Spring.CURVE
        }
    }

    default property alias content: middle.data

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.trackAlpha)
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.r; radiusY: root.r
                startAngle: root.start
                sweepAngle: root.span
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: root.shown > 0 ? root.ink : "transparent"
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.r; radiusY: root.r
                startAngle: root.start
                sweepAngle: Math.max(0.01, Plot.sweep(root.shown, root.span))
            }
        }
    }

    Item {
        id: middle
        anchors.fill: parent
    }
}
