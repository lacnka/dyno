import QtQuick
import QtQuick.Effects
import "../layout/EdgeFade.js" as EdgeFade

// Makes a scrolling view dissolve into whatever is behind it at its edges,
// by masking the view itself (alpha) instead of painting strips of the
// surface colour over it. Nothing has to match the colour, translucency or
// tint of the panel behind, so no hard edges or boxes can show.
//
// An edge fades only while more content lies past it, and the fade grows
// with the distance to that end (EdgeFade.js), so it never pops in. While
// the content fits, `active` is false and no layer is created.
// `horizontal` (R57) fades the left and right edges of a sideways row.
//
// Usage, in the item that holds the view:
//
//     ListView {
//         id: list
//         layer.enabled: edgeMask.active
//         layer.effect: edgeMask.effect
//     }
//     ScrollEdgeMask { id: edgeMask; view: list }
//
// A keyboard selection stays clear of the fades with `reveal(start, end)`.
Item {
    id: root

    // Any Flickable (ListView, GridView, Flickable).
    required property var view

    property bool horizontal: false

    property real fadeSize: 36

    // How transparent the very edge becomes (1 = fully).
    property real strength: 0.96

    readonly property real viewLength: view ? (horizontal ? view.width : view.height) : 0

    readonly property real contentLength: view ? (horizontal ? view.contentWidth : view.contentHeight) : 0

    // Scrolled distance from the start (a ListView's origin can move).
    readonly property real offset: view ? (horizontal ? view.contentX - view.originX : view.contentY - view.originY) : 0

    readonly property bool active: view !== null && EdgeFade.overflows(contentLength, viewLength)

    readonly property var fades: EdgeFade.edges(contentLength, viewLength, offset, fadeSize)

    readonly property real topFade: fades.start
    readonly property real bottomFade: fades.end

    // Scrolls just enough that the part from `start` to `end` (content
    // coordinates along the axis, from the start) shows clear of the fades.
    function reveal(start, end) {
        if (!root.active)
            return

        const next = EdgeFade.clearOffset(start, end, root.viewLength, root.offset, root.contentLength, root.fadeSize)

        if (root.horizontal)
            root.view.contentX = next + root.view.originX
        else
            root.view.contentY = next + root.view.originY
    }

    // The effect for `layer.effect`. A soft alpha mask needs a threshold of 0.5
    // with a spread of 1.0; the defaults (0 / 0) would make it all-or-nothing.
    readonly property Component effect: MultiEffect {
        maskEnabled: true
        maskSource: maskRoot
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    readonly property var maskStops: EdgeFade.stops(root.fades.start, root.fades.end, root.viewLength, root.strength)

    readonly property alias maskItem: maskRoot

    // Takes no room. This item stays "visible" on purpose: a layer source
    // inside a hidden parent is not rendered, so only the mask item hides.
    width: 0
    height: 0

    Item {
        id: maskRoot

        width: root.view ? root.view.width : 0
        height: root.view ? root.view.height : 0

        layer.enabled: true
        visible: false

        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                orientation: root.horizontal ? Gradient.Horizontal : Gradient.Vertical

                GradientStop { position: root.maskStops[0].position; color: Qt.rgba(0, 0, 0, root.maskStops[0].alpha) }
                GradientStop { position: root.maskStops[1].position; color: Qt.rgba(0, 0, 0, root.maskStops[1].alpha) }
                GradientStop { position: root.maskStops[2].position; color: Qt.rgba(0, 0, 0, root.maskStops[2].alpha) }
                GradientStop { position: root.maskStops[3].position; color: Qt.rgba(0, 0, 0, root.maskStops[3].alpha) }
            }
        }
    }
}
