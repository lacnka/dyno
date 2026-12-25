import QtQuick

// Four rising bars; `bars` (0..4) of them are filled.
Row {
    id: root

    required property var settings

    property int bars: 0

    spacing: 2

    Repeater {
        model: 4

        Item {
            required property int index

            width: 4
            height: 14

            Rectangle {
                anchors.bottom: parent.bottom

                width: parent.width
                height: 5 + parent.index * 3
                radius: 1

                color: parent.index < root.bars
                    ? root.settings.popupColors.common.text
                    : root.settings.popupColors.common.surfaceContainerHigh
            }
        }
    }
}
