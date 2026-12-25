.pragma library

// Shortcuts that act on windows (R70, Settings > Windows > Shortcuts). They are
// kept, checked and handed to Hyprland together with the shell's own
// (Keybindings.js), so two can never use the same keys. Everything here is
// pure and unit-tested; user text never becomes part of the Lua below.
//
// An action has one of:
//   dsp      a Hyprland dispatcher (hl.dsp...)
//   run      Lua statements, run inside a function
//   layouts  { layout: message }: what this means in each tiling layout; in a
//            layout that is not listed the keys do nothing
//   place    [x, y, width, height] as parts of the free screen
//   exec     a fixed command line
//   ipc      a call to DynoShell itself
// and may have:
//   repeating  keeps going while the keys are held
//   mouse      is held with a mouse button (drag)
//   numbers    one shortcut for ten: the modifiers with 1 ... 9 and 0;
//              `dsp` or `run` then has NUMBER where 1 to 10 goes
//   suggested  the keys "Use suggested shortcuts" gives it
//   help       a line under the name

var NUMBER = "$N"

// How far one press moves or resizes, in pixels.
var STEP = 40

// `about` is shown above the actions of a group.
var GROUPS = [
    { id: "focus", title: "Go to a window", icon: "focus", about: "Moves the keyboard to another window." },
    { id: "move", title: "Move windows", icon: "arrow-right", about: "Tiled windows change places. Floating ones go to the edge of the screen." },
    { id: "size", title: "Resize windows", icon: "size", about: "For tiled and floating windows. Holding the keys goes on." },
    { id: "mouse", title: "Windows with the mouse", icon: "mouse", about: "Click a field, hold Super, Ctrl or Alt, and press a mouse button or turn the wheel." },
    { id: "state", title: "Float, fullscreen and close", icon: "windows", about: "Changes the focused window." },
    { id: "place", title: "Place windows on the screen", icon: "layouts", about: "Floats the window and gives it a part of the screen, with your gaps around it." },
    { id: "layout", title: "Change the tiling layout", icon: "layers", about: "Each does what fits the layout of the workspace. Where a layout has nothing like it, the keys do nothing." },
    { id: "group", title: "Group windows", icon: "apps", about: "Several windows in one place, like tabs." },
    { id: "workspace", title: "Go to a workspace", icon: "display", about: "On your own, or together with the window." },
    { id: "screen", title: "Use more than one screen", icon: "arrow-up", about: "Goes to another screen, or takes a window or a workspace there." },
    { id: "hide", title: "Hide windows and get them back", icon: "eye", about: "The scratchpad is a workspace that slides over the others." },
    { id: "more", title: "Effects and Hyprland itself", icon: "bolt", about: "The modes of the Automatic tab, and Hyprland's config." }
]

// Lua pieces ----------------------------------------------------------------

function moveLua(dir) { return "hl.dsp.window.move({ direction = \"" + dir + "\" })" }
function swapLua(dir) { return "hl.dsp.window.swap({ direction = \"" + dir + "\" })" }
function focusLua(dir) { return "hl.dsp.focus({ direction = \"" + dir + "\" })" }
function joinLua(dir) { return "hl.dsp.window.move({ into_or_create_group = \"" + dir + "\" })" }
function nudgeLua(x, y) { return "hl.dsp.window.move({ x = " + x + ", y = " + y + ", relative = true })" }

// Hyprland moves the edge between two tiled windows, so the right one of them
// gets narrower with a positive x. When the window went the wrong way, the
// edge is moved back and once more the other way.
function resizeLua(steps) {
    return "local function step(x, y) local w = hl.get_active_window() if not w then return end local a = w.size "
        + "hl.dispatch(hl.dsp.window.resize({ x = x, y = y, relative = true })) local b = w.size "
        + "if (b.x - a.x) * x < 0 or (b.y - a.y) * y < 0 then hl.dispatch(hl.dsp.window.resize({ x = -2 * x, y = -2 * y, relative = true })) end end "
        + steps.map(function (s) { return "step(" + s[0] + ", " + s[1] + ")" }).join(" ")
}

// The workspace that has the focused window (a scratchpad too).
var WORKSPACE_LUA = "local w = hl.get_active_window() local s = w and w.workspace or hl.get_active_workspace() if not s then return end "

// Where "Hide this window" puts windows.
var HIDDEN = "special:hidden"

// `n` is the name of the scratchpad that is open or already in use, else
// Hyprland's own one, so the keys also reach a scratchpad that hyprland.lua
// gave a name.
var SCRATCHPAD_LUA = "local function name(s) return ((s.addressable_name or s.name):gsub(\"^special:\", \"\")) end "
    + "local a, n = hl.get_active_special_workspace(), nil if a and name(a) ~= \"hidden\" then n = name(a) end "
    + "if not n then for _, s in ipairs(hl.get_workspaces()) do if s.special and name(s) ~= \"hidden\" then n = n or name(s) end end end "
    + "n = n or \"special\" "

function layoutLua(layouts) {
    var pairs = Object.keys(layouts).sort().map(function (name) { return name + " = \"" + layouts[name] + "\"" })

    return WORKSPACE_LUA + "local m = ({ " + pairs.join(", ") + " })[s.tiled_layout] if m then hl.dispatch(hl.dsp.layout(m)) end"
}

// Floats the window and gives it a part of the screen: inside the space that
// panels keep free (Hyprland 0.56+ says how much; for 0.55 there is reservedLua
// below), with the outer gap at the screen's edge, the inner gap between two parts (each side has its own), and
// the border inside. A title bar of DynoShell stands above the window; its tag
// (WindowActions.BAR_TAG) says how high it is.
function placeLua(at) {
    var x = at[0], y = at[1], w = at[2], h = at[3]
    var inner = function (yes, side) { return yes ? " + i." + side : "" }
    var minus = function (yes, side) { return yes ? " - i." + side : "" }
    var last = function (from, size) { return from + size > 0.999 }

    return "local w = hl.get_active_window() if not w then return end "
        + "local m = w.monitor or hl.get_active_monitor() local r = m.reserved or (DYNOSHELL_RESERVED or {})[m.name] or {} "
        + "local function gaps(k) local v = hl.get_config(k) if type(v) == \"table\" then return v end v = tonumber(v) or 0 return { top = v, right = v, bottom = v, left = v } end "
        + "local o, i, b = gaps(\"general.gaps_out\"), gaps(\"general.gaps_in\"), tonumber(hl.get_config(\"general.border_size\")) or 0 "
        + "local W, H = m.width / m.scale, m.height / m.scale if m.transform % 2 == 1 then W, H = H, W end "
        + "local X, Y = m.x + (r.left or 0) + o.left, m.y + (r.top or 0) + o.top "
        + "W, H = W - (r.left or 0) - (r.right or 0) - o.left - o.right, H - (r.top or 0) - (r.bottom or 0) - o.top - o.bottom "
        + "local t = 0 for _, g in ipairs(w.tags or {}) do t = tonumber(g:match(\"^dynoshell%-bar%-(%d+)\")) or t end "
        + "local x1, y1 = X + W * " + num(x) + inner(x > 0.001, "left") + ", Y + H * " + num(y) + inner(y > 0.001, "top") + " "
        + "local x2, y2 = X + W * " + num(x + w) + minus(!last(x, w), "right") + ", Y + H * " + num(y + h) + minus(!last(y, h), "bottom") + " "
        + "hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0 })) "
        + "hl.dispatch(hl.dsp.window.float({ action = \"enable\" })) "
        + "hl.dispatch(hl.dsp.window.resize({ x = math.floor(x2 - x1 - 2 * b), y = math.floor(y2 - y1 - 2 * b - t) })) "
        + "hl.dispatch(hl.dsp.window.move({ x = math.floor(x1 + b), y = math.floor(y1 + b + t) }))"
}

function num(v) {
    return String(Math.round(v * 10000) / 10000)
}

// Tells Hyprland 0.55 how much DynoShell's own strip keeps free at the top of
// its screen: its Lua cannot ask, and a window placed there would have its
// title bar behind the Island. Kept until Hyprland reloads its config.
function reservedLua(screen, top) {
    var height = Math.round(Number(top))

    return /^[\w.:-]+$/.test(String(screen || "")) && height > 0 ? "DYNOSHELL_RESERVED = { [\"" + screen + "\"] = { top = " + height + " } }" : ""
}

// Small in a corner, and back to what it was. The tag says which windows are
// small through this (not every pinned one is); what one was before is kept
// until Hyprland reloads its config, and it is tiled when that is not known.
var SMALL_TAG = "dynoshell-small"
var SMALL_LUA = "local p = hl.get_active_window() if not p then return end DYNOSHELL_SMALL = DYNOSHELL_SMALL or {} "
    + "local small = false for _, t in ipairs(p.tags) do small = small or t == \"" + SMALL_TAG + "\" end "
    + "if small and p.pinned then local was = DYNOSHELL_SMALL[p.address] or {} DYNOSHELL_SMALL[p.address] = nil "
    + "hl.dispatch(hl.dsp.window.tag({ tag = \"-" + SMALL_TAG + "\" })) "
    + "if not was.pinned then hl.dispatch(hl.dsp.window.pin({ action = \"disable\" })) end "
    + "if was.x then hl.dispatch(hl.dsp.window.resize({ x = was.w, y = was.h })) hl.dispatch(hl.dsp.window.move({ x = was.x, y = was.y })) "
    + "else hl.dispatch(hl.dsp.window.float({ action = \"disable\" })) end return end "
    + "DYNOSHELL_SMALL[p.address] = p.floating and { x = p.at.x, y = p.at.y, w = p.size.x, h = p.size.y, pinned = p.pinned } or {} "
    + "if not small then hl.dispatch(hl.dsp.window.tag({ tag = \"+" + SMALL_TAG + "\" })) end "
    + placeLua([0.7, 0.7, 0.3, 0.3]) + " hl.dispatch(hl.dsp.window.pin({ action = \"enable\" }))"

// The next tiling layout for this workspace, until Hyprland reloads its config.
var NEXT_LAYOUT_LUA = WORKSPACE_LUA
    + "local all = { \"dwindle\", \"master\", \"scrolling\", \"monocle\" } local nxt = all[1] "
    + "for i, l in ipairs(all) do if l == s.tiled_layout then nxt = all[i % #all + 1] end end "
    + "local id = tonumber(s.id) or -1 local name = s.special and s.name or id > 0 and tostring(id) or \"name:\" .. s.name "
    + "hl.workspace_rule({ workspace = name, layout = nxt })"

// Actions -------------------------------------------------------------------

function sides(make) {
    return ["left", "right", "up", "down"].map(function (d) { return make(d) })
}

function where(d) {
    return d === "up" ? "above" : d === "down" ? "below" : "on the " + d
}

var ACTIONS = []

function add(group, list) {
    list.forEach(function (a) {
        a.group = group
        a.window = true
        a.suggested = a.suggested || ""
        ACTIONS.push(a)
    })
}

add("focus", sides(function (d) {
    return { id: "win-focus-" + d, label: "Window " + where(d), dsp: focusLua(d), repeating: true, suggested: "SUPER+" + d }
}).concat([
    { id: "win-next", label: "Next window", run: "hl.dispatch(hl.dsp.window.cycle_next({ next = true })) hl.dispatch(hl.dsp.window.bring_to_top())", repeating: true, suggested: "ALT+Tab" },
    { id: "win-previous", label: "Previous window", run: "hl.dispatch(hl.dsp.window.cycle_next({ next = false })) hl.dispatch(hl.dsp.window.bring_to_top())", repeating: true, suggested: "SHIFT+ALT+Tab" },
    { id: "win-last", label: "Window used before this one", dsp: "hl.dsp.focus({ last = true })", suggested: "SUPER+SHIFT+BackSpace" },
    { id: "win-urgent", label: "Window that wants attention", suggested: "SUPER+U",
      // Hyprland's own `urgent_or_last` takes the last window from the wrong end of its list.
      run: "local w = hl.get_urgent_window() hl.dispatch(hl.dsp.focus(w and { window = w } or { last = true }))", help: "The window used before this one when none does." },
    { id: "win-next-floating", label: "Next floating window", run: "hl.dispatch(hl.dsp.window.cycle_next({ next = true, floating = true })) hl.dispatch(hl.dsp.window.bring_to_top())", repeating: true },
    { id: "win-next-tiled", label: "Next tiled window", dsp: "hl.dsp.window.cycle_next({ next = true, tiled = true })", repeating: true },
    { id: "win-focus-main", label: "Main window", layouts: { master: "focusmaster auto" }, help: "And back to the one before." }
]))

add("move", sides(function (d) {
    return { id: "win-move-" + d, label: "Move " + d, dsp: moveLua(d), repeating: true, suggested: "SUPER+SHIFT+" + d }
}).concat(sides(function (d) {
    return { id: "win-swap-" + d, label: "Swap with the window " + where(d), dsp: swapLua(d) }
})).concat([
    { id: "win-swap-next", label: "Swap with the next window", dsp: "hl.dsp.window.swap({ next = true })", repeating: true },
    { id: "win-swap-previous", label: "Swap with the previous window", dsp: "hl.dsp.window.swap({ prev = true })", repeating: true }
]).concat(sides(function (d) {
    var x = d === "left" ? -STEP : d === "right" ? STEP : 0
    var y = d === "up" ? -STEP : d === "down" ? STEP : 0
    return { id: "win-nudge-" + d, label: "Nudge a floating window " + d, dsp: nudgeLua(x, y), repeating: true }
})).concat([
    { id: "win-centre", label: "Centre a floating window", dsp: "hl.dsp.window.center()", suggested: "SUPER+SHIFT+C" }
]))

add("size", [
    { id: "win-wider", label: "Wider", run: resizeLua([[STEP, 0]]), repeating: true, suggested: "SUPER+CTRL+right" },
    { id: "win-narrower", label: "Narrower", run: resizeLua([[-STEP, 0]]), repeating: true, suggested: "SUPER+CTRL+left" },
    { id: "win-taller", label: "Taller", run: resizeLua([[0, STEP]]), repeating: true, suggested: "SUPER+CTRL+down" },
    { id: "win-shorter", label: "Shorter", run: resizeLua([[0, -STEP]]), repeating: true, suggested: "SUPER+CTRL+up" },
    { id: "win-bigger", label: "Bigger on all sides", run: resizeLua([[STEP, 0], [0, STEP]]), repeating: true, help: "Floating windows keep their middle.", suggested: "SUPER+CTRL+Prior" },
    { id: "win-smaller", label: "Smaller on all sides", run: resizeLua([[-STEP, 0], [0, -STEP]]), repeating: true, suggested: "SUPER+CTRL+Next" }
])

add("mouse", [
    { id: "win-drag", label: "Move a window", dsp: "hl.dsp.window.drag()", mouse: true, suggested: "SUPER+mouse-left" },
    { id: "win-drag-size", label: "Resize a window", dsp: "hl.dsp.window.resize()", mouse: true, suggested: "SUPER+mouse-right" },
    // Hyprland 0.55 does not have it: there it resizes freely.
    { id: "win-drag-shape", label: "Resize and keep the shape", mouse: true,
      dsp: "(function() if hl.get_config(\"decoration.motion_blur.enabled\") == nil then return hl.dsp.window.resize() end "
        + "local ok, d = pcall(hl.dsp.window.resize, { keep_aspect_ratio = true }) return ok and d or hl.dsp.window.resize() end)()" },
    { id: "win-wheel-next", label: "Next workspace with the wheel", dsp: "hl.dsp.focus({ workspace = \"e+1\" })", suggested: "SUPER+wheel-down" },
    { id: "win-wheel-previous", label: "Previous workspace with the wheel", dsp: "hl.dsp.focus({ workspace = \"e-1\" })", suggested: "SUPER+wheel-up" }
])

add("state", [
    { id: "win-close", label: "Close", dsp: "hl.dsp.window.close()", suggested: "SUPER+Q" },
    { id: "win-kill", label: "Force to quit", dsp: "hl.dsp.window.kill()", help: "Ends an app that hangs. Unsaved work is lost." },
    { id: "win-kill-pick", label: "Click a window to force it to quit", exec: "hyprctl kill", help: "The next click ends that app. Escape cancels." },
    { id: "win-float", label: "Float or tile", dsp: "hl.dsp.window.float({ action = \"toggle\" })", suggested: "SUPER+V" },
    { id: "win-fullscreen", label: "Fullscreen", dsp: "hl.dsp.window.fullscreen({ mode = \"fullscreen\" })", suggested: "SUPER+F" },
    { id: "win-maximise", label: "Maximise", dsp: "hl.dsp.window.fullscreen({ mode = \"maximized\" })", help: "Fills the screen, and panels and gaps stay.", suggested: "SUPER+SHIFT+F" },
    { id: "win-fake-fullscreen", label: "Fullscreen inside its window", dsp: "hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = \"toggle\" })", help: "The app shows its fullscreen view, and the window keeps its size." },
    { id: "win-pin", label: "Keep on every workspace", dsp: "hl.dsp.window.pin({ action = \"toggle\" })", help: "For floating windows.", suggested: "SUPER+P" },
    { id: "win-pip", label: "Small and always on top", run: SMALL_LUA, help: "In the bottom right corner on every workspace. Again puts it back.", suggested: "SUPER+SHIFT+P" },
    { id: "win-pseudo", label: "Keep its own size in the tile", dsp: "hl.dsp.window.pseudo({ action = \"toggle\" })" },
    { id: "win-front", label: "Bring to the front", dsp: "hl.dsp.window.alter_zorder({ mode = \"top\" })" },
    { id: "win-back", label: "Send to the back", dsp: "hl.dsp.window.alter_zorder({ mode = \"bottom\" })" },
    { id: "win-solid", label: "Never see-through", dsp: propLua("opaque"), help: "On and off, until the window closes." },
    { id: "win-dim-others", label: "Dim everything around it", dsp: propLua("dim_around"), help: "For floating windows." },
    { id: "win-tearing", label: "Show frames at once", dsp: propLua("immediate"), help: "Less delay in a game. Needs Allow tearing in the Focus & apps tab." },
    { id: "win-awake", label: "Keep drawing in the background", dsp: propLua("render_unfocused") },
    { id: "win-private", label: "Hide from screen sharing", dsp: propLua("no_screen_share"), help: "On and off, until the window closes." },
    { id: "win-swallow", label: "Show the terminal it hides", dsp: "hl.dsp.window.toggle_swallow()", help: "For apps that took the place of the terminal they started from." }
])

function propLua(name) {
    return "hl.dsp.window.set_prop({ prop = \"" + name + "\", value = \"toggle\" })"
}

add("place", [
    { id: "win-place-left", label: "Left half", place: [0, 0, 0.5, 1], suggested: "SUPER+ALT+left" },
    { id: "win-place-right", label: "Right half", place: [0.5, 0, 0.5, 1], suggested: "SUPER+ALT+right" },
    { id: "win-place-top", label: "Top half", place: [0, 0, 1, 0.5], suggested: "SUPER+ALT+up" },
    { id: "win-place-bottom", label: "Bottom half", place: [0, 0.5, 1, 0.5], suggested: "SUPER+ALT+down" },
    { id: "win-place-top-left", label: "Top left quarter", place: [0, 0, 0.5, 0.5] },
    { id: "win-place-top-right", label: "Top right quarter", place: [0.5, 0, 0.5, 0.5] },
    { id: "win-place-bottom-left", label: "Bottom left quarter", place: [0, 0.5, 0.5, 0.5] },
    { id: "win-place-bottom-right", label: "Bottom right quarter", place: [0.5, 0.5, 0.5, 0.5] },
    { id: "win-place-first-third", label: "Left third", place: [0, 0, 1 / 3, 1] },
    { id: "win-place-middle-third", label: "Middle third", place: [1 / 3, 0, 1 / 3, 1] },
    { id: "win-place-last-third", label: "Right third", place: [2 / 3, 0, 1 / 3, 1] },
    { id: "win-place-left-two", label: "Left two thirds", place: [0, 0, 2 / 3, 1] },
    { id: "win-place-right-two", label: "Right two thirds", place: [1 / 3, 0, 2 / 3, 1] },
    { id: "win-place-middle", label: "Middle, comfortable to read", place: [0.2, 0.08, 0.6, 0.84], suggested: "SUPER+ALT+Return" },
    { id: "win-place-small", label: "Middle, small", place: [0.3, 0.25, 0.4, 0.5] },
    { id: "win-place-all", label: "The whole free screen", place: [0, 0, 1, 1] }
])

add("layout", [
    { id: "win-turn", label: "Turn the split", layouts: { dwindle: "togglesplit", master: "orientationnext" }, help: "Dwindle needs \"Keep the split direction\" in the Layout tab. In Master, the main window goes to the next side.", suggested: "SUPER+J" },
    { id: "win-main", label: "Make it the main window", layouts: { dwindle: "movetoroot", master: "swapwithmaster auto", scrolling: "promote" }, help: "In Scrolling, it gets a column of its own.", suggested: "SUPER+M" },
    { id: "win-share-more", label: "More room for the main side", layouts: { dwindle: "splitratio +0.1", master: "mfact +0.05", scrolling: "colresize +0.1" }, repeating: true },
    { id: "win-share-less", label: "Less room for the main side", layouts: { dwindle: "splitratio -0.1", master: "mfact -0.05", scrolling: "colresize -0.1" }, repeating: true },
    { id: "win-swap-sides", label: "Swap the two sides", layouts: { dwindle: "swapsplit", scrolling: "swapcol r" }, help: "In Scrolling, the column goes one place to the right." },
    { id: "win-open-left", label: "Next window opens on the left", layouts: { dwindle: "preselect l" }, help: "Dwindle layout." },
    { id: "win-open-right", label: "Next window opens on the right", layouts: { dwindle: "preselect r" }, help: "Dwindle layout." },
    { id: "win-open-above", label: "Next window opens above", layouts: { dwindle: "preselect u" }, help: "Dwindle layout." },
    { id: "win-open-below", label: "Next window opens below", layouts: { dwindle: "preselect d" }, help: "Dwindle layout." },
    { id: "win-main-add", label: "One more main window", layouts: { master: "addmaster" }, help: "Master layout." },
    { id: "win-main-remove", label: "One main window less", layouts: { master: "removemaster" }, help: "Master layout." },
    { id: "win-roll", label: "Every window goes one place on", layouts: { master: "rollnext" }, help: "Master layout." },
    { id: "win-column-next", label: "Next column", layouts: { scrolling: "move +col" }, repeating: true, help: "Scrolling layout." },
    { id: "win-column-previous", label: "Previous column", layouts: { scrolling: "move -col" }, repeating: true, help: "Scrolling layout." },
    { id: "win-column-width", label: "Next column width", layouts: { scrolling: "colresize +conf" }, help: "Scrolling layout. The widths are in the Layout tab." },
    { id: "win-column-fit", label: "Fit every column on the screen", layouts: { scrolling: "fit all" }, help: "Scrolling layout." },
    { id: "win-column-join", label: "Take the next window into the column", layouts: { scrolling: "consume" }, help: "Scrolling layout." },
    { id: "win-column-leave", label: "Put the last window of the column beside it", layouts: { scrolling: "expel" }, help: "Scrolling layout." },
    { id: "win-next-layout", label: "Next layout for this workspace", run: NEXT_LAYOUT_LUA, help: "Dwindle, Master, Scrolling, Monocle. Until Hyprland reloads its config.", suggested: "SUPER+SHIFT+J" }
])

add("group", [
    { id: "win-group", label: "Make or break up a group", dsp: "hl.dsp.group.toggle()", suggested: "SUPER+G" },
    { id: "win-group-next", label: "Next window in the group", dsp: "hl.dsp.group.next()", repeating: true, suggested: "SUPER+Tab" },
    { id: "win-group-previous", label: "Previous window in the group", dsp: "hl.dsp.group.prev()", repeating: true, suggested: "SUPER+SHIFT+Tab" },
    { id: "win-group-number", label: "Window 1 to 10 of the group", numbers: true,
      run: "local w = hl.get_active_window() if w and w.group and w.group.size >= " + NUMBER + " then hl.dispatch(hl.dsp.group.active({ index = " + NUMBER + " })) end" }
].concat(sides(function (d) {
    return { id: "win-group-join-" + d, label: "Join the window " + where(d), dsp: joinLua(d) }
})).concat([
    { id: "win-group-leave", label: "Take it out of the group", dsp: "hl.dsp.window.move({ out_of_group = true })" },
    { id: "win-group-forward", label: "Move it one tab on", dsp: "hl.dsp.group.move_window({ forward = true })", repeating: true },
    { id: "win-group-backward", label: "Move it one tab back", dsp: "hl.dsp.group.move_window({ forward = false })", repeating: true },
    // Until 0.56 `lock` was for every group and `lock_active` for this one;
    // 0.57 (which has get_devices) turned that around.
    { id: "win-group-lock", label: "Lock the group", dsp: "(hl.get_devices and hl.dsp.group.lock or hl.dsp.group.lock_active)()", help: "No window joins it by itself." },
    { id: "win-group-never", label: "Let no window into the group", dsp: "hl.dsp.window.deny_from_group({ action = \"toggle\" })", help: "Also not when you move one there. On and off." }
]))

add("workspace", [
    { id: "win-workspace", label: "Workspace 1 to 10", dsp: "hl.dsp.focus({ workspace = " + NUMBER + " })", numbers: true, suggested: "SUPER+number" },
    { id: "win-to-workspace", label: "Take the window to workspace 1 to 10", dsp: "hl.dsp.window.move({ workspace = " + NUMBER + " })", numbers: true, suggested: "SUPER+SHIFT+number" },
    { id: "win-send-workspace", label: "Send the window to workspace 1 to 10", dsp: "hl.dsp.window.move({ workspace = " + NUMBER + ", follow = false })", numbers: true, help: "You stay where you are.", suggested: "SUPER+ALT+number" },
    { id: "win-workspace-next", label: "Next workspace", dsp: "hl.dsp.focus({ workspace = \"r+1\" })", repeating: true, suggested: "SUPER+Next", help: "Also an empty one." },
    { id: "win-workspace-previous", label: "Previous workspace", dsp: "hl.dsp.focus({ workspace = \"r-1\" })", repeating: true, suggested: "SUPER+Prior" },
    { id: "win-workspace-used-next", label: "Next workspace with windows", dsp: "hl.dsp.focus({ workspace = \"e+1\" })", repeating: true },
    { id: "win-workspace-used-previous", label: "Previous workspace with windows", dsp: "hl.dsp.focus({ workspace = \"e-1\" })", repeating: true },
    { id: "win-workspace-last", label: "Workspace used before this one", dsp: "hl.dsp.focus({ workspace = \"previous\" })", suggested: "SUPER+BackSpace" },
    { id: "win-workspace-empty", label: "First empty workspace", dsp: "hl.dsp.focus({ workspace = \"empty\" })", suggested: "SUPER+N" },
    { id: "win-to-workspace-next", label: "Take the window to the next workspace", dsp: "hl.dsp.window.move({ workspace = \"r+1\" })", suggested: "SUPER+SHIFT+Next" },
    { id: "win-to-workspace-previous", label: "Take the window to the previous workspace", dsp: "hl.dsp.window.move({ workspace = \"r-1\" })", suggested: "SUPER+SHIFT+Prior" },
    { id: "win-to-workspace-empty", label: "Take the window to an empty workspace", dsp: "hl.dsp.window.move({ workspace = \"empty\" })", suggested: "SUPER+SHIFT+N" }
])

add("screen", [
    { id: "win-screen-next", label: "Next screen", dsp: "hl.dsp.focus({ monitor = \"+1\" })", suggested: "SUPER+O" },
    { id: "win-screen-previous", label: "Previous screen", dsp: "hl.dsp.focus({ monitor = \"-1\" })" },
    { id: "win-to-screen-next", label: "Take the window to the next screen", dsp: "hl.dsp.window.move({ monitor = \"+1\" })", suggested: "SUPER+SHIFT+O" },
    { id: "win-to-screen-previous", label: "Take the window to the previous screen", dsp: "hl.dsp.window.move({ monitor = \"-1\" })" },
    { id: "win-workspace-screen-next", label: "Take the workspace to the next screen", dsp: "hl.dsp.workspace.move({ monitor = \"+1\" })", suggested: "SUPER+CTRL+O" },
    { id: "win-workspace-screen-previous", label: "Take the workspace to the previous screen", dsp: "hl.dsp.workspace.move({ monitor = \"-1\" })" },
    { id: "win-screens-swap", label: "Swap the workspaces of two screens", dsp: "hl.dsp.workspace.swap_monitors({ monitor1 = \"current\", monitor2 = \"+1\" })", help: "This screen and the next one." }
])

add("hide", [
    { id: "win-scratchpad", label: "Show or hide the scratchpad", run: SCRATCHPAD_LUA + "hl.dispatch(hl.dsp.workspace.toggle_special(n))", suggested: "SUPER+S" },
    { id: "win-to-scratchpad", label: "Window to the scratchpad and back", suggested: "SUPER+SHIFT+S",
      run: "local w = hl.get_active_window() if not w then return end if w.workspace and w.workspace.special then local m = w.monitor or hl.get_active_monitor() "
          + "hl.dispatch(hl.dsp.window.move({ workspace = m.active_workspace })) return end " + SCRATCHPAD_LUA + "hl.dispatch(hl.dsp.window.move({ workspace = \"special:\" .. n, follow = false }))" },
    { id: "win-hide", label: "Hide the window", dsp: "hl.dsp.window.move({ workspace = \"" + HIDDEN + "\", follow = false })", help: "Like minimise in other desktops.", suggested: "SUPER+H" },
    { id: "win-unhide", label: "Bring back the last hidden window", suggested: "SUPER+SHIFT+H",
      run: "local h = hl.get_workspace(\"" + HIDDEN + "\") if not h then return end local last for _, w in ipairs(h:get_windows()) do if not last or w.focus_history_id < last.focus_history_id then last = w end end "
          + "local s = hl.get_active_workspace() if last and s then hl.dispatch(hl.dsp.window.move({ window = last, workspace = s })) hl.dispatch(hl.dsp.focus({ window = last })) end" },
    { id: "win-unhide-all", label: "Look at every hidden window", dsp: "hl.dsp.workspace.toggle_special(\"hidden\")" }
])

add("more", [
    { id: "win-gaming", label: "Gaming mode", ipc: ["windows", "gaming"], suggested: "SUPER+SHIFT+G", help: "Turns the effects off for a game. See the Automatic tab." },
    { id: "win-saver", label: "Power saver", ipc: ["windows", "saver"], help: "See the Automatic tab." },
    { id: "win-reload", label: "Reload Hyprland's config", exec: "hyprctl reload", help: "Reads hyprland.lua again." }
])

function action(id) {
    for (var i = 0; i < ACTIONS.length; ++i)
        if (ACTIONS[i].id === id)
            return ACTIONS[i]

    return null
}

function inGroup(group) {
    return ACTIONS.filter(function (a) { return a.group === group })
}

// What hl.bind gets as its second argument ("" for an ipc action, whose
// command line Keybindings.js knows). `number` is 1 to 10 for a `numbers` action.
function dispatcherLua(a, number) {
    var filled = String(a.dsp || a.run || "").split(NUMBER).join(String(number || 1))

    if (a.dsp)
        return filled
    if (a.exec)
        return "hl.dsp.exec_cmd(\"" + a.exec + "\")"

    var body = a.run ? filled : a.layouts ? layoutLua(a.layouts) : a.place ? placeLua(a.place) : ""

    return body === "" ? "" : "function() " + body + " end"
}

// The options of hl.bind besides the description.
function flagsLua(a) {
    return a.mouse ? ", mouse = true" : a.repeating ? ", repeating = true" : ""
}
