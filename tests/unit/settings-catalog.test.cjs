#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/settings/SettingsCatalog.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
const root = path.join(__dirname, '../..');
let cases = 0;
const check = (fn) => { fn(); cases++; };

const pageFile = (p) => path.join(root, 'components/settings/pages', p.component + '.qml');

// A page may embed other page files (the Keyboard page holds the shortcuts page); what the
// window can scroll to is the page file plus everything it embeds.
const embedded = (p) => (p.embeds || []);
const embedFile = (name) => path.join(root, 'components/settings/pages', name + '.qml');
// R70: the pages of the Windows group build their rows from lists (`tables`), which name them, and keep
// some of their tabs in components of their own (`parts`).
const tableFile = (name) => path.join(root, 'components/data', name + '.js');
const partFile = (name) => path.join(root, 'components/settings', name + '.qml');
const pageSource = (p) => [pageFile(p), ...embedded(p).map(embedFile), ...(p.tables || []).map(tableFile), ...(p.parts || []).map(partFile)]
    .map((f) => fs.readFileSync(f, 'utf8')).join('\n');

// ---- structure ------------------------------------------------------------

check(() => assert.deepEqual(plain(m.groups().map((g) => g.id)), ['look', 'windows', 'shell', 'connections', 'devices', 'general', 'computer']));
check(() => assert.equal(m.pageIds().length, new Set(m.pageIds()).size, 'page ids are unique'));
check(() => assert.equal(m.pages().length, 29));
// R61: icon styles live on Look > Icons.
check(() => assert.equal(m.page('icons').group, 'look'));
check(() => assert.equal(m.search('phosphor')[0].page, 'icons'));
check(() => assert.equal(m.search('papirus')[0].tab, 'apps'));
check(() => assert.equal(m.search('rollback')[0].page, 'updates', 'R54: Updates page'));
check(() => assert.equal(m.search('upgrade')[0].page, 'updates'));
// R71: the Windows page became a group of five, so that no page has more tabs than fit in a line.
check(() => assert.deepEqual(plain(m.pagesInGroup('windows').map((p) => p.id)), ['windows', 'windowlook', 'windowmotion', 'workspaces', 'windowrules']));
check(() => assert.equal(m.search('gaps')[0].page, 'windowlook'));
check(() => assert.equal(m.search('window rule')[0].page, 'windowrules'));
for (const [q, title, page, tab] of [['layout', 'Layout', 'windows', 'layout'], ['window shadow', 'Window shadow colour', 'windowlook', 'shadow'],
        ['bezier', 'Curve', 'windowmotion', 'curves'], ['scratchpad', 'Every scratchpad', 'workspaces', 'places'], ['waybar', 'Other bars', 'windowrules', 'panels']]) {
    const hit = m.search(q, 100).find((r) => r.title === title);
    check(() => assert.ok(hit && hit.page === page && hit.tab === tab, `${q}: ${JSON.stringify(hit)}`));
}
check(() => assert.equal(m.search('window rule')[0].tab, 'rules'));
check(() => assert.equal(m.page('wallpaper').group, 'look'));
check(() => assert.equal(m.search('swww')[0].page, 'wallpaper'));
check(() => assert.ok(m.search('slideshow').some((r) => r.page === 'wallpaper' && r.title === 'Change the picture')));

for (const p of m.pages()) {
    check(() => assert.ok(m.groups().some((g) => g.id === p.group), `${p.id}: group exists`));
    check(() => assert.ok(p.label && p.subtitle, `${p.id}: has a label and subtitle`));
    check(() => assert.ok(fs.existsSync(pageFile(p)), `${p.id}: ${p.component}.qml exists`));
    check(() => assert.ok(
        fs.existsSync(path.join(root, 'assets/icons/settings', p.icon + '.svg')), `${p.id}: icon ${p.icon} exists`));
    check(() => assert.equal(m.page(p.id).component, p.component));

    for (const name of embedded(p)) {
        check(() => assert.ok(fs.existsSync(embedFile(name)), `${p.id}: embedded ${name}.qml exists`));
        check(() => assert.notEqual(name, p.component, `${p.id}: does not embed itself`));
    }
}

for (const g of m.groups())
    check(() => assert.ok(m.pagesInGroup(g.id).length > 0, `${g.id}: not empty`));

check(() => assert.equal(m.page('nope'), null));

// Every page file is used by exactly one page, and every page file is a page.
const files = fs.readdirSync(path.join(root, 'components/settings/pages'))
    .filter((f) => f.endsWith('Page.qml')).map((f) => f.replace('.qml', '')).sort();
check(() => assert.deepEqual(files, plain(m.pages().flatMap((p) => [p.component, ...embedded(p)]).sort())));

// R53: a `top` result on a page with tabs names the tab that holds it, and
// that tab exists on the page (otherwise the page opened on the last tab used).
const pageTabIds = (p) => {
    const src = fs.readFileSync(pageFile(p), 'utf8');
    const m2 = src.match(/property var tabs:[^\n]*\[([\s\S]*?)\]\s*\n/);
    return m2 ? [...m2[1].matchAll(/id: "([^"]+)"/g)].map((x) => x[1]) : [];
};
for (const e of m.entries ? m.entries() : []) {
    if (!e.top) continue;
    const p = m.page(e.page);
    const ids = pageTabIds(p);
    if (ids.length === 0) continue;
    check(() => assert.ok(ids.includes(e.tab), `${e.page} "${e.title}": tab ${e.tab} is one of ${ids.join(', ')}`));
}

check(() => assert.equal(m.search('hotspot').find((r) => r.title === 'Hotspot').tab, 'more'));
check(() => assert.equal(m.search('battery status').find((r) => r.title === 'Battery status').tab, 'battery'));

// ---- old ids --------------------------------------------------------------

check(() => assert.equal(m.canonicalPage('about'), 'about'));
check(() => assert.equal(m.canonicalPage('general'), 'island'));
check(() => assert.equal(m.canonicalPage('idle'), 'island'));
check(() => assert.equal(m.canonicalPage('unknown'), m.pages()[0].id));
check(() => assert.equal(m.canonicalPage(''), m.pages()[0].id));
check(() => assert.equal(m.canonicalPage(undefined), m.pages()[0].id));
check(() => assert.equal(m.canonicalPage(null), m.pages()[0].id));
check(() => assert.equal(m.canonicalPage('toString'), m.pages()[0].id, 'not fooled by object keys'));
check(() => assert.equal(m.canonicalPage('keybindings'), 'keyboard'));
for (const old of ['general', 'appearance', 'idle', 'animation', 'popups', 'shadow', 'keybindings', 'config', 'about', 'system'])
    check(() => assert.ok(m.page(m.canonicalPage(old)), `old page ${old} still opens something`));

// ---- the index agrees with the pages ---------------------------------------

for (const e of m.entries()) {
    check(() => assert.ok(m.page(e.page), `entry "${e.title}": page ${e.page} exists`));
    check(() => assert.ok(e.title && e.keywords, `entry "${e.title}": has title and keywords`));

    if (e.top !== true) {
        const source = pageSource(m.page(e.page));
        check(() => assert.ok(source.includes('"' + e.title + '"'),
            `entry "${e.title}" is not on ${e.page}, so search could not scroll to it`));
    }
}

const entryKeys = new Set(m.entries().map((e) => e.page + '|' + e.title));
check(() => assert.equal(entryKeys.size, m.entries().length, 'no entry is listed twice'));

// Every control with a title is findable by search.
for (const p of m.pages()) {
    const source = pageSource(p);
    const titles = [...source.matchAll(/^\s*title:\s*"([^"]+)"/gm)].map((x) => x[1]);

    // R71: one table can have its rows on several pages; each row then counts for the one that shows it.
    const sharing = m.pages().filter((q) => q.id === p.id || (q.tables || []).some((t) => (p.tables || []).includes(t)));

    for (const title of titles)
        check(() => assert.ok(sharing.some((q) => entryKeys.has(q.id + '|' + title)), `"${title}" on ${p.id} is missing from the search index`));
}

// A section heading must not read like a searchable setting: the window scrolls to the first
// item whose text equals the entry's title, and it would land on the heading instead.
for (const p of m.pages()) {
    const source = pageSource(p);
    const headings = [...source.matchAll(/^\s*heading:\s*"([^"]+)"/gm)].map((x) => x[1]);
    const titles = new Set(m.entries().filter((e) => e.page === p.id).map((e) => e.title));

    for (const heading of headings)
        check(() => assert.ok(!titles.has(heading), `${p.id}: heading "${heading}" has the same name as a setting`));
}

// R44: a page with tabs declares each tab once, has one pane per tab, opens on its first tab,
// and keeps no setting outside the panes below the first pane.
let pagesWithTabs = 0;
for (const p of m.pages()) {
    const source = fs.readFileSync(pageFile(p), 'utf8');
    const declared = /readonly property var tabs:\s*(?:root\.\w+\s*\?\s*)?\[([^\]]*)\]/.exec(source);
    const panes = [...source.matchAll(/^ {4}SettingsTabPane \{\n {8}tab: "([^"]+)"/gm)].map((x) => x[1]);

    if (!declared) {
        check(() => assert.equal(panes.length, 0, `${p.id}: panes without a tabs list`));
        continue;
    }

    pagesWithTabs++;
    const ids = [...declared[1].matchAll(/id: "([^"]+)"/g)].map((x) => x[1]);
    const first = /property string currentTab: "([^"]+)"/.exec(source);

    check(() => assert.ok(ids.length >= 2, `${p.id}: a page with tabs has at least two`));
    check(() => assert.equal(new Set(ids).size, ids.length, `${p.id}: tab ids repeat`));
    check(() => assert.deepEqual(panes, ids, `${p.id}: one pane per tab, in the same order`));
    check(() => assert.ok(first && first[1] === ids[0], `${p.id}: opens on its first tab`));

    // After the first pane only panes follow at the page's top level.
    const tail = source.slice(source.search(/^ {4}SettingsTabPane \{/m));
    const topLevel = [...tail.matchAll(/^ {4}([A-Z]\w*) \{/gm)].map((x) => x[1]);
    check(() => assert.ok(topLevel.every((name) => name === 'SettingsTabPane'), `${p.id}: ${topLevel.join(',')} below the tabs`));
}
check(() => assert.ok(pagesWithTabs >= 8, `only ${pagesWithTabs} pages have tabs`));

// ---- search -----------------------------------------------------------------

const top = (q) => m.search(q).map((r) => r.title);

check(() => assert.deepEqual(plain(m.search('')), []));
check(() => assert.deepEqual(plain(m.search('   ')), []));
check(() => assert.deepEqual(plain(m.search('!!!')), []));
check(() => assert.deepEqual(plain(m.search(null)), []));
check(() => assert.deepEqual(plain(m.search('zzzzqqq')), []));
check(() => assert.equal(top('volume')[0], 'Volume'));
check(() => assert.equal(m.search('volume')[0].page, 'sound'));
check(() => assert.equal(m.search('volume')[0].pageLabel, 'Sound'));
// R43: Display is its own page; brightness, night light and monitors are there
check(() => assert.equal(m.page('display').label, 'Display'));
check(() => assert.equal(m.page('display').group, 'devices'));
check(() => assert.equal(m.search('brightness')[0].page, 'display'));
check(() => assert.equal(m.search('night light')[0].page, 'accessibility', 'R53: night light moved to Accessibility'));
check(() => assert.equal(m.search('night light')[0].tab, 'colour'));
// R53: Accessibility holds the options that were spread over other pages, each once.
check(() => assert.equal(m.page('accessibility').group, 'general'));
for (const [q, title, tab] of [['zoom', 'Screen zoom', 'vision'], ['larger text', 'Larger text', 'vision'], ['colour blind', 'Colour filter', 'colour'],
        ['repeat rate', 'Repeat rate', 'typing'], ['cursor size', 'Cursor size', 'vision'], ['balance', 'Balance', 'hearing'],
        ['reduced motion', 'Reduced motion', 'motion'], ['visual alert', 'Flash the Island for notifications', 'hearing'], ['bold', 'Bold text', 'vision']]) {
    const hit = m.search(q).find((r) => r.title === title);
    check(() => assert.ok(hit && hit.page === 'accessibility' && hit.tab === tab, `${q}: ${JSON.stringify(hit)}`));
}
check(() => assert.equal(m.search('refresh rate')[0].title, 'Refresh rate'));
check(() => assert.equal(m.search('dummy output')[0].page, 'sound'));
check(() => assert.ok(top('volume').includes('Volume and brightness HUD')));
check(() => assert.equal(top('dnd')[0], 'Do Not Disturb schedule'));
check(() => assert.equal(top('BRIGHT')[0], 'Brightness'));
check(() => assert.ok(top('colors').includes('Colours from the artwork'), 'keyword spelling variants'));
check(() => assert.ok(top('clipboard').includes('Record clipboard history')));
check(() => assert.equal(m.search('clipboard')[0].page, 'controlcentre'));
check(() => assert.equal(top('reset')[0], 'Reset to defaults'));
check(() => assert.equal(top('mako')[0], "Hide Mako's own banners"));
check(() => assert.equal(top("Hide Mako's")[0], "Hide Mako's own banners", 'apostrophes are ignored'));

// A prefix finds the shorter, closer title first.
check(() => assert.deepEqual(plain(top('vol').slice(0, 2)), ['Volume', 'Volume and brightness HUD']));
check(() => assert.equal(top('vol')[2], 'Ringtone volume', 'a later word of a title also matches'));
check(() => assert.equal(top('vol')[3], 'Microphone volume', 'the shorter of two such titles comes first'));
check(() => assert.equal(top('vol')[4], 'Sound', 'a keyword-only match comes after the title matches'));
check(() => assert.ok(top('vol').indexOf('Volume and brightness HUD') > top('vol').indexOf('Volume')));

// Several words must all match.
check(() => assert.deepEqual(plain(top('shadow blur')), ['Blur']));
check(() => assert.deepEqual(plain(top('shadow zzz')), []));

// A page can be found by name and opens at its top.
check(() => assert.deepEqual(plain(m.search('weather')[0]),
    { page: 'weather', pageLabel: 'Weather', title: 'Weather', top: true }));
check(() => assert.equal(m.search('keyboard')[0].page, 'keyboard'));
check(() => assert.equal(m.search('sound')[0].page, 'sound'));
check(() => assert.equal(m.search('touchpad')[0].page, 'pointer'));
check(() => assert.equal(top('repeat rate')[0], 'Repeat rate'));
check(() => assert.equal(m.search('shortcuts')[0].page, 'keyboard'));
check(() => assert.ok(top('caps').includes('Caps Lock key')));
check(() => assert.ok(top('palm').includes('Ignore touchpad while typing')));

// Ranking: whole title, then title starts with it, then contains it, then keywords.
check(() => assert.equal(top('opacity')[0], 'Opacity'));
check(() => assert.equal(top('blur')[0], 'Blur'));
// R53: the Animation page became the Motion tab of Appearance.
check(() => assert.equal(m.search('animation')[0].page, 'appearance'));
check(() => assert.equal(m.search('animation')[0].tab, 'motion'));
check(() => assert.equal(m.search('shadow opacity')[0].tab, 'shadows'));

// Limits.
check(() => assert.ok(m.search('a', 3).length <= 3));
check(() => assert.ok(m.search('a').length <= 8));
check(() => assert.ok(m.search('a', 100).length > 8));
check(() => assert.ok(m.search('a', 0).length <= 8));

// Searching never throws on odd input.
for (const odd of ['\\', '(', '[', '*', '.*', 'a'.repeat(5000), '\u0000', '\ud83d\ude00'])
    check(() => assert.doesNotThrow(() => m.search(odd)));

// A query is only ever matched, never run: results are plain data.
check(() => assert.deepEqual(plain(Object.keys(m.search('volume')[0]).sort()), ['page', 'pageLabel', 'title', 'top']));

// Keyboard page switching follows the sidebar and wraps.
check(() => {
    const order = m.sidebarOrder();
    assert.equal(order.length, m.pageIds().length);
    assert.equal(m.neighbourPage(order[0], 1), order[1]);
    assert.equal(m.neighbourPage(order[0], -1), order[order.length - 1]);
    assert.equal(m.neighbourPage(order[order.length - 1], 1), order[0]);
    assert.equal(m.neighbourPage(order[2], 0), order[2]);
});
check(() => assert.equal(m.neighbourPage('no-such-page', 1), m.sidebarOrder()[1]));

// R53: every page opens with a picture of what it sets.
const PICTURES = ['PageStage', 'AccessibilityStage', 'WindowStage', 'PointerStage', 'IslandPartsPreview', 'IslandShapeStage', 'KeyboardPreview',
    'DisplayArrangement', 'ConnectionHero', 'WallpaperGrid', 'IconStyleGrid', 'SystemClock', 'BatteryIcon', 'ThemeSwatch', '    Stage {'];
for (const p of m.pages())
    check(() => assert.ok(PICTURES.some((name) => pageSource(p).includes(name)), `${p.id} has no picture`));

// R54: Settings regrouped into six groups; Popups and System Info became tabs.
check(() => assert.equal(m.canonicalPage('popups'), 'island'));
check(() => assert.equal(m.legacyTab('popups'), 'popups'));
check(() => assert.equal(m.canonicalPage('system'), 'about'));
check(() => assert.equal(m.legacyTab('system'), 'computer'));
check(() => assert.equal(m.legacyTab('keybindings'), 'shortcuts'));
check(() => assert.equal(m.legacyTab('idle'), 'idle'));
check(() => assert.equal(m.page('popups'), null));
check(() => assert.equal(m.page('system'), null));
for (const id of ['island', 'controlcentre', 'notifications', 'lockscreen', 'weather'])
    check(() => assert.equal(m.page(id).group, 'shell'));
for (const id of ['display', 'sound', 'keyboard', 'pointer', 'power'])
    check(() => assert.equal(m.page(id).group, 'devices'));
check(() => assert.equal(m.page('ringtones').group, 'general'));
for (const id of ['updates', 'config', 'about'])
    check(() => assert.equal(m.page(id).group, 'computer'));
// No group is a catch-all: every group has between 2 and 5 pages.
for (const g of m.groups())
    check(() => { const n = m.pages().filter((p) => p.group === g.id).length; assert.ok(n >= 2 && n <= 5, g.id + ': ' + n); });
check(() => assert.equal(m.search('dashboard gap')[0].page, 'island'));
check(() => assert.equal(m.search('kernel')[0].page, 'about'));

console.log(`ok   settings-catalog: ${cases} cases`);

