#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');

const sourcePath = path.join(__dirname, '../../components/data/Calculator.js');
let source = fs.readFileSync(sourcePath, 'utf8');
source = source.replace(/^\.pragma\s+library\s*$/m, '');

const context = {};
vm.createContext(context);
vm.runInContext(source, context, { filename: sourcePath });

const cases = [
    ['20*5', 100],
    ['(100+50)/3', 50],
    ['2^10', 1024],
    ['10%3', 1],
    ['-5+20', 15],
    ['2*-3', -6],
    ['2^(3+2)', 32],
    ['3.5*2', 7],
    ['1+2*3', 7],
    ['(1+2)*3', 9],
    ['2^3^2', 512],
];

for (const [input, expected] of cases) {
    const result = context.evaluate(input);
    assert.equal(result.valid, true, `${input} should be valid: ${result.error}`);
    assert.equal(result.value, expected, `${input} should equal ${expected}`);
}

for (const input of ['', 'abc', '2+abc', '2/0', '1/(2-2)', '1+']) {
    const result = context.evaluate(input);
    assert.equal(result.valid, false, `${JSON.stringify(input)} should be rejected`);
}

assert.equal(context.evaluate('2/0').error, 'Division by zero');
console.log(`Calculator tests passed (${cases.length} valid, 6 invalid).`);
