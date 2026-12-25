import QtQuick

Item {
    id: root

    required property var settings
    required property var inputManager

    property bool active: false

    signal activated(string moduleId)

    readonly property string layoutCode: inputManager.keyboardLayoutCode

    // Settings > Keyboard: "both" (icon and code), "code" or "icon".
    readonly property string indicatorStyle: root.settings.keyboardIndicatorStyle

    // A short nudge when the layout changes, so a switch is noticed.
    onLayoutCodeChanged: {
        if (root.settings.motion.global.motionEnabled && root.visible)
            nudge.restart()
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    width: implicitWidth
    height: implicitHeight

    ModuleButton {
        id: button

        settings: root.settings

        active: root.active

        moduleId: "input-keyboard"

        imageSource: root.indicatorStyle === "code" ? "" : root.settings.keyboardIconSource

        label: root.indicatorStyle === "icon" ? "" : root.layoutCode

        transformOrigin: Item.Center

        SequentialAnimation on scale {
            id: nudge
            running: false
            NumberAnimation { to: 1.12; duration: 90; easing.type: Easing.OutCubic }
            NumberAnimation { to: 1; duration: 180; easing.type: Easing.OutBack }
        }

        onActivated: (requestedId) =>
            root.activated(requestedId)
    }

    // Left click opens the Input popup (see ModuleButton). Right or middle
    // click cycles to the next configured keyboard layout without opening it.
    TapHandler {
        acceptedButtons: Qt.RightButton | Qt.MiddleButton

        enabled: root.inputManager.configuredLayouts.length > 1

        onTapped: root.inputManager.switchToNextLayout()
    }
}