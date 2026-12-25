#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/TrayMenu.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.cleanLabel('<u>Q</u>uit'), 'Quit'));
check(() => assert.equal(m.cleanLabel('Open <u>S</u>ettings'), 'Open Settings'));
check(() => assert.equal(m.cleanLabel('Tom &amp; Jerry'), 'Tom & Jerry'));
check(() => assert.equal(m.cleanLabel('  Show  '), 'Show'));
check(() => assert.equal(m.cleanLabel(undefined), ''));
check(() => assert.equal(m.cleanLabel(null), ''));

check(() => assert.deepEqual(plain(m.placeMenu(100, 40, 240, 1920, 6)), { x: 100, y: 46 }));
// Near the right edge it moves left to stay inside.
check(() => assert.deepEqual(plain(m.placeMenu(1800, 40, 240, 1920, 6)), { x: 1672, y: 46 }));
// Never past the left margin.
check(() => assert.deepEqual(plain(m.placeMenu(-20, 40, 240, 1920, 6)), { x: 8, y: 46 }));
// A window narrower than the menu: the left margin wins.
check(() => assert.deepEqual(plain(m.placeMenu(50, 40, 240, 200, 6)), { x: 8, y: 46 }));
check(() => assert.deepEqual(plain(m.placeMenu(undefined, undefined, undefined, undefined, undefined)), { x: 8, y: 0 }));

check(() => assert.equal(m.markKind(0), ''));
check(() => assert.equal(m.markKind(1), 'check'));
check(() => assert.equal(m.markKind(2), 'radio'));
check(() => assert.equal(m.markKind(undefined), ''));

console.log(`ok   tray-menu: ${cases} cases`);
