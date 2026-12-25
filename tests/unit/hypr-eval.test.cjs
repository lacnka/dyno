#!/usr/bin/env node
'use strict';

// Hyprland 0.55 and 0.56 stand still for five seconds after a request of
// exactly 1023 bytes, or a multiple of it (seen in 0.55.4 and 0.56.2).

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const h = load('components/data/HyprEval.js');
const k = load('components/data/Keybindings.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };

for (const text of ['', 'abc', 'é', '€', '😀', 'a é € 😀'])
    check(() => assert.equal(h.byteLength(text), Buffer.byteLength(text)));

for (const blocks of [1, 2, 9])
    for (const letter of ['x', 'é'])
        for (let more = -2; more <= 2; more++) {
            const room = blocks * 1023 + more - '/eval '.length;
            const lua = letter.repeat(Math.floor(room / Buffer.byteLength(letter))).padEnd(room - (letter === 'é' ? Math.floor(room / 2) : 0), 'x');
            const command = h.command(lua);

            check(() => assert.equal(Buffer.byteLength(lua), room));
            check(() => assert.deepEqual([command.length, command[0], command[1]], [3, 'hyprctl', 'eval']));
            check(() => assert.equal(command[2], more === 0 ? lua + ' ' : lua));
            check(() => assert.notEqual(Buffer.byteLength('/eval ' + command[2]) % 1023, 0));
        }

check(() => assert.equal(k.evalCommand('x'.repeat(1017))[2].length, 1018, 'shortcuts too'));

// A text that Hyprland has loaded from DynoShell's own config is not said again.
check(() => assert.equal(h.mark(''), '811c9dc5'));
check(() => assert.equal(h.mark('foobar'), 'bf9cf968'));          // the published FNV-1a value
check(() => assert.notEqual(h.mark('gaps_in = 5'), h.mark('gaps_in = 6')));
check(() => assert.equal(h.markLine('A', 'foobar'), 'A = "bf9cf968"'));
check(() => assert.equal(h.unlessLoaded('A', 'bf9cf968', 'x()\ny()'), 'if not (DYNOSHELL_CONFIG and A == "bf9cf968") then\nx()\ny()\nend'));
check(() => assert.equal(h.unlessLoaded('A', 'bf9cf968', ''), ''));
check(() => {
    const text = k.confText({ dnd: 'SUPER+N' }, ['qs']);
    const [, found] = /\nDYNOSHELL_KEYS = "(\w{8})"\n/.exec(text);
    assert.equal(k.checked([k.evalCommand('one()')], text)[0][2], `if not (DYNOSHELL_CONFIG and DYNOSHELL_KEYS == "${found}") then\none()\nend`);
});
check(() => {
    const i = load('components/data/InputSettings.js');
    const text = i.fileText({ repeatRate: 30 }, '');
    assert.match(i.unlessLoaded(text, 'one()'), /^if not \(DYNOSHELL_CONFIG and DYNOSHELL_OPTIONS == "\w{8}"\) then\none\(\)\nend$/);
    assert.notEqual(i.fileText({ repeatRate: 31 }, '').slice(-10), text.slice(-10));
});

console.log(`ok   hypr-eval: ${cases} cases`);
