#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/IdleTransient.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const r = (o) => Object.assign({ volume: 40, muted: false, brightness: 60, volumeAvailable: true, brightnessAvailable: true }, o);

// Level changes
check(() => assert.equal(m.levelChange(null, r({})), ''));
check(() => assert.equal(m.levelChange(r({}), r({})), ''));
check(() => assert.equal(m.levelChange(r({}), r({ volume: 41 })), 'volume'));
check(() => assert.equal(m.levelChange(r({}), r({ muted: true })), 'volume'));
check(() => assert.equal(m.levelChange(r({}), r({ brightness: 70 })), 'brightness'));
check(() => assert.equal(m.levelChange(r({}), r({ volume: 50, brightness: 70 })), 'volume'));
// A monitor that was found has its own level: no change that anyone made (R78).
check(() => assert.equal(m.levelChange(r({ screen: 'panel' }), r({ screen: '6', brightness: 70 })), ''));
check(() => assert.equal(m.levelChange(r({ screen: '6' }), r({ screen: '6', brightness: 70 })), 'brightness'));
check(() => assert.equal(m.levelChange(r({}), r({ volume: 50, volumeAvailable: false })), ''));
check(() => assert.equal(m.levelChange(r({}), r({ brightness: 5, brightnessAvailable: false })), ''));

check(() => assert.equal(m.levelChange(r({ volumeAvailable: false, volume: 0 }), r({ volume: 42 })), ''));   // tool answered late
check(() => assert.equal(m.levelChange(r({ brightnessAvailable: false }), r({ brightness: 10 })), ''));

// R57: a new output device is a new baseline, not a change.
check(() => assert.equal(m.levelChange(r({ output: 1, volume: 30 }), r({ output: 2, volume: 80 })), ''));
check(() => assert.equal(m.levelChange(r({ output: 2, volume: 80 }), r({ output: 2, volume: 81 })), 'volume'));
check(() => assert.equal(m.levelChange(r({ output: 1, volume: 30, brightness: 10 }), r({ output: 2, volume: 80, brightness: 20 })), 'brightness'));
check(() => assert.equal(m.levelChange(r({ volume: 30 }), r({ output: 0, volume: 31 })), 'volume'));   // old readings carry no output

// Description
check(() => assert.deepEqual(plain(m.describeLevel('volume', r({ volume: 42 }))), { kind: 'volume', percent: 42, icon: 'volume', label: '42%' }));
check(() => assert.deepEqual(plain(m.describeLevel('volume', r({ volume: 42, muted: true }))), { kind: 'volume', percent: 0, icon: 'volume-muted', label: 'Muted' }));
check(() => assert.equal(m.describeLevel('volume', r({ volume: 0 })).icon, 'volume-muted'));
check(() => assert.deepEqual(plain(m.describeLevel('brightness', r({ brightness: 130 }))), { kind: 'brightness', percent: 100, icon: 'brightness', label: '100%' }));
check(() => assert.equal(m.describeLevel('brightness', r({ brightness: 'x' })).percent, 0));

// Media: present while a track exists, paused or not.
check(() => assert.equal(m.mediaPresent('Song'), true));
check(() => assert.equal(m.mediaPresent('  '), false));
check(() => assert.equal(m.mediaPresent(''), false));
check(() => assert.equal(m.mediaPresent(undefined), false));
check(() => assert.equal(m.mediaPresent(null), false));
// Only the HUD is a mode; media decorates the idle surface.
check(() => assert.equal(m.pickMode(true), 'hud'));
check(() => assert.equal(m.pickMode(false), ''));
check(() => assert.equal(m.visibleMode, undefined));                   // hover no longer swaps the player for the clock

console.log(`IdleTransient tests passed (${cases} cases).`);
