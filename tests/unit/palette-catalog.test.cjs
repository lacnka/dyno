#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const palettes = load('components/theme/PaletteCatalog.js', {
    AccentGenerator: 'components/theme/AccentGenerator.js',
    ColorMath: 'components/theme/ColorMath.js'
});
const generator = load('components/theme/AccentGenerator.js');
const hex = /^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$/;

let cases = 0;
const check = (fn) => { fn(); cases++; };

// Values created inside the vm context have a different Array/Object prototype,
// so compare plain JSON copies.
const plain = (value) => JSON.parse(JSON.stringify(value));

const classicIds = plain(Object.keys(palettes.accentThemes));
const themeIds = plain(palettes.getThemeList()).map(theme => theme.id);

// The Settings list offers the five classic themes first, then every generated one, once each.
check(() => assert.deepEqual(themeIds.slice(0, 5), classicIds));
check(() => assert.equal(new Set(themeIds).size, themeIds.length));
check(() => assert.ok(themeIds.length >= 60, `only ${themeIds.length} themes`));
check(() => assert.ok(!themeIds.includes(palettes.CUSTOM_ID)));
// Every theme is in a known family, every family has themes, labels are unique.
const familyIds = plain(palettes.getFamilies()).map(f => f.id);
check(() => {
    for (const t of plain(palettes.getThemeList()))
        assert.ok(familyIds.includes(t.family), `${t.id}: family ${t.family}`);
    for (const f of familyIds)
        assert.ok(plain(palettes.themesIn(f)).length > 0, `family ${f} is empty`);
    const labels = plain(palettes.getThemeList()).map(t => t.label);
    assert.equal(new Set(labels).size, labels.length);
});
check(() => assert.equal(palettes.themeLabel('cobalt'), 'Cobalt'));
check(() => assert.equal(palettes.themeLabel('custom'), 'Custom'));
check(() => assert.equal(palettes.themeLabel('nope'), ''));
check(() => assert.equal(palettes.isKnownTheme('amber') && palettes.isKnownTheme('lime') && palettes.isKnownTheme('custom'), true));
check(() => assert.equal(palettes.isKnownTheme('nope'), false));

// Every theme resolves, in both modes, to the same complete token set of valid colours.
const referenceKeys = plain(Object.keys(palettes.getPalette(themeIds[0], 'dark'))).sort();
for (const id of themeIds) {
    for (const mode of ['dark', 'light']) {
        check(() => {
            const palette = palettes.getPalette(id, mode);
            assert.deepEqual(plain(Object.keys(palette)).sort(), referenceKeys, `${id}/${mode}: token set differs`);
            for (const [key, value] of Object.entries(palette))
                assert.match(String(value), hex, `${id}/${mode}: ${key} = ${value}`);
        });
    }
}

// Dark and light genuinely differ; unknown ids and modes fall back safely.
check(() => assert.notEqual(
    palettes.getPalette('rose', 'dark').primary,
    palettes.getPalette('rose', 'light').primary
));
check(() => assert.deepEqual(plain(palettes.getPalette('nope', 'dark')), plain(palettes.getPalette('pixel-blue', 'dark'))));
check(() => assert.deepEqual(plain(palettes.getPalette('rose', 'weird')), plain(palettes.getPalette('rose', 'dark'))));

// Readability: text-on-colour pairs meet WCAG contrast (4.5:1 for body text, 3:1 floor for
// the accent containers) in every theme and both appearance modes.
const luminance = (hexColour) => {
    const [r, g, b] = [1, 3, 5].map(i => parseInt(hexColour.slice(i, i + 2), 16) / 255)
        .map(c => (c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4));
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
const contrast = (a, b) => {
    const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
    return (hi + 0.05) / (lo + 0.05);
};
const pairs = [['textOnPrimary', 'primary', 4.5], ['textOnPrimaryContainer', 'primaryContainer', 4.5],
               ['textOnSelectedContainer', 'selectedContainer', 4.5],
               // The accent is also text and icons on the popup surfaces.
               ['primary', 'surface', 4.5], ['primary', 'surfaceContainerHigh', 3],
               ['textOnSurface', 'surfaceContainerHigh', 7], ['textOnSurfaceVariant', 'surfaceContainerHigh', 4.5]];
const optionSets = [];
for (const tint of ['none', 'subtle', 'strong'])
    for (const contrastLevel of ['standard', 'high'])
        for (const dark of ['black', 'graphite'])
            optionSets.push({ tint, contrast: contrastLevel, dark });
const customColours = ['#4F8CFF', '#FFFF00', '#000000', '#FFFFFF', '#808080', '#FF0000', '#00FF00', '#0000FF',
                       '#FF00FF', '#00FFFF', '#FF8800', '#6A0DAD', '#102030', '#F0E0D0'];
const keys = [];
for (const id of themeIds)
    for (const options of optionSets)
        keys.push(palettes.themeKey(id, options));
for (const accent of customColours)
    for (const options of [optionSets[0], optionSets[optionSets.length - 1]])
        keys.push(palettes.themeKey('custom', Object.assign({ accent }, options)));
for (const id of keys) {
    for (const mode of ['dark', 'light']) {
        const palette = palettes.getPalette(id, mode);
        for (const [fg, bg, minimum] of pairs) {
            check(() => {
                const ratio = contrast(palette[fg].slice(0, 7), palette[bg].slice(0, 7));
                assert.ok(ratio >= minimum, `${id}/${mode}: ${fg} on ${bg} is ${ratio.toFixed(2)}:1 (< ${minimum})`);
            });
        }
    }
}

// The Settings tab bar's hover is drawn from the bar's own colour and must show:
// the shared hover colour was the same as the bar in many themes (R46).
const colorMath = load('components/theme/ColorMath.js');
check(() => assert.equal(colorMath.hoverOn('#000000', '#FFFFFF'), '#1F1F1F'));
for (const id of keys) {
    for (const mode of ['dark', 'light']) {
        check(() => {
            const palette = palettes.getPalette(id, mode);
            const bar = palette.surfaceContainerHigh.slice(0, 7);
            const hover = colorMath.hoverOn(bar, palette.textOnSurface.slice(0, 7)).slice(0, 7);
            const ratio = contrast(bar, hover);
            assert.ok(ratio >= 1.2, `${id}/${mode}: tab hover ${hover} on ${bar} is ${ratio.toFixed(3)}:1 (< 1.2)`);
        });
    }
}

// Generated and custom palettes have the complete token set too.
for (const id of keys.filter((_, i) => i % 7 === 0)) {
    for (const mode of ['dark', 'light']) {
        check(() => {
            const palette = palettes.getPalette(id, mode);
            assert.deepEqual(plain(Object.keys(palette)).sort(), referenceKeys, `${id}/${mode}: token set differs`);
            for (const [key, value] of Object.entries(palette))
                assert.match(String(value), hex, `${id}/${mode}: ${key} = ${value}`);
        });
    }
}

// Theme keys: defaults give the plain id (old palettes are unchanged), options round-trip,
// bad values fall back.
check(() => assert.equal(palettes.themeKey('amber', {}), 'amber'));
check(() => assert.equal(palettes.themeKey('amber', { tint: 'none', contrast: 'standard', dark: 'black' }), 'amber'));
check(() => assert.equal(palettes.themeKey('custom', { accent: '#ff8800' }), 'custom;accent=#FF8800'));
check(() => assert.equal(palettes.themeKey('custom', { accent: 'red' }), 'custom;accent=#4F8CFF'));
check(() => assert.equal(palettes.themeKey('lime', { tint: 'subtle', contrast: 'high', dark: 'graphite', accent: '#123456' }),
    'lime;tint=subtle;contrast=high;dark=graphite'));
check(() => assert.equal(palettes.themeKey('lime', { tint: 'loud' }), 'lime'));
check(() => assert.deepEqual(plain(palettes.parseThemeKey('lime;tint=strong;dark=graphite;x=1')),
    { id: 'lime', options: { accent: '#4F8CFF', tint: 'strong', contrast: 'standard', dark: 'graphite' } }));
check(() => assert.deepEqual(plain(palettes.parseThemeKey('rose;contrast=extreme;tint')).options.contrast, 'standard'));
check(() => assert.deepEqual(plain(palettes.getPalette('amber', 'dark')), plain(palettes.getPalette('amber;tint=none', 'dark'))));
// The classic themes are exactly as before when no option is set.
check(() => assert.equal(palettes.getPalette('amber', 'dark').primary, '#FF8A3D'));
check(() => assert.equal(palettes.getPalette('pixel-blue', 'light').surface, '#FFFFFF'));
// Options really change the palette, each in its own way.
check(() => assert.notEqual(palettes.getPalette('cobalt;tint=subtle', 'dark').surface, palettes.getPalette('cobalt', 'dark').surface));
check(() => assert.equal(palettes.getPalette('cobalt;tint=subtle', 'dark').primary, palettes.getPalette('cobalt', 'dark').primary));
check(() => assert.equal(palettes.getPalette('cobalt;dark=graphite', 'dark').surface, '#131418'));
check(() => assert.equal(palettes.getPalette('cobalt;dark=graphite', 'light').surface, '#FFFFFF'));   // light mode ignores it
check(() => assert.equal(palettes.getPalette('cobalt;contrast=high', 'dark').textOnSurface, '#FFFFFF'));
check(() => assert.notEqual(palettes.getPalette('custom;accent=#FF0000', 'dark').primary, palettes.getPalette('custom;accent=#00FF00', 'dark').primary));
// A grey custom colour gives a neutral (grey) theme.
check(() => {
    const p = palettes.getPalette('custom;accent=#808080', 'dark').primary;
    const [r, g, b] = [1, 3, 5].map(i => parseInt(p.slice(i, i + 2), 16));
    assert.ok(Math.max(r, g, b) - Math.min(r, g, b) <= 2, p);
});
// Generated themes differ from each other (no two look the same in either mode).
for (const mode of ['dark', 'light'])
    check(() => {
        const prim = themeIds.map(id => palettes.getPalette(id, mode).primary);
        assert.equal(new Set(prim).size, prim.length, `${mode}: two themes share a primary`);
    });

// AccentGenerator: colour space round trip and gamut handling.
check(() => {
    for (const c of ['#FF0000', '#00FF00', '#0000FF', '#123456', '#FFFFFF', '#000000', '#7F7F7F']) {
        const lch = generator.hexToOklch(c);
        assert.equal(generator.oklchToHex(lch.L, lch.C, lch.h), c);
    }
});
check(() => assert.equal(generator.hexToOklch('nope'), null));
check(() => assert.equal(generator.tokensFromHex('#12', 'dark'), null));
check(() => assert.match(generator.oklchToHex(0.8, 0.5, 140), hex));   // far outside sRGB: chroma lowered
check(() => assert.ok(Math.abs(generator.contrast('#FFFFFF', '#000000') - 21) < 0.01));
check(() => assert.deepEqual(plain(generator.tokens(400, 0.1, 'dark')), plain(generator.tokens(40, 0.1, 'dark'))));
check(() => assert.deepEqual(plain(generator.tokens(40, 5, 'light')), plain(generator.tokens(40, generator.MAXIMUM_CHROMA, 'light'))));

// getPalette returns a fresh object each time (callers may mutate it).
check(() => assert.notEqual(palettes.getPalette('rose', 'dark'), palettes.getPalette('rose', 'dark')));

console.log(`PaletteCatalog tests passed (${cases} cases).`);
