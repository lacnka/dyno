#!/usr/bin/env node
'use strict';

// Settings > Windows against Hyprland itself: the option table is compared
// with the options of the three released Hyprland series DynoShell supports
// (fixtures/hyprland-options.json, taken from ConfigValues.cpp of each tag),
// and the reader with a real `hyprctl descriptions` answer of 0.57.2.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const load = require('./_load.cjs');

const m = load('components/data/WindowOptions.js');
const s = load('components/data/InputSettings.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const versions = JSON.parse(fs.readFileSync(path.join(__dirname, 'fixtures/hyprland-options.json'), 'utf8'));
const answer = fs.readFileSync(path.join(__dirname, 'fixtures/hyprctl-descriptions-0.57.2.txt'), 'utf8');
const series = { '0.55': '0.55.0', '0.56': '0.56.2', '0.57': '0.57.2' };
const newest = versions['0.57.2'];

// What `hyprctl descriptions` would say for a whole version (default values).
const infoOf = (version) => Object.fromEntries(Object.entries(versions[version]).map(([name, [, min, max]]) =>
    [name, { type: '', value: undefined, def: undefined, min, max }]));

// ---- the table against Hyprland ---------------------------------------------
const KINDS = { bool: ['bool'], int: ['int', 'cssgap', 'fontweight', 'vec2'], real: ['float'], choice: ['string'], text: ['string'],
    colour: ['color'], colours: ['gradient'] };
// Limits that make no sense to offer: more is only slower or useless.
const NARROWER = new Set(['dragThreshold']);
for (const o of m.OPTIONS) {
    const real = newest[o.hypr];
    check(() => assert.ok(real, `${o.key}: ${o.hypr} is an option of Hyprland 0.57.2`));
    check(() => assert.ok(KINDS[o.type].includes(real[0]), `${o.key}: ${o.type} fits Hyprland's ${real[0]}`));

    // `since` is right: absent before, present from then on.
    for (const [serie, version] of Object.entries(series)) {
        const expected = !o.since || Number(serie.slice(2)) >= Number(o.since.slice(2));
        check(() => assert.equal(versions[version][o.hypr] !== undefined, expected, `${o.key}: in ${version}`));
    }

    if (o.type === 'int' || o.type === 'real') {
        check(() => assert.ok(real[1] === null || o.min >= real[1], `${o.key}: smallest value ${o.min} is allowed (${real[1]})`));
        check(() => assert.ok(real[2] === null || o.max <= real[2], `${o.key}: largest value ${o.max} is allowed (${real[2]})`));
        // Nothing of Hyprland's range is left out (R70: rounding stopped at 20).
        if (o.type === 'int' && real[2] !== null && !NARROWER.has(o.key))
            check(() => assert.equal(o.max, real[2], `${o.key}: reaches Hyprland's maximum`));
    }

    // The written range never leaves what an older version accepts.
    for (const version of Object.values(series)) {
        const old = versions[version][o.hypr];
        if (!old || !['int', 'real'].includes(o.type)) continue;
        const range = m.limits(o, infoOf(version));
        check(() => assert.ok((old[1] === null || range.min >= old[1]) && (old[2] === null || range.max <= old[2]),
            `${o.key}: ${JSON.stringify(range)} fits ${version}`));
    }
}

// ---- the table as a page and as a search index --------------------------------
const icons = fs.readdirSync(path.join(__dirname, '../../assets/icons/settings')).map((f) => f.replace('.svg', ''));
const sections = m.SECTIONS.map((x) => x.id);
const KNOWN = ['key', 'hypr', 'path', 'part', 'sides', 'type', 'min', 'max', 'usual', 'def', 'since', 'section', 'adv', 'title', 'help', 'icon', 'unit', 'step',
    'decimals', 'percent', 'choices', 'oneOf', 'other', 'needs', 'words', 'pattern', 'maxLength', 'placeholder', 'problem', 'follows', 'gradientSince', 'shell', 'tint', 'notes', 'otherNote'];
check(() => assert.equal(new Set(sections).size, sections.length));
check(() => assert.equal(new Set(m.OPTIONS.map((o) => o.title)).size, m.OPTIONS.length, 'every title is used once, so search finds the right row'));
for (const section of m.SECTIONS) {
    check(() => assert.ok(m.OPTIONS.some((o) => o.section === section.id), `${section.id}: has rows`));
    check(() => assert.ok(icons.includes(section.icon), `${section.id}: icon ${section.icon}`));
    check(() => assert.ok(!m.OPTIONS.some((o) => o.title === section.heading), `${section.heading}: not also a row`));
}
for (const o of m.OPTIONS) {
    check(() => assert.deepEqual(Object.keys(o).filter((k) => !KNOWN.includes(k)), [], `${o.key}: only known fields`));
    check(() => assert.ok(sections.includes(o.section) && o.title && o.words, `${o.key}: section, title and search words`));
    check(() => assert.ok(o.type.startsWith('colour') || icons.includes(o.icon), `${o.key}: icon ${o.icon}`));
    check(() => assert.ok(!/[.]$/.test(o.title) && (!o.help || /[.?”"]$/.test(o.help)), `${o.key}: punctuation`));
    if (o.choices) {
        check(() => assert.ok(o.choices.some((c) => c[0] === o.def), `${o.key}: the default is one of the choices`));
        check(() => assert.deepEqual([...o.choices].map((c) => c[0]).sort(), plain(o.oneOf || Array.from({ length: o.max - o.min + 1 }, (_, i) => o.min + i)).sort(), `${o.key}: every value has a name`));
    }
    for (const [key, wanted] of Object.entries(o.needs || {})) {
        const other = m.option(key);
        check(() => assert.ok(other, `${o.key}: needs ${key}`));
        for (const v of [].concat(plain(wanted)))
            check(() => assert.notEqual(m.clean(other, v), undefined, `${o.key}: ${key} can be ${v}`));
    }
    if (o.follows) check(() => assert.equal(m.option(o.follows).type, o.type));
}
check(() => assert.equal(m.searchEntries().length, m.OPTIONS.length));
check(() => assert.deepEqual(plain(m.searchEntries().find((e) => e.title === 'Rounded corners')),
    { page: 'windowlook', title: 'Rounded corners', keywords: 'rounding radius corner round window', tab: 'look' }));

// R71: the page that search opens for a row is the one that draws its tab.
const PAGE_FILES = { windows: 'WindowsPage', windowlook: 'WindowLookPage', workspaces: 'WorkspacesPage' };
for (const tab of new Set(m.SECTIONS.map((section) => section.tab))) {
    const file = require('node:path').join(__dirname, '../../components/settings/pages', PAGE_FILES[m.pageOf(tab)] + '.qml');
    const source = require('node:fs').readFileSync(file, 'utf8');
    check(() => assert.ok(new RegExp('WindowOptionSections \\{[^}]*tab: "' + tab + '"').test(source), tab + ' is not drawn on ' + m.pageOf(tab)));
}

check(() => assert.deepEqual(plain(m.pathOf('general:col.active_border')), ['general', 'col', 'active_border']));

// ---- reading `hyprctl descriptions` ------------------------------------------
const info = m.parseDescriptions(answer);
check(() => assert.throws(() => JSON.parse(answer), 'the real answer is not valid JSON (an unescaped backslash)'));
check(() => assert.deepEqual(plain(info['decoration:rounding']), { type: 'number', value: 33, def: 0, min: 0, max: 100 }));
check(() => assert.deepEqual(plain(info['decoration:blur:enabled']), { type: 'bool', value: false, def: true, min: null, max: null }));
check(() => assert.equal(info['misc:swallow_regex'].value, '^(foo\\.bar)$'));
check(() => assert.equal(info['misc:swallow_exception_regex'].value, '', '[[EMPTY]] is no text'));
check(() => assert.deepEqual(plain(info['decoration:shadow:offset'].value), [0, 0]));
check(() => assert.equal(info['decoration:shadow:color'].value, 'ee1a1a1a 0deg'));
check(() => assert.equal(info['general:gaps_in'].value, '7 7 7 7'));
check(() => assert.equal(Object.keys(info).length, 19));
check(() => assert.equal(m.currentValues(info)['general:border_size'], 3));
for (const bad of ['', null, undefined, 'unknown request', '[]', '{"name": 5}'])
    check(() => assert.equal(m.parseDescriptions(bad), null));
check(() => assert.deepEqual(plain(m.parseDescriptions('  "name": "a:b",\n  "current": "say "hi", ok",\n')), {
    'a:b': { type: 'text', value: 'say "hi", ok', min: null, max: null } }));

check(() => assert.equal(m.firstNumber('12 4 12 4'), 12));
check(() => assert.equal(m.firstNumber(8.5), 8.5));
check(() => assert.ok(Number.isNaN(m.firstNumber('')) && Number.isNaN(m.firstNumber(undefined))));

// ---- support and limits ------------------------------------------------------
const rounding = m.option('rounding');
check(() => assert.deepEqual(plain(m.limits(rounding, infoOf('0.55.0'))), { min: 0, max: 20 }));
check(() => assert.deepEqual(plain(m.limits(rounding, infoOf('0.57.2'))), { min: 0, max: 100 }));
check(() => assert.deepEqual(plain(m.limits(rounding, null)), { min: 0, max: 100 }));
check(() => assert.equal(m.supported(rounding, null), true));
check(() => assert.equal(m.supported(rounding, {}), false));
check(() => assert.equal(m.supported({ hypr: 'x:y', since: '0.57' }, null), false, 'unknown Hyprland: only what every version has'));
check(() => assert.equal(m.supported(null, info), false));
const gaps = m.option('gapsIn');
check(() => assert.equal(m.sliderMax(gaps, info, 7), 60));
check(() => assert.equal(m.sliderMax(gaps, info, 180), 180, 'a larger value of the own config still fits the slider'));
check(() => assert.equal(m.sliderMax(rounding, infoOf('0.55.0'), 5), 20));

// ---- the controls show what Hyprland has (R70) ---------------------------------
const real = s.effective({}, m.currentValues(info));
check(() => assert.equal(real.windowBlur, false, 'blur is off in Hyprland, so the switch is off'));
check(() => assert.equal(real.windowShadow, false));
check(() => assert.equal(real.rounding, 33));
check(() => assert.equal(real.gapsIn, 7));
check(() => assert.equal(s.effective({}, { 'general:layout': 'scrolling' }).windowLayout, 'scrolling'));
check(() => assert.equal(s.effective({}, { 'general:layout': 'lua:spiral' }).windowLayout, 'lua:spiral', 'a Lua layout is shown by its name'));
check(() => assert.equal(s.effective({}, { 'master:new_status': 'odd' }).masterNewStatus, 'slave'));

// ---- what is written fits the running Hyprland ---------------------------------
check(() => assert.equal(s.configLua({ rounding: 45 }, null, infoOf('0.57.2')), 'hl.config({ decoration = { rounding = 45 } })'));
check(() => assert.equal(s.configLua({ rounding: 45 }, null, infoOf('0.55.0')), 'hl.config({ decoration = { rounding = 20 } })'));
check(() => assert.equal(s.configLua({ rounding: 45, repeatRate: 30 }, null, { 'general:gaps_in': info['general:gaps_in'] }),
    'hl.config({ input = { repeat_rate = 30 } })', 'an option this Hyprland does not have is left out'));

// The reader's two answers in one text: a line per getoption name, then the descriptions.
check(() => {
    const read = s.parseReading('{"int":30}\n{"str":"caps:escape"}\n' + s.DESCRIPTIONS_MARK + '\n' + answer, ['input:repeat_rate', 'input:kb_options']);
    assert.equal(read.values['input:repeat_rate'], 30);
    assert.equal(read.values['input:kb_options'], 'caps:escape');
    assert.equal(read.values['decoration:rounding'], 33);
    assert.equal(read.info['decoration:rounding'].max, 100);
});
check(() => {
    const read = s.parseReading('{"int":30}\n', ['input:repeat_rate']);
    assert.deepEqual(plain(read), { values: { 'input:repeat_rate': 30 }, info: null });
});

// Hyprland 0.55 and 0.56 do not say the real value in their descriptions
// (this answer is from 0.55.4, with other values set than it says there).
check(() => {
    const told = fs.readFileSync(path.join(__dirname, 'fixtures/hyprctl-reading-0.55.4.txt'), 'utf8');
    const read = s.parseReading('{"int":30}\n' + s.DESCRIPTIONS_MARK + '\n' + told, ['input:repeat_rate']);
    const now = s.effective({}, read.values);

    assert.equal(read.info['decoration:active_opacity'].value, 0, 'what the descriptions say');
    assert.equal(now.activeOpacity, 0.9);
    assert.deepEqual([now.gapsIn, now.gapsOut, now.gapsOutTop, now.borderSize, now.rounding, now.windowBlur, now.shadowX, now.shadowY], [7, 8, 40, 3, 12, true, 3, 4]);
    assert.deepEqual(plain(now.borderActive), { colours: ['#33CCFF/93', '#00FF99/93'], angle: 45 });
    assert.deepEqual(plain(now.shadowColours.colours), ['#1A1A1A/50'], 'a colour comes as a number there');
    assert.equal(now.swallowClass, '^(foo\\.bar)$');
    assert.equal(read.values['group:groupbar:font_weight_active'], '400', 'no answer: what the descriptions say');
    assert.equal(read.info['general:border_size'].max, 20);
    assert.ok(!('decoration:motion_blur:enabled' in read.values));
});
check(() => assert.deepEqual(plain(m.answeredValues(undefined, null)), {}));
check(() => assert.deepEqual(plain(m.answeredValues('no such option\n\n{"option": "a:b", "int": 3, "set": false }', null)), { 'a:b': 3 }));
const asks = m.valuesCommand().match(/getoption [a-z0-9_:.]+/g).map((t) => t.slice(10));
check(() => assert.deepEqual([...new Set(m.OPTIONS.map((o) => o.hypr))].sort(), [...asks].sort(), 'every option once'));
check(() => assert.notEqual(('[[BATCH]]j/' + m.valuesCommand().slice(20, -1).replace(/;\s*/g, ';j/')).length % 1023, 0));

// The keyboard and mouse options keep to the limits of the running Hyprland too.
check(() => assert.equal(s.configLua({ mouseScrollSpeed: 4 }, null, { 'input:scroll_factor': { type: 'number', min: 0, max: 2 } }), 'hl.config({ input = { scroll_factor = 2 } })'));
check(() => assert.equal(s.configLua({ mouseScrollSpeed: 4 }, null, { 'input:scroll_factor': { type: 'number', min: 0, max: 100 } }), 'hl.config({ input = { scroll_factor = 4 } })'));
check(() => assert.equal(s.configLua({ mouseScrollSpeed: 4 }, null, null), 'hl.config({ input = { scroll_factor = 4 } })'));

// ---- every kind of value ------------------------------------------------------
const opt = (key) => m.option(key);
const ctx = { accent: '#4F8CFF', shadow: '#102030', shadowOpacity: 0.5 };
const lua = (values, version, context) => s.configLua(values, null, version ? infoOf(version) : null, context || ctx);

// Gaps: one number for all sides, and each side on its own.
check(() => assert.equal(lua({ gapsOut: 12 }), 'hl.config({ general = { gaps_out = 12 } })'));
check(() => assert.equal(lua({ gapsOut: 12, gapsOutTop: 60 }), 'hl.config({ general = { gaps_out = { bottom = 12, left = 12, right = 12, top = 60 } } })'));
check(() => {
    const read = { 'general:gaps_out': { type: 'text', value: '40 8 8 8', def: '20 20 20 20', min: null, max: null } };
    const now = s.effective({ gapsOutTop: 40 }, m.currentValues(read));
    assert.deepEqual([now.gapsOut, now.gapsOutTop, now.gapsOutLeft], [8, 40, 8], 'a side of its own is not shown as the gap of all sides');
});
check(() => assert.equal(s.effective({ gapsOut: 30 }, {}).gapsOutTop, 30, 'a side follows the gap of all sides'));
check(() => assert.equal(s.effective({}, { 'general:gaps_in': '7 9 7 9' }).gapsInY, 7));

// An offset: both numbers go together.
check(() => assert.equal(lua({ shadowX: -4, shadowY: 6 }), 'hl.config({ decoration = { shadow = { offset = { -4, 6 } } } })'));
check(() => assert.equal(s.effective({}, { 'decoration:shadow:offset': [-4, 2] }).shadowX, -4));
check(() => assert.equal(m.sliderMin(opt('shadowX'), info, 0), -40));
check(() => assert.equal(m.sliderMin(opt('shadowX'), info, -90), -90));
check(() => assert.equal(m.sliderMin(gaps, info, 5), 0));

// Colours: one, several, from the theme, and only one where Hyprland takes no gradient.
const two = { colours: ['theme', '#FF0000/50'], angle: 45 };
check(() => assert.equal(lua({ borderActive: two }), 'hl.config({ general = { col = { active_border = { angle = 45, colors = { "rgba(4f8cffff)", "rgba(ff000080)" } } } } })'));
const colourInfo = (value) => ({ 'decoration:shadow:color': { type: 'text', value, def: value, min: null, max: null } });
check(() => assert.match(s.configLua({ shadowColours: two }, null, colourInfo('ee1a1a1a 0deg'), ctx), /colors = \{ "rgba\(4f8cffff\)", "rgba\(ff000080\)" \}/));
check(() => assert.equal(s.configLua({ shadowColours: two }, null, colourInfo('ee1a1a1a'), ctx), 'hl.config({ decoration = { shadow = { color = "rgba(4f8cffff)" } } })'));
check(() => assert.equal(s.configLua({ shadowColours: two }, null, null, ctx), 'hl.config({ decoration = { shadow = { color = "rgba(4f8cffff)" } } })', 'unknown Hyprland: what every version takes'));
check(() => assert.equal(lua({ shadowColours: { colours: ['dynoshell'], angle: 0 } }), 'hl.config({ decoration = { shadow = { color = "rgba(10203080)" } } })'));
check(() => assert.equal(lua({ borderActive: two, borderSize: 2 }, null, { accent: '' }), 'hl.config({ general = { border_size = 2 } })', 'waits for the accent'));
check(() => assert.equal(lua({ barTextColour: 'theme-light' }).indexOf('text_color = "rgba(') > 0, true));
check(() => assert.deepEqual(plain(s.effective({}, { 'general:col.active_border': 'ff33ccff ee00ff99 45deg' }).borderActive), { colours: ['#33CCFF', '#00FF99/93'], angle: 45 }));
check(() => assert.equal(m.followsTheme({ borderActive: two }), true));
check(() => assert.equal(m.followsTheme({ barTextColour: 'theme' }), true));
check(() => assert.equal(m.followsTheme({ borderActive: { colours: ['#FF0000'], angle: 0 }, gapsIn: 3 }), false));
check(() => assert.equal(m.followsTheme({}) || m.followsTheme(null), false));
for (const bad of [null, 5, 'theme', {}, { colours: 'theme' }, { colours: [] }, { colours: ['red', '"); os.exit()'] }])
    check(() => assert.equal(m.clean(opt('borderActive'), bad), undefined));
check(() => assert.deepEqual(plain(m.clean(opt('borderActive'), { colours: ['red', 'theme~100', ...Array(20).fill('black')], angle: -45.4 })),
    { colours: ['theme', ...Array(9).fill('black')], angle: 315 }, 'at most ten colours'));
// A colour that follows another one shows that one until it has its own.
check(() => assert.deepEqual(plain(s.effective({ shadowColours: two }, { 'decoration:shadow:color_inactive': 'ffffffff 0deg' }).shadowColoursInactive), two));
check(() => assert.deepEqual(plain(s.effective({}, { 'decoration:shadow:color': 'ff112233 0deg', 'decoration:shadow:color_inactive': 'ff445566 0deg' }).shadowColoursInactive), { colours: ['#445566'], angle: 0 }));
check(() => assert.equal(s.effective({ barTextColour: 'black' }, { 'group:groupbar:text_color_inactive': '-1' }).barTextColourInactive, 'black'));

// Text.
check(() => assert.equal(lua({ swallowClass: 'kitty|foot' }), 'hl.config({ misc = { swallow_regex = "kitty|foot" } })'));
check(() => assert.equal(lua({ swallowClass: '^(org\\.kde)$' }), 'hl.config({ misc = { swallow_regex = "^(org\\\\.kde)$" } })', 'the backslash survives Lua'));
check(() => assert.equal(lua({ barFont: '' }), 'hl.config({ group = { groupbar = { font_family = "" } } })'));
for (const [key, bad] of [['swallowClass', 'a"b'], ['swallowClass', 'x\ny'], ['swallowClass', 'x'.repeat(201)], ['barFont', 'Inter; rm'], ['scrollWidths', '0.5,'], ['scrollWidths', '2'], ['scrollWidths', 'half']])
    check(() => assert.equal(m.clean(opt(key), bad), undefined, `${key}: ${bad}`));
check(() => assert.equal(m.clean(opt('scrollWidths'), '0.25, .5,1.0'), '0.25, .5,1.0'));

// An option that was on/off before it had more choices.
const old = { 'binds:workspace_back_and_forth': { type: 'bool', value: true, def: false, min: null, max: null } };
check(() => assert.equal(s.configLua({ wsBackAndForth: 2 }, null, old), 'hl.config({ binds = { workspace_back_and_forth = 1 } })'));
check(() => assert.equal(s.effective({}, m.currentValues(old)).wsBackAndForth, 1));
check(() => assert.deepEqual(plain(m.choicesOf(opt('wsBackAndForth'), old, 1).map((c) => c.value)), ['0', '1']));
check(() => assert.equal(m.choicesOf(opt('wsBackAndForth'), null, 1).length, 3));
check(() => assert.deepEqual(plain(m.choicesOf(opt('windowLayout'), info, 'lua:spiral').at(-1)), { value: 'lua:spiral', label: 'lua:spiral' }));

// What a row needs to do anything.
check(() => assert.equal(m.inUse(opt('acrylicTint'), { windowBlur: true, blurKind: 8 }), true));
check(() => assert.equal(m.inUse(opt('acrylicTint'), { windowBlur: true, blurKind: 1 }), false));
check(() => assert.equal(m.inUse(opt('glassSize'), { windowBlur: true, blurKind: 7 }), true));
check(() => assert.equal(m.inUse(opt('gapsIn'), {}), true));

check(() => assert.equal(m.inUse(opt('masterSize'), { windowLayout: 'dwindle' }), false, 'a layout that is not used'));
check(() => assert.equal(m.inUse(opt('masterSize'), { windowLayout: 'master' }), true));

// What is said under a row.
check(() => assert.match(m.noteOf(opt('windowLayout'), 'scrolling'), /^Scrolling: /));
check(() => assert.equal(m.noteOf(opt('windowLayout'), 'lua:spiral'), 'A layout from your own Hyprland config.'));
check(() => assert.equal(m.noteOf(opt('gapsIn'), 5), ''));
check(() => assert.equal(m.missing(opt('floatOnscreen'), infoOf('0.56.2')), 'Needs Hyprland 0.57 or newer.'));
check(() => assert.equal(m.missing(opt('floatOnscreen'), infoOf('0.57.2')), ''));
check(() => assert.equal(m.missing(opt('gapsIn'), {}), 'This version of Hyprland does not have it.'));

// Everything at once: every option of every version gives one Lua table with only that version's names.
for (const [serie, version] of Object.entries(series))
    check(() => {
        const all = Object.fromEntries(m.OPTIONS.map((o) => [o.key, o.def === '' && o.type === 'colour' ? 'theme' : plain(o.def)]));
        const items = m.luaItems(all, infoOf(version), ctx);
        assert.equal(items.length, new Set(m.OPTIONS.filter((o) => !o.since || Number(serie.slice(2)) >= Number(o.since.slice(2))).map((o) => o.hypr)).size);
    });

// Hyprland has one value for several rows (gaps, an offset). What was not
// chosen is whatever Hyprland has when the Lua runs, so it is never a number
// of ours: real Lua runs it against a Hyprland that says what it has.
const has = (name) => { try { return execFileSync('sh', ['-c', `command -v ${name}`]).toString().trim() !== ''; } catch (e) { return false; } };
check(() => assert.match(lua({ gapsInX: 9 }), /hl\.get_config\("general\.gaps_in"\)/));
check(() => assert.match(lua({ shadowY: 6 }), /hl\.get_config\("decoration\.shadow\.offset"\)/));
if (has('lua')) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'window-options-'));
    const run = (values, own) => {
        const file = path.join(dir, 'part.lua');
        fs.writeFileSync(file, `
            local own = ${own}
            hl = { get_config = function(k) return own end, config = function(t)
                local v = t.general and (t.general.gaps_out or t.general.gaps_in) or t.decoration and t.decoration.shadow.offset or t.layout.single_window_aspect_ratio
                print(v.top or v[1], v.right or v[2], v.bottom or 0, v.left or 0) end }
            ${lua(values)}`);
        return execFileSync('lua', [file]).toString().trim().split(/\s+/).map(Number);
    };
    const sides = '{ top = 1, right = 2, bottom = 3, left = 4 }';
    try {
        check(() => assert.deepEqual(run({ gapsInX: 9 }, sides), [1, 9, 3, 9]));
        check(() => assert.deepEqual(run({ gapsOutTop: 50, gapsOutLeft: 0 }, sides), [50, 2, 3, 0]));
        check(() => assert.deepEqual(run({ gapsOutTop: 1, gapsOutRight: 2, gapsOutBottom: 3, gapsOutLeft: 5 }, 'nil'), [1, 2, 3, 5]));
        check(() => assert.deepEqual(run({ gapsOutTop: 50 }, 'nil'), [50, 20, 20, 20], "not known: Hyprland's default"));
        check(() => assert.deepEqual(run({ shadowY: 6 }, '{ x = -4, y = 2 }'), [-4, 6, 0, 0]));
        check(() => assert.deepEqual(run({ shadowX: 6 }, 'nil'), [6, 0, 0, 0]));
        check(() => assert.deepEqual(run({ singleRatioH: 9 }, '{ x = 16, y = 10 }'), [16, 9, 0, 0]));
    } finally {
        fs.rmSync(dir, { recursive: true, force: true });
    }
}

console.log(`ok   window-options: ${cases} cases`);
