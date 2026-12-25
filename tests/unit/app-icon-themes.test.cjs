#!/usr/bin/env node
'use strict';

// AppIconThemes (R61): installed icon themes and the picture a theme has for an app icon.

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const T = load('components/theme/AppIconThemes.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };
const js = (v) => JSON.stringify(v);

check(() => {
    assert.equal(T.validTheme('Papirus-Dark'), true);
    assert.equal(T.validTheme('Adwaita'), true);
    for (const bad of ['', '..', '.', 'a/b', '../x', 'x;rm', 'a$b', 'x'.repeat(129), null])
        assert.equal(T.validTheme(bad), false, String(bad));
});

check(() => {
    const list = T.parseThemeList([
        'Papirus\tPapirus\t1',
        'Adwaita\tAdwaita\t1',
        'breeze_cursors\tBreeze Cursors\t',     // cursor-only: no icon directories
        'Papirus\tPapirus (system copy)\t1',     // the first one wins (user folders come first)
        'hicolor\tHicolor\t1',                   // the fallback theme everyone has
        'default\tDefault\t1',
        'bad/name\tBad\t1',
        'NoName\t\t1',
        'garbage line',
        ''
    ].join('\n'));
    assert.equal(js(list), js([{ id: 'Adwaita', name: 'Adwaita' }, { id: 'NoName', name: 'NoName' }, { id: 'Papirus', name: 'Papirus' }]));
    assert.equal(js(T.parseThemeList('')), '[]');
    assert.equal(js(T.parseThemeList(undefined)), '[]');
});

check(() => {
    const idx = T.buildIndex([
        '/usr/share/icons/X/16x16/apps/firefox.png',
        '/usr/share/icons/X/48x48/apps/firefox.png',
        '/usr/share/icons/X/32x32/apps/firefox.png',
        '/usr/share/icons/X/24x24@2x/apps/kitty.png',
        '/usr/share/icons/X/64x64/apps/kitty.png',
        '/usr/share/icons/X/scalable/apps/code.svg',
        '/usr/share/icons/X/256x256/apps/code.png',
        '/usr/share/icons/X/symbolic/status/network-wireless.svg',
        'relative/path/x.png',
        '/usr/share/icons/X/48x48/apps/readme.txt',
        ''
    ].join('\n'));
    assert.equal(idx.firefox, '/usr/share/icons/X/48x48/apps/firefox.png');
    assert.equal(idx.kitty, '/usr/share/icons/X/64x64/apps/kitty.png');
    assert.equal(idx.code, '/usr/share/icons/X/scalable/apps/code.svg');
    assert.equal(idx['network-wireless'], '/usr/share/icons/X/symbolic/status/network-wireless.svg');
    assert.equal(Object.keys(idx).length, 4);
});

check(() => {
    assert.equal(T.iconName('firefox'), 'firefox');
    assert.equal(T.iconName('image://icon/nm-applet?x=1'), 'nm-applet');
    assert.equal(T.iconName('/usr/share/pixmaps/a.png'), '');
    assert.equal(T.iconName('file:///a.png'), '');
    assert.equal(T.iconName('image://qspixmap/abc'), '');
    assert.equal(T.iconName(''), '');
    assert.equal(T.iconName(undefined), '');
});

check(() => {
    const idx = { firefox: '/i/a b/firefox.svg', steam: '/i/steam.png' };
    assert.equal(T.lookup(idx, 'firefox'), 'file:///i/a%20b/firefox.svg');
    assert.equal(T.lookup(idx, 'Steam'), 'file:///i/steam.png');
    assert.equal(T.lookup(idx, 'image://icon/firefox'), 'file:///i/a%20b/firefox.svg');
    assert.equal(T.lookup(idx, 'unknown'), '');
    assert.equal(T.lookup(null, 'firefox'), '');
    assert.equal(T.lookup(idx, '/abs/path.png'), '');
});

console.log(`AppIconThemes tests passed (${cases} cases).`);
