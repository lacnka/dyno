import QtQuick
import "../../layout"
import "../../data/WeatherStory.js" as Story
import "../../theme/Oklch.js" as Oklch
import "../../theme/WeatherSky.js" as Sky

// The next days side by side (R74): name, weather, and a bar from the day's high
// down to its low. All bars share one scale and one run of temperature colours, so
// a warmer day stands higher and is more orange. A dot on today's bar is now.
Item {
    id: root

    required property var settings

    // WeatherSky.look() of the popup.
    required property var look
    required property color secondaryText

    // WeatherModel's days, the first one today, and the temperature now.
    property var days: []
    property var now: undefined

    // A reading in Celsius, whichever unit the forecast is in.
    required property var celsius

    readonly property var bars: Story.bars(root.days)
    readonly property real barsHeight: 45
    readonly property real dayWidth: root.days.length > 0 ? root.width / root.days.length : 0

    readonly property string warm: Sky.heat(root.celsius(root.bars.high))
    readonly property string cool: Sky.heat(root.celsius(root.bars.low))

    implicitHeight: 111

    // Whole names where every one of them fits, otherwise short ones.
    readonly property bool wholeNames:
        root.days.every(day => names.advanceWidth(Story.weekday(day.date)) <= root.dayWidth - 4)

    FontMetrics {
        id: names

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Repeater {
        model: root.bars.rows

        delegate: Item {
            id: column

            required property var modelData
            required property int index

            readonly property var day: modelData.day
            readonly property real from: modelData.from
            readonly property real size: modelData.size

            x: index * root.dayWidth
            width: root.dayWidth
            height: root.height

            Text {
                width: parent.width - 4
                height: 14
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.PlainText
                elide: Text.ElideRight

                text: column.index === 0 ? "Today"
                    : root.wholeNames ? Story.weekday(column.day.date) : column.day.day

                color: root.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: 11
            }

            AdaptiveIcon {
                y: 16
                width: 18
                height: 18

                settings: root.settings
                tintColor: root.look.text
                source: root.settings.weatherIconForCode(column.day.code, true)
            }

            Text {
                y: 36 + column.from * root.barsHeight
                height: 15
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.PlainText

                text: Story.degrees(column.day.maximum)

                color: root.look.text
                font.family: root.settings.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }

            Rectangle {
                id: bar

                y: 51 + column.from * root.barsHeight
                width: 7
                height: Math.max(width, column.size * root.barsHeight)
                radius: width / 2

                gradient: Gradient {
                    GradientStop { position: 0; color: Oklch.mix(root.warm, root.cool, column.from) }
                    GradientStop { position: 0.5; color: Oklch.mix(root.warm, root.cool, column.from + column.size / 2) }
                    GradientStop { position: 1; color: Oklch.mix(root.warm, root.cool, column.from + column.size) }
                }

                // Now, also when it is warmer or colder than the day was to be.
                Rectangle {
                    visible: column.index === 0 && Story.finite(root.now)

                    x: (parent.width - width) / 2
                    y: Math.max(3.5, Math.min(parent.height - 3.5,
                                              (root.bars.place(root.now) - column.from) * root.barsHeight)) - height / 2
                    width: 11
                    height: width
                    radius: width / 2

                    color: root.look.text
                    border.width: 2
                    border.color: root.look.surface
                }
            }

            Text {
                y: bar.y + bar.height
                height: 15
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.PlainText

                text: Story.degrees(column.day.minimum)

                color: root.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: 11
                font.features: { "tnum": 1 }
            }
        }
    }
}
