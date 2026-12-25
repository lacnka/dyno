// Theme-following colours: DynoShell's shadow and Hyprland's borders, shadows and glow (R70).
const assert = require('node:assert/strict');
const load = require('./_load.cjs');
const m = load('components/theme/ThemeTints.js');
const oklch = load('components/theme/Oklch.js');

let n = 0;
const check = (f) => { f(); n++; };
const near = (a, b, d) => assert.ok(Math.abs(a - b) <= d, `${a} is not near ${b}`);

// ---- the stored text ----
check(() => assert.deepEqual({ ...m.parseSpec('theme~60/80') }, { base: 'theme', tint: 60, opacity: 80 }));
check(() => assert.deepEqual({ ...m.parseSpec('#ff6f61') }, { base: '#FF6F61', tint: 100, opacity: 100 }));
for (const good of ['black', 'white', 'dynoshell', 'theme-light', 'theme-dark/50', 'theme-left~5', 'theme-right/0', 'theme-opposite', '#000000~0/0', '#ABCDEF/100'])
    check(() => assert.notEqual(m.parseSpec(good), null, good));
for (const bad of ['', 'red', '#fff', '#12345', '#1234567', 'theme-', 'theme-pink', 'theme/101', 'theme~-1', 'theme/', 'theme /50', 'theme/050', 'theme/50~50', 'rgba(ff0000ff)', '#ff0000"', null, undefined, 5, {}, []])
    check(() => { assert.equal(m.parseSpec(bad), null, String(bad)); assert.equal(m.cleanSpec(bad), undefined); });
check(() => assert.equal(m.cleanSpec('#ff6f61~100/100'), '#FF6F61'));
check(() => assert.equal(m.cleanSpec('theme~40/90'), 'theme~40/90'));
check(() => assert.equal(m.specText({ base: 'theme', tint: 33.4, opacity: 250 }), 'theme~33'));
check(() => assert.equal(m.withPart('theme/80', 'tint', 40), 'theme~40/80'));
check(() => assert.equal(m.withPart('theme~40/80', 'base', '#112233'), '#112233~40/80'));
check(() => assert.equal(m.withPart('nonsense', 'opacity', 50), 'theme/50'));
check(() => assert.equal(m.followsTheme('theme-dark/20') && m.followsTheme('dynoshell'), true));
check(() => assert.equal(m.followsTheme('#112233') || m.followsTheme('black') || m.followsTheme('junk'), false));

// ---- the colour ----
const ctx = { accent: '#4F8CFF', shadow: '#203050', shadowOpacity: 0.5 };
check(() => assert.equal(m.hexOf('theme', ctx), '#4F8CFF'));
check(() => assert.equal(m.hexOf('theme', { accent: '#ff4f8cff' }), '#4F8CFF'));   // Qt prints a colour with alpha first
check(() => assert.equal(m.hexOf('black~50', ctx), '#000000'));
check(() => assert.equal(m.hexOf('white', ctx), '#FFFFFF'));
check(() => assert.equal(m.hexOf('dynoshell', ctx), '#203050'));
check(() => assert.equal(m.hexOf('#abcdef/10', ctx), '#ABCDEF'));
check(() => assert.equal(m.hexOf('theme', {}), ''));
check(() => assert.equal(m.hexOf('theme-light', null), ''));
check(() => assert.equal(m.hexOf('junk', ctx), ''));
// Every theme colour is a real colour for every kind of accent, and moves the way its name says.
for (const accent of ['#4F8CFF', '#FFB454', '#FF4D6D', '#2EC27E', '#C0C0C0', '#050505', '#FFFFFF']) {
    const from = oklch.toOklch(accent);
    for (const c of m.THEME_COLOURS)
        check(() => assert.match(m.hexOf(c.id, { accent }), /^#[0-9A-F]{6}$/));
    if (from.l < 0.8 && from.l > 0.3) {
        check(() => assert.ok(oklch.toOklch(m.hexOf('theme-light', { accent })).l > from.l + 0.08));
        check(() => assert.ok(oklch.toOklch(m.hexOf('theme-dark', { accent })).l < from.l - 0.1));
    }
}
check(() => near(Math.abs(oklch.toOklch(m.hexOf('theme-opposite', ctx)).h - oklch.toOklch(ctx.accent).h), 180, 3));

// ---- tint: black at 0, the full colour at 1, the same hue between ----
check(() => assert.equal(m.tinted('#4F8CFF', 0), '#000000'));
check(() => assert.equal(m.tinted('#4F8CFF', 1), '#4F8CFF'));
check(() => {
    const half = oklch.toOklch(m.tinted('#4F8CFF', 0.5)), full = oklch.toOklch('#4F8CFF');
    near(half.h, full.h, 1.5);
    near(half.l, full.l / 2, 0.01);
});
check(() => assert.equal(m.hexOf('theme~50', ctx), m.tinted('#4F8CFF', 0.5)));

// ---- to and from Hyprland ----
check(() => assert.equal(m.hyprColour('theme/80', ctx), 'rgba(4f8cffcc)'));
check(() => assert.equal(m.hyprColour('#112233', ctx), 'rgba(112233ff)'));
check(() => assert.equal(m.hyprColour('black/0', ctx), 'rgba(00000000)'));
check(() => assert.equal(m.hyprColour('white/1', ctx), 'rgba(ffffff03)'));
check(() => assert.equal(m.hyprColour('dynoshell', ctx), 'rgba(20305080)'));
check(() => assert.equal(m.hyprColour('dynoshell/50', ctx), 'rgba(20305040)'));
check(() => assert.equal(m.hyprColour('theme', {}), ''));
check(() => assert.equal(m.hyprColour('"); os.exit()', ctx), ''));
check(() => assert.equal(m.fromHyprColour('ee1a1a1a'), '#1A1A1A/93'));
check(() => assert.equal(m.fromHyprColour('ffffffff'), '#FFFFFF'));
check(() => assert.equal(m.fromHyprColour('0'), '#000000/0'));
check(() => assert.equal(m.fromHyprColour('-1'), ''));                       // "not set" in Hyprland
check(() => assert.equal(m.fromHyprColour('45deg') + m.fromHyprColour(''), ''));
check(() => {
    const g = m.fromHyprGradient('ff33ccff ee00ff99 45deg');
    assert.deepEqual([[...g.colours], g.angle], [['#33CCFF', '#00FF99/93'], 45]);
});
check(() => { const g = m.fromHyprGradient(''); assert.deepEqual([[...g.colours], g.angle], [[], 0]); });
check(() => assert.equal(m.fromHyprGradient('ffffffff -90deg').angle, 270));
// A colour read from Hyprland and written again is the same colour.
for (const raw of ['ee1a1a1a', 'ff33ccff', '66ffff00', '00000000'])
    check(() => {
        const text = m.hyprColour(m.fromHyprColour(raw), {});
        assert.equal(text.slice(5, 11), raw.slice(2));
        near(parseInt(text.slice(11, 13), 16), parseInt(raw.slice(0, 2), 16), 1);
    });

// ---- another source for the same colour ----------------------------------------
{
    const context = { accent: '#3A7BD5', shadowOpacity: 0.6 };
    const same = (a, b) => assert.equal(m.hyprColour(a, context), m.hyprColour(b, context));
    check(() => { const own = m.withBase('theme~70/80', 'own', context); assert.match(own, /^#[0-9A-F]{6}~70\/80$/i); same(own, 'theme~70/80'); });
    check(() => same(m.withBase('#FF0000~40', 'own', context), '#FF0000~40'));
    check(() => assert.equal(m.withBase('#FF0000~40/50', 'theme', context), 'theme~40/50'));
    check(() => assert.equal(m.withBase('theme~70/80', 'dynoshell', context), 'dynoshell'));
    check(() => assert.equal(m.opacityOf(m.withBase('dynoshell', 'theme', context), context), 0.6, 'as opaque as it was'));
    check(() => assert.equal(m.cleanSpec(m.withBase('nonsense', 'own', {})) !== '', true));
}

// ---- ready-made gradients ----------------------------------------------------
for (const g of m.GRADIENTS) {
    check(() => assert.ok(g.label && g.colours.length >= 1 && g.colours.length <= 10 && g.angle >= 0 && g.angle < 360, g.id));
    for (const c of g.colours) check(() => assert.equal(m.cleanSpec(c), c, `${g.id}: ${c}`));
    check(() => assert.equal(m.gradientId({ colours: [...g.colours], angle: g.angle }), g.id, 'each one is known again'));
}
check(() => assert.equal(m.gradientId({ colours: ['theme'], angle: 90 }), 'theme', 'the angle of one colour means nothing'));
check(() => assert.equal(m.gradientId({ colours: ['#FF00E5', '#00F0FF'], angle: 46 }), ''));

console.log(`ok   theme-tints: ${n} cases`);
