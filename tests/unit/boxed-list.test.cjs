#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/BoxedList.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const s = (y, h) => ({ kind: 'section', y, height: h });
const r = (y, h) => ({ kind: 'row', y, height: h });
const p = (y, h) => ({ kind: 'plain', y, height: h });

// Two sections, two cards; lines only between rows of a card.
check(() => assert.deepEqual(plain(m.layout([s(0, 30), r(30, 50), r(80, 50), s(130, 30), r(160, 50)])), {
    cards: [{ y: 30, height: 100 }, { y: 160, height: 50 }],
    lines: [80],
}));
// Hidden items (height 0) are skipped and do not split a card.
check(() => assert.deepEqual(plain(m.layout([s(0, 30), r(30, 50), r(80, 0), r(80, 50)])), {
    cards: [{ y: 30, height: 100 }], lines: [80],
}));
// A group's rows each count as a row.
check(() => assert.deepEqual(plain(m.layout([s(0, 30), { kind: 'group', y: 30, height: 120, rows: [{ y: 30, height: 60 }, { y: 90, height: 60 }] }])), {
    cards: [{ y: 30, height: 120 }], lines: [90],
}));
// A group with no rows counts as one row.
check(() => assert.deepEqual(plain(m.layout([{ kind: 'group', y: 0, height: 40, rows: [] }])), {
    cards: [{ y: 0, height: 40 }], lines: [],
}));
// A note between rows ends the card.
check(() => assert.deepEqual(plain(m.layout([r(0, 50), p(50, 20), r(70, 50)])), {
    cards: [{ y: 0, height: 50 }, { y: 70, height: 50 }], lines: [],
}));
// Spacing between rows stays inside the card; the line sits halfway in the gap.
check(() => assert.deepEqual(plain(m.layout([r(0, 50), r(58, 50)])), {
    cards: [{ y: 0, height: 108 }], lines: [54],
}));
check(() => assert.deepEqual(plain(m.layout([])), { cards: [], lines: [] }));
check(() => assert.deepEqual(plain(m.layout(undefined)), { cards: [], lines: [] }));
check(() => assert.deepEqual(plain(m.layout([s(0, 30)])), { cards: [], lines: [] }));
check(() => assert.deepEqual(plain(m.layout([null, r(0, 50)])), { cards: [{ y: 0, height: 50 }], lines: [] }));

console.log(`ok   boxed-list: ${cases} cases`);
