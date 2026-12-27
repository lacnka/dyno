import QtQuick
import "../layout"

// "DynoShell 1.3 is ready" on the lock screen, in the style of the card with
// the song. A click only says that it may be installed: UpdateManager waits
// until the screen is open again, because an update restarts the shell.
Item {
    id: root

    required property var settings
    required property var updateManager

    property string fontFamily: "sans-serif"

    readonly property string version: root.updateManager ? root.updateManager.reminder : ""
    readonly property bool hasUpdate: root.version !== ""
    readonly property bool chosenNow: root.updateManager !== null && root.updateManager.restartWaiting

    signal chosen()

    function choose() {
        if (root.chosenNow)
            root.updateManager.cancelWaiting()
        else
            root.updateManager.installNow("now")
        root.chosen()
    }

    implicitWidth: 340
    implicitHeight: 60

    Rectangle {
        id: card

        anchors.fill: parent

        radius: 22
        color: Qt.rgba(1, 1, 1, 0.16)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
    }

    Rectangle {
        id: badge

        x: 12
        anchors.verticalCenter: parent.verticalCenter

        width: 36
        height: 36
        radius: root.settings.rowRadius(card.radius, badge.x)
        color: Qt.rgba(1, 1, 1, 0.16)

        AdaptiveIcon {
            anchors.centerIn: parent
            width: 18
            height: 18

            settings: root.settings
            source: root.settings.settingsIconSource(root.chosenNow ? "check" : "arrow-down")
            tintColor: "white"
        }
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: 12
        anchors.right: button.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter

        spacing: 2

        Text {
            textFormat: Text.PlainText

            width: parent.width
            elide: Text.ElideRight

            text: "DynoShell " + root.version + (root.chosenNow ? "" : " is ready")
            color: "white"

            font.family: root.fontFamily
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText

            width: parent.width
            elide: Text.ElideRight

            text: root.chosenNow ? "Installs after you unlock" : "A new version to install"
            color: Qt.rgba(1, 1, 1, 0.7)

            font.family: root.fontFamily
            font.pixelSize: 12
        }
    }

    Rectangle {
        id: button

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter

        width: label.implicitWidth + 26
        height: 32
        radius: height / 2
        color: Qt.rgba(1, 1, 1, (buttonArea.containsMouse ? 0.3 : 0.2))

        Text {
            id: label

            anchors.centerIn: parent
            textFormat: Text.PlainText

            text: root.chosenNow ? "Cancel" : "Update"
            color: "white"

            font.family: root.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: buttonArea

            anchors.fill: parent

            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onClicked: root.choose()
        }
    }
}
