#!/usr/bin/env node
'use strict';

// Where DynoShell's own window was, and the rule that opens it there (R71).

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/WindowMemory.js');

let count = 0;
const check = fn => { fn(); count++; };
const plain = v => JSON.parse(JSON.stringify(v));
const NORMAL = { width: 920, height: 660 }, SMALL = { width: 640, height: 420 }, SCREEN = { width: 1920, height: 1080 };
const rule = (memory, screen) => m.ruleLua('DynoShell Settings', memory, screen || SCREEN, NORMAL, SMALL);

for (const bad of ['', '{}', 'null', '[]', '5', '{"state":"odd"}'])
    check(() => assert.equal(m.parse(bad), null, bad));
check(() => assert.deepEqual(plain(m.parse('{"state":"floating","x":1.4,"y":2,"width":700,"height":500}')), { state: 'floating', floating: true, x: 1, y: 2, width: 700, height: 500 }));
check(() => assert.deepEqual(plain(m.parse('{"state":"tiled","x":1,"y":2,"width":70,"height":500}')), { state: 'tiled', floating: false }));

// The first time: floating, in the middle.
check(() => assert.equal(rule(null), 'hl.window_rule({ name = "dynoshell-window", match = { class = "^(org\\\\.quickshell)$", title = "^(DynoShell Settings)$" }'
    + ', float = true, size = { "920", "660" }, move = { "500", "210" }, maximize = false, fullscreen = false })'));

// Every shape says everything, because each call writes over the one before.
for (const state of ['floating', 'tiled', 'maximised', 'fullscreen']) {
    const line = rule(m.parse(JSON.stringify({ state, floating: state !== 'tiled', x: 10, y: 20, width: 800, height: 600 })));
    check(() => assert.equal(/float = (\w+)/.exec(line)[1], String(state !== 'tiled'), state));
    check(() => assert.equal(/maximize = (\w+)/.exec(line)[1], String(state === 'maximised'), state));
    check(() => assert.equal(/fullscreen = (\w+)/.exec(line)[1], String(state === 'fullscreen'), state));
    check(() => assert.match(line, /size = \{ "800", "600" \}, move = \{ "10", "20" \}/));
}

// On a smaller screen than the last time it is still all there.
check(() => assert.match(rule(m.parse('{"state":"floating","x":1500,"y":900,"width":1200,"height":900}'), { width: 1280, height: 720 }), /size = \{ "1200", "720" \}, move = \{ "80", "0" \}/));
check(() => assert.match(rule(null, { width: 600, height: 400 }), /size = \{ "600", "400" \}, move = \{ "0", "0" \}/));

// Remembering.
const screens = [{ x: 0, y: 0, width: 1920, height: 1080 }, { x: 1920, y: 100, width: 2560, height: 1440 }];
const seen = (more, before) => plain(m.parse(m.remember(before || null, Object.assign({ state: 'floating', floating: true, x: 2000, y: 300, width: 900, height: 700 }, more), screens)));
check(() => assert.deepEqual(seen({}), { state: 'floating', floating: true, x: 80, y: 200, width: 900, height: 700 }, 'from the corner of its own screen'));
check(() => assert.deepEqual(seen({ state: 'maximised' }, { x: 1, y: 2, width: 700, height: 500 }), { state: 'maximised', floating: true, x: 1, y: 2, width: 700, height: 500 }));
check(() => assert.deepEqual(seen({ state: 'tiled', floating: false }), { state: 'tiled', floating: false }));
check(() => assert.equal(m.parse(m.remember(null, { state: 'floating', floating: true, x: 9999, y: 0, width: 900, height: 700 }, screens)).x, 9999));

console.log(`ok   window-memory: ${count} cases`);
