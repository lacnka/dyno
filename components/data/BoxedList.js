.pragma library

// Where the rounded cards ("boxed lists", as in GNOME Settings) go behind a
// Settings page, and the thin lines between the rows inside them. Pure and
// unit-tested (tests/unit/boxed-list.test.cjs); SettingsBoxedLists.qml feeds
// it the page's layout and draws the result.
//
// entries: the page's visible top-level items, top to bottom:
//   { kind: "section" | "row" | "group", y, height, rows: [{ y, height }] }
//   "section" is a heading: it ends a card.
//   "row" is one setting.
//   "group" holds several rows (a Column of devices or networks); `rows` are
//   their positions in page coordinates.
//   "plain" is a note or a button line that sits between cards: it ends a card too.
//
// Returns { cards: [{ y, height }], lines: [y] }. A card spans a run of rows
// and groups between headings; a line sits halfway between two rows of the
// same card.

function layout(entries) {
    var list = Array.isArray(entries) ? entries : []
    var cards = []
    var lines = []
    var run = []

    function close() {
        if (run.length === 0)
            return

        var top = run[0].y
        var last = run[run.length - 1]
        cards.push({ y: top, height: last.y + last.height - top })

        // A line sits halfway between two rows (in the gap between them).
        for (var i = 1; i < run.length; i++)
            lines.push(Math.round((run[i - 1].y + run[i - 1].height + run[i].y) / 2))

        run = []
    }

    for (var i = 0; i < list.length; i++) {
        var entry = list[i]
        if (!entry || !(Number(entry.height) > 0))
            continue

        if (entry.kind === "section" || entry.kind === "plain") {
            close()
            continue
        }

        if (entry.kind === "group") {
            var rows = (entry.rows || []).filter(function (r) { return r && Number(r.height) > 0 })
            if (rows.length === 0) {
                run.push({ y: Number(entry.y), height: Number(entry.height) })
                continue
            }
            for (var j = 0; j < rows.length; j++)
                run.push({ y: Number(rows[j].y), height: Number(rows[j].height) })
            continue
        }

        run.push({ y: Number(entry.y), height: Number(entry.height) })
    }

    close()
    return { cards: cards, lines: lines }
}
