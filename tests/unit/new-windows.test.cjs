#!/usr/bin/env node
'use strict';

// How new windows open (R71): the choice for all of them, its rule, and the
// list of apps that can have another.

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const n = load('components/data/NewWindows.js');
const s = load('components/data/InputSettings.js');

let count = 0;
const check = fn => { fn(); count++; };
const plain = v => JSON.parse(JSON.stringify(v));

// What is kept ----------------------------------------------------------------
for (const bad of [undefined, null, 5, [], {}, { mode: '' }, { mode: 'tile' }, { mode: 'constructor' }])
    check(() => assert.equal(n.clean(bad), undefined, JSON.stringify(bad)));
check(() => assert.deepEqual(plain(n.clean({ mode: 'float', size: '65', more: 1 })), { mode: 'float', size: '65' }));
check(() => assert.deepEqual(plain(n.clean({ mode: 'float', size: '66' })), { mode: 'float' }));
check(() => assert.deepEqual(plain(n.clean({ mode: 'maximize', size: '65' })), { mode: 'maximize' }, 'only a floating window has a size'));

// The rule ----------------------------------------------------------------------
check(() => assert.deepEqual(plain(n.lua(undefined)), []));
const one = block => plain(n.lua(block))[0];
check(() => assert.equal(one({ mode: 'maximize' }),
    'hl.window_rule({ name = "dynoshell-new-windows", match = { class = "negative:^(org\\\\.quickshell)$", float = false }, maximize = true })'));
check(() => assert.match(one({ mode: 'float' }), /float = true, move = \{ "max\(8,min\(cursor_x-window_w\/2,monitor_w-window_w-8\)\)", "max\(56,min\(cursor_y-window_h\/2,monitor_h-window_h-8\)\)" \}/));
check(() => assert.match(one({ mode: 'float', size: '80' }), /size = \{ "monitor_w\*0\.8", "monitor_h\*0\.8" \}, move = /));

// Before the rules for single apps, which then say what they do not want -------
{
    const values = plain(s.parse(JSON.stringify({ opening: { mode: 'maximize' }, windowRules: [{ match: { app: 'mpv' }, set: { mode: 'float' } }] })));
    const lines = plain(s.windowLua(values, null, {}));
    const all = lines.findIndex(l => l.includes('dynoshell-new-windows'));
    const app = lines.findIndex(l => l.includes('"^(mpv)$"'));
    check(() => assert.ok(all >= 0 && app > all, lines.join('\n')));
    check(() => assert.match(lines[app], /float = true, maximize = false, fullscreen = false/));
    check(() => assert.equal(plain(s.parse(s.serialize(values))).opening.mode, 'maximize'));

    const without = plain(s.withBlock(values, 'opening', { mode: '' }));
    check(() => assert.equal(without.opening, undefined));
    check(() => assert.ok(s.needsReload(values, without), 'a rule only leaves with a reload'));
    check(() => assert.ok(s.needsReload(without, values), 'it has to stand before the ones for single apps'));
    check(() => assert.ok(!s.needsReload(plain(s.withBlock(without, 'windowRules', [])), plain(s.withBlock(plain(s.withBlock(without, 'windowRules', [])), 'opening', { mode: 'float' })))));
}

// The apps ----------------------------------------------------------------------
check(() => assert.equal(n.classOf({ id: 'code.desktop', startupClass: 'Code' }), 'Code|code'));
check(() => assert.equal(n.classOf({ id: 'org.gnome.Nautilus', startupClass: 'org.gnome.Nautilus' }), 'org.gnome.Nautilus'));
check(() => assert.equal(n.classOf({ id: 'a"b' }), ''));
console.log(`ok   new-windows: ${count} cases`);
