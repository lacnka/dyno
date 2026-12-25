.pragma library

// Settings > Keyboard > Test & practice (R53): a typing speed test with
// common English words, and a key tester. Pure and unit-tested; the page
// only shows what these functions return.

// ---------------------------------------------------------------------------
// Typing speed test

var WORDS = [
    "the", "be", "to", "of", "and", "a", "in", "that", "have", "it", "for", "not", "on", "with", "he",
    "as", "you", "do", "at", "this", "but", "his", "by", "from", "they", "we", "say", "her", "she", "or",
    "an", "will", "my", "one", "all", "would", "there", "their", "what", "so", "up", "out", "if", "about",
    "who", "get", "which", "go", "me", "when", "make", "can", "like", "time", "no", "just", "him", "know",
    "take", "people", "into", "year", "your", "good", "some", "could", "them", "see", "other", "than",
    "then", "now", "look", "only", "come", "its", "over", "think", "also", "back", "after", "use", "two",
    "how", "our", "work", "first", "well", "way", "even", "new", "want", "because", "any", "these", "give",
    "day", "most", "us", "is", "was", "are", "been", "has", "had", "were", "said", "did", "very", "where",
    "here", "thing", "help", "home", "small", "large", "place", "world", "still", "keep", "hand", "light",
    "open", "close", "water", "word", "number", "music", "night", "change", "point", "start", "might",
    "story", "learn", "school", "tree", "city", "river", "always", "between", "together", "under", "never",
    "window", "screen", "island", "simple", "quiet", "bright", "letter", "travel", "garden", "friend"
]

var DURATIONS = [30, 60]
var MAX_RESULTS = 20

// A small, repeatable random number generator (so a test can be checked).
function nextSeed(seed) {
    return (Math.imul(seed >>> 0, 1664525) + 1013904223) >>> 0
}

// `count` words picked from WORDS with `seed`; never the same word twice in a row.
function words(seed, count) {
    var out = []
    var s = (Number(seed) >>> 0) || 1
    var n = Math.max(0, Math.min(400, Math.floor(Number(count) || 0)))

    while (out.length < n) {
        s = nextSeed(s)
        var w = WORDS[s % WORDS.length]
        if (out.length > 0 && out[out.length - 1] === w)
            continue
        out.push(w)
    }

    return out
}

// The result of a test: the words shown, what was typed, and the seconds
// it took. A word counts when it was typed exactly. WPM uses the usual
// 5 characters per word, counting only correct words and their spaces.
function score(target, typed, seconds) {
    var want = Array.isArray(target) ? target : []
    var got = String(typed || "").trim().split(/\s+/).filter(function (w) { return w !== "" })
    var secs = Math.max(1, Number(seconds) || 0)

    var correctWords = 0
    var correctChars = 0
    var typedChars = 0
    var rightChars = 0

    for (var i = 0; i < got.length; i++) {
        var w = want[i] || ""
        typedChars += got[i].length
        for (var c = 0; c < got[i].length; c++)
            if (got[i][c] === w[c])
                rightChars++
        if (got[i] === w) {
            correctWords++
            correctChars += w.length + 1
        }
    }

    return {
        wpm: Math.round(correctChars / 5 / (secs / 60)),
        accuracy: typedChars === 0 ? 0 : Math.round(rightChars / typedChars * 100),
        words: correctWords,
        typedWords: got.length,
        seconds: Math.round(secs)
    }
}

// Each typed word marked: [{ text, state: "right" | "wrong" | "current" | "next" }]
// for the words shown (what is typed now is the last, unfinished word).
function marks(target, typed) {
    var want = Array.isArray(target) ? target : []
    var text = String(typed || "")
    var parts = text.split(/\s+/)
    var finished = text === "" ? 0 : (/\s$/.test(text) ? parts.filter(function (p) { return p !== "" }).length : parts.length - 1)
    var current = parts.filter(function (p) { return p !== "" })

    return want.map(function (w, i) {
        if (i < finished)
            return { text: w, state: current[i] === w ? "right" : "wrong" }
        if (i === finished)
            return { text: w, state: "current" }
        return { text: w, state: "next" }
    })
}

// Stored results: a JSON list of { wpm, accuracy, seconds, at } (newest
// last), at most MAX_RESULTS. Anything else is read as no results.
function parseResults(text) {
    var list

    try {
        list = JSON.parse(String(text || "[]"))
    } catch (e) {
        return []
    }

    if (!Array.isArray(list))
        return []

    return list.filter(function (r) {
        return r && typeof r === "object" && typeof r.wpm === "number" && isFinite(r.wpm)
            && typeof r.accuracy === "number" && isFinite(r.accuracy)
    }).map(function (r) {
        return {
            wpm: Math.max(0, Math.min(400, Math.round(r.wpm))),
            accuracy: Math.max(0, Math.min(100, Math.round(r.accuracy))),
            seconds: DURATIONS.indexOf(r.seconds) >= 0 ? r.seconds : 60,
            at: typeof r.at === "number" && isFinite(r.at) ? r.at : 0
        }
    }).slice(-MAX_RESULTS)
}

function withResult(text, result, at) {
    var list = parseResults(text)
    list.push({ wpm: result.wpm, accuracy: result.accuracy, seconds: result.seconds, at: at })
    return JSON.stringify(parseResults(JSON.stringify(list)))
}

function best(text) {
    return parseResults(text).reduce(function (b, r) { return Math.max(b, r.wpm) }, 0)
}

// ---------------------------------------------------------------------------
// Key tester

// The keys of the tester picture, row by row: [id, label, width in key units].
var TESTER_ROWS = [
    [["Escape", "Esc", 1.5], ["1", "1", 1], ["2", "2", 1], ["3", "3", 1], ["4", "4", 1], ["5", "5", 1], ["6", "6", 1], ["7", "7", 1], ["8", "8", 1], ["9", "9", 1], ["0", "0", 1], ["Backspace", "⌫", 2]],
    [["Tab", "Tab", 1.5], ["Q", "Q", 1], ["W", "W", 1], ["E", "E", 1], ["R", "R", 1], ["T", "T", 1], ["Y", "Y", 1], ["U", "U", 1], ["I", "I", 1], ["O", "O", 1], ["P", "P", 1], ["Return", "Enter", 2]],
    [["CapsLock", "Caps", 1.75], ["A", "A", 1], ["S", "S", 1], ["D", "D", 1], ["F", "F", 1], ["G", "G", 1], ["H", "H", 1], ["J", "J", 1], ["K", "K", 1], ["L", "L", 1], ["Up", "↑\uFE0E", 1], ["Delete", "Del", 1.75]],
    [["Shift", "Shift", 2.25], ["Z", "Z", 1], ["X", "X", 1], ["C", "C", 1], ["V", "V", 1], ["B", "B", 1], ["N", "N", 1], ["M", "M", 1], ["Left", "←\uFE0E", 1], ["Down", "↓\uFE0E", 1], ["Right", "→\uFE0E", 1], ["Shift", "Shift", 1.25]],
    [["Control", "Ctrl", 1.5], ["Super", "Super", 1.5], ["Alt", "Alt", 1.5], ["Space", "", 5.5], ["AltGr", "AltGr", 1.5], ["Control", "Ctrl", 1.5]]
]

// Qt key codes (Qt::Key) of the keys that are not a letter or a digit.
var QT_KEYS = {
    16777216: "Escape", 16777217: "Tab", 16777219: "Backspace", 16777220: "Return", 16777221: "Return",
    16777223: "Delete", 16777234: "Left", 16777235: "Up", 16777236: "Right", 16777237: "Down",
    16777248: "Shift", 16777249: "Control", 16777250: "Super", 16777251: "Alt", 16777252: "CapsLock",
    16777299: "Super", 16777300: "Super", 16781571: "AltGr", 32: "Space"
}

// The tester's key id for a Qt key code, or "" for a key the picture does not show.
function keyId(qtKey) {
    var k = Number(qtKey)

    if (k >= 0x41 && k <= 0x5a)
        return String.fromCharCode(k)
    if (k >= 0x30 && k <= 0x39)
        return String.fromCharCode(k)
    return Object.prototype.hasOwnProperty.call(QT_KEYS, k) ? QT_KEYS[k] : ""
}

// A readable name for any key: the tester id, else its text, else the code.
function keyName(qtKey, text) {
    var id = keyId(qtKey)
    if (id !== "")
        return id === "Space" ? "Space" : id
    var t = String(text || "")
    if (t !== "" && t.charCodeAt(0) >= 32)
        return t
    return "Key " + Number(qtKey)
}

function testerKeyCount() {
    var seen = {}
    TESTER_ROWS.forEach(function (row) { row.forEach(function (k) { seen[k[0]] = true }) })
    return Object.keys(seen).length
}
