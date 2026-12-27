#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/ControlCentreLayout.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
const ids = (list) => plain(list).map((x) => x.id).join(',');
let cases = 0;
const same = (a, b, note) => { assert.deepEqual(plain(a), b, note); cases++; };

// The usual lists, also for a text that means nothing.
same(ids(m.parts(m.DEFAULT_PARTS)), 'media,levels,connections,buttons');
same(ids(m.buttons(m.DEFAULT_BUTTONS)), 'dnd,caffeine,screenshot,recording,localsend,darkmode');
for (const bad of ['', ',,', 'nothing', undefined, null, 'constructor,__proto__'])
    same(ids(m.parts(bad)), m.DEFAULT_PARTS, String(bad));

// Order is kept; unknown and repeated names go.
same(ids(m.parts('buttons, media,buttons,foo')), 'buttons,media');
same(ids(m.buttons('lock')), 'lock');

const parts = m.parts('media,levels,buttons');
same(ids(m.others(parts, m.PARTS)), 'connections');
same(m.moved(parts, 'buttons', 0), 'buttons,media,levels');
same(m.moved(parts, 'media', 2), 'levels,buttons,media');
same(m.moved(parts, 'media', 99), 'levels,buttons,media');
same(m.moved(parts, 'media', -5), 'media,levels,buttons');
same(m.moved(parts, 'foo', 0), 'media,levels,buttons');
same(m.added(parts, 'connections', m.PARTS), 'media,levels,buttons,connections');
same(m.added(parts, 'media', m.PARTS), 'media,levels,buttons');
same(m.added(parts, 'foo', m.PARTS), 'media,levels,buttons');
same(m.removed(parts, 'levels'), 'media,buttons');
same(m.removed(m.parts('media'), 'media'), 'media', 'the last one stays');

// One row up to six, then two; a shorter last row is centred.
same(m.grid(1), { rows: 1, columns: 1 });
same(m.grid(6), { rows: 1, columns: 6 });
same(m.grid(7), { rows: 2, columns: 4 });
same(m.grid(10), { rows: 2, columns: 5 });
same(m.place(5, 6), { row: 0, column: 5, empty: 0 });
same(m.place(3, 7), { row: 0, column: 3, empty: 0 });
same(m.place(4, 7), { row: 1, column: 0, empty: 1 });
for (let n = 1; n <= m.BUTTONS.length; n++) {
    const seen = new Set();
    for (let i = 0; i < n; i++) {
        const p = m.place(i, n);
        assert.ok(p.row < m.grid(n).rows && p.column + p.empty < m.grid(n).columns + (p.empty ? 1 : 0));
        seen.add(p.row + ':' + p.column);
    }
    same(seen.size, n);
}

// The settings file starts with the same lists and takes every name.
const schema = plain(load('components/data/ConfigSchema.js').SCHEMA || []);
const entry = (key) => schema.find((e) => e.k === key);
same(entry('controlCentreParts').d, m.DEFAULT_PARTS);
same(entry('controlCentreButtons').d, m.DEFAULT_BUTTONS);
assert.match(m.write(m.BUTTONS), new RegExp(entry('controlCentreButtons').pattern));

for (const b of plain(m.BUTTONS))
    for (const icon of [b.icon, b.offIcon].filter(Boolean))
        assert.ok(fs.existsSync(path.join(__dirname, '../../assets/icons/control-centre', icon + '.svg')), icon);

console.log(`ControlCentreLayout tests passed (${cases} cases).`);
