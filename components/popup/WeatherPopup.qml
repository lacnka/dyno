import QtQuick
import QtQml
import "../layout"
import "../animations/containers"
import "../theme"
import "weather"
import "../data/WeatherStory.js" as Story

// The Weather popup (R74): the sky from edge to edge with the weather now, the
// next twelve hours as a ribbon, and the next days as bars, each under one short
// sentence. Its colours follow the weather instead of the accent. It only shows:
// fetching, reading and keeping the forecast is WeatherManager's.
Item {
    id: root

    required property var settings
    required property var manager

    property real sharedSurfaceParentRadius: settings.weatherPopupRadius
    property real sharedSurfaceSideInset: 0

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(sharedSurfaceParentRadius, sharedSurfaceSideInset, width, height)

    // The popup is open.
    property bool active: false

    implicitWidth: settings.weatherPopupWidth
    implicitHeight: settings.weatherPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // WHAT IS SHOWN
    // =================================

    // The forecast on hand stays up while it is refreshed, and when a refresh fails (R67).
    readonly property bool ready: manager.status === "ready" || manager.hasForecast === true
    readonly property bool failed: !ready && manager.status === "error"

    readonly property var current: manager.currentWeather || ({})
    readonly property var hours: Story.hours(current, manager.hourlyForecast)
    readonly property var days: manager.dailyForecast

    // The hour the person picked in the ribbon; the first one is now.
    property int chosen: 0
    readonly property var hour: chosen < hours.length ? hours[chosen] : null

    onHoursChanged: chosen = 0

    function choose(index) {
        const before = sky.look.scene

        root.chosen = index
        if (sky.look.scene !== before)
            sky.play()
    }

    // =================================
    // WORDS
    // =================================

    readonly property string windUnit: ({ ms: "m/s", mph: "mph", kn: "kn" })[settings.weatherWindSpeedUnit] || "km/h"
    readonly property bool fahrenheit: settings.weatherTemperatureUnit === "fahrenheit"

    // A reading in Celsius, whichever unit the forecast is in.
    function celsius(value) {
        return root.fahrenheit ? (Number(value) - 32) * 5 / 9 : Number(value)
    }

    readonly property string details: {
        if (!root.hour)
            return ""

        const parts = []

        if (root.chosen > 0) {
            parts.push(root.hour.time)
            if (Story.finite(root.hour.precipitation))
                parts.push(Math.round(root.hour.precipitation) + "% chance of " + (sky.look.scene === "snow" ? "snow" : "rain"))
            return parts.join(" · ")
        }

        if (Story.finite(root.current.apparent_temperature))
            parts.push("Feels " + Story.degrees(root.current.apparent_temperature))
        if (Story.finite(root.current.relative_humidity_2m))
            parts.push(Math.round(root.current.relative_humidity_2m) + "%")
        if (Story.finite(root.current.wind_speed_10m))
            parts.push(Math.round(root.current.wind_speed_10m) + " " + root.windUnit)
        return parts.join(" · ")
    }

    // =================================
    // FETCH WHEN OPENED
    // =================================

    function refreshWeather(forceRefresh) {
        manager.refresh(forceRefresh)
    }

    // A changed location or unit invalidates the cached forecast.
    Connections {
        target: root.manager

        function onRequestKeyChanged() {
            if (root.active)
                root.refreshWeather(false)
        }
    }

    onActiveChanged: {
        if (active) {
            chosen = 0
            refreshWeather(false)
            sky.play()
        } else {
            sky.rest()
        }
    }

    // The forecast arrived while the popup was open: its sky comes in now.
    onReadyChanged: {
        if (active && ready)
            sky.play()
    }

    Component.onCompleted: {
        if (active)
            refreshWeather(false)
    }

    // =================================
    // SURFACE AND SKY
    // =================================

    readonly property var look: sky.look
    readonly property color secondaryText: settings.highContrast ? look.text : look.secondaryText

    SmoothRectangle {
        id: surface

        anchors.fill: parent

        radius: root.sharedSurfaceRadius
        smoothness: root.settings.cornerSmoothness
        color: root.look.surface
    }

    WeatherSky {
        id: sky

        width: parent.width

        // Clouds until there is a forecast.
        code: root.ready && root.hour ? Number(root.hour.code) : 3
        isDay: root.ready && root.hour ? root.hour.isDay : true
        dark: root.settings.isDarkAppearance

        reach: Math.max(0, surface.corners.upper)
        power: surface.power

        motionEnabled: root.settings.motion.global.motionEnabled
    }

    // The outline lies on the sky.
    SmoothRectangle {
        anchors.fill: parent

        visible: root.settings.surfaceOutlineEnabled
        radius: root.sharedSurfaceRadius
        smoothness: root.settings.cornerSmoothness
        color: "transparent"

        border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0
        border.color: root.settings.popupColors.common.outline
    }

    // =================================
    // CONTENT
    // =================================

    component Line: Text {
        textFormat: Text.PlainText
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        width: parent.width

        color: root.look.text
        font.family: root.settings.fontFamily
    }

    // Stands in for a part of the forecast that is on its way.
    component Blank: Rectangle {
        radius: Math.min(width, height) / 2
        color: root.look.rail
    }

    MotionReveal {
        id: reveal

        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "popup"

        Item {
            id: page

            readonly property real margin: 24

            x: margin
            width: parent.width - 2 * margin
            height: parent.height

            Line {
                objectName: "weatherPlace"
                y: 18
                height: 22

                text: root.manager.locationLabel

                color: root.look.ink
                font.pixelSize: 13
                font.weight: Font.Medium
            }

            // NOW, OR THE HOUR THAT WAS PICKED

            Line {
                objectName: "weatherTemperature"
                x: -3
                y: 42
                height: 67

                visible: root.ready
                text: root.hour ? Story.degrees(root.hour.temperature) : ""

                color: root.look.ink
                font.pixelSize: 68
                font.weight: Font.ExtraLight
                font.letterSpacing: -3
                font.features: { "tnum": 1 }
            }

            Blank {
                y: 50
                width: 84
                height: 52
                radius: 14

                visible: !root.ready && !root.failed
                color: Qt.rgba(1, 1, 1, 0.16)
            }

            Line {
                y: 110
                height: 18

                visible: !root.failed
                text: !root.ready ? "Loading the forecast"
                    : root.hour ? root.settings.weatherDescription(Number(root.hour.code)) : ""

                color: root.look.ink
                font.pixelSize: 14
                font.weight: Font.Medium
            }

            Line {
                objectName: "weatherDetails"
                y: 129
                height: 14

                visible: root.ready
                text: root.details

                color: root.look.soft
                font.pixelSize: 11
                font.features: { "tnum": 1 }
            }

            // THE NEXT HOURS

            Line {
                objectName: "weatherHoursSentence"
                y: 186
                height: 16

                visible: root.ready
                text: Story.hourSentence(root.hours)

                font.pixelSize: 13
                font.weight: Font.Medium
            }

            WeatherRibbon {
                y: 210
                width: parent.width

                visible: root.ready
                settings: root.settings
                look: root.look
                secondaryText: root.secondaryText
                hours: root.hours
                chosen: root.chosen
                onPicked: index => root.choose(index)
            }

            // THE NEXT DAYS

            Line {
                objectName: "weatherDaysSentence"
                y: 284
                height: 16

                visible: root.ready
                text: Story.daySentence(root.days, root.fahrenheit ? 32 : 0)

                font.pixelSize: 13
                font.weight: Font.Medium
            }

            WeatherDays {
                y: 305
                width: parent.width

                visible: root.ready
                settings: root.settings
                look: root.look
                secondaryText: root.secondaryText
                days: root.days
                now: root.current.temperature_2m
                celsius: root.celsius
            }

            // LOADING

            Item {
                y: 186
                width: parent.width
                visible: !root.ready && !root.failed

                Blank { y: 2; width: 150; height: 12 }
                Blank { y: 24; width: parent.width; height: 28; radius: 10 }
                Blank { y: 100; width: 130; height: 12 }

                Repeater {
                    model: 5

                    delegate: Item {
                        required property int index

                        x: index * parent.width / 5
                        y: 124

                        Blank { width: 36; height: 10 }
                        Blank { y: 26; width: 7; height: 60 }
                    }
                }
            }

            // NO FORECAST

            Column {
                y: 186
                width: parent.width
                visible: root.failed

                Line {
                    height: 27
                    text: "Weather unavailable"

                    font.pixelSize: 22
                    font.weight: Font.Light
                    font.letterSpacing: -0.5
                }

                Item { width: 1; height: 7 }

                Text {
                    objectName: "weatherProblem"
                    width: parent.width
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    lineHeightMode: Text.FixedHeight
                    lineHeight: 18

                    text: root.manager.errorMessage + (root.manager.errorMessage.indexOf("Settings") >= 0 ? ""
                        : "\nCheck that you are online, or set your location in Settings.")

                    color: root.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: 12
                }

                Item { width: 1; height: 16 }

                Rectangle {
                    objectName: "weatherRetry"
                    width: retryLabel.implicitWidth + 36
                    height: 34
                    radius: height / 2

                    color: root.look.text
                    opacity: retryPointer.hovered ? 0.9 : 1
                    scale: retryTap.pressed ? 0.96 : 1

                    Accessible.role: Accessible.Button
                    Accessible.name: retryLabel.text
                    Accessible.onPressAction: root.refreshWeather(true)

                    Behavior on scale {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    Text {
                        id: retryLabel

                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: "Try again"

                        color: root.look.surface
                        font.family: root.settings.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }

                    HoverHandler {
                        id: retryPointer
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        id: retryTap
                        onTapped: root.refreshWeather(true)
                    }
                }
            }

            // FOOTER

            Line {
                objectName: "weatherFooter"
                y: 416
                width: parent.width - 34
                height: 22

                // A refresh that failed leaves the older forecast on screen.
                text: root.ready && root.manager.status === "error"
                    ? "Not updated. " + root.manager.errorMessage : root.settings.weatherAttribution

                color: root.secondaryText
                font.pixelSize: 11
            }

            Rectangle {
                objectName: "weatherRefresh"
                x: parent.width - 20
                y: 414
                width: 26
                height: 26
                radius: width / 2

                visible: root.ready
                color: refreshPointer.hovered ? root.look.rail : "transparent"

                Accessible.role: Accessible.Button
                Accessible.name: "Refresh the weather"
                Accessible.onPressAction: root.refresh()

                AdaptiveIcon {
                    anchors.centerIn: parent
                    width: 15
                    height: 15

                    settings: root.settings
                    tintColor: root.look.text
                    source: root.settings.inputIconSource("refresh")

                    // Waiting for the answer.
                    opacity: root.manager.status === "loading" ? 0.5 : 1
                }

                HoverHandler {
                    id: refreshPointer
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.refresh()
                }
            }
        }
    }

    // The refresh button: ask again, and let the sky come in again.
    function refresh() {
        root.chosen = 0
        root.refreshWeather(true)
        sky.play()
    }
}
