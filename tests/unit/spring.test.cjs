#!/usr/bin/env node
'use strict';

// Spring motion: the settle constant, the fitted curve and distance timing.
const assert = require('node:assert/strict');
const load = require('./_load.cjs');
const s = load('components/animations/Spring.js');

let checks = 0;
const near = (a, b, tol, msg) => { checks++; assert.ok(Math.abs(a - b) <= tol, `${msg}: ${a} vs ${b}`); };
const ok = (v, msg) => { checks++; assert.ok(v, msg); };

// (1 + u) e^-u = 0.001 at u = 9.2334.
near(s.SETTLE, 9.23341, 1e-4, 'settle constant');
near((1 + s.SETTLE) * Math.exp(-s.SETTLE), 0.001, 1e-9, 'settle residual');
near(s.response(0), 0, 1e-12, 'starts at 0');
near(s.response(1), 0.999, 1e-6, 'settled at the end');
for (let i = 1; i <= 100; i++) ok(s.response(i / 100) >= s.response((i - 1) / 100), 'never goes back');

// The Bezier curve: y at x by bisection on the curve parameter.
const [x1, y1, x2, y2] = s.CURVE;
const bez = (p1, p2, t) => 3 * p1 * (1 - t) ** 2 * t + 3 * p2 * (1 - t) * t ** 2 + t ** 3;
const yAt = (x) => { let lo = 0, hi = 1; for (let i = 0; i < 50; i++) { const m = (lo + hi) / 2; if (bez(x1, x2, m) < x) lo = m; else hi = m; } return bez(y1, y2, (lo + hi) / 2); };
let worst = 0;
for (let i = 0; i <= 400; i++) worst = Math.max(worst, Math.abs(yAt(i / 400) - s.response(i / 400)));
ok(worst < 0.023, 'curve within 2.3% of the spring (worst ' + worst.toFixed(4) + ')');
ok(y1 >= 0 && y1 <= 1 && y2 >= 0 && y2 <= 1, 'curve never overshoots');
for (let i = 1; i <= 400; i++) ok(yAt(i / 400) >= yAt((i - 1) / 400) - 1e-9, 'curve is monotonic');

// Distance timing: cube root, clamped.
near(s.duration(100), 300, 0, 'reference distance');
near(s.duration(800), 480, 0, 'long moves capped');
near(s.duration(0), 150, 0, 'no move: the floor');
near(s.duration(-100), 300, 0, 'direction does not matter');
ok(s.duration(200) > s.duration(100) && s.duration(200) < 2 * s.duration(100), 'longer, but less than linearly');
near(s.durationFor(s.SETTLE), 1000, 0, 'w = u settles in one second');

console.log(`Spring tests passed (${checks} checks).`);
