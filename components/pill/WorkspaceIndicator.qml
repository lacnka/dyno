import QtQuick
import "../layout"
import "../layout/LayoutMath.js" as LayoutMath
import "../theme/AccentDerive.js" as AccentDerive

// Workspaces that hold a window, in the workspace pill: the focused one as its
// number in a small circle (a capsule for two digits), the others as dots. A
// click switches to that workspace. Hidden (and no space) with fewer than two.
//
// Spacing (R59): one unit of air, a sixth of the row height (5 px in a 30 px
// pill), above and below the circle and between neighbours. The first and
// last item are concentric with the pill's round ends: an item's centre sits
// half the row height from the edge (LayoutMath.concentricRow).
Item {
    id: root

    required property var settings

    // WorkspaceManager.items: [{ id, label, active }].
    property var items: []
    property bool shown: false

    signal workspaceRequested(int workspaceId)

    readonly property real dotSize: 6

    // Height of the pill it sits in.
    property real rowHeight: root.settings.pillHeight

    // The air unit: around the circle and between neighbours.
    readonly property real air: Math.round(root.rowHeight / 6)

    // The number keeps its size; the circle fills the row less its air.
    readonly property int numberPixelSize: Math.round(root.settings.moduleHeight * 0.62 * 0.5)
    readonly property real capsuleBase: Math.max(root.dotSize, root.rowHeight - root.air * 2)

    // Ink height of the digits at that size.
    FontMetrics {
        id: digitMetrics
        font.family: root.settings.fontFamily
        font.pixelSize: root.numberPixelSize
        font.weight: Font.DemiBold
    }

    readonly property int inkHeight: Math.round(digitMetrics.tightBoundingRect("0123456789").height)

    // A capsule whose height differs from the ink height by an even number
    // of pixels, so the digits sit exactly in the middle (an odd difference
    // leaves them half a pixel high or low after rounding).
    readonly property real capsuleHeight: root.evenFit(root.capsuleBase, root.inkHeight)

    function evenFit(size, ink) {
        const s = Math.round(size)
        return ((s - ink) % 2 + 2) % 2 === 0 ? s : s + 1
    }

    visible: root.shown

    // Visible size of each entry, left to right, and where the row starts.
    readonly property var entrySizes: {
        const sizes = []
        for (let i = 0; i < row.children.length; ++i) {
            const e = row.children[i]
            if (e.modelData !== undefined)
                sizes.push({ width: e.width, height: e.visibleHeight })
        }
        return sizes
    }
    readonly property var layout: LayoutMath.concentricRow(root.rowHeight, root.entrySizes, root.air)

    property real leadInset: root.layout.lead
    Behavior on leadInset {
        enabled: root.settings.motion.global.motionEnabled
        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
    }

    property real trailInset: root.layout.trail
    Behavior on trailInset {
        enabled: root.settings.motion.global.motionEnabled
        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
    }

    implicitWidth: root.shown ? root.leadInset + row.implicitWidth + root.trailInset : 0
    implicitHeight: root.rowHeight

    width: implicitWidth
    height: implicitHeight

    readonly property alias row: row

    Row {
        id: row

        x: root.leadInset
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.air

        Repeater {
            model: root.items

            Item {
                id: entry

                required property var modelData

                readonly property bool active: entry.modelData.active === true
                readonly property bool hovered: hover.hovered

                // Two digits: the ink plus 9 px of air (R64: the ink is now
                // measured in the number's own font, which made it wider; 9
                // keeps the capsule the size it had).
                width: entry.active
                    ? root.evenFit(Math.max(entry.capsuleHeight, label.inkRect.width + 9), Math.round(label.inkRect.width))
                    : root.dotSize
                height: root.rowHeight

                // What can be seen of it: the circle or the dot.
                readonly property real visibleHeight: entry.active ? entry.capsuleHeight : root.dotSize

                Behavior on width {
                    enabled: root.settings.motion.global.motionEnabled

                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }

                // This number's own ink decides the parity (digits differ).
                readonly property real capsuleHeight: root.evenFit(root.capsuleBase, Math.round(label.inkRect.height))

                Rectangle {
                    id: capsule

                    anchors.centerIn: parent

                    width: entry.active ? parent.width : root.dotSize
                    height: entry.active ? entry.capsuleHeight : root.dotSize
                    radius: height / 2

                    color: entry.active
                        ? root.settings.pillColors.activeColor
                        : root.settings.pillColors.moduleIconColor
                    opacity: entry.active ? 1 : (entry.hovered ? 0.9 : 0.45)

                    Behavior on opacity {
                        enabled: root.settings.motion.global.motionEnabled
                        NumberAnimation { duration: 140 }
                    }
                }

                CentredGlyphText {
                    id: label

                    // Centred on the capsule (the entry is as tall as the module).
                    anchors.fill: capsule

                    visible: entry.active

                    text: String(entry.modelData.label)

                    // A "1" leads with a flag, so its outline box centred
                    // leaves the stem right of centre; meet it halfway (R64).
                    flagCorrection: 0.5

                    // Picked against the capsule it sits on: the capsule is the theme accent moved only part of
                    // the way to the cover colour, so the popup's text-on-accent could vanish on it (R67).
                    color: AccentDerive.bestInk(String(capsule.color))
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.numberPixelSize
                    font.weight: Font.DemiBold
                }

                // Hits reach half the gap on each side, so a 6 px dot is an
                // 11 px wide, full-height target.
                Item {
                    anchors.centerIn: parent
                    width: parent.width + root.air
                    height: parent.height

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: if (!entry.active) root.workspaceRequested(entry.modelData.id)
                    }
                }
            }
        }
    }
}
