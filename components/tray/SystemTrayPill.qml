import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../animations"
import "../layout"
import "../layout/LayoutMath.js" as LayoutMath
import "../pill"

// The icons of the system tray as their own small pill, the last one left of
// the resting island. More than a few are folded; a click unfolds them.
SidePill {
    id: root

    property bool expanded: false

    readonly property var trayItems: activeTrayItems.values
    readonly property int itemCount: trayItems.length

    readonly property bool expandable: itemCount > settings.systemTrayMaxVisibleItems
    readonly property var displayedItems: expanded ? trayItems : trayItems.slice(0, settings.systemTrayMaxVisibleItems)

    // The island draws the menu in the shell's own style (TrayMenu).
    signal menuRequested(var menuHandle, var anchorItem)

    // Turned off in Settings > Island counts as having nothing to show.
    wanted: itemCount > 0 && settings.systemTrayEnabled

    // Without icons there is nothing to fade.
    visible: wanted && (!tucked || opacity > 0.001)

    // R59: concentric ends. An icon's air to the pill's end equals its air
    // above and below ((height - icon) / 2, 7 px for a 16 px icon in a 30 px
    // pill), so the first and last item are centred on the round ends; the
    // icons are that same air apart. Each item's click area reaches half the
    // gap on each side.
    readonly property real iconAir: Math.max(0, (settings.systemTrayHeight - settings.systemTrayIconSize) / 2)

    readonly property var rowLayout: {
        const items = []
        for (let i = 0; i < displayedItems.length; ++i)
            items.push({ width: settings.systemTrayIconSize, height: settings.systemTrayIconSize })
        if (expandable)
            items.push({ width: settings.systemTrayExpandIconSize, height: settings.systemTrayExpandIconSize })
        return LayoutMath.concentricRow(settings.systemTrayHeight, items, iconAir)
    }

    readonly property real targetWidth: rowLayout.width
    readonly property alias row: trayRow

    width: targetWidth

    onExpandableChanged: if (!expandable) expanded = false
    onModuleOpenChanged: if (moduleOpen) expanded = false

    function toggleExpanded() {
        if (root.expandable)
            root.expanded = !root.expanded
    }

    function showItemMenu(item, anchorItem) {
        if (!item.hasMenu || !item.menu)
            return false

        root.menuRequested(item.menu, anchorItem)
        return true
    }

    ScriptModel {
        id: activeTrayItems

        objectProp: "id"
        values: SystemTray.items.values.filter(item => item.status !== Status.Passive)
    }

    MouseArea {
        anchors.fill: parent

        enabled: root.expandable && !root.moduleOpen
        cursorShape: Qt.PointingHandCursor

        onClicked: root.toggleExpanded()
    }

    Row {
        id: trayRow

        x: root.rowLayout.lead - root.iconAir / 2
        anchors.verticalCenter: parent.verticalCenter

        spacing: 0

        height: parent.height

        // ---------------------------------
        // APPLICATION TRAY ICONS
        // ---------------------------------

        Repeater {
            model: root.displayedItems

            delegate: Item {
                id: trayIcon

                required property var modelData

                width: root.settings.systemTrayIconSize + root.iconAir

                height: parent.height

                Image {
                    width: root.settings.systemTrayIconSize
                    height: width

                    anchors.centerIn: parent

                    source: root.settings.trayIconUrl(trayIcon.modelData.icon)

                    sourceSize.width: root.settings.systemTrayIconSize

                    sourceSize.height: root.settings.systemTrayIconSize

                    fillMode: Image.PreserveAspectFit

                    smooth: true

                    asynchronous: true
                }

                MouseArea {
                    anchors.fill: parent

                    acceptedButtons: Qt.LeftButton
                        | Qt.MiddleButton
                        | Qt.RightButton

                    cursorShape: Qt.PointingHandCursor

                    onClicked: mouse => {

                        const item = trayIcon.modelData

                        // LEFT CLICK
                        if (mouse.button === Qt.LeftButton) {

                            if (item.onlyMenu && item.hasMenu) {
                                root.showItemMenu(item, trayIcon)
                            } else {
                                item.activate()
                            }

                            return
                        }

                        // MIDDLE CLICK
                        if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate()
                            return
                        }

                        // RIGHT CLICK
                        if (mouse.button === Qt.RightButton) {

                            if (item.hasMenu) {
                                root.showItemMenu(item, trayIcon)
                            } else {
                                item.secondaryActivate()
                            }

                            return
                        }
                    }

                    hoverEnabled: true
                    preventStealing: true
                }
            }
        }

        // ---------------------------------
        // EXPAND / COLLAPSE INDICATOR
        // ---------------------------------

        Item {
            visible: root.expandable

            width: visible ? root.settings.systemTrayExpandIconSize + root.iconAir : 0

            height: parent.height

            AdaptiveIcon {
                settings: root.settings
                tintColor: root.settings.textOnSurfaceColor

                anchors.centerIn: parent

                width: root.settings.systemTrayExpandIconSize
                height: root.settings.systemTrayExpandIconSize

                source: root.settings.controlCentreAssetIconSource("chevron-right")

                sourceSize: Qt.size(32, 32)

                rotation: root.expanded ? 0 : 180
            }
        }
    }

    Behavior on width {
        enabled: root.settings.motion.global.motionEnabled

        IslandMorphAnimation {
            settings: root.settings
        }
    }
}
