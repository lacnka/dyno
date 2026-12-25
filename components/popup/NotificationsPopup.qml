import QtQuick
import Quickshell
import "../layout"
import "../animations/containers"
import "../data/NotificationModel.js" as NotificationModel
import "../theme"

// The notification centre, opened out of the island like every other popup:
// a header with the count and Clear all, then the notifications grouped by
// application (name, count, Mute), each on its own card with its actions and
// a dismiss button. The list scrolls past a maximum height and dissolves at
// its edges while it does.
Item {
    id: root

    required property var settings
    required property var manager

    property real sharedSurfaceParentRadius: settings.notificationsPopupRadius
    property real sharedSurfaceSideInset: 0
    property bool active: false

    signal clearAllRequested()

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(sharedSurfaceParentRadius, sharedSurfaceSideInset, width, height)

    // Cards inside the panel are concentric with it.
    readonly property real cardRadius: settings.nestedRadius(sharedSurfaceRadius, settings.notificationsPopupPadding)

    // =================================
    // GEOMETRY
    // =================================

    readonly property int visibleRowCount: Math.min(manager.notificationCount, settings.notificationsPopupMaxRows)

    // Rows, the gaps between them and one header per application, so a short
    // list is shown whole (nothing cut off, nothing to scroll).
    readonly property real naturalListHeight:
        visibleRowCount * settings.notificationsPopupRowHeight
        + Math.max(0, visibleRowCount - 1) * settings.notificationsPopupRowSpacing
        + NotificationModel.sectionCount(manager.notifications, visibleRowCount)
        * settings.notificationsPopupGroupHeaderHeight

    readonly property real listViewportHeight: Math.min(naturalListHeight, settings.notificationsPopupMaxListHeight)

    // The tallest the popup can be (the window reserves it).
    readonly property real maximumHeight:
        settings.notificationsPopupPadding * 2
        + settings.notificationsPopupHeaderHeight
        + settings.notificationsPopupSectionSpacing
        + settings.notificationsPopupMaxListHeight

    // Opened by a shortcut with nothing to show.
    readonly property bool empty: manager.notificationCount === 0
    readonly property real emptyHeight: 56

    implicitWidth: settings.notificationsPopupWidth
    implicitHeight:
        settings.notificationsPopupPadding * 2
        + settings.notificationsPopupHeaderHeight
        + settings.notificationsPopupSectionSpacing
        + (empty ? emptyHeight : listViewportHeight)

    width: implicitWidth
    height: implicitHeight

    // For layout tests.
    readonly property alias listView: notificationList
    readonly property alias listEdgeMaskItem: listEdgeMask
    readonly property alias panelSurface: panelSurface
    readonly property alias clearAllButton: clearAllButton

    readonly property var colors: settings.islandColors.common

    // =================================
    // ICON RESOLUTION
    // =================================

    readonly property url bundledNotificationIcon: root.settings.iconUrl("control-centre/notifications")

    // The bundled glyph is tinted; an application's own coloured icon never is.
    function usesBundledIcon(iconValue) {
        return String(root.resolveNotificationIcon(iconValue)) === String(root.bundledNotificationIcon)
    }

    function resolveNotificationIcon(iconValue) {
        const icon = String(iconValue || "").trim()

        if (!icon)
            return root.bundledNotificationIcon

        if (icon.startsWith("/") || icon.startsWith("file://") || icon.startsWith("qrc:/") || icon.startsWith("image://"))
            return icon

        const themeIcon = root.settings.appIconUrl(icon, true)
        return themeIcon.length > 0 ? themeIcon : root.bundledNotificationIcon
    }

    // =================================
    // PANEL
    // =================================

    SmoothRectangle {
        id: panelSurface

        anchors.fill: parent

        radius: root.sharedSurfaceRadius
        smoothness: root.settings.cornerSmoothness
        color: root.colors.surface
        antialiasing: true

        border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0
        border.color: root.settings.surfaceOutlineColor
    }

    MotionReveal {
        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "popup"

        Column {
            x: root.settings.notificationsPopupPadding
            y: root.settings.notificationsPopupPadding

            width: parent.width - root.settings.notificationsPopupPadding * 2

            spacing: root.settings.notificationsPopupSectionSpacing

            // ---------------------------------
            // HEADER
            // ---------------------------------

            // The coloured header card (R56).
            PopupHero {
                id: headerCard

                width: parent.width
                height: root.settings.notificationsPopupHeaderHeight

                accent: root.colors.accent
                radius: root.cardRadius
                smoothness: root.settings.cornerSmoothness

                Rectangle {
                    id: headerBadge

                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter

                    width: 34
                    height: 34
                    radius: 17

                    color: headerCard.chip
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.28)

                    AdaptiveIcon {
                        anchors.centerIn: parent

                        width: 16
                        height: 16

                        settings: root.settings
                        source: root.bundledNotificationIcon
                        tintColor: headerCard.ink
                    }
                }

                Column {
                    anchors.left: headerBadge.right
                    anchors.leftMargin: 10
                    anchors.right: clearAllButton.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 1

                    Text {
                        width: parent.width

                        textFormat: Text.PlainText
                        text: "Notifications"

                        color: headerCard.ink
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.notificationCentreHeaderFontSize
                        font.weight: Font.DemiBold

                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width

                        textFormat: Text.PlainText
                        text: {
                            const count = root.manager.notificationCount
                            if (count === 0)
                                return "You are all caught up"
                            const apps = NotificationModel.sectionCount(root.manager.notifications, count)
                            return count + (count === 1 ? " notification" : " notifications")
                                + (apps > 1 ? " from " + apps + " apps" : "")
                        }

                        color: headerCard.inkSoft
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11

                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    id: clearAllButton

                    visible: !root.empty

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter

                    width: clearAllRow.implicitWidth + 24
                    height: 30
                    radius: 15

                    color: headerCard.chip
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, clearAllHover.hovered ? 0.5 : 0.28)

                    Row {
                        id: clearAllRow

                        anchors.centerIn: parent
                        spacing: 6

                        AdaptiveIcon {
                            anchors.verticalCenter: parent.verticalCenter

                            width: 12
                            height: 12

                            settings: root.settings
                            source: root.settings.inputIconSource("close")
                            tintColor: headerCard.ink
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter

                            textFormat: Text.PlainText
                            text: "Clear all"

                            color: headerCard.ink
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    HoverHandler {
                        id: clearAllHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: root.clearAllRequested()
                    }
                }
            }

            // ---------------------------------
            // EMPTY STATE
            // ---------------------------------

            SmoothRectangle {
                width: parent.width
                height: root.emptyHeight

                visible: root.empty

                radius: root.cardRadius
                smoothness: root.settings.cornerSmoothness
                color: root.colors.surfaceContainer

                Row {
                    anchors.centerIn: parent
                    spacing: 8

                    AdaptiveIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 14
                        height: 14
                        settings: root.settings
                        source: root.settings.inputIconSource("check")
                        tintColor: root.colors.accent
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter

                        textFormat: Text.PlainText
                        text: "No notifications"

                        color: root.colors.secondaryText
                        font.family: root.settings.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            // ---------------------------------
            // NOTIFICATION LIST
            // ---------------------------------

            ListView {
                id: notificationList

                width: parent.width
                height: root.listViewportHeight

                visible: height > 0
                clip: true

                // The list dissolves into the panel at both edges while it
                // can scroll (alpha mask: no strip of colour has to match).
                layer.enabled: listEdgeMask.active
                layer.effect: listEdgeMask.effect

                spacing: root.settings.notificationsPopupRowSpacing
                boundsBehavior: Flickable.StopAtBounds

                readonly property ListPlace place: ListPlace {
                    view: notificationList
                    items: root.manager.notifications
                }

                // One header per application: name, count and mute.
                section.property: "app"
                section.criteria: ViewSection.FullString

                section.delegate: Item {
                    id: groupHeader

                    required property string section

                    readonly property bool muted: root.manager.isAppMuted(groupHeader.section)
                    readonly property int count:
                        root.manager.notifications.filter(item => item.app === groupHeader.section).length

                    width: notificationList.width
                    height: root.settings.notificationsPopupGroupHeaderHeight

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.right: muteChip.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter

                        spacing: 6

                        Text {

                            width: Math.min(implicitWidth, parent.width - groupCount.width - mutedMark.width - 12)

                            textFormat: Text.PlainText
                            text: groupHeader.section

                            color: root.colors.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold

                            elide: Text.ElideRight
                        }

                        Rectangle {
                            id: groupCount

                            anchors.verticalCenter: parent.verticalCenter

                            width: Math.max(18, countLabel.implicitWidth + 10)
                            height: 18
                            radius: 9

                            color: root.colors.surfaceContainerHigh

                            Text {
                                id: countLabel

                                anchors.centerIn: parent

                                textFormat: Text.PlainText
                                text: String(groupHeader.count)

                                color: root.colors.secondaryText
                                font.family: root.settings.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        Text {
                            id: mutedMark

                            anchors.verticalCenter: parent.verticalCenter
                            visible: groupHeader.muted

                            textFormat: Text.PlainText
                            text: "Muted"

                            color: root.colors.secondaryText
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    Rectangle {
                        id: muteChip

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        width: muteLabel.implicitWidth + 20
                        height: 22
                        radius: 11

                        color: muteHover.hovered ? root.colors.hover : "transparent"

                        border.width: 1
                        border.color: root.colors.outlineVariant

                        Text {
                            id: muteLabel

                            anchors.centerIn: parent

                            textFormat: Text.PlainText
                            text: groupHeader.muted ? "Unmute" : "Mute"

                            color: root.colors.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                        }

                        HoverHandler {
                            id: muteHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: root.manager.toggleMuteApp(groupHeader.section)
                        }
                    }
                }

                delegate: Item {
                    id: notificationDelegate

                    required property var modelData

                    // A list from the model is not always a JavaScript array
                    // (Array.isArray is false), so copy it by its length.
                    readonly property var actions: {
                        const list = notificationDelegate.modelData.actions
                        const out = []
                        for (let i = 0; list && i < Math.min(2, list.length); ++i)
                            out.push(list[i])
                        return out
                    }

                    width: notificationList.width
                    height: root.settings.notificationsPopupRowHeight

                    SmoothRectangle {
                        anchors.fill: parent

                        radius: root.cardRadius
                        smoothness: root.settings.cornerSmoothness
                        color: rowHover.hovered ? root.colors.surfaceContainerHigh : root.colors.surfaceContainer
                        antialiasing: true

                        Behavior on color {
                            enabled: root.settings.motion.global.motionEnabled
                            ColorAnimation { duration: 120 }
                        }
                    }

                    HoverHandler {
                        id: rowHover
                    }

                    // Application icon.
                    Rectangle {
                        id: appIconFrame

                        x: 12
                        anchors.verticalCenter: parent.verticalCenter

                        width: 38
                        height: 38
                        radius: 12

                        color: root.colors.accentContainer

                        AdaptiveIcon {
                            anchors.fill: parent
                            anchors.margins: 6

                            settings: root.settings

                            source: root.resolveNotificationIcon(notificationDelegate.modelData.app_icon)
                            sourceSize: Qt.size(48, 48)

                            tintEnabled: root.usesBundledIcon(notificationDelegate.modelData.app_icon)
                            tintColor: root.colors.textOnAccentContainer
                        }
                    }

                    // Text.
                    Column {
                        anchors.left: appIconFrame.right
                        anchors.leftMargin: 12
                        anchors.right: actionColumn.visible ? actionColumn.left : dismissButton.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter

                        spacing: 2

                        Text {
                            width: parent.width

                            textFormat: Text.PlainText
                            text: String(notificationDelegate.modelData.app_name || "Application")

                            color: root.colors.secondaryText
                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.notificationCentreAppFontSize

                            maximumLineCount: 1
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width

                            textFormat: Text.PlainText
                            text: String(notificationDelegate.modelData.summary || "")

                            color: root.colors.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.notificationCentreSummaryFontSize
                            font.weight: Font.DemiBold

                            maximumLineCount: 1
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            visible: text.length > 0

                            textFormat: Text.PlainText
                            text: String(notificationDelegate.modelData.body || "")

                            color: root.colors.secondaryText
                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.notificationCentreBodyFontSize

                            maximumLineCount: 2
                            wrapMode: Text.WordWrap
                            elide: Text.ElideRight
                        }
                    }

                    // Up to two actions.
                    Column {
                        id: actionColumn

                        anchors.right: dismissButton.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter

                        visible: notificationDelegate.actions.length > 0

                        width: 82
                        spacing: 6

                        Repeater {
                            model: notificationDelegate.actions

                            delegate: Rectangle {
                                id: actionChip

                                required property var modelData
                                required property int index

                                width: actionColumn.width
                                height: 26
                                radius: 13

                                // The first action is the main one.
                                color: actionChip.index === 0
                                    ? (actionHover.hovered ? Qt.darker(root.colors.accent, 1.08) : root.colors.accent)
                                    : (actionHover.hovered ? root.colors.hover : root.colors.surfaceContainerHigh)

                                Text {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8

                                    textFormat: Text.PlainText
                                    text: actionChip.modelData.label

                                    color: actionChip.index === 0 ? root.colors.textOnAccent : root.colors.text
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.Medium

                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }

                                HoverHandler {
                                    id: actionHover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: root.manager.invokeAction(
                                        notificationDelegate.modelData.id,
                                        actionChip.modelData.key
                                    )
                                }
                            }
                        }
                    }

                    // Dismiss.
                    Rectangle {
                        id: dismissButton

                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.top: parent.top
                        anchors.topMargin: 8

                        width: 24
                        height: 24
                        radius: 12

                        color: dismissHover.hovered ? root.colors.hover : "transparent"
                        opacity: rowHover.hovered || dismissHover.hovered ? 1 : 0.55

                        AdaptiveIcon {
                            anchors.centerIn: parent

                            width: 11
                            height: 11

                            settings: root.settings
                            source: root.settings.inputIconSource("close")
                            tintColor: root.colors.text
                        }

                        HoverHandler {
                            id: dismissHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: root.manager.dismissNotification(notificationDelegate.modelData.id)
                        }
                    }
                }
            }
        }
    }

    // Alpha mask that makes the list dissolve at its edges.
    ScrollEdgeMask {
        id: listEdgeMask

        view: notificationList

        fadeSize: root.settings.inputPopupEdgeFadeSize
        strength: root.settings.inputPopupEdgeFadeStrength
    }
}
