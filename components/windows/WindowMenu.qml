import QtQuick
import "../popup"
import "../theme"
import "../data/WindowActions.js" as WindowActions

// The menu of one window (R71): the green title bar button, a right click on a
// title bar and the window pill open it. It only says what was picked
// (WindowActions.lua knows what to do with it).
Item {
    id: root

    required property var settings

    // The window (WindowActions.windows), null for none.
    property var client: null

    // How this app always opens ("", "float", "tile", "maximize", "fullscreen").
    property string always: ""

    // An action of WindowActions.lua.
    signal picked(string what)
    signal alwaysPicked(string mode)
    signal closeRequested()

    readonly property string shape: root.client ? root.client.state : "tiled"
    readonly property bool onTop: root.client !== null && root.client.pinned
    readonly property int workspace: root.client ? root.client.workspace.id : 0

    // "workspaces", "always" or "" (which part is folded out).
    property string unfolded: ""

    // The row reached with the arrow keys, or -1.
    property int current: -1

    function reset() {
        root.unfolded = ""
        root.current = -1
    }

    function fold(part) {
        root.unfolded = root.unfolded === part ? "" : part
    }

    readonly property real padding: 6

    width: 268
    height: Math.round(column.implicitHeight) + root.padding * 2

    // ---- keyboard: up and down over the rows, Enter picks
    readonly property var rows: column.children.filter(c => c.pointed !== undefined && c.visible)

    function step(by) {
        const n = root.rows.length

        if (n > 0)
            root.current = root.current < 0 ? (by > 0 ? 0 : n - 1) : (root.current + by + n) % n
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
            root.step(1)
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
            root.step(-1)
        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) && root.rows[root.current])
            root.rows[root.current].clicked()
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

    // Keeps clicks inside the menu from reaching what is under it.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    component MenuRow: WindowMenuRow {
        settings: root.settings
        width: column.width
        current: root.rows[root.current] === this
        onPointed: root.current = -1
    }

    component Line: Item {
        width: column.width
        height: 9

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: 8
            width: parent.width - 16
            height: 1
            color: root.settings.islandColors.common.outlineVariant
        }
    }

    // A small screen with the part the window gets.
    component Tile: Rectangle {
        id: tile

        required property var modelData

        readonly property var part: modelData.at

        width: (column.width - 16 - 4 * 4) / 5
        height: 34
        radius: 9
        color: tileArea.pressed ? root.settings.islandColors.common.pressed : tileArea.containsMouse ? root.settings.islandColors.common.hover : "transparent"

        Accessible.role: Accessible.Button
        Accessible.name: modelData.label
        Accessible.onPressAction: root.picked("place:" + modelData.id)

        Rectangle {
            id: screen

            anchors.centerIn: parent
            width: 32
            height: 22
            radius: 4
            color: "transparent"
            border.width: 1.2
            border.color: root.settings.islandColors.common.secondaryText

            Rectangle {
                x: 2.5 + tile.part[0] * 27
                y: 2.5 + tile.part[1] * 17
                width: Math.max(4, tile.part[2] * 27 - (tile.part[2] < 1 ? 0.5 : 0))
                height: Math.max(4, tile.part[3] * 17 - (tile.part[3] < 1 ? 0.5 : 0))
                radius: 2
                color: tileArea.containsMouse ? root.settings.islandColors.common.accent : root.settings.islandColors.common.secondaryText
            }
        }

        MouseArea {
            id: tileArea

            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.current = -1
            onClicked: root.picked("place:" + tile.modelData.id)
        }
    }

    // A choice in a part that folds out.
    component Chip: Rectangle {
        id: chip

        property string text: ""
        property bool chosen: false

        signal clicked()

        height: 26
        radius: 9
        color: chip.chosen ? root.settings.islandColors.common.accent
            : chipArea.containsMouse ? root.settings.islandColors.common.hover : root.settings.islandColors.common.surfaceContainerHigh

        Accessible.role: Accessible.RadioButton
        Accessible.name: chip.text
        Accessible.checked: chip.chosen
        Accessible.onPressAction: chip.clicked()

        Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: chip.text
            color: chip.chosen ? root.settings.islandColors.common.textOnAccent : root.settings.islandColors.common.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
        }

        MouseArea {
            id: chipArea

            anchors.fill: parent
            hoverEnabled: true
            onClicked: chip.clicked()
        }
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
            text: root.client ? root.client.title || root.client.app : ""
            elide: Text.ElideRight
            color: root.settings.islandColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: Font.DemiBold
        }

        Grid {
            x: 8
            columns: 5
            spacing: 4

            Repeater {
                model: WindowActions.PLACES
                delegate: Tile {}
            }
        }

        Line {}

        MenuRow {
            icon: "size"
            text: "Maximise"
            checked: root.shape === "maximised"
            onClicked: root.picked("maximise")
        }

        MenuRow {
            icon: "display"
            text: "Fullscreen"
            checked: root.shape === "fullscreen"
            onClicked: root.picked(root.shape === "fullscreen" ? "unfullscreen" : "fullscreen")
        }

        MenuRow {
            icon: "layers"
            text: "Floating"
            checked: root.client !== null && root.client.floating
            onClicked: root.picked(root.client !== null && root.client.floating ? "tiled" : "floating")
        }

        MenuRow {
            icon: "location"
            text: "Always on top"
            checked: root.onTop
            onClicked: root.picked(root.onTop ? "unpin" : "pin")
        }

        Line {}

        MenuRow {
            icon: "windows"
            text: "Move to workspace"
            folds: true
            open: root.unfolded === "workspaces"
            onClicked: root.fold("workspaces")
        }

        Grid {
            visible: root.unfolded === "workspaces"
            x: 8
            columns: 5
            spacing: 4
            topPadding: 2
            bottomPadding: 6

            Repeater {
                model: 10

                Chip {
                    required property int index

                    objectName: "workspace-" + (index + 1)
                    width: (column.width - 16 - 4 * 4) / 5
                    text: String(index + 1)
                    chosen: root.workspace === index + 1
                    onClicked: root.picked("workspace:" + (index + 1))
                }
            }
        }

        MenuRow {
            icon: "repeat"
            text: "Always open like this"
            folds: true
            open: root.unfolded === "always"
            visible: root.client !== null && root.client.app !== "" && root.client.app !== "org.quickshell"
            onClicked: root.fold("always")
        }

        Grid {
            visible: root.unfolded === "always"
            x: 8
            columns: 2
            spacing: 4
            topPadding: 2
            bottomPadding: 6

            Repeater {
                model: [
                    { mode: "", label: "As usual" }, { mode: "float", label: "Floating" }, { mode: "tile", label: "Follow layout" },
                    { mode: "maximize", label: "Maximised" }, { mode: "fullscreen", label: "Fullscreen" }
                ]

                Chip {
                    required property var modelData

                    objectName: "always-" + modelData.mode
                    width: (column.width - 16 - 4) / 2
                    text: modelData.label
                    chosen: root.always === modelData.mode
                    onClicked: root.alwaysPicked(modelData.mode)
                }
            }
        }

        Line {}

        MenuRow {
            icon: "arrow-down"
            text: "Minimise"
            onClicked: root.picked("minimise")
        }

        MenuRow {
            iconSource: root.settings.inputIconSource("close")
            text: "Close"
            danger: true
            onClicked: root.picked("close")
        }
    }
}
