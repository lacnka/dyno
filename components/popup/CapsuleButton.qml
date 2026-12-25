import QtQuick

// A pill-shaped dialog button with a centred label.
Rectangle {
    id: root

    required property var settings
    property alias text: label.text
    property alias textColor: label.color
    property alias fontSize: label.font.pixelSize
    property alias weight: label.font.weight
    property alias tapEnabled: tap.enabled

    signal tapped()

    radius: settings.capsuleRadius(width, height)

    Text {
        id: label
        textFormat: Text.PlainText
        anchors.centerIn: parent
        font.family: root.settings.fontFamily
    }

    TapHandler {
        id: tap
        onTapped: root.tapped()
    }
}
