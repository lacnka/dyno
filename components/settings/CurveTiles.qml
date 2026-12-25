import QtQuick
import "../data/WindowAnimations.js" as WindowAnimations

// Pick a curve by its picture (R70): the ready-made ones, then the person's own.
Flow {
    id: root

    required property var settings
    property var own: []
    property string value: ""

    signal picked(string id)

    readonly property var colors: root.settings.popupColors.common
    // A row of its own in a card, not a line of buttons between cards.
    readonly property string title: "Curve"

    opacity: enabled ? 1 : 0.45

    width: parent ? parent.width : 400
    spacing: 8
    topPadding: 8
    bottomPadding: 8

    Repeater {
        model: WindowAnimations.CURVES.concat(root.own || [])

        Rectangle {
            id: tile

            required property var modelData
            readonly property bool selected: root.value === modelData.id
            // As many equal tiles as fit, so the right edge lines up.
            readonly property int perRow: Math.max(2, Math.floor((root.width + root.spacing) / 112))

            width: Math.floor((root.width - root.spacing * (perRow - 1)) / perRow)
            height: 78
            radius: 10
            color: area.containsMouse || tile.activeFocus ? Qt.tint(root.colors.surfaceContainerHigh, root.colors.hover) : root.colors.surfaceContainerHigh
            border.width: selected || tile.activeFocus ? 2 : 0
            border.color: root.colors.accent

            activeFocusOnTab: true
            Accessible.role: Accessible.RadioButton
            Accessible.name: WindowAnimations.curveLabel(modelData)
            Accessible.checked: selected

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.picked(tile.modelData.id)
                    event.accepted = true
                }
            }

            CurveGraph {
                x: 12
                y: 6
                width: parent.width - 24
                height: 46
                curve: tile.modelData
                ink: tile.selected ? root.colors.accent : root.colors.text
                guides: true
            }

            Text {
                x: 8
                y: 56
                width: parent.width - 16
                horizontalAlignment: Text.AlignHCenter
                textFormat: Text.PlainText
                text: WindowAnimations.curveLabel(tile.modelData)
                elide: Text.ElideRight
                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(9)
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(tile.modelData.id)
            }
        }
    }
}
