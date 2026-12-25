#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/ToggleRequirements.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const everything = () => true;
const nothing = () => false;
const only = (...names) => (name) => names.includes(name);

check(() => assert.deepEqual(plain(m.missingTools('dnd', everything)), []));
check(() => assert.deepEqual(plain(m.missingTools('dnd', nothing)), []));            // DynoShell does it itself
check(() => assert.deepEqual(plain(m.missingTools('screenshot', only('grim'))), ['wl-copy']));
check(() => assert.deepEqual(plain(m.missingTools('screenshot', nothing)), ['grim', 'wl-copy']));
check(() => assert.deepEqual(plain(m.missingTools('darkmode', nothing)), []));       // needs nothing
check(() => assert.deepEqual(plain(m.missingTools('unknown', nothing)), []));
check(() => assert.deepEqual(plain(m.missingTools('constructor', nothing)), []));    // inherited names are not toggles
check(() => assert.deepEqual(plain(m.missingTools('__proto__', nothing)), []));
check(() => assert.equal(m.note('recording', nothing), 'Needs wf-recorder (not installed)'));
check(() => assert.equal(m.note('screenshot', nothing), 'Needs grim and wl-copy (not installed)'));
check(() => assert.equal(m.note('recording', everything), ''));

// Every program named here must be one CapabilityManager detects, and every
// toggle in IslandSettings must have an entry.
const capability = fs.readFileSync(path.join(__dirname, '../../components/services/CapabilityManager.qml'), 'utf8');
const known = new Set([...capability.matchAll(/name:\s*"([^"]+)"/g)].map((x) => x[1]));
const settings = fs.readFileSync(path.join(__dirname, '../../IslandSettings.qml'), 'utf8');
const toggleIds = [...settings.matchAll(/controlCentreQuickToggleItems:\s*\[([\s\S]*?)\n    \]/g)][0][1]
    .match(/id:\s*"([^"]+)"/g).map((x) => x.replace(/id:\s*"|"/g, ''));
for (const id of toggleIds) {
    check(() => assert.ok(Object.hasOwn(load('components/data/ToggleRequirements.js').REQUIRED, id), `toggle ${id} has no entry`));
    for (const name of m.missingTools(id, nothing))
        check(() => assert.ok(known.has(name), `${name} (toggle ${id}) is not in CapabilityManager`));
}

console.log(`ToggleRequirements tests passed (${cases} cases).`);
