import QtQuick
import Quickshell
import "../theme"
import "../popup"
import "../data/TrayMenu.js" as TrayMenu

// The menu of a tray icon, drawn by DynoShell in the shell's own colours,
// font, corners and shadow instead of the toolkit's menu. A submenu opens in
// place, with a Back row at the top. A click on an entry sends it to the app
// and closes the menu; a click outside closes it (the shell's input grab).
Item {
    id: root

    required property var settings

    // The tray item's menu handle (SystemTrayItem.menu), or null when closed.
    property var menuHandle: null

    readonly property bool open: root.menuHandle !== null

    // Submenus opened from this menu, innermost last.
    property var stack: []

    readonly property var current: root.stack.length > 0 ? root.stack[root.stack.length - 1] : root.menuHandle
    readonly property var entries: opener.children ? opener.children.values : []

    readonly property real menuWidth: 248
    readonly property real rowHeight: 32
    readonly property real padding: 6

    // A long menu (an update list, many windows) stops at about this many
    // rows and scrolls, fading at the edge with more entries (R58).
    readonly property int maxRows: 12
    readonly property real maxListHeight: root.maxRows * root.rowHeight

    // For tests.
    readonly property alias list: list
    readonly property alias edgeMask: listEdgeMask

    // For tests.
    readonly property alias column: column

    signal closeRequested()

    function openMenu(handle) {
        root.stack = []
        root.menuHandle = handle
    }

    function close() {
        root.stack = []
        root.menuHandle = null
    }

    function activate(entry) {
        if (!entry || entry.isSeparator || entry.enabled === false)
            return

        if (entry.hasChildren) {
            root.stack = root.stack.concat([entry])
            return
        }

        entry.triggered()
        root.closeRequested()
    }

    function back() {
        root.stack = root.stack.slice(0, -1)
    }

    // Each menu or submenu starts at its top.
    onCurrentChanged: list.contentY = 0

    // Holds the app's menu for as long as the menu is open. Quickshell drops
    // a DBus menu, with every submenu in it, when its last opener lets go:
    // with only the opener below, moving it into a submenu let go of the top
    // menu, and the submenu opened empty.
    QsMenuOpener {
        menu: root.menuHandle
    }

    QsMenuOpener {
        id: opener
        menu: root.current
    }

    visible: root.open
    width: root.menuWidth
    height: column.implicitHeight + root.padding * 2

    opacity: root.open ? 1 : 0
    scale: root.open ? 1 : 0.96
    transformOrigin: Item.Top

    Behavior on opacity {
        enabled: root.settings.motion.global.motionEnabled
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    Behavior on scale {
        enabled: root.settings.motion.global.motionEnabled
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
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

    Column {
        id: column

        x: root.padding
        y: root.padding
        width: root.width - root.padding * 2

        // ---- back row (inside a submenu) ----
        TrayMenuRow {
            visible: root.stack.length > 0

            settings: root.settings
            width: parent.width
            height: root.rowHeight

            text: root.stack.length > 0 ? TrayMenu.cleanLabel(root.stack[root.stack.length - 1].text) : ""
            back: true

            onClicked: root.back()
        }

        Rectangle {
            visible: root.stack.length > 0
            width: parent.width
            height: 9
            color: "transparent"

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 1
                color: root.settings.islandColors.common.outlineVariant
            }
        }

        Flickable {
            id: list

            width: parent.width
            height: Math.min(listColumn.implicitHeight, root.maxListHeight)

            contentWidth: width
            contentHeight: listColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            layer.enabled: listEdgeMask.active
            layer.effect: listEdgeMask.effect

            Column {
                id: listColumn

                width: parent.width

                Repeater {
                    model: root.entries

                    Item {
                        id: entryItem

                        required property var modelData

                        width: listColumn.width
                        height: entryItem.modelData.isSeparator ? 9 : root.rowHeight

                        Rectangle {
                            visible: entryItem.modelData.isSeparator
                            anchors.verticalCenter: parent.verticalCenter
                            x: 8
                            width: parent.width - 16
                            height: 1
                            color: root.settings.islandColors.common.outlineVariant
                        }

                        TrayMenuRow {
                            visible: !entryItem.modelData.isSeparator
                            anchors.fill: parent

                            settings: root.settings

                            text: TrayMenu.cleanLabel(entryItem.modelData.text)
                            iconSource: String(entryItem.modelData.icon || "")
                            mark: TrayMenu.markKind(entryItem.modelData.buttonType)
                            checked: entryItem.modelData.checkState === Qt.Checked
                            submenu: entryItem.modelData.hasChildren === true
                            enabled: entryItem.modelData.enabled !== false

                            onClicked: root.activate(entryItem.modelData)
                        }
                    }
                }
            }
        }
    }

    ScrollEdgeMask {
        id: listEdgeMask

        view: list
        fadeSize: 28
        strength: root.settings.inputPopupEdgeFadeStrength
    }
}
