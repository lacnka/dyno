.pragma library
.import "../theme/WeatherSky.js" as Sky

// What the Weather popup says about the forecast (R74): the pieces of the
// ribbon for the hours ahead, and one short sentence each for the hours and the
// days, for example "Rain easing around 18:00" and "Sunday is the warmest, 34°".
// Pure functions over the lists of WeatherModel.parseForecast.

var HOURS = 12

var WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

function finite(value) {
    return value !== null && value !== "" && value !== undefined && isFinite(Number(value))
}

// "27°", with a real minus sign.
function degrees(value) {
    if (!finite(value))
        return "–"
    var n = Math.round(Number(value))
    return (n < 0 ? "−" + -n : String(n)) + "°"
}

// "2026-12-24" -> "Thursday". Worked out from the date alone: a Date in the
// computer's own time zone can be a day off.
function weekday(isoDate) {
    var m = /^(\d{4})-(\d\d)-(\d\d)/.exec(String(isoDate))
    return m ? WEEKDAYS[new Date(Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3]))).getUTCDay()] : ""
}

// The hours from now on. The first one is now, so it carries what is measured
// now and not what was forecast for this hour.
function hours(current, hourly, count) {
    var list = (hourly || []).slice(0, count || HOURS)

    return list.map(function (hour, i) {
        var now = i === 0 && current && finite(current.weather_code)
        return {
            time: hour.time,
            temperature: now && finite(current.temperature_2m) ? current.temperature_2m : hour.temperature,
            precipitation: hour.precipitation,
            code: now ? Number(current.weather_code) : hour.code,
            isDay: now && finite(current.is_day) ? Number(current.is_day) === 1 : hour.isDay !== false
        }
    })
}

// Hours with the same sky become one piece of the ribbon.
function ribbon(list) {
    var pieces = []

    for (var i = 0; i < list.length; ++i) {
        var scene = Sky.scene(list[i].code, list[i].isDay)
        var last = pieces[pieces.length - 1]

        if (last && last.scene === scene)
            ++last.count
        else
            pieces.push({ scene: scene, start: i, count: 1, code: list[i].code, isDay: list[i].isDay })
    }
    return pieces
}

function wet(kind) {
    return kind === "rain" || kind === "storm" || kind === "snow"
}

// The first place from `from` on where `test` holds, or -1.
function first(list, from, test) {
    for (var i = from; i < list.length; ++i) {
        if (test(list[i]))
            return i
    }
    return -1
}

// Where what `test` describes is over: a break of one hour is no end.
function over(list, from, test) {
    for (var i = from; i < list.length; ++i) {
        if (!test(list[i]) && !(i + 1 < list.length && test(list[i + 1])))
            return i
    }
    return -1
}

// ---- the hours ----------------------------------------------------------------

function hourSentence(list) {
    if (list.length === 0)
        return ""

    // As the ribbon shows it: a night with a few clouds is a clear one.
    var kinds = list.map(function (hour) {
        var scene = Sky.scene(hour.code, hour.isDay)
        return scene === "night" ? "clear" : scene
    })
    var now = kinds[0]
    var ahead = "the next " + list.length + " hours"
    var at = function (i) { return list[i].time }
    var end

    if (now === "storm") {
        end = over(kinds, 1, function (k) { return k === "storm" })
        return end < 0 ? "Storms for " + ahead : "Storm easing around " + at(end)
    }
    if (now === "rain" || now === "snow") {
        // Rain that turns into a storm is no end of the rain.
        end = over(kinds, 1, wet)
        var name = now === "rain" ? "Rain" : "Snow"
        return end < 0 ? name + " for " + ahead : name + " easing around " + at(end)
    }

    var start = first(kinds, 1, wet)
    if (start > 0) {
        end = over(kinds, start, wet)
        var what = kinds[start]

        if (what === "storm")
            return "Storm around " + at(start)
        if (end > 0 && end - start <= 2)
            return (what === "rain" ? "Brief rain around " : "Brief snow around ") + at(start)
        return (what === "rain" ? "Rain starts around " : "Snow starts around ") + at(start)
    }

    if (now === "fog") {
        end = first(kinds, 1, function (k) { return k !== "fog" })
        return end < 0 ? "Fog for " + ahead : "Fog clears around " + at(end)
    }
    if (now === "clear") {
        end = first(kinds, 1, function (k) { return k !== "clear" })
        return end < 0 ? "Clear for " + ahead : "Clear until " + at(end)
    }

    start = first(list, 1, function (hour) { return Sky.kind(hour.code) === "clear" })
    return start > 0 ? "Clearing up around " + at(start) : "Dry for " + ahead
}

// ---- the days -----------------------------------------------------------------

// `freezing` is 0, or 32 on the Fahrenheit scale.
function daySentence(days, freezing) {
    var list = (days || []).filter(function (day) { return finite(day.maximum) })
    if (list.length < 2)
        return ""

    var rains = list.map(function (day) { return wet(Sky.kind(day.code)) })
    var name = function (i) { return i === 1 ? "tomorrow" : weekday(list[i].date) }
    var on = function (i) { return i === 1 ? "tomorrow" : "on " + weekday(list[i].date) }
    var maximum = function (i) { return Math.round(Number(list[i].maximum)) }
    var zero = finite(freezing) ? Number(freezing) : 0
    var i

    // Frost comes before rain and snow: it is what one dresses for.
    if (maximum(0) <= zero) {
        i = first(list, 1, function (day) { return Math.round(Number(day.maximum)) > zero })
        if (i > 0)
            return "Above freezing " + on(i)
    }

    if (rains[0]) {
        // Dry again: from that day to the last one shown.
        i = rains.lastIndexOf(true) + 1
        if (i < list.length)
            return "Dry again from " + name(i)
    } else {
        i = rains.indexOf(true)
        if (i > 0) {
            var what = Sky.kind(list[i].code) === "snow" ? "Snow " : "Rain "
            return what + (i + 1 < list.length && rains[i + 1] ? "from " + name(i) : on(i))
        }
    }

    // 3 degrees Celsius are 5 on the other scale.
    var step = maximum(1) - maximum(0)
    if (Math.abs(step) >= (zero === 32 ? 5 : 3))
        return (step > 0 ? "Warmer" : "Cooler") + " tomorrow, " + degrees(maximum(1))

    var top = 0
    for (i = 1; i < list.length; ++i) {
        if (maximum(i) > maximum(top))
            top = i
    }
    var low = Math.min.apply(null, list.map(function (day) { return Math.round(Number(day.maximum)) }))
    if (maximum(top) - low < 2)
        return "Around " + degrees(maximum(top)) + " every day"
    if (top === 0)
        return "Today is the warmest, " + degrees(maximum(0))
    return (top === 1 ? "Tomorrow" : weekday(list[top].date)) + " is the warmest, " + degrees(maximum(top))
}

// The days with the place of their bars, as parts of the height all days share:
// `from` the top of the scale to the day's high, `size` down to its low.
function bars(days) {
    var list = (days || []).filter(function (day) { return finite(day.maximum) && finite(day.minimum) })
    var high = list.reduce(function (most, day) { return Math.max(most, Number(day.maximum)) }, -Infinity)
    var low = list.reduce(function (least, day) { return Math.min(least, Number(day.minimum)) }, Infinity)
    var span = Math.max(1, high - low)

    return {
        high: list.length ? high : 0,
        low: list.length ? low : 0,
        rows: (days || []).map(function (day) {
            if (!finite(day.maximum) || !finite(day.minimum))
                return { day: day, from: 0, size: 0 }
            return {
                day: day,
                from: (high - Number(day.maximum)) / span,
                size: Math.max(0, Number(day.maximum) - Number(day.minimum)) / span
            }
        }),
        // A temperature's place on the same scale.
        place: function (value) { return (high - Number(value)) / span }
    }
}
