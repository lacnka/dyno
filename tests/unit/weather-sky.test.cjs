#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const sky = load('components/theme/WeatherSky.js');
const ok = load('components/theme/Oklch.js');

let cases = 0;
const check = (fn) => { fn(); cases++; };

// Every WMO code lands on one kind (the same groups as the condition text).
const groups = { clear: [0], partly: [1, 2], cloudy: [3], fog: [45, 48],
                 rain: [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82],
                 snow: [71, 73, 75, 77, 85, 86], storm: [95, 96, 99] };
for (const [k, codes] of Object.entries(groups))
    for (const c of codes) check(() => assert.equal(sky.kind(c), k, `code ${c}`));
for (const odd of [undefined, 'x', 42, null === 0])
    check(() => assert.equal(sky.kind(odd), odd === false ? 'clear' : 'partly'));

// A clear night is the moon and stars, with or without a few clouds.
check(() => assert.equal(sky.scene(0, true), 'clear'));
check(() => assert.equal(sky.scene(0, false), 'night'));
check(() => assert.equal(sky.scene(2, false), 'night'));
check(() => assert.equal(sky.scene(63, false), 'rain'));
check(() => assert.equal(sky.scene(0, undefined), 'clear'));

// `under` with a "#AARRGGBB" colour at `share` of its strength on top, as the screen mixes them.
const overlay = (colour, share, under) => {
    const alpha = parseInt(colour.slice(1, 3), 16) / 255 * share;
    const top = ok.parse('#' + colour.slice(3)), below = ok.parse(under);
    return ok.toHex(top.map((v, i) => v * alpha + below[i] * (1 - alpha)));
};

const hex = /^#[0-9A-F]{6}$/i, alphaHex = /^#[0-9A-F]{8}$/i;
for (const [k, codes] of Object.entries(groups)) {
    for (const day of [true, false]) {
        for (const dark of [true, false]) {
            const s = sky.look(codes[0], day, dark);
            const name = `${k} ${day ? 'day' : 'night'} ${dark ? 'dark' : 'light'}`;
            check(() => {
                assert.equal(s.scene, sky.scene(codes[0], day));
                assert.equal(s.index, sky.SCENES.indexOf(s.scene));
                assert.ok(s.index >= 0, name);
                for (const c of [s.top, s.middle, s.bottom, s.surface, s.text, s.secondaryText, s.ink]) assert.match(c, hex, name);
                assert.match(s.veil, alphaHex);
                assert.match(s.rail, alphaHex);
                assert.ok(s.light > 0 && s.light <= 1, name);
                // Light comes from the horizon.
                assert.ok(ok.toOklch(s.top).l < ok.toOklch(s.bottom).l, `${name} top darker`);
            });
            check(() => {
                // The small line under the condition ends before 0.48 of the width, where the shade
                // still has 83% of its strength, and the sky is between its top and three quarters down.
                const soft = s.soft.length === 9 ? overlay(s.soft, 1, s.middle) : s.soft;
                for (const c of [s.top, s.middle, ok.mix(s.top, s.bottom, 0.75)]) {
                    const back = overlay(s.veil, 0.83, c);
                    assert.ok(ok.contrast(s.ink, back) >= 4.5, `${name} ink ${ok.contrast(s.ink, back).toFixed(2)}`);
                    assert.ok(ok.contrast(soft, back) >= 4.5, `${name} soft ${ok.contrast(soft, back).toFixed(2)}`);
                }
            });
            check(() => {
                // Everything below the sky.
                assert.ok(ok.contrast(s.text, s.surface) >= 7, `${name} text`);
                assert.ok(ok.contrast(s.secondaryText, s.surface) >= 4.5, `${name} secondary text`);
                assert.equal(ok.toOklch(s.surface).l > 0.9, !dark, `${name} surface follows the appearance`);
            });
        }
    }
}
// A storm at night and a storm by day look alike; clouds, fog and snow get darker.
for (const code of [3, 45, 73])
    check(() => assert.ok(ok.toOklch(sky.look(code, false, true).bottom).l < ok.toOklch(sky.look(code, true, true).bottom).l - 0.2));
check(() => assert.equal(sky.look(95, false, true).bottom, sky.look(95, true, true).bottom));

// The icon on each piece of the ribbon stands out from it (3:1 for graphics).
for (const scene of sky.SCENES)
    check(() => {
        const p = sky.piece(scene);
        for (const c of [p.top, p.bottom]) assert.ok(ok.contrast(p.ink, c) >= 3, `${scene} ${ok.contrast(p.ink, c).toFixed(2)}`);
    });

// Colours by absolute temperature: blue when it freezes, orange when hot, the same past the ends.
check(() => {
    const hue = (t) => ok.toOklch(sky.heat(t)).h;
    assert.ok(hue(-10) > 240 && hue(34) < 60);
    assert.ok(hue(0) > hue(12) && hue(12) > hue(24) && hue(24) > hue(34));
    assert.equal(sky.heat(-30), sky.heat(-10));
    assert.equal(sky.heat(50), sky.heat(34));
    for (const odd of [NaN, undefined, 'x', Infinity]) assert.match(sky.heat(odd), hex);
});

// The storm lights up twice and is dark at both ends.
check(() => {
    assert.equal(sky.flash(0), 0);
    assert.equal(sky.flash(1), 0);
    assert.equal(sky.flash(0.2), 0);
    assert.ok(sky.flash(0.315) > 0.8 && sky.flash(0.34) < 0.2 && sky.flash(0.36) > 0.5);
    for (const odd of [-1, 2, NaN, undefined]) assert.equal(sky.flash(odd), 0);
});

console.log(`WeatherSky tests passed (${cases} cases).`);
