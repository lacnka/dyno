#!/usr/bin/env node
'use strict';

// Edge fade geometry (R57): where a scrolling view dissolves, and how far a
// keyboard selection scrolls to stay clear of the fade.
const assert = require('node:assert/strict');
const load = require('./_load.cjs');
const f = load('components/layout/EdgeFade.js');

let checks = 0;
const near = (a, b, msg) => { checks++; assert.ok(Math.abs(a - b) <= 1e-9, `${msg}: ${a} vs ${b}`); };
const eq = (a, b, msg) => { checks++; assert.equal(JSON.stringify(a), JSON.stringify(b), msg); };

// Content that fits: no fade anywhere.
eq(f.edges(300, 300, 0, 36), { start: 0, end: 0 }, 'fits exactly');
eq(f.edges(300.5, 300, 0, 36), { start: 0, end: 0 }, 'within a rounding pixel');
eq(f.overflows(302, 300), true, 'overflows');

// At the start only the far edge fades, fully.
eq(f.edges(1000, 300, 0, 36), { start: 0, end: 36 }, 'at the start');
// At the end only the near edge fades.
eq(f.edges(1000, 300, 700, 36), { start: 36, end: 0 }, 'at the end');
// The fade grows with the distance: 9 px scrolled = a quarter of the fade.
near(f.edges(1000, 300, 9, 36).start, 9, 'grows in');
near(f.edges(1000, 300, 691, 36).end, 9, 'grows out');
// Over-scroll (a bounce) is read as the end itself.
eq(f.edges(1000, 300, -20, 36), { start: 0, end: 36 }, 'bounce before the start');
eq(f.edges(1000, 300, 760, 36), { start: 36, end: 0 }, 'bounce past the end');
// A short view: each fade at most half of it.
near(f.edges(1000, 40, 500, 36).start, 20, 'half of a short view');
// Garbage in, no fade out.
eq(f.edges(NaN, 300, 0, 36), { start: 0, end: 0 }, 'NaN content');
near(f.fadeLength(10, 0, 300), 1, 'zero fade size is treated as 1 px');

// Mask stops: alpha 1 where shown, 1 - strength at a fading edge.
const s = f.stops(36, 0, 360, 0.96);
near(s[0].alpha, 0.04, 'faded start edge');
near(s[1].position, 0.1, 'start fade ends at 36/360');
near(s[2].position, 1, 'no end fade');
near(s[3].alpha, 1, 'end edge shown');
const both = f.stops(400, 400, 360, 1);
near(both[1].position, 0.5, 'start stop capped at the middle');
near(both[2].position, 0.5, 'end stop capped at the middle');
// Stops are always in order (Qt needs ascending positions).
for (const [a, b] of [[0, 0], [10, 0], [0, 10], [36, 36], [500, 500]]) {
    const st = f.stops(a, b, 200, 0.96);
    for (let i = 1; i < st.length; i++) { checks++; assert.ok(st[i].position >= st[i - 1].position, `ordered ${a},${b}`); }
}

// Keyboard selection: 40 px rows in a 300 px view of 2000 px, fade 36.
// Row 7 (280..320) at offset 0 is under the bottom fade: scroll to 56.
near(f.clearOffset(280, 320, 300, 0, 2000, 36), 56, 'down: clear of the bottom fade');
// Row 1 (40..80) at offset 30 sits under the top fade: scroll back to 4.
near(f.clearOffset(40, 80, 300, 30, 2000, 36), 4, 'up: clear of the top fade');
// The first row may touch the top (no fade there at offset 0).
near(f.clearOffset(0, 40, 300, 100, 2000, 36), 0, 'first row: to the very start');
// The last row may touch the bottom.
near(f.clearOffset(1960, 2000, 300, 0, 2000, 36), 1700, 'last row: to the very end');
// Already clear: nothing moves.
near(f.clearOffset(100, 140, 300, 0, 2000, 36), 0, 'clear stays put');
// Content that fits never scrolls.
near(f.clearOffset(200, 240, 300, 0, 260, 36), 0, 'fits: no scroll');
// Exhaustive: for every row and start offset the row ends up inside the
// view and outside both fades (or touching an end that has no fade).
for (let offset = 0; offset <= 1700; offset += 17) {
    for (let row = 0; row < 50; row++) {
        const a = row * 40, b = a + 40;
        const o = f.clearOffset(a, b, 300, offset, 2000, 36);
        const e = f.edges(2000, 300, o, 36);
        checks++;
        assert.ok(a - o >= e.start - 1e-9 && b - o <= 300 - e.end + 1e-9, `row ${row} from ${offset} -> ${o} fades ${e.start},${e.end}`);
    }
}

console.log(`EdgeFade tests passed (${checks} checks).`);
