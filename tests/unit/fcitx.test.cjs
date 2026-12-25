#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/Fcitx.js', { XkbRegistry: 'components/data/XkbRegistry.js' });
const plain = (value) => JSON.parse(JSON.stringify(value));
const eq = (a, b) => assert.deepEqual(plain(a), plain(b));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// Commands: no shell, every argument its own.
check(() => eq(m.call('State'), ['busctl', '--user', '--json=short', 'call', 'org.fcitx.Fcitx5', '/controller', 'org.fcitx.Fcitx.Controller1', 'State']));
check(() => eq(m.call('SetCurrentIM', 's', ['mozc']).slice(-3), ['SetCurrentIM', 's', 'mozc']));

// busctl answers.
check(() => eq(m.values('{"type":"i","data":[2]}'), [2]));
check(() => eq(m.values('[1]'), [1]));
check(() => assert.equal(m.values('not json'), null));
check(() => assert.equal(m.values('{"type":"i"}'), null));
check(() => assert.equal(m.values(''), null));

const AVAILABLE = '{"type":"a(ssssssb)","data":[[["pinyin","Pinyin","拼音","fcitx-pinyin","拼","zh_CN",true],'
    + '["keyboard-us","English (US)","","input-keyboard","en","en",false],'
    + '["mozc","Mozc","Mozc","fcitx-mozc","あ","ja",true],["","bad","","","","",false],["short"]]]}';
const ims = m.inputMethods(m.values(AVAILABLE));
check(() => eq(ims.map((e) => e.name), ['keyboard-us', 'mozc', 'pinyin']));
check(() => eq(ims[2], { name: 'pinyin', label: 'Pinyin', nativeName: '拼音', icon: 'fcitx-pinyin', shortLabel: '拼', language: 'zh_CN', languageName: 'Chinese', configurable: true, keyboard: false }));
check(() => assert.equal(ims[0].keyboard, true));
check(() => assert.equal(ims[1].languageName, 'Japanese'));
check(() => eq(m.inputMethods(null), []));
check(() => eq(m.inputMethods([42]), []));

const GROUP = '{"type":"sa(ss)","data":["keyboard-us",[["keyboard-us",""],["mozc",""],["pinyin","cn"]]]}';
const group = m.groupInfo(m.values(GROUP));
check(() => eq(group, { defaultLayout: 'keyboard-us', items: [{ name: 'keyboard-us', layout: '' }, { name: 'mozc', layout: '' }, { name: 'pinyin', layout: 'cn' }] }));
check(() => eq(m.groupInfo(null), { defaultLayout: '', items: [] }));
check(() => eq(m.groupInfo(['x', 'y']), { defaultLayout: '', items: [] }));
check(() => assert.equal(m.firstString(m.values('{"type":"s","data":["mozc"]}')), 'mozc'));
check(() => assert.equal(m.firstString(null), ''));
check(() => assert.equal(m.stateLabel(2), 'On'));
check(() => assert.match(m.stateLabel(1), /^Off/));
check(() => assert.equal(m.stateLabel(0), 'Not running'));

// Names.
for (const ok of ['mozc', 'keyboard-us', 'keyboard-de-nodeadkeys', 'rime', 'm17n_vi_telex', 'table:wubi'])
    check(() => assert.equal(m.isName(ok), true, ok));
for (const bad of ['', ' mozc', 'mo zc', 'a;b', '-x', 'a'.repeat(90)])
    check(() => assert.equal(m.isName(bad), false, bad));

// Editing the group.
check(() => eq(m.withAdded(group.items, 'rime').map((e) => e.name), ['keyboard-us', 'mozc', 'pinyin', 'rime']));
check(() => eq(m.withAdded(group.items, 'mozc').map((e) => e.name), ['keyboard-us', 'mozc', 'pinyin']));
check(() => eq(m.withRemoved(group.items, 'mozc').map((e) => e.name), ['keyboard-us', 'pinyin']));
check(() => eq(m.withRemoved([{ name: 'keyboard-us', layout: '' }], 'keyboard-us').map((e) => e.name), ['keyboard-us']));
check(() => eq(m.withMovedTo(group.items, 'keyboard-us', 2).map((e) => e.name), ['mozc', 'pinyin', 'keyboard-us']));
check(() => eq(m.withMovedTo(group.items, 'pinyin', 0).map((e) => e.name), ['pinyin', 'keyboard-us', 'mozc']));
check(() => eq(m.withMovedTo(group.items, 'mozc', 9).map((e) => e.name), ['keyboard-us', 'pinyin', 'mozc']));
check(() => eq(m.withMovedTo(group.items, 'nope', 0).map((e) => e.name), ['keyboard-us', 'mozc', 'pinyin']));
check(() => eq(m.setGroupCall('Default', 'keyboard-us', group.items).slice(7),
    ['SetInputMethodGroupInfo', 'ssa(ss)', 'Default', 'keyboard-us', '3', 'keyboard-us', '', 'mozc', '', 'pinyin', 'cn']));
check(() => assert.equal(m.setGroupCall('Default', 'keyboard-us', []), null));
check(() => assert.equal(m.setGroupCall('Default', 'keyboard-us', [{ name: 'a b', layout: '' }]), null));
// R75: a group has the name a person gave it.
check(() => eq(m.setGroupCall('Kerja di rumah é', 'keyboard-us', group.items).slice(7, 9), m.setGroupCall('Default', 'keyboard-us', group.items).slice(7, 9).map(a => a === 'Default' ? 'Kerja di rumah é' : a)));
for (const bad of ['', '-x', 'two\nlines', 'a\tb', 'x'.repeat(81), null])
    check(() => assert.equal(m.setGroupCall(bad, 'keyboard-us', group.items), null, JSON.stringify(bad)));
check(() => assert.equal(m.setGroupCall('Default', 'x', [{ name: 'mozc', layout: 'us;rm' }]), null));

// Search.
check(() => eq(m.search(ims, '', []).map((e) => e.name), ['mozc', 'pinyin']));
check(() => eq(m.search(ims, '', [], true).map((e) => e.name), ['keyboard-us', 'mozc', 'pinyin']));
check(() => eq(m.search(ims, 'chinese', []).map((e) => e.name), ['pinyin']));
check(() => eq(m.search(ims, '拼音', []).map((e) => e.name), ['pinyin']));
check(() => eq(m.search(ims, 'english', []).map((e) => e.name), ['keyboard-us']));
check(() => eq(m.search(ims, '', ['mozc']).map((e) => e.name), ['pinyin']));
check(() => eq(m.search(null, 'x', []), []));

// Errors.
check(() => assert.equal(m.errorMessage('Call failed: The name org.fcitx.Fcitx5 was not provided by any .service files'), 'fcitx5 is not running.'));
check(() => assert.equal(m.errorMessage('Failed to connect to bus: No medium found'), 'The session message bus is not available.'));
check(() => assert.equal(m.errorMessage(''), 'fcitx5 did not answer.'));

console.log(`ok   fcitx: ${cases} cases`);
