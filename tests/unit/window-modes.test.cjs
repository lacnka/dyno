#!/usr/bin/env node
'use strict';

// Settings > Windows, the Automatic tab (R70): when Gaming and Power saver are
// on, what they lay over Hyprland's options, and the Lua that puts it back.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/WindowModes.js');
const I = load('components/data/InputSettings.js');
const W = load('components/data/WindowOptions.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const icons = fs.readdirSync(path.join(__dirname, '../../assets/icons/settings')).map((f) => f.replace('.svg', ''));

// ---- the rows ------------------------------------------------------------------------
for (const mode of m.MODES) {
    check(() => assert.ok(icons.includes(mode.icon), mode.icon));
    const rows = m.rowsOf(mode.id);
    check(() => assert.equal(new Set(rows.map((o) => o.key)).size, rows.length));
    for (const o of rows) {
        check(() => assert.ok(icons.includes(o.icon), `${o.key}: icon ${o.icon}`));
        check(() => assert.deepEqual(W.clean(o, o.def), o.def, `${o.key}: its default is valid`));
        if (o.type === 'text') check(() => assert.equal(W.clean(o, o.placeholder), o.placeholder));
    }
}
// Each effect names options that Settings knows too, or the switch for all animations.
const known = new Set(W.OPTIONS.map((o) => o.hypr).concat(['animations:enabled']));
for (const o of m.EFFECTS) for (const name of m.names(o.lua)) check(() => assert.ok(known.has(name), `${o.key}: ${name}`));

// ---- what is stored ---------------------------------------------------------------------
check(() => assert.deepEqual(plain(m.cleanModes({ gaming: { auto: true, which: 'games', apps: 'minecraft', blur: true, edges: true, nope: 1 }, saver: { below: 20, blur: 'x', profile: false }, other: { auto: true } })),
    { gaming: { auto: true, which: 'games', apps: 'minecraft', edges: true }, saver: { below: 20 } }, 'only what differs from the defaults'));
for (const junk of [null, undefined, 3, 'x', [], { gaming: null }, { gaming: { auto: false } }]) check(() => assert.deepEqual(plain(m.cleanModes(junk)), {}));
check(() => assert.equal(m.cleanModes({ gaming: { apps: 'a"] os.exit()' } }).gaming, undefined));
check(() => assert.deepEqual(plain(m.withPart({}, 'gaming', 'auto', true)), { gaming: { auto: true } }));
check(() => assert.deepEqual(plain(m.withPart({ gaming: { auto: true }, saver: { battery: true } }, 'gaming', 'auto', false)), { saver: { battery: true } }));
check(() => assert.deepEqual(plain(m.withPart({ saver: { below: 20 } }, 'saver', 'below', undefined)), {}));
check(() => assert.equal(m.shown({}, 'gaming').blur, true));
check(() => assert.equal(m.shown({ saver: { blur: false } }, 'saver').blur, false));
const option = (id, key) => m.rowsOf(id).find((o) => o.key === key);
check(() => assert.deepEqual([{}, { gaming: { auto: true } }, { gaming: { auto: true, which: 'games' } }].map((modes) => ['auto', 'which', 'apps', 'blur'].map((k) => m.usable(modes, 'gaming', option('gaming', k)))),
    [[true, false, false, true], [true, true, false, true], [true, true, true, true]]));

// Kept in the settings, and never in the file hyprland.lua loads.
const stored = I.withBlock({ gapsIn: 3 }, 'modes', { gaming: { auto: true } });
check(() => assert.deepEqual(plain(I.parse(I.serialize(stored))), { gapsIn: 3, modes: { gaming: { auto: true } } }));
check(() => assert.equal(I.fileText(stored, '', 'qs', {}).includes('dynoshell_mode'), false));
check(() => assert.equal(I.needsReload(stored, { gapsIn: 3 }), false, 'nothing of it is in Hyprland to forget'));

// ---- fullscreen apps --------------------------------------------------------------------------
const clients = (list) => JSON.stringify(list);
const now = [
    { class: 'firefox', title: 'A film', fullscreen: 2, workspace: { id: 1, name: '1' }, contentType: 'video' },
    { class: 'steam_app_730', title: 'CS', fullscreen: 2, workspace: { id: 5, name: '5' } },
    { class: 'foot', title: 'big', fullscreen: 1, workspace: { id: 2, name: '2' } },
    { class: 'mpv', title: '', fullscreen: 0, workspace: { id: 1, name: '1' } },
    { class: 'kitty', title: 'k', fullscreen: 3, workspace: { id: -99, name: 'special:special' } }];
const screens = [{ name: 'DP-1', activeWorkspace: { id: 1, name: '1' }, specialWorkspace: { id: 0, name: '' } }, { name: 'DP-2', activeWorkspace: { id: 2, name: '2' }, specialWorkspace: { id: -99, name: 'special:special' } }];
check(() => assert.deepEqual(plain(m.fullscreenApps(clients(now), clients(screens))), [{ app: 'firefox', title: 'A film', game: false }, { app: 'kitty', title: 'k', game: false }],
    'on a screen now, and not only maximised'));
// Hyprland 0.57: `name` is what bars show, `address` what it is.
check(() => assert.deepEqual(plain(m.fullscreenApps(clients([{ class: 'a.exe', title: '', fullscreen: 2, workspace: { address: '3', id: 3, name: 'Play' } }, { class: 'b', fullscreen: 2, workspace: { address: '4', id: 4, name: 'Play' } }]),
    clients([{ activeWorkspace: { address: '3', id: 3, name: 'Play' }, specialWorkspace: { address: '', name: '' } }]))), [{ app: 'a.exe', title: 'a.exe', game: true }]));
for (const [app, type, game] of [['steam_app_730', 'none', true], ['gamescope', '', true], ['Cyberpunk2077.exe', '', true], ['firefox', 'video', false], ['x', 'game', true], ['steam', '', false], ['executor', '', false]])
    check(() => assert.equal(m.fullscreenApps(clients([{ class: app, contentType: type, fullscreen: 2, workspace: { name: '1' } }]), clients([{ activeWorkspace: { name: '1' } }]))[0].game, game, app));
check(() => assert.deepEqual(plain(m.fullscreenApps('nope', '')), []));

// ---- when a mode is on ------------------------------------------------------------------------------
const facts = (more) => ({ forced: {}, fullscreen: [], onBattery: false, percent: -1, saverProfile: false, ...more });
const film = { app: 'firefox', title: 'A film', game: false };
const game = { app: 'steam_app_730', title: 'CS', game: true };
for (const [modes, f, on, why] of [
    [{}, facts({ fullscreen: [game], onBattery: true, percent: 1, saverProfile: true }), [], 'nothing by itself unless it was chosen'],
    [{}, facts({ forced: { gaming: true } }), ['gaming: You turned it on.'], 'by hand'],
    [{ gaming: { auto: true } }, facts({ fullscreen: [film] }), ['gaming: A film is fullscreen.'], 'any app'],
    [{ gaming: { auto: true, which: 'games' } }, facts({ fullscreen: [film] }), [], 'a film is not a game'],
    [{ gaming: { auto: true, which: 'games' } }, facts({ fullscreen: [film, game] }), ['gaming: CS is fullscreen.'], 'a game on another screen'],
    [{ gaming: { auto: true, which: 'games', apps: 'mine, Fire' } }, facts({ fullscreen: [film] }), ['gaming: A film is fullscreen.'], 'named by the person'],
    [{ gaming: { auto: true, which: 'games', apps: ' , ' } }, facts({ fullscreen: [film] }), [], 'empty names match nothing'],
    [{ saver: { battery: true } }, facts({ onBattery: true, percent: 90 }), ['saver: The computer runs on battery.'], 'unplugged'],
    [{ saver: { battery: true } }, facts({ percent: 90 }), [], 'plugged in'],
    [{ saver: { below: 20 } }, facts({ onBattery: true, percent: 19 }), ['saver: The battery is at 19 %.'], 'low'],
    [{ saver: { below: 20 } }, facts({ onBattery: true, percent: 20 }), [], 'not below'],
    [{ saver: { below: 20 } }, facts({ percent: 5 }), [], 'charging'],
    [{ saver: { below: 20 } }, facts({ onBattery: true }), [], 'a battery nobody knows'],
    [{ saver: { profile: true } }, facts({ saverProfile: true }), ['saver: The Power Saver profile is on.'], 'the profile'],
    [{ gaming: { auto: true }, saver: { battery: true } }, facts({ fullscreen: [film], onBattery: true }), ['gaming: A film is fullscreen.', 'saver: The computer runs on battery.'], 'both']])
    check(() => assert.deepEqual(plain(m.activeModes(modes, f).map((a) => a.id + ': ' + a.why)), on, why));

// ---- overrides and Lua ---------------------------------------------------------------------------------
const over = (modes, ...ids) => plain(m.overrides(modes, ids.map((id) => ({ id }))));
// R77: a mode that wants nothing dimmed also keeps the colours of windows without focus.
check(() => assert.equal(m.undimmed(over({ gaming: { solid: true } }, 'gaming')), true));
check(() => assert.equal(m.undimmed(over({ gaming: { solid: true } }, 'saver')), false, 'only while it is on'));
check(() => assert.equal(m.undimmed(over({}, 'gaming', 'saver')), false));
check(() => assert.equal(m.undimmed(undefined), false));
check(() => assert.deepEqual(over({}, 'gaming'), { 'decoration.blur.enabled': false, 'decoration.shadow.enabled': false, 'decoration.glow.enabled': false, 'animations.enabled': false, 'decoration.motion_blur.enabled': false }));
check(() => assert.deepEqual(over({}), {}));
check(() => assert.deepEqual(over({ gaming: { blur: false, shadow: false, animations: false }, saver: { blur: false, shadow: false, animations: false, edges: true } }, 'gaming', 'saver'), { 'general.gaps_in': 0, 'general.gaps_out': 0, 'decoration.rounding': 0 }, 'both together'));
check(() => assert.equal(m.key(over({}, 'gaming')) === m.key(over({}, 'saver')), true));
check(() => assert.equal(m.key({}), ''));
check(() => assert.equal(m.lua({}), m.offLua()));
const lua = m.lua({ 'general.gaps_in': 0, 'decoration.blur.enabled': false });
check(() => assert.ok(lua.startsWith(m.offLua()), 'what was there comes back first, so it is never kept twice'));
check(() => assert.ok(lua.includes('{ ["decoration.blur.enabled"] = false, ["general.gaps_in"] = 0 }') && lua.includes('hl.get_config(k)') && lua.includes('was ~= nil')));
check(() => assert.equal(lua.includes("'"), false, 'it can stand in a shell text'));

console.log(`ok   window-modes: ${cases} cases`);
