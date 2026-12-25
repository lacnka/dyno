import QtQuick
import "../layout"

// Level HUD shown inside the idle surface when volume or brightness changes:
// icon, progress track and value. Colours come from the idle palette so it
// follows dark/light mode like the clock.
Item {
    id: root

    required property var settings

    // { kind, percent, icon, label } from IdleTransient.describeLevel
    required property var hud

    readonly property color foreground: settings.idleColors.clockColor
    readonly property color secondary: settings.islandDateColor

    implicitHeight: settings.pillHeight

    AdaptiveIcon {
        id: icon

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        width: 16
        height: 16

        settings: root.settings

        source: root.settings.controlCentreAssetIconSource(root.hud.icon)

        tintColor: root.foreground
    }

    Rectangle {
        id: track

        anchors.left: icon.right
        anchors.leftMargin: 10
        anchors.right: valueText.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter

        height: 5
        radius: height / 2

        color: Qt.rgba(root.secondary.r, root.secondary.g, root.secondary.b, 0.28)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom

            // Never narrower than it is tall (R57): a 1-3 % fill stays a
            // round dot instead of a squashed sliver; 0 % shows no fill.
            width: root.hud.percent > 0
                ? Math.max(parent.height, parent.width * root.hud.percent / 100)
                : 0
            radius: parent.radius

            color: root.foreground

            Behavior on width {
                enabled: root.settings.motion.global.motionEnabled

                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        id: valueText

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        // Room for "100%"; a wider label ("Muted") pushes the track over.
        width: Math.max(38, implicitWidth)

        horizontalAlignment: Text.AlignRight

        text: root.hud.label

        color: root.foreground

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.clockFontSize - 2
        font.weight: root.settings.mediumFontWeight
        font.letterSpacing: root.settings.letterSpacing
        // Same-width digits: the value does not wobble while it changes.
        font.features: { "tnum": 1 }
    }
}
