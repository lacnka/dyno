
import QtQuick

Item {
    id: root

    anchors.fill: parent

    required property var controller

    // Only expose PillModule input region.
    property alias moduleInputRegion: moduleRegion

    readonly property bool moduleHovered: moduleSensor.hovered && controller.moduleOpen

    readonly property bool hovered: moduleHovered

    // =================================
    // PILL MODULE INTERACTION REGION
    // =================================

    Item {
        id: moduleRegion

        // Remove inactive overlay completely.
        visible: root.controller.moduleOpen

        width: Math.max(controller.idleHitWidth, controller.moduleHitWidth)

        height: Math.max(controller.idleHitHeight, controller.moduleHitHeight)

        x: (root.width - width) / 2
        y: -controller.settings.hoverAreaPaddingY

        HoverHandler {
            id: moduleSensor

            blocking: false
        }
    }
}
