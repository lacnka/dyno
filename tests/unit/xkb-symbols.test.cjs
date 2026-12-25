#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const load = require('./_load.cjs');

const m = load('components/data/XkbSymbols.js', { KeysymNames: 'components/data/KeysymNames.js' });
const k = load('components/data/KeysymNames.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
const eq = (a, b) => assert.deepEqual(plain(a), plain(b));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const LATIN = `
// comment with "quotes" and { braces }
default partial alphanumeric_keys
xkb_symbols "basic" {
    key <AE01> {[ 1, exclam, onesuperior, exclamdown ]};
    key <AD01> {[ q, Q, at, Greek_OMEGA ]};
    key <AD02> {[ w, W ]};
    key <AC01> { type[Group1] = "FOUR_LEVEL", symbols[Group1] = [ a, A, ae, AE ] };
    key <LSGT> {[ less, greater, bar, brokenbar ]};
    /* block
       comment key <AB01> {[ zzz ]}; */
};
partial xkb_symbols "type4" {
    include "latin"
    key <AD02> {[ w, W, lstroke, Lstroke ]};
};
`;

const DE = `
default
xkb_symbols "basic" {
    include "latin(type4)"
    name[Group1]="German";
    key <TLDE> {[ dead_circumflex, degree, U2032, U2033 ]}; // ′ ″
    key <AD01> {[ q, Q ]};
    include "level3(ralt_switch)"
    include "kpdl(comma)"
};
partial alphanumeric_keys
xkb_symbols "nodeadkeys" {
    include "de(basic)"
    name[Group1]="German (no dead keys)";
    key <TLDE> {[ asciicircum, degree, notsign, notsign ]};
    replace key <AC01> {[ a, A ]};
};
xkb_symbols "loop" { include "de(loop)" key <AE02> {[ 2, quotedbl ]}; };
xkb_symbols "keep" { include "de(basic)" key <AD01> {[ any, any, any, U03A9 ]}; };
xkb_symbols "aug" { key <AE02> {[ 2 ]}; augment "latin" };
xkb_symbols "plus" { include "latin+de(nodeadkeys)" };
xkb_symbols "evil" { include "../../etc/passwd" include "a b" key <AE03> {[ 3 ]}; };
`;

// Parsing a file.
const parsed = m.parseFile(LATIN);
check(() => eq(Object.keys(parsed.sections), ['basic', 'type4']));
check(() => assert.equal(parsed.defaultName, 'basic'));
check(() => eq(parsed.sections.basic.map((s) => s.key), ['AE01', 'AD01', 'AD02', 'AC01', 'LSGT']));
check(() => eq(parsed.sections.basic[3].syms, ['a', 'A', 'ae', 'AE']));
check(() => eq(parsed.sections.type4[0], { kind: 'include', spec: 'latin', mode: 'override' }));
check(() => assert.equal(m.parseFile('xkb_symbols "a" {}; default xkb_symbols "b" {};').defaultName, 'b'));
check(() => assert.equal(m.parseFile('xkb_symbols "a" {}; xkb_symbols "b" {};').defaultName, 'a'));
check(() => eq(m.parseFile('').sections, {}));
check(() => eq(m.parseFile(null).sections, {}));

// Includes and file names.
check(() => eq(m.splitInclude('latin(type4)'), { file: 'latin', section: 'type4' }));
check(() => eq(m.splitInclude('latin'), { file: 'latin', section: '' }));
check(() => eq(m.splitInclude('us(intl):2'), { file: 'us', section: 'intl' }));
check(() => assert.equal(m.isFileName('sun_vndr/de'), true));
check(() => assert.equal(m.isFileName('../x'), false));
check(() => assert.equal(m.isFileName('a b'), false));
check(() => assert.equal(m.isFileName(''), false));

// Resolving: the first round asks for the files it needs.
check(() => {
    const r = m.resolve('de(nodeadkeys)', {});
    eq(r.missing, ['de']);
    eq(r.keys, {});
});
check(() => eq(m.resolve('de(nodeadkeys)', { de: DE }).missing, ['latin']));
const files = { de: DE, latin: LATIN };
const de = m.resolve('de(nodeadkeys)', files);
check(() => eq(de.missing, []));
check(() => assert.equal(de.name, 'German (no dead keys)'));
// Later definitions win level by level; skipped files (level3, kpdl) are never asked for.
check(() => eq(de.keys.TLDE, ['asciicircum', 'degree', 'notsign', 'notsign']));
check(() => eq(de.keys.AD01, ['q', 'Q', 'at', 'Greek_OMEGA']));
check(() => eq(de.keys.AD02, ['w', 'W', 'lstroke', 'Lstroke']));
// `replace` drops the old levels.
check(() => eq(de.keys.AC01, ['a', 'A']));
check(() => assert.equal(m.resolve('de', files).name, 'German'));
check(() => eq(m.resolve('de', files).keys.TLDE, ['dead_circumflex', 'degree', 'U2032', 'U2033']));
// A self-include stops at the depth limit.
check(() => eq(m.resolve('de(loop)', files).keys.AE02, ['2', 'quotedbl']));
// "any" keeps the old level.
check(() => eq(m.resolve('de(keep)', files).keys.AD01, ['q', 'Q', 'at', 'U03A9']));
// augment only fills empty levels.
check(() => eq(m.resolve('de(aug)', files).keys.AE02, ['2']));
check(() => eq(m.resolve('de(aug)', files).keys.AE01, ['1', 'exclam', 'onesuperior', 'exclamdown']));
// "a+b" includes both.
check(() => eq(m.resolve('de(plus)', files).keys.TLDE, ['asciicircum', 'degree', 'notsign', 'notsign']));
// Bad file names are never asked for.
check(() => {
    const r = m.resolve('de(evil)', files);
    eq(r.missing, []);
    eq(r.keys, { AE03: ['3'] });
});
check(() => eq(m.resolve('../etc', files).missing, []));
check(() => eq(m.resolve('de(nosuch)', files).keys, {}));

// Key caps.
check(() => eq(m.symbolText('q'), { text: 'q', dead: false, name: 'q' }));
check(() => assert.equal(m.symbolText('adiaeresis').text, 'ä'));
check(() => assert.equal(m.symbolText('EuroSign').text, '€'));
check(() => assert.equal(m.symbolText('U2032').text, '′'));
check(() => assert.equal(m.symbolText('U1F600').text, '😀'));
check(() => assert.equal(m.symbolText('0x10000e4').text, 'ä'));
check(() => assert.equal(m.symbolText('0xe4').text, 'ä'));
check(() => eq(m.symbolText('dead_acute'), { text: '´', dead: true, name: 'dead_acute' }));
check(() => eq(m.symbolText('dead_somethingnew'), { text: '◌', dead: true, name: 'dead_somethingnew' }));
check(() => assert.equal(m.symbolText('space').text, '␣'));
check(() => assert.equal(m.symbolText('ISO_Level3_Shift').text, 'AltGr'));
check(() => assert.equal(m.symbolText('NoSymbol').text, ''));
check(() => assert.equal(m.symbolText('').text, ''));
check(() => assert.equal(m.symbolText('U200E').text, ''));
check(() => assert.equal(m.symbolText('U0007').text, ''));
check(() => assert.equal(m.symbolText('Hyper_L').text, ''));
check(() => assert.equal(m.symbolText('Greek_OMEGA').text, 'Ω'));
check(() => assert.equal(k.codepointOf('nope'), -1));
check(() => assert.equal(k.codepointOf('ssharp'), 0xdf));

// The picture.
const iso = m.rows(de.keys, 'iso');
const ansi = m.rows(de.keys, 'ansi');
check(() => assert.equal(iso.length, 5));
check(() => assert.ok(iso[3].some((key) => key.id === 'LSGT')));
check(() => assert.ok(!ansi[3].some((key) => key.id === 'LSGT')));
check(() => {
    // Every row of both forms is 15 units wide.
    for (const form of [iso, ansi])
        for (const row of form)
            assert.equal(row.reduce((sum, key) => sum + key.width, 0), 15, row.map((key) => key.id).join());
});
check(() => {
    const q = iso[1].find((key) => key.id === 'AD01');
    eq(q.levels.map((l) => l.text), ['q', 'Q', '@', 'Ω']);
    assert.equal(q.special, false);
});
check(() => eq(iso[0][0].levels.map((l) => l.text), ['^', '°', '¬', '¬']));
check(() => assert.equal(iso[4].find((key) => key.id === 'SPCE').special, true));
// The wide ANSI backslash key is a character key, not a modifier.
check(() => {
    const bksl = ansi[1].find((key) => key.id === 'BKSL');
    assert.equal(bksl.special, false);
    assert.equal(bksl.width, 1.5);
    assert.equal(bksl.levels.length, 4);
});
check(() => assert.equal(iso[2].find((key) => key.id === 'BKSL').special, false));
check(() => assert.equal(m.isCaseOnly(iso[1][1].levels), true));
check(() => assert.equal(m.isCaseOnly([{ text: '1' }, { text: '!' }]), false));
check(() => assert.equal(m.isCaseOnly([{ text: 'ä' }, { text: 'Ä' }]), true));
check(() => assert.equal(m.isCaseOnly([]), false));
check(() => eq(m.deadKeys(m.resolve('de', files).keys), [{ key: 'TLDE', level: 0, name: 'dead_circumflex', text: '^' }]));
check(() => eq(m.deadKeys(de.keys), []));
check(() => assert.equal(m.typedCount(de.keys, 0), 6));
check(() => assert.equal(m.defaultForm('us(intl)'), 'ansi'));
check(() => assert.equal(m.defaultForm('de'), 'iso'));

// The real files, when this computer has them.
const DIR = '/usr/share/X11/xkb/symbols/';
if (fs.existsSync(DIR + 'us')) {
    const real = {};
    const resolveReal = (spec) => {
        let r;
        for (let round = 0; round < 12; round++) {
            r = m.resolve(spec, real);
            if (r.missing.length === 0) break;
            for (const f of r.missing) real[f] = fs.existsSync(DIR + f) ? fs.readFileSync(DIR + f, 'utf8') : '';
        }
        return r;
    };
    const text = (r, id, level) => m.symbolText((r.keys[id] || [])[level]).text;
    check(() => { const r = resolveReal('us'); assert.equal(text(r, 'AD01', 0), 'q'); assert.equal(text(r, 'AE01', 1), '!'); });
    check(() => { const r = resolveReal('de'); assert.equal(text(r, 'AD06', 0), 'z'); assert.equal(text(r, 'AC10', 0), 'ö'); assert.equal(r.name, 'German'); });
    check(() => { const r = resolveReal('de(nodeadkeys)'); assert.equal(m.deadKeys(r.keys).length, 0); });
    check(() => { const r = resolveReal('us(intl)'); assert.ok(m.deadKeys(r.keys).length > 3); });
    check(() => { const r = resolveReal('fr'); assert.equal(text(r, 'AD01', 0), 'a'); });
    check(() => { const r = resolveReal('ru'); assert.equal(text(r, 'AD01', 0), 'й'); });
    check(() => { const r = resolveReal('gr'); assert.equal(text(r, 'AD01', 0), ';'); assert.equal(text(r, 'AD01', 2), '·'); });
    check(() => { const r = resolveReal('ara'); assert.ok(m.typedCount(r.keys, 0) > 40); });
    check(() => { const r = resolveReal('id'); assert.ok(m.typedCount(r.keys, 0) > 40); });
}

console.log(`ok   xkb-symbols: ${cases} cases`);
