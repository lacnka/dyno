#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/Ringtones.js');
let count = 0;
const ok = (cond, msg) => { assert.ok(cond, msg); count += 1; };
const plain = (v) => JSON.parse(JSON.stringify(v));
const eq = (a, b, msg) => { assert.deepEqual(plain(a), plain(b), msg); count += 1; };

// The packed sounds match the catalogue: every pack has every sound, small.
const root = path.join(__dirname, '../..');
const index = JSON.parse(fs.readFileSync(path.join(root, 'assets/sounds/index.json'), 'utf8'));
eq(index.packs.map((p) => p.id), m.packIds(), 'index.json packs');
for (const p of index.packs) {
    eq(p.sounds.map((s) => s.id).sort(), m.soundIds().slice().sort(), `${p.id}: sounds`);
    for (const s of m.soundIds()) {
        const file = path.join(root, 'assets/sounds', p.id, s + '.ogg');
        const size = fs.statSync(file).size;
        ok(size > 500 && size < 40000, `${p.id}/${s}.ogg is ${size} bytes`);
        ok(fs.readFileSync(file).subarray(0, 4).toString() === 'OggS', `${p.id}/${s}.ogg is Ogg`);
    }
}
// R66: 24 long ringtones and 60 single alert sounds, all listed and present.
eq(index.ringtones.map((r) => r.id), m.ringtoneIds(), 'index.json ringtones');
eq(index.alerts.map((a) => a.id), m.alertIds(), 'index.json alerts');
for (const r of index.ringtones) {
    const file = path.join(root, 'assets/sounds/ringtones', r.id + '.ogg');
    const size = fs.statSync(file).size;
    ok(r.seconds >= 18 && r.seconds <= 40, `${r.id}: ${r.seconds} s long`);
    ok(size > 50000 && size < 400000, `ringtones/${r.id}.ogg is ${size} bytes`);
    ok(fs.readFileSync(file).subarray(0, 4).toString() === 'OggS', `ringtones/${r.id}.ogg is Ogg`);
    eq(r.name, m.ringtone(r.id).name, `${r.id}: same name in index.json and Ringtones.js`);
}
for (const a of index.alerts) {
    const file = path.join(root, 'assets/sounds/alerts', a.id + '.ogg');
    const size = fs.statSync(file).size;
    ok(size > 500 && size < 40000, `alerts/${a.id}.ogg is ${size} bytes`);
    ok(fs.readFileSync(file).subarray(0, 4).toString() === 'OggS', `alerts/${a.id}.ogg is Ogg`);
}
eq(fs.readdirSync(path.join(root, 'assets/sounds/ringtones')).sort(), m.ringtoneIds().map((id) => id + '.ogg').sort(), 'no stray ringtones');
eq(fs.readdirSync(path.join(root, 'assets/sounds/alerts')).sort(), m.alertIds().map((id) => id + '.ogg').sort(), 'no stray alerts');
// speaker-test.wav is the Sound page's speaker test (AudioDevices.js).
const extra = fs.readdirSync(path.join(root, 'assets/sounds'))
    .filter((f) => !['index.json', 'speaker-test.wav', 'ringtones', 'alerts'].includes(f) && !m.packIds().includes(f));
eq(extra, [], 'no stray files in assets/sounds');

// The catalogue: 30 packs in 7 families, 24 ringtones in 6 moods, 60 alerts in 6 groups,
// unique ids, every item in a known group.
eq(m.PACKS.length, 30, '30 packs'); eq(m.RINGTONES.length, 24, '24 ringtones'); eq(m.ALERTS.length, 60, '60 alerts');
for (const [list, groups, field] of [[m.PACKS, m.FAMILIES, 'family'], [m.RINGTONES, m.MOODS, 'mood'], [m.ALERTS, m.ALERT_GROUPS, 'group']]) {
    eq(new Set(list.map((x) => x.id)).size, list.length, `unique ids (${field})`);
    for (const x of list) ok(groups.some((g) => g.id === x[field]), `${x.id}: ${field} ${x[field]}`);
}
for (const mood of m.MOODS) eq(m.RINGTONES.filter((r) => r.mood === mood.id).length, 4, `${mood.id}: 4 ringtones`);
for (const g of m.ALERT_GROUPS) eq(m.ALERTS.filter((a) => a.group === g.id).length, 10, `${g.id}: 10 alerts`);
ok(m.ringtone(m.DEFAULT_RINGTONE), 'the default ringtone exists');

// Grouped lists for the Settings page, with search.
eq(m.ringtonesByMood('').map((g) => g.items.length), [4, 4, 4, 4, 4, 4]);
eq(m.ringtonesByMood('PAPER').map((g) => [g.id, g.items.map((r) => r.id)]), [['playful', ['paper-boat']]], 'search ignores case');
eq(m.ringtonesByMood('dreamy').map((g) => g.items.length), [4], 'search finds a mood by its name');
eq(m.alertsByGroup('zzz'), [], 'nothing found: no groups');
eq(m.packsByFamily('classic')[0].items.map((p) => p.id), ['glass', 'wood', 'bubbles', 'bells', 'kalimba', 'aurora']);
// Every event's default sound exists.
for (const e of m.EVENTS) ok(m.sound(e.sound), `${e.id}: sound ${e.sound}`);
for (const e of m.EVENTS) ok(m.GROUPS.some((g) => g.id === e.group), `${e.id}: group`);

// Tones.
eq(m.cleanTone(''), '');
eq(m.cleanTone('none'), 'none');
eq(m.cleanTone('pack:bells/reminder'), 'pack:bells/reminder');
eq(m.cleanTone('pack:bells/nope'), '');
eq(m.cleanTone('pack:nope/reminder'), '');
eq(m.cleanTone('file:/home/a/song.ogg'), 'file:/home/a/song.ogg');
eq(m.cleanTone('file:song.ogg'), '', 'relative path refused');
eq(m.cleanTone('file:/home/a/song.txt'), '', 'not audio refused');
eq(m.cleanTone('file:/a\n.ogg'), '');
eq(m.cleanTone(null), '');
eq(m.fileTone(' /x/y.MP3 '), 'file:/x/y.MP3');
eq(m.fileProblem('x.ogg'), 'Give the full path, starting with /.');
eq(m.fileProblem('/x.doc'), 'Use an OGG, Opus, WAV, FLAC or MP3 file.');
eq(m.fileProblem('/x.flac'), '');
eq(m.tonePath('', 'wood', 'reminder', '/s/'), '/s/wood/reminder.ogg');
eq(m.tonePath('', 'nope', 'wrong-password', '/s'), '/s/glass/error.ogg', 'unknown pack falls back to glass');
eq(m.tonePath('pack:aurora/alarm', 'wood', 'reminder', '/s'), '/s/aurora/alarm.ogg');
eq(m.tonePath('file:/m/a.wav', 'wood', 'reminder', '/s'), '/m/a.wav');
eq(m.tonePath('none', 'wood', 'reminder', '/s'), '');
// R66: ringtones and single alert sounds; alarms and the timer ring First Light by default.
eq(m.cleanTone('ring:paper-boat'), 'ring:paper-boat');
eq(m.cleanTone('ring:nope'), '');
eq(m.cleanTone('ring:../x'), '');
eq(m.cleanTone('alert:windup'), 'alert:windup');
eq(m.cleanTone('alert:Glint'), '');
eq(m.tonePath('ring:ember', 'wood', 'alarm', '/s'), '/s/ringtones/ember.ogg');
eq(m.tonePath('alert:glint', 'wood', 'lock', '/s/'), '/s/alerts/glint.ogg');
eq(m.tonePath('', 'wood', 'alarm', '/s'), '/s/ringtones/first-light.ogg', 'alarm default');
eq(m.tonePath('', 'wood', 'timer', '/s'), '/s/ringtones/first-light.ogg', 'timer default');
eq(m.tonePath('', 'wood', 'reminder', '/s'), '/s/wood/reminder.ogg', 'a reminder keeps its short pack sound');
eq(m.tonePath('pack:bells/alarm', 'wood', 'alarm', '/s'), '/s/bells/alarm.ogg', 'a chosen pack sound still wins for alarms');
eq(m.toneLabel('ring:comet-tail'), 'Comet Tail');
eq(m.toneLabel('alert:windup'), 'Wind-up');
eq(m.toneLabel('', 'glass', 'alarm'), 'Default (First Light)');
// A ringtone only where it belongs: alarms, timer and reminders.
ok(m.allowsRingtone('alarm') && m.allowsRingtone('timer') && m.allowsRingtone('reminder'), 'alerts allow ringtones');
ok(!m.allowsRingtone('notification') && !m.allowsRingtone('lock'), 'others do not');
eq(m.setEvent('{}', 'notification', { tone: 'ring:ember' }), '{}', 'no ringtone for notifications');
eq(m.setEvent('{}', 'notification', { tone: 'alert:glint' }), '{"notification":{"tone":"alert:glint"}}');
eq(m.setEvent('{}', 'reminder', { tone: 'ring:ember' }), '{"reminder":{"tone":"ring:ember"}}');
eq(m.events('{"lock":{"tone":"ring:ember"}}').lock.tone, '', 'a ringtone saved by hand for lock is ignored');
eq(m.setAppTone('{}', 'Mail', 'ring:ember'), '{}', 'no ringtone for an app');
eq(m.appTones('{"Mail":"ring:ember","Chat":"alert:beam"}'), [{ app: 'Chat', tone: 'alert:beam' }]);
eq(m.toneLabel('pack:bells/reminder'), 'Bells · Reminder');
eq(m.toneLabel('file:/m/My song.ogg'), 'My song.ogg');
eq(m.toneLabel('none'), 'Silent');
eq(m.toneLabel('', 'glass', 'wrong-password'), 'Pack sound (Oops)');

// Per event: defaults, changes, only differences saved.
const ev = m.events('');
eq(ev.notification, { on: true, tone: '' });
eq(ev.volume, { on: false, tone: '' }, 'volume ticks off by default');
eq(Object.keys(ev).length, m.EVENTS.length);
let text = m.setEvent('{}', 'volume', { on: true });
eq(JSON.parse(text), { volume: { on: true } });
text = m.setEvent(text, 'alarm', { tone: 'pack:kalimba/alarm' });
eq(m.events(text).alarm, { on: true, tone: 'pack:kalimba/alarm' });
text = m.setEvent(text, 'volume', { on: false });
eq(JSON.parse(text), { alarm: { tone: 'pack:kalimba/alarm' } }, 'back to default is dropped');
eq(m.setEvent('{}', 'nope', { on: false }), '{}');
eq(m.events('{"lock":{"on":"yes","tone":"pack:x/y"}}').lock, { on: true, tone: '' }, 'bad values ignored');
eq(m.events('not json').unlock, { on: true, tone: '' });

// Per app.
let apps = m.setAppTone('{}', ' Telegram ', 'pack:bubbles/message');
apps = m.setAppTone(apps, 'mail', 'pack:bells/notification');
eq(m.appTones(apps).map((a) => a.app), ['mail', 'Telegram'], 'sorted, trimmed');
eq(m.appTone(apps, 'telegram'), 'pack:bubbles/message', 'case does not matter');
eq(m.appTones(m.setAppTone(apps, 'telegram', 'pack:wood/message')).map((a) => a.app + ' ' + a.tone), ['mail pack:bells/notification', 'telegram pack:wood/message'],
    'also as a new tone is saved: the old one used to win (R75)');
apps = m.setAppTone(apps, 'Telegram', '');
eq(m.appTones(apps).length, 1, 'empty tone removes');
eq(m.appTones('{"x":"bad"}'), []);

// decide().
const prefs = { soundsEnabled: true, soundPack: 'wood', soundVolume: 80, soundEventsJson: '{}', soundAppTonesJson: '{}',
    soundUiClicks: false, soundQuietHours: true, soundQuietFrom: '22:00', soundQuietTo: '07:00', soundQuietFullscreen: true, soundDndMutes: true };
const ctx = (extra) => Object.assign({ prefs, soundsDir: '/s', nowMinutes: 12 * 60, dnd: false, fullscreen: false }, extra);
eq(m.decide('notification', ctx()), { play: true, path: '/s/wood/notification.ogg', volume: 0.8, reason: '' });
eq(m.decide('notification', ctx({ dnd: true })).reason, 'Do Not Disturb');
eq(m.decide('alarm', ctx({ dnd: true })).play, true, 'alarms ring through Do Not Disturb');
eq(m.decide('lock', ctx({ nowMinutes: 23 * 60 })).reason, 'quiet hours');
eq(m.decide('timer', ctx({ nowMinutes: 23 * 60, fullscreen: true })).play, true, 'timers ring through quiet hours');
eq(m.decide('timer', ctx()).path, '/s/ringtones/first-light.ogg', 'the timer rings the default ringtone');
eq(m.decide('notification', ctx({ app: 'Mail', prefs: Object.assign({}, prefs, { soundAppTonesJson: '{"Mail":"ring:ember"}' }) })).path,
    '/s/wood/notification.ogg', 'a ringtone saved by hand for an app is ignored');
eq(m.decide('screenshot', ctx({ fullscreen: true })).reason, 'an app is full screen');
eq(m.decide('screenshot', ctx({ fullscreen: true, prefs: Object.assign({}, prefs, { soundQuietFullscreen: false }) })).play, true);
eq(m.decide('ui-click', ctx()).reason, 'interface taps are off');
const clicks = m.decide('ui-click', ctx({ prefs: Object.assign({}, prefs, { soundUiClicks: true }) }));
eq([clicks.play, clicks.path, clicks.volume], [true, '/s/wood/click.ogg', 0.4], 'taps are half as loud');
eq(m.decide('volume', ctx()).reason, 'this event is off');
eq(m.decide('notification', ctx({ prefs: Object.assign({}, prefs, { soundsEnabled: false }) })).reason, 'sounds are off');
eq(m.decide('notification', ctx({ app: 'TELEGRAM', prefs: Object.assign({}, prefs, { soundAppTonesJson: '{"Telegram":"pack:bubbles/message"}' }) })).path,
    '/s/bubbles/message.ogg', 'per app tone');
eq(m.decide('notification', ctx({ prefs: Object.assign({}, prefs, { soundEventsJson: '{"notification":{"tone":"none"}}' }) })).reason, 'silent');
eq(m.decide('notification', ctx({ prefs: Object.assign({}, prefs, { soundVolume: 0 }) })).reason, 'volume is 0');
eq(m.decide('nope', ctx()).reason, 'unknown event');
eq(m.volume('x'), 0.7);
eq(m.volume(250), 1);

// USB devices.
eq(m.usbEvent('UDEV  [8214.552904] add      /devices/pci0000:00/0000:00:14.0/usb1/1-2 (usb)'), 'device-added');
eq(m.usbEvent('UDEV  [8220.1] remove   /devices/pci0000:00/0000:00:14.0/usb1/1-2 (usb)'), 'device-removed');
eq(m.usbEvent('UDEV  [8220.1] bind     /devices/pci0000:00/0000:00:14.0/usb1/1-2 (usb)'), '', 'bind is not a plug');
eq(m.usbEvent('KERNEL[8220.1] add      /devices/x (usb)'), '', 'kernel lines are ignored (udev follows)');
eq(m.usbEvent('monitor will print the received events for:'), '');
eq(m.USB_EVENTS_COMMAND[0], 'udevadm');

// Rising alarm volume.
eq(m.riseVolume(0, 30, 1), 0.2);
eq(m.riseVolume(30000, 30, 1), 1);
ok(m.riseVolume(15000, 30, 1) > 0.5 && m.riseVolume(15000, 30, 1) < 0.7, 'smooth middle');
eq(m.riseVolume(5000, 0, 0.6), 0.6, 'no rise: full volume');

// R67: the settings schema accepts every pack, so a chosen pack survives a restart, an import and a profile.
const schema = load('components/data/ConfigSchema.js').SCHEMA;
const store = load('components/data/ConfigStore.js');
const packEntry = schema.find((e) => e.k === 'soundPack');
eq(plain(packEntry.oneOf).sort(), plain(m.PACKS.map((p) => p.id)).sort(), 'schema lists exactly the packs');
for (const p of m.PACKS) {
    const checked = store.validate(schema, { soundPack: p.id });
    eq(checked.values.soundPack, p.id, `pack ${p.id} survives validation`);
    eq(checked.problems.length, 0, `pack ${p.id} is not reported as invalid`);
}

console.log(`Ringtones tests passed (${count} cases).`);
