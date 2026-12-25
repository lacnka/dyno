#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');

const sourcePath = path.join(__dirname, '../../components/theme/ColorMath.js');
let source = fs.readFileSync(sourcePath, 'utf8');
source = source.replace(/^\.pragma\s+library\s*$/m, '');

const context = {};
vm.createContext(context);
vm.runInContext(source, context, { filename: sourcePath });

assert.equal(context.blend('#000000', '#FFFFFF', 0), '#000000');
assert.equal(context.blend('#000000', '#FFFFFF', 1), '#FFFFFF');
assert.equal(context.blend('#000000', '#FFFFFF', 0.5), '#808080');
assert.equal(context.blend('#FF0000', '#0000FF', 0.5), '#800080');
assert.equal(context.blend('invalid', '#FFFFFF', 0.5), '#FFFFFF');
assert.equal(context.blend('#FFFFFF', 'invalid', 0.5), '#FFFFFF');

console.log('ColorMath tests passed (6 cases).');
