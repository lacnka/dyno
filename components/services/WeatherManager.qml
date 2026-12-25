import QtQuick
import "../data/WeatherModel.js" as WeatherModel

// Fetches and caches the weather forecast (Open-Meteo, no API key).
// All network access and response parsing for the Weather popup lives here;
// the popup only reads the properties below and calls refresh().
QtObject {
    id: root

    required property var settings

    property string status: "idle"   // idle, loading, ready, error
    property string errorMessage: ""
    property string locationLabel: root.settings.weatherLocationName

    property var currentWeather: ({})
    property var hourlyForecast: []
    property var dailyForecast: []

    property double lastUpdatedAt: 0

    // Endpoint overrides; empty means the public Open-Meteo API (tests only).
    property string geocodingEndpoint: ""
    property string forecastEndpoint: ""

    property real latitude: 0
    property real longitude: 0

    // Everything that changes what would be requested. When it changes the
    // cached forecast no longer answers the question being asked.
    readonly property string requestKey: [
        root.settings.weatherLocationName,
        root.settings.weatherCountryCode,
        root.settings.weatherTemperatureUnit,
        root.settings.weatherWindSpeedUnit,
        root.settings.weatherForecastDays,
        root.settings.weatherHourlyItems,
        root.settings.clockHour12
    ].join("|")

    property string cachedKey: ""

    // A forecast for the place and units now asked for, kept through a refresh and a failed one, so the popup
    // keeps showing it instead of a loading or error screen (R67).
    readonly property bool hasForecast:
        root.cachedKey !== ""
        && root.cachedKey === root.requestKey
        && root.lastUpdatedAt > 0

    // Incremented whenever the request settings change or a new refresh
    // starts, so late responses of an older request are ignored.
    property int generation: 0
    property var activeRequest: null

    onRequestKeyChanged: {
        root.abortActiveRequest()
        root.generation++

        if (root.status !== "idle") {
            root.status = "idle"
            root.errorMessage = ""
        }
    }

    function abortActiveRequest() {
        if (!root.activeRequest)
            return

        const request = root.activeRequest
        root.activeRequest = null

        // Clear the handler first: abort() fires one last state change.
        request.onreadystatechange = null
        request.abort()
    }

    function formatDay(isoDate) {
        return Qt.locale(root.settings.calendarLocaleName)
            .toString(new Date(isoDate + "T12:00:00"), "ddd")
    }

    function refresh(forceRefresh) {
        if (root.status === "loading")
            return

        const cacheDuration = root.settings.weatherCacheMinutes * 60 * 1000

        const cacheValid =
            root.status === "ready"
            && root.cachedKey === root.requestKey
            && root.lastUpdatedAt > 0
            && Date.now() - root.lastUpdatedAt < cacheDuration

        if (!forceRefresh && cacheValid)
            return

        if (
            !forceRefresh
            && root.status === "ready"
            && root.cachedKey === root.requestKey
            && !root.settings.weatherAutoRefresh
        ) {
            return
        }

        const url = WeatherModel.geocodingUrl(
            root.settings.weatherLocationName,
            root.settings.weatherCountryCode,
            root.geocodingEndpoint
        )

        if (url === "") {
            root.fail("Set a location in Settings > Weather.")
            return
        }

        root.status = "loading"
        root.errorMessage = ""
        root.generation++

        const generation = root.generation

        root.request(url, generation, "Unable to find the location.", data => {
            const place = WeatherModel.parseGeocoding(data)

            if (!place) {
                root.fail("Location not found.")
                return
            }

            root.latitude = place.latitude
            root.longitude = place.longitude
            root.locationLabel = place.label

            root.requestForecast(generation)
        })
    }

    function requestForecast(generation) {
        const url = WeatherModel.forecastUrl(
            root.latitude,
            root.longitude,
            root.settings.weatherTemperatureUnit,
            root.settings.weatherWindSpeedUnit,
            root.settings.weatherForecastDays,
            root.forecastEndpoint
        )

        root.request(url, generation, "Unable to load weather forecast.", data => {
            const forecast = WeatherModel.parseForecast(
                data,
                root.settings.weatherHourlyItems,
                root.settings.weatherForecastDays,
                root.formatDay,
                root.settings.clockHour12 === true
            )

            if (!forecast) {
                root.fail("Weather data is incomplete.")
                return
            }

            root.currentWeather = forecast.current
            root.hourlyForecast = forecast.hourly
            root.dailyForecast = forecast.daily

            root.cachedKey = root.requestKey
            root.lastUpdatedAt = Date.now()
            root.status = "ready"
        })
    }

    // GET `url`, parse JSON, hand it to `onData`. Ignores the response when a
    // newer request or a settings change has superseded it.
    function request(url, generation, httpErrorText, onData) {
        const request = new XMLHttpRequest()

        root.activeRequest = request

        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE)
                return

            if (generation !== root.generation)
                return

            root.activeRequest = null
            requestTimeout.stop()

            if (request.status < 200 || request.status >= 300) {
                root.fail(request.status === 0 ? "Network connection failed." : httpErrorText)
                return
            }

            let data

            try {
                data = JSON.parse(request.responseText)
            } catch (error) {
                root.fail("Invalid weather response.")
                console.warn("[Weather] Parse error:", error)
                return
            }

            onData(data)
        }

        request.open("GET", url, true)
        request.send()
        requestTimeout.restart()
    }

    // A request that never answers (a stalled connection) gives up instead
    // of showing "loading" forever (R53).
    property int requestTimeoutMs: 20000

    property Timer requestTimeout: Timer {
        interval: root.requestTimeoutMs
        repeat: false

        onTriggered: {
            if (!root.activeRequest)
                return
            root.abortActiveRequest()
            root.generation++
            root.fail("The weather service did not answer in time.")
        }
    }

    function fail(message) {
        root.errorMessage = message
        root.status = "error"

        console.warn("[Weather]", message)
    }
}
