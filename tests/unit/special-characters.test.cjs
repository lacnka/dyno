#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/SpecialCharacters.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
const eq = (a, b) => assert.deepEqual(plain(a), plain(b));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const groups = m.groups();
check(() => eq(groups.map((g) => g.id), ['accents', 'currency', 'punctuation', 'maths', 'arrows', 'greek', 'symbols']));
// Every item has a character and a name; no character twice in a group.
check(() => {
    for (const g of groups) {
        assert.ok(g.items.length >= 15, g.id);
        const seen = new Set();
        for (const item of g.items) {
            assert.ok(item.text.length >= 1 && item.text.length <= 2, JSON.stringify(item));
            assert.match(item.name, /^[a-z][a-z ]*$/i, JSON.stringify(item));
            assert.ok(!seen.has(item.text), g.id + ' ' + item.text);
            seen.add(item.text);
        }
    }
});
check(() => assert.equal(m.groups(), groups));
check(() => assert.equal(m.group('currency').items[0].text, '€'));
check(() => assert.equal(m.group('nope'), null));

// Search by name words (word starts) or by the character itself.
check(() => eq(m.search('euro').map((i) => i.text), ['€']));
check(() => eq(m.search('e acute').map((i) => i.text), ['é']));
check(() => eq(m.search('€').map((i) => i.text), ['€']));
check(() => assert.ok(m.search('arrow').length >= 10));
// Words match by their start, so typing is incremental.
check(() => eq(m.search('pi').map((i) => i.text), ['¶', 'π', 'Π']));
check(() => eq(m.search('capital pi').map((i) => i.text), ['Π']));
check(() => eq(m.search(''), []));
check(() => eq(m.search('   '), []));
check(() => assert.equal(m.search('a', 5).length, 5));
check(() => eq(m.search('zzzz'), []));

// Compose examples.
check(() => assert.ok(m.COMPOSE_EXAMPLES.length >= 12));
check(() => assert.ok(m.COMPOSE_EXAMPLES.every((e) => e.keys.length >= 2 && e.result.length === 1)));

console.log(`ok   special-characters: ${cases} cases`);
