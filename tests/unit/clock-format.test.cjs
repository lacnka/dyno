#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/ClockFormat.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.timeFormat('.'), 'HH.mm'));
check(() => assert.equal(m.timeFormat(':'), 'HH:mm'));

// Anything else is the default dot, never put into a format string.
for (const odd of ['', ' ', '-', '::', '..', 'mm', "'", '\\', 'HH', undefined, null, 5, {}, [], '.:'])
    check(() => assert.equal(m.timeFormat(odd), 'HH.mm', `odd value ${JSON.stringify(odd)}`));

check(() => assert.equal(m.normalizeSeparator(':'), ':'));
check(() => assert.equal(m.normalizeSeparator('x'), '.'));
check(() => assert.equal(m.example('.'), '12.15'));
check(() => assert.equal(m.example(':'), '12:15'));
check(() => assert.equal(m.example('nope'), '12.15'));
check(() => assert.deepEqual(plain(m.SEPARATORS), ['.', ':']));
check(() => assert.equal(m.DEFAULT_SEPARATOR, '.'));

// R44: 12-hour clock, seconds, date styles, first day of the week
check(() => assert.equal(m.timeFormat(':', false, false), 'HH:mm'));
check(() => assert.equal(m.timeFormat(':', true, false), 'h:mm AP'));
check(() => assert.equal(m.timeFormat('.', false, true), 'HH.mm.ss'));
check(() => assert.equal(m.timeFormat(':', true, true), 'h:mm:ss AP'));
check(() => assert.equal(m.timeFormat('x', 'yes', 1), 'HH.mm'));
check(() => assert.equal(m.example(':', true, false), '2:15 PM'));
check(() => assert.equal(m.example('.', false, true), '14.15.30'));
check(() => assert.equal(m.example(':', false, false), '14:15'));
check(() => assert.equal(m.dateFormat('short'), 'ddd, dd MMM'));
check(() => assert.equal(m.dateFormat('iso'), 'yyyy-MM-dd'));
check(() => assert.equal(m.dateFormat('nope'), 'ddd, dd MMM'));
check(() => assert.equal(new Set(m.DATE_STYLES.map((s) => s.value)).size, m.DATE_STYLES.length));
check(() => assert.equal(m.dateOptions().length, m.DATE_STYLES.length));
// Every example is what Qt's format gives for Sunday 20 December 2026.
const names = { ddd: 'Sun', dddd: 'Sunday', MMM: 'Dec', MMMM: 'December' };
const render = (f) => f.replace(/dddd|ddd|dd|d|MMMM|MMM|MM|yyyy/g, (t) => names[t] || ({ dd: '20', d: '20', MM: '12', yyyy: '2026' })[t]);
for (const s of m.DATE_STYLES)
    check(() => assert.equal(render(s.format), s.example, s.value));
check(() => assert.equal(m.calendarLocale('sunday'), 'en_US'));
check(() => assert.equal(m.calendarLocale('monday'), 'en_GB'));
check(() => assert.equal(m.calendarLocale('x'), 'en_GB'));

console.log(`ok   clock-format: ${cases} cases`);
