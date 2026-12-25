#!/usr/bin/env node
'use strict';

process.env.TZ = 'Europe/Berlin';   // has daylight saving: 07:00 must stay 07:00

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/Alarms.js');
let count = 0;
const ok = (cond, msg) => { assert.ok(cond, msg); count += 1; };
const plain = (v) => JSON.parse(JSON.stringify(v));
const eq = (a, b, msg) => { assert.deepEqual(plain(a), plain(b), msg); count += 1; };
const t = (y, mo, d, h = 0, mi = 0, s = 0) => new Date(y, mo - 1, d, h, mi, s).getTime();

// Parsing: bad entries dropped, sorted, ids unique, days cleaned.
const list = m.parse(JSON.stringify([
    { id: 'b', time: '7:00', days: [5, 1, 1, 9, 'x', 2.5], label: 'Work\nday' },
    { id: 'a', time: '06:30', on: false },
    { time: '25:00' },
    'junk',
    { id: 'b', time: '08:00' },
]));
eq(list.map((a) => a.id), ['a', 'b', 'bx']);
eq(list[1], { id: 'b', time: '07:00', days: [1, 5], label: 'Work day', tone: '', on: true });
eq(m.parse('nope'), []);
eq(m.parse('{"a":1}'), []);

// Saving.
let r = m.save('[]', { time: '07:15', days: [1, 2, 3, 4, 5], label: 'Up' }, t(2026, 12, 22));
eq(r.problem, '');
const saved = m.parse(r.text)[0];
ok(saved.id.startsWith('a'), 'new id');
r = m.save(r.text, Object.assign({}, saved, { time: '07:45' }), t(2026, 12, 22));
eq(m.parse(r.text).map((a) => a.time), ['07:45'], 'same id replaces');
eq(m.save(r.text, { time: 'soon' }, 0).problem, 'Pick a time for the alarm.');
let many = '[]';
for (let i = 0; i < 30; i++) many = m.save(many, { time: '06:00' }, i * 1000).text;
eq(m.save(many, { time: '06:00' }, 99999).problem, 'You can keep up to 30 alarms.');
eq(m.parse(m.setOn(r.text, saved.id, false))[0].on, false);
eq(m.parse(m.remove(r.text, saved.id)), []);

// Next ring.
const weekday = { id: 'w', time: '07:00', days: [1, 2, 3, 4, 5], label: '', tone: '', on: true };
// 2026-12-22 is a Tuesday.
eq(m.nextFire(weekday, t(2026, 12, 22, 6, 0)), t(2026, 12, 22, 7, 0));
eq(m.nextFire(weekday, t(2026, 12, 22, 7, 0)), t(2026, 12, 23, 7, 0), 'strictly after now');
eq(m.nextFire(weekday, t(2026, 12, 25, 8, 0)), t(2026, 12, 28, 7, 0), 'Friday after: Monday');
const once = { id: 'o', time: '06:00', days: [], label: '', tone: '', on: true };
eq(m.nextFire(once, t(2026, 12, 22, 23, 0)), t(2026, 12, 23, 6, 0));
eq(m.nextFire(Object.assign({}, once, { on: false }), 0), -1);
// Across the spring clock change (Berlin, 2027-03-28): still 07:00.
eq(new Date(m.nextFire(Object.assign({}, once, { time: '07:00' }), t(2027, 3, 28, 1, 0))).getHours(), 7);

// Due: caught once, late ones (long sleep) skipped.
eq(m.due([weekday], t(2026, 12, 22, 6, 59), t(2026, 12, 22, 7, 0)).length, 1);
eq(m.due([weekday], t(2026, 12, 22, 7, 0), t(2026, 12, 22, 7, 1)).length, 0, 'not twice');
eq(m.due([weekday], t(2026, 12, 22, 6, 0), t(2026, 12, 22, 7, 5)).length, 1, 'woke 5 min late: still rings');
eq(m.due([weekday], t(2026, 12, 22, 6, 0), t(2026, 12, 22, 9, 0)).length, 0, '2 h late: skipped');
eq(m.soonest([weekday, once], t(2026, 12, 22, 5, 0)).alarm.id, 'o');

// R75: asleep over two of its times, the second one just now.
const daily = { id: 'd', time: '07:00', days: [0, 1, 2, 3, 4, 5, 6], label: '', tone: '', on: true };
eq(m.due([daily], t(2026, 12, 25, 18, 0), t(2026, 12, 27, 7, 5)).length, 1, 'the last of several times counts');
eq(m.due([daily], t(2026, 12, 25, 18, 0), t(2026, 12, 27, 7, 15)).length, 0, '... unless it is too late as well');
eq(m.due([daily], t(2026, 12, 27, 7, 0), t(2026, 12, 27, 7, 5)).length, 0, '... and not one that was looked at');

// R75: a one-off alarm belongs to one day; it does not ring a day later when nothing ran at its time.
{
    const text = m.save('[]', { time: '07:00', label: 'Train' }, t(2026, 12, 25, 22, 0)).text;
    const train = m.parse(text)[0];
    eq(train.date, '2026-12-26', 'the next 07:00');
    eq(m.nextFire(train, t(2026, 12, 25, 22, 0)), t(2026, 12, 26, 7, 0));
    eq(m.nextFire(train, t(2026, 12, 26, 9, 0)), -1, 'not the day after');
    eq(m.due([train], t(2026, 12, 26, 7, 4), t(2026, 12, 26, 7, 4)).length, 1, 'started 4 minutes late: rings');
    eq(m.due([train], t(2026, 12, 26, 9, 0), t(2026, 12, 26, 9, 0)).length, 0, 'started two hours late: does not');
    eq(m.passed([train], t(2026, 12, 26, 9, 0), t(2026, 12, 26, 9, 0)).length, 1, '... but it is over');
    eq(m.passed([train], t(2026, 12, 25, 22, 0), t(2026, 12, 25, 23, 0)).length, 0, 'before its time it is not');
    const off = m.setOn(text, train.id, false, t(2026, 12, 26, 9, 0));
    ok(!('date' in m.parse(off)[0]), 'off: no day');
    eq(m.parse(m.setOn(off, train.id, true, t(2026, 12, 26, 9, 0)))[0].date, '2026-12-27', 'on again: the next 07:00');
    ok(!('date' in m.parse(m.save(text, Object.assign({}, train, { days: [1] }), t(2026, 12, 26, 9, 0)).text)[0]), 'repeating: no day');
    ok(!('date' in m.parse(JSON.stringify([Object.assign({}, train, { date: 'soon' })]))[0]), 'a bad day is dropped');
    eq(m.passed([Object.assign({}, train, { on: false })], t(2026, 12, 27), t(2026, 12, 27)).length, 0, 'one that is off is not over');
}
eq(m.soonest([], 0), null);

// Words.
eq(m.daysLabel([]), 'Once');
eq(m.daysLabel([0, 1, 2, 3, 4, 5, 6]), 'Every day');
eq(m.daysLabel([5, 4, 3, 2, 1]), 'Weekdays');
eq(m.daysLabel([6, 0]), 'Weekends');
eq(m.daysLabel([0, 3, 1]), 'Mon, Wed, Sun');
// A list that went through QML arrives array-like, not as an Array.
eq(m.daysLabel({ length: 5, 0: 1, 1: 2, 2: 3, 3: 4, 4: 5 }), 'Weekdays', 'array-like days are read');
eq(m.cleanDays({ length: 2, 0: 6, 1: 0 }), [0, 6]);
eq(m.cleanDays('12'), [], 'a string is not a list of days');
{
    // Wednesday 2026-12-23 08:00; the alarm rings on Fridays only.
    const wed = new Date(2026, 11, 23, 8, 0).getTime();
    eq(new Date(m.nextFire({ time: '07:00', on: true, days: { length: 1, 0: 5 } }, wed)).getDay(), 5, 'array-like days in nextFire');
}
eq(m.untilLabel(30 * 1000), 'in less than a minute');
eq(m.untilLabel((7 * 60 + 20) * 60000), 'in 7 h 20 min');
eq(m.untilLabel(5 * 60000), 'in 5 min');
eq(m.untilLabel((26 * 60 + 5) * 60000), 'in 1 day 2 h');
eq(m.timerText(245000), '4:05');
eq(m.timerText(500), '0:01', 'rounds up');
eq(m.timerText(3723000), '1:02:03');
eq(m.stopwatchText(7400), '0:07.4');
eq(m.stopwatchText(3723950), '1:02:03.9');

// Timer.
let tm = m.timerStart(5 * 60000, 1000, 'Tea');
eq(m.timerRemaining(tm, 61000), 4 * 60000);
eq(m.timerText(m.timerRemaining(tm, 61000)), '4:00');
tm = m.timerPause(tm, 61000);
eq(m.timerRemaining(tm, 999999), 4 * 60000, 'paused time stands still');
tm = m.timerResume(tm, 100000);
eq(m.timerRemaining(tm, 160000), 3 * 60000);
tm = m.timerAdd(tm, 60000, 160000);
eq(m.timerRemaining(tm, 160000), 4 * 60000);
tm = m.timerAdd(tm, -10 * 60000, 160000);
eq(m.timerRemaining(tm, 160000), 1000, 'never below a second');
eq(m.timerStart(0, 0).durationMs, 1000);
ok(Math.abs(m.timerProgress(m.timerStart(100000, 0), 25000) - 0.25) < 1e-9);
eq(m.timerRemaining(null, 0), 0);

// Stopwatch.
let sw = m.stopwatchStart(null, 1000);
sw = m.stopwatchLap(sw, 11000);
sw = m.stopwatchLap(sw, 16000);
sw = m.stopwatchPause(sw, 19000);
eq(m.stopwatchElapsed(sw, 99999), 18000);
eq(sw.laps, [10000, 5000]);
sw = m.stopwatchStart(sw, 30000);
sw = m.stopwatchLap(sw, 34000);
eq(sw.laps, [10000, 5000, 7000], 'laps continue after a pause');
eq(m.stopwatchLap(m.stopwatchPause(sw, 40000), 50000).laps.length, 3, 'no lap while paused');

// R67: past 99 laps each lap is still the time since the one before, and the numbers go on.
{
    let w = m.stopwatchStart(null, 0);
    for (let i = 1; i <= 101; i++) w = m.stopwatchLap(w, i * 1000);
    eq(w.laps.length, 99, 'only 99 laps kept');
    eq(w.laps[98], 1000, 'lap 101 is one second, not two');
    eq(w.laps.every(x => x === 1000), true, 'every kept lap is one second');
    eq(m.lapNumber(w, 98), 101, 'the newest lap is lap 101');
    eq(m.lapNumber(w, 0), 3, 'the oldest kept lap is lap 3');
    w = m.stopwatchPause(w, 101500);
    w = m.stopwatchStart(w, 200000);
    w = m.stopwatchLap(w, 201000);
    eq(w.laps[98], 1500, 'a lap across a pause counts only running time');
    eq(m.lapNumber(w, 98), 102);
    eq(m.lapNumber(m.stopwatchLap(m.stopwatchStart(null, 0), 5), 0), 1);
}

console.log(`Alarms tests passed (${count} cases).`);
