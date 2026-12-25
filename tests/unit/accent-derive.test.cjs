#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const derive = load('components/theme/AccentDerive.js', {
    ColorExtract: 'components/data/ColorExtract.js',
    ColorMath: 'components/theme/ColorMath.js'
});
const extract = load('components/data/ColorExtract.js');
const catalog = load('components/theme/PaletteCatalog.js', {
    AccentGenerator: 'components/theme/AccentGenerator.js',
    ColorMath: 'components/theme/ColorMath.js'
});

let cases = 0;
const check = (fn) => { fn(); cases++; };
const contrast = (a, b) => extract.contrast(extract.hexToRgb(a), extract.hexToRgb(b));

const covers = ['#E05030', '#30A0E0', '#E0C060', '#7040C0', '#40C080', '#F0F0F0', '#202020', '#FF00FF', '#00FFFF', '#808080'];

// Every text-on-X pair of the derived family is readable, in both modes.
for (const mode of ['dark', 'light']) {
    for (const cover of covers) {
        check(() => {
            const f = derive.family(mode, cover);
            assert.ok(f, `${mode} ${cover}: no family`);
            assert.ok(contrast(f.textOnPrimary, f.primary) >= 4.5, `${mode} ${cover}: text on primary ${contrast(f.textOnPrimary, f.primary).toFixed(2)}`);
            assert.ok(contrast(f.textOnPrimaryContainer, f.primaryContainer) >= 4.5, `${mode} ${cover}: text on container ${contrast(f.textOnPrimaryContainer, f.primaryContainer).toFixed(2)}`);
            assert.ok(contrast(f.textOnSelectedContainer, f.selectedContainer) >= 4.5, `${mode} ${cover}: text on selected ${contrast(f.textOnSelectedContainer, f.selectedContainer).toFixed(2)}`);
        });
    }
}

// Strength 0 is the chosen theme exactly (same object, so nothing flickers back).
check(() => {
    const base = catalog.getPalette('pixel-blue', 'dark');
    assert.equal(derive.apply(base, 'dark', '#E05030', 0), base);
    assert.equal(derive.apply(base, 'dark', '#E05030', -1), base);
    assert.equal(derive.apply(base, 'dark', '#E05030', NaN), base);
});

// Strength 1 is the cover colour; in between the colours blend; neutral tokens never move.
check(() => {
    const base = catalog.getPalette('pixel-blue', 'dark');
    const full = derive.apply(base, 'dark', '#E05030', 1);
    assert.equal(full.primary, '#E05030');
    assert.notEqual(full.primaryContainer, base.primaryContainer);
    for (const key of ['background', 'surface', 'textOnSurface', 'error', 'success', 'hoverContainer'])
        assert.equal(full[key], base[key], `${key} must not change`);
    const half = derive.apply(base, 'dark', '#E05030', 0.5);
    assert.notEqual(half.primary, base.primary);
    assert.notEqual(half.primary, full.primary);
    assert.equal(derive.apply(base, 'dark', '#E05030', 7).primary, '#E05030');   // spring overshoot is clamped
});

// R67: text on an accent fill stays readable while the cover colour fades in or out. Every text token used to be
// blended on its own, so half way a dark theme ink and a white cover ink met in grey on a grey-ish fill (1.0:1).
for (const theme of catalog.getThemeList().map((t) => t.id)) {
    for (const mode of ['dark', 'light']) {
        const base = catalog.getPalette(theme, mode);
        for (const cover of covers) {
            for (const k of [0.25, 0.5, 0.75, 1]) {
                check(() => {
                    const p = derive.apply(base, mode, cover, k);
                    for (const [ink, fill] of [['textOnPrimary', 'primary'], ['textOnPrimaryContainer', 'primaryContainer'],
                        ['textOnSelectedContainer', 'selectedContainer']]) {
                        const own = contrast(base[ink], base[fill]);
                        const got = contrast(p[ink], p[fill]);
                        assert.ok(got >= Math.min(4.5, own) - 0.01,
                            `${theme} ${mode} ${cover} k=${k}: ${ink} on ${fill} ${got.toFixed(2)}:1 (theme ${own.toFixed(2)})`);
                    }
                });
            }
        }
    }
}

// R67: the workspace number picks its ink against its capsule; every fill gets at least 4.5:1.
for (let v = 0; v < 256; v += 5) {
    for (const hex of [`#${[v, v, v].map((x) => x.toString(16).padStart(2, '0')).join('')}`, `#${[v, 255 - v, 128].map((x) => x.toString(16).padStart(2, '0')).join('')}`])
        check(() => assert.ok(contrast(derive.bestInk(hex), hex) >= 4.5, `${hex}: ${derive.bestInk(hex)} ${contrast(derive.bestInk(hex), hex).toFixed(2)}`));
}
check(() => assert.equal(derive.bestInk('nonsense'), '#FFFFFF'));
check(() => assert.equal(derive.bestInk('#80F0F0F0'), derive.bestInk('#F0F0F0')));

// The catalogue is never modified.
check(() => {
    const before = JSON.stringify(catalog.getPalette('rose', 'light'));
    derive.apply(catalog.getPalette('rose', 'light'), 'light', '#30A0E0', 1);
    assert.equal(JSON.stringify(catalog.getPalette('rose', 'light')), before);
});

// Bad input falls back to the theme.
check(() => {
    const base = catalog.getPalette('amber', 'dark');
    for (const bad of ['', 'red', '#12', null, undefined, 42, '#GGGGGG'])
        assert.equal(derive.apply(base, 'dark', bad, 1), base, `bad colour ${String(bad)}`);
    assert.equal(derive.family('dark', 'nope'), null);
});

console.log(`AccentDerive tests passed (${cases} cases).`);
