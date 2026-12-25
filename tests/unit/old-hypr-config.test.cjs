#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/OldHyprConfig.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };
const lua = (text) => plain(m.read([{ path: '/h/.config/hypr/hyprland.lua', text }], '/h'));
const conf = (text) => plain(m.read([{ path: '/h/.config/hypr/hyprland.conf', text }], '/h'));

// the script's answer
const answer = `@@dynoshell home /h

@@dynoshell file /h/.config/hypr/hyprland.lua
hl.env("A", "1")
-- @@dynoshell file is only a comment here

@@dynoshell file /h/x.conf
env = B,2

@@dynoshell monitors
[{"name": "DP-1"}]

@@dynoshell option kb_layout
{"option": "input:kb_layout", "str": "de", "set": true }

@@dynoshell end
`;
check(() => {
    const s = plain(m.sections(answer));
    assert.equal(s.home, '/h');
    assert.deepEqual(s.files.map(f => f.path), ['/h/.config/hypr/hyprland.lua', '/h/x.conf']);
    assert.match(s.files[0].text, /only a comment/);
    assert.equal(JSON.parse(s.answers.monitors)[0].name, 'DP-1');
    assert.equal(JSON.parse(s.answers['option kb_layout']).str, 'de');
    assert.equal(s.answers.end, undefined);
});
check(() => assert.deepEqual(plain(m.sections('')), { home: '', files: [], answers: {} }));

// Lua: variables
check(() => assert.deepEqual(lua('hl.env("A", "1") hl.env(\'B\', 2)\nhl.env("C", [[x y]])').environment,
    [{ name: 'A', value: '1' }, { name: 'B', value: '2' }, { name: 'C', value: 'x y' }]));
check(() => assert.deepEqual(lua('-- hl.env("A", "1")\n--[[ hl.env("B", "1")\nhl.env("C", "1") ]]\nhl.env("D", "a--b")').environment, [{ name: 'D', value: 'a--b' }]));
check(() => assert.deepEqual(lua('local theme = "Bibata"\nlocal size <const> = 24\nhl.env("XCURSOR_THEME", theme)\nhl.env("P", os.getenv("HOME") .. "/bin/" .. theme)').environment,
    [{ name: 'XCURSOR_THEME', value: 'Bibata' }, { name: 'P', value: '/h/bin/Bibata' }]));
check(() => assert.deepEqual(lua('hl.env("A", "1", true) hl.env("A", "2")').environment, [{ name: 'A', value: '2' }]));
check(() => assert.deepEqual(lua('hl.env("A", "1", true)').environment, [{ name: 'A', value: '1', dbus: true }]));
check(() => assert.deepEqual(lua('hl.env("A", "say \\"hi\\"\\\\ \\65")').environment[0].value, 'say "hi"\\ A'));
check(() => {
    const got = lua('local env = { LIBVA_DRIVER_NAME = "nvidia", ["__GLX_VENDOR_LIBRARY_NAME"] = "nvidia" }\nfor k, v in pairs(env) do\n  if v then hl.env(k, v) end\nend\nhl.env("Z", "9")');
    assert.deepEqual(got.environment, [{ name: 'LIBVA_DRIVER_NAME', value: 'nvidia' }, { name: '__GLX_VENDOR_LIBRARY_NAME', value: 'nvidia' }, { name: 'Z', value: '9' }]);
});
check(() => {
    const got = lua('hl.env("PATH", os.getenv("PATH") .. ":/x")\nhl.env("A", pick())\nhl.env("B", os.getenv("C") or "d")');
    assert.deepEqual(got.environment, [{ name: 'PATH', value: '$PATH:/x' }]);
    assert.deepEqual(got.unread, ['hl.env("A", pick())', 'hl.env("B", os.getenv("C") or "d")']);
});

// Lua: what starts
check(() => assert.deepEqual(lua(`
local terminal = "kitty"
hl.on("hyprland.start", function ()
    hl.exec_cmd("waybar")
    hl.exec_cmd(terminal .. " --hold")
    hl.exec_cmd("waybar")
    -- hl.exec_cmd("off")
end)
hl.exec_cmd("each-reload")
hl.bind("SUPER + Q", function() hl.exec_cmd("no") end)
hl.bind("SUPER + W", hl.dsp.exec_cmd("no2"))
hl.on("window.open", function() hl.exec_cmd("no3") end)
hl.timer(function() hl.exec_cmd("no4") end, { timeout = 5 })
`).commands, ['waybar', 'kitty --hold', 'each-reload']));
check(() => assert.deepEqual(lua('local apps = {\n  "waybar", -- the bar\n  "nm-applet --indicator",\n}\nhl.on("hyprland.start", function() for _, a in ipairs(apps) do hl.exec_cmd(a) end end)').commands, ['waybar', 'nm-applet --indicator']));
check(() => assert.deepEqual(lua('local function start()\n  hl.exec_cmd("a b")\nend\nhl.on("hyprland.start", start)').commands, ['a b']));
check(() => assert.deepEqual(lua('hl.on("hyprland.start", function() hl.exec_cmd("sleep 1; swww-daemon") end)').commands, ['sleep 1; swww-daemon']));

// Lua: names from another file
check(() => {
    const got = plain(m.read([{ path: '/h/a.lua', text: 'local p = { bar = "waybar" }\nreturn p' }, { path: '/h/b.lua', text: 'hl.exec_cmd(p.bar)' }], '/h'));
    assert.deepEqual(got.commands, ['waybar']);
});

// Lua: screens and keyboard
check(() => assert.deepEqual(lua(`hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.monitor({ output = "HDMI-A-1", mode = "2560x1440@144", position = "1920x0", scale = "1.25", transform = 1, vrr = 1, bitdepth = 10, mirror = "" })
hl.monitor { output = "eDP-1", disabled = true }
hl.monitor({ output = "desc:Dell U2723QE", mode = "highres", scale = 2 })`).screens, [
    { output: '', rule: { mode: 'preferred', position: 'auto' } },
    { output: 'HDMI-A-1', rule: { mode: '2560x1440@144', position: '1920x0', scale: 1.25, transform: 1, vrr: 1, bitdepth: 10, mirror: '' } },
    { output: 'eDP-1', rule: { disabled: true } },
    { output: 'desc:Dell U2723QE', rule: { mode: 'highres', scale: 2 } },
]));
check(() => assert.deepEqual(lua('hl.config({ input = { kb_layout = "us,de", kb_variant = ",nodeadkeys", kb_options = "caps:escape", numlock_by_default = true, repeat_rate = 40 } })').keyboard,
    { kb_layout: 'us,de', kb_variant: ',nodeadkeys', kb_options: 'caps:escape', numlock_by_default: true, repeat_rate: 40 }));
check(() => assert.deepEqual(lua('hl.config({\n  input = {\n    kb_layout  = "us",\n    kb_model   = "",\n  },\n})').keyboard, { kb_layout: 'us', kb_model: '' }));

// a file that is cut off (Hyprland does not load it either) is read to its end
check(() => assert.deepEqual(lua('hl.env("A').environment, []));
check(() => assert.deepEqual(lua('hl.on("hyprland.start", function() hl.exec_cmd("a"').commands, []));
check(() => assert.deepEqual(lua('--[[ never closed\nhl.env("A", "1")').environment, []));

// hyprland.conf
const old = conf(`
$terminal = kitty
$bar = waybar -c ~/x # the bar
monitor=,preferred,auto,1
monitor = DP-1, 1920x1080@144, 0x0, 1.5, transform, 1, vrr, 1, bitdepth, 10
monitor = eDP-1, disable
env = LIBVA_DRIVER_NAME,nvidia
env = GDK_BACKEND,wayland,x11,*
envd = A,b
#env = OFF,1
env = PATH,$HOME/bin:$PATH
exec-once = $bar
exec-once = [workspace 2 silent] $terminal
exec = echo ##1
input {
    kb_layout = us,id
    touchpad {
        kb_layout = no
    }
    numlock_by_default = true
}
input:kb_options = grp:win_space_toggle
general { }
monitorv2 {
  output = HDMI-A-1
  mode = 3840x2160@60
  position = auto
  scale = 2
}
bind = SUPER, Q, exec, no
`);
check(() => assert.deepEqual(old.environment, [{ name: 'LIBVA_DRIVER_NAME', value: 'nvidia' }, { name: 'GDK_BACKEND', value: 'wayland,x11,*' }, { name: 'A', value: 'b', dbus: true }, { name: 'PATH', value: '/h/bin:$PATH' }]));
check(() => assert.deepEqual(old.commands, ['waybar -c ~/x', 'kitty', 'echo #1']));
check(() => assert.deepEqual(old.screens, [
    { output: '', rule: { mode: 'preferred', position: 'auto', scale: 1 } },
    { output: 'DP-1', rule: { mode: '1920x1080@144', position: '0x0', scale: 1.5, transform: 1, vrr: 1, bitdepth: 10 } },
    { output: 'eDP-1', rule: { disabled: true } },
    { output: 'HDMI-A-1', rule: { mode: '3840x2160@60', position: 'auto', scale: 2 } },
]));
check(() => assert.deepEqual(old.keyboard, { kb_layout: 'us,id', numlock_by_default: 'true', kb_options: 'grp:win_space_toggle' }));

console.log(`old-hypr-config: ${cases} cases passed`);
