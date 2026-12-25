#!/usr/bin/env node
'use strict';

// R54: every UI icon is drawn in one outline style (based on Lucide, ISC):
// a 24 by 24 grid, one 1.75 line width, round ends and corners, white so
// AdaptiveIcon can tint it, and nothing drawn outside the grid. Battery icons
// keep their own drawing. Every icon the code names must exist.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '../..');
const iconRoot = path.join(root, 'assets/icons');
const EXEMPT = new Set(['control-centre/battery.svg', 'settings/battery.svg']);

function walk(dir, out = []) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(full, out);
        else if (entry.name.endsWith('.svg')) out.push(full);
    }
    return out;
}

const files = walk(iconRoot).map(f => path.relative(iconRoot, f).split(path.sep).join('/'));
assert.ok(files.length > 150, `expected the full icon set, found ${files.length}`);
assert.ok(!fs.existsSync(path.join(iconRoot, 'light')), 'icons are tinted; no light copies');
assert.ok(fs.existsSync(path.join(iconRoot, 'LICENSE-lucide.txt')), 'Lucide licence is missing');

// Numbers in a shape's coordinates, with a margin for the round line ends.
const SAFE_MIN = 0.5;
const SAFE_MAX = 23.5;

function absolutePathPoints(d) {
    // Only absolute move and line commands give fixed points without a
    // running position; that is enough to catch a shape placed off the grid.
    const points = [];
    const re = /([MLml])\s*(-?\d*\.?\d+)[\s,]*(-?\d*\.?\d+)/g;
    let m;
    while ((m = re.exec(d)) !== null) {
        if (m[1] === 'M' || m[1] === 'L')
            points.push([Number(m[2]), Number(m[3])]);
    }
    return points;
}

let checked = 0;
for (const name of files) {
    if (EXEMPT.has(name)) continue;
    const text = fs.readFileSync(path.join(iconRoot, name), 'utf8');
    const head = (text.match(/<svg\b[^>]*>/) || [''])[0];
    assert.match(head, /viewBox="0 0 24 24"/, `${name}: not on the 24 grid`);
    assert.match(head, /stroke-width="1\.75"/, `${name}: line width is not 1.75`);
    assert.match(head, /stroke-linecap="round"/, `${name}: line ends are not round`);
    assert.match(head, /stroke-linejoin="round"/, `${name}: corners are not round`);
    assert.match(head, /stroke="#FFFFFF"/, `${name}: not drawn in white for tinting`);
    assert.match(head, /fill="none"/, `${name}: outline icons are not filled`);

    const body = text.slice(text.indexOf(head) + head.length);
    assert.ok(!/stroke-width=/.test(body), `${name}: a shape sets its own line width`);
    assert.ok(!/currentColor/.test(body), `${name}: currentColor draws black, not white`);
    for (const colour of body.match(/(?:fill|stroke)="(#[0-9A-Fa-f]+)"/g) || [])
        assert.match(colour, /"#FFFFFF"/, `${name}: a shape uses another colour (${colour})`);

    const numbers = [];
    for (const m of body.matchAll(/\b(x|y|cx|cy|x1|y1|x2|y2)="(-?\d*\.?\d+)"/g))
        numbers.push([m[1], Number(m[2])]);
    for (const m of body.matchAll(/\bd="([^"]+)"/g))
        for (const [x, y] of absolutePathPoints(m[1]))
            numbers.push(['x', x], ['y', y]);
    for (const m of body.matchAll(/\bpoints="([^"]+)"/g))
        for (const value of m[1].trim().split(/[\s,]+/))
            numbers.push(['point', Number(value)]);
    for (const [attribute, value] of numbers)
        assert.ok(value >= SAFE_MIN && value <= SAFE_MAX,
            `${name}: ${attribute}=${value} is outside the safe area`);
    checked += 1;
}

// Every icon the code names exists (literal names passed to the icon helpers).
const helpers = {
    generalIconSource: '',
    inputIconSource: 'input/',
    controlCentreAssetIconSource: 'control-centre/',
    settingsIconSource: 'settings/',
    powerModeIconSource: 'power/',
};
const sourceFiles = [];
(function collect(dir) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        if (['.git', 'node_modules', 'tests'].includes(entry.name)) continue;
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) collect(full);
        else if (/\.(qml|js)$/.test(entry.name)) sourceFiles.push(full);
    }
})(root);

let referenced = 0;
for (const file of sourceFiles) {
    const text = fs.readFileSync(file, 'utf8');
    for (const [helper, folder] of Object.entries(helpers)) {
        const re = new RegExp(`\\b${helper}\\(\\s*["']([\\w-]+)["']\\s*\\)`, 'g');
        for (const m of text.matchAll(re)) {
            referenced += 1;
            assert.ok(files.includes(`${folder}${m[1]}.svg`),
                `${path.relative(root, file)}: ${helper}("${m[1]}") has no icon`);
        }
    }
}

// Settings rows and pages name their icon with `icon: "name"`.
for (const file of sourceFiles) {
    const rel = path.relative(root, file).split(path.sep).join('/');
    if (!rel.startsWith('components/settings/') && rel !== 'components/data/SettingsCatalog.js') continue;
    const text = fs.readFileSync(file, 'utf8');
    for (const m of text.matchAll(/\b(?:icon|optionIcon): "([a-z0-9-]+)"/g)) {
        referenced += 1;
        assert.ok(files.includes(`settings/${m[1]}.svg`), `${rel}: icon "${m[1]}" has no settings icon`);
    }
}

// The quick toggles' on/off pairs exist, and so do the radio cards' off icons.
const settings = fs.readFileSync(path.join(root, 'IslandSettings.qml'), 'utf8');
for (const m of settings.matchAll(/offIcon: "([\w-]+)"/g))
    assert.ok(files.includes(`control-centre/${m[1]}.svg`), `missing off icon ${m[1]}`);
for (const name of ['wifi-off', 'bluetooth-off', 'volume-muted'])
    assert.ok(files.includes(`control-centre/${name}.svg`), `missing ${name}`);

assert.ok(referenced > 300, `expected many icon references, found ${referenced}`);
console.log(`Icon tests passed (${checked} icons in one style, ${referenced} references).`);
