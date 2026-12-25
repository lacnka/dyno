#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const load = require('./_load.cjs');

const m = load('components/data/Quote.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.shell('island'), 'island'));
check(() => assert.equal(m.shell('/home/u/.config/x'), '/home/u/.config/x'));
check(() => assert.equal(m.shell('/home/u/my shell'), "'/home/u/my shell'"));
check(() => assert.equal(m.shell("it's"), "'it'\\''s'"));
check(() => assert.equal(m.shell('a;rm -rf ~'), "'a;rm -rf ~'"));
check(() => assert.equal(m.shell('$(x)'), "'$(x)'"));
check(() => assert.equal(m.lua('plain'), '"plain"'));
check(() => assert.equal(m.lua('a"b'), '"a\\"b"'));
check(() => assert.equal(m.lua('a\\b'), '"a\\\\b"'));
check(() => assert.equal(m.lua('l1\nl2\r'), '"l1\\nl2\\r"'));
check(() => assert.equal(m.lua('x\u0001y'), '"x\\001y"'));
check(() => assert.equal(m.lua('q]]--[['), '"q]]--[["'));
check(() => assert.equal(m.lua('a"b\\c\nd'), '"a\\"b\\\\c\\nd"'));
check(() => assert.equal(m.lua(12), '"12"'));
check(() => assert.equal(m.shell(''), "''"));

// A real shell gives every word back as it was.
for (const text of ['', 'plain', 'two words', "it's", '$HOME `id` $(id)', 'a\\b"c', 'line\nbreak', '-x', '*', '~', 'é ü 日本', 'a;b&c|d'])
    check(() => assert.equal(execFileSync('sh', ['-c', 'printf %s ' + m.shell(text).replace(/^-/, './-')], { encoding: 'utf8' }).replace(/^\.\/-/, '-'), text, JSON.stringify(text)));

console.log(`Quote tests passed (${cases} cases).`);
