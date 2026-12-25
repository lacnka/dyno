#!/usr/bin/env node
'use strict';

// Settings > Windows, the Animations tab (R70): the animations of
// Hyprland, the curves and their maths, and the Lua.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/WindowAnimations.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };
const close = (a, b, d, text) => check(() => assert.ok(Math.abs(a - b) <= d, `${text}: ${a} is not ${b}`));

// ---- the tables against Hyprland ------------------------------------------------
const known = JSON.parse(fs.readFileSync(path.join(__dirname, 'fixtures/hyprland-rules.json'), 'utf8')).animations;
const icons = fs.readdirSync(path.join(__dirname, '../../assets/icons/settings')).map((f) => f.replace('.svg', ''));
check(() => assert.equal(new Set(m.LEAVES.map((l) => l.title)).size, m.LEAVES.length));
for (const l of m.LEAVES) {
    check(() => assert.equal(known[l.id], l.since || '0.55', `${l.id}: known to Hyprland since`));
    check(() => assert.ok(icons.includes(l.icon), `${l.id}: icon ${l.icon}`));
    check(() => assert.ok(m.GROUPS.some((g) => g.id === l.group)));
    check(() => assert.ok(l.parent === '' || known[l.parent], `${l.id}: parent`));
}
for (const g of m.GROUPS) check(() => assert.ok(m.leavesOf(g.id).length > 0 && icons.includes(g.icon), g.id));
// AnimationManager.cpp, styleValidInConfigVar.
const valid = { window: /^(slide.*|gnomed?|popin( [0-9]+%)?)$/, workspace: /^(slide|slidevert|fade|slide.*( [0-9]+%))$/, layer: /^(fade|slide.*|popin( [0-9]+%)?)$/, angle: /^(loop|once)$/ };
for (const [kind, list] of Object.entries(m.STYLES))
    for (const s of list) check(() => assert.match(s.id + (s.amount !== undefined ? ` ${s.amount}%` : ''), valid[kind]));

// ---- curves ----------------------------------------------------------------------
check(() => assert.equal(new Set(m.CURVES.map((c) => c.id)).size, m.CURVES.length));
for (const c of m.CURVES) {
    const s = m.samples(c, 40);
    close(s[0][1], 0, 1e-9, `${c.id} starts at 0`);
    close(s[40][1], 1, 0.006, `${c.id} ends at 1`);
    close(m.valueAt(c, 1), 1, 0, `${c.id} is done`);
    if (c.type === 'bezier') check(() => assert.deepEqual(plain(m.cleanPoints(c.points)), plain(c.points), `${c.id}: valid points`));
}
close(m.bezierAt([0, 0, 1, 1], 0.3), 0.3, 1e-6, 'a straight line');
close(m.bezierAt([0.25, 0.1, 0.25, 1], 0.5), 0.8024, 1e-3, 'CSS ease in the middle');
close(m.bezierAt([0.42, 0, 0.58, 1], 0.5), 0.5, 1e-6, 'ease-in-out is symmetric');
check(() => assert.ok(Math.max(...m.samples(m.curveOf('overshoot'), 50).map((p) => p[1])) > 1.05));

// The spring against small steps of m x'' = -k (x - 1) - c x', for the three kinds of damping.
for (const c of [{ mass: 1, stiffness: 260, damping: 20 }, { mass: 1, stiffness: 100, damping: 20 }, { mass: 2, stiffness: 100, damping: 60 }]) {
    let x = 0, v = 0;
    for (let i = 0; i < 40000; i++) { v += (-c.stiffness * (x - 1) - c.damping * v) / c.mass * 1e-5; x += v * 1e-5; }
    close(m.springAt(c, 0.4), x, 1e-3, `spring ${JSON.stringify(c)}`);
}
check(() => assert.ok(m.springSeconds(m.curveOf('spring-jelly')) > m.springSeconds(m.curveOf('spring-firm'))));
check(() => assert.ok(m.springSeconds({ mass: 5, stiffness: 10, damping: 1 }) <= 6));
check(() => assert.equal(m.milliseconds(m.curveOf('smooth'), 4), 400));
check(() => assert.equal(m.milliseconds(m.curveOf('spring-calm'), 4), m.milliseconds(m.curveOf('spring-calm'), 40), 'a spring has its own time'));

check(() => assert.deepEqual(plain(m.cleanCurves([
    { id: 'own-1', name: ' Mine ', type: 'bezier', points: [-3, -3, 3, 3], x: 1 }, { id: 'own-1', name: 'twice', type: 'bezier', points: [0, 0, 1, 1] },
    { id: 'own-2', type: 'spring', mass: 0, stiffness: 1e9, damping: 12.345 }, { id: 'smooth', type: 'bezier', points: [0, 0, 1, 1] },
    { id: 'own-3', type: 'bezier', points: [0, 'a', 1, 1] }, { id: 'own-4', type: 'spring', mass: 1 }, null, 'x', { id: 'own-5', type: 'wave' }])),
    [{ id: 'own-1', name: 'Mine', type: 'bezier', points: [0, -1, 1, 2] }, { id: 'own-2', name: 'My curve', type: 'spring', mass: 0.6, stiffness: 1000, damping: 12.35 }]));
check(() => assert.equal(m.cleanCurves(Array.from({ length: 40 }, (_, i) => m.newCurve([{ id: 'own-' + (i + 1) }], 'bezier'))).length, 20));
check(() => assert.deepEqual(plain(m.cleanCurves('x')), []));
check(() => assert.equal(m.newCurve([{ id: 'own-7' }, { id: 'own-2' }], 'spring').id, 'own-8'));
check(() => assert.deepEqual(plain(m.newCurve([], 'bezier', m.curveOf('overshoot')).points), [0.34, 1.56, 0.64, 1]));
check(() => assert.equal(m.curveChoices([], 'bezier(0.1,0.2,0.3,0.4)')[0].label, 'From my config'));
check(() => assert.ok(!m.curveChoices([], 'smooth', true).some((c) => c.value.startsWith('spring'))));

// ---- what is stored -----------------------------------------------------------------
check(() => assert.deepEqual(plain(m.cleanEntries({
    windowsIn: { on: true, speed: 400, curve: 'nope', style: 'popin', amount: 140 }, windowsOut: { on: false, speed: 3 }, windowsMove: { speed: 2.34, curve: 'smooth', style: 'slide' },
    borderangle: { on: true, speed: 30, curve: 'spring-calm' }, workspacesIn: { curve: 'own-1', style: 'loop' }, bogus: { on: true }, fadeIn: 7 }, [{ id: 'own-1' }])),
    { windowsIn: { on: true, speed: 100, curve: 'dynoshell', style: 'popin', amount: 100 }, windowsOut: { on: false }, windowsMove: { on: true, speed: 2.3, curve: 'smooth' },
        workspacesIn: { on: true, speed: 5, curve: 'own-1' }, borderangle: { on: true, speed: 30, curve: 'linear', style: 'once' } }));
for (const bad of [null, 5, [], 'x']) check(() => assert.deepEqual(plain(m.cleanEntries(bad, [])), {}));

// ---- what Hyprland does now (a real answer of 0.57.2) ----------------------------------
const live = m.parseLive(fs.readFileSync(path.join(__dirname, 'fixtures/hyprctl-animations-0.57.2.json'), 'utf8'));
check(() => assert.deepEqual(plain(live.windowsIn), { on: true, speed: 4.1, curve: 'spring:easy', style: 'popin', amount: 87 }, 'a spring of the config, by name'));
check(() => assert.deepEqual(plain(live.windowsMove), { on: true, speed: 4.79, curve: 'spring:easy', style: '' }, 'follows windows'));
check(() => assert.equal(live.specialWorkspaceIn.speed, live.workspacesIn === undefined ? 0 : 1.94, 'follows workspaces over two steps'));
check(() => assert.equal(live.borderangle.on, false));
for (const bad of ['', '{}', '[]', '[1]', 'null']) check(() => assert.deepEqual(plain(m.parseLive(bad)), {}));

check(() => assert.deepEqual(plain(m.shown('windowsIn', {}, live)), { on: true, speed: 4.1, curve: 'spring:easy', style: 'popin', amount: 87, own: false }));
check(() => assert.equal(m.shown('borderangle', {}, {}).on, false));
check(() => assert.equal(m.shown('windowsIn', {}, null).speed, 8));
// Changing one part keeps what Hyprland did for the others.
const changed = m.withPart({}, live, 'windowsIn', 'speed', 2);
check(() => assert.deepEqual(plain(changed), { windowsIn: { on: true, speed: 2, curve: 'spring:easy', style: 'popin', amount: 87 } }));
check(() => assert.deepEqual(plain(m.lua({ animations: changed })), ['hl.animation({ leaf = "windowsIn", enabled = true, speed = 2, spring = "easy", style = "popin 87%" })']));
// DynoShell's own springs and curves are read back as what they are: kept by
// Hyprland's name, the line would fail once nothing else uses the spring.
check(() => {
    const answer = (bezier) => m.parseLive(JSON.stringify([[{ name: 'windowsIn', overridden: true, bezier, enabled: true, speed: 5, style: 'popin 80%' }], [{ name: 'dynoshell-own-3', X0: 0, Y0: 0, X1: 1, Y1: 1 }]]));
    const quick = { windowAnimation: 'popin', animationCurve: 'spring-bouncy' };
    const now = answer('spring:dynoshell-spring-bouncy');
    assert.equal(now.windowsIn.curve, 'spring-bouncy');
    const own = m.withPart(quick, now, 'windowsIn', 'style', 'slide');
    assert.equal(own.windowsIn.curve, 'spring-bouncy');
    const lines = plain(m.lua({ windowAnimation: 'popin', animationCurve: 'smooth', animations: own }));
    assert.ok(lines.some((l) => l.startsWith('hl.curve("dynoshell-spring-bouncy", ')) && lines.some((l) => l.includes('leaf = "windowsIn"') && l.includes('spring = "dynoshell-spring-bouncy"')), lines.join('\n'));
    assert.equal(answer('dynoshell-own-3').windowsIn.curve, 'own-3');
    const curves = [{ id: 'own-4', name: 'Hop', type: 'spring', mass: 1, stiffness: 100, damping: 8 }];
    assert.equal(m.withPart({ curves }, answer('spring:dynoshell-own-4'), 'windowsIn', 'speed', 3).windowsIn.curve, 'own-4');
    // A name that was kept all the same counts as no curve.
    assert.equal(m.curveOf('spring:dynoshell-spring-bouncy', []), null);
});
check(() => assert.deepEqual(plain(m.withPart({ animations: changed }, live, 'windowsIn', 'style', 'slide')).windowsIn, { on: true, speed: 2, curve: 'spring:easy', style: 'slide' }));
check(() => assert.deepEqual(plain(m.withPart({ animations: changed }, live, 'fadeIn', 'on', false)).fadeIn, { on: false }));
check(() => assert.equal(m.withPart({}, {}, 'borderangle', 'style', 'loop').borderangle.on, true));
check(() => assert.equal(m.summaryOf('windowsIn', m.shown('windowsIn', { animations: changed }, live), []), 'From my config, Pop in 87 %'));
check(() => assert.equal(m.summaryOf('fadeIn', { on: false }, []), 'Off'));

// ---- the feels ------------------------------------------------------------------------------
const { withValue } = load('components/data/InputSettings.js');
for (const f of m.FEELS) {
    let v = {};
    for (const [key, value] of Object.entries(plain(f.values))) v = withValue(v, key, value);
    check(() => assert.deepEqual(plain(v), plain(f.values), `${f.id}: every value is allowed`));
    check(() => assert.equal(m.feelOf(v), f.id));
    check(() => assert.ok(f.id === 'none' || m.curveOf(f.values.animationCurve, []) !== null));
}
check(() => assert.equal(m.feelOf({}), ''));

// ---- Lua --------------------------------------------------------------------------------
check(() => assert.deepEqual(plain(m.lua({})), []));
check(() => assert.deepEqual(plain(m.lua(null)), []));
check(() => assert.deepEqual(plain(m.lua({ curves: [{ id: 'own-1', name: 'J', type: 'spring', mass: 1, stiffness: 200, damping: 9 }], animations: {
    windowsIn: { on: true, speed: 4, curve: 'own-1', style: 'popin', amount: 60 }, fadeOut: { on: false }, workspacesIn: { on: true, speed: 3, curve: 'bezier(0.1,0.2,0.3,0.4)', style: 'slidefade', amount: 20 },
    borderangle: { on: true, speed: 50, curve: 'linear', style: 'loop' } } })), [
    'hl.curve("dynoshell-own-1", { type = "spring", mass = 1, stiffness = 200, damping = 9, dampening = 9 })',
    'hl.curve("dynoshell-config-2", { type = "bezier", points = { { 0.1, 0.2 }, { 0.3, 0.4 } } })',
    'hl.curve("dynoshell-linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })',
    'hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, spring = "dynoshell-own-1", style = "popin 60%" })',
    'hl.animation({ leaf = "workspacesIn", enabled = true, speed = 3, bezier = "dynoshell-config-2", style = "slidefade 20%" })',
    'hl.animation({ leaf = "fadeOut", enabled = false })',
    'hl.animation({ leaf = "borderangle", enabled = true, speed = 50, bezier = "dynoshell-linear", style = "loop" })']));
// One animation of its own comes after the quick choice for its group, so it counts.
const both = plain(m.lua({ windowAnimation: 'slide', animationCurve: 'overshoot', animationSpeed: 3, animations: { windowsOut: { on: false } } }));
check(() => assert.ok(both.length === 6 && both[0].startsWith('hl.curve("dynoshell-overshoot"') && both[5] === 'hl.animation({ leaf = "windowsOut", enabled = false })', both.join('\n')));
check(() => assert.match(plain(m.lua({ windowAnimation: 'slide', animationCurve: 'gone' }))[0], /^hl\.curve\("dynoshell",/));
// An animation that this Hyprland does not have is not sent.
check(() => assert.deepEqual(plain(m.lua({ animations: { shadowangle: { on: true, speed: 50, curve: 'linear', style: 'loop' } } }, null)), []));

console.log(`ok   window-animations: ${cases} cases`);
