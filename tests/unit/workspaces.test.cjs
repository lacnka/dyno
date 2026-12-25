#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/Workspaces.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.label(3, '3'), '3'));
check(() => assert.equal(m.label(12, '12'), '12'));
check(() => assert.equal(m.label(4, ''), '4'));
check(() => assert.equal(m.label(7, 'music'), 'mu'));
check(() => assert.equal(m.label(undefined, undefined), ''));

const ws = [
    { id: 3, name: '3', windows: 2 },
    { id: 1, name: '1', windows: 1 },
    { id: 2, name: '2', windows: 0 },
    { id: -98, name: 'special:magic', windows: 4 },
    { id: 5, name: '5', windows: 1 },
];
check(() => assert.deepEqual(plain(m.visibleWorkspaces(ws, 3)), [
    { id: 1, label: '1', active: false },
    { id: 3, label: '3', active: true },
    { id: 5, label: '5', active: false },
]));
// The focused workspace is empty: it is not shown and nothing is active.
check(() => assert.deepEqual(plain(m.visibleWorkspaces(ws, 2)).map(w => w.active), [false, false, false]));
check(() => assert.deepEqual(plain(m.visibleWorkspaces(undefined, 1)), []));
check(() => assert.deepEqual(plain(m.visibleWorkspaces([null, { id: 1, windows: 1 }], 1)), [{ id: 1, label: '1', active: true }]));

check(() => assert.equal(m.shouldShow([{}]), false));
check(() => assert.equal(m.shouldShow([{}, {}]), true));
check(() => assert.equal(m.shouldShow([]), false));
check(() => assert.equal(m.shouldShow(undefined), false));

check(() => assert.equal(m.badgeFor(1, 2, '2'), '2'));
check(() => assert.equal(m.badgeFor(2, 2, '2'), ''));
check(() => assert.equal(m.badgeFor(undefined, 2, '2'), ''));
check(() => assert.equal(m.badgeFor(NaN, 2, '2'), ''));
check(() => assert.equal(m.badgeFor(0, 2, '2'), '', 'the first answer after a start'));
check(() => assert.equal(m.badgeFor(2, -98, 'special:magic'), ''));
check(() => assert.equal(m.badgeFor(-98, 4, '4'), '4'));

// R53: a named workspace never shows half an emoji.
check(() => assert.equal(m.label(3, '🔥web'), '🔥w'));
check(() => assert.equal(m.label(3, '👨‍💻 code'), '👨‍💻 '));
check(() => assert.equal(m.label(3, '👍🏽ok'), '👍🏽o'));
check(() => assert.equal(m.label(3, '❤️x'), '❤️x'));
check(() => assert.equal(m.label(3, 'é'), 'é'));
check(() => assert.equal(m.label(3, 'web'), 'we'));
check(() => assert.equal(m.firstCharacters('', 2), ''));

console.log(`ok   workspaces: ${cases} cases`);
