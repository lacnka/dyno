#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/InstalledApps.js');
const s = load('components/data/SystemShortcuts.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };
const names = (list) => JSON.parse(JSON.stringify(list.map((a) => a.name)));

const entries = [
    { id: 'firefox', name: 'Firefox', icon: 'firefox', command: ['firefox', '--new-window'] },
    { id: 'htop', name: 'htop', command: ['htop'], runInTerminal: true },
    { id: 'bonfire', name: 'Bonfire', command: ['/opt/bon fire/run'] },
    { id: 'hidden', name: 'Hidden', command: ['x'], noDisplay: true },
    { id: 'empty', name: 'Empty', command: [] },
    { id: 'again', name: 'Firefox', command: ['firefox', '--new-window'] },
    null,
];
check(() => assert.deepEqual(names(m.list(entries, '')), ['Bonfire', 'Firefox', 'htop']));
check(() => assert.deepEqual(names(m.list(entries, 'fire')), ['Firefox', 'Bonfire']));
check(() => assert.deepEqual(names(m.list(entries, ' HTOP ')), ['htop']));
check(() => assert.deepEqual(names(m.list(entries, 'nothing')), []));
check(() => assert.equal(m.list(entries, 'htop')[0].terminal, true));
check(() => assert.equal(m.list(entries, 'bon')[0].command, "'/opt/bon fire/run'"));

// the program in a command line
check(() => assert.equal(s.programOf('/usr/bin/nm-applet --indicator'), 'nm-applet'));
check(() => assert.equal(s.programOf('GDK_BACKEND=x11 "/opt/tool" -x'), 'tool'));
check(() => assert.equal(s.programOf('uwsm app -- waybar;'), 'waybar'));
check(() => assert.equal(s.programOf('sleep 1 && waybar'), 'sleep'));
check(() => assert.equal(s.programOf('-- '), '-- '));
check(() => assert.equal(s.programOf(''), ''));

console.log(`installed-apps: ${cases} cases passed`);
