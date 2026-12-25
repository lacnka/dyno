import QtQuick
import "../layout"
import "../data/LockScreen.js" as LockScreen

// Sleep, Restart and Shut Down as round translucent buttons with a label
// under each, like a login window. A click only asks (`requested`); the lock
// screen shows a confirmation first.
Row {
    id: root

    required property var settings
    property string fontFamily: "sans-serif"

    signal requested(string action)

    spacing: 34

    Repeater {
        model: LockScreen.POWER_ACTIONS

        Column {
            id: button

            required property var modelData

            spacing: 7

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter

                width: 40
                height: 40
                radius: 20

                color: Qt.rgba(1, 1, 1, area.pressed ? 0.34 : area.containsMouse ? 0.26 : 0.18)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.16)

                Behavior on color { ColorAnimation { duration: 120 } }

                AdaptiveIcon {
                    settings: root.settings

                    anchors.centerIn: parent
                    width: 20
                    height: 20

                    source: root.settings.iconUrl("lock/"
                        + (button.modelData.id === "suspend" ? "sleep"
                           : button.modelData.id === "reboot" ? "restart" : "shutdown"))
                    tintColor: "white"
                }

                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: root.requested(button.modelData.id)
                }
            }

            Text {
                textFormat: Text.PlainText

                anchors.horizontalCenter: parent.horizontalCenter

                text: button.modelData.label
                color: Qt.rgba(1, 1, 1, 0.85)

                font.family: root.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }
    }
}
