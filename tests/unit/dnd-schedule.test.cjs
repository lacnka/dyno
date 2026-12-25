#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/DndSchedule.js');

// R75: what the schedule did is marked in Mako itself.
const copy = (v) => JSON.parse(JSON.stringify(v));
assert.deepEqual(copy(m.command(true, true)), ['makoctl', 'mode', '-a', 'do-not-disturb', '-a', 'dynoshell-schedule']);
assert.deepEqual(copy(m.command(true, false)), ['makoctl', 'mode', '-a', 'do-not-disturb', '-r', 'dynoshell-schedule']);
// Without Mako: the same words in a file, run for real.
{
    const { execFileSync } = require('node:child_process');
    const dir = require('node:fs').mkdtempSync(require('node:path').join(require('node:os').tmpdir(), 'dnd-'));
    const sh = c => execFileSync(c[0], copy(c).slice(1), { env: { PATH: process.env.PATH, XDG_RUNTIME_DIR: dir } }).toString();
    const now = () => copy(m.state(sh(m.OWN_QUERY_COMMAND)));
    assert.deepEqual(now(), { on: false, bySchedule: false }, 'no file yet');
    for (const [on, bySchedule] of [[true, true], [true, false], [false, false]]) {
        sh(m.ownCommand(on, bySchedule));
        assert.deepEqual(now(), { on, bySchedule });
    }
    require('node:fs').rmSync(dir, { recursive: true });
}
assert.deepEqual(copy(m.command(false, true)), ['makoctl', 'mode', '-r', 'do-not-disturb', '-r', 'dynoshell-schedule']);
assert.deepEqual(copy(m.state('default\ndo-not-disturb\ndynoshell-schedule\n')), { on: true, bySchedule: true });
assert.deepEqual(copy(m.state('default\ndynoshell-schedule\n')), { on: false, bySchedule: false });
assert.deepEqual(copy(m.state('')), { on: false, bySchedule: false });

console.log('DndSchedule tests passed (6 cases).');
