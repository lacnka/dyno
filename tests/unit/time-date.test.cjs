#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/TimeDate.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// timedatectl show (format read in systemd's timedatectl.c)
const show = 'Timezone=Asia/Jakarta\nLocalRTC=no\nCanNTP=yes\nNTP=yes\nNTPSynchronized=yes\nTimeUSec=Sun 2026-12-20 14:05:00 WIB\nRTCTimeUSec=Sun 2026-12-20 07:05:00 WIB\n';
check(() => assert.deepEqual(plain(m.parseShow(show)), { timezone: 'Asia/Jakarta', localRtc: false, ntp: true, canNtp: true, synced: true }));
check(() => assert.deepEqual(plain(m.parseShow('Timezone=../../etc/passwd\nNTP=no\nLocalRTC=yes\n')), { timezone: '', localRtc: true, ntp: false, canNtp: false, synced: false }));
check(() => assert.deepEqual(plain(m.parseShow('')), { timezone: '', localRtc: false, ntp: false, canNtp: false, synced: false }));

// zone names
for (const ok of ['UTC', 'Asia/Jakarta', 'America/Argentina/Buenos_Aires', 'Etc/GMT+7', 'Etc/GMT-14', 'America/Port-au-Prince'])
    check(() => assert.ok(m.isZone(ok), ok));
for (const bad of ['', '/etc/passwd', '../x', '-h', 'Asia//Jakarta', 'Asia/Jakarta/', 'a b', 'Asia/Jakarta\n', 5, null, 'x'.repeat(65)])
    check(() => assert.ok(!m.isZone(bad), JSON.stringify(bad)));
check(() => assert.deepEqual(plain(m.parseZones('Europe/Paris\nAsia/Tokyo\n\nbad zone\nAsia/Tokyo\nUTC\n')), ['Asia/Tokyo', 'Europe/Paris', 'UTC']));
check(() => assert.equal(m.city('America/Argentina/Buenos_Aires'), 'Buenos Aires'));
check(() => assert.equal(m.city('UTC'), 'UTC'));
check(() => assert.equal(m.region('America/Argentina/Buenos_Aires'), 'America / Argentina'));
check(() => assert.equal(m.region('UTC'), ''));

const zones = ['Asia/Jakarta', 'Asia/Tokyo', 'Europe/Paris', 'America/New_York', 'America/Argentina/Buenos_Aires', 'Australia/Perth', 'Europe/Jersey'];
check(() => assert.deepEqual(plain(m.searchZones(zones, 'new york')), ['America/New_York']));
check(() => assert.deepEqual(plain(m.searchZones(zones, 'asia')), ['Asia/Jakarta', 'Asia/Tokyo']));
check(() => assert.equal(m.searchZones(zones, 'je')[0], 'Europe/Jersey'));
check(() => assert.deepEqual(plain(m.searchZones(zones, '')), []));
check(() => assert.equal(m.searchZones(zones, 'a', 2).length, 2));

// commands
check(() => assert.deepEqual(plain(m.setTimezoneArgs('Asia/Tokyo')), ['timedatectl', 'set-timezone', 'Asia/Tokyo']));
check(() => assert.deepEqual(plain(m.setTimezoneArgs('--help')), []));
check(() => assert.deepEqual(plain(m.setNtpArgs(true)), ['timedatectl', 'set-ntp', 'true']));
check(() => assert.deepEqual(plain(m.setNtpArgs(false)), ['timedatectl', 'set-ntp', 'false']));
check(() => assert.deepEqual(plain(m.setTimeArgs('2026-12-20', '14:05')), ['timedatectl', 'set-time', '2026-12-20 14:05:00']));
check(() => assert.deepEqual(plain(m.setTimeArgs(' 2028-02-29 ', '23:59:30')), ['timedatectl', 'set-time', '2028-02-29 23:59:30']));
for (const [d, t] of [['2026-02-30', '10:00'], ['2026-13-01', '10:00'], ['2026-12-20', '24:00'], ['2026-12-20', '9:5'], ['20-12-2026', '10:00'], ['1969-12-31', '10:00'], ['2026-12-20', '10:00; rm'], ['', '']])
    check(() => assert.deepEqual(plain(m.setTimeArgs(d, t)), [], d + ' ' + t));

// error texts
check(() => assert.match(m.errorMessage('Failed to set time zone: Interactive authentication required.'), /password was not given/));
check(() => assert.match(m.errorMessage('Failed to set time: Automatic time synchronization is enabled'), /Turn off Set the time automatically/));
check(() => assert.match(m.errorMessage('Failed to set ntp: NTP not supported'), /No time sync service/));
check(() => assert.match(m.errorMessage('timed out'), /No answer/));
check(() => assert.equal(m.errorMessage('Something odd\nmore'), 'Something odd'));
check(() => assert.equal(m.errorMessage(''), 'The change failed.'));

// world clocks
check(() => assert.deepEqual(plain(m.parseClocks('["Asia/Tokyo","bad zone","Asia/Tokyo","Europe/Paris"]')), ['Asia/Tokyo', 'Europe/Paris']));
check(() => assert.deepEqual(plain(m.parseClocks('{"a":1}')), []));
check(() => assert.deepEqual(plain(m.parseClocks('nope')), []));
check(() => assert.equal(m.parseClocks(JSON.stringify(zones)).length, m.MAX_WORLD_CLOCKS));
check(() => assert.equal(m.withClock(['Asia/Tokyo'], 'Europe/Paris'), '["Asia/Tokyo","Europe/Paris"]'));
check(() => assert.equal(m.withClock(['Asia/Tokyo'], 'Asia/Tokyo'), '["Asia/Tokyo"]'));
check(() => assert.equal(m.withClock(['Asia/Tokyo'], '../x'), '["Asia/Tokyo"]'));
check(() => assert.equal(JSON.parse(m.withClock(zones.slice(0, 6), 'UTC')).length, 6));
check(() => assert.equal(m.withoutClock(['Asia/Tokyo', 'UTC'], 'Asia/Tokyo'), '["UTC"]'));
check(() => assert.equal(m.movedClock(['A/a', 'B/b', 'C/c'], 'C/c', -1), '["A/a","C/c","B/b"]'));
check(() => assert.equal(m.movedClock(['A/a', 'B/b'], 'A/a', -1), '["A/a","B/b"]'));
check(() => assert.deepEqual(plain(m.offsetCommand('Asia/Tokyo')), ['env', 'TZ=Asia/Tokyo', 'date', '+%z']));
check(() => assert.deepEqual(plain(m.offsetCommand('x y')), []));
check(() => assert.equal(m.parseOffset('+0900\n'), 540));
check(() => assert.equal(m.parseOffset('-0330'), -210));
check(() => assert.equal(m.parseOffset('+0000'), 0));
check(() => assert.ok(Number.isNaN(m.parseOffset('JST'))));
check(() => assert.equal(m.offsetLabel(420), 'UTC+7'));
check(() => assert.equal(m.offsetLabel(330), 'UTC+5:30'));
check(() => assert.equal(m.offsetLabel(0), 'UTC'));
check(() => assert.equal(m.offsetLabel(-210), 'UTC\u22123:30'));
check(() => assert.equal(m.offsetLabel(NaN), ''));
check(() => assert.equal(m.differenceLabel(540, 420), '+2 h'));
check(() => assert.equal(m.differenceLabel(-300, 30), '\u22125 h 30 min'));
check(() => assert.equal(m.differenceLabel(450, 420), '+30 min'));
check(() => assert.equal(m.differenceLabel(420, 420), 'Same time'));

// zone wall time: 23:30 at UTC+7 is 01:30 the next day at UTC+9
{
    const now = new Date(2026, 11, 20, 23, 30);
    const local = -now.getTimezoneOffset();
    const there = m.zoneDate(now, local + 120);
    check(() => assert.equal(there.getHours(), 1));
    check(() => assert.equal(there.getMinutes(), 30));
    check(() => assert.equal(m.dayLabel(now, there), 'Tomorrow'));
    check(() => assert.equal(m.dayLabel(now, m.zoneDate(now, local - 24 * 60)), 'Yesterday'));
    check(() => assert.equal(m.dayLabel(now, m.zoneDate(now, local)), 'Today'));
}

// selected-day title: only the neighbouring days get a word (R55: any later
// day used to read "Tomorrow")
{
    const now = new Date(2026, 11, 18, 10, 30);
    check(() => assert.equal(m.nearDayLabel(now, new Date(2026, 11, 18, 0, 0)), 'Today'));
    check(() => assert.equal(m.nearDayLabel(now, new Date(2026, 11, 19, 23, 59)), 'Tomorrow'));
    check(() => assert.equal(m.nearDayLabel(now, new Date(2026, 11, 17, 1, 0)), 'Yesterday'));
    check(() => assert.equal(m.nearDayLabel(now, new Date(2026, 11, 21)), ''));
    check(() => assert.equal(m.nearDayLabel(now, new Date(2026, 11, 15)), ''));
    check(() => assert.equal(m.nearDayLabel(new Date(2026, 11, 31, 22), new Date(2027, 0, 1)), 'Tomorrow'));
    check(() => assert.equal(m.dayDifference(now, new Date(2027, 0, 18)), 31));
    check(() => assert.equal(m.dayDifference(new Date(2026, 2, 28), new Date(2026, 2, 30)), 2));
}


// ISO weeks and the day of the year, against known calendar facts.
{
    const iso = (y, mo, d) => m.isoWeek(new Date(y, mo - 1, d));
    check(() => assert.ok(iso(2026, 12, 18) === 51, 'Fri 18 Dec 2026 is in week 51'));
    check(() => assert.ok(iso(2021, 1, 1) === 53, '1 Jan 2021 belongs to week 53 of 2020'));
    check(() => assert.ok(iso(2021, 1, 4) === 1, 'Mon 4 Jan 2021 starts week 1'));
    check(() => assert.ok(iso(2026, 12, 31) === 53, '2026 has 53 weeks (it starts on a Thursday)'));
    check(() => assert.ok(iso(2027, 1, 1) === 53, '1 Jan 2027 is still week 53'));
    check(() => assert.ok(iso(2024, 12, 30) === 1, 'Mon 30 Dec 2024 is week 1 of 2025'));
    check(() => assert.ok(iso(2023, 1, 1) === 52, 'Sun 1 Jan 2023 is week 52'));
    // Every day of 2000-2040: the week moves on only on Mondays, by one.
    let prev = null;
    for (let t = new Date(2000, 0, 1); t.getFullYear() <= 2040; t = new Date(t.getFullYear(), t.getMonth(), t.getDate() + 1)) {
        const w = m.isoWeek(t);
        if (prev !== null) {
            if (t.getDay() === 1) check(() => assert.ok(w === prev + 1 || w === 1, 'new week on Monday ' + t.toDateString()));
            else check(() => assert.ok(w === prev, 'same week until Monday ' + t.toDateString()));
        }
        check(() => assert.ok(w >= 1 && w <= 53, 'week in range'));
        prev = w;
    }
    check(() => assert.ok(m.dayOfYear(new Date(2026, 0, 1)) === 1, 'first day'));
    check(() => assert.ok(m.dayOfYear(new Date(2026, 11, 18)) === 352, '18 Dec 2026 is day 352'));
    check(() => assert.ok(m.dayOfYear(new Date(2024, 11, 31)) === 366, 'leap year'));
    check(() => assert.ok(m.dayOfYear(new Date(2026, 2, 29)) === 88, 'across the spring clock change'));
    check(() => assert.ok(m.daysInYear(2024) === 366 && m.daysInYear(2026) === 365 && m.daysInYear(2000) === 366 && m.daysInYear(1900) === 365, 'leap rule'));
}

// R67: week numbers of a month grid come from the Monday of each row.
{
    const rows = (y, mo, fd) => [0, 1, 2, 3, 4, 5].map((r) => m.rowWeek(y, mo, r, fd));
    assert.deepEqual(rows(2026, 11, 0), [49, 50, 51, 52, 53, 1], 'December 2026, weeks start on Sunday');
    assert.deepEqual(rows(2026, 11, 1), [49, 50, 51, 52, 53, 1], 'December 2026, weeks start on Monday');
    assert.deepEqual(rows(2027, 0, 0).slice(0, 3), [53, 1, 2], 'January 2027, Sunday start: 3-9 Jan is week 1');
    assert.deepEqual(rows(2027, 0, 7).slice(0, 3), [53, 1, 2], 'Sunday given as 7');
    assert.equal(m.rowWeek(2026, 11, 3, 0), m.isoWeek(new Date(2026, 11, 22)), 'the row of 22 Dec is the header week');
    cases += 5;
}

// R67: a world clock reads the zone's wall clock even across our own daylight-saving change.
{
    const saved = process.env.TZ;
    const hm = (d) => d.getHours() + ':' + String(d.getMinutes()).padStart(2, '0') + ' ' + d.getDate();
    for (const [tz, instant, offset, want] of [
        ['Europe/Berlin', Date.UTC(2026, 2, 29, 0, 30), 540, '9:30 29'],       // before our change, Tokyo
        ['Europe/Berlin', Date.UTC(2026, 2, 29, 3, 0), 540, '12:00 29'],       // after it
        ['Europe/Berlin', Date.UTC(2026, 9, 24, 23, 30), -300, '18:30 24'],    // before the October change, New York
        ['America/New_York', Date.UTC(2026, 2, 8, 5, 0), 60, '6:00 8'],        // the night of the US change, Paris
        ['America/New_York', Date.UTC(2026, 10, 1, 5, 30), 330, '11:00 1'],    // the November change, India
        ['UTC', Date.UTC(2026, 11, 31, 20, 0), 840, '10:00 1'],                // the next day, Kiritimati
    ]) {
        process.env.TZ = tz;
        assert.equal(hm(m.zoneDate(new Date(instant), offset)), want, tz + ' at ' + new Date(instant).toISOString());
        cases += 1;
    }
    if (saved === undefined) delete process.env.TZ; else process.env.TZ = saved;
}

console.log(`ok   time-date: ${cases} cases`);
