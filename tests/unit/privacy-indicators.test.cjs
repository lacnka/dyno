#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/PrivacyIndicators.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.isRecorderEvent("Event 'new' on source-output #91"), true));
check(() => assert.equal(m.isRecorderEvent("Event 'remove' on source-output #91\n"), true));
check(() => assert.equal(m.isRecorderEvent("Event 'change' on source #52"), true));
check(() => assert.equal(m.isRecorderEvent("Event 'new' on server"), true));
check(() => assert.equal(m.isRecorderEvent("Event 'change' on sink #52"), false));
check(() => assert.equal(m.isRecorderEvent("Event 'new' on sink-input #12"), false));
check(() => assert.equal(m.isRecorderEvent("Event 'change' on client #3"), false));
check(() => assert.equal(m.isRecorderEvent(''), false));
check(() => assert.equal(m.isRecorderEvent(undefined), false));

const sources = [
    '52\talsa_output.pci-0000_00_1f.3.analog-stereo.monitor\tPipeWire\ts32le 2ch 48000Hz\tSUSPENDED',
    '53\talsa_input.pci-0000_00_1f.3.analog-stereo\tPipeWire\ts32le 2ch 48000Hz\tRUNNING',
    '',
].join('\n');

check(() => assert.deepEqual(Object.keys(m.monitorSources(sources)), ['52']));
check(() => assert.deepEqual(Object.keys(m.monitorSources(undefined)), []));

// Nothing records.
check(() => assert.equal(m.microphoneInUse(sources, ''), false));
// An app records from the microphone.
check(() => assert.equal(m.microphoneInUse(sources, '91\t53\t72\tPipeWire\tfloat32le 1ch 48000Hz\n'), true));
// A visualiser reads the speakers' monitor: no microphone.
check(() => assert.equal(m.microphoneInUse(sources, '92\t52\t73\tPipeWire\tfloat32le 2ch 48000Hz\n'), false));
// Both at once.
check(() => assert.equal(m.microphoneInUse(sources, '92\t52\t73\tPipeWire\tf\n91\t53\t72\tPipeWire\tf\n'), true));
// An unknown source (read before the list of sources) counts as a microphone: never hide a recording.
check(() => assert.equal(m.microphoneInUse(sources, '91\t99\t72\tPipeWire\tf'), true));
check(() => assert.equal(m.microphoneInUse('', '91\t53\t72\tPipeWire\tf'), true));
// A broken line is ignored.
check(() => assert.equal(m.microphoneInUse(sources, 'garbage\n'), false));
check(() => assert.equal(m.microphoneInUse(undefined, undefined), false));

check(() => assert.deepEqual(Array.from(m.RECORDERS_COMMAND), ['pactl', 'list', 'short', 'source-outputs']));

console.log(`ok   privacy-indicators: ${cases} cases`);
