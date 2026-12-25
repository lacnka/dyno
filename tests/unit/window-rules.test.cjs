#!/usr/bin/env node
'use strict';

// Settings > Windows, the Rules and Panels tabs (R70): the rows against
// Hyprland's own list of effects, the stored rules, the Lua and the lists of
// what is open.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/WindowRules.js');
const W = load('components/data/WindowOptions.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const known = JSON.parse(fs.readFileSync(path.join(__dirname, 'fixtures/hyprland-rules.json'), 'utf8'));
const infoFor = (version) => version === '0.55' ? { 'general:gaps_in': { type: 'text', value: '5', min: null, max: null }, 'decoration:rounding': { type: 'number', value: 0, min: 0, max: 20 } }
    : Object.fromEntries(W.OPTIONS.filter((o) => !o.since || Number(o.since.slice(2)) <= Number(version.slice(2)))
        .map((o) => [o.hypr, { type: 'number', value: 0, min: null, max: null }]));
const context = { accent: '#33CCFF' };

check(() => assert.equal(W.versionOf(infoFor('0.55')), '0.55'));
check(() => assert.equal(W.versionOf(infoFor('0.56')), '0.56'));
check(() => assert.equal(W.versionOf(infoFor('0.57')), '0.57'));
check(() => assert.equal(W.versionOf(null), '0.55'));

// ---- the rows -----------------------------------------------------------------
const icons = fs.readdirSync(path.join(__dirname, '../../assets/icons/settings')).map((f) => f.replace('.svg', ''));
for (const kind of ['window', 'layer']) {
    const t = m.tables(kind);
    for (const table of [t.matches, t.effects]) {
        check(() => assert.equal(new Set(table.map((o) => o.title)).size, table.length, 'every title once'));
        check(() => assert.equal(new Set(table.map((o) => o.key)).size, table.length, 'every key once'));
        for (const o of table) {
            check(() => assert.ok(icons.includes(o.icon), `${o.key}: icon ${o.icon}`));
            check(() => assert.ok(o.def !== undefined, `${o.key}: has a default`));
            if (o.type === 'text') check(() => assert.ok(o.problem && o.pattern && o.maxLength && o.placeholder && W.clean(o, o.placeholder) !== undefined, `${o.key}: its example is valid`));
            if (o.type === 'int') check(() => assert.ok(Number.isInteger(o.def) && o.def >= o.min && o.def <= o.max, o.key));
        }
    }
    for (const o of t.effects) check(() => assert.ok(t.groups.some((g) => g.id === o.group), `${o.key}: group ${o.group}`));
}

// ---- every effect alone gives Lua that each version knows ------------------------
const example = (o) => o.type === 'bool' ? true : o.choices ? o.choices[1][0] : o.type === 'text' ? o.placeholder
    : o.type === 'colours' ? { colours: ['#FF0000', 'theme'], angle: 45 } : Math.min(o.max, o.def + 1);
// These only change another effect, so they give nothing on their own.
const HELPERS = new Set(['margin', 'quietly', 'opacityExact', 'ignoreAlpha', 'borderInactive']);
for (const kind of ['window', 'layer']) {
    const names = known[kind + '_effects'];
    for (const o of m.tables(kind).effects) {
        const rule = m.withPart(kind, { match: kind === 'layer' ? { layer: 'waybar' } : { app: 'x' }, set: {} }, 'set', o.key, example(o));
        check(() => assert.ok(rule !== null && (o.key in rule.set), `${o.key}: is kept`));
        for (const version of ['0.55', '0.56', '0.57']) {
            const lua = plain(m.effectsLua(kind, rule.set, infoFor(version), context));
            for (const field of lua)
                check(() => assert.ok(names[field.split(' = ')[0]] && Number(names[field.split(' = ')[0]].slice(2)) <= Number(version.slice(2)), `${o.key}: ${field} in ${version}`));
            const there = !o.since || Number(o.since.slice(2)) <= Number(version.slice(2));
            if (!HELPERS.has(o.key)) check(() => assert.equal(lua.length > (rule.set.mode && o.key !== 'mode' ? 1 : 0), there, `${o.key}: does something in ${version}: ${lua}`));
        }
    }
}
for (const o of m.MATCHES) {
    const lua = plain(m.matchLua('window', { [o.key]: example(o) }));
    check(() => assert.ok(lua.length === 1 && known.match.includes(lua[0].split(' = ')[0]), `${o.key}: ${lua}`));
}

// ---- rules are read safely --------------------------------------------------------
check(() => assert.deepEqual(plain(m.cleanRules('window', 'nope')), []));
check(() => assert.deepEqual(plain(m.cleanRules('window', [null, 5, [], {}, { match: 4 }])), []));
check(() => assert.equal(m.cleanRules('window', Array.from({ length: 90 }, (_, i) => ({ match: { app: 'a' + i }, set: { mode: 'float' } }))).length, 60));
check(() => assert.deepEqual(plain(m.cleanRule('window', { match: { app: ' mpv ', bogus: 1, floating: 'maybe', title: 'a"b' }, set: { opacity: 900, mode: 'fly', noBlur: false, borderSize: 2.4, tag: '' }, name: '  Video\n', off: true, extra: 1 })),
    { match: { app: 'mpv' }, set: { opacity: 100, borderSize: 2 }, name: 'Video', off: true }));
// The rules of 1.2 and older.
check(() => assert.deepEqual(plain(m.cleanRules('window', [
    { app: 'a', action: 'float' }, { app: 'b', action: 'center' }, { app: 'c', action: 'pin' }, { app: 'd', action: 'workspace', value: 3 },
    { app: 'e', action: 'opacity', value: 0.85 }, { app: 'f', action: 'no-blur', value: true }, { app: 'g', action: 'dance' }, { app: 'bad"', action: 'float' }, { action: 'float' }, { app: 'h', action: 'workspace' }])),
    [{ match: { app: 'a' }, set: { mode: 'float' } }, { match: { app: 'b' }, set: { mode: 'float', place: 'center' } }, { match: { app: 'c' }, set: { mode: 'float', pin: true } },
        { match: { app: 'd' }, set: { workspace: '3' } }, { match: { app: 'e' }, set: { opacity: 85 } }, { match: { app: 'f' }, set: { noBlur: true } }]));
check(() => assert.deepEqual(plain(m.cleanRules('window', m.cleanRules('window', [{ app: 'c', action: 'pin' }]))), [{ match: { app: 'c' }, set: { mode: 'float', pin: true } }], 'reading twice changes nothing'));

// ---- editing ------------------------------------------------------------------------
const rule = { match: { app: 'mpv' }, set: {} };
check(() => assert.equal(m.works(rule), false));
check(() => assert.deepEqual(plain(m.withPart('window', rule, 'set', 'place', 'top-right')), { match: { app: 'mpv' }, set: { mode: 'float', place: 'top-right' } }, 'a place needs a floating window'));
check(() => assert.deepEqual(plain(m.withPart('window', { match: { app: 'mpv' }, set: { mode: 'tile' } }, 'set', 'pin', true)).set, { mode: 'tile', pin: true }));
check(() => assert.deepEqual(plain(m.withPart('window', { match: { app: 'mpv' }, set: { opacity: 50 } }, 'set', 'opacity', undefined)), rule));
check(() => assert.deepEqual(plain(rule), { match: { app: 'mpv' }, set: {} }, 'the rule given is not changed'));
check(() => assert.equal(m.shownPart(m.EFFECTS, { opacity: 70 }).opacityUnfocused, 70));
check(() => assert.equal(m.shownPart(m.EFFECTS, {}).borderSize, 1));

// ---- words ----------------------------------------------------------------------------
check(() => assert.equal(m.titleOf({ match: { app: 'firefox' }, set: {} }), 'firefox'));
check(() => assert.equal(m.titleOf({ match: { app: 'firefox', title: 'Save' }, set: {} }), 'firefox: \u201cSave\u201d'));
check(() => assert.equal(m.titleOf({ match: { title: 'Save' }, set: {} }), '\u201cSave\u201d'));
check(() => assert.equal(m.titleOf({ match: {}, set: {} }), 'New rule'));
check(() => assert.equal(m.titleOf({ match: { xwayland: 'yes', floating: 'no' }, set: {} }), 'Windows: is an x11 app, is floating (no)'));
check(() => assert.equal(m.titleOf({ name: 'Mine', match: { app: 'a' }, set: {} }), 'Mine'));
check(() => assert.equal(m.titleOf({ match: { layer: 'waybar' }, set: {} }), 'waybar'));
check(() => assert.equal(m.summaryOf('window', { match: {}, set: {} }), 'Nothing happens yet'));
check(() => assert.equal(m.summaryOf('window', { match: {}, set: { opacity: 90, mode: 'float', workspace: '2', place: 'center' } }), 'Floating, centre, workspace 2, opacity 90 %'));
check(() => assert.equal(m.summaryOf('window', { match: {}, set: { opacity: 90, mode: 'float', workspace: '2', place: 'center', noBlur: true, noShadow: true } }, 3), 'Floating, centre, workspace 2 and 3 more'));

// ---- Lua ------------------------------------------------------------------------------
const one = (match, set, info) => plain(m.rulesLua('window', [{ match, set }], info || null, context))[0];
check(() => assert.equal(one({ app: 'org.gnome.Nautilus' }, { mode: 'float' }), 'hl.window_rule({ name = "dynoshell-rule-1", match = { class = "^(org\\\\.gnome\\\\.Nautilus)$" }, float = true })'));
check(() => assert.equal(one({ app: 'steam_app_*' }, { immediate: true }), 'hl.window_rule({ name = "dynoshell-rule-1", match = { class = "^(steam_app_.*)$" }, immediate = true })'));
check(() => assert.match(one({ title: 'Picture (in) Picture' }, { mode: 'float' }), /match = \{ title = "\(\?i\)\.\*Picture \\\\\(in\\\\\) Picture\.\*" \}/));
check(() => assert.match(one({ workspace: 'mail', floating: 'yes', dialog: 'no' }, { mode: 'float' }), /match = \{ workspace = "name:mail", float = true, modal = false \}/));
// Any scratchpad. (The word "special" only finds the one without a name, and until 0.56 not even that.)
check(() => assert.match(one({ workspace: 'special' }, { mode: 'float' }), /workspace = "s\[true\]"/));
check(() => assert.match(one({ workspace: 'special:music' }, { mode: 'float' }), /workspace = "special:music"/));
check(() => assert.match(one({ app: 'a' }, { mode: 'float', width: 50 }), /size = \{ "monitor_w\*0.5", "window_h" \}/));
check(() => assert.match(one({ app: 'a' }, { mode: 'float', width: 50, exactSize: '1280 x 720' }), /size = \{ "1280", "720" \}/));
check(() => assert.match(one({ app: 'a' }, { mode: 'float', place: 'bottom-right', margin: 30 }), /move = \{ "monitor_w-window_w-30", "monitor_h-window_h-30" \}/));
check(() => assert.match(one({ app: 'a' }, { mode: 'float', place: 'top' }), /move = \{ "\(monitor_w-window_w\)\/2", "20" \}/));
// With a size of its own the place is worked out from that: until 0.56 window_w is the size from before the rule.
check(() => assert.match(one({ app: 'a' }, { mode: 'float', place: 'bottom-right', width: 40, height: 30, margin: 30 }), /size = \{ "monitor_w\*0\.4", "monitor_h\*0\.3" \}, move = \{ "monitor_w-\(monitor_w\*0\.4\)-30", "monitor_h-\(monitor_h\*0\.3\)-30" \}/));
check(() => assert.match(one({ app: 'a' }, { mode: 'float', place: 'right', exactSize: '300 x 200' }), /size = \{ "300", "200" \}, move = \{ "monitor_w-\(300\)-20", "\(monitor_h-\(200\)\)\/2" \}/));
check(() => assert.match(one({ app: 'a' }, { mode: 'float', place: 'mouse', width: 50 }), /move = \{ "max\(8,min\(cursor_x-\(monitor_w\*0\.5\)\/2,monitor_w-\(monitor_w\*0\.5\)-8\)\)", "max\(56,min\(cursor_y-\(window_h\)\/2/));
check(() => assert.match(one({ app: 'a' }, { mode: 'float', exactPlace: '100, -60' }), /move = \{ "100", "-60" \}/));
check(() => assert.match(one({ app: 'a' }, { workspace: '4', quietly: true }), /workspace = "4 silent"/));
check(() => assert.match(one({ app: 'a' }, { workspace: 'special:music' }), /workspace = "special:music"/));
check(() => assert.match(one({ app: 'a' }, { opacity: 85 }), /opacity = "0.85"/));
check(() => assert.match(one({ app: 'a' }, { opacityUnfocused: 70 }), /opacity = "1 0.7 1"/));
check(() => assert.match(one({ app: 'a' }, { opacity: 90, opacityExact: true }), /opacity = "0.9 override 0.9 override 0.9 override"/));
check(() => assert.match(one({ app: 'a' }, { borderActive: { colours: ['theme', '#FF0000/50'], angle: 45 } }), /border_color = "rgba\(33ccffff\) rgba\(ff000080\) 45deg"/));
check(() => assert.match(one({ app: 'a' }, { borderActive: { colours: ['#112233'], angle: 0 }, borderInactive: { colours: ['#445566'], angle: 0 } }), /border_color = "rgba\(112233ff\) 0deg rgba\(445566ff\) 0deg"/));
check(() => assert.match(one({ app: 'a' }, { noMaximize: true, noActivate: true }), /suppress_event = "maximize activate activatefocus"/));
check(() => assert.match(one({ app: 'a' }, { rounding: 60 }, infoFor('0.55')), /rounding = 20/, '0.55 takes 20 at most'));
check(() => assert.match(one({ app: 'a' }, { takeFocus: 'no' }), /focus_on_activate = false/));
check(() => assert.match(one({ app: 'a' }, { animation: 'none' }), /no_anim = true/));
check(() => assert.equal(one({ app: 'a' }, { noGlow: true }, infoFor('0.56')), undefined, 'nothing 0.56 knows is left'));
check(() => assert.equal(one({}, { mode: 'float' }), undefined, 'a rule for nothing would hit every window'));
// Without a theme colour yet, the border is left out rather than sent empty.
check(() => assert.deepEqual(plain(m.rulesLua('window', [{ match: { app: 'a' }, set: { borderActive: { colours: ['theme'], angle: 0 } } }], null, {})), []));
check(() => assert.deepEqual(plain(m.rulesLua('window', [{ match: { app: 'a' }, set: { mode: 'float' }, off: true }, { match: { app: 'b' }, set: { mode: 'tile' } }], null, {})),
    ['hl.window_rule({ name = "dynoshell-rule-2", match = { class = "^(b)$" }, tile = true })'], 'a rule keeps its number'));
check(() => assert.deepEqual(plain(m.rulesLua('layer', [{ match: { layer: 'waybar' }, set: { blur: true, ignoreAlpha: 40, animation: 'slide top', aboveLock: '1' } }], null, {})),
    ['hl.layer_rule({ name = "dynoshell-panel-1", match = { namespace = "^(waybar)$" }, ignore_alpha = 0.4, above_lock = 1, animation = "slide top", blur = true })']));
check(() => assert.equal(m.followsTheme([{ match: {}, set: { borderInactive: { colours: ['theme-dark'], angle: 0 } } }]), true));
check(() => assert.equal(m.followsTheme([{ match: {}, set: { borderInactive: { colours: ['theme-dark'], angle: 0 } }, off: true }, { match: {}, set: {} }]), false));

// ---- what is open ------------------------------------------------------------------------
check(() => assert.deepEqual(plain(m.openApps(JSON.stringify([
    { class: 'kitty', title: 'a', floating: false }, { class: 'firefox', title: 'Home', xwayland: false }, { class: 'kitty', title: 'b' }, { class: 'kitty', title: 'b' },
    { class: '', title: 'x' }, { class: 'ghost', mapped: false }, null])).map(({ windows, ...rest }) => ({ ...rest, windows: windows.length }))),
    [{ app: 'kitty', titles: ['a', 'b'], windows: 3, count: 3, xwayland: false }, { app: 'firefox', titles: ['Home'], windows: 1, count: 1, xwayland: false }]));
for (const bad of ['', 'oops', '{}', 'null']) check(() => assert.deepEqual(plain(m.openApps(bad)), []));
check(() => assert.deepEqual(plain(m.openLayers(JSON.stringify({
    'DP-1': { levels: { 0: [{ namespace: 'dynoshell-wallpaper' }], 2: [{ namespace: 'waybar' }, { namespace: 'quickshell' }], 3: [] } },
    'DP-2': { levels: { 2: [{ namespace: 'waybar' }, { namespace: '' }] } } }))),
    [{ layer: 'quickshell', screens: ['DP-1'] }, { layer: 'waybar', screens: ['DP-1', 'DP-2'] }]));
for (const bad of ['', '[]', '{"a":1}', '{"a":{"levels":4}}']) check(() => assert.deepEqual(plain(m.openLayers(bad)), []));

// How many of the open windows a rule finds, as Hyprland counts (the whole name must fit).
const open = m.openApps(JSON.stringify([
    { class: 'kitty', title: 'Editor (1)', initialTitle: 'kitty', workspace: { id: 2, name: '2' }, floating: true, fullscreen: 0, focusHistoryID: 0, grouped: [], tags: ['work*'] },
    { class: 'kitty-extra', title: 'x', workspace: { id: -99, name: 'special:magic' }, fullscreen: 2, focusHistoryID: 1, grouped: ['0x1', '0x2'], xwayland: true, contentType: 'game' }]));
const finds = (match) => m.countOpen('window', { match, set: {} }, open);
for (const [match, n] of [[{ app: 'kitty' }, 1], [{ app: 'kitty*' }, 2], [{ app: 'KITTY' }, 0], [{ title: 'editor (1)' }, 1], [{ firstTitle: 'KITT' }, 1], [{ workspace: '2' }, 1], [{ workspace: 'special' }, 1],
    [{ floating: 'yes' }, 1], [{ floating: 'no' }, 1], [{ fullscreen: 'yes' }, 1], [{ focused: 'yes', app: 'kitty' }, 1], [{ grouped: 'yes' }, 1], [{ xwayland: 'yes' }, 1], [{ content: 'game' }, 1], [{ tag: 'work' }, 1],
    [{ app: 'kitty', xwayland: 'yes' }, 0], [{}, -1], [{ dialog: 'yes' }, -1]])
    check(() => assert.equal(finds(match), n, JSON.stringify(match)));
check(() => assert.equal(m.countOpen('layer', { match: { layer: 'way*' }, set: {} }, [{ layer: 'waybar', screens: ['DP-1'] }]), 1));
check(() => assert.equal(m.openWords('window', open[1]), '1 window, X11: x'));
check(() => assert.equal(m.openWords('layer', { layer: 'x', screens: ['DP-1', 'DP-2'] }), 'On DP-1, DP-2'));

// Ready-made rules are in their one form already, and work.
for (const kind of ['window', 'layer'])
    for (const ready of m.readyOf(kind)) {
        const rules = plain(m.readyRules(ready));
        check(() => assert.deepEqual(plain(m.cleanRules(kind, rules)), rules, ready.id));
        check(() => assert.ok(rules.every(m.works) && m.rulesLua(kind, rules, null, {}).length === rules.length && icons.includes(ready.icon), ready.id));
        check(() => assert.equal(m.hasReady(kind, rules, ready), true));
        check(() => assert.equal(m.hasReady(kind, [], ready), false));
    }

// The list: order, copies, rows without effect.
const three = [{ match: { app: 'a' }, set: {} }, { match: { app: 'b' }, set: {} }, { match: { app: 'c' }, set: {} }];
check(() => assert.deepEqual(plain(m.moved(three, 0, 2)).map((r) => r.match.app), ['b', 'c', 'a']));
check(() => assert.deepEqual(plain(m.moved(three, 2, 5)).map((r) => r.match.app), ['a', 'b', 'c']));
check(() => assert.deepEqual(plain(m.copied(three, 1)).map((r) => [r.match.app, r.name]), [['a', undefined], ['b', undefined], ['b', 'b (copy)'], ['c', undefined]]));
const row = (key, kind = 'window') => m.tables(kind).effects.find((o) => o.key === key);
check(() => assert.equal(m.usable('window', { match: {}, set: {} }, row('place')), true, 'choosing a place makes it float'));
check(() => assert.equal(m.usable('window', { match: {}, set: { mode: 'tile' } }, row('place')), false));
check(() => assert.equal(m.usable('window', { match: {}, set: {} }, row('margin')), false));
check(() => assert.equal(m.usable('window', { match: {}, set: { mode: 'float', place: 'top' } }, row('margin')), true));
check(() => assert.equal(m.usable('layer', { match: {}, set: {} }, row('ignoreAlpha', 'layer')), false));
check(() => assert.equal(m.usable('layer', { match: {}, set: { blur: true } }, row('ignoreAlpha', 'layer')), true));
for (const kind of ['window', 'layer'])
    check(() => assert.equal(m.tables(kind).groups.flatMap((g) => [...m.effectsOf(kind, g.id, false), ...m.effectsOf(kind, g.id, true)]).length, m.tables(kind).effects.length));

// Apps with more than one name, and how one app opens (R71) ------------------
check(() => assert.equal(m.exactly('Code|code'), '^(Code|code)$'));
check(() => assert.equal(m.exactly(' a.b | c* '), '^(a\\.b|c.*)$'));
{
    const rules = plain(m.cleanRules('window', [
        { match: { app: 'foot' }, set: { opacity: 90 } }, { match: { app: 'foot', title: 'x' }, set: { mode: 'tile' } }, { match: { app: 'mpv' }, set: { mode: 'float' }, off: true }
    ]));
    const mode = (list, app) => m.modeOf(list, app);

    check(() => assert.equal(mode(rules, 'foot'), '', 'the rule with a title is about something else'));
    check(() => assert.equal(mode(rules, 'mpv'), '', 'turned off'));

    const floats = plain(m.withMode(rules, 'foot', 'float'));
    check(() => assert.deepEqual(floats[0], { match: { app: 'foot' }, set: { mode: 'float', place: 'mouse', opacity: 90 } }));
    check(() => assert.equal(floats.length, 3));
    check(() => assert.deepEqual(plain(m.withMode(floats, 'foot', '')), rules, 'and back'));

    const code = plain(m.withMode(rules, 'Code|code', 'maximize'));
    check(() => assert.deepEqual(code[3], { match: { app: 'Code|code' }, set: { mode: 'maximize' } }));
    check(() => assert.equal(mode(code, 'code'), 'maximize'));
    check(() => assert.equal(mode(code, 'cod'), ''));
    check(() => assert.deepEqual(plain(m.withMode(code, 'code', '')), rules, 'an empty rule goes'));
    check(() => assert.deepEqual(plain(m.withMode(rules, 'new', '')), rules));

    const line = m.rulesLua('window', code, null, {}, true)[2];
    check(() => assert.match(line, /class = "\^\(Code\|code\)\$", float = false \}, maximize = true, tile = true, fullscreen = false \}\)$/));
    check(() => assert.match(m.rulesLua('window', code, null, {})[2], /float = false \}, maximize = true \}\)$/, 'its dialogs stay as they are'));
    const more = plain(code);
    more[3].set.opacity = 90;
    check(() => assert.doesNotMatch(m.rulesLua('window', more, null, {})[2], /float = false/, 'a rule about more than that counts for all windows'));
    check(() => assert.ok(plain(m.traces('window', code)).includes('window3 match floating') && !plain(m.traces('window', more)).includes('window3 match floating'), 'and that needs a reload'));
}

console.log(`ok   window-rules: ${cases} cases`);
