import QtQuick
import "../layout"

Item {
    id: root

    signal activated()

    readonly property bool pointerHovered: logoHover.hovered

    required property var settings

    implicitWidth: settings.logoSize
    implicitHeight: settings.pillHeight

    AdaptiveIcon {
        anchors.centerIn: parent

        settings: root.settings

        source: root.settings.resolvedOsLogoSource
        tintColor: root.settings.idleColors.clockColor

        width: root.settings.logoSize
        height: root.settings.logoSize

        asynchronous: false
    }

    HoverHandler {
        id: logoHover

        blocking: false

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {

        gesturePolicy: TapHandler.ReleaseWithinBounds

        onTapped: root.activated()
    }
}
