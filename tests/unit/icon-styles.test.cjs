#!/usr/bin/env node
'use strict';

// IconStyles (R61): the style catalogue, the packed files, overrides and the resolver.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const I = load('components/theme/IconStyles.js');
const root = path.join(__dirname, '..', '..');
const keys = Object.keys(JSON.parse(fs.readFileSync(path.join(root, 'scripts/icon-map.json'), 'utf8')))
    .filter(k => !k.startsWith('_'));

let cases = 0;
const check = (fn) => { fn(); cases++; };
const js = (v) => JSON.stringify(v);

// Catalogue: unique ids, Lucide first and the only built-in, every packed style has its file.
check(() => {
    const ids = I.STYLES.map(s => s.id);
    assert.equal(new Set(ids).size, ids.length);
    assert.equal(ids[0], 'lucide');
    assert.equal(I.STYLES.filter(s => s.builtIn).length, 1);
    for (const s of I.STYLES)
        assert.ok(['line', 'fill', 'duotone'].includes(s.kind), s.id);
});

// Every packed file: parses, has its own id, every UI icon, white only, no script or links.
const packs = {};
for (const s of I.STYLES.filter(s => !s.builtIn)) {
    check(() => {
        const file = path.join(root, 'assets/icon-styles', s.id + '.json');
        const text = fs.readFileSync(file, 'utf8');
        const p = I.parsePack(text, s.id);
        assert.ok(p, s.id + ' parses');
        assert.equal(I.parsePack(text, 'other'), null);
        for (const k of keys) {
            const svg = I.svgOf(p, k);
            assert.ok(svg.startsWith('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 '), `${s.id} ${k}`);
            assert.ok(!/script|href=|on[a-z]+=|url\(|currentColor/i.test(svg), `${s.id} ${k} is plain`);
            for (const c of svg.match(/(?:fill|stroke)="([^"]+)"/g) || [])
                assert.ok(/="(#fff|none)"/.test(c) || /url/.test(c), `${s.id} ${k} colour ${c}`);
        }
        packs[s.id] = p;
    });
}
// Every packed style is in the catalogue (no stray files).
check(() => {
    const files = fs.readdirSync(path.join(root, 'assets/icon-styles'));
    assert.ok(files.includes('LICENSES.txt'));
    for (const f of files.filter(f => f !== 'LICENSES.txt'))
        assert.ok(f.endsWith('.json') && I.isPacked(f.replace(/\.json$/, '')), f);
});

// Off icons differ from their on icons in every style.
check(() => {
    for (const [id, p] of Object.entries(packs))
        for (const k of keys.filter(k => k.endsWith('-off') && keys.includes(k.slice(0, -4))))
            assert.notEqual(I.svgOf(p, k), I.svgOf(p, k.slice(0, -4)), `${id} ${k}`);
});

// Styles: unknown ids fall back to Lucide.
check(() => {
    assert.equal(I.normalStyle('phosphor'), 'phosphor');
    assert.equal(I.normalStyle('nope'), 'lucide');
    assert.equal(I.normalStyle(undefined), 'lucide');
    assert.equal(I.isPacked('lucide'), false);
    assert.equal(I.isPacked('tabler'), true);
});

// Overrides read safely.
check(() => {
    assert.equal(js(I.parseOverrides('')), '{}');
    assert.equal(js(I.parseOverrides('not json')), '{}');
    assert.equal(js(I.parseOverrides('[1,2]')), '{}');
    assert.equal(js(I.parseOverrides('null')), '{}');
    const o = I.parseOverrides(JSON.stringify({
        'control-centre/wifi': { style: 'phosphor' },
        'settings/keyboard': { file: '/home/me/k.svg', tint: true },
        'settings/mouse': { file: '/home/me/m.PNG' },
        'battery/full': { style: 'tabler' },          // the battery is not swapped
        'Bad Key': { style: 'tabler' },
        'settings/a': { style: 'unknown' },
        'settings/b': { file: 'relative.svg' },
        'settings/c': { file: '/x/../etc/passwd.svg' },
        'settings/d': { file: '/x/y.gif' },
        'settings/e': 'phosphor'
    }));
    assert.equal(js(o), js({
        'control-centre/wifi': { style: 'phosphor' },
        'settings/keyboard': { file: '/home/me/k.svg', tint: true },
        'settings/mouse': { file: '/home/me/m.PNG', tint: false }
    }));
});
check(() => {
    const many = {};
    for (let i = 0; i < 500; ++i) many['settings/x' + i] = { style: 'tabler' };
    assert.equal(Object.keys(I.parseOverrides(JSON.stringify(many))).length, I.MAX_OVERRIDES);
});
// Set, put back, and round trip.
check(() => {
    let m = I.withOverride({}, 'settings', { style: 'fluent' });
    m = I.withOverride(m, 'keyboard', { file: '/a/b.svg', tint: false });
    assert.equal(I.serializeOverrides(I.parseOverrides(I.serializeOverrides(m))), I.serializeOverrides(m));
    assert.equal(I.serializeOverrides(m), '{"keyboard":{"file":"/a/b.svg","tint":false},"settings":{"style":"fluent"}}');
    m = I.withOverride(m, 'settings', null);
    assert.equal(js(Object.keys(m)), '["keyboard"]');
    assert.equal(js(I.withOverride(m, 'battery', { style: 'fluent' })), js(m));
    assert.equal(js(I.withOverride(m, 'keyboard', { style: 'nope' })), '{}');
});

// Which packs to read.
check(() => {
    assert.equal(js(I.neededStyles('lucide', {}, [])), '[]');
    assert.equal(js(I.neededStyles('tabler', { a: { style: 'fluent' }, b: { style: 'tabler' }, c: { file: '/x.svg' } }, ['lucide', 'solar'])),
                 '["tabler","fluent","solar"]');
    assert.equal(js(I.neededStyles('bogus', null, null)), '[]');
});

// The resolver.
check(() => {
    const p = packs['phosphor'];
    assert.equal(I.resolve('settings', 'lucide', {}, {}).url, '');
    assert.equal(I.resolve('settings', 'phosphor', {}, {}).url, '');            // not read yet
    const r = I.resolve('settings', 'phosphor', { phosphor: p }, {});
    assert.ok(r.url.startsWith('data:image/svg+xml;utf8,%3Csvg'));
    assert.equal(decodeURIComponent(r.url.slice('data:image/svg+xml;utf8,'.length)), I.svgOf(p, 'settings'));
    assert.equal(r.tint, true);
    // An override wins over the style, and Lucide can be picked for one icon.
    const t = I.resolve('settings', 'lucide', { phosphor: p }, { settings: { style: 'phosphor' } });
    assert.equal(t.url, r.url);
    assert.equal(I.resolve('settings', 'phosphor', { phosphor: p }, { settings: { style: 'lucide' } }).url, '');
    const f = I.resolve('settings', 'phosphor', {}, { settings: { file: '/home/a b/c.png', tint: false } });
    assert.equal(f.url, 'file:///home/a%20b/c.png');
    assert.equal(f.tint, false);
    assert.equal(I.resolve('nothing/here', 'phosphor', { phosphor: p }, {}).url, '');
});
check(() => {
    assert.equal(I.svgOf(null, 'x'), '');
    assert.equal(I.svgOf({ icons: { x: 5 }, w: 24, h: 24 }, 'x'), '');
    assert.equal(I.svgOf({ icons: { x: ['<path/>', 20, 20] }, w: 24, h: 24 }, 'x'),
                 '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20" width="20" height="20"><path/></svg>');
    assert.equal(I.parsePack('{"id":"a","icons":{},"w":0,"h":24}', 'a'), null);
    assert.equal(I.dataUrl(''), '');
});

check(() => {
    // KEYS lists every styled icon, sorted, without the battery.
    assert.equal(js(I.KEYS.slice()), js(keys.filter(k => !k.startsWith('_')).sort()));
    assert.ok(I.KEYS.every(k => I.isSwappable(k)));
    assert.equal(I.searchKeys('').length, I.KEYS.length);
    assert.ok(I.searchKeys('wifi off').includes('control-centre/wifi-off'));
    assert.ok(I.searchKeys('WEATHER').every(k => k.includes('weather')));
    assert.ok(I.searchKeys('weather').length >= 9);
    assert.equal(I.searchKeys('no such icon at all').length, 0);
    assert.equal(I.keyLabel('control-centre/wifi-off'), 'wifi off');
    assert.equal(I.keyLabel('keyboard'), 'keyboard');
});

console.log(`IconStyles tests passed (${cases} cases).`);
