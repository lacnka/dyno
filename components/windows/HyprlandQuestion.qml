import QtQuick
import "../popup"
import "../settings"
import "../theme"

// "Keep this?" after DynoShell has become the Hyprland config (1.4.0). It does
// not depend on Settings, and doing nothing is an answer as well: then the
// config from before comes back (HyprlandConfigManager).
Item {
    id: root

    required property var settings
    // HyprlandConfigManager.
    required property var manager
    // { action id: shortcut }.
    property var bindings: ({})

    readonly property int secondsLeft: root.manager.secondsLeft
    // Of the whole time, for the line at the bottom.
    property int allSeconds: 20

    readonly property var colors: root.settings.islandColors.common

    // The three that help most; one without a shortcut is left out.
    readonly property var keys: [
        { keys: root.bindings.terminal || "", what: "terminal" },
        { keys: root.bindings.spotlight || "", what: "Spotlight" },
        { keys: root.bindings["win-close"] || "", what: "close" }
    ].filter(k => k.keys !== "")

    readonly property real padding: 22

    width: 420
    height: Math.round(column.implicitHeight) + 2 * root.padding + 4

    Accessible.role: Accessible.Dialog
    Accessible.name: title.text

    ShellSurface {
        anchors.fill: parent

        settings: root.settings
        solid: root.settings.popupColors.common.surface

        radius: 24
        border.color: root.settings.islandColors.common.outlineVariant
    }

    Column {
        id: column

        x: root.padding
        y: root.padding
        width: root.width - 2 * root.padding
        spacing: 12

        Text {
            id: title

            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: "Keep DynoShell as your Hyprland config?"
            color: root.colors.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(17)
            font.weight: Font.DemiBold
        }

        Text {
            objectName: "questionWords"

            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            lineHeight: 1.15
            text: "Check your screens, your keyboard and your mouse. Without an answer everything goes back in "
                + root.secondsLeft + (root.secondsLeft === 1 ? " second." : " seconds.")
            color: root.colors.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(12)
            font.weight: root.settings.normalFontWeight
        }

        Text {
            objectName: "questionKeys"

            visible: root.keys.length > 0
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            lineHeight: 1.15
            text: "To try: " + root.keys.map(k => k.keys + " (" + k.what + ")").join(", ")
            color: root.colors.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
        }

        Row {
            anchors.right: parent.right
            topPadding: 6
            spacing: 8

            SettingsButton {
                objectName: "goBackButton"
                settings: root.settings
                label: "Go back"

                onClicked: root.manager.goBack("")
            }

            SettingsButton {
                objectName: "keepButton"
                settings: root.settings
                label: "Keep it"
                prominent: true

                onClicked: root.manager.keep()
            }
        }

        // The time that is left.
        Rectangle {
            width: parent.width
            height: 3
            radius: 1.5
            color: root.colors.surfaceContainerHigh

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.secondsLeft / root.allSeconds))
                height: parent.height
                radius: parent.radius
                color: root.colors.accent

                Behavior on width {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 1000 }
                }
            }
        }
    }
}
