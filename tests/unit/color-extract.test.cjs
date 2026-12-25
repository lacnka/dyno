#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/ColorExtract.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };

function image(width, height, pixel) {   // pixel(x, y) -> [r, g, b, a]
    const data = new Uint8ClampedArray(width * height * 4);
    for (let y = 0; y < height; ++y)
        for (let x = 0; x < width; ++x)
            data.set(pixel(x, y), (y * width + x) * 4);
    return data;
}
const solid = (rgba) => image(16, 16, () => rgba);
const near = (a, b, tolerance = 6) =>
    Math.abs(a.r - b[0]) <= tolerance && Math.abs(a.g - b[1]) <= tolerance && Math.abs(a.b - b[2]) <= tolerance;

// Dominant colour.
check(() => assert.ok(near(m.dominant(solid([230, 90, 20, 255])), [230, 90, 20])));
check(() => assert.ok(near(m.dominant(solid([20, 90, 230, 255])), [20, 90, 230])));
// The larger area wins (75 % blue, 25 % red).
check(() => assert.ok(near(m.dominant(image(16, 16, (x) => x < 12 ? [20, 60, 220, 255] : [220, 30, 30, 255])), [20, 60, 220])));
// Grey, black, white, transparent, empty -> nothing usable.
check(() => assert.equal(m.dominant(solid([128, 128, 128, 255])), null));
check(() => assert.equal(m.dominant(solid([0, 0, 0, 255])), null));
check(() => assert.equal(m.dominant(solid([255, 255, 255, 255])), null));
check(() => assert.equal(m.dominant(solid([230, 90, 20, 0])), null));
check(() => assert.equal(m.dominant([]), null));
check(() => assert.equal(m.dominant(null), null));
// A mostly grey cover with a small vivid logo still yields the logo colour,
// but a single stray pixel does not.
check(() => assert.ok(near(m.dominant(image(20, 20, (x, y) => (x < 6 && y < 6) ? [200, 40, 160, 255] : [120, 120, 120, 255])), [200, 40, 160])));
check(() => assert.equal(m.dominant(image(20, 20, (x, y) => (x === 0 && y === 0) ? [200, 40, 160, 255] : [120, 120, 120, 255])), null));
// Dark vivid pixels are ignored in favour of brighter ones.
check(() => assert.ok(near(m.dominant(image(16, 16, (x) => x < 12 ? [20, 0, 0, 255] : [30, 200, 90, 255])), [30, 200, 90])));
// Neighbouring hues are not split (orange and slightly redder orange).
check(() => assert.ok(m.dominant(image(16, 16, (x) => x % 2 ? [235, 110, 10, 255] : [240, 70, 10, 255])).r > 200));

// Contrast helpers.
check(() => assert.ok(Math.abs(m.contrast({ r: 0, g: 0, b: 0 }, { r: 255, g: 255, b: 255 }) - 21) < 0.01));
check(() => assert.equal(m.rgbToHex({ r: 255, g: 0, b: 128 }), '#ff0080'));
check(() => assert.deepEqual(JSON.parse(JSON.stringify(m.hexToRgb('#102030'))), { r: 16, g: 32, b: 48 }));
check(() => assert.equal(m.hexToRgb('nope'), null));

// readableOn reaches the minimum contrast for every hue, on dark and light surfaces.
for (const surface of ['#101114', '#1C1C20', '#F4F5F7', '#FFFFFF']) {
    for (let hue = 0; hue < 360; hue += 15) {
        const c = hsv(hue, 0.9, 0.9);
        const hex = m.readableOn(c, surface, 4.5);
        check(() => assert.ok(m.contrast(m.hexToRgb(hex), m.hexToRgb(surface)) >= 4.5,
            `hue ${hue} on ${surface}: ${hex}`));
    }
}
function hsv(h, s, v) {
    const f = (n) => { const k = (n + h / 60) % 6; return v - v * s * Math.max(0, Math.min(k, 4 - k, 1)); };
    return { r: Math.round(f(5) * 255), g: Math.round(f(3) * 255), b: Math.round(f(1) * 255) };
}
// A colour that is already readable keeps (almost) its hue.
check(() => assert.ok(near(m.hexToRgb(m.readableOn({ r: 120, g: 230, b: 150 }, '#101114', 4.5)), [120, 230, 150], 30)));
// Bad input.
check(() => assert.equal(m.readableOn(null, '#101114', 4.5), null));
check(() => assert.equal(m.readableOn({ r: 1, g: 2, b: 3 }, 'bad', 4.5), null));

// accentFor.
check(() => assert.match(m.accentFor(solid([230, 90, 20, 255]), '#101114', 4.5), /^#[0-9a-f]{6}$/));
check(() => assert.equal(m.accentFor(solid([128, 128, 128, 255]), '#101114', 4.5), ''));

console.log(`ColorExtract tests passed (${cases} cases).`);
