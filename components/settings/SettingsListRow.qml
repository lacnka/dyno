import QtQuick

// One device or network in a list: a name, a status line, an optional signal
// meter, and buttons on the right. Anything declared inside it (a password
// box, a note) appears under the line.
//
// `actions` is [{ id, label, danger, prominent }]; a click sends the id with
// `actionTriggered`.
Item {
    id: root

    required property var settings
    required property string title

    property string subtitle: ""

    // 0..4 signal bars; -1 hides the meter.
    property int bars: -1

    property var actions: []

    default property alias extra: extraColumn.data

    signal actionTriggered(string actionId)

    width: parent ? parent.width : 400
    // What is shown under the line, measured from its visible items: a
    // Column keeps its last height once none of its items is visible, which
    // left an empty space under a row whose details were closed.
    readonly property real extraHeight: {
        let total = 0
        let count = 0

        for (const child of extraColumn.visibleChildren) {
            if (child.height > 0) {
                total += child.height
                count += 1
            }
        }

        return count > 0 ? total + extraColumn.spacing * (count - 1) : 0
    }

    // The air above the line's content: its parts are centred in the line,
    // and how tall the text is depends on the font (DynoShell uses the
    // system's sans-serif font). The content shown under the line gets the
    // same air below it, so the row stays even with any font.
    readonly property real headAir:
        Math.min(textColumn.y,
                 meter.visible ? meter.y : Infinity,
                 buttons.implicitHeight > 0 ? buttons.y : Infinity)

    implicitHeight: head.height + extraHeight + (extraHeight > 0 ? Math.max(8, headAir) : 0)
    height: implicitHeight

    Item {
        id: head

        width: parent.width
        height: Math.max(48, textColumn.implicitHeight + 16)

        SignalBars {
            id: meter

            settings: root.settings
            bars: Math.max(0, root.bars)
            visible: root.bars >= 0

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: 14
        }

        Column {
            id: textColumn

            anchors.left: meter.visible ? meter.right : parent.left
            anchors.leftMargin: meter.visible ? 12 : 0
            anchors.right: buttons.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter

            spacing: 3

            Text {
                width: parent.width

                textFormat: Text.PlainText
                text: root.title
                elide: Text.ElideRight

                color: root.settings.popupColors.common.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: Font.Medium
            }

            SettingsHint {
                settings: root.settings
                size: 10
                visible: root.subtitle !== ""
                text: root.subtitle
            }
        }

        Row {
            id: buttons

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            spacing: 6

            Repeater {
                model: root.actions

                SettingsButton {
                    required property var modelData

                    settings: root.settings

                    label: modelData.label
                    danger: modelData.danger === true
                    prominent: modelData.prominent === true

                    onClicked: root.actionTriggered(modelData.id)
                }
            }
        }
    }

    Column {
        id: extraColumn

        y: head.height
        width: parent.width
        spacing: 8
    }
}
