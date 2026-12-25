#!/usr/bin/env node
'use strict';

// OKLCH colour maths: known values from Ottosson's reference, round trips,
// gamut mapping, contrast and the families the pictures paint with.
const assert = require('node:assert/strict');
const load = require('./_load.cjs');
const k = load('components/theme/Oklch.js');

let checks = 0;
const near = (a, b, tol, msg) => { checks++; assert.ok(Math.abs(a - b) <= tol, `${msg}: ${a} vs ${b}`); };
const ok = (v, msg) => { checks++; assert.ok(v, msg); };
const eq = (a, b, msg) => { checks++; assert.equal(a, b, msg); };

// Reference values (Ottosson 2020; also CSS Color 4): white L=1, black L=0,
// sRGB red ~ L 0.628 C 0.258 h 29.2.
near(k.toOklch('#FFFFFF').l, 1, 1e-4, 'white L');
near(k.toOklch('#FFFFFF').c, 0, 1e-4, 'white is grey');
near(k.toOklch('#000000').l, 0, 1e-4, 'black L');
const red = k.toOklch('#FF0000');
near(red.l, 0.6280, 1e-3, 'red L');
near(red.c, 0.2577, 1e-3, 'red C');
near(red.h, 29.23, 0.1, 'red h');
near(k.toOklch('#808080').c, 0, 1e-4, 'mid grey has no chroma');

// Round trips: every 17th step of each channel comes back exactly.
for (let r = 0; r <= 255; r += 51)
    for (let g = 0; g <= 255; g += 51)
        for (let b = 0; b <= 255; b += 51) {
            const hex = k.toHex([r, g, b]);
            const o = k.toOklch(hex);
            eq(k.fromOklch(o.l, o.c, o.h), hex, 'round trip ' + hex);
        }

// Qt forms: #AARRGGBB and colour objects.
eq(k.toHex(k.parse('#80FF0000')), '#FF0000', 'alpha prefix ignored');
eq(k.toHex(k.parse({ r: 1, g: 0.5, b: 0 })), '#FF8000', 'Qt colour object');
eq(k.parse('nope'), null, 'not a colour');

// Out of gamut: chroma comes down at the same lightness and hue.
const wild = k.fromOklch(0.7, 0.4, 150);
const back = k.toOklch(wild);
near(back.l, 0.7, 0.01, 'gamut map keeps L');
near(back.h, 150, 1.5, 'gamut map keeps h');
ok(back.c < 0.4, 'gamut map lowers C');
ok(k.maxChroma(0.7, 0.4, 150) < 0.4 && k.maxChroma(0.7, 0.05, 150) === 0.05, 'maxChroma only lowers when needed');

// Contrast (WCAG 2): white on black 21, equal colours 1.
near(k.contrast('#FFFFFF', '#000000'), 21, 1e-6, 'max contrast');
near(k.contrast('#777777', '#777777'), 1, 1e-9, 'no contrast');

// readable(): moves only lightness until the ratio is reached.
for (const [ink, bg] of [['#4060FF', '#101114'], ['#88AAFF', '#FFFFFF'], ['#FFD60A', '#FAFAFA'], ['#30D158', '#202124']]) {
    const out = k.readable(ink, bg, 4.5);
    ok(k.contrast(out, bg) >= 4.5, `readable ${ink} on ${bg} -> ${out}`);
    near(k.toOklch(out).h, k.toOklch(ink).h, 6, 'readable keeps the hue of ' + ink);
}

// mix(): ends are exact; the middle of two hues keeps its chroma better than RGB.
eq(k.mix('#FF0000', '#0000FF', 0), '#FF0000', 'mix 0');
eq(k.mix('#FF0000', '#0000FF', 1), '#0000FF', 'mix 1');
ok(k.toOklch(k.mix('#FF0000', '#00FF00', 0.5)).c > 0.1, 'OKLab mix keeps colour between red and green');
eq(k.withAlpha('#336699', 0.5), '#80336699', 'alpha in Qt form');

// family(): equal lightness per mode, the accent hue first, golden-angle turns.
for (const accent of ['#7C5CFF', '#FF453A', '#30D158', '#8E8E93']) {
    for (const dark of [true, false]) {
        const fam = k.family(accent, dark, 6);
        eq(fam.length, 6, 'six colours');
        const ls = fam.map((h) => k.toOklch(h).l);
        for (const l of ls) near(l, dark ? 0.74 : 0.58, 0.02, `${accent} ${dark} family lightness`);
        for (const h of fam) ok(k.toOklch(h).c > 0.06, `${accent} family stays colourful (${h})`);
        if (k.toOklch(accent).c > 0.05)
            near(k.toOklch(fam[0]).h, k.toOklch(accent).h, 3, 'the accent hue comes first');
        // Golden-angle hues: no two of six closer than 20 degrees.
        const hs = fam.map((h) => k.toOklch(h).h);
        for (let i = 0; i < hs.length; i++)
            for (let j = i + 1; j < hs.length; j++) {
                const d = Math.abs(hs[i] - hs[j]) % 360;
                ok(Math.min(d, 360 - d) > 20, `hues ${i},${j} apart (${hs[i].toFixed(0)}, ${hs[j].toFixed(0)})`);
            }
    }
}

// wash(): a quiet tint of the surface, never far from it.
const wash = k.wash('#1C1C1E', '#0A84FF', true, 0.04);
near(k.toOklch(wash).l - k.toOklch('#1C1C1E').l, 0.04, 0.01, 'wash lifts the dark surface');
ok(k.toOklch(wash).c <= 0.05 + 0.003, 'wash is quiet (plus 8-bit rounding)');

console.log(`Oklch tests passed (${checks} checks).`);

// towards(): the shorter way round, never past the target.
near(k.towards(350, 10, 16), 6, 1e-9, 'across 0');
near(k.towards(50, 285, 16), 34, 1e-9, 'orange shade goes towards red, the shorter way');
near(k.towards(80, 85, 16), 85, 1e-9, 'stops at the target');
near(k.towards(250, 85, 16), 234, 1e-9, 'blue light: shorter way is down');

// A grey accent keeps a grey header; a coloured one gets a vivid header.
for (const grey of ['#8E8E93', '#A0A0A0', '#5A5D63', '#D0D0D8']) {
    const h = k.hero(grey);
    ok(k.toOklch(h.top).c <= 0.045 && k.toOklch(h.bottom).c <= 0.045, 'grey accent ' + grey + ' gives a slate header');
    ok(k.contrast(h.ink, h.top) >= 4.6, 'and white text still reads on it');
}
ok(k.toOklch(k.hero('#0A84FF').top).c >= 0.11, 'a coloured accent gives a vivid header');

// hero(): every palette's accent, both modes, gives a header where white
// text and the softer secondary text keep their contrast on both stops.
{
    const load2 = require('./_load.cjs');
    const catalog = load2('components/theme/PaletteCatalog.js', { ColorMath: 'components/theme/ColorMath.js', AccentGenerator: 'components/theme/AccentGenerator.js' });
    const accents = new Set();
    for (const t of catalog.getThemeList()) for (const mode of ['dark', 'light']) accents.add(catalog.getPalette(t.id, mode).primary);
    ok(accents.size > 100, 'all palette accents (' + accents.size + ')');
    let checked = 0;
    for (const accent of accents) {
        const h = k.hero(accent);
        ok(k.contrast(h.ink, h.top) >= 4.6 && k.contrast(h.ink, h.bottom) >= 4.6, `white on ${accent} header`);
        ok(k.contrast(h.inkSoft, h.top) >= 4.5 && k.contrast(h.inkSoft, h.bottom) >= 4.5, `secondary text on ${accent} header`);
        ok(h.inkSoft !== '#FFFFFF', 'secondary text is softer than white on ' + accent);
        ok(k.toOklch(h.top).l > k.toOklch(h.bottom).l, 'lit from the top on ' + accent);
        ok(k.toOklch(h.top).l > 0.4, 'not muddy on ' + accent + ' (' + k.toOklch(h.top).l.toFixed(3) + ')');
        if (k.toOklch(accent).c > 0.06) {
            const a = k.toOklch(accent).h;
            const diff = (x, y) => Math.abs(((x - y) % 360 + 540) % 360 - 180);
            ok(diff(k.toOklch(h.top).h, a) <= 16 + 4, 'header light stays near the hue of ' + accent);
            ok(diff(k.toOklch(h.bottom).h, a) <= 16 + 4, 'header shade stays near the hue of ' + accent);
            ok(diff(k.toOklch(h.top).h, 85) <= diff(a, 85) + 0.5, 'light leans to yellow on ' + accent);
            ok(diff(k.toOklch(h.bottom).h, 285) <= diff(a, 285) + 0.5, 'shade leans to violet on ' + accent);
        }
        checked++;
    }
    ok(checked === accents.size, 'every accent checked');
}
console.log(`Oklch hero tests passed (${checks} checks).`);

// glows(): neighbours of the accent's hue, never more than 80 degrees away.
{
    const diff = (x, y) => Math.abs(((x - y) % 360 + 540) % 360 - 180);
    for (const accent of ['#0A84FF', '#FF9F0A', '#30D158', '#BF5AF2']) {
        const a = k.toOklch(accent).h;
        const g = k.glows(accent, true, 5);
        ok(g.length === 5, 'five glows');
        g.forEach((c, i) => ok(diff(k.toOklch(c).h, a) <= 80 + 3, accent + ' glow ' + i + ' stays near the hue'));
        ok(diff(k.toOklch(g[0]).h, a) <= 3, 'the first glow is the accent hue');
    }
    ok(k.toOklch(k.glows('#8E8E93', true, 1)[0]).c <= 0.045, 'grey accent: grey glow');
}
console.log(`Oklch glow tests passed (${checks} checks).`);
