#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const nodePath = require('node:path');
const { execFileSync } = require('node:child_process');
const load = require('./_load.cjs');

const m = load('components/data/Recording.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const path = '/home/me/Videos/ScreenRecordings/recording-20261223-101500.mkv';

check(() => assert.equal(m.savedPath(path + '\n'), path));
check(() => assert.equal(m.savedPath('noise\n  ' + path + '  \nmore\n'), path));
check(() => assert.equal(m.savedPath(''), ''));
check(() => assert.equal(m.savedPath(null), ''));
check(() => assert.equal(m.savedPath('/tmp/old.mp4\n'), ''));

check(() => assert.equal(m.fileName(path), 'recording-20261223-101500.mkv'));
check(() => assert.equal(m.fileName(''), ''));

check(() => {
    const cmd = plain(m.noticeCommand(path, false));
    assert.equal(cmd[0], 'notify-send');
    assert.equal(cmd[4], 'Recording saved');
    assert.equal(cmd[5], 'Saved as recording-20261223-101500.mkv.');
});
check(() => {
    const cmd = plain(m.noticeCommand(path, true));
    assert.equal(cmd[4], 'Recording stopped');
    assert.match(cmd[5], /was stopped\. Saved as recording-20261223-101500\.mkv/);
});
check(() => assert.match(plain(m.noticeCommand('', false))[5], /the recordings folder/));
check(() => {
    const cmd = plain(m.noticeCommand(path, true, true));
    assert.equal(cmd[4], 'Recording saved');
    assert.equal(cmd[5], 'Saved as recording-20261223-101500.mkv.');
});
check(() => assert.equal(plain(m.noticeCommand(path, false, true))[4], 'Recording saved'));

// The real commands in bash, with stand-ins for grim, wl-copy and wf-recorder: which folder the file goes to.
{
    const home = fs.mkdtempSync(nodePath.join(os.tmpdir(), 'recording test '));
    const bin = nodePath.join(home, 'bin');
    fs.mkdirSync(bin);
    const put = (name, text) => fs.writeFileSync(nodePath.join(bin, name), '#!/bin/sh\n' + text + '\n', { mode: 0o755 });
    put('grim', 'echo picture > "$1"; echo "$1" > "$HOME/said"');
    put('wl-copy', 'cat > "$HOME/copied"');
    put('wf-recorder', 'printf "%s|" "$@" > "$HOME/said"');
    const run = (command, env) => execFileSync(command[0], command.slice(1),
        { encoding: 'utf8', env: { HOME: home, PATH: bin + ':' + process.env.PATH, ...env } });
    const said = () => fs.readFileSync(nodePath.join(home, 'said'), 'utf8').trim();
    const shot = (env) => { run(plain(m.SCREENSHOT_COMMAND), env); return nodePath.dirname(said()); };

    check(() => assert.equal(shot({}), home + '/Pictures/Screenshots'));
    check(() => assert.equal(fs.readFileSync(nodePath.join(home, 'copied'), 'utf8'), 'picture\n'));
    check(() => assert.equal(shot({ XDG_PICTURES_DIR: home + '/Other pictures/' }), home + '/Other pictures//Screenshots'));

    // A system in another language keeps the names in this file.
    const names = nodePath.join(home, '.config', 'user-dirs.dirs');
    fs.mkdirSync(nodePath.dirname(names));
    fs.writeFileSync(names, '# comment\nXDG_PICTURES_DIR="$HOME/Gambar"\nXDG_VIDEOS_DIR="$HOME/"\n');
    check(() => assert.equal(shot({}), home + '/Gambar/Screenshots'));

    // Turned off there: the home folder itself is not filled with files.
    const printed = run(plain(m.recordCommand('')), {});
    check(() => assert.equal(nodePath.dirname(m.savedPath(printed)), home + '/Videos/ScreenRecordings'));
    check(() => assert.equal(said(), `-f|${m.savedPath(printed)}|`));
    run(plain(m.recordCommand('alsa_input.mic one')), {});
    check(() => assert.ok(said().endsWith('.mkv|--audio=alsa_input.mic one|'), said()));

    // A broken file is no reason to lose the picture.
    fs.writeFileSync(names, 'XDG_PICTURES_DIR="$HOME/Gam\n(((\n');
    check(() => assert.equal(shot({}), home + '/Pictures/Screenshots'));
    fs.rmSync(home, { recursive: true });
}

console.log(`ok   recording: ${cases} cases`);
