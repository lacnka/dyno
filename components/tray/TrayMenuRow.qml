import QtQuick
import "../layout"
import "../theme"

// One line of the tray menu: an optional check or radio mark, an icon, the
// label, and a chevron for a submenu (or a back chevron on the Back row).
Item {
    id: root

    required property var settings

    property string text: ""
    property string iconSource: ""
    property string mark: ""            // "check", "radio" or ""
    property bool checked: false
    property bool submenu: false
    property bool back: false

    signal clicked()

    readonly property bool hovered: hover.hovered && root.enabled

    opacity: root.enabled ? 1 : 0.4

    SmoothRectangle {
        anchors.fill: parent
        radius: 10
        smoothness: root.settings.cornerSmoothness
        color: tap.pressed && root.enabled
            ? root.settings.islandColors.common.pressed
            : root.hovered ? root.settings.islandColors.common.hover : "transparent"

        // No fade (R57): sweeping down a menu left a trail of two or three
        // half-lit rows, and the fade from transparent black passed through
        // a grey-blue tint. A menu highlight follows the pointer at once.
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: chevron.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter

        spacing: 8

        // Back chevron, check / radio mark, or the entry's own icon.
        Item {
            width: 16
            height: 16
            anchors.verticalCenter: parent.verticalCenter
            visible: root.back || root.mark !== "" || root.iconSource !== ""

            AdaptiveIcon {
                settings: root.settings
                tintColor: root.settings.islandColors.common.text

                anchors.fill: parent
                visible: root.back
                source: root.settings.controlCentreAssetIconSource("chevron-right")
                sourceSize: Qt.size(32, 32)
                rotation: 180
            }

            // Check box.
            Rectangle {
                anchors.centerIn: parent
                visible: !root.back && root.mark === "check"
                width: 14
                height: 14
                radius: 4
                color: root.checked ? root.settings.islandColors.common.accent : "transparent"
                border.width: root.checked ? 0 : 1.5
                border.color: root.settings.islandColors.common.outline

                AdaptiveIcon {
                    anchors.centerIn: parent
                    visible: root.checked
                    width: 11
                    height: 11
                    settings: root.settings
                    source: root.settings.inputIconSource("check")
                    tintColor: root.settings.islandColors.common.textOnAccent
                }
            }

            // Radio button.
            Rectangle {
                anchors.centerIn: parent
                visible: !root.back && root.mark === "radio"
                width: 14
                height: 14
                radius: 7
                color: "transparent"
                border.width: 1.5
                border.color: root.checked ? root.settings.islandColors.common.accent : root.settings.islandColors.common.outline

                Rectangle {
                    anchors.centerIn: parent
                    visible: root.checked
                    width: 7
                    height: 7
                    radius: 3.5
                    color: root.settings.islandColors.common.accent
                }
            }

            Image {
                anchors.fill: parent
                visible: !root.back && root.mark === "" && root.iconSource !== ""
                source: root.iconSource
                sourceSize: Qt.size(32, 32)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - x)

            textFormat: Text.PlainText
            text: root.text
            elide: Text.ElideRight

            color: root.settings.islandColors.common.text
            font.family: root.settings.fontFamily
            font.pixelSize: 12
            font.weight: root.back ? Font.DemiBold : Font.Normal
        }
    }

    AdaptiveIcon {
        settings: root.settings
        tintColor: root.settings.islandColors.common.text

        id: chevron

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter

        width: root.submenu ? 12 : 0
        height: 12
        visible: root.submenu

        source: root.settings.controlCentreAssetIconSource("chevron-right")
        sourceSize: Qt.size(32, 32)
        opacity: 0.7
    }

    HoverHandler {
        id: hover
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
        id: tap
        enabled: root.enabled
        onTapped: root.clicked()
    }
}
