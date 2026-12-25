#!/usr/bin/env node
'use strict';

// The lock screen animation timeline (components/data/LockMotion.js).

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/LockMotion.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };
const near = (a, b, msg, eps = 1e-9) => assert.ok(Math.abs(a - b) <= eps, `${msg}: ${a} != ${b}`);
const steps = (n) => Array.from({ length: n + 1 }, (_, i) => i / n);

// ---- easing ---------------------------------------------------------------
for (const fn of ['outCubic', 'inCubic', 'inOutCubic']) {
    check(() => near(m[fn](0), 0, `${fn}(0)`));
    check(() => near(m[fn](1), 1, `${fn}(1)`));
    check(() => near(m[fn](-3), 0, `${fn} clamps below`));
    check(() => near(m[fn](7), 1, `${fn} clamps above`));
    // never goes backwards
    check(() => {
        let last = -1;
        for (const x of steps(200)) { const v = m[fn](x); assert.ok(v >= last - 1e-12, `${fn} monotonic at ${x}`); last = v; }
    });
}
check(() => near(m.outBack(0), 0, 'outBack(0)'));
check(() => near(m.outBack(1), 1, 'outBack(1)'));
check(() => assert.ok(Math.max(...steps(200).map(x => m.outBack(x, 2.2))) > 1.05, 'outBack overshoots'));

// The spring starts and ends exactly on its targets and bounces in between.
check(() => assert.equal(m.spring(0), 0));
check(() => assert.equal(m.spring(1), 1));
check(() => assert.equal(m.spring(-1), 0));
check(() => assert.equal(m.spring(2), 1));
check(() => {
    const values = steps(400).map(x => m.spring(x));
    const peak = Math.max(...values);
    assert.ok(peak > 1.08 && peak < 1.25, `clock spring overshoot ${peak}`);
    // after the peak it comes back under 1 at least once (a real swing)
    const after = values.slice(values.indexOf(peak));
    assert.ok(Math.min(...after) < 1, 'spring swings back');
    // settled near the end
    for (const v of values.slice(-20)) assert.ok(Math.abs(v - 1) < 0.01, `settled ${v}`);
});
check(() => {
    const peak = Math.max(...steps(400).map(x => m.spring(x, 7, 9)));
    assert.ok(peak > 1.02 && peak < 1.12, `pill spring is softer: ${peak}`);
});

check(() => near(m.bump(0), 0, 'bump(0)'));
check(() => near(m.bump(1), 0, 'bump(1)', 1e-12));
check(() => near(m.bump(0.5), 1, 'bump(0.5)'));
check(() => near(m.seg(0.5, 0.25, 0.75), 0.5, 'seg middle'));
check(() => near(m.seg(0.1, 0.25, 0.75), 0, 'seg before'));
check(() => near(m.seg(0.9, 0.25, 0.75), 1, 'seg after'));

// ---- frames ---------------------------------------------------------------
const rest0 = { x: 860, y: 15, w: 200, h: 36, r: 18 };

const KEYS = ['pill', 'islandContent', 'padlock', 'shackle', 'padlockScale', 'blur', 'backdropScale',
              'clockY', 'clockOpacity', 'clockScale', 'lowerY', 'lowerOpacity', 'chrome'];

// t = 0 looks exactly like the desktop: nothing of the lock is visible yet.
check(() => {
    const f = plain(m.frame(0, 0));
    assert.deepEqual(Object.keys(f).sort(), [...KEYS].sort());
    near(f.pill, 0, 'pill at start');
    near(f.islandContent, 1, 'island content visible at start');
    near(f.padlock, 0, 'no padlock at start');
    near(f.blur, 0, 'no blur at start');
    near(f.backdropScale, 1, 'no zoom at start');
    near(f.clockOpacity, 0, 'no clock at start');
    near(f.lowerOpacity, 0, 'no field at start');
    near(f.chrome, 0, 'no buttons at start');
    near(f.shackle, 0, 'shackle open at start');
});

// t = 1: fully locked, everything settled exactly.
check(() => {
    const f = plain(m.frame(1, 0));
    near(f.pill, 1, 'pill'); near(f.islandContent, 0, 'island content');
    near(f.padlock, 1, 'padlock'); near(f.shackle, 1, 'shackle shut');
    near(f.padlockScale, 1, 'padlock scale', 1e-12);
    near(f.blur, 1, 'blur'); near(f.backdropScale, 1 + m.BACKDROP_ZOOM, 'zoom');
    near(f.clockY, 0, 'clock in place'); near(f.clockOpacity, 1, 'clock'); near(f.clockScale, 1, 'clock scale');
    near(f.lowerY, 0, 'field in place'); near(f.lowerOpacity, 1, 'field'); near(f.chrome, 1, 'chrome');
    assert.deepEqual(f, plain(m.lockedFrame()));
});

// u = 1: back to the desktop look, the pill back in the Island's shape.
check(() => {
    const f = plain(m.frame(1, 1));
    near(f.pill, 0, 'pill back'); near(f.padlock, 0, 'padlock gone');
    near(f.blur, 0, 'blur cleared'); near(f.backdropScale, 1, 'zoom cleared');
    near(f.clockOpacity, 0, 'clock gone'); near(f.lowerOpacity, 0, 'field gone'); near(f.chrome, 0, 'chrome gone');
    near(f.clockY, -m.CLOCK_RISE, 'clock slid up'); near(f.lowerY, -m.LOWER_RISE_OUT, 'field slid up');
    assert.ok(f.shackle < 0.05, `shackle open at the end: ${f.shackle}`);
});

// The unlock hands over to the real Island: the blur, zoom and pill are done
// before the end, and the Island's content is back in the pill at the end
// (it was an empty pill for the last part of the animation).
check(() => {
    near(m.frame(1, 1).islandContent, 1, 'island content back at the end');
    near(m.frame(1, 0.5).islandContent, 0, 'no island content while the pill is small');
    for (const u of [0.8, 0.9, 1]) near(m.frame(1, u).blur, 0, `blur done by ${u}`);
    for (const u of [0.85, 0.9, 1]) near(m.frame(1, u).backdropScale, 1, `zoom done by ${u}`, 1e-9);
    // The pill is within a pixel of the Island's shape before the content is half back.
    const half = steps(400).find(u => m.frame(1, u).islandContent >= 0.5);
    const p = m.pillRect(rest0, rest0, m.frame(1, half).pill);
    assert.ok(Math.abs(p.w - rest0.w) < 1.5, `pill grown back before the content shows: ${p.w} at ${half}`);
    // The content only rises during the unlock (no flicker).
    let last = -1;
    for (const u of steps(300)) { const c = m.frame(1, u).islandContent; assert.ok(c >= last - 1e-12); last = c; }
});

// The cover over the Island in the copy (and the pill's shadow) follow the
// blur: none on the sharp desktop, full from a light blur on.
check(() => {
    near(m.coverStrength(0), 0, 'no cover on a sharp desktop');
    near(m.coverStrength(m.COVER_FADE_BLUR), 1, 'full cover at a light blur');
    near(m.coverStrength(1), 1, 'full cover when blurred');
    near(m.coverStrength(-1), 0, 'clamped below');
    near(m.coverStrength(m.COVER_FADE_BLUR / 2), 0.5, 'half way');
    near(m.coverStrength(m.frame(0, 0).blur), 0, 'none as the lock starts');
    near(m.coverStrength(m.frame(1, 1).blur), 0, 'none as the unlock ends');
    near(m.coverStrength(m.frame(1, 0).blur), 1, 'full while locked');
    // Rises smoothly: no jump, and little cover while the blur cannot hide its edges yet.
    let last = -1;
    for (const b of steps(300)) { const c = m.coverStrength(b); assert.ok(c >= last - 1e-12); last = c; }
    assert.ok(m.coverStrength(0.05) < 0.1, `little cover at a faint blur: ${m.coverStrength(0.05)}`);
});

// The unlock starts from exactly the locked frame (no jump).
check(() => {
    const a = plain(m.frame(1, 0)), b = plain(m.unlockFrame(0));
    for (const k of KEYS) near(b[k], a[k], `unlock(0).${k}`, 1e-9);
});

// The clock drops in with a bounce: it passes its place and comes back.
check(() => {
    const ys = steps(400).map(t => m.frame(t, 0).clockY);
    near(ys[0], -m.CLOCK_DROP, 'clock starts above');
    assert.ok(Math.max(...ys) > 2, `clock overshoots downwards: ${Math.max(...ys)}`);
});

// The shackle snaps shut past its seat and back (the click), and pops open first on unlock.
check(() => {
    const lock = steps(400).map(t => m.frame(t, 0).shackle);
    assert.ok(Math.max(...lock) > 1.02, 'shackle snaps past closed');
    assert.ok(Math.min(...lock) >= -0.08 - 1e-12, 'shackle never far below open');
    const unlock = steps(400).map(u => m.frame(1, u).shackle);
    const openAt = unlock.findIndex(v => v < 0.05);
    const fadeAt = steps(400).findIndex(u => m.frame(1, u).padlock < 0.99);
    assert.ok(openAt >= 0 && openAt < fadeAt, 'the shackle is open before the padlock fades');
    const clockGoneAt = steps(400).findIndex(u => m.frame(1, u).clockOpacity < 0.99);
    assert.ok(openAt <= clockGoneAt + 40, 'the shackle opens first');
});

// The blur only rises during the lock and only falls during the unlock.
check(() => {
    let last = -1;
    for (const t of steps(300)) { const b = m.frame(t, 0).blur; assert.ok(b >= last - 1e-12); last = b; }
    last = 2;
    for (const u of steps(300)) { const b = m.frame(1, u).blur; assert.ok(b <= last + 1e-12); last = b; }
});

// Every frame stays in range.
check(() => {
    for (const t of steps(200)) for (const u of [0, ...steps(50)]) {
        const f = m.frame(u > 0 ? 1 : t, u);
        for (const k of ['padlock', 'blur', 'clockOpacity', 'lowerOpacity', 'chrome', 'islandContent'])
            assert.ok(f[k] >= -1e-12 && f[k] <= 1 + 1e-12, `${k} out of range at t=${t} u=${u}: ${f[k]}`);
        assert.ok(f.backdropScale >= 1 - 1e-12 && f.backdropScale <= 1 + m.BACKDROP_ZOOM + 1e-12, 'zoom range');
        assert.ok(Number.isFinite(f.pill) && Number.isFinite(f.clockY), 'finite');
    }
});

check(() => assert.ok(m.LOCK_MS > 0 && m.UNLOCK_MS > 0 && m.SHAKE_MS > 0));

// ---- shake ----------------------------------------------------------------
check(() => near(m.shakeOffset(0), 0, 'shake starts still'));
check(() => near(m.shakeOffset(1), 0, 'shake ends still', 1e-9));
check(() => assert.ok(Math.max(...steps(300).map(m.shakeOffset)) > m.SHAKE_AMPLITUDE * 0.6, 'shake moves'));
check(() => assert.ok(Math.min(...steps(300).map(m.shakeOffset)) < -m.SHAKE_AMPLITUDE * 0.4, 'shake moves both ways'));

// ---- pill geometry ----------------------------------------------------------
const rest = { x: 860, y: 15, w: 200, h: 36, r: 18 };
const popup = { x: 700, y: 15, w: 520, h: 420, r: 34 };

check(() => assert.deepEqual(plain(m.lockPillSize(36)), { w: 58, h: 36 }));
check(() => assert.ok(m.lockPillSize(0).h >= 1, 'never zero high'));

check(() => {
    const p = plain(m.pillRect(rest, rest, 0));
    assert.deepEqual(p, rest, 'morph 0 is the Island itself');
});
check(() => {
    const p = m.pillRect(rest, rest, 1);
    near(p.h, 36, 'lock pill as tall as the Island'); near(p.w, 58, 'lock pill width');
    near(p.r, 18, 'fully round'); near(p.x + p.w / 2, 960, 'same centre x'); near(p.y + p.h / 2, 33, 'same centre y');
});
// A notch (R72) has no room above it: its lock pill goes where the Island of
// the other shapes is, and the unlock ends in the notch again.
{
    const notch = { x: 890, y: 0, w: 140, h: 38, r: 15, lockY: 15, lockH: 30 };
    const start = plain(m.pillRect(notch, notch, 0));
    assert.deepEqual([start.x, start.y, start.w, start.h, start.r], [890, 0, 140, 38, 15], 'starts as the notch');
    const end = m.pillRect(notch, notch, 1);
    near(end.y + end.h / 2, 30, 'floats at the usual offset');
    near(end.h, m.pillRect(rest, { ...rest, h: 30 }, 1).h, 'as tall as any lock pill of that height');
    near(end.x + end.w / 2, 960, 'on the same centre line');
    const usual = { ...rest, lockY: 15, lockH: 0 };
    assert.deepEqual(plain(m.pillRect(usual, usual, 1)), plain(m.pillRect(rest, rest, 1)), 'nothing changes without a notch');
}

// From an open popup: starts at the popup, ends at the lock pill in the resting place.
check(() => {
    assert.deepEqual(plain(m.pillRect(popup, rest, 0)), popup);
    const end = plain(m.pillRect(popup, rest, 1));
    assert.deepEqual(end, plain(m.pillRect(rest, rest, 1)), 'same lock pill whatever the start');
});
// A spring past the ends never makes the pill narrower than tall or its corners too round.
check(() => {
    for (const k of [-0.2, -0.05, 0, 0.3, 0.7, 1, 1.05, 1.15, 1.3]) {
        for (const from of [rest, popup]) {
            const p = m.pillRect(from, rest, k);
            assert.ok(p.w >= p.h - 1e-9, `w >= h at ${k}`);
            assert.ok(p.r <= p.h / 2 + 1e-9 && p.r <= p.w / 2 + 1e-9 && p.r >= 0, `radius at ${k}`);
            assert.ok(p.h >= 1, 'height');
        }
    }
});
// The pill really animates through the whole lock and is the lock pill at the end.
check(() => {
    const end = m.pillRect(rest, rest, m.frame(1, 0).pill);
    near(end.w, 58, 'locked pill'); near(end.h, 36, 'locked pill h');
    const back = m.pillRect(rest, rest, m.frame(1, 1).pill);
    near(back.w, rest.w, 'grows back'); near(back.r, rest.r, 'radius back');
});

console.log(`ok   lock-motion: ${cases} cases`);
