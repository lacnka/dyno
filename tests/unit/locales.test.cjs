#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/Locales.js', { XkbRegistry: 'components/data/XkbRegistry.js' });
const plain = (value) => JSON.parse(JSON.stringify(value));
const eq = (a, b) => assert.deepEqual(plain(a), plain(b));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// Locale names.
for (const ok of ['C', 'POSIX', 'C.UTF-8', 'en_US.UTF-8', 'de_DE', 'id_ID.UTF-8', 'sr_RS@latin', 'ast_ES.UTF-8', 'es_419.UTF-8', 'de_DE.UTF-8@euro', 'en'])
    check(() => assert.equal(m.isLocaleName(ok), true, ok));
for (const bad of ['', 'en_us', 'EN_US', 'en_US.UTF-8; rm', 'de DE', '../x', 'en_US.UTF-8\nLC_ALL=x', 'a'.repeat(40)])
    check(() => assert.equal(m.isLocaleName(bad), false, bad));

check(() => eq(m.parts('de_DE.UTF-8@euro'), { language: 'de', territory: 'DE', codeset: 'UTF-8', modifier: 'euro' }));
check(() => eq(m.parts('id'), { language: 'id', territory: '', codeset: '', modifier: '' }));
check(() => eq(m.parts(''), { language: '', territory: '', codeset: '', modifier: '' }));
check(() => assert.equal(m.languageLabel('id_ID.UTF-8'), 'Indonesian'));
check(() => assert.equal(m.languageLabel('C.UTF-8'), 'Computer default (C)'));
check(() => assert.equal(m.languageLabel('xx_YY'), 'xx'));

// localectl status.
const STATUS = `System Locale: LANG=en_US.UTF-8
                LC_TIME=en_GB.UTF-8
                LC_PAPER=id_ID.UTF-8
    VC Keymap: us
   X11 Layout: us,de
`;
check(() => eq(m.parseStatus(STATUS), { LANG: 'en_US.UTF-8', LC_TIME: 'en_GB.UTF-8', LC_PAPER: 'id_ID.UTF-8', keymap: 'us', x11Layout: 'us,de' }));
check(() => eq(m.parseStatus('System Locale: n/a\n    VC Keymap: n/a\n'), { keymap: 'n/a' }));
check(() => eq(m.parseStatus('   System Locale: LANG=C.UTF-8\n       VC Keymap: (unset)\n'), { LANG: 'C.UTF-8', keymap: '(unset)' }));
check(() => eq(m.parseStatus('System Locale: LANG=en_US.UTF-8\n  FOO=bar\n'), { LANG: 'en_US.UTF-8' }));
check(() => eq(m.parseStatus(''), {}));

// list-locales.
check(() => eq(m.parseList('C.UTF-8\nen_US.UTF-8\nde_DE.UTF-8\n\nen_US.UTF-8\nbad name\n'), ['C.UTF-8', 'de_DE.UTF-8', 'en_US.UTF-8']));
check(() => eq(m.options(['id_ID.UTF-8', 'de_DE.UTF-8', 'de_AT.ISO-8859-1', 'sr_RS@latin']).map((o) => o.label),
    ['German (AT, ISO-8859-1)', 'German (DE)', 'Indonesian (ID)', 'Serbian (RS, latin)']));
check(() => eq(m.options([]), []));

// set-locale arguments: the whole set, in a fixed order.
const current = { LANG: 'en_US.UTF-8', LC_TIME: 'en_GB.UTF-8', keymap: 'us' };
check(() => eq(m.setLocaleArgs(current, { LANG: 'id_ID.UTF-8' }), ['LANG=id_ID.UTF-8', 'LC_TIME=en_GB.UTF-8']));
check(() => eq(m.setLocaleArgs(current, { LC_TIME: '' }), ['LANG=en_US.UTF-8']));
check(() => eq(m.setLocaleArgs(current, { LC_PAPER: 'de_DE.UTF-8', LC_NUMERIC: 'de_DE.UTF-8' }), ['LANG=en_US.UTF-8', 'LC_NUMERIC=de_DE.UTF-8', 'LC_TIME=en_GB.UTF-8', 'LC_PAPER=de_DE.UTF-8']));
check(() => assert.equal(m.setLocaleArgs(current, { LANG: 'en_US.UTF-8; reboot' }), null));
check(() => assert.equal(m.setLocaleArgs(current, { LC_ALL: 'C' }), null));
check(() => assert.equal(m.setLocaleArgs(current, { LANG: '' }), null));
check(() => assert.equal(m.setLocaleArgs({}, {}), null));
check(() => eq(m.setLocaleArgs({ LANG: 'C' }, { LANGUAGE: 'id:en' }), ['LANG=C', 'LANGUAGE=id:en']));
check(() => assert.equal(m.setLocaleArgs({ LANG: 'C' }, { LANGUAGE: 'id en' }), null));
check(() => eq(m.FORMAT_KEYS, ['LC_TIME', 'LC_NUMERIC', 'LC_MONETARY', 'LC_MEASUREMENT', 'LC_PAPER']));

// Errors in plain words.
check(() => assert.match(m.errorMessage('Failed to issue method call: Interactive authentication required.'), /polkit agent/));
check(() => assert.match(m.errorMessage('Failed to connect to bus: No such file or directory'), /systemd-localed/));
check(() => assert.equal(m.errorMessage('weird\nsecond line'), 'weird'));
check(() => assert.equal(m.errorMessage(''), 'Unable to change the system language.'));

// Dictionaries.
const dicts = m.parseDictionaries('en_US.dic\nen_US.aff\nde_DE_frami.dic\nid_ID.dic\nhyph_de.dic\nen_US.dic\nREADME\nth.dic\n');
check(() => eq(dicts.map((d) => d.file), ['en_US', 'de_DE_frami', 'id_ID', 'th']));
check(() => eq(dicts.map((d) => d.label), ['English (US)', 'German (DE)', 'Indonesian (ID)', 'Thai']));
check(() => eq(m.parseDictionaries(''), []));
check(() => eq(m.languagesWithoutDictionary(['English', 'Indonesian', 'Arabic', 'Arabic', ''], dicts), ['Arabic']));
check(() => eq(m.languagesWithoutDictionary(['English'], []), ['English']));

console.log(`ok   locales: ${cases} cases`);
