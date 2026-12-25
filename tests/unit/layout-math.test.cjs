#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/layout/LayoutMath.js');
const near = (actual, expected, message) =>
    assert.ok(Math.abs(actual - expected) < 1e-9, `${message}: ${actual} != ${expected}`);

let cases = 0;
const check = (fn) => { fn(); cases++; };

// numberOr / clamp: garbage in, safe number out.
check(() => assert.equal(m.numberOr('12', 0), 12));
check(() => assert.equal(m.numberOr('abc', 7), 7));
check(() => assert.equal(m.numberOr(Infinity, 7), 7));
check(() => assert.equal(m.clamp(5, 0, 10), 5));
check(() => assert.equal(m.clamp(-5, 0, 10), 0));
check(() => assert.equal(m.clamp(50, 0, 10), 10));
check(() => assert.equal(m.clamp(NaN, 2, 10), 2));
check(() => assert.equal(m.clamp(5, 8, 3), 8));        // max below min collapses to min
check(() => assert.equal(m.clamp(5, -4, 10), 5));      // negative minimum is treated as 0

// Concentric radius = parent - inset, never negative, never above half the child.
check(() => assert.equal(m.concentricRadius(20, 6), 14));
check(() => assert.equal(m.concentricRadius(20, 30), 0));
check(() => assert.equal(m.concentricRadius(20, -5), 20));      // negative inset ignored
check(() => assert.equal(m.concentricRadius(20, 0, 10, 100), 5));
check(() => assert.equal(m.concentricRadius('x', 'y'), 0));

// Nested card radius = outer - inset, floored at 4 (or a given floor); garbage -> floor.
check(() => assert.equal(m.nestedRadius(20, 14), 14));          // 6 would look square
// R62: a card never looks square (14 px), a row inside it keeps 10 px.
check(() => assert.equal(m.nestedRadius(12, 16), 14));
check(() => assert.equal(m.nestedRadius(16, 12), 14));
check(() => assert.equal(m.nestedRadius(36, 16), 20));            // the sum wins when rounder
check(() => assert.equal(m.nestedRadius('x', 4), 14));
check(() => assert.equal(m.rowRadius(14, 6), 10));
check(() => assert.equal(m.rowRadius(28, 6), 22));
check(() => assert.equal(m.floorRadius(4, 14), 14));
check(() => assert.equal(m.floorRadius(20, 14), 20));
check(() => assert.equal(m.floorRadius(4, 14, 200, 20), 10));     // a short row becomes a capsule
check(() => assert.equal(m.floorRadius(0, 10, 'x', 40), 0));
check(() => assert.equal(m.floorRadius(-3, 'x'), 0));
check(() => assert.equal(m.nestedRadius(20, -3), 20));          // negative inset ignored
check(() => assert.equal(m.nestedRadius(12, 16, 2), 2));
check(() => assert.equal(m.nestedRadius(12, 4, 0), 8));
check(() => assert.equal(m.nestedRadius(NaN, 4), 14));
check(() => assert.equal(m.nestedRadius('x', 'y'), 14));
check(() => assert.equal(m.nestedRadius(20, 'y'), 20));
check(() => assert.equal(m.nestedRadius(20, 6, 'z'), 14));
check(() => assert.equal(m.nestedRadius(undefined), 14));

// Capsule / pill radii.
check(() => assert.equal(m.capsuleRadius(100, 30), 15));
check(() => assert.equal(m.capsuleRadius(-1, 30), 0));
check(() => assert.equal(m.pillRadius(20, 5), 15));

// Concentric padding stays within [minimum, maximum] and within 25% of the smaller side.
check(() => assert.equal(m.concentricPadding(36, 0, 0.5, 8, 20), 18));
check(() => assert.equal(m.concentricPadding(36, 0, 0.5, 8, 12), 12));
check(() => assert.equal(m.concentricPadding(4, 0, 0.5, 8, 20), 8));
check(() => assert.equal(m.concentricPadding(36, 0, 0.5, 8, 20, 40, 40), 10));

// Optical compensation.
check(() => assert.equal(m.opticalGap(16, 8, 20, 14), 13));
check(() => assert.equal(m.opticalGap(4, 8, 20, 14), 8));
check(() => assert.equal(m.opticalStartCompensation(8, 16), -8));
check(() => near(m.opticalEndCompensation(10, 10), 10 * (1 - Math.PI / 4), 'end compensation (r = pill)'));
check(() => assert.equal(m.opticalEndCompensation(0, 10), 0));
check(() => assert.ok(Number.isFinite(m.opticalEndCompensation(5, 0)), 'zero pill radius must not divide by zero'));

// Full pill geometry follows the documented relationships.
check(() => {
    const g = m.pillGeometry(16, 20, 14, 0.5, 1.0);
    assert.equal(g.verticalPadding, 8);
    assert.equal(g.horizontalPadding, 16);
    assert.equal(g.pillHeight, 20 + 2 * 8);
    assert.equal(g.pillRadius, 8 + 20 / 2);
    assert.equal(g.iconSize, 20);
    assert.equal(g.iconRadius, Math.min(g.pillRadius - g.iconInset, 10));
    assert.equal(g.iconStartCompensation, -8);
});
check(() => {
    const g = m.pillGeometry('bad', 'bad', 'bad');
    for (const [key, value] of Object.entries(g))
        assert.ok(Number.isFinite(value), `pillGeometry.${key} is not finite for invalid input`);
});

// Optical vertical balance
check(() => near(m.baselineBottomGap(12, 12, 9), 3, 'baseline gap'));
check(() => near(m.baselineBottomGap(20, 12, 9), 7, 'baseline gap, taller box'));
check(() => near(m.capTopGap(12, 12, 9, 7), 2, 'cap top gap'));
check(() => near(m.capTopGap(12, 12, 9, 20), 0, 'cap taller than ascent never negative'));
check(() => near(m.opticalBalanceOffset(7, 3), 2, 'content moves up by half the difference'));
check(() => near(m.opticalBalanceOffset(3, 7), -2, 'content moves down'));
check(() => near(m.opticalBalanceOffset(5, 5), 0, 'balanced content stays'));
check(() => near(m.opticalBalanceOffset('x', undefined), 0, 'garbage is zero'));

// Media decoration (cover left, waveform right)
check(() => {
    const d = m.mediaDecor(30, 3, 8, 10, 22.5);
    assert.equal(d.art, 24); assert.equal(d.padding, 3);
    assert.equal(d.leading, 3 + 24 + 8);
    near(d.trailing, 8 + 22.5 + 10, 'trailing');
    assert.equal(d.waveHeight, 19);
});
check(() => assert.equal(m.mediaDecor(30, 0, 8, 10, 20).art, 30));                // no padding: cover fills the height
check(() => assert.equal(m.mediaDecor(30, 99, 8, 10, 20).art, 8));                // the cover never vanishes
check(() => assert.equal(m.mediaDecor(30, -4, 8, 10, 20).padding, 0));
check(() => {
    const d = m.mediaDecor('x', undefined, 'y', null, NaN);
    for (const [k, v] of Object.entries(d)) assert.ok(Number.isFinite(v), `mediaDecor.${k} is not finite`);
});

// Dashboard: as tall as its content
check(() => {
    const d = m.dashboardLayout(460, 16, 8, 34, 64, 88, 46, 2);
    assert.equal(d.gauge, 137);                                   // (460 - 32 - 16) / 3, rounded
    assert.equal(d.height, 32 + 34 + 64 + 137 + 88 + (46 * 2 + 8) + 32);
});
check(() => assert.equal(m.dashboardLayout(360, 16, 8, 34, 64, 88, 46, 2).gauge, 130));   // never squashed
check(() => assert.equal(m.dashboardLayout(900, 16, 8, 34, 64, 88, 46, 2).gauge, 190));   // never huge
check(() => {
    const a = m.dashboardLayout(460, 16, 8, 34, 64, 88, 46, 2).height;
    const b = m.dashboardLayout(460, 16, 8, 34, 64, 88, 46, 4).height;
    assert.equal(b - a, 46 * 2 + 8 * 2);                          // two more chip rows add exactly their height and gaps
});
check(() => assert.ok(Number.isFinite(m.dashboardLayout('x', null, undefined, 'y', NaN, {}, [], 'z').height)));

// Reveal window: hidden before `start`, complete at progress 1, smooth in between
check(() => assert.equal(m.revealWindow(0, 0.35), 0));
check(() => assert.equal(m.revealWindow(0.35, 0.35), 0));
check(() => assert.equal(m.revealWindow(1, 0.35), 1));
check(() => assert.equal(m.revealWindow(1.07, 0.35), 1));                 // spring overshoot stays at 1
check(() => assert.equal(m.revealWindow(-0.2, 0.35), 0));
check(() => near(m.revealWindow(0.675, 0.35), 0.5, 'halfway through the window'));
check(() => {
    let last = 0;
    for (let p = 0; p <= 1.0001; p += 0.05) { const v = m.revealWindow(p, 0.35); assert.ok(v >= last - 1e-12, 'monotonic'); last = v; }
});
check(() => assert.equal(m.revealWindow(0.5, 0), m.revealWindow(0.5, undefined)));   // missing start = fade from the first frame
check(() => assert.ok(Number.isFinite(m.revealWindow('x', 5))));

// Hovered idle surface radius: concentric with the nearest element (radius + edge inset)
// Defaults: header 22, vertical inset 8, scale 1.2, cover = clock + date block 34, ratio .30, surface 300 x 60
check(() => near(m.hoverSurfaceRadius(false, 1.2, 22, 8, 34, 0.30, 300, 60), 22 * 1.2 / 2 + 8 * 1.2, 'no media: header pill radius + inset'));
check(() => near(m.hoverSurfaceRadius(true, 1.2, 22, 8, 34, 0.30, 300, 60), 0.30 * 34 * 1.2 + 8 * 1.2, 'media: cover radius + the same inset'));
check(() => assert.ok(m.hoverSurfaceRadius(true, 1.2, 22, 8, 34, 0.30, 300, 60) < m.hoverSurfaceRadius(true, 1.2, 22, 8, 34, 0.5, 300, 60)));   // squarer cover = squarer surface
check(() => assert.equal(m.hoverSurfaceRadius(false, 1.2, 22, 8, 34, 0.30, 300, 20), 10));          // never above half the short side (a plain pill)
check(() => assert.equal(m.hoverSurfaceRadius(false, 1.2, 22, 8, 34, 0.30, 0, 0), 0));              // no surface, no radius
check(() => assert.equal(m.hoverSurfaceRadius(true, 0.2, 22, 8, 34, 0.30, 300, 60), m.hoverSurfaceRadius(true, 1, 22, 8, 34, 0.30, 300, 60)));   // scale below 1 is ignored
check(() => assert.ok(Number.isFinite(m.hoverSurfaceRadius('x', 'y', null, undefined, NaN, {}, [], 'z', 'w'))));

// Cover between rest and hovered
check(() => { const c = m.mediaCover(0, 24, 3, 34, 8); assert.equal(c.art, 24); assert.equal(c.edge, 3); });
check(() => { const c = m.mediaCover(1, 24, 3, 34, 8); assert.equal(c.art, 34); assert.equal(c.edge, 8); });
check(() => { const c = m.mediaCover(0.5, 24, 3, 34, 8); near(c.art, 29, 'art'); near(c.edge, 5.5, 'edge'); });
check(() => { const c = m.mediaCover(7, 24, 3, 34, 8); assert.equal(c.art, 34); });                 // progress clamped (spring overshoot)
check(() => { const c = m.mediaCover('x', 'y', null, undefined, NaN); assert.ok(Number.isFinite(c.art) && Number.isFinite(c.edge)); });

// Corner clearance: the arc must never cut into the content that sits in the corner
check(() => {
    const s = 1.2, R = m.hoverSurfaceRadius(false, s, 22, 8, 24, 3, 0.30, 300, 60);
    const x = 22, y = 8 * s;                              // header row top-left corner, 22 px in from the left
    assert.ok(m.insideCorner(x, y, R), 'header content corner is inside the arc');
    assert.ok(m.insideCorner(x, y + 22 * s, R), 'lower corner is inside the arc');
});
check(() => {
    // cover hovered: 34 x 1.2 tall, margin 8 x 1.2 to the top, bottom and left edge
    const R = m.hoverSurfaceRadius(true, 1.2, 22, 8, 34, 0.30, 300, 60);
    const art = 34 * 1.2, edge = 8 * 1.2, top = (60 - art) / 2;
    near(top, edge, 'cover is centred: same margin above and below');
    assert.ok(m.insideCorner(edge, top, R), 'cover corner box is inside the arc');
    assert.ok(m.insideCorner(edge, top + art, R), 'cover bottom corner box is inside the arc');
});
check(() => { assert.equal(m.insideCorner(0, 0, 10), false); assert.equal(m.insideCorner(10, 10, 10), true); assert.equal(m.insideCorner(2.93, 2.93, 10), true); assert.equal(m.insideCorner(2.9, 2.9, 10), false); });

// R59: concentric pill rows. Workspace pill: 30 px, a 20 px circle, 6 px dots, 5 px gaps.
check(() => {
    const r = m.concentricRow(30, [{ width: 20, height: 20 }, { width: 6, height: 6 }, { width: 6, height: 6 }, { width: 6, height: 6 }], 5);
    assert.equal(r.lead, 5);                       // circle: same air as above and below
    assert.equal(r.trail, 12);                     // end dot centred on the end arc
    assert.equal(JSON.stringify(r.x), '[5,30,41,52]');
    assert.equal(r.width, 70);
    // The end dot's centre is exactly height / 2 from the right edge.
    near(r.width - (r.x[3] + 3), 15, 'end dot centre');
});
check(() => {
    const r = m.concentricRow(30, [{ width: 6, height: 6 }, { width: 20, height: 20 }], 5);
    assert.equal(r.lead, 12); assert.equal(r.trail, 5); assert.equal(r.width, 12 + 6 + 5 + 20 + 5);
});
check(() => {
    // A wide capsule (two digits) keeps the same end air as a circle of its height.
    const r = m.concentricRow(30, [{ width: 28, height: 20 }], 5);
    assert.equal(r.lead, 5); assert.equal(r.trail, 5); assert.equal(r.width, 38);
});
check(() => {
    // Every first and last item, any size: its centre sits height/2 from the edge.
    for (let h = 10; h <= 60; h += 5)
        for (let a = 0; a <= h; a += 3)
            for (let b = 0; b <= h; b += 4) {
                const r = m.concentricRow(h, [{ width: a, height: a }, { width: 4, height: 4 }, { width: b, height: b }], 3);
                near(r.x[0] + a / 2, h / 2, `first centre h=${h} a=${a}`);
                near(r.width - (r.x[2] + b / 2), h / 2, `last centre h=${h} b=${b}`);
                near(r.x[2] - (r.x[1] + 4), 3, 'gap');
            }
});
check(() => assert.equal(JSON.stringify(m.concentricRow(30, [], 5)), '{"lead":0,"trail":0,"width":0,"x":[]}'));
check(() => assert.equal(JSON.stringify(m.concentricRow(30, null, 5)), '{"lead":0,"trail":0,"width":0,"x":[]}'));
check(() => {
    // Garbage and items taller than the row are clamped; nothing is negative or NaN.
    const r = m.concentricRow('x', [{ width: 'a', height: 99 }], -4);
    for (const v of [r.lead, r.trail, r.width, ...r.x]) assert.ok(Number.isFinite(v) && v >= 0);
    const t = m.concentricRow(20, [{ width: 30, height: 30 }], 2);
    assert.equal(t.lead, 0); assert.equal(t.width, 30);
});

console.log(`LayoutMath tests passed (${cases} cases).`);
