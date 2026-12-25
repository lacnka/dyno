#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const g = load('components/theme/Glass.js');
const popup = load('components/theme/popup/PopupPalette.js');
const idle = load('components/theme/idle/IdlePalette.js');
const catalog = load('components/theme/PaletteCatalog.js');
const schema = load('components/data/ConfigSchema.js');
const tints = load('components/theme/ThemeTints.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// ---- how clear a pane is --------------------------------------------------
check(() => assert.equal(g.opacityOf(0), g.MOST));
check(() => assert.equal(g.opacityOf(1), g.LEAST));
check(() => assert.equal(g.opacityOf(7), g.LEAST));
check(() => assert.equal(g.opacityOf(NaN), g.MOST));
check(() => assert.ok(Math.abs(g.opacityOf(0.4) - 0.7) < 1e-9, 'as Settings has it at first'));
// Hyprland blurs only where the layer is less clear than the threshold: always inside a pane, rim included.
check(() => assert.ok(g.LEAST * g.RIM > g.THRESHOLD));
// The rim in the shader is as clear as the module says.
check(() => assert.match(require('node:fs').readFileSync(`${__dirname}/../../assets/ui-shaders/corner.frag`, 'utf8'), new RegExp(`body \\* mix\\(${g.RIM}, 1\\.0,`)));

check(() => assert.equal(g.seeThrough('#102030', 1), '#FF102030'));
check(() => assert.equal(g.seeThrough('#102030', 0.5), '#80102030'));
check(() => assert.equal(g.seeThrough('#ff102030', 0.5), '#80102030', 'as Qt writes a colour'));
check(() => assert.equal(g.seeThrough('nonsense', 0), '#00000000'));

// ---- looks ----------------------------------------------------------------
const entries = Object.fromEntries(schema.SCHEMA.map((e) => [e.k, e]));

// A look starts from what Settings has at first, and stays within what it takes.
for (const [key, value] of Object.entries(plain(g.DEFAULTS)))
    check(() => assert.equal(entries[key].d, value, key));
for (const look of g.LOOKS) {
    const values = plain(g.lookValues(look.id));

    check(() => assert.deepEqual(Object.keys(values).sort(), Object.keys(plain(g.DEFAULTS)).sort(), `${look.id} says everything`));
    check(() => assert.ok(look.label.length <= 12 && look.help.length <= 70 && look.help.endsWith('.')));
    check(() => assert.equal(g.currentLook(Object.assign({ glassEnabled: true }, values)), look.id, 'known again'));
    for (const [key, value] of Object.entries(values)) {
        const entry = entries[key];
        if (entry.t === 'int')
            check(() => assert.ok(Number.isInteger(value) && value >= entry.min && value <= entry.max, `${look.id} ${key}`));
        if (entry.pattern)
            check(() => assert.match(value, new RegExp(entry.pattern), `${look.id} ${key}`));
    }
}
check(() => assert.equal(new Set(g.LOOKS.map((l) => l.id)).size, g.LOOKS.length));
check(() => assert.equal(g.currentLook(Object.assign(plain(g.lookValues('thick')), { glassGrain: 3 })), '', 'an own look'));
check(() => assert.deepEqual(plain(g.lookValues('gone')), plain(g.DEFAULTS)));

// The person's own look is kept as text, and what is not one is none.
check(() => {
    const own = Object.assign(plain(g.DEFAULTS), { glassEnabled: true, topOffset: 12, glassGrain: 35, glassColour: '#12AB34~40' });
    const back = plain(g.parseLook(g.lookText(own)));

    assert.deepEqual(back, Object.assign(plain(g.DEFAULTS), { glassGrain: 35, glassColour: '#12AB34~40' }));
    assert.ok(g.lookText(own).length < entries.glassOwnLook.maxLength / 2);
});
for (const text of ['', 'nonsense', 'null', '3', undefined])
    check(() => assert.equal(g.parseLook(text), null));
check(() => assert.deepEqual(plain(g.parseLook('{"glassGrain":"much","glassLight":10,"topOffset":3}')), Object.assign(plain(g.DEFAULTS), { glassLight: 10 })));
// One changed by hand cannot bring what its slider or colour row could not have made.
check(() => assert.deepEqual(plain(g.parseLook('{"glassGrain":900,"glassLight":-4,"glassLightAngle":720,"glassRimWidth":1,"glassThickness":33.4,"glassColour":"rm -rf","glassRimColour":"#fff"}')),
    Object.assign(plain(g.DEFAULTS), { glassGrain: 100, glassLight: 0, glassLightAngle: 355, glassRimWidth: 50, glassThickness: 33 })));
for (const key of Object.keys(g.DEFAULTS).filter((k) => entries[k].t === 'int'))
    for (const end of ['min', 'max'])
        check(() => assert.equal(g.parseLook(JSON.stringify({ [key]: entries[key][end] + (end === 'max' ? 1000 : -1000) }))[key], entries[key][end], `${key} ${end}`));

// The light goes round clockwise from the top.
check(() => { const r = g.rimOf(Object.assign(plain(g.DEFAULTS), { glassLightAngle: 0 }), {}); assert.ok(Math.abs(r.lightX) < 1e-9 && Math.abs(r.lightY + 1) < 1e-9); });
check(() => { const r = g.rimOf(Object.assign(plain(g.DEFAULTS), { glassLightAngle: 90 }), {}); assert.ok(Math.abs(r.lightX - 1) < 1e-9 && Math.abs(r.lightY) < 1e-9); });
check(() => assert.equal(g.rimOf(Object.assign(plain(g.DEFAULTS), { glassRimColour: 'theme' }), { accent: '#FF8800' }).colour, '#FF8800'));
check(() => assert.equal(g.rimOf(Object.assign(plain(g.DEFAULTS), { glassRimColour: 'theme' }), {}).colour, '#FFFFFF', 'the accent is not known yet'));
check(() => assert.deepEqual(plain(g.PLAIN_RIM), plain(g.rimOf(g.DEFAULTS, {}))));

// ---- colours on a pane ----------------------------------------------------
const rgba = (c) => [3, 5, 7].map((i) => parseInt(c.slice(i, i + 2), 16)).concat(parseInt(c.slice(1, 3), 16) / 255);
const solid = (c) => [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16));
const over = (base, c) => { const [r, gr, b, a] = rgba(c); return [r, gr, b].map((v, i) => v * a + base[i] * (1 - a)); };
const light = (c) => { const [r, gr, b] = c.map((v) => { const s = v / 255; return s <= 0.04045 ? s / 12.92 : ((s + 0.055) / 1.055) ** 2.4; }); return 0.2126 * r + 0.7152 * gr + 0.0722 * b; };
const contrast = (a, b) => { const [x, y] = [light(a), light(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };

for (const theme of catalog.getThemeList().map((t) => t.id)) {
    for (const mode of ['dark', 'light']) {
        const from = popup.getPopupPalette(theme, mode, '#000000', '#808080', 0);
        const before = JSON.stringify(from);
        const on = g.onPane(from, mode);
        const pane = g.seeThrough(idle.getIdlePalette(theme, mode).surface, g.opacityOf(0.4));
        // The worst there can be behind it: white behind dark glass, black behind light glass.
        const worst = over(mode === 'dark' ? [255, 255, 255] : [0, 0, 0], pane);
        const card = over(worst, on.common.surfaceContainer);
        const tile = over(card, on.common.surfaceContainerHigh);

        check(() => assert.equal(JSON.stringify(from), before, 'the solid palette is left alone'));
        check(() => assert.deepEqual(plain(Object.keys(on).sort()), plain(Object.keys(from).sort())));
        for (const group of Object.keys(from))
            check(() => assert.deepEqual(plain(Object.keys(on[group]).sort()), plain(Object.keys(from[group]).sort()), `${group}: the same colours`));

        for (const [name, ground] of [['pane', worst], ['card', card], ['tile', tile]]) {
            check(() => assert.ok(contrast(solid(on.common.text), ground) >= 4.5, `${theme} ${mode}: text on the ${name} ${contrast(solid(on.common.text), ground)}`));
            check(() => assert.ok(contrast(solid(on.common.secondaryText), ground) >= 3, `${theme} ${mode}: quiet text on the ${name} ${contrast(solid(on.common.secondaryText), ground)}`));
        }
        // However clear the glass is asked to be and whatever its colour: at the least opacity its text can
        // still be read over the worst there can be behind it, and a little clearer it could not be.
        for (const [colour, strength] of [['theme', 0], ['theme', 1], ['theme-opposite', 1], ['white', 1], ['black', 1], ['#FFE000', 1], ['#0020FF', 0.5]]) {
            const hex = tints.hexOf(colour, { accent: from.common.accent.slice(-6).padStart(7, '#') });
            const body = g.coloured(idle.getIdlePalette(theme, mode).surface, hex, strength, mode);
            const least = g.readableOpacity(body, from, mode);
            const at = (opacity) => { const p = over(mode === 'dark' ? [255, 255, 255] : [0, 0, 0], g.seeThrough(body, opacity)); const c = over(p, on.common.surfaceContainer); return [p, c, over(c, on.common.surfaceContainerHigh)]; };

            check(() => assert.match(body, /^#[0-9A-Fa-f]{6}$/));
            check(() => assert.ok(least >= g.LEAST && least < g.MOST, `${theme} ${mode} ${colour}: ${least}`));
            for (const ground of at(least)) {
                check(() => assert.ok(contrast(solid(on.common.text), ground) >= 4.45, `${theme} ${mode} ${colour}: text ${contrast(solid(on.common.text), ground)}`));
                check(() => assert.ok(contrast(solid(on.common.secondaryText), ground) >= 2.95, `${theme} ${mode} ${colour}: quiet text`));
            }
            check(() => assert.ok(least === Math.ceil(g.LEAST * 100) / 100 || at(least - 0.02).some((ground) => contrast(solid(on.common.text), ground) < 4.55 || contrast(solid(on.common.secondaryText), ground) < 3.05)));
            if (strength === 0)
                check(() => assert.ok(least <= g.opacityOf(0.4), `${theme} ${mode}: as Settings has it at first, nothing is held back (${least})`));
        }
        // What is over another is seen as such, and a hover shows on a tile.
        check(() => assert.ok(contrast(worst, card) > 1.02 && contrast(card, tile) > 1.02, `${theme} ${mode}: cards and tiles`));
        check(() => assert.notEqual(on.common.hover, on.common.surfaceContainerHigh));
        // Accents and states keep their colours, with their own text on them.
        for (const key of ['accent', 'textOnAccent', 'accentContainer', 'selected', 'onSelected', 'error', 'warning', 'success', 'scrim'])
            check(() => assert.equal(on.common[key], from.common[key], key));
    }
}

// ---- Hyprland -------------------------------------------------------------
check(() => assert.equal(g.rule(true),
    'hl.layer_rule({ name = "dynoshell-glass", enabled = true, match = { namespace = "^(quickshell|dynoshell-menu|dynoshell-question)$" }, blur = true, ignore_alpha = 0.25, xray = false })'));
check(() => assert.match(g.rule(true, true), /enabled = true, .* xray = true \}\)$/));
check(() => assert.match(g.rule(false), /name = "dynoshell-glass", enabled = false/));

// Solid where Hyprland does not blur: the option, or a mode that turns it off.
check(() => assert.equal(g.blurs({}, {}), true));
check(() => assert.equal(g.blurs(null, null), true, 'not read yet'));
check(() => assert.equal(g.blurs({ windowBlur: false }, {}), false));
check(() => assert.equal(g.blurs({ windowBlur: true }, { 'decoration.blur.enabled': false }), false));
check(() => assert.equal(g.blurs({}, { 'decoration.active_opacity': 1 }), false, 'nothing see-through'));
check(() => assert.equal(g.blurs({}, { 'animations.enabled': false }), true));

console.log(`ok   glass: ${cases} cases`);
