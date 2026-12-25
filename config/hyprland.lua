-- DynoShell's Hyprland config (Hyprland 0.55 or newer).
--
-- ~/.config/hypr/hyprland.lua loads this file while DynoShell is the Hyprland
-- config (Settings > Hyprland). DynoShell writes it again after an update, so
-- changes here are lost: your own lines go into custom.lua next to it, which
-- loads last and is never written again.
--
-- Everything set in Settings comes from the files that are loaded further
-- down. What stands here is what holds where Settings says nothing. It works
-- without the DynoShell folder, so a broken update never takes the keys away.

local dir = DYNOSHELL_CONFIG
local problems = {}

local function exists(name)
    local file = io.open(dir .. "/" .. name)
    if file then file:close() end
    return file ~= nil
end

-- One broken part must not take the others with it; Hyprland shows what is
-- wrong once all of them are loaded.
local function part(name, run)
    local ok, problem = pcall(run)
    if not ok then problems[#problems + 1] = "DynoShell, " .. name .. ": " .. tostring(problem) end
end

local function load(name)
    if exists(name) then part(name, function() dofile(dir .. "/" .. name) end) end
end

-- A key you bind in custom.lua does only that: the shortcut DynoShell has on
-- the same key goes, or one press would do both.
local shortcuts = {}
local names = { WIN = "SUPER", LOGO = "SUPER", MOD4 = "SUPER", META = "SUPER", CONTROL = "CTRL", MOD1 = "ALT", PAGE_UP = "PRIOR", PAGE_DOWN = "NEXT" }

for code = 10, 19 do names["CODE:" .. code] = tostring((code - 9) % 10) end

-- "shift + WIN+q" and "SUPER + SHIFT + Q" are the same key.
local function plain(keys)
    local words = {}
    for word in tostring(keys):upper():gsub("%s", ""):gmatch("[^+]+") do words[#words + 1] = names[word] or word end
    local key = table.remove(words) or ""
    table.sort(words)
    return table.concat(words, "+") .. ":" .. key
end

-- Runs `run` while `bound(keys, bind)` is told of every bind it makes. A submap
-- is left out: its keys do not get in the way of the ordinary ones.
local function watching(bound, run)
    local real = hl
    local submap = false

    hl = setmetatable({
        bind = function(keys, ...)
            local bind = real.bind(keys, ...)
            -- Nothing comes back for a key that Hyprland does not know.
            if bind and not submap then bound(keys, bind) end
            return bind
        end,
        define_submap = function(...)
            local before = submap
            submap = true
            local ok, problem = pcall(real.define_submap, ...)
            submap = before
            if not ok then error(problem, 0) end
        end,
    }, { __index = real })

    local ok, problem = pcall(run)
    hl = real
    if not ok then error(problem, 0) end
end

local function remember(keys, bind)
    local key = plain(keys)
    shortcuts[key] = shortcuts[key] or {}
    table.insert(shortcuts[key], { keys = keys, bind = bind })
end

-- Switched off and not removed: Hyprland 0.56 removes every bind on that key,
-- yours too, and all the number keys at once.
-- DYNOSHELL_YIELDED: DynoShell does not free these keys while it runs either
-- (FREE_LUA in Keybindings.js).
local function yield(keys)
    local key = plain(keys)
    for _, one in ipairs(shortcuts[key] or {}) do
        one.bind:set_enabled(false)
        DYNOSHELL_YIELDED[(one.keys:gsub("%s", ""):upper())] = true
        DYNOSHELL_YIELDED[(tostring(keys):gsub("%s", ""):upper())] = true
    end
    shortcuts[key] = nil
end

DYNOSHELL_YIELDED = {}

-- Screens ---------------------------------------------------------------------

part("screens", function()
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
end)

-- Look ------------------------------------------------------------------------

part("look", function()
    hl.config({
        general = {
            gaps_in = 5,
            gaps_out = 10,
            border_size = 1,
            col = { active_border = "rgba(ffffff59)", inactive_border = "rgba(ffffff1f)" },
            layout = "dwindle",
            resize_on_border = true,
        },
        decoration = {
            rounding = 14,
            rounding_power = 2.6,
            shadow = { enabled = true, range = 22, render_power = 3, color = "rgba(00000059)" },
            blur = { enabled = true, size = 6, passes = 2 },
        },
        dwindle = { preserve_split = true },
        -- DynoShell draws the wallpaper, or the program you chose does.
        misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0 },
    })
end)

part("motion", function()
    hl.curve("dynoshellOut", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })
    hl.animation({ leaf = "global", enabled = true, speed = 5, bezier = "dynoshellOut" })
    hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "dynoshellOut", style = "popin 88%" })
    hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "dynoshellOut", style = "popin 88%" })
    hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "dynoshellOut" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "dynoshellOut", style = "slide" })
end)

-- Windows ---------------------------------------------------------------------

part("windows", function()
    -- Dragging in some X11 apps opens a window without a name, which must not
    -- take the keyboard (from Hyprland's own example config).
    hl.window_rule({
        name = "dynoshell-xwayland-drag",
        match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
        no_focus = true,
    })
end)

-- What Settings keeps ---------------------------------------------------------

load("kept.lua")            -- the keyboard of the config from before
load("environment.lua")     -- Settings > Hyprland, Environment
load("monitors.lua")        -- Settings > Display
load("input.lua")           -- Settings > Keyboard, the languages
load("input-options.lua")   -- Settings > Keyboard, Mouse & Touchpad, Windows
if exists("keybinds.lua") then  -- the shortcuts
    part("keybinds.lua", function() watching(remember, function() dofile(dir .. "/keybinds.lua") end) end)
end
load("startup.lua")         -- Settings > Hyprland, Startup apps

-- keybinds.lua says DYNOSHELL_KEYS. Before DynoShell has written it for the
-- first time, or when it is broken, these two keep the computer usable.
if not DYNOSHELL_KEYS then
    part("first shortcuts", function()
        local terminal = [[for t in "$TERMINAL" xdg-terminal-exec ghostty kitty alacritty foot wezterm konsole ptyxis gnome-terminal kgx xfce4-terminal tilix terminator st urxvt xterm; do command -v "$t" >/dev/null 2>&1 && exec "$t"; done]]
        watching(remember, function()
            hl.bind("SUPER + Return", hl.dsp.exec_cmd(terminal), { description = "DynoShell: Open a terminal" })
            hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "DynoShell: Close" })
        end)
    end)
end

-- When Hyprland starts --------------------------------------------------------

part("start", function()
    hl.on("hyprland.start", function()
        hl.exec_cmd(DYNOSHELL_START or "qs -c dynoshell --no-duplicate")

        -- The window that asks for an administrator password. Turned off in
        -- Settings > Hyprland, Startup apps. The first one that is installed.
        if DYNOSHELL_ADMIN_WINDOW ~= false then
            hl.exec_cmd([[for d in /usr/lib /usr/libexec /usr/lib/*/libexec /run/current-system/sw/libexec; do for n in hyprpolkitagent/hyprpolkitagent hyprpolkitagent polkit-kde-authentication-agent-1 polkit-gnome/polkit-gnome-authentication-agent-1 polkit-gnome-authentication-agent-1 mate-polkit/polkit-mate-authentication-agent-1 polkit-mate-authentication-agent-1 xfce-polkit/xfce-polkit xfce-polkit; do [ -f "$d/$n" ] && [ -x "$d/$n" ] && exec "$d/$n"; done; done; command -v lxqt-policykit-agent >/dev/null && exec lxqt-policykit-agent; command -v lxpolkit >/dev/null && exec lxpolkit]])
        end
    end)
end)

-- Your own lines --------------------------------------------------------------

-- `require` and not `dofile`: Hyprland reloads by itself when the file changes.
if exists("custom.lua") then
    package.path = dir .. "/?.lua;" .. package.path
    part("custom.lua", function() watching(yield, function() require("custom") end) end)
end

if #problems > 0 then error(table.concat(problems, "\n"), 0) end
