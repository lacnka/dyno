import QtQuick
import "../theme"

// A small menu with a heading and a few choices (R71): the layout of the
// workspace and the modes, from the window pill.
Item {
    id: root

    required property var settings

    property string heading: ""
    // [{ id, label, note?, icon?, checked }]
    property var choices: []

    signal picked(string id)
    signal closeRequested()

    property int current: -1

    readonly property real padding: 6

    width: 250
    height: Math.round(column.implicitHeight) + root.padding * 2

    Keys.onPressed: event => {
        const n = root.choices.length

        if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
            root.current = (root.current + 1) % n
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
            root.current = root.current <= 0 ? n - 1 : root.current - 1
        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) && root.choices[root.current])
            root.picked(root.choices[root.current].id)
        else if (event.key === Qt.Key_Escape)
            root.closeRequested()
        else
            return

        event.accepted = true
    }

    ShellSurface {
        anchors.fill: parent

        settings: root.settings
        solid: root.settings.popupColors.common.surface

        radius: 16
        border.color: root.settings.islandColors.common.outlineVariant
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    Column {
        id: column

        x: root.padding
        y: root.padding
        width: root.width - root.padding * 2

        Text {
            x: 10
            width: parent.width - 20
            height: 24
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
            text: root.heading
            elide: Text.ElideRight
            color: root.settings.islandColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: Font.DemiBold
        }

        Repeater {
            model: root.choices

            WindowMenuRow {
                required property var modelData
                required property int index

                settings: root.settings
                width: column.width
                icon: modelData.icon || ""
                text: modelData.label
                note: modelData.note || ""
                checked: modelData.checked === true
                current: root.current === index
                onPointed: root.current = -1
                onClicked: root.picked(modelData.id)
            }
        }
    }
}
