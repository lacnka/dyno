#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/Displays.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// A laptop panel and a 1440p monitor, as `hyprctl -j monitors all` prints them.
const hypr = JSON.stringify([
    { id: 1, name: 'DP-1', description: 'Dell Inc. DELL U2723QE ABC123', make: 'Dell Inc.', model: 'DELL U2723QE', serial: 'ABC123',
      width: 2560, height: 1440, physicalWidth: 600, physicalHeight: 340, refreshRate: 143.97300, x: 1536, y: 0, scale: 1.0,
      availableScales: [1, 1.25, 1.333333, 1.6, 2], transform: 0, focused: true, dpmsStatus: true, vrr: false, disabled: false,
      currentFormat: 'XRGB2101010', mirrorOf: 'none',
      availableModes: ['2560x1440@143.97Hz', '2560x1440@59.95Hz', '2560x1440@60.00Hz', '1920x1080@60.00Hz', '1920x1080@59.94Hz', '3840x1600@60.00Hz', 'garbage'],
      hardwareDetails: { vrrCapable: true, hdr: false } },
    { id: 0, name: 'eDP-1', description: 'BOE 0x0A1B', make: 'BOE', model: '0x0A1B', width: 1920, height: 1200, physicalWidth: 300, physicalHeight: 190,
      refreshRate: 60.0, x: 0, y: 0, scale: 1.25, transform: 0, focused: false, vrr: false, disabled: false, currentFormat: 'XRGB8888', mirrorOf: 'none',
      availableModes: ['1920x1200@60.00Hz', '1920x1200@48.00Hz'] },
    { id: 2, name: 'HDMI-A-1', description: 'Unknown', make: '', model: '', width: 1080, height: 1920, refreshRate: 60, x: 0, y: 0, scale: 1, transform: 1, disabled: true },
    { name: '-bad' },
    null,
]);
const mons = plain(m.parseMonitors(hypr));

// parsing
check(() => assert.deepEqual(mons.map(x => x.name), ['eDP-1', 'DP-1', 'HDMI-A-1']));
check(() => {
    const d = mons[1];
    assert.equal(d.refresh, 143.97);
    assert.equal(d.vrrCapable, true);
    assert.equal(d.tenBit, true);
    assert.equal(d.mirrorOf, '');
    assert.equal(d.modes.length, 6);
    assert.deepEqual(d.modes[0], { width: 2560, height: 1440, refresh: 143.97 });
    assert.equal(d.logicalWidth, 2560);
    assert.deepEqual(d.scales, [1, 1.25, 1.333333, 1.6, 2]);
});
check(() => {
    const p = mons[0];
    assert.equal(p.logicalWidth, 1536);
    assert.equal(p.logicalHeight, 960);
    assert.equal(p.tenBit, false);
    assert.deepEqual(p.scales, []);
});
// a portrait rotation swaps the logical size
check(() => {
    const h = mons[2];
    assert.equal(h.disabled, true);
    assert.equal(h.transform, 1);
    assert.equal(h.logicalWidth, 1920);
    assert.equal(h.logicalHeight, 1080);
});
check(() => assert.deepEqual(plain(m.parseMonitors('nope')), []));
check(() => assert.deepEqual(plain(m.parseMonitors('{}')), []));
check(() => assert.equal(m.parseMode('1920x1080@60.00Hz').refresh, 60));
check(() => assert.equal(m.parseMode('1920x1080'), null));

// names for people
check(() => assert.equal(m.label(mons[1]), 'Dell Inc. DELL U2723QE'));
check(() => assert.equal(m.label({ name: 'HDMI-A-1', make: '', model: '', description: '' }), 'HDMI-A-1'));
check(() => assert.equal(m.label({ name: 'DP-2', make: 'Unknown', model: '', description: 'LG ULTRAGEAR (DP-2)' }), 'LG ULTRAGEAR'));
check(() => assert.equal(m.isBuiltIn(mons[0]), true));
check(() => assert.equal(m.isBuiltIn(mons[1]), false));
check(() => assert.equal(m.diagonalInches(mons[1]), 27.2));
check(() => assert.equal(m.diagonalInches({}), 0));
check(() => assert.equal(m.aspect(2560, 1440), '16:9'));
check(() => assert.equal(m.aspect(1920, 1200), '16:10'));
check(() => assert.equal(m.aspect(3440, 1440), '21:9'));
check(() => assert.equal(m.aspect(1366, 768), '16:9'));
check(() => assert.equal(m.aspect(1000, 700), '10:7'));
check(() => assert.equal(m.aspect(0, 1), ''));

// choices
check(() => assert.deepEqual(plain(m.resolutions(mons[1])).map(r => r.value), ['3840x1600', '2560x1440', '1920x1080']));
check(() => assert.equal(m.resolutions(mons[1])[1].label, '2560 × 1440 (16:9)'));
// twins that read the same keep their decimals
check(() => assert.deepEqual(plain(m.refreshRates(mons[1], '2560x1440')).map(r => r.label), ['144 Hz', '60.00 Hz', '59.95 Hz']));
check(() => assert.deepEqual(plain(m.refreshRates(mons[1], '1920x1080')).map(r => r.value), ['60.00', '59.94']));
check(() => assert.deepEqual(plain(m.refreshRates(mons[1], '800x600')), []));
check(() => assert.equal(m.closestRate(mons[1], '2560x1440', 144), '143.97'));
check(() => assert.equal(m.closestRate(mons[1], '1920x1080', 144), '60.00'));
check(() => assert.equal(m.closestRate(mons[1], '800x600', 60), ''));
check(() => assert.deepEqual(plain(m.scaleOptions(mons[1])).map(s => s.value), ['1', '1.25', '1.3333', '1.6', '2']));
check(() => assert.equal(m.scaleOptions(mons[1])[1].label, '125 %'));
// the current scale is offered even when not in the list
check(() => assert.ok(plain(m.scaleOptions({ scale: 1.1, scales: [] })).some(s => s.value === '1.1')));
check(() => assert.equal(m.scaleOptions(mons[0]).length, m.DEFAULT_SCALES.length));
check(() => assert.equal(m.ROTATIONS.length, 8));

// stored rules
// R75: Hyprland names the mirrored display by its number.
check(() => {
    const two = m.parseMonitors(JSON.stringify([{ id: 0, name: 'eDP-1', mirrorOf: 'none' }, { id: 1, name: 'HDMI-A-1', mirrorOf: '0' }, { id: 2, name: 'DP-3', mirrorOf: '7' }]));
    assert.deepEqual(plain(two.map((o) => [o.name, o.mirrorOf]).sort()), [['DP-3', ''], ['HDMI-A-1', 'eDP-1'], ['eDP-1', '']]);
});
check(() => assert.deepEqual(plain(m.parseRules('{"DP-1":{"mode":"2560x1440@143.97","scale":"1.25","transform":1,"vrr":1,"bitdepth":10,"position":"-1920x0","mirror":"","junk":5}}')),
    { 'DP-1': { mode: '2560x1440@143.97', position: '-1920x0', scale: 1.25, transform: 1, vrr: 1, bitdepth: 10, mirror: '' } }));
check(() => assert.deepEqual(plain(m.parseRules('{"bad name":{"scale":1},"DP-2":{"mode":"evil\\"x","transform":9,"vrr":7,"bitdepth":12,"scale":9,"mirror":"a b"},"HDMI-A-1":{"disabled":true}}')),
    { 'HDMI-A-1': { disabled: true } }));
check(() => assert.deepEqual(plain(m.parseRules('[]')), {}));
check(() => assert.deepEqual(plain(m.parseRules('x')), {}));
check(() => assert.equal(m.serializeRules({ b: { scale: 2 }, a: { transform: 0 } }), '{"a":{"transform":0},"b":{"scale":2}}'));
check(() => {
    let r = m.withChange({}, 'DP-1', { scale: 1.5 });
    r = m.withChange(r, 'DP-1', { transform: 1 });
    assert.deepEqual(plain(r), { 'DP-1': { scale: 1.5, transform: 1 } });
    r = m.withChange(r, 'DP-1', { scale: null, transform: null });
    assert.deepEqual(plain(r), {});
    assert.deepEqual(plain(m.withChange({}, '../x', { scale: 1 })), {});
});

// Lua
check(() => assert.deepEqual(plain(m.fullRule(mons[1], { scale: 1.25 })),
    { output: 'DP-1', mode: '2560x1440@143.97', position: '1536x0', scale: 1.25, transform: 0 }));
check(() => assert.deepEqual(plain(m.fullRule(mons[1], { disabled: true, scale: 2 })), { output: 'DP-1', disabled: true }));
check(() => assert.deepEqual(plain(m.fullRule(mons[1], { mirror: 'eDP-1', vrr: 2, bitdepth: 8 })),
    { output: 'DP-1', mode: '2560x1440@143.97', position: '1536x0', scale: 1, transform: 0, vrr: 2, bitdepth: 8, mirror: 'eDP-1' }));
check(() => assert.equal(m.monitorLua(m.fullRule(mons[1], { mirror: '' })).indexOf('mirror = ""') > 0, true));
check(() => assert.equal(m.monitorLua({ output: 'DP-1', mode: '2560x1440@143.97', position: '0x0', scale: 1.25, transform: 1, vrr: 1, bitdepth: 10 }),
    'hl.monitor({ output = "DP-1", mode = "2560x1440@143.97", position = "0x0", scale = "1.25", transform = 1, vrr = 1, bitdepth = 10 })'));
check(() => assert.equal(m.monitorLua({ output: 'HDMI-A-1', disabled: true, mode: 'x' }), 'hl.monitor({ output = "HDMI-A-1", disabled = true })'));
check(() => {
    const lua = m.configLua({ 'DP-1': { scale: 1.25 }, 'DP-9': { transform: 1 } }, mons);
    assert.equal(lua, 'hl.monitor({ output = "DP-1", mode = "2560x1440@143.97", position = "1536x0", scale = "1.25", transform = 0 })\n'
        + 'hl.monitor({ output = "DP-9", mode = "preferred", position = "auto", scale = "auto", transform = 1 })');
});
check(() => assert.equal(m.configLua({}, mons), ''));
check(() => {
    const text = m.fileText({ 'DP-1': { scale: 2 } }, mons, '/home/u/.config/dynoshell/monitors.lua');
    assert.match(text, /^-- Written by DynoShell/);
    assert.match(text, /pcall\(dofile, "\/home\/u\/\.config\/dynoshell\/monitors\.lua"\)/);
    assert.match(text, /scale = "2"/);
    assert.ok(text.endsWith('\n'));
});

// a display that is off comes back with its preferred mode
check(() => assert.deepEqual(plain(m.fullRule(mons[2], {})), { output: 'HDMI-A-1', mode: 'preferred', position: 'auto', scale: 'auto', transform: 1 }));
check(() => assert.equal(m.monitorLua(m.fullRule(mons[2], { scale: 2 })), 'hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto", scale = "2", transform = 1 })'));
// revert: how it is now
check(() => assert.deepEqual(plain(m.revertRule(mons[1], { scale: 2 }, {})), { output: 'DP-1', mode: '2560x1440@143.97', position: '1536x0', scale: 1, transform: 0 },
    'what was not tried is not spoken of: `misc.vrr = 2` of the person stays'));
check(() => assert.equal(m.revertRule(mons[1], { scale: 2, vrr: 2 }, { vrr: 2 }).vrr, 2));
check(() => assert.deepEqual(plain(m.revertRule(mons[1], { vrr: 1, bitdepth: 8, mirror: 'eDP-1' }, {})), { output: 'DP-1', mode: '2560x1440@143.97', position: '1536x0', scale: 1, transform: 0, vrr: 0, bitdepth: 10, mirror: '' }));
check(() => assert.deepEqual(plain(m.revertRule(mons[2], { disabled: false }, {})), { output: 'HDMI-A-1', disabled: true }));
check(() => assert.equal(m.canDisable(mons, 'DP-1'), true));
check(() => assert.equal(m.canDisable([mons[1], mons[2]], 'DP-1'), false));
check(() => assert.equal(m.canDisable([], 'DP-1'), false));

// arrangement
const rects = [{ x: 0, y: 0, w: 1536, h: 960 }, { x: 1536, y: 0, w: 2560, h: 1440 }];
// dropped a bit apart on the right: pulled against the edge, tops lined up
check(() => assert.deepEqual(plain(m.snapPosition(rects, 0, 4200, 30)), { x: 4096, y: 0 }));
// dropped left of the big one with its bottom almost level: against its left edge, bottoms lined up
check(() => assert.deepEqual(plain(m.snapPosition(rects, 0, -300, 470)), { x: 0, y: 480 }));
// dropped above
check(() => assert.deepEqual(plain(m.snapPosition(rects, 0, 2000, -1000)), { x: 2000, y: -960 }));
// dropped on top of the other: moved out, never overlapping
check(() => {
    const p = m.snapPosition(rects, 0, 2000, 200);
    assert.equal(m.overlapsAny(rects, 0, p.x, p.y), false);
});
// alone: kept where dropped
check(() => assert.deepEqual(plain(m.snapPosition([{ x: 0, y: 0, w: 10, h: 10 }], 0, 5.4, 3.6)), { x: 5, y: 4 }));
check(() => assert.deepEqual(plain(m.bounds(rects)), { x: 0, y: 0, w: 4096, h: 1440 }));
check(() => assert.deepEqual(plain(m.bounds([])), { x: 0, y: 0, w: 0, h: 0 }));

// night light
check(() => assert.equal(m.clampTemperature(4321), 4300));
check(() => assert.equal(m.clampTemperature(100), 1500));
check(() => assert.equal(m.clampTemperature(99999), 6500));
check(() => assert.equal(m.clampTemperature('x'), 4000));
check(() => assert.deepEqual(plain(m.startCommand(3999)), ['hyprsunset', '-t', '4000']));
check(() => assert.deepEqual(plain(m.temperatureCommand(5000)), ['hyprctl', 'hyprsunset', 'temperature', '5000']));
check(() => assert.deepEqual(plain(m.IDENTITY_COMMAND), ['hyprctl', 'hyprsunset', 'identity']));

// R75: a display that was switched off comes back when no other one is left.
{
    const panel = (disabled) => ({ name: 'eDP-1', width: 1920, height: 1200, refresh: 60, x: 0, y: 0, scale: 1.25, transform: 0, disabled });
    const desk = { name: 'DP-1', width: 2560, height: 1440, refresh: 60, x: 0, y: 0, scale: 1, transform: 0, disabled: false };
    const off = { 'eDP-1': { disabled: true, scale: 1.5 } };

    check(() => assert.equal(m.usableRules(off, [panel(false), desk]), off));
    check(() => assert.deepEqual(plain(m.usableRules(off, [panel(true)])), { 'eDP-1': { scale: 1.5 } }));
    check(() => assert.deepEqual(plain(m.usableRules({ 'eDP-1': { disabled: true } }, [panel(true)])), {}));
    check(() => assert.deepEqual(plain(m.usableRules(off, [panel(true), { ...desk, name: 'HEADLESS-2' }])), { 'eDP-1': { scale: 1.5 } }));
    check(() => assert.deepEqual(plain(m.usableRules(off, [panel(true), { ...desk, name: 'FALLBACK' }])), { 'eDP-1': { scale: 1.5 } }));
    // The person's own config switched the other one off: it is not a screen that is left.
    check(() => assert.deepEqual(plain(m.usableRules(off, [panel(true), { ...desk, disabled: true }])), { 'eDP-1': { scale: 1.5 } }));
    check(() => assert.equal(m.usableRules(off, []), off));
    check(() => assert.equal(m.plugLua(off, [panel(true), desk]), ''));
    check(() => assert.equal(m.plugLua(off, [panel(false)]), ''));
    check(() => assert.equal(m.plugLua(off, [panel(false), desk]), 'hl.monitor({ output = "eDP-1", disabled = true })'));
    check(() => assert.equal(m.plugLua(off, [panel(true)]), 'hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = "1.5", transform = 0 })'));
    check(() => assert.equal(m.plugLua({ 'DP-1': { scale: 2 } }, [{ ...desk, disabled: true }]), '', 'only what was switched off here'));
    // The mark is of what is stored, not of what the displays do now.
    const mark = (monitors) => /DYNOSHELL_MONITORS = "(\w{8})"\n$/.exec(m.fileText(off, monitors, '/x'))[1];
    check(() => assert.equal(mark([]), mark([panel(false), desk])));
    check(() => assert.ok(m.reapplyLua(off, [panel(true)]).startsWith(`if not (DYNOSHELL_CONFIG and DYNOSHELL_MONITORS == "${mark([])}") then\nhl.monitor({ output = "eDP-1", mode`)));
}

// R78: a display that is as its rule wants it is left alone. (Every rule that is
// sent sets the mode anew, and the screen is dark for a moment.)
{
    const dp = mons[1];
    const met = (rule, monitor) => m.meets(monitor || dp, rule);
    check(() => assert.equal(met({ mode: '2560x1440@143.97' }), true));
    check(() => assert.equal(met({ mode: '2560x1440@144.00' }), true));       // Hyprland takes the closest
    check(() => assert.equal(met({ mode: '2560x1440@60.00' }), false));
    check(() => assert.equal(met({ mode: '1920x1080@60.00' }), false));
    check(() => assert.equal(met({ mode: 'preferred' }), true));
    check(() => assert.equal(met({ mode: 'highrr' }), true));
    check(() => assert.equal(met({ mode: 'highres' }), false));               // 3840x1600
    // 59.95 and 60.00 are two modes; a mode that nothing is close to is one of its own.
    const sixty = Object.assign({}, dp, { refresh: 59.95 });
    check(() => assert.equal(met({ mode: '2560x1440@60.00' }, sixty), false));
    check(() => assert.equal(met({ mode: '2560x1440@59.95' }, sixty), true));
    check(() => assert.equal(met({ mode: '2560x1440' }, Object.assign({}, dp, { refresh: 60 })), true));
    check(() => assert.equal(met({ mode: '2560x1440@75.00' }), false));
    check(() => assert.equal(met({ scale: 1, transform: 0, position: dp.x + 'x' + dp.y }), true));
    check(() => assert.equal(met({ scale: 1.25 }), false));
    check(() => assert.equal(met({ scale: 1.3333 }, Object.assign({}, dp, { scale: 1.33 })), true));   // what hyprctl prints
    check(() => assert.equal(met({ transform: 1 }), false));
    check(() => assert.equal(met({ position: '0x5000' }), false));
    check(() => assert.equal(met({ position: 'auto' }), true));
    check(() => assert.equal(met({ bitdepth: 10 }), true));
    check(() => assert.equal(met({ bitdepth: 8 }), false));
    check(() => assert.equal(met({ vrr: 0 }), true));
    check(() => assert.equal(met({ vrr: 1 }), false));
    check(() => assert.equal(met({ vrr: 1 }, Object.assign({}, dp, { vrr: true })), true));
    check(() => assert.equal(met({ vrr: 1 }, Object.assign({}, dp, { vrrImpossible: true })), true));
    check(() => assert.equal(met({ mirror: '' }), true));
    check(() => assert.equal(met({ mirror: 'eDP-1' }), false));
    check(() => assert.equal(met({ mirror: 'eDP-1', position: '9x9' }, Object.assign({}, dp, { mirrorOf: 'eDP-1' })), true));
    check(() => assert.equal(met({ disabled: true }), false));
    check(() => assert.equal(met({ disabled: true }, mons[2]), true));
    check(() => assert.equal(met({ scale: 1 }, mons[2]), false));             // it is off and should be on

    check(() => assert.equal(m.reapplyLua({ 'DP-1': { mode: '2560x1440@143.97', scale: 1 } }, mons), ''));
    const lua = m.reapplyLua({ 'DP-1': { mode: '2560x1440@143.97' }, 'eDP-1': { scale: 1.5 }, 'DP-7': { scale: 2 } }, mons);
    check(() => assert.ok(!lua.includes('"DP-1"') && lua.includes('"eDP-1"') && lua.includes('"DP-7"'), lua));
}

console.log(`ok   displays: ${cases} cases`);
