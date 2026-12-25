#!/usr/bin/env node
'use strict';

process.env.TZ = 'Europe/Berlin';   // has daylight saving: 09:00 must stay 09:00

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/ReminderModel.js');
const p2 = (n) => String(n).padStart(2, '0');
m.Qt = {
    formatTime: (d, f) => p2(d.getHours()) + ':' + p2(d.getMinutes()),
    formatDateTime: (d, f) => d.getDate() + '/' + (d.getMonth() + 1) + ' ' + p2(d.getHours()) + ':' + p2(d.getMinutes()),
};
let count = 0;
const ok = (cond, msg) => { assert.ok(cond, msg); count += 1; };
const plain = (v) => JSON.parse(JSON.stringify(v));
const eq = (a, b, msg) => { assert.deepEqual(plain(a), plain(b), msg); count += 1; };
const t = (y, mo, d, h = 0, mi = 0, s = 0) => new Date(y, mo - 1, d, h, mi, s).getTime();
const base = (extra) => Object.assign({ id: 'a', title: 'Dentist', at: '2026-03-27T09:00', created: t(2026, 3, 1) }, extra);

// ---- lateness boundary: within 2 min is shown, later is a missed one -------
{
    const list = m.parse(JSON.stringify([base({ created: t(2026, 3, 1) })]));
    eq(m.collect(list, t(2026, 3, 27, 9, 2)).show.map((s) => s.kind), ['due'], 'two minutes late is still shown');
    const late = m.collect(list, t(2026, 3, 27, 9, 3));
    eq([late.show.length, late.missed.length], [0, 1], 'three minutes late counts as missed');
}

// ---- parsing and validation ------------------------------------------------
eq(m.parse('not json'), []);
eq(m.parse('{"a":1}'), []);
eq(m.parse(JSON.stringify([base(), base()])).length, 1, 'duplicate ids are dropped');
eq(m.parse(JSON.stringify([base({ title: '  ' })])), [], 'a title is required');
eq(m.parse(JSON.stringify([base({ at: '2026-02-30T09:00' })])), [], '30 February is not a date');
eq(m.parse(JSON.stringify([base({ at: '2026-03-27T24:00' })])), [], 'hour 24 is not a time');
eq(m.parse(JSON.stringify([base({ id: '../x' })])), [], 'ids are plain');
{
    const r = m.parse(JSON.stringify([base({ repeat: 'hourly', early: 7, colour: 'pink', title: 'x'.repeat(500), notes: 'a\u0007b' })]))[0];
    eq([r.repeat, r.early, r.colour, r.title.length, r.notes], ['none', 0, 'accent', 120, 'ab'], 'unknown values fall back, text is capped and cleaned');
}
eq(m.parse(JSON.stringify(Array.from({ length: 300 }, (_, i) => base({ id: 'r' + i })))).length, 200, 'at most 200 reminders');
eq(m.parse(m.serialize(m.parse(JSON.stringify([base({ repeat: 'weekly' })])))), m.parse(JSON.stringify([base({ repeat: 'weekly' })])), 'round trip');

// ---- occurrences ----------------------------------------------------------
const r1 = m.parse(JSON.stringify([base()]))[0];
eq(m.occurrenceFrom(r1, t(2026, 3, 1)), t(2026, 3, 27, 9));
eq(m.occurrenceFrom(r1, t(2026, 3, 28)), 0, 'a one-off has no later occurrence');
const daily = m.parse(JSON.stringify([base({ repeat: 'daily' })]))[0];
eq(m.occurrenceFrom(daily, t(2026, 3, 29, 10)), t(2026, 3, 30, 9), 'daily: the next day at 09:00 local, across the DST change');
eq(new Date(m.occurrenceFrom(daily, t(2026, 3, 29, 8))).getHours(), 9, '09:00 on the day clocks change');
eq(m.occurrenceFrom(daily, t(2030, 1, 1, 12)), t(2030, 1, 2, 9), 'far ahead in a few steps');
const monthly = m.parse(JSON.stringify([base({ at: '2026-01-31T08:30', repeat: 'monthly' })]))[0];
eq(m.occurrenceFrom(monthly, t(2026, 2, 1)), t(2026, 2, 28, 8, 30), 'the 31st falls on the last day of February');
eq(m.occurrenceFrom(monthly, t(2026, 3, 1)), t(2026, 3, 31, 8, 30), 'and back to the 31st in March');
const yearly = m.parse(JSON.stringify([base({ at: '2028-02-29T12:00', repeat: 'yearly' })]))[0];
eq(m.occurrenceFrom(yearly, t(2028, 3, 1)), t(2029, 2, 28, 12), 'a leap day in other years is 28 February');
eq(m.occurrenceFrom(yearly, t(2029, 3, 1)), t(2030, 2, 28, 12));
eq(m.occurrenceFrom(yearly, t(2031, 3, 1)), t(2032, 2, 29, 12), 'and 29 February again in a leap year');
const weekly = m.parse(JSON.stringify([base({ repeat: 'weekly' })]))[0];
eq(m.occurrenceUntil(weekly, t(2026, 4, 12, 12)), t(2026, 4, 10, 9), 'latest occurrence before a time');
eq(m.occurrenceUntil(weekly, t(2026, 3, 1)), 0);
const allDay = m.parse(JSON.stringify([base({ at: '2026-03-27T00:00', allDay: true })]))[0];
eq(m.occurrenceFrom(allDay, 0), t(2026, 3, 27, 9), 'an all-day reminder alerts at 09:00');

// ---- alerts ---------------------------------------------------------------
{
    let list = m.parse(JSON.stringify([base({ early: 15 })]));
    eq(m.waitMs(list, t(2026, 3, 27, 8, 44, 20)), 40000, 'the timer waits for the early alert');
    eq(m.waitMs(list, t(2026, 3, 20)), 60000, 'never longer than a minute: a timer stands still while the computer sleeps (R75)');
    eq(m.waitMs([], 0), 0, 'nothing to wait for: no timer');
    let c = m.collect(list, t(2026, 3, 27, 8, 45));
    eq(c.show.map((s) => s.kind), ['early'], 'early alert at 08:45');
    eq(c.missed, []);
    c = m.collect(c.list, t(2026, 3, 27, 8, 46));
    eq(c.show, [], 'shown once');
    eq(m.waitMs(c.list, t(2026, 3, 27, 8, 59, 46)), 14000);
    c = m.collect(c.list, t(2026, 3, 27, 9, 0, 30));
    eq(c.show.map((s) => s.kind), ['due'], 'due at 09:00');
    c = m.collect(c.list, t(2026, 3, 27, 9, 5));
    eq(c.show, [], 'due shown once');
    eq(m.waitMs(c.list, t(2026, 3, 27, 9, 5)), 0, 'a finished one-off waits for nothing');

    // Snooze.
    list = m.snoozed(c.list, 'a', t(2026, 3, 27, 9, 1));
    eq(m.waitMs(list, t(2026, 3, 27, 9, 10, 30)), 30000, 'snooze 10 minutes');
    c = m.collect(list, t(2026, 3, 27, 9, 11));
    eq(c.show.map((s) => s.kind), ['snooze']);
    eq(c.list[0].snoozeUntil, 0);
    eq(m.collect(c.list, t(2026, 3, 27, 9, 30)).show, [], 'snooze shown once');

    // Done.
    list = m.markedDone(c.list, 'a', true);
    eq(list[0].done, true);
    eq(m.pendingAlerts(list[0]), []);
}
{
    // Missed while the computer was off: reported once, only the latest occurrence of a repeating one.
    const list = m.parse(JSON.stringify([base({ repeat: 'daily' }), base({ id: 'b', title: 'Call', early: 60 })]));
    const c = m.collect(list, t(2026, 4, 2, 12));
    eq(c.show, [], 'nothing shown alone after a long gap');
    eq(c.missed.map((x) => [x.id, x.occurrence]), [['a', t(2026, 4, 2, 9)], ['b', t(2026, 3, 27, 9)]]);
    eq(m.collect(c.list, t(2026, 4, 2, 12, 1)).missed, [], 'missed reported once');
    eq(m.waitMs(c.list, t(2026, 4, 2, 12, 1)), m.MAX_WAIT_MS, 'next daily is tomorrow: look again in a minute');
    const next = m.collect(c.list, t(2026, 4, 3, 9, 0, 10));
    eq(next.show.map((s) => [s.id, s.kind]), [['a', 'due']], 'the daily one carries on the next day');
}
{
    // A late early alert is skipped, the due one still comes.
    const list = m.parse(JSON.stringify([base({ early: 60 })]));
    const c = m.collect(list, t(2026, 3, 27, 8, 40));
    eq(c.show, [], 'early alert 40 min late is skipped');
    eq(m.collect(c.list, t(2026, 3, 27, 9)).show.map((s) => s.kind), ['due']);
}
{
    // A reminder created after its early time does not alert early.
    const list = m.parse(JSON.stringify([base({ early: 60, created: t(2026, 3, 27, 8, 30) })]));
    eq(m.pendingAlerts(list[0]).map((a) => a.kind), ['due']);
}

// ---- the form -------------------------------------------------------------
{
    const now = t(2026, 5, 1, 10, 20);
    let res = m.saved([], { title: 'Pay rent', at: '2026-05-02T09:00', repeat: 'monthly', early: 15, colour: 'green' }, now);
    eq(res.error, '');
    eq(res.list.length, 1);
    const id = res.list[0].id;
    ok(/^[A-Za-z0-9_-]+$/.test(id), 'a new id');
    eq(res.list[0].created, now);
    res = m.saved(res.list, { id: id, title: 'Pay the rent', at: '2026-05-03T09:00', repeat: 'monthly' }, now);
    eq([res.list.length, res.list[0].title, res.list[0].at], [1, 'Pay the rent', '2026-05-03T09:00'], 'edit replaces');
    eq(m.saved([], { title: '', at: '2026-05-02T09:00' }, now).error, 'Give the reminder a title.');
    eq(m.saved([], { title: 'x', at: '2026-13-02T09:00' }, now).error, 'Use a real date and time.');
    eq(m.saved([], { title: 'x', at: '2026-05-01T09:00' }, now).error, 'That time has already passed.');
    eq(m.saved([], { title: 'x', at: '2026-05-01T09:00', repeat: 'daily' }, now).error, '', 'a repeating one may start in the past');

    // R75: one for all day can be made until the day ends, and does not say at once that it was missed.
    const noon = t(2026, 5, 1, 12);
    const today = m.saved([], { title: 'Bins', at: '2026-05-01T09:00', allDay: true }, noon);
    eq(today.error, '');
    const seen = m.collect(today.list, noon + 1000);
    eq([seen.show.length, seen.missed.length], [0, 0]);
    eq(m.saved([], { title: 'Bins', at: '2026-04-30T09:00', allDay: true }, noon).error, 'That time has already passed.');

    // R75: the words of one that has passed can be changed; what was alerted and ticked off stays so.
    let past = m.parse(JSON.stringify([base({ handled: t(2026, 3, 27, 9), earlyHandled: t(2026, 3, 27, 9), done: true })]));
    let edited = m.saved(past, { id: 'a', title: 'Dentist, 2nd floor', at: '2026-03-27T09:00' }, noon);
    eq(edited.error, '');
    eq([edited.list[0].title, edited.list[0].done, edited.list[0].created], ['Dentist, 2nd floor', true, t(2026, 3, 1)]);
    eq(m.collect(edited.list, noon).missed, []);
    eq(m.saved(past, { id: 'a', title: 'Dentist', at: '2026-03-28T09:00' }, noon).error, 'That time has already passed.', 'a new time in the past is still refused');
    past = m.saved(past, { id: 'a', title: 'Dentist', at: '2026-05-02T09:00' }, noon);
    eq([past.list[0].done, past.list[0].handled], [false, 0], 'a new time starts afresh');
    eq(m.removed(res.list, id), []);
    eq(m.newForm(new Date(2026, 4, 1), now).at, '2026-05-01T11:00', 'a new reminder today starts at the next hour');
    eq(m.newForm(new Date(2026, 4, 9), now).at, '2026-05-09T09:00', 'another day at 09:00');
    eq(m.newForm(new Date(2026, 4, 1), t(2026, 5, 1, 10, 0)).at, '2026-05-01T11:00', 'on the hour: the next hour, never now');
    eq(m.newForm(new Date(2026, 4, 1), t(2026, 5, 1, 23, 30)).at, '2026-05-01T23:35', 'after 23:00: the next five minutes, still in the future');
    eq(m.newForm(new Date(2026, 4, 1), t(2026, 5, 1, 23, 56)).at, '2026-05-02T00:00', 'from 23:55: midnight tomorrow');
    eq(m.newForm(new Date(2026, 3, 20), now).at, '2026-05-01T11:00', 'a day in the past starts today');
    for (const [h, mi] of [[0, 0], [9, 59], [12, 30], [22, 59], [23, 0], [23, 54], [23, 55], [23, 59]]) {
        const at = m.newForm(new Date(2026, 4, 1), t(2026, 5, 1, h, mi)).at;
        eq(m.saved([], { title: 'x', at: at }, t(2026, 5, 1, h, mi)).error, '', 'the default at ' + h + ':' + mi + ' can be saved');
    }
}

// ---- the calendar ---------------------------------------------------------
{
    const list = m.parse(JSON.stringify([
        base({ id: 'w', repeat: 'weekly', colour: 'blue' }),
        base({ id: 'o', title: 'Alpha', at: '2026-04-03T07:15', colour: 'red' }),
    ]));
    const day = m.onDay(list, new Date(2026, 3, 3));
    eq(day.map((x) => x.reminder.id), ['o', 'w'], 'sorted by time');
    eq(m.whenLabel(day[1].reminder, day[1].time, 'hh:mm'), '09:00 · Every week');
    eq(m.whenLabel(allDay, 0), 'All day');
    const dots = m.monthDots(list, 2026, 3);
    eq(Object.keys(dots).map(Number), [3, 10, 17, 24]);
    eq(dots[3], ['red', 'blue']);
    eq(m.monthDots(list, 2026, 1), {}, 'nothing before the first time');
}

// ---- notify-send ----------------------------------------------------------
{
    const due = m.notifyCommand({ kind: 'due', title: 'Dentist', notes: '' });
    eq(due.slice(0, 4), ['notify-send', '--app-name=DynoShell', '--icon=appointment-soon', '--wait']);
    ok(due.includes('--action=snooze=Snooze 10 min') && due.includes('--action=done=Done'), 'Snooze and Done buttons');
    eq(due.slice(-2), ['Dentist', 'Reminder']);
    const early = m.notifyCommand({ kind: 'early', early: 15, title: 'Dentist', notes: 'Bring the card' });
    eq(early.slice(-2), ['In 15 min: Dentist', 'Bring the card']);
    ok(!early.some((a) => a.startsWith('--action=snooze')), 'no snooze on an early alert');
    const missed = m.missedCommand([{ title: 'A', occurrence: t(2026, 4, 2, 9) }]);
    eq(missed.slice(-2), ['Missed reminder', 'A (2/4 09:00)']);
    const many = m.missedCommand(Array.from({ length: 7 }, (_, i) => ({ title: 'R' + i, occurrence: t(2026, 4, 2, 9) })));
    eq(many[many.length - 2], '7 missed reminders');
    ok(many[many.length - 1].endsWith('and 2 more'));
    ok(!due.some((a) => /[;&|`$]/.test(a) && a.startsWith('sh')), 'never a shell string');
    // R67: a title or note starting with "-" stays text: "--" ends the options, just before them.
    const dash = m.notifyCommand({ kind: 'due', title: '-v', notes: '--help' });
    eq(dash.slice(-3), ['--', '-v', '--help']);
    eq(m.notifyCommand({ kind: 'early', early: 5, title: '-x', notes: '' }).slice(-3), ['--', 'In 5 min: -x', 'Coming up soon.']);
    eq(missed[missed.length - 3], '--');
}

// ---- colours -----------------------------------------------------------------
eq(m.COLOURS.filter((c) => c !== 'accent').every((c) => /^#[0-9a-f]{6}$/.test(m.colourValue(c, true)) && /^#[0-9a-f]{6}$/.test(m.colourValue(c, false))), true, 'every colour has a light and a dark value');
eq([m.colourValue('accent', true), m.colourValue('pink', false)], ['', ''], 'accent and unknown names use the theme accent');
ok(m.colourValue('yellow', false) !== m.colourValue('yellow', true), 'light surfaces get a darker step');

console.log(`ReminderModel tests passed (${count} checks).`);
