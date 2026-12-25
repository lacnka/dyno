.pragma library

// Arrow-key selection in the Spotlight result list. There is no selection
// until an arrow key is pressed for the first time: until then Enter opens the
// first result, as before. The first press of either arrow creates the
// selection on the first result; after that the arrows move it.
// `index` is -1 while there is no selection.

var NONE = -1

function count(value) {
    var n = Number(value)

    return isFinite(n) && n > 0 ? Math.floor(n) : 0
}

// New index after an arrow key. `key` is "down" or "up".
function move(index, key, length) {
    var total = count(length)

    if (total === 0)
        return NONE

    // First arrow press: the selection starts on the first result.
    if (!(index >= 0))
        return 0

    var next = key === "up" ? index - 1 : index + 1

    return Math.max(0, Math.min(total - 1, next))
}

// A selection that no longer fits the list (results changed) is dropped.
function clamp(index, length) {
    return index >= 0 && index < count(length) ? index : NONE
}

// Which result Enter opens: the selected one, else the first, else none.
function target(index, length) {
    var total = count(length)

    if (total === 0)
        return NONE

    return index >= 0 && index < total ? index : 0
}
