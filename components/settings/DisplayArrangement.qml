import QtQuick
import "../data/Displays.js" as Displays

// A picture of the displays as Hyprland places them, to scale. Click one to
// pick it; drag it to move it: on release it snaps against the nearest edge
// of another display (no gaps, no overlaps) and `moved` gives the new
// position in logical pixels.
Rectangle {
    id: root

    required property var settings

    // Displays.parseMonitors() entries; only those that are on are drawn.
    property var monitors: []
    property string selected: ""

    signal picked(string name)
    signal moved(string name, int x, int y)

    readonly property bool boxedByItself: true
    // For the window's search (the page names it).
    property string title: ""
    readonly property var colors: settings.popupColors.common

    readonly property var shown: root.monitors.filter(m => !m.disabled && m.logicalWidth > 0)
    readonly property var rects: root.shown.map(m => ({ x: m.x, y: m.y, w: m.logicalWidth, h: m.logicalHeight }))
    readonly property var box: Displays.bounds(root.rects)
    readonly property real pad: 20
    readonly property real ratio: root.box.w > 0 && root.box.h > 0
        ? Math.min((root.width - 2 * root.pad) / root.box.w, (root.height - 2 * root.pad) / root.box.h)
        : 0
    readonly property real offsetX: (root.width - root.box.w * root.ratio) / 2
    readonly property real offsetY: (root.height - root.box.h * root.ratio) / 2

    width: parent ? parent.width : 400
    height: 190
    radius: 14
    color: root.colors.surfaceContainer
    border.width: 1
    border.color: root.colors.outlineVariant

    Accessible.role: Accessible.Graphic
    Accessible.name: "Display arrangement: " + root.shown.map(m => Displays.label(m)).join(", ")

    Repeater {
        model: root.shown

        delegate: Rectangle {
            id: tile

            required property var modelData
            required property int index

            readonly property bool isSelected: modelData.name === root.selected

            x: root.offsetX + (modelData.x - root.box.x) * root.ratio
            y: root.offsetY + (modelData.y - root.box.y) * root.ratio
            width: Math.max(24, modelData.logicalWidth * root.ratio - 3)
            height: Math.max(18, modelData.logicalHeight * root.ratio - 3)
            radius: 6
            z: area.drag.active ? 2 : 1

            color: tile.isSelected ? root.colors.accentContainer : root.colors.surfaceContainerHigh
            border.width: tile.isSelected ? 2 : 1
            border.color: tile.isSelected ? root.colors.accent : root.colors.outline

            Column {
                anchors.centerIn: parent
                width: parent.width - 8
                spacing: 1

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    text: Displays.label(tile.modelData)
                    color: tile.isSelected ? root.colors.textOnAccentContainer : root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: Font.DemiBold
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    visible: tile.height > 40
                    text: tile.modelData.name + " · " + tile.modelData.width + "×" + tile.modelData.height
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(9)
                    font.weight: root.settings.normalFontWeight
                }
            }

            MouseArea {
                id: area

                anchors.fill: parent
                cursorShape: root.shown.length > 1 ? Qt.OpenHandCursor : Qt.PointingHandCursor
                drag.target: root.shown.length > 1 ? tile : null
                drag.threshold: 4

                onPressed: root.picked(tile.modelData.name)

                onReleased: {
                    if (!drag.active && tile.x === root.offsetX + (tile.modelData.x - root.box.x) * root.ratio)
                        return
                    const wantX = (tile.x - root.offsetX) / root.ratio + root.box.x
                    const wantY = (tile.y - root.offsetY) / root.ratio + root.box.y
                    const p = Displays.snapPosition(root.rects, tile.index, wantX, wantY)
                    // Back to the binding; the new place comes from Hyprland.
                    tile.x = Qt.binding(() => root.offsetX + (tile.modelData.x - root.box.x) * root.ratio)
                    tile.y = Qt.binding(() => root.offsetY + (tile.modelData.y - root.box.y) * root.ratio)
                    if (p.x !== tile.modelData.x || p.y !== tile.modelData.y)
                        root.moved(tile.modelData.name, p.x, p.y)
                }
            }

        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.shown.length === 0
        textFormat: Text.PlainText
        text: "No display is on."
        color: root.colors.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
    }
}
