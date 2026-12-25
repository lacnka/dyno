.pragma library

// Pure helpers for the Open-Meteo weather API: building request URLs and
// turning responses into the shapes the Weather popup renders. No I/O and no
// Qt types, so everything here is unit-tested with Node (tests/unit).

var GEOCODING_URL = "https://geocoding-api.open-meteo.com/v1/search"
var FORECAST_URL = "https://api.open-meteo.com/v1/forecast"

var TEMPERATURE_UNITS = ["celsius", "fahrenheit"]
var WIND_SPEED_UNITS = ["kmh", "ms", "mph", "kn"]

function clampInt(value, minimum, maximum, fallback) {
    var number = Math.round(Number(value))

    if (!isFinite(number))
        return fallback

    return Math.max(minimum, Math.min(maximum, number))
}

// "Jakarta, Indonesia" -> "Jakarta". Only the first part is searched.
function searchName(locationName) {
    return String(locationName || "").split(",")[0].trim()
}

// `base` overrides the endpoint (used by the service test against a local server).
function geocodingUrl(locationName, countryCode, base) {
    var name = searchName(locationName)

    if (name.length === 0)
        return ""

    var url = (base || GEOCODING_URL)
        + "?name=" + encodeURIComponent(name)
        + "&count=5"
        + "&language=en"
        + "&format=json"

    var country = String(countryCode || "").trim()

    // An empty country code searches worldwide.
    if (country.length > 0)
        url += "&countryCode=" + encodeURIComponent(country)

    return url
}

function forecastUrl(latitude, longitude, temperatureUnit, windSpeedUnit, forecastDays, base) {
    var temperature = TEMPERATURE_UNITS.indexOf(temperatureUnit) >= 0
        ? temperatureUnit : "celsius"

    var wind = WIND_SPEED_UNITS.indexOf(windSpeedUnit) >= 0
        ? windSpeedUnit : "kmh"

    return (base || FORECAST_URL)
        + "?latitude=" + Number(latitude)
        + "&longitude=" + Number(longitude)
        + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,"
        + "weather_code,wind_speed_10m,is_day"
        + "&hourly=temperature_2m,precipitation_probability,weather_code"
        + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset"
        + "&temperature_unit=" + temperature
        + "&wind_speed_unit=" + wind
        + "&timezone=auto"
        + "&forecast_days=" + clampInt(forecastDays, 1, 7, 5)
}

// Returns { latitude, longitude, label } or null when nothing was found.
function parseGeocoding(data) {
    var results = data && data.results ? data.results : []

    if (results.length === 0)
        return null

    var place = results[0]
    var latitude = Number(place.latitude)
    var longitude = Number(place.longitude)

    if (!isFinite(latitude) || !isFinite(longitude))
        return null

    var region = place.admin1 || place.country || ""

    return {
        latitude: latitude,
        longitude: longitude,
        label: region ? place.name + ", " + region : String(place.name)
    }
}

// "2026-12-18T14:00" -> "14:00"
// "14:00" on the 24-hour clock, "2 PM" on the 12-hour one (R67: the hourly row ignored the clock setting).
function formatHour(value, hour12) {
    var parts = String(value).split("T")
    var hhmm = parts.length > 1 ? parts[1].slice(0, 5) : ""

    if (hour12 !== true || !/^\d\d:\d\d$/.test(hhmm))
        return hhmm

    var h = Number(hhmm.slice(0, 2))
    var m = hhmm.slice(3, 5)
    var label = String(h % 12 === 0 ? 12 : h % 12) + (m === "00" ? "" : ":" + m)
    return label + (h < 12 ? " AM" : " PM")
}

// Daylight at an hour, from the daily sunrise/sunset tables (ISO strings
// compare correctly as text). Unknown dates count as daytime.
function isDayAt(hourTime, daily) {
    var index = daily.time.indexOf(String(hourTime).slice(0, 10))

    if (index < 0)
        return true

    return hourTime >= daily.sunrise[index] && hourTime < daily.sunset[index]
}

// Returns { current, hourly, daily } or null when the response is incomplete.
// `formatDay(isoDate)` supplies the localised weekday label; `hour12` picks the 12-hour clock for the hourly row.
function parseForecast(data, hourlyItems, forecastDays, formatDay, hour12) {
    if (!data || !data.current || !data.hourly || !data.daily)
        return null

    var hourly = data.hourly
    var daily = data.daily

    if (!hourly.time || !daily.time)
        return null

    var currentHour = String(data.current.time).slice(0, 13)

    var start = 0
    for (var i = 0; i < hourly.time.length; ++i) {
        if (String(hourly.time[i]).slice(0, 13) >= currentHour) {
            start = i
            break
        }
    }

    var hourCount = Math.max(0, Math.min(clampInt(hourlyItems, 0, 48, 6), hourly.time.length - start))

    var hours = []
    for (var h = start; h < start + hourCount; ++h) {
        var time = String(hourly.time[h])

        hours.push({
            time: formatHour(time, hour12),
            temperature: hourly.temperature_2m[h],
            precipitation: hourly.precipitation_probability[h],
            code: hourly.weather_code[h],
            isDay: isDayAt(time, daily)
        })
    }

    var dayCount = Math.min(clampInt(forecastDays, 1, 7, 5), daily.time.length)

    var days = []
    for (var d = 0; d < dayCount; ++d) {
        days.push({
            day: formatDay ? formatDay(daily.time[d]) : String(daily.time[d]),
            date: daily.time[d],
            code: daily.weather_code[d],
            maximum: daily.temperature_2m_max[d],
            minimum: daily.temperature_2m_min[d]
        })
    }

    return { current: data.current, hourly: hours, daily: days }
}
