#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/UpdateModel.js');
let count = 0;
const ok = (cond, msg) => { assert.ok(cond, msg); count += 1; };
const eq = (a, b, msg) => { assert.deepEqual(JSON.parse(JSON.stringify(a)), b, msg); count += 1; };

// Channels.
eq(m.validChannel('main'), 'main');
eq(m.validChannel('stable'), 'stable');
eq(m.validChannel('nightly'), 'stable', 'unknown channels fall back to stable');
eq(m.validChannel(undefined), 'stable');

// Versions.
eq(m.shortCommit('a'.repeat(40)), 'aaaaaaa');
eq(m.shortCommit('not hex!'), '');
eq(m.versionLabel('0.4.1', 'b'.repeat(40)), '0.4.1 (bbbbbbb)');
eq(m.versionLabel('0.4.1', ''), '0.4.1');
eq(m.versionLabel('unknown', 'c'.repeat(40)), 'build ccccccc');
eq(m.versionLabel('', ''), 'unknown version');

// Parsing the updater's answer.
eq(m.parseStatus('').ok, false, 'empty output is not a status');
eq(m.parseStatus('not json').ok, false);
eq(m.parseStatus('null').ok, false);
const ready = m.parseStatus('note: x\n' + JSON.stringify({
    channel: 'main', checkedAt: 1000, result: 'ready',
    current: { version: '0.4.0', commit: 'a'.repeat(40) },
    available: { version: '0.4.1', commit: 'b'.repeat(40), channel: 'main', notes: '- One\n- Two' },
    prepared: { version: '0.4.1', commit: 'b'.repeat(40), selfTest: '62 checks passed' },
    history: [{ version: '0.3.9', commit: '', leftAt: 5, reason: 'updated', backup: '/secret/path' }],
    pending: false
}));
eq(ready.ok, true);
eq(ready.channel, 'main');
eq(ready.ready, true, 'prepared copy of the same version is ready');
eq(ready.selfTest, '62 checks passed');
eq(ready.available.version, '0.4.1');
eq(ready.history.length, 1);
ok(!('backup' in ready.history[0]), 'backup paths are not kept in the page model');
const stale = m.parseStatus(JSON.stringify({
    available: { version: '0.4.2', commit: '' }, prepared: { version: '0.4.1', commit: '' }
}));
eq(stale.ready, false, 'a prepared copy of another version is not ready');
const many = m.parseStatus(JSON.stringify({ history: [{}, {}, {}, {}, {}] }));
eq(many.history.length, 3, 'Go back offers at most three versions');
eq(m.parseStatus(JSON.stringify({ checkedAt: -4 })).checkedAt, 0);
eq(m.parseStatus(JSON.stringify({ channel: 'evil' })).channel, 'stable');

// The daily check.
const day = 24 * 60 * 60 * 1000;
const now = 1_800_000_000_000;
eq(m.isDue(0, now), true, 'never checked: due');
eq(m.isDue(now / 1000 - 60, now), false, 'checked a minute ago: not due');
eq(m.isDue((now - day) / 1000, now), true, 'a day ago: due');
eq(m.isDue((now + 2 * day) / 1000, now), true, 'a check in the future (clock changed): due');
eq(m.msUntilDue(0, now), 0);
eq(m.msUntilDue((now - day + 3600000) / 1000, now), 3600000, 'due in an hour');
eq(m.msUntilDue((now - day + 10) / 1000, now), 60000, 'never sooner than a minute');
eq(m.nextCheckMs((now - day + 3600000) / 1000, now), 3600000, 'the next check when the day is over');
eq(m.nextCheckMs(0, now), 3600000, 'no answer yet: again in an hour');

// What's new.
eq(m.noteLines('- One\n\n* Two\n## Heading\n3. Three\n  plain  '), ['One', 'Two', 'Heading', 'Three', 'plain']);
eq(m.noteLines(Array.from({ length: 60 }, (_, i) => '- ' + i).join('\n')).length, 40);
eq(m.noteLines(''), []);

// Times.
eq(m.timeAgo(0, now), 'never');
eq(m.timeAgo(now / 1000 - 10, now), 'just now');
eq(m.timeAgo(now / 1000 - 60, now), '1 minute ago');
eq(m.timeAgo(now / 1000 - 300, now), '5 minutes ago');
eq(m.timeAgo(now / 1000 - 3600, now), '1 hour ago');
eq(m.timeAgo(now / 1000 - 86400, now), 'yesterday');
eq(m.timeAgo(now / 1000 - 3 * 86400, now), '3 days ago');

// Headlines.
eq(m.headline(ready, 'check'), 'Checking for updates…');
eq(m.headline(ready, 'install'), 'Installing the update…');
eq(m.headline(ready, 'rollback'), 'Going back…');
eq(m.headline(m.emptyStatus(), ''), 'Update status is not known yet.');
eq(m.headline(ready, ''), 'DynoShell 0.4.1 (bbbbbbb) is ready to install.');
eq(m.headline(stale, ''), 'DynoShell 0.4.2 is available.');
eq(m.headline(m.parseStatus(JSON.stringify({ result: 'up-to-date' })), ''), 'DynoShell is up to date.');
eq(m.headline(m.parseStatus(JSON.stringify({ result: 'skipped-metered' })), ''),
    'The daily check waits while your connection is metered.');
eq(m.headline(m.parseStatus(JSON.stringify({ installAtLogin: true, available: { version: '1.0.0' } })), ''),
    'DynoShell 1.0.0 installs when you next log in.');

// Restart rules: never while locked or full screen.
eq(m.restartBlock(false, false), '');
ok(m.restartBlock(true, false).includes('locked'));
ok(m.restartBlock(false, true).includes('full-screen'));
ok(m.restartBlock(true, true).includes('locked'), 'the lock is named first');

// The quiet dot.
eq(m.needsAttention(ready), true, 'a ready update shows the dot');
eq(m.needsAttention(stale), false, 'an update still being prepared does not');
eq(m.needsAttention(m.parseStatus(JSON.stringify({ problem: 'x' }))), true, 'a problem shows the dot');
eq(m.needsAttention(m.parseStatus(JSON.stringify({ result: 'up-to-date' }))), false);
eq(m.needsAttention(null), false);

// What the lock screen reminds of.
eq(m.reminds(ready), true, 'a ready update');
eq(m.reminds(stale), false, 'not one still being prepared');
eq(m.reminds(null), false);
const left = Object.assign({}, ready, { declined: ready.available.version });
eq(m.reminds(left), false, 'not one the person went back from');
eq(m.needsAttention(left), false);

// Argument lists (never a shell string).
eq(m.checkArgs('main', false), ['--channel', 'main', '--json']);
eq(m.checkArgs('x; rm -rf ~', true), ['--channel', 'stable', '--auto', '--json']);
eq(m.applyArgs('login'), ['--apply', '--restart', 'login', '--json']);
eq(m.applyArgs('never'), ['--apply', '--restart', 'never', '--json']);
eq(m.applyArgs('anything'), ['--apply', '--restart', 'now', '--json']);
eq(m.rollbackArgs(2), ['--rollback', '2', '--json']);
eq(m.rollbackArgs(9), ['--rollback', '3', '--json']);
eq(m.rollbackArgs('x'), ['--rollback', '1', '--json']);
eq(m.STATUS_ARGS, ['--status', '--json']);
eq(m.CONFIRM_ARGS, ['--confirm', '--json']);

console.log(`UpdateModel tests passed (${count} checks).`);
