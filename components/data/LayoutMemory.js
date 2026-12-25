.pragma library

// "Remember the layout of each window": every window keeps the keyboard
// layout it was last used with, and focusing it switches back to that
// layout. Pure and unit-tested (tests/unit/layout-memory.test.cjs);
// InputManager feeds it Hyprland's events and does the switching.
//
// state: { window: "address", layouts: { address: index }, order: [address] }

var MAX_WINDOWS = 200

function empty() {
    return { window: "", layouts: {}, order: [] }
}

function copy(state) {
    var s = state || empty()
    var layouts = {}
    for (var k in s.layouts)
        layouts[k] = s.layouts[k]
    return { window: s.window || "", layouts: layouts, order: (s.order || []).slice() }
}

// Hyprland's window address ("55d1f2a3b4c0" or "0x55d1f2a3b4c0"), "" if it is not one.
function address(text) {
    var a = String(text || "").trim().toLowerCase().replace(/^0x/, "")
    return /^[0-9a-f]{1,16}$/.test(a) ? a : ""
}

// A window was focused: { state, switchTo }. switchTo is the layout index
// to switch to, or -1 (a window seen for the first time keeps the current
// layout; so does a window that already has it).
function focus(state, windowAddress, currentIndex) {
    var s = copy(state)
    var a = address(windowAddress)
    s.window = a
    if (a === "")
        return { state: s, switchTo: -1 }

    var remembered = s.layouts[a]
    if (remembered === undefined) {
        if (currentIndex >= 0)
            s = remember(s, a, currentIndex)
        return { state: s, switchTo: -1 }
    }
    return { state: s, switchTo: remembered !== currentIndex ? remembered : -1 }
}

// The layout changed (by the person or by us) while `state.window` has focus.
function layoutChanged(state, index) {
    var s = copy(state)
    if (s.window === "" || !(index >= 0))
        return s
    return remember(s, s.window, index)
}

function remember(state, a, index) {
    var s = copy(state)
    s.layouts[a] = index
    s.order = s.order.filter(function (x) { return x !== a })
    s.order.push(a)
    while (s.order.length > MAX_WINDOWS)
        delete s.layouts[s.order.shift()]
    return s
}

// A window was closed: forget it.
function closed(state, windowAddress) {
    var s = copy(state)
    var a = address(windowAddress)
    if (a === "")
        return s
    delete s.layouts[a]
    s.order = s.order.filter(function (x) { return x !== a })
    if (s.window === a)
        s.window = ""
    return s
}

// The layout list changed (added, removed, moved): indices no longer mean
// the same layouts, so start again.
function reset(state) {
    var s = empty()
    s.window = state ? state.window || "" : ""
    return s
}
