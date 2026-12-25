// The ready-made shadow shapes of Settings > Appearance > Shadows (R70).
const assert = require('node:assert/strict');
const load = require('./_load.cjs');
const m = load('components/theme/ShadowStyles.js');
const { SCHEMA } = load('components/data/ConfigSchema.js');
const store = load('components/data/ConfigStore.js');
const plain = (x) => JSON.parse(JSON.stringify(x));

let n = 0;
const check = (f) => { f(); n++; };
const defaults = plain(store.defaults(SCHEMA));

check(() => assert.equal(m.styleOf(defaults), 'soft'));                                 // the default shadow is the first style
check(() => assert.equal(new Set(m.STYLES.map((s) => s.id)).size, m.STYLES.length));
for (const style of m.STYLES) {
    check(() => {                                                                       // every value is one the settings file accepts
        const r = store.validate(SCHEMA, plain(style.values));
        assert.deepEqual(plain(r.problems), []);
        assert.deepEqual(plain(r.values), plain(style.values));
    });
    check(() => {
        const prefs = { ...defaults, shadowColor: 'black' };
        m.apply(style.id, prefs);
        assert.equal(m.styleOf(prefs), style.id);
        assert.equal(prefs.shadowColor, style.id === 'glow' ? 'theme' : 'black');       // the colour is kept
        prefs.shadowBlur += 1;
        assert.equal(m.styleOf(prefs), '');
    });
}
check(() => { const prefs = { ...defaults }; m.apply('nothing', prefs); assert.deepEqual(prefs, defaults); });

console.log(`ok   shadow-styles: ${n} cases`);
