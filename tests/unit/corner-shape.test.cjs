#!/usr/bin/env node
'use strict';

// Corner geometry of the Island (R72): squircles that look as round as the
// corners they replace, notches that keep their room, and the path that
// gradients are filled in.
const assert = require('node:assert/strict');
const load = require('./_load.cjs');
const c = load('components/layout/CornerShape.js');

let checks = 0;
const near = (a, b, tol, msg) => { checks++; assert.ok(Math.abs(a - b) <= tol, `${msg}: ${a} vs ${b}`); };
const ok = (value, msg) => { checks++; assert.ok(value, msg); };
const eq = (a, b, msg) => { checks++; assert.equal(JSON.stringify(a), JSON.stringify(b), msg); };

// ---- settings ------------------------------------------------------------

eq(c.style('round'), 'round', 'round');
eq(c.style('notch'), 'notch', 'notch');
eq(c.style('circle'), 'squircle', 'an unknown shape is the default one');
eq(c.style(undefined), 'squircle', 'no shape is the default one');
eq([c.unit(-1), c.unit(0.6), c.unit(7), c.unit('x'), c.unit(undefined)], [0, 0.6, 1, 0, 0], 'smoothness stays in 0..1');

eq(c.power(0), 2, 'no smoothness is a circle');
near(c.power(0.6), 3, 0.05, 'the default is a clear squircle');
near(c.power(1), 4.5, 1e-9, 'the smoothest');
for (let s = 0; s < 1; s += 0.05)
    ok(c.power(s + 0.05) > c.power(s), 'smoothness always adds');

// ---- the same size as a round corner ---------------------------------------

near(c.cut(2), 1 - Math.SQRT1_2, 1e-12, 'a circle cuts 0.29 of its radius');

for (const s of [0, 0.2, 0.6, 1]) {
    const n = c.power(s);

    for (const radius of [8, 15, 26, 36, 47]) {
        const reach = c.reach(radius, n, 400, 300);

        ok(reach >= radius - 1e-9, 'a squircle starts at or before the round corner');
        near(reach * c.cut(n), radius * c.cut(2), 1e-9, 'both cut the same off the diagonal');
        near(c.roundRadius(reach, n), radius, 1e-9, 'and back');

        // Where a round card has room for text, a squircle has it too: it never
        // cuts much deeper than the round corner. From the diagonal on; the
        // other half is the same one mirrored.
        for (let x = radius * c.cut(2); x <= reach; x += 0.5) {
            const round = c.edgeInset(x, radius, 2);
            const smooth = c.edgeInset(x, reach, n);
            ok(smooth <= round + 0.04 * radius + 1e-9, `never much deeper (s ${s}, r ${radius}, x ${x}): ${smooth} vs ${round}`);
        }
    }
}

eq(c.reach(36, 2, 400, 300), 36, 'round corners keep their radius to the last digit');
eq(c.reach(100, 2, 80, 30), 15, 'never more than half the shorter side');
near(c.reach(15, c.power(0.6), 120, 30), 15, 1e-9, 'a pill reaches its middle');
ok(c.roundRadius(15, c.power(0.6)) < 15, 'and its shadow is less round than a capsule');
eq([c.reach(10, 3, 0, 0), c.reach(NaN, 3, 50, 50), c.reach(-4, 3, 50, 50)], [0, 0, 0], 'nothing for nonsense');

// ---- edges -------------------------------------------------------------------

eq(c.edgeInset(20, 20, 3), 0, 'flat where the corner ends');
eq(c.edgeInset(90, 20, 3), 0, 'flat after it');
eq(c.edgeInset(5, 0, 3), 0, 'no corner, no inset');
near(c.edgeInset(0, 20, 2), 20, 1e-9, 'all of it at the corner');
near(c.edgeInset(8, 20, 2), 20 - Math.sqrt(20 * 20 - 12 * 12), 1e-9, 'a circle in between');

// ---- notch -------------------------------------------------------------------

for (const n of [2, c.power(0.6), c.power(1)]) {
    for (const [w, h, r] of [[80, 38, 15], [38, 38, 19], [240, 44, 22], [480, 520, 36], [400, 90, 26], [480, 520, 60], [120, 30, 0]]) {
        const free = c.corners(r, n, w, h, 0);
        eq(free.lower, free.upper, 'a rectangle is the same above and below');
        eq(free.lower, c.reach(r, n, w, h), 'with its usual corners');

        for (let hang = 0; hang <= 1.0001; hang += 0.1) {
            const k = c.corners(r, n, w, h, hang);

            ok(k.lower >= 0 && k.lower <= w / 2 + 1e-9, 'lower corners meet at most in the middle');
            ok(k.lower + Math.abs(k.upper) <= h + 1e-9, `room for both above each other: ${k.lower} ${k.upper} in ${h}`);
            // What the shader relies on: the upper corners end where the lower may begin.
            ok(k.upper <= Math.min(h / 2, h - k.lower) + 1e-9, 'the upper corners stay in the upper half');
        }

        const notch = c.corners(r, n, w, h, 1);
        near(-notch.upper, c.shoulder(r, h), 1e-9, 'a notch has shoulders');
        ok(-notch.upper <= c.SHOULDER_MOST, 'not too wide');
    }
}
eq(c.shoulder(15, 38), 10, 'a resting notch');
eq(c.shoulder(36, 500), 20, 'an open popup');

// ---- path ----------------------------------------------------------------------

// Points along the SVG path (M, L, A of a circle, Q).
function points(d) {
    const out = [];
    const t = d.trim().split(/\s+/);
    let i = 0, x = 0, y = 0;
    const next = () => Number(t[i++].replace(/^[A-Z]/, ''));

    while (i < t.length) {
        const op = t[i][0];
        if (op === 'Z')
            break;
        if (op === 'M' || op === 'L') {
            x = next(); y = next();
            out.push([x, y]);
        } else if (op === 'Q') {
            const cx = next(), cy = next(), ex = next(), ey = next();
            for (let k = 1; k <= 12; k++) {
                const u = k / 12;
                out.push([(1 - u) ** 2 * x + 2 * u * (1 - u) * cx + u * u * ex, (1 - u) ** 2 * y + 2 * u * (1 - u) * cy + u * u * ey]);
            }
            x = ex; y = ey;
        } else if (op === 'A') {
            next(); next(); next(); next(); next();
            x = next(); y = next();
            out.push([x, y]);
        } else {
            assert.fail(`unexpected ${t[i]}`);
        }
    }
    return out;
}

for (const s of [0.01, 0.35, 0.6, 1]) {
    const n = c.power(s);

    for (const [w, h, r] of [[300, 188, 26], [280, 100, 14], [90, 40, 30]]) {
        const reach = c.reach(r, n, w, h);

        for (const [x, y] of points(c.path(5, 7, w, h, r, s))) {
            const px = x - 5, py = y - 7;
            ok(px >= -1e-3 && px <= w + 1e-3 && py >= -1e-3 && py <= h + 1e-3, 'inside its box');

            const a = Math.max(0, reach - Math.min(px, w - px)) / reach;
            const b = Math.max(0, reach - Math.min(py, h - py)) / reach;
            const level = Math.pow(Math.pow(a, n) + Math.pow(b, n), 1 / n);

            // On the curve, or on a straight edge.
            if (a > 0 && b > 0)
                near(level * reach, reach, 0.02 * reach, `on the outline (s ${s}, ${w} x ${h})`);
        }
    }
}
eq(c.path(0, 0, 100, 60, 10, 0),
   'M10 0 L90 0 A10 10 0 0 1 100 10 L100 50 A10 10 0 0 1 90 60 L10 60 A10 10 0 0 1 0 50 L0 10 A10 10 0 0 1 10 0 Z',
   'round corners are real arcs');
ok(!/NaN|undefined|Infinity/.test(c.path(0, 0, 0, 0, 20, 0.6) + c.path(0, 0, 100, 60, 0, 1) + c.path(0, 0, -5, 60, 10, 1)), 'nothing odd for empty shapes');

console.log(`corner-shape: ${checks} checks passed`);
