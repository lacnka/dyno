#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const load = require('./_load.cjs');

const m = load('components/data/MakoConfig.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.configPath('/home/u/.config'), '/home/u/.config/mako/config'));
check(() => assert.equal(m.configPath('/home/u/.config/'), '/home/u/.config/mako/config'));

check(() => assert.equal(m.hasMode('[mode=dynoshell]\ninvisible=1', 'dynoshell'), true));
check(() => assert.equal(m.hasMode('a=1\n  [mode=dynoshell]  \n', 'dynoshell'), true));
check(() => assert.equal(m.hasMode('# [mode=dynoshell]', 'dynoshell'), false));
check(() => assert.equal(m.hasMode('[mode=dynoshell-other]', 'dynoshell'), false));
check(() => assert.equal(m.hasMode('[mode=do-not-disturb]', 'dynoshell'), false));
check(() => assert.equal(m.hasMode(null, 'dynoshell'), false));

const full = '[mode=dynoshell]\ninvisible=1\n[mode=do-not-disturb]\ninvisible=1\n';
check(() => assert.deepEqual(plain(m.parseRead('exists\n' + full)), { state: 'ok', missing: '' }));
check(() => assert.equal(m.parseRead('exists\nfont=x\n').state, 'missing'));
check(() => assert.match(m.parseRead('exists\nfont=x\n').missing, /mode=dynoshell[\s\S]*mode=do-not-disturb/));
check(() => assert.doesNotMatch(m.parseRead('exists\n[mode=do-not-disturb]\n').missing, /do-not-disturb/));
check(() => assert.match(m.missingWords(m.parseRead('exists\nfont=x\n').missing), /dynoshell mode .* second banner/));
check(() => assert.match(m.missingWords(m.parseRead('exists\n[mode=dynoshell]\ninvisible=1\n').missing), /do-not-disturb mode .* hides nothing/));
check(() => assert.equal(m.parseRead('absent\n').state, 'nofile'));
check(() => assert.equal(m.parseRead('').state, 'nofile'));

// The shell snippets, run for real in a temporary directory with a fake makoctl.
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'mako-test-'));
try {
    const bin = path.join(dir, 'bin');
    fs.mkdirSync(bin);
    fs.writeFileSync(path.join(bin, 'makoctl'), `#!/bin/sh\necho "$@" >> "${dir}/makoctl.log"\n`, { mode: 0o755 });
    const env = { PATH: bin + ':/usr/bin:/bin' };
    const run = (command) => spawnSync(command[0], command.slice(1), { env, encoding: 'utf8' });

    const config = path.join(dir, 'cfg dir', 'mako', 'config');   // a space and a missing directory
    check(() => assert.equal(m.parseRead(run(m.readCommand(config)).stdout).state, 'nofile'));

    // No config yet: it is created, nothing to back up, Mako is reloaded.
    let result = run(m.installCommand(config, m.parseRead('absent\n').missing));
    check(() => assert.equal(result.status, 0));
    check(() => assert.equal(m.parseRead(run(m.readCommand(config)).stdout).state, 'ok'));
    check(() => assert.equal(fs.readFileSync(path.join(dir, 'makoctl.log'), 'utf8'), 'reload\n'));
    check(() => assert.deepEqual(fs.readdirSync(path.dirname(config)), ['config']));

    // Existing config: backed up, original text kept, only missing sections appended.
    fs.writeFileSync(config, 'font=monospace 10\n[mode=do-not-disturb]\ninvisible=0\n');
    const read = m.parseRead(run(m.readCommand(config)).stdout);
    check(() => assert.equal(read.state, 'missing'));
    result = run(m.installCommand(config, read.missing));
    check(() => assert.equal(result.status, 0));
    const after = fs.readFileSync(config, 'utf8');
    check(() => assert.match(after, /^font=monospace 10\n\[mode=do-not-disturb\]\ninvisible=0\n/));
    check(() => assert.equal((after.match(/mode=dynoshell/g) || []).length, 1));
    check(() => assert.equal((after.match(/mode=do-not-disturb/g) || []).length, 1));   // user's section untouched
    const backups = fs.readdirSync(path.dirname(config)).filter((f) => f.startsWith('config.dynoshell-bak.'));
    check(() => assert.equal(backups.length, 1));
    check(() => assert.equal(fs.readFileSync(path.join(path.dirname(config), backups[0]), 'utf8'),
        'font=monospace 10\n[mode=do-not-disturb]\ninvisible=0\n'));

    // A symlinked config stays a symlink and the target is updated.
    const target = path.join(dir, 'dotfiles-config');
    fs.writeFileSync(target, 'a=1\n');
    const link = path.join(dir, 'link-config');
    fs.symlinkSync(target, link);
    check(() => assert.equal(run(m.installCommand(link, m.missingText(''))).status, 0));
    check(() => assert.equal(fs.lstatSync(link).isSymbolicLink(), true));
    check(() => assert.match(fs.readFileSync(target, 'utf8'), /mode=dynoshell/));

    // A path with shell metacharacters is only a path.
    const odd = path.join(dir, "odd $(touch pwned) 'q'", 'config');
    check(() => assert.equal(run(m.installCommand(odd, m.missingText(''))).status, 0));
    check(() => assert.equal(fs.existsSync(path.join(dir, 'pwned')), false));
    check(() => assert.equal(fs.existsSync(odd), true));
} finally {
    fs.rmSync(dir, { recursive: true, force: true });
}

console.log(`MakoConfig tests passed (${cases} cases).`);
