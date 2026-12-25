import QtQuick
import "../../theme/WeatherSky.js" as Sky

// The sky at the top of the Weather popup (R74), from edge to edge, melting into
// the popup's surface. Colours come from WeatherSky.js, the drawing from
// assets/ui-shaders/weather-sky.frag.
//
// `play()` lets the one moving layer (rays, stars, clouds, fog, rain or snow) come
// in for five seconds, slower and slower. After that nothing moves and nothing is
// drawn again. With motion turned off it is simply there.
//
// Qt's software renderer has no shaders: there it is the plain gradient.
Item {
    id: root

    objectName: "weatherSky"

    property int code: 3
    property bool isDay: true
    property bool dark: true

    // The popup's upper corners (SmoothRectangle.corners.upper and .power).
    property real reach: 0
    property real power: 2

    property bool motionEnabled: true

    readonly property var look: Sky.look(root.code, root.isDay, root.dark)

    // 0 = coming in, 1 = at rest.
    property real settle: 1
    property real time: 1

    readonly property alias settling: motion.running

    readonly property bool shaded: GraphicsInfo.api !== GraphicsInfo.Software

    implicitHeight: 200

    function play() {
        motion.stop()
        if (root.motionEnabled) {
            motion.start()
            return
        }
        root.rest()
    }

    function rest() {
        motion.stop()
        root.settle = 1
        root.time = 1
    }

    onMotionEnabledChanged: {
        if (!root.motionEnabled)
            root.rest()
    }

    ParallelAnimation {
        id: motion

        NumberAnimation {
            target: root
            property: "settle"
            from: 0
            to: 1
            duration: 5000
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.12, 0.55, 0.2, 1, 1, 1]
        }

        // The lightning keeps its own time.
        NumberAnimation {
            target: root
            property: "time"
            from: 0
            to: 1
            duration: 5000
        }
    }

    Loader {
        anchors.fill: parent
        active: root.shaded

        sourceComponent: ShaderEffect {
            readonly property real scene: root.look.index
            readonly property real progress: root.settle
            readonly property real flash: root.look.scene === "storm" ? Sky.flash(root.time) : 0
            readonly property real light: root.look.light
            readonly property real reach: root.reach
            readonly property real power: root.power
            readonly property size frame: Qt.size(width, height)
            readonly property color high: root.look.top
            readonly property color middle: root.look.middle
            readonly property color low: root.look.bottom
            readonly property color veil: root.look.veil
            readonly property color surface: root.look.surface

            fragmentShader: Qt.resolvedUrl("../../../assets/ui-shaders/weather-sky.frag.qsb")
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.shaded

        topLeftRadius: root.reach
        topRightRadius: root.reach

        gradient: Gradient {
            GradientStop { position: 0; color: root.look.top }
            GradientStop { position: 0.75; color: root.look.bottom }
            GradientStop { position: 0.96; color: root.look.surface }
        }
    }
}
