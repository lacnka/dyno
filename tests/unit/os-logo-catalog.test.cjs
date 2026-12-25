#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const root = path.join(__dirname, '../..');
const catalog = load('components/data/OsLogoCatalog.js');

// Ids are unique and file-name safe.
const ids = catalog.entries.map(entry => entry.id);
assert.equal(new Set(ids).size, ids.length, 'duplicate logo ids');
for (const id of ids)
    assert.match(id, /^[a-z0-9][a-z0-9-]*$/, `unsafe logo id: ${id}`);

// The default exists, and every entry points at a real file.
assert.ok(catalog.getById(catalog.DEFAULT_ID), 'DEFAULT_ID is not in the catalog');
for (const entry of catalog.entries) {
    assert.ok(entry.label && entry.label.length > 0, `${entry.id}: empty label`);
    assert.ok(
        fs.existsSync(path.join(root, entry.source)),
        `${entry.id}: missing file ${entry.source}`
    );
}

// No logo file exists without a catalog row.
const onDisk = fs
    .readdirSync(path.join(root, 'assets/os-logos'))
    .filter(name => name.endsWith('.svg'))
    .map(name => name.slice(0, -4))
    .sort();
assert.deepEqual(onDisk, [...ids].sort(), 'assets/os-logos and OsLogoCatalog.rows differ');

// Lookup behaviour, including fallbacks for unknown / malformed ids.
assert.equal(catalog.sourceFor('fedora'), 'assets/os-logos/fedora.svg');
assert.equal(catalog.sourceFor('does-not-exist'), `assets/os-logos/${catalog.DEFAULT_ID}.svg`);
assert.equal(catalog.sourceFor(undefined), `assets/os-logos/${catalog.DEFAULT_ID}.svg`);
assert.equal(catalog.sourceFor(null), `assets/os-logos/${catalog.DEFAULT_ID}.svg`);
assert.equal(catalog.getById('nope'), null);

// Every logo is one flat black shape: no card, no colour, no gradient, a square viewBox,
// so it can be tinted with the text colour of any surface (light or dark).
for (const id of ids) {
    const svg = fs.readFileSync(path.join(root, `assets/os-logos/${id}.svg`), 'utf8');
    const box = svg.match(/viewBox="([-\d.e ]+)"/);
    assert.ok(box, `${id}: no viewBox`);
    const [, , w, h] = box[1].trim().split(/\s+/).map(Number);
    assert.ok(Math.abs(w - h) < 1e-6 * Math.max(w, h), `${id}: viewBox is not square (${w} x ${h})`);
    assert.match(svg, /fill="#000"/, `${id}: not a single black fill`);
    assert.ok(!/(linearGradient|radialGradient|<image|<rect[^>]*rx=|stop-color|style=|<text|<mask|<filter)/.test(svg), `${id}: gradient, card, text or effect`);
    const colours = (svg.match(/#[0-9a-fA-F]{3,8}\b/g) || []).map(c => c.toLowerCase());
    assert.ok(colours.every(c => c === '#000'), `${id}: has a colour other than black: ${colours}`);
}

// The logos that earlier versions offered under other ids still resolve.
assert.equal(catalog.canonicalId('raspbian'), 'raspberry-pi');
assert.equal(catalog.canonicalId('ubuntu-studio'), 'ubuntu');
assert.equal(catalog.canonicalId('steamos'), catalog.DEFAULT_ID);          // no free monochrome logo: default
assert.equal(catalog.canonicalId('constructor'), catalog.DEFAULT_ID);      // Object.prototype names are not ids
assert.equal(catalog.canonicalId('__proto__'), catalog.DEFAULT_ID);
assert.equal(catalog.sourceFor('raspbian'), 'assets/os-logos/raspberry-pi.svg');
for (const [old, now] of Object.entries(catalog.aliases))
    assert.ok(catalog.getById(now), `alias ${old} points at a missing logo ${now}`);
assert.ok(ids.length >= 70, `catalogue should be very complete, has ${ids.length}`);
for (const id of ['apple', 'windows', 'android', 'linux', 'arch', 'debian', 'fedora', 'ubuntu', 'nixos', 'freebsd', 'opensuse', 'gentoo'])
    assert.ok(catalog.getById(id), `missing ${id}`);

console.log(`OsLogoCatalog tests passed (${ids.length} logos).`);
