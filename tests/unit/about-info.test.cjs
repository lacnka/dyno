#!/usr/bin/env node
'use strict';

// AboutInfo: the developer, the project's badges and what's new, shown in
// Settings > About > DynoShell.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/settings/AboutInfo.js');
const root = path.join(__dirname, '../..');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// The developer: the public GitHub name only, never an address.
check(() => assert.equal(m.DEVELOPER.name, 'falaaaaaaafel'));
check(() => assert.equal(m.DEVELOPER.url, 'https://github.com/falaaaaaaafel'));
check(() => assert.ok(!/@/.test(JSON.stringify(plain(m.DEVELOPER)) + JSON.stringify(plain(m.PROJECT)))));
check(() => assert.equal(m.PROJECT.url, 'https://github.com/falaaaaaaafel/dynoshell'));
check(() => assert.equal(m.PROJECT.license, 'GPL-3.0-or-later'));

// The badges match the README's, in its order.
const readme = fs.readFileSync(path.join(root, 'README.md'), 'utf8');
const readmeBadges = (readme.match(/^!?\[!?\[?([A-Za-z: v0-9+]+)\]/gm) || []).length;
const b = plain(m.badges('1.1.0'));
check(() => assert.deepEqual(b.map((x) => x.id), ['ci', 'license', 'version', 'status', 'hyprland', 'quickshell', 'qt']));
check(() => assert.equal(b.length, 7));
check(() => assert.ok(readmeBadges >= 7, 'the README still has its seven badges'));
check(() => assert.equal(b.find((x) => x.id === 'version').value, '1.1.0'));
check(() => assert.equal(plain(m.badges('')).find((x) => x.id === 'version').value, 'unknown'));
check(() => assert.equal(plain(m.badges(undefined)).find((x) => x.id === 'version').value, 'unknown'));
check(() => assert.equal(plain(m.badges(' 2.0.0\n')).find((x) => x.id === 'version').value, '2.0.0'));
const version = fs.readFileSync(path.join(root, 'VERSION'), 'utf8').trim();
check(() => assert.ok(readme.includes('badge/version-' + version + '-'), 'the README version badge says ' + version));
for (const x of b) {
    check(() => assert.ok(x.label.length > 0 && x.value.length > 0, x.id));
    check(() => assert.ok(['green', 'blue', 'cyan', 'purple'].includes(x.tone), x.id));
    check(() => assert.ok(x.url === '' || m.isOpenable(x.url), x.id + ' link may be opened'));
}

// What's new: for the current version, short lines with known icons.
const catalog = load('components/settings/SettingsCatalog.js');
const pageIcons = new Set(plain(catalog.PAGES || catalog.pages || []).map((p) => p.icon));
check(() => assert.equal(m.WHATS_NEW_VERSION, version));
check(() => assert.ok(m.WHATS_NEW.length >= 4 && m.WHATS_NEW.length <= 8));
for (const n of plain(m.WHATS_NEW)) {
    check(() => assert.ok(n.title.length > 0 && n.title.length <= 30, n.title));
    check(() => assert.ok(n.text.length > 0 && n.text.length <= 140, n.title));
    check(() => assert.ok(pageIcons.size === 0 || pageIcons.has(n.icon), n.title + ' icon ' + n.icon));
}

// Links: only the project's own GitHub pages open.
for (const ok of [m.DEVELOPER.url, m.PROJECT.url, m.PROJECT.releasesUrl, m.PROJECT.checksUrl, m.PROJECT.licenseUrl])
    check(() => assert.equal(m.isOpenable(ok), true, ok));
for (const bad of ['', null, undefined, 42, 'http://github.com/falaaaaaaafel', 'https://github.com/falaaaaaaafelx',
    'https://github.com/falaaaaaaafel.evil.example', 'https://github.com/other', 'file:///etc/passwd',
    'https://github.com/falaaaaaaafel/../x', 'https://github.com/falaaaaaaafel/a b', 'https://github.com/falaaaaaaafel/a;rm',
    'https://github.com/falaaaaaaafel/"x', 'https://github.com/falaaaaaaafel/' + 'a'.repeat(300), 'javascript:alert(1)'])
    check(() => assert.equal(m.isOpenable(bad), false, String(bad)));

console.log(`about-info: ${cases} cases passed`);
