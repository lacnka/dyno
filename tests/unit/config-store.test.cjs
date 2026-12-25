#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const store = load('components/data/ConfigStore.js');
const { SCHEMA } = load('components/data/ConfigSchema.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// Schema sanity
check(() => assert.equal(new Set(SCHEMA.map((e) => e.k)).size, SCHEMA.length));      // unique keys
check(() => SCHEMA.forEach((e) => assert.ok(['bool', 'int', 'real', 'string'].includes(e.t), e.k)));
check(() => SCHEMA.forEach((e) => {                                                     // defaults satisfy their own rules
    const r = store.validate(SCHEMA, { [e.k]: e.d });
    assert.deepEqual(plain(r.problems), [], e.k);
    assert.deepEqual(plain(r.values), { [e.k]: e.d });
}));
check(() => assert.equal(Object.keys(store.defaults(SCHEMA)).length, SCHEMA.length));

// Migration
check(() => {
    const r = store.migrate({ a: 1 }, 1);
    assert.equal(r.from, 1); assert.equal(r.to, store.SCHEMA_VERSION); assert.equal(r.applied, store.SCHEMA_VERSION - 1);
});
check(() => assert.equal(store.migrate({}, store.SCHEMA_VERSION).applied, 0));
// 2 -> 3: the old default edge inset (4) is raised to the new default (8); a chosen value stays.
check(() => assert.equal(store.migrate({ hoverContentVerticalInset: 4 }, 2).values.hoverContentVerticalInset, 8));
check(() => assert.equal(store.migrate({ hoverContentVerticalInset: 9 }, 2).values.hoverContentVerticalInset, 9));
check(() => assert.equal(store.migrate({ hoverContentVerticalInset: 4 }, 3).values.hoverContentVerticalInset, 4));   // already current: untouched
check(() => assert.equal('hoverContentVerticalInset' in store.migrate({}, 2).values, false));                       // absent stays absent
// 3 -> 4 (R70): the old default shadow colour becomes the theme's; a colour written by hand stays.
check(() => assert.equal(store.migrate({ shadowColor: '#000000' }, 3).values.shadowColor, 'theme~70'));
check(() => assert.equal(store.migrate({ shadowColor: '#80000000' }, 3).values.shadowColor, 'theme~70'));
check(() => assert.equal(store.migrate({ shadowColor: '#FF0000' }, 3).values.shadowColor, '#FF0000'));
check(() => assert.equal(store.migrate({ shadowColor: '#80FF0000' }, 3).values.shadowColor, '#FF0000'));
check(() => assert.equal(store.migrate({ shadowColor: '#000000' }, 4).values.shadowColor, '#000000'));                 // black chosen in 1.3
check(() => assert.deepEqual(plain(store.migrate({ topOffset: 9 }, 3).values), { topOffset: 9 }));
// The schema's pattern and ThemeTints read the same texts.
const tints = load('components/theme/ThemeTints.js');
const pattern = new RegExp(SCHEMA.find((e) => e.k === 'shadowColor').pattern);
for (const base of ['#a1B2c3', 'black', 'white', ...tints.THEME_COLOURS.map((c) => c.id)])
    for (const tail of ['', '~0', '~70', '~100'])
        check(() => assert.ok(pattern.test(base + tail) && tints.parseSpec(base + tail) !== null, base + tail));
for (const bad of ['pink', '#12', 'theme~101', 'theme-', 'dynoshell', 'theme/50', '#80FF0000'])
    check(() => assert.equal(store.validate(SCHEMA, { shadowColor: bad }).values.shadowColor, 'theme~70', bad));
check(() => assert.equal(store.migrate({}, 'junk').from, 1));
check(() => {
    const steps = { 1: (v) => ({ ...v, renamed: v.old, old: undefined }), 2: (v) => ({ ...v, two: true }) };
    const r = store.migrate({ old: 5 }, 1, steps, 3);
    assert.equal(r.to, 3); assert.equal(r.values.renamed, 5); assert.equal(r.values.two, true);
});
check(() => assert.equal(store.migrate({}, 1, {}, 5).to, 1));                            // missing step stops safely

// Validation
check(() => {
    const r = store.validate(SCHEMA, { topOffset: 500, motionSpeed: 'fast', appearanceMode: 'blue', dndScheduleStart: '25:99', shadowEnabled: 'yes', bogus: 1 });
    assert.equal(r.values.topOffset, 48);
    assert.equal(r.values.motionSpeed, 1.15);
    assert.equal(r.values.appearanceMode, 'dark');
    assert.equal(r.values.dndScheduleStart, '22:00');
    assert.equal(r.values.shadowEnabled, true);
    assert.ok(!('bogus' in r.values));
    assert.equal(r.problems.length, 6);
});
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15.7 }).values.topOffset, 16));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: NaN }).values.topOffset, 15));
check(() => assert.deepEqual(plain(store.validate(SCHEMA, { schemaVersion: 2 })), { values: {}, problems: [] }));
check(() => assert.equal(store.validate(SCHEMA, { weatherCountryCode: '' }).problems.length, 0));
check(() => assert.equal(store.validate(SCHEMA, { weatherCountryCode: 'IDN' }).problems.length, 1));
check(() => assert.equal(store.validate(SCHEMA, { shadowColor: '#12345' }).problems.length, 1));
check(() => assert.deepEqual(plain(store.changedValues({ a: 1, b: 2 }, { a: 1, b: 3, c: 4 })), { b: 3, c: 4 }));

// Export / import
check(() => {
    const text = store.exportText({ topOffset: 20, junk: 1 }, SCHEMA);
    const parsed = JSON.parse(text);
    assert.equal(parsed.format, 'dynoshell-settings'); assert.equal(parsed.schemaVersion, store.SCHEMA_VERSION);
    assert.deepEqual(parsed.values, { topOffset: 20 });
    const back = store.importText(text, SCHEMA);
    assert.equal(back.ok, true); assert.equal(back.values.topOffset, 20); assert.equal(back.problems.length, 0);
});
check(() => assert.equal(store.importText('nope', SCHEMA).ok, false));
check(() => assert.equal(store.importText('[1]', SCHEMA).ok, false));
check(() => assert.equal(store.importText('{"format":"other","values":{}}', SCHEMA).ok, false));
check(() => assert.match(store.importText(JSON.stringify({ format: 'dynoshell-settings', schemaVersion: 99, values: {} }), SCHEMA).error, /newer/));
check(() => {                                                                           // bare adapter file (version 1)
    const r = store.importText('{"schemaVersion":1,"topOffset":9,"accentThemeId":"amber"}', SCHEMA);
    assert.equal(r.ok, true); assert.equal(r.migratedFrom, 1); assert.equal(r.values.topOffset, 9);
});
check(() => assert.equal(store.importText('{"topOffset":9999}', SCHEMA).values.topOffset, 48));

// Profiles
check(() => {
    let text = '{}';
    const saved = store.saveProfile(text, ' Work ', { topOffset: 20, weatherLocationName: 'Oslo', osLogoId: 'arch', junk: 1 }, SCHEMA);
    assert.equal(saved.ok, true);
    const profiles = JSON.parse(saved.text);
    assert.deepEqual(Object.keys(profiles), ['Work']);
    assert.deepEqual(profiles.Work, { schemaVersion: store.SCHEMA_VERSION, values: { topOffset: 20 } });                                // personal values and junk excluded
    text = saved.text;
    assert.deepEqual(plain(store.profileNames(store.saveProfile(text, 'alpha', {}, SCHEMA).text)), ['alpha', 'Work']);
    assert.equal(store.profileForApply(text, 'Work', SCHEMA).values.topOffset, 20);
    assert.equal(store.profileForApply(text, 'Nope', SCHEMA).ok, false);
    assert.equal(store.parseProfiles(store.deleteProfile(text, 'Work')).Work, undefined);
});
check(() => assert.equal(store.saveProfile('{}', '', {}, SCHEMA).ok, false));
// R53: profiles never carry the safety settings (lock, idle, power), also
// from a profile saved before they were excluded.
check(() => {
    const saved = store.saveProfile('{}', 'Look', { topOffset: 20, lockScreenEnabled: false, idleLockMinutes: 0, idleSleepMinutes: 5, powerSaverBelow: 20, lockBeforeSleep: true }, SCHEMA);
    assert.deepEqual(JSON.parse(saved.text).Look.values, { topOffset: 20 });
});
check(() => {
    const old = '{"Old":{"schemaVersion":1,"values":{"topOffset":20,"lockScreenEnabled":false,"idleSleepOnBatteryOnly":false}}}';
    assert.deepEqual(plain(store.profileForApply(old, 'Old', SCHEMA).values), { topOffset: 20 });
});
// R75: nor habits: an old "look" switched the recording of copied items on again.
check(() => {
    const habits = { clipboardRecordingEnabled: true, updateChannel: 'main', worldClocksJson: '["Europe/Paris"]', soundQuietHours: true, dndScheduleEnabled: true, nightLightEnabled: true, batteryLowNotice: true };
    assert.deepEqual(JSON.parse(store.saveProfile('{}', 'Look', { ...habits, topOffset: 20, wallpaperPath: '/a.png', soundPack: 'glass' }, SCHEMA).text).Look.values, { soundPack: 'glass', topOffset: 20, wallpaperPath: '/a.png' });
    assert.deepEqual(plain(store.profileForApply(JSON.stringify({ Old: { schemaVersion: 1, values: { ...habits, topOffset: 20 } } }), 'Old', SCHEMA).values), { topOffset: 20 });
});
// R53: a profile that would make the stored text too long is refused and the
// existing profiles are kept (over the limit they would all be dropped on load).
check(() => {
    const limit = SCHEMA.find((e) => e.k === 'profilesJson').maxLength;
    let text = '{}';
    let refused = null;
    for (let i = 0; i < 400 && !refused; i++) {
        const r = store.saveProfile(text, 'p' + i, { iconOverridesJson: 'x'.repeat(1000), topOffset: 20 }, SCHEMA);
        if (r.ok) { assert.ok(r.text.length <= limit); text = r.text; } else refused = r;
    }
    assert.ok(refused, 'a save was refused before the limit');
    assert.equal(refused.text, text);
    assert.match(refused.error, /Delete one/);
    assert.ok(store.validate(SCHEMA, { profilesJson: text }).problems.length === 0);
});
check(() => assert.equal(store.saveProfile('{}', 'x'.repeat(33), {}, SCHEMA).ok, false));
check(() => assert.deepEqual(plain(store.parseProfiles('garbage')), {}));
check(() => assert.deepEqual(plain(store.parseProfiles('[1]')), {}));
check(() => assert.deepEqual(plain(store.parseProfiles('{"ok":{},"bad":5}')), { ok: {} }));
check(() => assert.equal(store.profileForApply('{"p":{"topOffset":1}}', 'p', SCHEMA).values.topOffset, 8));   // clamped on apply

// Profiles: versioned, legacy flat format, hostile names
check(() => assert.equal(store.profileForApply('{"old":{"topOffset":9}}', 'old', SCHEMA).values.topOffset, 9));          // legacy flat profile
check(() => assert.equal(store.profileForApply('{"p":{"schemaVersion":99,"values":{}}}', 'p', SCHEMA).ok, false));       // saved by a newer build
check(() => assert.match(store.profileForApply('{"p":{"schemaVersion":99,"values":{}}}', 'p', SCHEMA).error, /newer/));
check(() => {                                                                                                          // old profile runs through migrations
    const seen = [];
    const migrations = { 1: (v) => { seen.push('1->2'); return v; } };
    store.profileForApply('{"old":{"topOffset":9}}', 'old', SCHEMA, migrations);
    assert.deepEqual(seen, ['1->2']);
});
for (const name of ['constructor', 'toString', '__proto__', 'hasOwnProperty']) {
    check(() => {
        assert.equal(store.profileForApply('{}', name, SCHEMA).ok, false, name);                       // not found, not an inherited function
        const saved = store.saveProfile('{}', name, { topOffset: 20 }, SCHEMA);
        assert.equal(saved.ok, true, name);
        assert.deepEqual(plain(store.profileNames(saved.text)), [name], name);
        assert.equal(store.profileForApply(saved.text, name, SCHEMA).values.topOffset, 20, name);
        assert.deepEqual(plain(store.profileNames(store.deleteProfile(saved.text, name))), [], name);
    });
}
check(() => assert.deepEqual(plain(store.profileNames('{"__proto__":{"a":1}}')), ['__proto__']));

// Clock separator: a settings file written before it existed stays valid and gets the default dot;
// a wrong value falls back to the dot instead of reaching a date format.
check(() => assert.equal(store.defaults(SCHEMA).clockSeparator, '.'));
check(() => assert.deepEqual(plain(store.validate(SCHEMA, { topOffset: 15, appearanceMode: 'dark' }).problems), []));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15 }).values.clockSeparator, undefined));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: ':' }).values.clockSeparator, ':'));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: '.' }).values.clockSeparator, '.'));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: 'x' }).values.clockSeparator, '.'));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: 5 }).values.clockSeparator, '.'));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: "HH'" }).values.clockSeparator, '.'));
// It is part of a profile (it is an appearance choice).
// Keyboard, mouse and touchpad options (R26): an older file has none, a bad value is replaced,
// and they stay on this computer (never in a profile).
check(() => assert.equal(store.defaults(SCHEMA).inputOptionsJson, '{}'));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15 }).values.inputOptionsJson, undefined));
check(() => assert.equal(store.validate(SCHEMA, { inputOptionsJson: '{"repeatRate":30}' }).values.inputOptionsJson, '{"repeatRate":30}'));
check(() => assert.equal(store.validate(SCHEMA, { inputOptionsJson: 5 }).values.inputOptionsJson, '{}'));
check(() => assert.equal(store.validate(SCHEMA, { inputOptionsJson: 'x'.repeat(140000) }).values.inputOptionsJson, '{}'));
check(() => assert.equal(store.profileValues({ inputOptionsJson: '{"repeatRate":30}', topOffset: 9 }, SCHEMA).inputOptionsJson, undefined));
check(() => assert.equal(store.profileValues({ clockSeparator: ':', topOffset: 9 }, SCHEMA).clockSeparator, ':'));
// R53: the stored limit holds the largest text InputSettings accepts, so a full
// set of window rules is never thrown away on the next load.
check(() => assert.ok(SCHEMA.find((e) => e.k === 'inputOptionsJson').maxLength >= load('components/data/InputSettings.js').MAX_JSON));

// Lock screen (R33): on by default; a file that stored a choice keeps it, a bad value gets the default.
check(() => assert.equal(store.defaults(SCHEMA).lockScreenEnabled, true));
check(() => assert.equal(store.validate(SCHEMA, { lockScreenEnabled: false }).values.lockScreenEnabled, false));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15 }).values.lockScreenEnabled, undefined));   // absent: shell default
check(() => assert.equal(store.validate(SCHEMA, { lockScreenEnabled: 'yes' }).values.lockScreenEnabled, true));

// R53: Accessibility text and alert options, typing test results.
check(() => assert.equal(store.validate(SCHEMA, { textScale: 2 }).values.textScale, 1.3));
check(() => assert.equal(store.validate(SCHEMA, { textScale: 0.5 }).values.textScale, 1));
check(() => assert.equal(store.validate(SCHEMA, { boldText: true }).values.boldText, true));
check(() => assert.equal(store.validate(SCHEMA, { visualAlert: true }).values.visualAlert, true));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15 }).values.typingResultsJson, undefined));
check(() => assert.equal(store.validate(SCHEMA, { typingResultsJson: '[{"wpm":40,"accuracy":97}]' }).values.typingResultsJson, '[{"wpm":40,"accuracy":97}]'));
check(() => assert.equal(store.validate(SCHEMA, { typingResultsJson: 'x'.repeat(5000) }).values.typingResultsJson, '[]'));

// R54: updates. Stable and daily checks by default; a bad value gets the default.
check(() => assert.equal(store.defaults(SCHEMA).updateChannel, 'stable'));
check(() => assert.equal(store.defaults(SCHEMA).updateAutoCheck, true));
check(() => assert.equal(store.validate(SCHEMA, { updateChannel: 'main' }).values.updateChannel, 'main'));
check(() => assert.equal(store.validate(SCHEMA, { updateChannel: 'nightly' }).values.updateChannel, 'stable'));
check(() => assert.equal(store.validate(SCHEMA, { updateAutoCheck: false }).values.updateAutoCheck, false));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15 }).values.updateChannel, undefined));
check(() => {
    // Twenty results with the largest numbers still fit the limit.
    const t = load('components/data/TypingTest.js');
    let text = '[]';
    for (let i = 0; i < 25; i++) text = t.withResult(text, { wpm: 400, accuracy: 100, seconds: 60 }, 99999999999999);
    assert.equal(t.parseResults(text).length, 20);
    assert.ok(text.length <= SCHEMA.find((e) => e.k === 'typingResultsJson').maxLength);
});

// R67: a profile never carries the user's own data. Saving "Work", then "Home", then applying "Work" keeps both
// profiles and today's alarms (it used to write back the profile list as it was when "Work" was saved: empty).
(() => {
    const now = { topOffset: 9, profilesJson: '{}', alarmsJson: '[{"id":"a1","time":"07:00"}]', typingResultsJson: '[]' };
    let text = store.saveProfile('{}', 'Work', now, SCHEMA).text;
    now.profilesJson = text;
    text = store.saveProfile(text, 'Home', now, SCHEMA).text;
    const saved = JSON.parse(text).Work.values;
    for (const key of ['profilesJson', 'alarmsJson', 'typingResultsJson', 'powerSaverPrevious'])
        check(() => assert.equal(saved[key], undefined, `a profile does not save ${key}`));
    const old = JSON.stringify({ Work: { schemaVersion: store.SCHEMA_VERSION, values: { topOffset: 9, profilesJson: '{}', alarmsJson: '[]' } } });
    const applied = store.profileForApply(old, 'Work', SCHEMA);
    check(() => assert.equal(applied.ok, true));
    check(() => assert.equal(applied.values.profilesJson, undefined, 'an old profile does not wipe the profile list'));
    check(() => assert.equal(applied.values.alarmsJson, undefined, 'an old profile does not roll back alarms'));
    check(() => assert.equal(applied.values.topOffset, 9, 'its look still applies'));
    check(() => assert.deepEqual(plain(store.USER_DATA), ['profilesJson', 'alarmsJson', 'typingResultsJson', 'powerSaverPrevious']));
})();

// A damaged settings file must never be taken for an empty one (R75).
for (const [text, wrong] of [['', false], ['  \n', false], [undefined, false], ['{}', false], ['{"a":1}', false],
                             ['{"a":1', true], ['{ "schemaVersion": 2, "soundVolume": 12,', true], ['[]', true], ['null', true], ['7', true], ['settings', true]])
    check(() => assert.equal(store.settingsProblem(text) !== '', wrong, JSON.stringify(text)));

console.log(`ConfigStore tests passed (${cases} cases).`);
