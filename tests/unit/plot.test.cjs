#!/usr/bin/env node
'use strict';

// Plot geometry: polar points, gauges, clock hands and nice ticks.
const assert = require('node:assert/strict');
const load = require('./_load.cjs');
const p = load('components/layout/Plot.js');

let checks = 0;
const near = (a, b, tol, msg) => { checks++; assert.ok(Math.abs(a - b) <= tol, `${msg}: ${a} vs ${b}`); };
const eq = (a, b, msg) => { checks++; assert.equal(JSON.stringify(a), JSON.stringify(b), msg); };

// 0 degrees is twelve o'clock, 90 is three o'clock (screen y down).
const top = p.polar(50, 50, 10, 0);
near(top.x, 50, 1e-9, 'top x'); near(top.y, 40, 1e-9, 'top y');
const right = p.polar(50, 50, 10, 90);
near(right.x, 60, 1e-9, 'right x'); near(right.y, 50, 1e-9, 'right y');
const bottom = p.polar(0, 0, 1, 180);
near(bottom.y, 1, 1e-9, 'bottom y');

near(p.sweep(0.5, 270), 135, 1e-9, 'half a 270 gauge');
near(p.sweep(2, 270), 270, 1e-9, 'clamped high');
near(p.sweep(-1), 0, 1e-9, 'clamped low');
near(p.gaugeStart(270), 225, 1e-9, '270 gauge starts at seven-thirty');
near(p.gaugeStart(360), 180, 1e-9, 'full ring starts at the bottom');
near(p.arcLength(10, 180), Math.PI * 10, 1e-9, 'half circle');

const hands = p.clockHands(15, 30, 0);
near(hands.hour, 105, 1e-9, '3:30 hour hand');
near(hands.minute, 180, 1e-9, '3:30 minute hand');
near(p.clockHands(0, 0, 45).second, 270, 1e-9, '45 s');
near(p.clockHands(12, 0, 0).hour, 0, 1e-9, 'noon');

// qtAngle: twelve o'clock is -90 in Qt, three o'clock 0, the gauge start 135.
near(p.qtAngle(0), -90, 0, 'twelve');
near(p.qtAngle(90), 0, 0, 'three');
near(p.qtAngle(p.gaugeStart(270)), 135, 0, 'gauge start');
// The same point either way: polar() at a clock angle equals Qt's cos/sin at qtAngle.
for (const a of [0, 45, 135, 225, 300]) {
    const q = p.qtAngle(a) * Math.PI / 180;
    const pt = p.polar(0, 0, 10, a);
    near(pt.x, 10 * Math.cos(q), 1e-9, 'x at ' + a);
    near(pt.y, 10 * Math.sin(q), 1e-9, 'y at ' + a);
}
// goldenSpots: inside the square, one per row, and never two close together.
for (const n of [1, 2, 3, 4, 5, 8, 13]) {
    const spots = p.goldenSpots(n);
    eq(spots.length, n, 'count ' + n);
    let closest = Infinity;
    for (let i = 0; i < n; i++) {
        near(spots[i].x, 0.5, 0.5, 'x inside');
        near(spots[i].y, (i + 0.5) / n, 1e-12, 'equal rows');
        for (let j = 0; j < i; j++)
            closest = Math.min(closest, Math.hypot(spots[i].x - spots[j].x, spots[i].y - spots[j].y));
    }
    // A Fibonacci lattice keeps neighbours at least about 1/sqrt(n) apart.
    if (n > 1) near(Math.max(closest, 0.5 / Math.sqrt(n)), closest, 0, 'spread for ' + n + ' (closest ' + closest.toFixed(3) + ')');
}
eq(p.goldenSpots(0).length, 0, 'none');
eq(p.goldenSpots(-3).length, 0, 'negative');
console.log(`Plot tests passed (${checks} checks).`);
