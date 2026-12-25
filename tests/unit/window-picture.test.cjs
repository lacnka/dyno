#!/usr/bin/env node
'use strict';

// The shapes in the pictures of Settings > Windows (R70).

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/WindowPicture.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const points = (path) => path.slice(1, -1).split('L').map((p) => p.split(' ').map(Number));

check(() => assert.equal(m.outline(0, 0, 100, 60, 0, 2), 'M0 0H100V60H0Z'));
check(() => assert.equal(m.outline(0, 0, 0, 60, 4, 2), ''));

// Every point stays in the box, and the corners start at the radius.
for (const [r, power] of [[10, 2], [10, 1], [10, 4], [10, 10], [500, 2]]) {
    const all = points(m.outline(5, 5, 100, 60, r, power));
    check(() => assert.ok(all.every(([x, y]) => x >= 5 && x <= 105 && y >= 5 && y <= 65), `${r}/${power}`));
    check(() => assert.deepEqual(all[0], [105 - Math.min(r, 30), 5]));
}

// The middle of a corner: on the circle for 2, on the line for 1, nearer the corner for 4.
const middle = (power) => points(m.outline(0, 0, 100, 100, 20, power))[5];
check(() => assert.ok(Math.abs(Math.hypot(middle(2)[0] - 80, middle(2)[1] - 20) - 20) < 0.05));
check(() => assert.deepEqual(middle(1), [90, 10]));
check(() => assert.ok(middle(4)[0] > middle(2)[0] && middle(4)[1] < middle(2)[1]));

check(() => assert.deepEqual(plain(m.gradientLine(100, 40, 0)), { x1: 0, y1: 20, x2: 100, y2: 20 }));
check(() => { const l = m.gradientLine(100, 40, 90); assert.ok(Math.abs(l.y1) < 1e-9 && Math.abs(l.y2 - 40) < 1e-9 && Math.abs(l.x1 - 50) < 1e-9); });
check(() => { const l = m.gradientLine(100, 100, 45); assert.ok(Math.abs(l.x1) < 1e-9 && Math.abs(l.y2 - 100) < 1e-9); });
check(() => assert.equal(m.gradientLine(100, 40, undefined).x1, 0));

// The windows of a layout fill the screen without overlapping (scrolling runs past it).
for (const [layout, options] of [['dwindle', {}], ['dwindle', { ratio: 0.7 }], ['monocle', {}],
        ...['left', 'right', 'top', 'bottom', 'center'].map((side) => ['master', { side, size: 0.6 }])])
    check(() => {
        const area = m.tiles(layout, options).reduce((sum, t) => sum + t[2] * t[3], 0);
        assert.ok(Math.abs(area - 1) < 1e-9, `${layout} ${JSON.stringify(options)}: ${area}`);
    });
check(() => assert.deepEqual(plain(m.tiles('scrolling', { columnWidth: 0.5 })), [[0.25, 0, 0.5, 1], [-0.25, 0, 0.5, 1], [0.75, 0, 0.5, 1]]));

console.log(`ok   window-picture: ${cases} cases`);
