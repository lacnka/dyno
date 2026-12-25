#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/TimeWindow.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.minutes('22:30'), 1350));
check(() => assert.equal(m.minutes(' 7:05 '), 425));
check(() => assert.equal(m.minutes('00:00'), 0));
check(() => assert.equal(m.minutes('23:59'), 1439));
for (const bad of ['', '24:00', '12:60', '1230', 'ab:cd', '12:5', undefined, null, '-1:00'])
    check(() => assert.equal(m.minutes(bad), -1, `minutes(${bad})`));

// Same-day window [09:00, 17:00)
check(() => assert.equal(m.contains(m.minutes('08:59'), '09:00', '17:00'), false));
check(() => assert.equal(m.contains(m.minutes('09:00'), '09:00', '17:00'), true));
check(() => assert.equal(m.contains(m.minutes('16:59'), '09:00', '17:00'), true));
check(() => assert.equal(m.contains(m.minutes('17:00'), '09:00', '17:00'), false));

// Overnight window [22:00, 07:00)
check(() => assert.equal(m.contains(m.minutes('21:59'), '22:00', '07:00'), false));
check(() => assert.equal(m.contains(m.minutes('22:00'), '22:00', '07:00'), true));
check(() => assert.equal(m.contains(m.minutes('23:59'), '22:00', '07:00'), true));
check(() => assert.equal(m.contains(m.minutes('00:00'), '22:00', '07:00'), true));
check(() => assert.equal(m.contains(m.minutes('06:59'), '22:00', '07:00'), true));
check(() => assert.equal(m.contains(m.minutes('07:00'), '22:00', '07:00'), false));
check(() => assert.equal(m.contains(m.minutes('12:00'), '22:00', '07:00'), false));

// A half-filled form does nothing.
check(() => assert.equal(m.contains(600, '10:00', '10:00'), false));
check(() => assert.equal(m.contains(600, 'x', '11:40'), false));
check(() => assert.equal(m.contains(600, '08:20', ''), false));

check(() => assert.equal(m.ofDay(new Date(2026, 11, 18, 13, 7)), 13 * 60 + 7));

// text / normal: what the Settings pages store for typed text.
check(() => assert.equal(m.text(0), '00:00'));
check(() => assert.equal(m.text(425), '07:05'));
check(() => assert.equal(m.text(1439), '23:59'));
for (const bad of [-1, 1440, 12.5, NaN, Infinity, '600', null, undefined])
    check(() => assert.equal(m.text(bad), '', `text(${bad})`));
check(() => assert.equal(m.normal('7:00'), '07:00'));
check(() => assert.equal(m.normal(' 22:30 '), '22:30'));
for (const bad of ['', '24:00', '7', '7:0', 'noon', '12:60'])
    check(() => assert.equal(m.normal(bad), '', `normal(${bad})`));

// Every stored time passes the settings file's own check, so it is not
// replaced by the default at the next start.
const schema = load('components/data/ConfigSchema.js').SCHEMA;
for (const key of ['dndScheduleStart', 'dndScheduleEnd', 'soundQuietFrom', 'soundQuietTo', 'nightLightFrom', 'nightLightTo']) {
    const pattern = new RegExp(schema.find(entry => entry.k === key).pattern);
    for (let minutes = 0; minutes < 24 * 60; minutes += 7)
        check(() => assert.ok(pattern.test(m.normal(m.text(minutes).replace(/^0/, ''))), `${key} ${minutes}`));
}

// The next start or end.
check(() => assert.equal(m.msUntilChange(new Date(2026, 0, 1, 19, 0, 0), '20:00', '07:00'), 3600000));
check(() => assert.equal(m.msUntilChange(new Date(2026, 0, 1, 21, 0, 0), '20:00', '07:00'), 10 * 3600000));
// exactly at an edge: the next one, not zero
check(() => assert.equal(m.msUntilChange(new Date(2026, 0, 1, 20, 0, 0), '20:00', '07:00'), 11 * 3600000));
check(() => assert.equal(m.msUntilChange(new Date(2026, 0, 1, 20, 0, 0), '20:00', '20:00'), -1));

// R67: a typed time is tidied to HH:MM, or refused.
for (const [typed, want] of [['7:30', '07:30'], [' 07:30 ', '07:30'], ['23:59', '23:59'], ['00:00', '00:00'],
                             ['24:00', ''], ['7:5', ''], ['19:60', ''], ['', ''], ['seven', ''], [null, '']])
    check(() => assert.equal(m.normal(typed), want, JSON.stringify(typed)));

check(() => assert.equal(m.contains('x', '12:00', '14:00'), false));

console.log(`TimeWindow tests passed (${cases} cases).`);
