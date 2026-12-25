.pragma library

// How a row of tabs that is wider than its room breaks into lines (R70): as
// few lines as fit, all about the same length. Pure functions, unit-tested.

// The space beside the words of each tab: `most`, or less, down to `least`,
// where that saves a line. A font with wide letters needs it.
function padding(words, spacing, room, most, least) {
    function count(space) {
        return lines(words.map(function (w) { return w + space }), spacing, room).length
    }

    var fewest = count(least)

    for (var space = most; space > least; space--) {
        if (count(space) <= fewest)
            return space
    }

    return least
}

// The lines that fit `room`, as counts of tabs.
function lines(widths, spacing, room) {
    var counts = []
    var used = 0

    widths.forEach(function (w) {
        if (counts.length > 0 && used + spacing + w <= room + 0.5) {
            counts[counts.length - 1]++
            used += spacing + w
        } else {
            counts.push(1)
            used = w
        }
    })

    return counts
}

// The narrowest width that needs no more lines than `room` does.
function balanced(widths, spacing, room) {
    if (widths.length === 0)
        return 0

    var wanted = lines(widths, spacing, room).length
    var low = Math.max.apply(null, widths)
    var high = Math.max(low, widths.reduce(function (sum, w) { return sum + w }, 0) + spacing * (widths.length - 1))

    // Whole pixels are enough, and a tab bar is a few hundred wide.
    for (var width = Math.ceil(low); width < Math.min(high, room); width++) {
        if (lines(widths, spacing, width).length <= wanted)
            return width
    }

    return Math.min(high, Math.max(low, room))
}
