.pragma library

// Pure helpers for the workspace indicator in the pill module and the
// workspace badge (the island turns into a circle with the number when you
// switch). No I/O; unit-tested with Node (tests/unit/workspaces.test.cjs).

// What a workspace shows: its number, or the first letters of a named one.
function label(id, name) {
    var text = String(name === undefined || name === null ? "" : name).trim()
    var number = Number(id)

    if (/^-?\d+$/.test(text)) return text
    if (text === "" && isFinite(number)) return String(Math.round(number))
    return firstCharacters(text, 2)
}

// A code point that belongs to the character before it: a zero-width
// joiner, a variation selector, a skin-tone modifier or a combining mark.
function joinsPrevious(cp) {
    return cp === 0x200D
        || (cp >= 0xFE00 && cp <= 0xFE0F)
        || (cp >= 0x1F3FB && cp <= 0x1F3FF)
        || (cp >= 0x0300 && cp <= 0x036F)
        || (cp >= 0x1AB0 && cp <= 0x1AFF)
        || (cp >= 0x20D0 && cp <= 0x20FF)
        || (cp >= 0xFE20 && cp <= 0xFE2F)
        || (cp >= 0xE0020 && cp <= 0xE007F)
}

// The first `count` visible characters of `text`. Never cuts an emoji in
// half (R53: slice() split a surrogate pair and showed a broken glyph).
function firstCharacters(text, count) {
    var points = Array.from(String(text || ""))
    var out = ""
    var taken = 0

    for (var i = 0; i < points.length; ++i) {
        var cp = points[i].codePointAt(0)
        var afterJoiner = i > 0 && points[i - 1].codePointAt(0) === 0x200D

        if (!joinsPrevious(cp) && !afterJoiner) {
            if (taken === count)
                break
            taken++
        }

        out += points[i]
    }

    return out
}

// entries: [{ id, name, windows }] from Hyprland; focusedId: the focused one.
// Only normal workspaces (id > 0, not special ones) that hold at least one
// window are shown, sorted by number; the focused one is marked active. An
// empty workspace is left out even when it is the focused one.
function visibleWorkspaces(entries, focusedId) {
    var list = Array.isArray(entries) ? entries : []

    return list
        .filter(function (w) {
            return w && Number(w.id) > 0 && Number(w.windows) > 0
        })
        .sort(function (a, b) { return Number(a.id) - Number(b.id) })
        .map(function (w) {
            return { id: Number(w.id), label: label(w.id, w.name), active: Number(w.id) === Number(focusedId) }
        })
}

// The indicator is shown only when it has two or more workspaces to show.
function shouldShow(items) {
    return Array.isArray(items) && items.length >= 2
}

// The badge is shown for a switch between two normal workspaces, not for the
// first reading at start and not for special workspaces (scratchpads).
function badgeFor(previousId, nextId, nextName) {
    var before = Number(previousId)
    var after = Number(nextId)

    // 0: Hyprland had not said yet where it was, so this is no switch.
    if (!isFinite(before) || before === 0 || !isFinite(after) || before === after || after <= 0)
        return ""

    return label(nextId, nextName)
}
