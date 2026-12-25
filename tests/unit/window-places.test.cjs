#!/usr/bin/env node
'use strict';

// Settings > Windows, the Workspaces tab (R70): settings for one workspace,
// screen or scratchpad and for a window on its own, as they are stored, shown
// and written for Hyprland.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/WindowPlaces.js');
const I = load('components/data/InputSettings.js');
const W = load('components/data/WindowOptions.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const known = JSON.parse(fs.readFileSync(path.join(__dirname, 'fixtures/hyprland-rules.json'), 'utf8'));
const icons = fs.readdirSync(path.join(__dirname, '../../assets/icons/settings')).map((f) => f.replace('.svg', ''));
const context = { accent: '#33CCFF' };
const effective = { gapsIn: 5, gapsOut: 20, gapsOutTop: 30, gapsOutBottom: 20, gapsOutLeft: 20, gapsOutRight: 20, gapsFloat: 0, rounding: 12, roundingPower: 2, borderSize: 3,
    borderActive: { colours: ['#FF0000'], angle: 0 }, borderInactive: { colours: ['#222222'], angle: 0 }, windowLayout: 'dwindle', activeOpacity: 1, inactiveOpacity: 0.8, windowShadow: true, windowBlur: true };
const ALL = ['workspace:3', 'workspace:web', 'screen:DP-1', 'special:*', 'special:magic', 'alone:one', 'alone:full'];

// ---- the rows --------------------------------------------------------------------
for (const at of ALL) {
    const table = m.tableOf(at);
    check(() => assert.equal(new Set(table.map((o) => o.key)).size, table.length, `${at}: every key once`));
    check(() => assert.equal(new Set(table.map((o) => o.title)).size, table.length, `${at}: every title once`));
    for (const o of table) {
        check(() => assert.ok(icons.includes(o.icon), `${o.key}: icon ${o.icon}`));
        check(() => assert.ok(o.def !== undefined, `${o.key}: has a default`));
        if (o.like) check(() => assert.ok(W.OPTIONS.some((x) => x.key === o.like && x.title), `${o.key}: ${o.like} is a window option`));
        if (o.type === 'text') check(() => assert.ok(o.problem && W.clean(o, o.placeholder) === o.placeholder, `${o.key}: its example is valid`));
    }
}
check(() => assert.deepEqual(plain(m.groupsOf('workspace:1').map((g) => g.id)), ['home', 'space', 'look']));
check(() => assert.deepEqual(plain(m.groupsOf('screen:DP-1').map((g) => g.id)), ['space', 'look']));
// A window on its own has no layout, and no gap to another window.
check(() => assert.deepEqual(plain(m.rowsOf('alone:one', 'space', false).map((o) => o.key)), ['gapsOut']));
check(() => assert.deepEqual(plain(m.rowsOf('alone:one', 'space', true).map((o) => o.key)), ['gapsOutTop', 'gapsOutBottom', 'gapsOutLeft', 'gapsOutRight']));

// ---- names -----------------------------------------------------------------------
for (const [name, good] of [['1', true], ['999999999', true], ['0', false], ['-1', false], ['1.5', false], ['+3', false], ['web', true], ['1: mail', true], ['🌐', true], ['special', false], ['special:x', false],
    ['a"b', false], ['a\\b', false], ['a[1]', false], ['', false], [' web', false], ['x'.repeat(33), false]])
    check(() => assert.equal(m.goodName(name), good, name));
for (const [at, good] of [['workspace:3', true], ['workspace:', false], ['screen:HDMI-A-1', true], ['screen:a b', false], ['screen:DP-1]', false], ['special:*', true], ['special:magic', true], ['special:', false],
    ['alone:one', true], ['alone:two', false], ['other:1', false], ['3', false], [3, false], [null, false]])
    check(() => assert.equal(m.cleanAt(at) !== '', good, String(at)));

// ---- cleaning and order ----------------------------------------------------------
const messy = m.cleanPlaces([{ at: 'alone:one', set: { gapsOut: 0 } }, { at: 'workspace:10', set: { gapsOut: 9999 } }, { at: 'workspace:web', set: { borderSize: 2 } }, { at: 'workspace:2', set: { layout: 'master', bad: 1, keep: false } },
    { at: 'workspace:2', set: { gapsOut: 1 } }, { at: 'special:magic', set: { gapsOut: 5 } }, { at: 'special:*', set: { gapsOut: 6 } }, { at: 'screen:DP-1', set: { screen: 'DP-2', gapsIn: 3 } }, { at: 'workspace:7', set: {} }, 'x', null, { at: 'nope' }]);
check(() => assert.deepEqual(plain(messy.map((p) => p.at)), ['screen:DP-1', 'special:*', 'special:magic', 'workspace:2', 'workspace:10', 'workspace:web', 'alone:one']));
check(() => assert.deepEqual(plain(m.setOf(messy, 'workspace:2')), { layout: 'master' }, 'the first of two counts'));
check(() => assert.equal(m.setOf(messy, 'workspace:10').gapsOut, 500));
check(() => assert.deepEqual(plain(m.setOf(messy, 'screen:DP-1')), { gapsIn: 3 }, 'a screen does not live on a screen'));
check(() => assert.deepEqual(plain(m.cleanPlaces(messy)), plain(messy)));
check(() => assert.deepEqual(plain(m.cleanPlaces('x')), []));
check(() => assert.equal(m.cleanPlaces(Array.from({ length: 90 }, (_, i) => ({ at: 'workspace:' + (i + 1), set: { gapsOut: 1 } }))).length, m.MAX_PLACES));

// ---- what a row shows, and changing it --------------------------------------------
const now = m.shown('workspace:3', {}, effective);
check(() => assert.deepEqual([now.gapsOut, now.gapsIn, now.gapsOutTop, now.rounding, now.borderSize, now.opacity, now.layout], [20, 5, 30, 12, 3, 100, '']));
check(() => assert.equal(m.shown('workspace:3', { gapsOut: 4 }, effective).gapsOutTop, 4, 'the edges follow the gap chosen here'));
check(() => assert.equal(m.shown('workspace:3', {}, {}).gapsOut, 20));
check(() => assert.deepEqual(plain(m.withPart('workspace:3', {}, 'gapsOutTop', 0, effective)), { gapsOutTop: 0, gapsOutBottom: 20, gapsOutLeft: 20, gapsOutRight: 20 }, 'the other edges stay as they were'));
check(() => assert.deepEqual(plain(m.withPart('workspace:3', { gapsOut: 4 }, 'gapsOutTop', 0, effective)), { gapsOut: 4, gapsOutTop: 0 }));
const edges = m.withPart('workspace:3', {}, 'gapsOutLeft', 0, effective);
check(() => assert.deepEqual(plain(m.withPart('workspace:3', edges, 'gapsOutLeft', undefined, effective)), {}, 'the last edge taken back: as everywhere'));
check(() => assert.deepEqual(plain(m.withPart('workspace:3', m.withPart('workspace:3', edges, 'gapsOutBottom', 7, effective), 'gapsOutLeft', undefined, effective)),
    { gapsOutTop: 30, gapsOutBottom: 7, gapsOutLeft: 20, gapsOutRight: 20 }));
check(() => assert.deepEqual(plain(m.withPart('workspace:3', { gapsOut: 5, gapsOutTop: 50 }, 'gapsOut', undefined, effective)),
    { gapsOutTop: 50, gapsOutBottom: 20, gapsOutLeft: 20, gapsOutRight: 20 }, 'the edges that followed it are as everywhere again'));
check(() => assert.deepEqual(plain(m.withPart('workspace:3', { gapsOut: 4 }, 'gapsOut', undefined, effective)), {}));
check(() => assert.deepEqual(plain(m.withPart('workspace:3', {}, 'borderInactive', { colours: ['black'], angle: 0 }, effective)), { borderActive: { colours: ['#FF0000'], angle: 0 }, borderInactive: { colours: ['black'], angle: 0 } }));
check(() => assert.deepEqual(plain(m.withPart('workspace:3', { screen: 'DP-1', first: true, keep: true }, 'screen', '', effective)), { keep: true }));
check(() => assert.equal(m.usable('workspace:3', {}, 'first', effective), false));
check(() => assert.equal(m.usable('workspace:3', { screen: 'DP-1' }, 'first', effective), true));
check(() => assert.equal(m.usable('workspace:3', {}, 'side', effective), false));
check(() => assert.equal(m.usable('workspace:3', { layout: 'master' }, 'side', effective), true));
check(() => assert.equal(m.usable('workspace:3', {}, 'direction', { windowLayout: 'scrolling' }), true));
check(() => assert.equal(m.usable('workspace:3', { layout: 'master' }, 'direction', { windowLayout: 'scrolling' }), false));
check(() => assert.deepEqual(plain(m.withSet([], 'workspace:3', { gapsOut: 1 })), [{ at: 'workspace:3', set: { gapsOut: 1 } }]));
check(() => assert.deepEqual(plain(m.withSet([{ at: 'workspace:3', set: { gapsOut: 1 } }], 'workspace:3', {})), []));

// ---- words ------------------------------------------------------------------------
for (const [at, set, title] of [['workspace:3', {}, 'Workspace 3'], ['workspace:3', { label: 'Mail' }, 'Workspace 3: Mail'], ['workspace:web', {}, 'web'], ['screen:DP-1', {}, 'DP-1'], ['special:*', {}, 'Every scratchpad'],
    ['special:special', {}, 'The scratchpad'], ['special:magic', {}, 'Scratchpad magic'], ['alone:one', {}, 'A window on its own'], ['alone:full', {}, 'A maximised window']])
    check(() => assert.equal(m.titleOf(at, set), title));
check(() => assert.equal(m.summaryOf('workspace:3', { layout: 'master', gapsOut: 0, noShadow: true }), 'Layout here: master, gaps at the screen edge 0 px, no shadow'));
check(() => assert.equal(m.summaryOf('workspace:3', {}), ''));

// ---- the picture --------------------------------------------------------------------
const pic = m.picture('workspace:3', { layout: 'master', side: 'right', gapsOut: 2, rounding: 0, noShadow: true, noBlur: true, opacity: 50 }, effective);
check(() => assert.deepEqual([pic.windowLayout, pic.masterOrientation, pic.gapsOut, pic.gapsOutTop, pic.rounding, pic.windowShadow, pic.windowBlur, pic.activeOpacity, pic.inactiveOpacity, pic.borderSize],
    ['master', 'right', 2, 2, 0, false, false, 0.5, 0.4, 3]));
check(() => assert.equal(m.picture('workspace:3', { plain: true }, effective).borderSize, 0));
check(() => assert.equal(effective.rounding, 12, 'the values themselves stay'));

// ---- edge to edge ----------------------------------------------------------------------
const edge = m.withEdgeToEdge([{ at: 'workspace:3', set: { gapsOut: 1 } }, { at: 'alone:one', set: { gapsOutTop: 4, opacity: 90 } }], true);
check(() => assert.equal(m.isEdgeToEdge(edge), true));
check(() => assert.equal(m.isEdgeToEdge([]), false));
check(() => assert.deepEqual(plain(m.setOf(edge, 'alone:one')), { gapsOut: 0, rounding: 0, borderSize: 0, noShadow: true, opacity: 90 }));
check(() => assert.deepEqual(plain(m.withEdgeToEdge(edge, false)), [{ at: 'workspace:3', set: { gapsOut: 1 } }, { at: 'alone:one', set: { opacity: 90 } }]));

// ---- Lua --------------------------------------------------------------------------------
const lua = (places) => plain(m.lua(places, null, context));
check(() => assert.deepEqual(lua([{ at: 'workspace:3', set: { screen: 'DP-1', first: true, keep: true, label: 'Mail "1"', layout: 'master', side: 'center', gapsIn: 2, gapsOut: 4, switchStyle: 'slidefade 20%', rounding: 9 } }]), [
    'hl.workspace_rule({ workspace = "3", monitor = "DP-1", default = true, persistent = true })',
    'hl.workspace_rule({ workspace = "r[3-3]", layout = "master", layout_opts = { orientation = "center" }, gaps_in = 2, gaps_out = 4, animation = "slidefade 20%" })',
    'hl.window_rule({ name = "dynoshell-workspace:3", match = { workspace = "r[3-3]" }, rounding = 9 })'], 'a name with quotes is dropped'));
check(() => assert.deepEqual(lua([{ at: 'workspace:web', set: { label: 'Browser', direction: 'down', gapsOutTop: 1, gapsOutBottom: 2, gapsOutLeft: 3, gapsOutRight: 4, gapsFloat: 7 } }]), [
    'hl.workspace_rule({ workspace = "name:web", default_name = "Browser" })',
    'hl.workspace_rule({ workspace = "name:web", layout_opts = { direction = "down" }, gaps_out = { top = 1, bottom = 2, left = 3, right = 4 }, float_gaps = 7 })']));
check(() => assert.deepEqual(lua([{ at: 'alone:one', set: { gapsOut: 0, borderSize: 0 } }, { at: 'alone:full', set: { gapsOut: 0 } }, { at: 'special:*', set: { gapsOut: 80 } }, { at: 'special:magic', set: { gapsOut: 90 } }, { at: 'screen:DP-1', set: { gapsOut: 5 } }]), [
    'hl.workspace_rule({ workspace = "m[DP-1]", gaps_out = 5 })',
    'hl.workspace_rule({ workspace = "s[true]", gaps_out = 80 })',
    'hl.workspace_rule({ workspace = "special:magic", gaps_out = 90 })',
    'hl.workspace_rule({ workspace = "w[tv1]s[false]", gaps_out = 0 })',
    'hl.window_rule({ name = "dynoshell-alone:one", match = { workspace = "w[tv1]s[false]", float = false }, border_size = 0 })',
    'hl.workspace_rule({ workspace = "f[1]s[false]", gaps_out = 0 })']));
// "First on that screen" means nothing without a screen.
check(() => assert.deepEqual(lua([{ at: 'workspace:3', set: { first: true } }]), []));

// Every row alone gives Lua with fields Hyprland knows.
const example = (o) => o.type === 'bool' ? true : o.choices ? o.choices[1][0] : o.type === 'text' ? o.placeholder : o.type === 'colours' ? { colours: ['#FF0000', 'theme'], angle: 45 } : Math.min(o.max, o.def + 1);
for (const at of ALL)
    for (const o of m.tableOf(at)) {
        const set = m.withPart(at, {}, o.key, example(o), effective);
        check(() => assert.ok(o.key in set || o.key === 'first', `${at} ${o.key}: is kept`));
        const lines = plain(m.lua([{ at, set }], null, context));
        if (['first'].includes(o.key) || o.since) continue;
        check(() => assert.ok(lines.length > 0, `${at} ${o.key}: does something`));
        for (const line of lines) {
            const names = [...line.replace(/match = \{[^}]*\}, /, '').replace(/layout_opts = \{[^}]*\}|gaps_out = \{[^}]*\}/g, (x) => x.split(' ')[0] + ' = 1').matchAll(/[{,] ([a-z_]+) = /g)].map((x) => x[1]);
            const fields = line.startsWith('hl.workspace_rule') ? known.workspace_fields : { name: '0.55', ...known.window_effects };
            for (const name of names) check(() => assert.ok(fields[name], `${at} ${o.key}: ${name}`));
        }
    }

// ---- when Hyprland must reload --------------------------------------------------------------
const P = (...list) => ({ places: m.cleanPlaces(list.map(([at, set]) => ({ at, set }))) });
const rule = { match: { app: 'foot' }, set: { opacity: 80 } };
for (const [before, after, reload, why] of [
    [{}, P(['workspace:1', { gapsOut: 1 }]), false, 'the first place is only sent'],
    [P(['workspace:1', { gapsOut: 1 }]), P(['workspace:1', { gapsOut: 2 }]), false, 'a new value'],
    [P(['workspace:1', { gapsOut: 1 }]), P(['workspace:1', { gapsOut: 1, gapsIn: 2 }]), false, 'one more value'],
    [P(['workspace:1', { gapsOut: 1, gapsIn: 2 }]), P(['workspace:1', { gapsOut: 1 }]), true, 'a value taken out'],
    [P(['workspace:1', { gapsOut: 1 }]), {}, true, 'the place taken out'],
    [P(['workspace:1', { gapsOut: 1 }]), P(['workspace:1', { gapsOut: 1 }], ['workspace:2', { gapsOut: 1 }]), false, 'a place after it'],
    [P(['workspace:2', { gapsOut: 1 }]), P(['workspace:1', { gapsOut: 1 }], ['workspace:2', { gapsOut: 1 }]), true, 'a place before it'],
    [P(['workspace:1', { gapsOut: 1 }], ['alone:one', { gapsOut: 0 }]), P(['workspace:1', { gapsOut: 1 }], ['workspace:2', { gapsOut: 1 }], ['alone:one', { gapsOut: 0 }]), true, 'a place in between'],
    [P(['workspace:1', { gapsOutTop: 1 }]), P(['workspace:1', { gapsOut: 1 }]), false, 'one gap for four'],
    [{ windowRules: [rule] }, { windowRules: [rule], ...P(['workspace:1', { rounding: 1 }]) }, true, 'how windows look there stands before the rules for apps'],
    [{ windowRules: [rule] }, { windowRules: [rule], ...P(['workspace:1', { gapsOut: 1 }]) }, false, 'gaps do not mind the rules for apps'],
    [P(['workspace:1', { rounding: 1 }]), { windowRules: [rule], ...P(['workspace:1', { rounding: 1 }]) }, false, 'a rule for an app comes last']])
    check(() => assert.equal(I.needsReload(before, after), reload, why));

// ---- in the settings file ---------------------------------------------------------------------
const stored = I.withBlock({}, 'places', [{ at: 'workspace:2', set: { gapsOut: 3 } }, { at: 'workspace:9', set: {} }]);
check(() => assert.deepEqual(plain(I.parse(I.serialize(stored))), { places: [{ at: 'workspace:2', set: { gapsOut: 3 } }] }));
check(() => assert.ok(I.fileText(stored, '', 'qs', {}).includes('hl.workspace_rule({ workspace = "r[2-2]", gaps_out = 3 })')));
check(() => assert.equal(I.followsTheme(stored), false));
check(() => assert.equal(I.followsTheme({ places: [{ at: 'workspace:2', set: { borderActive: { colours: ['theme'], angle: 0 } } }] }), true));

// ---- what is open ----------------------------------------------------------------------------------
check(() => assert.deepEqual(plain(m.openWorkspaces(JSON.stringify([{ id: 2, name: 'Mail', address: '2', monitor: 'DP-1', windows: 1, tiledLayout: 'master' }, { id: 1, name: '1', monitor: 'DP-1', windows: 0 },
    { id: -1337, name: 'web', monitor: 'DP-1', windows: 2 }, { id: -99, name: 'special:special', monitor: 'DP-1', windows: 1 }, { address: 'special:magic', name: 'special:magic', windows: 1 }, null])).map((w) => w.at)),
['special:magic', 'special:special', 'workspace:1', 'workspace:2', 'workspace:web']));
check(() => assert.deepEqual(plain(m.openWorkspaces('nope')), []));
check(() => assert.deepEqual(plain(m.openScreens(JSON.stringify([{ name: 'DP-1', model: 'DELL', width: 3840, height: 2160 }, { name: 'eDP-1' }, {}]))), [{ at: 'screen:DP-1', name: 'DP-1', words: 'DELL, 3840 × 2160' }, { at: 'screen:eDP-1', name: 'eDP-1', words: '' }]));
check(() => assert.deepEqual(plain(m.rowsFor('workspace', stored.places, [{ at: 'workspace:10' }, { at: 'workspace:2' }, { at: 'special:x' }], ['workspace:1'])), ['workspace:1', 'workspace:2', 'workspace:10']));
const row = m.rowFor(m.HOME[0], [{ name: 'DP-1', words: 'DELL' }]);
check(() => assert.deepEqual(plain(W.choicesOf(row, null, 'DP-9')), [{ value: '', label: 'Any screen' }, { value: 'DP-1', label: 'DP-1 (DELL)' }, { value: 'DP-9', label: 'DP-9' }]));
check(() => assert.equal(m.rowFor(m.HOME[0], []).type, 'text', 'typed while the screens are not known'));

console.log(`ok   window-places: ${cases} cases`);
