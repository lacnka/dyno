#!/usr/bin/env node
'use strict';

// The tabs of a Settings page on more than one line (R70).

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/layout/TabLines.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.deepEqual(plain(m.lines([50, 50, 50], 2, 154)), [3]));
check(() => assert.deepEqual(plain(m.lines([50, 50, 50], 2, 150)), [2, 1]));
check(() => assert.deepEqual(plain(m.lines([], 2, 150)), []));
check(() => assert.deepEqual(plain(m.lines([500, 20], 2, 150)), [1, 1], 'a tab wider than the room stands alone'));

// Fits: exactly its own width, on one line.
check(() => assert.equal(m.balanced([50, 50, 50], 2, 400), 154));
check(() => assert.equal(m.balanced([], 2, 400), 0));

// Does not fit: no more lines than needed, and about the same length each.
const fifteen = [60, 72, 110, 48, 66, 74, 86, 70, 112, 140, 96, 88, 70, 80, 64];
for (const room of [300, 420, 560, 700]) {
    const width = m.balanced(fifteen, 2, room);
    const counts = plain(m.lines(fifteen, 2, width));
    check(() => assert.ok(width <= room, `${width} in ${room}`));
    check(() => assert.equal(counts.length, m.lines(fifteen, 2, room).length));
    check(() => assert.equal(counts.reduce((a, b) => a + b, 0), fifteen.length));
    // One pixel less would need one more line.
    check(() => assert.ok(m.lines(fifteen, 2, width - 1).length > counts.length));
}

// The space beside the words: all of it where the tabs fit, and no less than it takes to save a line.
check(() => assert.equal(m.padding([40, 40, 40], 2, 400, 28, 16), 28));
check(() => assert.equal(m.padding([], 2, 400, 28, 16), 28));
check(() => assert.equal(m.padding([40, 40, 40], 2, 120 + 4 + 3 * 20, 28, 16), 20, 'one line, exactly full'));
check(() => assert.equal(m.padding([40, 40, 40], 2, 120 + 4 + 3 * 16, 28, 16), 16));
check(() => assert.equal(m.padding([40, 40, 40], 2, 120 + 4 + 3 * 16 - 1, 28, 16), 28, 'two lines anyway: the full space'));
for (const room of [200, 260, 300, 420, 560, 700, 1600]) {
    const wide = (space) => fifteen.map((w) => w - 28 + space);
    const space = m.padding(wide(0), 2, room, 28, 16);
    const count = (s) => m.lines(wide(s), 2, room).length;
    check(() => assert.ok(space >= 16 && space <= 28, `${space} in ${room}`));
    check(() => assert.equal(count(space), count(16), 'as few lines as the narrowest tabs need'));
    check(() => assert.ok(space === 28 || count(space + 1) > count(16), 'and no narrower than that takes'));
}

console.log(`ok   tab-lines: ${cases} cases`);
