import QtQuick
import "../layout"

// A list whose order matters (keyboard layouts), in the style of GNOME's
// reorderable rows. Each row has a grip on the left to drag it to a new
// place, and arrow buttons and a remove button on the right. While a row is
// dragged it follows the pointer, lifted above the others, and the other rows
// slide apart to show where it will land; dropping it asks for one move.
//
// items: [{ key, title, subtitle (optional), icon (optional Settings icon) }]
Item {
    id: root

    required property var settings

    property var items: []

    // While true (a change is being written) nothing can be moved or removed.
    property bool busy: false

    property bool removable: root.items.length > 1

    property real rowHeight: 56

    signal moveRequested(string key, int toIndex)
    signal removeRequested(string key)

    readonly property var colors: settings.popupColors.common
    // Typed, so its r/g/b can be read for the translucent outline.
    readonly property color accent: colors.accent

    // The row being dragged (-1: none), where it is, and where it would land.
    property int dragIndex: -1
    property real dragY: 0
    readonly property int dropIndex:
        root.dragIndex < 0
        ? -1
        : Math.max(0, Math.min(root.items.length - 1, Math.round(root.dragY / root.rowHeight)))

    width: parent ? parent.width : 400
    implicitHeight: Math.max(0, root.items.length * root.rowHeight)
    height: implicitHeight

    // Where row `index` sits while another row is dragged.
    function slotOf(index) {
        if (root.dragIndex < 0 || index === root.dragIndex)
            return index

        if (index > root.dragIndex && index <= root.dropIndex)
            return index - 1

        if (index < root.dragIndex && index >= root.dropIndex)
            return index + 1

        return index
    }

    function move(index, toIndex) {
        if (root.busy || index < 0 || index >= root.items.length)
            return

        const target = Math.max(0, Math.min(root.items.length - 1, toIndex))

        if (target !== index)
            root.moveRequested(String(root.items[index].key), target)
    }

    // The lines between rows (none next to the lifted row).
    Repeater {
        model: Math.max(0, root.items.length - 1)

        Rectangle {
            required property int index

            x: 0
            y: (index + 1) * root.rowHeight
            width: root.width
            height: 1

            visible: root.dragIndex < 0
            color: root.colors.surfaceContainerHigh
        }
    }

    // Where the dragged row will land.
    Rectangle {
        x: 0
        y: root.dropIndex * root.rowHeight + 3
        width: root.width
        height: root.rowHeight - 6
        radius: 12

        visible: root.dragIndex >= 0

        color: "transparent"
        border.width: 1.5
        border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.7)

        Behavior on y {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }
    }

    Repeater {
        id: rows

        model: root.items

        delegate: Item {
            id: row

            required property var modelData
            required property int index

            readonly property string title: modelData.title
            readonly property string subtitle: modelData.subtitle || ""
            readonly property bool lifted: root.dragIndex === row.index

            // For tests.
            readonly property alias grip: gripArea
            readonly property alias upButton: upButton
            readonly property alias downButton: downButton
            readonly property alias removeButton: removeButton

            width: root.width
            height: root.rowHeight
            z: row.lifted ? 2 : 1

            y: row.lifted ? root.dragY : root.slotOf(row.index) * root.rowHeight

            Behavior on y {
                enabled: !row.lifted && root.settings.motion.global.motionEnabled
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            // The lifted row's card.
            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: -8
                anchors.rightMargin: -8

                radius: 12
                color: root.colors.surfaceContainerHigh

                border.width: 1
                border.color: root.colors.outlineVariant

                opacity: row.lifted ? 1 : 0
                scale: row.lifted ? 1.0 : 0.98

                Behavior on opacity {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 120 }
                }
            }

            // Grip.
            Item {
                id: grip

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                width: 26
                height: parent.height

                opacity: root.busy || root.items.length < 2 ? 0.35 : 1

                AdaptiveIcon {
                    anchors.centerIn: parent

                    width: 16
                    height: 16

                    settings: root.settings
                    source: root.settings.settingsIconSource("grip")
                    tintColor: row.lifted || gripArea.containsMouse
                        ? root.colors.accent
                        : root.colors.text
                    opacity: row.lifted || gripArea.containsMouse ? 1 : 0.6
                }

                MouseArea {
                    id: gripArea

                    property real pressRootY: 0

                    anchors.fill: parent

                    enabled: !root.busy && root.items.length > 1
                    hoverEnabled: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    preventStealing: true

                    // The pointer is tracked in the list's own coordinates, which
                    // do not move with the lifted row.
                    onPressed: mouse => {
                        gripArea.pressRootY = gripArea.mapToItem(root, mouse.x, mouse.y).y
                        root.dragY = row.index * root.rowHeight
                        root.dragIndex = row.index
                    }

                    onPositionChanged: mouse => {
                        if (!pressed)
                            return

                        const top = row.index * root.rowHeight
                            + gripArea.mapToItem(root, mouse.x, mouse.y).y
                            - gripArea.pressRootY

                        root.dragY = Math.max(0, Math.min((root.items.length - 1) * root.rowHeight, top))
                    }

                    onReleased: {
                        const from = root.dragIndex
                        const to = root.dropIndex

                        root.dragIndex = -1
                        root.move(from, to)
                    }

                    onCanceled: root.dragIndex = -1
                }
            }

            SettingsRowIcon {
                id: rowIcon

                anchors.left: grip.right
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                icon: row.modelData.icon || ""
            }

            Column {
                anchors.left: rowIcon.visible ? rowIcon.right : grip.right
                anchors.leftMargin: rowIcon.visible ? 12 : 8
                anchors.right: buttons.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter

                spacing: 3

                Text {
                    width: parent.width

                    textFormat: Text.PlainText
                    text: row.title
                    elide: Text.ElideRight

                    color: root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(12)
                    font.weight: Font.Medium
                }

                Text {
                    width: parent.width
                    visible: row.subtitle !== ""

                    textFormat: Text.PlainText
                    text: row.subtitle
                    elide: Text.ElideRight

                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(10)
                    font.weight: root.settings.normalFontWeight
                }
            }

            Row {
                id: buttons

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                spacing: 2

                SettingsIconButton {
                    id: upButton

                    settings: root.settings
                    icon: "arrow-up"
                    label: "Move up"

                    enabled: !root.busy && row.index > 0

                    onClicked: root.move(row.index, row.index - 1)
                }

                SettingsIconButton {
                    id: downButton

                    settings: root.settings
                    icon: "arrow-down"
                    label: "Move down"

                    enabled: !root.busy && row.index < root.items.length - 1

                    onClicked: root.move(row.index, row.index + 1)
                }

                SettingsIconButton {
                    id: removeButton

                    settings: root.settings
                    icon: "trash"
                    label: "Remove"
                    danger: true

                    visible: root.removable
                    enabled: !root.busy

                    onClicked: root.removeRequested(String(row.modelData.key))
                }
            }
        }
    }
}
