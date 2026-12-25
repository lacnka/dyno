#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/DndSchedule.js');

// R75: what the schedule did is marked in Mako itself.
const copy = (v) => JSON.parse(JSON.stringify(v));
assert.deepEqual(copy(m.command(true, true)), ['makoctl', 'mode', '-a', 'do-not-disturb', '-a', 'dynoshell-schedule']);
assert.deepEqual(copy(m.command(true, false)), ['makoctl', 'mode', '-a', 'do-not-disturb', '-r', 'dynoshell-schedule']);
assert.deepEqual(copy(m.command(false, true)), ['makoctl', 'mode', '-r', 'do-not-disturb', '-r', 'dynoshell-schedule']);
assert.deepEqual(copy(m.state('default\ndo-not-disturb\ndynoshell-schedule\n')), { on: true, bySchedule: true });
assert.deepEqual(copy(m.state('default\ndynoshell-schedule\n')), { on: false, bySchedule: false });
assert.deepEqual(copy(m.state('')), { on: false, bySchedule: false });

console.log('DndSchedule tests passed (6 cases).');
