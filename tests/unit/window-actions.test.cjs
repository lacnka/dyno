#!/usr/bin/env node
'use strict';

// What can be done with one window (R71): reading `hyprctl -j`, the Lua for
// each action, the pill's icons and dots.

const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const load = require('./_load.cjs');

const a = load('components/data/WindowActions.js');
const w = load('components/data/WindowShortcuts.js');

let count = 0;
const check = fn => { fn(); count++; };
const plain = v => JSON.parse(JSON.stringify(v));

// Addresses: only what Hyprland writes, in each of its spellings --------------
for (const [text, out] of [
    ['0x55d1a2', '0x55d1a2'], ['55d1a2', '0x55d1a2'], ['address:0x55D1A2', '0x55d1a2'],
    ['', ''], [null, ''], [undefined, ''], ['0x', ''], ['0x1") os.execute("x', ''], ['zz', ''], ['12345678901234567', '']
]) check(() => assert.equal(a.address(text), out, String(text)));

// Reading ---------------------------------------------------------------------
const client = (address, more) => Object.assign({
    address, mapped: true, hidden: false, at: [10, 40], size: [800, 600], workspace: { id: 1, name: '1' }, floating: false,
    class: 'foot', title: 'Terminal', initialClass: 'foot', pinned: false, fullscreen: 0, tags: [], focusHistoryID: 0
}, more);

const list = plain(a.windows(JSON.stringify([
    client('0x3', { focusHistoryID: 2, workspace: { id: -98, name: 'special:hidden' }, class: 'firefox' }),
    client('0x1', { focusHistoryID: 0, fullscreen: 1, tags: ['dynoshell-bar-32', 'mine*'] }),
    client('0x2', { focusHistoryID: 1, floating: true }),
    client('0x4', { focusHistoryID: -1, workspace: { id: -98, name: 'special:hidden' } }),
    client('0x5', { mapped: false }), { address: 'nonsense' }, null, 5
])));

check(() => assert.deepEqual(list.map(v => v.address), ['0x1', '0x2', '0x3', '0x4']));
check(() => assert.equal(list[0].bar, 32));
check(() => assert.equal(list[1].bar, 0));
check(() => assert.deepEqual(list.map(v => v.state), ['maximised', 'floating', 'tiled', 'tiled']));
check(() => assert.deepEqual(plain(a.minimised(list)).map(v => v.address), ['0x3', '0x4']));
check(() => assert.equal(a.byAddress(list, '2').address, '0x2'));
check(() => assert.equal(a.byAddress(list, ''), null));
check(() => assert.equal(a.byAddress(list, '0x9'), null));
for (const bad of ['', 'null', '{}', '[', undefined])
    check(() => assert.deepEqual(plain(a.windows(bad)), []));

check(() => assert.equal(a.stateOf({ fullscreen: 2, floating: true }), 'fullscreen'));
check(() => assert.equal(a.stateOf({ fullscreen: true }), 'fullscreen'));
check(() => assert.equal(a.stateOf({ fullscreen: 3 }), 'fullscreen'));

// The active one: none on an empty workspace, though Hyprland still remembers
// the last one that had the focus.
check(() => assert.equal(a.active(list, { id: 1, name: '1' }).address, '0x1'));
check(() => assert.equal(a.active(list, { id: 2, name: '2' }), null));
check(() => assert.equal(a.active(list, null), null));
check(() => assert.equal(a.active([], { id: 1, name: '1' }), null));
check(() => assert.equal(a.active(plain(a.windows(JSON.stringify([client('0x1', { workspace: { id: -97, name: 'special:notes' } })]))), { id: 2, name: '2' }).address, '0x1', 'a scratchpad is shown over the workspace'));
check(() => assert.equal(a.active(plain(a.windows(JSON.stringify([client('0x1', { workspace: { id: -98, name: 'special:hidden' } })]))), { id: 2, name: '2' }), null, 'a hidden window is not active'));

check(() => assert.equal(a.layoutOf('[{"id":1,"tiledLayout":"master"},{"id":2}]', 1), 'master'));
check(() => assert.equal(a.layoutOf('[{"id":1,"tiledLayout":"master"},{"id":2}]', 2), ''));
check(() => assert.equal(a.layoutOf('', 1), ''));

// The Lua ----------------------------------------------------------------------
const simple = ['close', 'minimise', 'restore', 'focus', 'front', 'tiled', 'floating', 'maximised', 'fullscreen', 'unfullscreen', 'maximise', 'pin', 'unpin', 'screen:next']
    .concat(plain(a.PLACES).map(p => 'place:' + p.id), Array.from({ length: 10 }, (_, i) => 'workspace:' + (i + 1)));

for (const what of simple) {
    check(() => assert.match(a.lua('0x1', what), /^local w = hl\.get_window\("address:0x1"\) if not w then return end hl\.|^local w = /, what));
    check(() => assert.equal(a.lua('nope', what), '', what + ' without a window'));
    check(() => assert.ok(!/undefined|null|NaN/.test(a.lua('0x1', what)), what));
}

for (const bad of ['', 'x', 'place:', 'place:nowhere', 'workspace:0', 'workspace:11', 'workspace:1 })', 'constructor'])
    check(() => assert.equal(a.lua('0x1', bad), '', bad));

// Each states what it wants, so doing it twice changes nothing the second time.
for (const what of simple.filter(v => v !== 'maximise'))
    check(() => assert.ok(!/toggle/.test(a.lua('0x1', what)), what));
check(() => assert.match(a.lua('0x1', 'minimise'), /workspace = "special:hidden", follow = false/));
check(() => assert.ok(a.lua('0x1', 'minimise').includes(w.HIDDEN)));

// Real Lua, when there is an interpreter.
let lua = '';
for (const name of ['lua5.4', 'lua5.5', 'lua', 'luajit']) {
    try { execFileSync(name, ['-v'], { stdio: 'ignore' }); lua = name; break; } catch (e) { /* next */ }
}

if (lua !== '') {
    // A window that is fullscreen or not, with or without a title bar.
    const run = (code, win) => JSON.parse(execFileSync(lua, ['-'], { encoding: 'utf8', input: `
local out = {}
local w = { fullscreen = ${win.fullscreen || 0}, pinned = ${win.pinned === true}, floating = true, tags = { ${(win.tags || []).map(t => JSON.stringify(t)).join(', ')} } }
local mon = { x = 0, y = 0, width = 2000, height = 1000, scale = 1, transform = 0, reserved = { left = 0, top = 40, right = 0, bottom = 0 } }
w.monitor = mon
hl = {
  get_window = function() return w end, get_active_window = function() return w end, get_active_workspace = function() return { id = 3, name = "3", special = false } end,
  get_config = function(k) if k == "general.border_size" then return 0 end return { top = 0, left = 0, right = 0, bottom = 0 } end,
  dispatch = function(d) out[#out + 1] = d end,
  workspace_rule = function(r) out[#out + 1] = "rule " .. r.workspace .. " " .. r.layout end,
}
local function named(name) return function(t) local n = name for _, k in ipairs({ "x", "y", "internal", "action", "workspace" }) do if type(t) == "table" and t[k] ~= nil and type(t[k]) ~= "table" then n = n .. " " .. k .. "=" .. tostring(t[k]):gsub("%.0$", "") end end return n end end
hl.dsp = { focus = named("focus"), window = setmetatable({}, { __index = function(_, k) return named(k) end }) }
local function go() ${code} end
go()
for i, v in ipairs(out) do out[i] = '"' .. v:gsub('"', "'") .. '"' end
print("[" .. table.concat(out, ",") .. "]")
` }));

    for (const what of simple)
        check(() => assert.ok(run(a.lua('0x1', what), { pinned: what === 'unpin' }).length > 0, what));

    check(() => assert.deepEqual(run(a.lua('0x1', 'unpin'), {}), [], 'not on top: nothing to do'));
    check(() => assert.deepEqual(run(a.lua('0x1', 'maximise'), { fullscreen: 0 }), ['fullscreen_state internal=1 action=set']));
    check(() => assert.deepEqual(run(a.lua('0x1', 'maximise'), { fullscreen: 1 }), ['fullscreen_state internal=0 action=set']));

    // A title bar above the window gets its own room.
    const last = what => run(a.lua('0x1', what), { tags: [] }).slice(-2);
    const barred = run(a.lua('0x1', 'place:left'), { tags: ['other', 'dynoshell-bar-32'] }).slice(-2);
    const bare = last('place:left');
    const num = (line, key) => Number(new RegExp(key + '=(-?[0-9.]+)').exec(line)[1]);
    check(() => assert.equal(num(bare[0], 'y') - num(barred[0], 'y'), 32));
    check(() => assert.equal(num(barred[1], 'y') - num(bare[1], 'y'), 32));
    check(() => assert.equal(num(barred[1], 'x'), num(bare[1], 'x')));
    check(() => assert.deepEqual(run(a.layoutLua('master'), {}), ['rule 3 master']));
}

check(() => assert.equal(a.layoutLua('grid'), ''));
check(() => assert.equal(a.layoutLabel('monocle'), 'Monocle'));
check(() => assert.equal(a.layoutLabel('hy3'), 'Hy3'));
check(() => assert.equal(a.layoutLabel(''), ''));
check(() => assert.equal(a.modeLabel('tiled'), 'Follow the layout'));
check(() => assert.equal(a.modeLabel('no'), ''));

// The pill: three icons, the rest dots, all icons once it is open ---------------
const many = n => Array.from({ length: n }, (_, i) => ({ address: '0x' + (i + 1).toString(16), app: 'a' + i, title: '' }));
const dots = items => plain(items).map(i => (i.dot ? '.' : 'i')).join('');
check(() => assert.equal(dots(a.closedItems(many(0))), ''));
check(() => assert.equal(dots(a.closedItems(many(3))), 'iii'));
check(() => assert.equal(dots(a.closedItems(many(5))), 'iii..'));
check(() => assert.equal(dots(a.closedItems(many(30))), 'iii....'));
check(() => assert.equal(dots(a.pillItems(many(6), true)), 'iiiiii'));

console.log(`ok   window-actions: ${count} cases${lua === '' ? ' (no Lua interpreter, so the Lua was not run)' : ''}`);
