import QtQuick

// The rows inside a row that folds out (R70): set in a little, with a line at
// their left, so it shows what belongs to what when groups stand in groups.
Item {
    id: root

    required property var settings
    default property alias rows: column.data
    property alias spacing: column.spacing

    width: parent ? parent.width : 400
    implicitHeight: column.implicitHeight
    height: implicitHeight

    Rectangle {
        x: 6
        width: 2
        height: parent.height
        radius: 1
        color: root.settings.popupColors.common.outlineVariant
    }

    Column {
        id: column
        x: 20
        width: parent.width - 20
    }
}
