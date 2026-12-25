import QtQuick
import Quickshell
import "../layout"

// A new notification, shown inside the island: the resting island grows into
// this card (application icon, name, title and text, up to two actions and a
// close button) and shrinks back when it goes. A click on the card opens the
// notification centre.
//
// This item covers the island surface; its content keeps the final banner
// layout, is centred on the surface and fades in as the surface reaches the
// banner size, so nothing shows outside a surface that is still growing.
Item {
    id: root

    required property var settings

    // The notification to show, or null.
    property var notification: null

    // True while the island shows the banner.
    property bool shown: false

    // Live size of the island surface.
    property real surfaceHeight: 0

    signal openRequested()
    signal closeRequested()
    signal actionRequested(var notificationId, string actionKey)

    // The last notification stays while the banner leaves.
    property var current: null

    onNotificationChanged: if (root.notification !== null) root.current = root.notification

    // Copied by length: a list from the manager is not always a JavaScript
    // array (Array.isArray can be false).
    readonly property var actions: {
        const list = root.current ? root.current.actions : null
        const out = []
        for (let i = 0; list && i < Math.min(2, list.length); ++i)
            out.push(list[i])
        return out
    }

    readonly property var colors: settings.islandColors.common

    // =================================
    // GEOMETRY
    // =================================

    readonly property real bannerWidth: settings.notificationBannerWidth

    readonly property real bannerHeight:
        settings.notificationBannerPadding * 2
        + settings.notificationBannerContentHeight
        + (actions.length > 0 ? 8 + settings.notificationBannerActionHeight : 0)

    // The tallest banner (with actions): the window reserves it.
    readonly property real maximumHeight:
        settings.notificationBannerPadding * 2
        + settings.notificationBannerContentHeight
        + 8 + settings.notificationBannerActionHeight

    // 0 while the surface is the resting island, 1 at the banner size.
    readonly property real growth: {
        const range = root.bannerHeight - root.settings.pillHeight
        if (range <= 0.5)
            return 1
        return Math.max(0, Math.min(1, (root.surfaceHeight - root.settings.pillHeight) / range))
    }

    // The content fades in over the last part of the growth.
    readonly property real contentOpacity: root.shown ? Math.max(0, Math.min(1, (root.growth - 0.55) / 0.45)) : 0

    // Takes the pointer only while it is on screen.
    readonly property bool interactive: root.shown && root.growth > 0.9

    visible: root.current !== null && root.contentOpacity > 0.001

    // For tests.
    readonly property alias contentItem: content

    // =================================
    // ICON RESOLUTION
    // =================================

    readonly property url bundledIcon: root.settings.iconUrl("control-centre/notifications")

    function usesBundledIcon(value) {
        return String(root.resolveIcon(value)) === String(root.bundledIcon)
    }

    function resolveIcon(value) {
        const icon = String(value || "").trim()

        if (!icon)
            return root.bundledIcon

        if (icon.startsWith("/") || icon.startsWith("file://") || icon.startsWith("qrc:/") || icon.startsWith("image://"))
            return icon

        const resolved = root.settings.appIconUrl(icon, true)
        return resolved.length > 0 ? resolved : root.bundledIcon
    }

    // =================================
    // CONTENT
    // =================================

    Item {
        id: content

        width: root.bannerWidth
        height: root.bannerHeight

        x: (root.width - width) / 2
        y: 0

        opacity: root.contentOpacity

        // A click anywhere on the card opens the notification centre.
        MouseArea {
            anchors.fill: parent

            enabled: root.interactive
            cursorShape: Qt.PointingHandCursor

            onClicked: root.openRequested()
        }

        Rectangle {
            id: appIconFrame

            x: root.settings.notificationBannerPadding
            y: root.settings.notificationBannerPadding + (root.settings.notificationBannerContentHeight - height) / 2

            width: 40
            height: 40
            radius: 13

            color: root.colors.accentContainer

            AdaptiveIcon {
                anchors.fill: parent
                anchors.margins: 7

                settings: root.settings

                source: root.resolveIcon(root.current ? root.current.app_icon : "")
                sourceSize: Qt.size(48, 48)

                tintEnabled: root.usesBundledIcon(root.current ? root.current.app_icon : "")
                tintColor: root.colors.textOnAccentContainer
            }
        }

        Column {
            anchors.left: appIconFrame.right
            anchors.leftMargin: 12
            anchors.right: closeButton.left
            anchors.rightMargin: 8

            y: root.settings.notificationBannerPadding + (root.settings.notificationBannerContentHeight - height) / 2

            spacing: 1

            Text {
                width: parent.width

                textFormat: Text.PlainText
                text: root.current ? String(root.current.app_name || "Application") : ""

                color: root.settings.idleColors.clockColor
                opacity: 0.6
                font.family: root.settings.fontFamily
                font.pixelSize: 11

                // One line: a sender's line breaks would otherwise spill out of the banner (R67).
                maximumLineCount: 1
                elide: Text.ElideRight
            }

            Text {
                width: parent.width

                textFormat: Text.PlainText
                text: root.current ? String(root.current.summary || "") : ""

                color: root.settings.idleColors.clockColor
                font.family: root.settings.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold

                // One line: a sender's line breaks would otherwise spill out of the banner (R67).
                maximumLineCount: 1
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: text.length > 0

                textFormat: Text.PlainText
                text: root.current ? String(root.current.body || "") : ""

                color: root.settings.idleColors.clockColor
                opacity: 0.75
                font.family: root.settings.fontFamily
                font.pixelSize: 11

                // One line: a sender's line breaks would otherwise spill out of the banner (R67).
                maximumLineCount: 1
                elide: Text.ElideRight
            }
        }

        // Close.
        Rectangle {
            id: closeButton

            anchors.right: parent.right
            anchors.rightMargin: root.settings.notificationBannerPadding
            y: root.settings.notificationBannerPadding

            width: 24
            height: 24
            radius: 12

            color: closeArea.containsMouse
                ? Qt.rgba(root.settings.idleColors.clockColor.r, root.settings.idleColors.clockColor.g,
                          root.settings.idleColors.clockColor.b, 0.16)
                : "transparent"

            AdaptiveIcon {
                anchors.centerIn: parent

                width: 11
                height: 11

                settings: root.settings
                source: root.settings.inputIconSource("close")
                tintColor: root.settings.idleColors.clockColor
            }

            MouseArea {
                id: closeArea

                anchors.fill: parent

                enabled: root.interactive
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: root.closeRequested()
            }
        }

        // Actions: one row of equal buttons under the text.
        Row {
            id: actionRow

            x: root.settings.notificationBannerPadding
            y: root.settings.notificationBannerPadding + root.settings.notificationBannerContentHeight + 8

            width: parent.width - root.settings.notificationBannerPadding * 2
            spacing: 8

            visible: root.actions.length > 0

            Repeater {
                model: root.actions

                delegate: Rectangle {
                    id: actionButton

                    required property var modelData
                    required property int index

                    width: (actionRow.width - actionRow.spacing * (root.actions.length - 1)) / root.actions.length
                    height: root.settings.notificationBannerActionHeight
                    radius: height / 2

                    color: actionButton.index === 0
                        ? (actionArea.containsMouse ? Qt.darker(root.colors.accent, 1.08) : root.colors.accent)
                        : Qt.rgba(root.settings.idleColors.clockColor.r, root.settings.idleColors.clockColor.g,
                                  root.settings.idleColors.clockColor.b, actionArea.containsMouse ? 0.22 : 0.14)

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10

                        textFormat: Text.PlainText
                        text: actionButton.modelData.label

                        color: actionButton.index === 0 ? root.colors.textOnAccent : root.settings.idleColors.clockColor
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium

                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        id: actionArea

                        anchors.fill: parent

                        enabled: root.interactive
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: root.actionRequested(root.current.id, actionButton.modelData.key)
                    }
                }
            }
        }
    }
}
