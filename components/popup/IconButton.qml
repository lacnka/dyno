import QtQuick
import "../layout"

// A round button that shows an icon and lights up under the pointer. Set the icon through icon.*.
Rectangle {
    id: root

    required property var settings
    property color hoverColor: "transparent"
    readonly property alias icon: icon
    readonly property alias hovered: hover.hovered

    signal tapped()

    color: hover.hovered ? hoverColor : "transparent"

    AdaptiveIcon {
        id: icon
        settings: root.settings
        anchors.centerIn: parent
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: root.tapped()
    }
}
