import QtQuick
import "../layout"
import "../pill"

// The notifications as their own small pill, the last one right of the resting
// island: shown while there are any. A click opens them, a right click clears
// them all.
SidePill {
    id: root

    required property var manager

    signal activated()
    signal clearAllRequested()

    wanted: root.manager.hasNotifications

    width: root.settings.notificationCentreHeight
    height: root.settings.notificationCentreHeight

    AdaptiveIcon {
        anchors.centerIn: parent

        width: root.settings.notificationCentreIconSize
        height: width

        settings: root.settings
        source: root.settings.iconUrl("control-centre/notifications")
        tintColor: root.settings.islandColors.common.accent
    }

    MouseArea {
        anchors.fill: parent
        z: 10

        enabled: root.enabled
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.clearAllRequested()
            else
                root.activated()
        }
    }
}
