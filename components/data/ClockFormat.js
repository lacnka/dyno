.pragma library

// The format string of every clock (idle Island, pill module, calendar) is
// built here from one preference, so they always agree. Pure and unit-tested.
//
//   "." -> "HH.mm"  (12.15)
//   ":" -> "HH:mm"  (12:15)

var SEPARATORS = [".", ":"]
var DEFAULT_SEPARATOR = "."

// Anything that is not an allowed separator falls back to the default.
function normalizeSeparator(value) {
    return SEPARATORS.indexOf(value) >= 0 ? value : DEFAULT_SEPARATOR
}

// Qt date format of the clock: 24-hour ("HH.mm") or 12-hour ("h.mm AP"),
// with seconds when asked. Old callers pass only the separator.
function timeFormat(separator, hour12, seconds) {
    var sep = normalizeSeparator(separator)
    var hours = hour12 === true ? "h" : "HH"
    var text = hours + sep + "mm" + (seconds === true ? sep + "ss" : "")
    return hour12 === true ? text + " AP" : text
}

// What the clock reads at 14:15 (or 2:15 PM), for the Settings labels.
function example(separator, hour12, seconds) {
    var sep = normalizeSeparator(separator)
    var tail = seconds === true ? sep + "30" : ""

    if (hour12 === true)
        return "2" + sep + "15" + tail + " PM"

    // The old two-argument form keeps its 12.15 example.
    return (hour12 === false ? "14" : "12") + sep + "15" + tail
}

// How the date on the Island is written. The format is Qt's; the example is
// what it reads on Sunday 20 December 2026 (the Island writes it in capitals).
var DATE_STYLES = [
    { value: "short", format: "ddd, dd MMM", example: "Sun, 20 Dec" },
    { value: "weekday-day", format: "ddd dd", example: "Sun 20" },
    { value: "day-month", format: "dd MMM", example: "20 Dec" },
    { value: "month-day", format: "MMM dd", example: "Dec 20" },
    { value: "weekday", format: "dddd", example: "Sunday" },
    { value: "long", format: "dddd, d MMMM", example: "Sunday, 20 December" },
    { value: "numeric-dmy", format: "dd/MM/yyyy", example: "20/12/2026" },
    { value: "numeric-mdy", format: "MM/dd/yyyy", example: "12/20/2026" },
    { value: "iso", format: "yyyy-MM-dd", example: "2026-12-20" }
]

function dateStyle(value) {
    for (var i = 0; i < DATE_STYLES.length; ++i) {
        if (DATE_STYLES[i].value === value)
            return DATE_STYLES[i]
    }
    return DATE_STYLES[0]
}

function dateFormat(value) {
    return dateStyle(value).format
}

function dateOptions() {
    return DATE_STYLES.map(function (s) { return { value: s.value, label: s.example } })
}

// The first day of the week in the calendar. Qt's calendar takes it from a
// locale, so each choice names an English locale that starts on that day.
var FIRST_DAYS = [
    { value: "monday", label: "Monday", locale: "en_GB" },
    { value: "sunday", label: "Sunday", locale: "en_US" }
]

function calendarLocale(firstDay) {
    for (var i = 0; i < FIRST_DAYS.length; ++i) {
        if (FIRST_DAYS[i].value === firstDay)
            return FIRST_DAYS[i].locale
    }
    return FIRST_DAYS[0].locale
}
