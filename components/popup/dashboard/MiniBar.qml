import QtQuick

// A small rounded bar (0..1), vertical or horizontal, on a tinted track.
Item {
    id: root

    required property var settings

    property real fraction: 0
    property color color: "#888888"
    property bool vertical: true

    readonly property real clamped: Math.max(0, Math.min(1, root.fraction))

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) / 2
        color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.18)
    }

    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom

        width: root.vertical ? parent.width : Math.max(parent.height, parent.width * root.clamped)
        height: root.vertical ? Math.max(parent.width, parent.height * root.clamped) : parent.height
        radius: Math.min(parent.width, parent.height) / 2

        visible: root.clamped > 0
        color: root.color

        Behavior on height {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
        }

        Behavior on width {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
        }
    }
}
