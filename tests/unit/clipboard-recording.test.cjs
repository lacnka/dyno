#!/usr/bin/env node
'use strict';

// ClipboardRecording.js: the shell snippets are run for real with fake
// `wl-paste`, `cliphist` and `ps` programs in a temporary directory.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const load = require('./_load.cjs');

const m = load('components/data/ClipboardRecording.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'clip-test-'));
const bin = path.join(dir, 'bin');
fs.mkdirSync(bin);
const stored = path.join(dir, 'stored');

function program(name, body) {
    fs.writeFileSync(path.join(bin, name), '#!/bin/sh\n' + body + '\n', { mode: 0o755 });
}
program('wl-paste', `
case "$1" in
  --list-types) printf '%s\\n' $FAKE_TYPES ;;
  --no-newline) printf '%s' "$FAKE_CLIPBOARD" ;;
esac`);
program('cliphist', `[ "$1" = store ] && cat >> "${stored}"`);
program('ps', `printf '%s\\n' "$FAKE_PS"`);

function run(command, env, input) {
    fs.rmSync(stored, { force: true });
    const result = spawnSync(command[0], command.slice(1), {
        env: { PATH: bin + ':/usr/bin:/bin', ...env },
        input: input || '',
        encoding: 'utf8'
    });
    return {
        status: result.status,
        stdout: result.stdout,
        stored: fs.existsSync(stored) ? fs.readFileSync(stored, 'utf8') : null
    };
}

try {
    // Commands.
    check(() => assert.deepEqual(plain(m.watcherCommand('text')).slice(0, 5), ['wl-paste', '--type', 'text', '--watch', 'sh']));
    check(() => assert.equal(m.watcherCommand('image')[2], 'image'));
    check(() => assert.equal(m.watcherCommand('anything')[2], 'text'));
    check(() => assert.equal(m.watcherCommand('text')[5], '-c'));

    // Watcher: ordinary text is stored, password-manager content is not.
    const store = m.watcherCommand('text').slice(4);          // sh -c <script>
    check(() => assert.equal(run(store, { FAKE_TYPES: 'text/plain text/html' }, 'hello').stored, 'hello'));
    check(() => assert.equal(run(store, { FAKE_TYPES: 'text/plain' }, 'hello').status, 0));
    check(() => assert.equal(run(store, { FAKE_TYPES: 'text/plain x-kde-passwordManagerHint' }, 'hunter2').stored, null));
    check(() => assert.equal(run(store, { FAKE_TYPES: 'text/plain x-kde-passwordManagerHint' }, 'hunter2').status, 0));
    // A type that merely contains the marker text is not the marker.
    check(() => assert.equal(run(store, { FAKE_TYPES: 'text/x-kde-passwordManagerHint-not' }, 'ok').stored, 'ok'));

    // Seed.
    const seed = plain(m.seedCommand());
    check(() => assert.equal(run(seed, { FAKE_TYPES: 'text/plain', FAKE_CLIPBOARD: 'current' }).stored, 'current'));
    check(() => assert.equal(run(seed, { FAKE_TYPES: 'x-kde-passwordManagerHint', FAKE_CLIPBOARD: 'secret' }).stored, null));
    check(() => assert.equal(run(seed, { FAKE_TYPES: '', FAKE_CLIPBOARD: '' }).status, 0));

    // Probe for a watcher the user already runs.
    const probe = plain(m.EXTERNAL_WATCHER_PROBE);
    const ours = 'wl-paste --type text --watch sh -c wl-paste --list-types | grep -qx x-kde-passwordManagerHint && exit 0; exec cliphist store';
    const theirs = 'wl-paste --type text --watch cliphist store';
    check(() => assert.equal(m.externalWatcherFound(run(probe, { FAKE_PS: 'bash\n' + theirs }).stdout), true));
    check(() => assert.equal(m.externalWatcherFound(run(probe, { FAKE_PS: 'bash\n' + ours }).stdout), false));
    check(() => assert.equal(m.externalWatcherFound(run(probe, { FAKE_PS: 'bash\nsleep 1' }).stdout), false));
    check(() => assert.equal(m.externalWatcherFound(run(probe, { FAKE_PS: '' }).stdout), false));
    check(() => assert.equal(run(probe, { FAKE_PS: theirs }).status, 0));
    check(() => assert.equal(m.externalWatcherFound(null), false));
    check(() => assert.equal(m.externalWatcherFound('external\n'), true));
    check(() => assert.equal(m.externalWatcherFound('notexternal'), false));
} finally {
    fs.rmSync(dir, { recursive: true, force: true });
}

console.log(`ClipboardRecording tests passed (${cases} cases).`);
