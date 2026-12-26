import QtQuick
import "../layout/CornerShape.js" as CornerShape
import "Glass.js" as Glass

// A Rectangle with the corners chosen in Settings > Island > Shape. `radius`
// means what it means for a Rectangle; `smoothness` makes a squircle of it that
// looks as round (CornerShape.reach). With `hang` it becomes a notch: its top
// edge lies against the screen's, with shoulders that curve outwards.
//
// With `glass` it is a pane of liquid glass with a lit rim, and casts its shadow
// itself (`shade`).
//
// Without any of these it is a plain Rectangle, and also with Qt's software
// renderer, which has no shaders.
Item {
    id: root

    property color color: "#ffffff"

    // A second colour makes a gradient from `color` at the top to this one at
    // the bottom, or from left to right.
    property color endColor: root.color
    property bool sideways: false

    property real radius: 0

    // 0 (circles) to 1. Settings: IslandSettings.cornerSmoothness.
    property real smoothness: 0

    // 0 (free) to 1 (a notch). Between them the shoulders draw in and the upper
    // corners grow round.
    property real hang: 0

    // How strong the light on the rim of a glass pane is, 0 (no glass) to 1.
    // The colour says how clear the pane is.
    property real glass: 0

    // How that rim looks and where the light comes from (Glass.rimOf), or null.
    property var pane: null

    // The shadow around a glass pane (ShadowSettings), or null.
    property var shade: null

    // border.width and border.color, inside the edge as in a Rectangle.
    readonly property SmoothBorder border: SmoothBorder {}

    readonly property real power: CornerShape.power(root.smoothness)
    readonly property var corners: CornerShape.corners(root.radius, root.power, root.width, root.height, root.hang)

    // How far the shoulders stick out on the left and on the right.
    readonly property real shoulder: Math.max(0, -root.corners.upper)

    // The corner of a plain rounded rectangle that looks the same.
    readonly property real roundRadius: CornerShape.roundRadius(root.corners.lower, root.power)

    readonly property bool shaded: (root.smoothness > 0 || root.hang > 0 || root.glass > 0) && GraphicsInfo.api !== GraphicsInfo.Software

    antialiasing: true

    Rectangle {
        anchors.fill: parent

        // Not `visible`: Qt does not draw a mask again when only that changes in
        // it, because a mask is hidden itself. The cover vanished from the idle
        // surface after hovering, when its shape went back to a plain circle.
        opacity: root.shaded ? 0 : 1
        antialiasing: root.antialiasing

        color: root.color
        gradient: Qt.colorEqual(root.endColor, root.color) ? null : plainGradient
        radius: root.smoothness > 0 || root.hang > 0 ? root.roundRadius : root.radius
        topLeftRadius: root.hang > 0.5 ? 0 : undefined
        topRightRadius: root.hang > 0.5 ? 0 : undefined

        border.width: root.border.width
        border.color: root.border.color
    }

    Gradient {
        id: plainGradient

        orientation: root.sideways ? Gradient.Horizontal : Gradient.Vertical

        GradientStop { position: 0; color: root.color }
        GradientStop { position: 1; color: root.endColor }
    }

    Loader {
        active: root.shaded

        readonly property var shade: root.glass > 0 && root.shade && root.shade.enabled ? root.shade : null

        // One pixel around the shape for its soft edge, more for the shadow, and
        // the shoulders. Nothing above a notch: that is where the screen ends.
        readonly property real room: shade ? 1 + Math.max(0, shade.blur + shade.spread) : 1
        readonly property real shadeX: shade ? shade.offsetX : 0
        readonly property real shadeY: shade ? shade.offsetY : 0

        x: Math.floor(-room - root.shoulder - Math.abs(shadeX))
        y: root.corners.upper > 0 || root.hang <= 0 ? Math.floor(-room - Math.max(0, -shadeY)) : 0
        width: root.width - 2 * x
        height: Math.ceil(root.height + room + Math.max(0, shadeY)) - y

        sourceComponent: ShaderEffect {
            readonly property real power: root.power
            readonly property real reach: root.corners.lower
            readonly property real upper: root.corners.upper
            readonly property real strokeWidth: root.border.width
            readonly property size frame: Qt.size(width, height)
            readonly property rect box: Qt.rect(-parent.x, -parent.y, root.width, root.height)
            readonly property color fill: root.color
            readonly property color fillEnd: root.endColor
            readonly property point along: root.sideways ? Qt.point(1, 0) : Qt.point(0, 1)
            readonly property color stroke: root.border.color
            readonly property real glass: root.glass
            readonly property var pane: root.pane || Glass.PLAIN_RIM
            readonly property point light: Qt.point(pane.lightX, pane.lightY)
            readonly property real farLight: pane.far
            readonly property real rimWidth: pane.width
            readonly property color rimColour: pane.colour
            readonly property real thickness: pane.thickness
            readonly property real rainbow: pane.rainbow
            readonly property real grain: pane.grain
            readonly property color shade: parent.shade ? parent.shade.glassColor : "transparent"
            readonly property real shadeBlur: parent.shade ? parent.shade.blur : 0
            readonly property real shadeSpread: parent.shade ? parent.shade.spread : 0
            readonly property point shadeOffset: Qt.point(parent.shadeX, parent.shadeY)

            fragmentShader: Qt.resolvedUrl("../../assets/ui-shaders/corner.frag.qsb")
        }
    }
}
