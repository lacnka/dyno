#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/ColourFilters.js');
const root = path.join(__dirname, '../..');
let cases = 0;
const check = (fn) => { fn(); cases++; };
const near = (a, b, msg) => assert.ok(Math.abs(a - b) < 1e-3, `${msg}: ${a} vs ${b}`);

// The names match the shell option and every filter has a shader.
const InputSettings = load('components/data/InputSettings.js');
const option = InputSettings.SHELL_OPTIONS.find((o) => o.key === 'colourFilter');
check(() => assert.deepEqual(JSON.parse(JSON.stringify(m.NAMES)), JSON.parse(JSON.stringify(option.oneOf))));
for (const name of m.NAMES.filter((n) => n !== 'off'))
    check(() => assert.ok(fs.existsSync(path.join(root, 'assets/shaders', name + '.frag')), `${name}.frag exists`));

// The numbers agree with the shaders. GLSL mat3(...) lists columns; the
// SIMULATE matrices are written row by row and transposed in the shader.
const numbers = (text) => text.split(',').map((x) => Number(x.trim()));
const glsl = (src, name) => numbers(new RegExp(`const mat3 ${name} = mat3\\(([^)]*)\\)`).exec(src)[1]);
const columns = (flat) => [0, 1, 2].map((r) => [flat[r], flat[3 + r], flat[6 + r]]);
const rows = (flat) => [flat.slice(0, 3), flat.slice(3, 6), flat.slice(6, 9)];
for (const name of ['protan', 'deutan', 'tritan']) {
    const src = fs.readFileSync(path.join(root, 'assets/shaders', name + '.frag'), 'utf8');
    check(() => assert.deepEqual(columns(glsl(src, 'RGB_TO_LMS')), JSON.parse(JSON.stringify(m.RGB_TO_LMS))));
    check(() => assert.deepEqual(columns(glsl(src, 'LMS_TO_RGB')), JSON.parse(JSON.stringify(m.LMS_TO_RGB))));
    check(() => assert.deepEqual(rows(glsl(src, 'SIMULATE')), JSON.parse(JSON.stringify(m.SIMULATE[name]))));
    check(() => assert.ok(src.includes('lost.r * 0.7 + lost.g, lost.r * 0.7 + lost.b'), `${name}: same correction`));
}

// Behaviour.
check(() => assert.equal(m.hex('off', '#ff8000'), '#ff8000'));
check(() => assert.equal(m.hex('nonsense', '#ff8000'), '#ff8000'));
check(() => assert.equal(m.hex('invert', '#ff8000'), '#007fff'));
check(() => assert.equal(m.hex('greyscale', '#ffffff'), '#ffffff'));
check(() => assert.equal(m.hex('greyscale', '#000000'), '#000000'));
check(() => assert.equal(m.hex('greyscale', '#00ff00'), '#b6b6b6'));
check(() => assert.equal(m.hex('protan', 'red'), 'red', 'not #rrggbb: unchanged'));
check(() => assert.equal(m.hex('protan', undefined), undefined));
for (const name of m.NAMES) {
    // Every result is a valid colour, even for out-of-range input.
    const out = m.apply(name, [2, -1, NaN]);
    check(() => assert.ok(out.every((v) => v >= 0 && v <= 1), `${name}: clamped`));
    check(() => assert.match(m.hex(name, '#3a7bd5'), /^#[0-9a-f]{6}$/));
}
// Red and green, the pair protanopes confuse, move apart in the blue channel.
const r = m.apply('protan', [0.8, 0.2, 0.2]);
const g = m.apply('protan', [0.2, 0.6, 0.2]);
check(() => assert.ok(Math.abs(r[2] - g[2]) > 0.2, 'red and green differ in blue after correction'));
// A colour the eye already sees fully is left as it is.
const grey = m.apply('deutan', [0.5, 0.5, 0.5]);
check(() => near(grey[0], 0.5, 'grey r'));
check(() => near(grey[1], 0.5, 'grey g'));
check(() => near(grey[2], 0.5, 'grey b'));
// Simulation of a red for a protanope is darker than for a full eye.
const seen = m.simulate('protan', [1, 0, 0]);
check(() => assert.ok(seen[0] < 0.5, 'protanopes see red dark'));

console.log(`colour-filters: ${cases} cases passed`);
