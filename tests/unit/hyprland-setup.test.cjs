#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const load = require('./_load.cjs');

const m = load('components/data/HyprlandSetup.js');
const k = load('components/data/Keybindings.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
const same = (got, want) => assert.deepEqual(plain(got), want);
let cases = 0;
const check = (fn) => { fn(); cases++; };

// ---- the script's status ----
const status = (more) => m.parseStatus('main=/h/.config/hypr/hyprland.lua\nown=no\nwanted=no\nprovider=lua\nexplicit=\nnow=lua\nnvidia=yes\n' + (more || ''));
check(() => {
    const s = status();
    assert.equal(s.known, true);
    assert.equal(s.main, '/h/.config/hypr/hyprland.lua');
    assert.equal(s.nvidia, true);
    assert.equal(s.own, false);
});
check(() => assert.equal(m.parseStatus('').known, false));
check(() => assert.equal(m.parseStatus('nonsense\n=x\nknown=yes').known, false));
check(() => assert.equal(m.parseStatus('backup=/a=b').backup, '/a=b'));
// Every line the script says is read: the page's rescue command once named a script that was "undefined".
check(() => {
    const said = require('node:fs').readFileSync(require('node:path').join(__dirname, '../../scripts/hyprland-config.sh'), 'utf8')
        .split('\nstatus() {')[1].split('\n}')[0];
    const keys = [...new Set([...said.matchAll(/say "(\w+)=/g)].map((k) => k[1]))];
    assert.ok(keys.length > 10, String(keys));
    for (const key of keys) assert.ok(key in m.parseStatus(''), `parseStatus does not know ${key}`);
    assert.equal(status('script=/a b/hyprland-config.sh').script, '/a b/hyprland-config.sh');
});
check(() => assert.equal(m.stateOf(status()), 'other'));
check(() => assert.equal(m.stateOf(status('now=none')), 'none'));
check(() => assert.equal(m.stateOf(status('own=yes\nwanted=yes')), 'own'));
check(() => assert.equal(m.stateOf(status('own=yes\nwanted=yes\nprovider=conf')), 'next'));
check(() => assert.equal(m.stateOf(status('wanted=yes')), 'replaced'));
check(() => assert.equal(m.stateOf(status('explicit=/x.lua')), 'explicit'));
check(() => assert.ok(m.GUARD_SECONDS > m.ANSWER_SECONDS));

// ---- environment ----
check(() => same(m.parseEnvironment('[{"name":"A","value":"1"},{"name":"1X","value":""},{"name":"B","value":2},{"name":"A","value":"3","off":true,"dbus":true,"x":1},null]'),
    [{ name: 'A', value: '3', off: true, dbus: true }]));
check(() => same(m.parseEnvironment('broken'), []));
check(() => same(m.parseEnvironment('{"a":1}'), []));
check(() => same(m.parseEnvironment(JSON.stringify([{ name: 'A', value: 'x\ny' }])), []));
check(() => assert.equal(m.parseEnvironment(JSON.stringify(Array.from({ length: 300 }, (_, i) => ({ name: 'V' + i, value: '' })))).length, 100));
const two = [{ name: 'A', value: '1' }, { name: 'B', value: '2' }];
check(() => same(m.withVariable(two, { name: 'A', value: '9' }), [{ name: 'A', value: '9' }, two[1]]));
check(() => same(m.withVariable(two, { name: 'C', value: '9' }, 'A'), [{ name: 'C', value: '9' }, two[1]]));
check(() => same(m.withVariable(two, { name: 'C', value: '9' }), [...two, { name: 'C', value: '9' }]));
check(() => same(m.withoutVariable(two, 'A'), [two[1]]));
check(() => assert.equal(m.variableProblem('NEW_1', 'x y', two), ''));
check(() => assert.match(m.variableProblem('1A', '', two), /does not start with a digit/));
check(() => assert.match(m.variableProblem('A', '', two), /in the list already/));
check(() => assert.equal(m.variableProblem('A', '', two, 'A'), ''));
check(() => assert.match(m.variableProblem('C', 'a\nb', two), /cannot be used/));
check(() => assert.match(m.variableProblem('C', 'a'.repeat(2001), two), /too long/));
check(() => {
    const text = m.environmentLua([{ name: 'A', value: 'x "y"' }, { name: 'B', value: '1', off: true }, { name: 'C', value: '2', dbus: true }]);
    assert.ok(text.includes('set("A", "x \\"y\\"")\nset("C", "2", true)\n'));
    assert.ok(!text.includes('"B"'));
});
check(() => assert.equal(m.environmentLua([]).split('\n').length, 2));
check(() => same(m.missingNvidia([{ name: 'NVD_BACKEND', value: 'egl' }]).map((e) => e.name), ['LIBVA_DRIVER_NAME', '__GLX_VENDOR_LIBRARY_NAME']));

// ---- startup apps ----
check(() => same(m.parseStartup('[{"name":"Bar","command":" waybar ","on":true},{"command":"waybar"},{"command":""},{"command":"a\\nb"},{"command":"htop","terminal":true}]'),
    [{ name: 'Bar', command: 'waybar', on: true }, { name: 'htop', command: 'htop', on: false, terminal: true }]));
const apps = m.parseStartup('[{"name":"Bar","command":"waybar","on":true},{"name":"htop","command":"htop","terminal":true}]');
check(() => same(m.switchStartupApp(apps, 'htop', true).map((a) => a.on), [true, true]));
check(() => same(m.withoutStartupApp(apps, 'waybar').map((a) => a.command), ['htop']));
check(() => same(m.withStartupApp(apps, { name: 'Bar 2', command: 'waybar' }, true).map((a) => a.name), ['htop', 'Bar 2']));
check(() => {
    const text = m.startupLua(m.switchStartupApp(apps, 'htop', true), true, 'kitty');
    assert.ok(text.includes('hl.on("hyprland.start", function()\n    hl.exec_cmd("waybar")\n'));
    assert.ok(/hl\.exec_cmd\(".*kitty.*htop/.test(text));
    assert.ok(!text.includes('ADMIN'));
});
check(() => assert.ok(m.startupLua([], false, '').includes('DYNOSHELL_ADMIN_WINDOW = false')));
check(() => assert.ok(!m.startupLua([{ name: 'a', command: 'a', on: false }], true, '').includes('hl.on')));

// ---- what comes along ----
const monitors = JSON.stringify([
    { id: 0, name: 'DP-1', description: 'Dell U27 1', width: 2560, height: 1440, refreshRate: 143.97, x: 0, y: 0, scale: 1.25, transform: 0, disabled: false, availableModes: [], mirrorOf: 'none' },
    { id: 1, name: 'eDP-1', description: 'BOE', width: 1920, height: 1080, refreshRate: 60, x: 2048, y: 0, scale: 1, transform: 0, disabled: false, availableModes: [], mirrorOf: 'none' }]);
const old = (lua, answers) => '@@dynoshell home /h\n\n@@dynoshell file /h/.config/hypr/hyprland.lua\n' + lua + '\n\n@@dynoshell monitors\n' + monitors + '\n'
    + Object.entries(answers || {}).map(([k, v]) => '\n@@dynoshell option ' + k + '\n' + JSON.stringify(v) + '\n').join('') + '\n@@dynoshell end\n';
const source = `
hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1.25, vrr = 1 })
hl.monitor({ output = "HDMI-A-1", disabled = true })
hl.monitor({ output = "desc:Old Screen", mode = "preferred" })
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.config({ input = { kb_layout = "us", kb_options = "caps:escape", numlock_by_default = true } })
hl.on("hyprland.start", function() hl.exec_cmd("waybar") hl.exec_cmd("qs -c dynoshell") hl.exec_cmd("/usr/bin/nm-applet --indicator") end)`;
const none = { environment: '[]', startup: '[]', displays: '{}' };

check(() => {
    const got = m.takeOver(old(source, { kb_layout: { option: 'input:kb_layout', str: 'us,de', set: true }, kb_options: { str: 'caps:escape', set: true }, repeat_rate: { int: 25, set: false } }), none, true);
    same(JSON.parse(got.environment), [{ name: 'LIBVA_DRIVER_NAME', value: 'nvidia' }, { name: 'QT_QPA_PLATFORM', value: 'wayland' }]);
    same(JSON.parse(got.startup), [{ name: 'waybar', command: 'waybar', on: false }, { name: 'nm-applet', command: '/usr/bin/nm-applet --indicator', on: false }]);
    // the screens stay as they are now, and keep what the rules said besides
    same(JSON.parse(got.displays), {
        'DP-1': { mode: '2560x1440@143.97', position: '0x0', scale: 1.25, transform: 0, vrr: 1 },
        'HDMI-A-1': { disabled: true },
        'eDP-1': { mode: '1920x1080@60.00', position: '2048x0', scale: 1, transform: 0 },
    });
    assert.equal(got.layout, 'us,de');
    assert.equal(got.kept, '-- Written by DynoShell: the keyboard of the Hyprland config from before.\n'
        + 'hl.config({ input = { kb_options = "caps:escape", numlock_by_default = true } })\n');
    same(got.copied, { screens: 3, variables: 2, apps: 2, layout: 'us,de' });
    same(got.unread, ['The settings of the screen "Old Screen", which is not connected']);
});
// at the first start after an install the picture is DynoShell's already: only what the files say
check(() => {
    const got = m.takeOver(old(source, { kb_layout: { str: 'us', set: false } }), none, false);
    same(JSON.parse(got.displays), { 'DP-1': { mode: '2560x1440@144', position: '0x0', scale: 1.25, vrr: 1 }, 'HDMI-A-1': { disabled: true } });
    assert.equal(got.layout, '');
});
// no answer from Hyprland: the files count
check(() => assert.equal(m.takeOver(old(source), none, false).layout, 'us'));
// what DynoShell stores already stays
check(() => {
    const got = m.takeOver(old(source), {
        environment: '[{"name":"QT_QPA_PLATFORM","value":"mine"},{"name":"Z","value":"1"}]',
        startup: '[{"name":"Bar","command":"waybar","on":true}]',
        displays: '{"DP-1":{"scale":2},"DP-9":{"vrr":1}}' }, true);
    same(JSON.parse(got.environment).map((e) => e.name + '=' + e.value), ['LIBVA_DRIVER_NAME=nvidia', 'QT_QPA_PLATFORM=mine', 'Z=1']);
    same(JSON.parse(got.startup).map((a) => a.command + a.on), ['waybartrue', '/usr/bin/nm-applet --indicatorfalse']);
    assert.equal(JSON.parse(got.displays)['DP-1'].scale, 2);
    assert.equal(JSON.parse(got.displays)['DP-1'].mode, '2560x1440@143.97');
    same(JSON.parse(got.displays)['DP-9'], { vrr: 1 });
    same(got.copied, { screens: 4, variables: 2, apps: 1, layout: 'us' });
});
// a screen that is off in the config stays off; one named by its description; the rule for every screen
check(() => {
    const got = JSON.parse(m.takeOver(old('hl.monitor({ output = "eDP-1", disabled = true })\nhl.monitor({ output = "desc:Dell U27", vrr = 2 })'), none, true).displays);
    same(got['eDP-1'], { disabled: true });
    assert.equal(got['DP-1'].vrr, 2);
});
check(() => {
    const got = JSON.parse(m.takeOver(old('hl.monitor({ output = "", mode = "highrr", position = "auto", scale = 1.5 })'), none, false).displays);
    same(got, { 'DP-1': { mode: 'highrr', scale: 1.5 }, 'eDP-1': { mode: 'highrr', scale: 1.5 } });
});
check(() => {
    const got = m.takeOver('', none, true);
    same([got.environment, got.startup, got.displays, got.layout, got.unread], ['[]', '[]', '{}', '', []]);
    assert.ok(!got.kept.includes('hl.config'));
});
check(() => same(m.takeOver(old('hl.env("A-B", "x")'), none, true).unread, ['The variable A-B']));

// ---- what works from the start ----
check(() => {
    const got = m.startingShortcuts('{}');
    const all = JSON.parse(got.text);
    assert.equal(all.terminal, 'SUPER+Return');
    assert.equal(all.lock, 'SUPER+L');
    assert.equal(all.screenshot, 'Print');
    assert.equal(all['volume-up'], 'XF86AudioRaiseVolume');
    assert.equal(all['win-close'], 'SUPER+Q');
    assert.equal(all['win-main'], 'SUPER+M');
    same(got.added, all);
    assert.ok(Object.keys(all).length > 60);
});
// no two on the same keys
check(() => {
    const all = JSON.parse(m.startingShortcuts('{}').text);
    Object.keys(all).forEach((id) => {
        const others = Object.assign({}, all);
        delete others[id];
        assert.equal(k.conflictWith(others, id, all[id]), '', id);
    });
});
// what was set stays, and its keys are not taken
check(() => {
    const got = m.startingShortcuts('{"win-main":"SUPER+Return","dnd":"SUPER+L","spotlight":"ALT+space"}');
    const all = JSON.parse(got.text);
    assert.equal(all['win-main'], 'SUPER+Return');
    assert.equal(all.terminal, 'SUPER+T');
    assert.equal(all.lock, undefined);
    assert.equal(all.spotlight, 'ALT+space');
    assert.equal(got.added.spotlight, undefined);
    same(JSON.parse(m.withoutAdded(got.text, got.added)), { 'win-main': 'SUPER+Return', dnd: 'SUPER+L', spotlight: 'ALT+space' });
});
check(() => assert.equal(JSON.parse(m.startingGestures('{}')).gestureSwipe, 'workspace'));
check(() => assert.equal(m.startingGestures('{"gestureUp":"spotlight","gestureSwipe":"off"}'), '{"gestureUp":"spotlight","gestureSwipe":"off"}'));

// ---- what is remembered ----
check(() => same(m.parseRecord(''), { started: false, added: {}, copied: null, unread: [] }));
check(() => same(m.parseRecord('[1]'), { started: false, added: {}, copied: null, unread: [] }));
check(() => same(m.parseRecord(JSON.stringify({ started: true, added: { lock: 'SUPER+L', nonsense: 'x' }, copied: { screens: '2', layout: 'us' }, unread: ['a', 3] })),
    { started: true, added: { lock: 'SUPER+L' }, copied: { screens: 2, variables: 0, apps: 0, layout: 'us' }, unread: ['a'] }));
check(() => same(JSON.parse(m.withoutAdded('{"lock":"SUPER+L","dnd":"SUPER+N","screenshot":"Print"}', { lock: 'SUPER+L', screenshot: 'SUPER+S' })),
    { dnd: 'SUPER+N', screenshot: 'Print' }));
check(() => assert.equal(m.copiedWords(null), ''));
check(() => assert.equal(m.copiedWords({ screens: 0, variables: 0, apps: 0, layout: '' }), ''));
check(() => assert.equal(m.copiedWords({ screens: 1, variables: 0, apps: 0, layout: '' }), '1 screen'));
check(() => assert.equal(m.copiedWords({ screens: 2, variables: 5, apps: 1, layout: 'us,de' }), '2 screens, the keyboard layout (us, de), 5 variables and 1 login app'));

// What the two files do in Lua, loaded three times like after two reloads.
let lua = '';
for (const name of ['lua5.4', 'lua5.5', 'lua', 'luajit']) {
    try { execFileSync(name, ['-v'], { stdio: 'ignore' }); lua = name; break; } catch (e) { /* next */ }
}
if (lua === '') {
    console.log('hyprland-setup: no Lua here, so the files were not run');
} else {
    const run = (list) => execFileSync(lua, ['-'], { encoding: 'utf8', input: `
local env = { HOME = "/home/me", PATH = "/usr/bin", W = "$HOME" }
os.getenv = function(n) return env[n] end
hl = { env = function(n, v, dbus) env[n] = v if dbus then env["dbus " .. n] = v end end }
for _ = 1, 3 do
${m.environmentLua(m.cleanEnvironment(list))}
end
for n, v in pairs(env) do print(n .. "=" .. v) end` }).split('\n');
    const value = (list, name) => (run(list).find(l => l.startsWith(name + '=')) || '').slice(name.length + 1);
    const one = (name, text) => value([{ name, value: text }], name);

    check(() => assert.equal(one('A', '$HOME/bin:${PATH}x'), '/home/me/bin:/usr/binx'));
    check(() => assert.equal(one('PATH', '$HOME/bin:$PATH'), '/home/me/bin:/usr/bin'));
    check(() => assert.equal(one('PATH', '$PATH:/opt/x'), '/usr/bin:/opt/x'));
    check(() => assert.equal(one('PATH', '/a:$PATH:/b:$PATH'), '/a:/usr/bin:/b:'));
    check(() => assert.equal(one('A', '$NONE$A.'), '.'));
    check(() => assert.equal(one('A', '$W'), '$HOME'));
    check(() => assert.equal(one('A', 'a "b" \\ $$ 5$ %d %1 ${HOME ${1x}'), 'a "b" \\ $$ 5$ %d %1 ${HOME ${1x}'));
    check(() => assert.equal(value([{ name: 'A', value: 'x', dbus: true }], 'dbus A'), 'x'));
    check(() => assert.equal(value([{ name: 'A', value: 'x', off: true }], 'A'), ''));
    check(() => execFileSync(lua, ['-'], { input: `hl = { on = function(e, f) assert(e == "hyprland.start") f() end, exec_cmd = function(c) got = (got or "") .. c .. "|" end }
${m.startupLua([{ name: 'a', command: 'sh -c "a \\ b"', on: true }, { name: 'b', command: 'b', on: false }], false, '')}
assert(got == [[sh -c "a \\ b"|]], got) assert(DYNOSHELL_ADMIN_WINDOW == false)` }));
}

console.log(`hyprland-setup: ${cases} cases passed`);
