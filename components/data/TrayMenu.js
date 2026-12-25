.pragma library

// Pure helpers for the themed tray menu. No I/O; unit-tested with Node
// (tests/unit/tray-menu.test.cjs).

// Quickshell marks the access key of a menu label as "<u>F</u>ile" (DBus
// menus write it as "_File"). The menu shows plain text.
function cleanLabel(text) {
    return String(text === undefined || text === null ? "" : text)
        .replace(/<\/?u>/g, "")
        .replace(/&amp;/g, "&")
        .replace(/&lt;/g, "<")
        .replace(/&gt;/g, ">")
        .trim()
}

// Where the menu goes: under the icon, left-aligned with it, and inside the
// window (8 px margin). All values are window coordinates.
function placeMenu(anchorX, anchorBottom, menuWidth, windowWidth, gap) {
    var margin = 8
    var width = Math.max(0, Number(menuWidth) || 0)
    var limit = Math.max(margin, (Number(windowWidth) || 0) - width - margin)
    var x = Math.max(margin, Math.min(Number(anchorX) || 0, limit))

    return { x: Math.round(x), y: Math.round((Number(anchorBottom) || 0) + (Number(gap) || 0)) }
}

// The check box or radio mark of an entry: "check", "radio" or "".
// buttonType: 0 none, 1 check box, 2 radio button (QsMenuButtonType).
function markKind(buttonType) {
    var kind = Number(buttonType)
    if (kind === 1) return "check"
    if (kind === 2) return "radio"
    return ""
}
