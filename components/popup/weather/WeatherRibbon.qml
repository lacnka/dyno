import QtQuick
import "../../layout"
import "../../data/WeatherStory.js" as Story
import "../../theme/WeatherSky.js" as Sky

// The next hours as a ribbon of small skies, with the temperature of every other
// hour below (R74). A click on an hour shows it at the top of the popup.
Item {
    id: root

    required property var settings

    // WeatherSky.look() of the popup.
    required property var look
    required property color secondaryText

    // Story.hours().
    property var hours: []

    property int chosen: 0
    signal picked(int index)

    readonly property var pieces: Story.ribbon(root.hours)
    readonly property real hourWidth: root.hours.length > 0 ? root.width / root.hours.length : 0

    implicitHeight: 65

    Row {
        id: ribbon

        width: parent.width
        height: 28

        Repeater {
            model: root.pieces

            delegate: Item {
                id: piece

                required property var modelData
                required property int index

                readonly property var paint: Sky.piece(modelData.scene)
                readonly property bool lastOne: index === root.pieces.length - 1

                width: modelData.count * root.hourWidth
                height: ribbon.height

                Rectangle {
                    anchors.fill: parent
                    // The gap between two pieces shows the popup behind it.
                    anchors.leftMargin: piece.index > 0 ? 1.5 : 0

                    topLeftRadius: piece.index === 0 ? 10 : 0
                    bottomLeftRadius: topLeftRadius
                    topRightRadius: piece.lastOne ? 10 : 0
                    bottomRightRadius: topRightRadius

                    gradient: Gradient {
                        GradientStop { position: 0; color: piece.paint.top }
                        GradientStop { position: 1; color: piece.paint.bottom }
                    }

                    AdaptiveIcon {
                        anchors.centerIn: parent
                        width: 15
                        height: 15

                        settings: root.settings
                        tintColor: piece.paint.ink
                        source: root.settings.weatherIconForCode(piece.modelData.code, piece.modelData.isDay)
                    }
                }
            }
        }
    }

    Repeater {
        model: root.hours

        delegate: Rectangle {
            id: hour

            required property var modelData
            required property int index

            objectName: "weatherHour"

            x: index * root.hourWidth
            width: root.hourWidth
            height: ribbon.height
            radius: 6

            color: Qt.rgba(1, 1, 1, pointer.hovered ? 0.14 : 0)

            Accessible.role: Accessible.Button
            Accessible.name: modelData.time + ", " + root.settings.weatherDescription(modelData.code)
                + ", " + Story.degrees(modelData.temperature)
            Accessible.onPressAction: root.picked(hour.index)

            HoverHandler {
                id: pointer
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: root.picked(hour.index)
            }
        }
    }

    // The hour shown at the top.
    Rectangle {
        x: root.chosen * root.hourWidth + (Math.min(26, root.hourWidth) - width) / 2
        y: 31
        width: 12
        height: 2
        radius: 1

        visible: root.hours.length > 0
        color: root.look.text

        Behavior on x {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
    }

    Repeater {
        model: root.hours

        delegate: Column {
            required property var modelData
            required property int index

            x: index * root.hourWidth
            y: 37
            width: 2 * root.hourWidth
            visible: index % 2 === 0

            Text {
                width: parent.width
                height: 14
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.PlainText

                text: Story.degrees(parent.modelData.temperature)

                color: root.look.text
                font.family: root.settings.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }

            Text {
                width: parent.width
                height: 14
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.PlainText
                elide: Text.ElideRight

                text: parent.modelData.time

                color: root.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: 11
                font.features: { "tnum": 1 }
            }
        }
    }
}
