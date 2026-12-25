import QtQuick
import "../layout"
import "../media"

// "Now playing" card of the lock screen: cover, title, artist and the three
// playback buttons. Only playback can be controlled; nothing opens.
Item {
    id: root

    required property var settings
    required property var mediaManager

    property string fontFamily: "sans-serif"

    readonly property bool hasTrack: mediaManager !== null && mediaManager.available && mediaManager.trackTitle !== ""

    implicitWidth: 340
    implicitHeight: 76

    Rectangle {
        id: card

        anchors.fill: parent

        radius: 22
        color: Qt.rgba(1, 1, 1, 0.16)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
    }

    CoverArtwork {
        id: cover

        settings: root.settings

        x: 12
        anchors.verticalCenter: parent.verticalCenter

        diameter: 52
        // Concentric with the card: its radius less the 12 px inset.
        radiusRatio: root.settings.rowRadius(card.radius, cover.x) / cover.diameter
        source: root.hasTrack ? root.mediaManager.trackArtUrl : ""
        glyphColor: "white"
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: 12
        anchors.right: controls.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter

        spacing: 2

        Text {
            textFormat: Text.PlainText

            width: parent.width
            elide: Text.ElideRight

            text: root.hasTrack ? root.mediaManager.trackTitle : ""
            color: "white"

            font.family: root.fontFamily
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText

            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""

            text: root.hasTrack ? root.mediaManager.trackArtist : ""
            color: Qt.rgba(1, 1, 1, 0.7)

            font.family: root.fontFamily
            font.pixelSize: 12
        }
    }

    Row {
        id: controls

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter

        spacing: 4

        Repeater {
            model: [
                { id: "previous", icon: "previous", size: 18 },
                { id: "toggle", icon: "", size: 22 },
                { id: "next", icon: "next", size: 18 }
            ]

            Item {
                id: button

                required property var modelData

                readonly property bool usable: {
                    if (!root.hasTrack)
                        return false
                    if (modelData.id === "previous")
                        return root.mediaManager.canGoPrevious
                    if (modelData.id === "next")
                        return root.mediaManager.canGoNext
                    return root.mediaManager.canTogglePlaying
                }

                width: 34
                height: 34

                Rectangle {
                    anchors.fill: parent

                    radius: width / 2
                    color: Qt.rgba(1, 1, 1, buttonArea.containsMouse && button.usable ? 0.16 : 0)
                }

                AdaptiveIcon {
                    settings: root.settings

                    anchors.centerIn: parent
                    width: button.modelData.size
                    height: button.modelData.size

                    opacity: button.usable ? 1 : 0.4
                    tintColor: "white"

                    source: root.settings.iconUrl(
                        "control-centre/"
                        + (button.modelData.icon !== ""
                            ? button.modelData.icon
                            : (root.hasTrack && root.mediaManager.isPlaying ? "pause" : "play")))
                }

                MouseArea {
                    id: buttonArea

                    anchors.fill: parent

                    enabled: button.usable
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: {
                        if (button.modelData.id === "previous")
                            root.mediaManager.previous()
                        else if (button.modelData.id === "next")
                            root.mediaManager.next()
                        else
                            root.mediaManager.togglePlayback()
                    }
                }
            }
        }
    }
}
