#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/IpcRoutes.js');
const names = JSON.parse(JSON.stringify(m.names()));

assert.deepEqual(names.sort(), ['calendar', 'control-centre', 'dashboard', 'input', 'notifications', 'power', 'spotlight', 'weather']);
assert.equal(m.resolvePopup('Spotlight'), 'spotlight');
assert.equal(m.resolvePopup('  POWER '), 'power-management');
assert.equal(m.resolvePopup('calendar'), 'calendar-clock');
assert.equal(m.resolvePopup('input'), 'input-keyboard');
for (const bad of ['', 'nope', 'settings', 'constructor', '__proto__', 'toString', undefined, null])
    assert.equal(m.resolvePopup(bad), '', `resolvePopup(${bad})`);

// Every target id must be a popup the Island has, and the other way round.
const island = fs.readFileSync(path.join(__dirname, '../../components/Island.qml'), 'utf8');
const ids = [...island.matchAll(/^\s+moduleId: "([^"]+)"$/gm)].map((match) => match[1]);
assert.deepEqual(ids.sort(), names.map((name) => m.resolvePopup(name)).sort());
for (const id of ids)
    assert.equal(m.isPopup(id), true, id);
for (const bad of ['settings', 'system-info', 'calendar', '', undefined])
    assert.equal(m.isPopup(bad), false, `isPopup(${bad})`);

console.log(`IpcRoutes tests passed (${names.length} popups).`);
