#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const load = require('./_load.cjs');

const m = load('components/data/XkbRegistry.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
const eq = (a, b) => assert.deepEqual(plain(a), plain(b));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const XML = `<?xml version="1.0"?>
<xkbConfigRegistry version="1.1">
  <modelList><model><configItem><name>pc105</name></configItem></model></modelList>
  <layoutList>
    <layout>
      <configItem>
        <name>us</name>
        <shortDescription>en</shortDescription>
        <description>English (US)</description>
        <languageList><iso639Id>eng</iso639Id></languageList>
      </configItem>
      <variantList>
        <variant><configItem><name>intl</name><description>English (US, intl., with dead keys)</description></configItem></variant>
        <variant><configItem popularity="exotic"><name>chr</name><description>Cherokee</description>
          <languageList><iso639Id>chr</iso639Id></languageList></configItem></variant>
      </variantList>
    </layout>
    <layout>
      <configItem>
        <name>de</name>
        <shortDescription>de</shortDescription>
        <description>German</description>
        <languageList><iso639Id>deu</iso639Id></languageList>
      </configItem>
      <variantList>
        <variant><configItem><name>nodeadkeys</name><description>German (no dead keys)</description></configItem></variant>
      </variantList>
    </layout>
    <layout>
      <configItem>
        <name>ch</name>
        <description>German (Switzerland) &amp; more</description>
        <languageList><iso639Id>deu</iso639Id><iso639Id>gsw</iso639Id></languageList>
      </configItem>
    </layout>
    <layout><configItem><name>bad name</name><description>Broken</description></configItem></layout>
    <layout><configItem popularity="exotic"><name>xx</name><description>Zzz exotic</description></configItem></layout>
  </layoutList>
  <optionList><group><configItem><name>grp</name></configItem></group></optionList>
</xkbConfigRegistry>`;

const layouts = m.parse(XML);

// Layouts, sorted by label; invalid names skipped; entities decoded.
check(() => eq(layouts.map((l) => l.code), ['us', 'de', 'ch', 'xx']));
check(() => assert.equal(layouts[2].label, 'German (Switzerland) & more'));
check(() => eq(plain(layouts[0].variants.map((v) => v.name)), ['intl', 'chr']));
check(() => assert.equal(layouts[0].variants[1].exotic, true));
check(() => assert.equal(layouts[3].exotic, true));
check(() => assert.equal(layouts[0].short, 'en'));
check(() => assert.equal(layouts[2].short, 'ch'));
// Variant languages are their own; layouts' are inherited when the variant has none.
check(() => eq(plain(layouts[0].variants[1].languages), ['chr']));
check(() => eq(plain(layouts[0].variants[0].languages), []));
// Nothing to parse.
check(() => eq(plain(m.parse('')), []));
check(() => eq(plain(m.parse(null)), []));
check(() => eq(plain(m.parse('<layoutList>')), []));

// Specs.
check(() => eq(plain(m.splitSpec('de(nodeadkeys)')), { layout: 'de', variant: 'nodeadkeys' }));
check(() => eq(plain(m.splitSpec(' us ')), { layout: 'us', variant: '' }));
check(() => eq(plain(m.splitSpec('de(no dead)')), { layout: '', variant: '' }));
check(() => eq(plain(m.splitSpec('de;rm')), { layout: '', variant: '' }));
check(() => assert.equal(m.joinSpec('de', 'nodeadkeys'), 'de(nodeadkeys)'));
check(() => assert.equal(m.joinSpec('de', ''), 'de'));
check(() => assert.equal(m.specLabel(layouts, 'de(nodeadkeys)'), 'German (no dead keys)'));
check(() => assert.equal(m.specLabel(layouts, 'de'), 'German'));
check(() => assert.equal(m.specLabel(layouts, 'de(bogus)'), 'German (bogus)'));
check(() => assert.equal(m.specLabel(layouts, 'zz(q)'), 'zz (q)'));

// Languages.
check(() => assert.equal(m.languageName('deu'), 'German'));
check(() => assert.equal(m.languageName('de'), 'German'));
check(() => assert.equal(m.languageName('id'), 'Indonesian'));
check(() => assert.equal(m.languageName('qqq'), ''));
// Every two-letter code is unique.
check(() => {
    const seen = {};
    for (const [k, [two]] of Object.entries(m.LANGUAGES)) {
        assert.match(k, /^[a-z]{3}$/);
        if (two === '') continue;
        assert.match(two, /^[a-z]{2}$/);
        assert.equal(seen[two], undefined, two);
        seen[two] = k;
    }
});

// Entries and search.
const list = m.entries(layouts);
check(() => assert.equal(list.length, 4 + 3));
check(() => eq(plain(list[1]), { spec: 'us(intl)', label: 'English (US, intl., with dead keys)', layout: 'us', variant: 'intl', languages: ['English'], exotic: false }));
check(() => eq(plain(list[2].languages), ['Cherokee']));
// The "custom" placeholder is not offered.
check(() => assert.equal(m.entries([{ code: 'custom', label: 'A user-defined custom Layout', short: 'cus', languages: [], exotic: false, variants: [] }]).length, 0));
// Empty query: plain, non-exotic layouts.
check(() => eq(m.search(list, '').map((e) => e.spec), ['ch', 'us', 'de'].sort((a, b) => list.find((e) => e.spec === a).label.localeCompare(list.find((e) => e.spec === b).label))));
check(() => eq(m.search(list, 'german').map((e) => e.spec), ['de', 'ch', 'de(nodeadkeys)']));
check(() => eq(m.search(list, 'GERMAN dead').map((e) => e.spec), ['de(nodeadkeys)']));
check(() => eq(m.search(list, 'english').map((e) => e.spec), ['us', 'us(intl)']));
check(() => eq(m.search(list, 'cherokee').map((e) => e.spec), ['us(chr)']));
check(() => eq(m.search(list, 'swiss').map((e) => e.spec), ['ch']));
check(() => eq(m.search(list, 'zzz').map((e) => e.spec), ['xx']));
check(() => assert.equal(m.search(list, 'e', 2).length, 2));
check(() => eq(m.search(null, 'x'), []));
check(() => eq(m.variantsOf(list, 'de').map((e) => e.spec), ['de', 'de(nodeadkeys)']));


// Hyprland option strings <-> specs.
check(() => eq(m.specsFromOptions('us,de', ',nodeadkeys'), ['us', 'de(nodeadkeys)']));
check(() => eq(m.specsFromOptions('us, DE ', ''), ['us', 'de']));
check(() => eq(m.specsFromOptions('us,de;x,fr', 'a,b,c d'), ['us(a)', 'fr']));
check(() => eq(m.specsFromOptions('', ''), []));
check(() => eq(m.optionsFromSpecs(['us', 'de(nodeadkeys)']), { layout: 'us,de', variant: ',nodeadkeys' }));
check(() => eq(m.optionsFromSpecs(['us', 'de']), { layout: 'us,de', variant: '' }));
check(() => eq(m.optionsFromSpecs(['us', 'bad spec', 'fr(oss)']), { layout: 'us,fr', variant: ',oss' }));
check(() => eq(m.specsFromOptions(m.optionsFromSpecs(['de(nodeadkeys)', 'us(intl)']).layout, m.optionsFromSpecs(['de(nodeadkeys)', 'us(intl)']).variant), ['de(nodeadkeys)', 'us(intl)']));
// The active keymap's name -> which configured spec it is.
check(() => assert.equal(m.indexForKeymap(layouts, ['us', 'de(nodeadkeys)', 'de'], 'German (no dead keys)'), 1));
check(() => assert.equal(m.indexForKeymap(layouts, ['us', 'de(nodeadkeys)', 'de'], 'German'), 2));
check(() => assert.equal(m.indexForKeymap(layouts, ['us'], 'German'), -1));
check(() => assert.equal(m.indexForKeymap(layouts, ['us'], ''), -1));
check(() => assert.equal(m.shortCode(layouts, 'de(nodeadkeys)'), 'DE'));
check(() => assert.equal(m.shortCode(layouts, 'us'), 'EN'));
check(() => assert.equal(m.shortCode(layouts, 'zz'), ''));
check(() => assert.equal(m.specForKeymap(layouts, 'English (US, intl., with dead keys)'), 'us(intl)'));
check(() => assert.equal(m.specForKeymap(layouts, 'German'), 'de'));
check(() => assert.equal(m.specForKeymap(layouts, 'Klingon'), ''));

// The real file, when this computer has it.
const REAL = '/usr/share/X11/xkb/rules/evdev.xml';
if (fs.existsSync(REAL)) {
    const real = m.parse(fs.readFileSync(REAL, 'utf8'));
    check(() => assert.ok(real.length > 50, String(real.length)));
    check(() => {
        const us = m.find(real, 'us');
        assert.ok(us && us.label.startsWith('English'));
        assert.ok(us.variants.some((v) => v.name === 'intl'));
    });
    check(() => assert.ok(m.find(real, 'id'), 'Indonesian layout'));
    check(() => {
        const all = m.entries(real);
        assert.ok(all.length > 300);
        for (const e of all) assert.ok(m.splitSpec(e.spec).layout === e.layout, e.spec);
        assert.ok(!all.some((e) => e.layout === 'custom'));
    });
    check(() => assert.ok(m.search(m.entries(real), 'indonesian').length >= 1));
}

console.log(`ok   xkb-registry: ${cases} cases`);
