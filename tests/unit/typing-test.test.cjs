#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/TypingTest.js');
const k = load('components/data/Keybindings.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// ---- words ----------------------------------------------------------------
check(() => assert.deepEqual(plain(m.words(7, 30)), plain(m.words(7, 30)), 'same seed, same words'));
check(() => assert.notDeepEqual(plain(m.words(7, 30)), plain(m.words(8, 30))));
check(() => assert.equal(m.words(1, 50).length, 50));
check(() => assert.equal(m.words(1, 0).length, 0));
check(() => assert.equal(m.words(1, 9999).length, 400, 'capped'));
check(() => assert.equal(m.words(0, 5).length, 5, 'seed 0 still works'));
check(() => assert.ok(m.words(3, 200).every((w) => m.WORDS.includes(w))));
check(() => { const w = m.words(5, 300); for (let i = 1; i < w.length; i++) assert.notEqual(w[i], w[i - 1]); });
check(() => assert.ok(m.WORDS.every((w) => /^[a-z]+$/.test(w)), 'plain English words'));

// ---- score ----------------------------------------------------------------
const target = ['the', 'quick', 'river', 'light'];
check(() => assert.deepEqual(plain(m.score(target, 'the quick river light', 60)),
    { wpm: 4, accuracy: 100, words: 4, typedWords: 4, seconds: 60 }));
// 22 chars incl. spaces in 30 s -> 22 / 5 / 0.5 = 8.8, rounded 9
check(() => assert.equal(m.score(target, 'the quick river light', 30).wpm, 9));
check(() => assert.equal(m.score(target, 'the quikc', 60).words, 1));
check(() => assert.equal(m.score(target, 'the quikc', 60).accuracy, 75, '6 of 8 letters right'));
check(() => assert.equal(m.score(target, '', 60).wpm, 0));
check(() => assert.equal(m.score(target, '', 60).accuracy, 0));
check(() => assert.equal(m.score(null, 'abc', 0).wpm, 0, 'no target, no crash'));
check(() => assert.equal(m.score(target, '   the   quick  ', 60).words, 2, 'extra spaces ignored'));

// ---- marks ----------------------------------------------------------------
check(() => assert.deepEqual(plain(m.marks(target, '')).map((x) => x.state), ['current', 'next', 'next', 'next']));
check(() => assert.deepEqual(plain(m.marks(target, 'the qu')).map((x) => x.state), ['right', 'current', 'next', 'next']));
check(() => assert.deepEqual(plain(m.marks(target, 'teh ')).map((x) => x.state), ['wrong', 'current', 'next', 'next']));

// ---- results --------------------------------------------------------------
check(() => assert.deepEqual(plain(m.parseResults('nonsense')), []));
check(() => assert.deepEqual(plain(m.parseResults('{"a":1}')), []));
check(() => assert.deepEqual(plain(m.parseResults('[{"wpm":"x","accuracy":1}]')), []));
check(() => assert.deepEqual(plain(m.parseResults('[{"wpm":9999,"accuracy":-4,"seconds":45}]')), [{ wpm: 400, accuracy: 0, seconds: 60, at: 0 }]));
let stored = '';
for (let i = 0; i < 25; i++) stored = m.withResult(stored, { wpm: i, accuracy: 90, seconds: 30 }, i);
check(() => assert.equal(m.parseResults(stored).length, 20, 'last 20 kept'));
check(() => assert.equal(m.parseResults(stored)[0].wpm, 5, 'oldest dropped'));
check(() => assert.equal(m.parseResults(stored)[19].wpm, 24));
check(() => assert.equal(m.best(stored), 24));
check(() => assert.equal(m.best(''), 0));
check(() => assert.ok(stored.length < 4096, 'fits its setting'));

// ---- key tester -----------------------------------------------------------
check(() => assert.equal(m.keyId(0x41), 'A'));
check(() => assert.equal(m.keyId(0x35), '5'));
check(() => assert.equal(m.keyId(16777216), 'Escape'));
check(() => assert.equal(m.keyId(32), 'Space'));
check(() => assert.equal(m.keyId(16777250), 'Super'));
check(() => assert.equal(m.keyId(0x61), '', 'lower-case codes are not Qt keys'));
check(() => assert.equal(m.keyId(123456), ''));
check(() => assert.equal(m.keyName(0x2c, ','), ','));
check(() => assert.equal(m.keyName(99999, ''), 'Key 99999'));
// Every id a key code gives is on the picture.
const ids = new Set(m.TESTER_ROWS.flat().map((x) => x[0]));
for (const code of Object.keys(m.QT_KEYS))
    check(() => assert.ok(ids.has(m.QT_KEYS[code]), `${m.QT_KEYS[code]} is drawn`));
for (let c = 0x41; c <= 0x5a; c++)
    check(() => assert.ok(ids.has(String.fromCharCode(c))));
// Rows are about the same width.
const widths = m.TESTER_ROWS.map((r) => r.reduce((s, x) => s + x[2], 0));
check(() => assert.ok(Math.max(...widths) - Math.min(...widths) <= 0.5, widths.join(',')));
check(() => assert.ok(m.testerKeyCount() > 50));

// ---- shortcut cheat sheet -------------------------------------------------
const sheet = k.cheatSheet({ spotlight: 'SUPER+space', settings: 'super+comma' },
    { 'SUPER+Q': 'killactive', 'SUPER+space': 'old launcher', 'SUPER+SHIFT+E': '', 'bad': 'x' });
check(() => assert.deepEqual(plain(sheet.map((e) => e.spec)), ['SUPER+comma', 'SUPER+Q', 'SUPER+space', 'SUPER+SHIFT+E']));
check(() => assert.equal(sheet.find((e) => e.spec === 'SUPER+space').source, 'dynoshell', 'DynoShell wins a shared key'));
check(() => assert.equal(sheet.find((e) => e.spec === 'SUPER+space').label, 'Spotlight'));
check(() => assert.equal(sheet.find((e) => e.spec === 'SUPER+Q').source, 'hyprland'));
check(() => assert.equal(sheet.find((e) => e.spec === 'SUPER+SHIFT+E').label, 'Hyprland shortcut'));
check(() => assert.deepEqual(plain(sheet.find((e) => e.spec === 'SUPER+SHIFT+E').mods), ['SUPER', 'SHIFT']));
check(() => assert.equal(k.cheatFilter(sheet, []).length, 4));
check(() => assert.deepEqual(plain(k.cheatFilter(sheet, ['SHIFT']).map((e) => e.spec)), ['SUPER+SHIFT+E']));
check(() => assert.equal(k.cheatFilter(sheet, ['CTRL']).length, 0));
check(() => assert.deepEqual(plain(k.cheatSheet(null, null)), []));
check(() => assert.deepEqual(plain(k.modsFromQt(0x10000000 | 0x02000000)), ['SUPER', 'SHIFT']));
check(() => assert.deepEqual(plain(k.modsFromQt(0)), []));

console.log(`ok   typing-test: ${cases} cases`);
