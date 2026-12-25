#!/usr/bin/env node
'use strict';

// The sentences, the ribbon and the bars of the Weather popup (R74).
const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const story = load('components/data/WeatherStory.js');
const plain = (v) => JSON.parse(JSON.stringify(v));

let cases = 0;
const check = (fn) => { fn(); cases++; };

// Hours from 14:00 on, one code each; day until 18:00 unless `isDay` says otherwise.
const hours = (codes, isDay) => codes.map((code, i) => ({
    time: String((14 + i) % 24).padStart(2, '0') + ':00', temperature: 20, precipitation: 10, code,
    isDay: isDay === undefined ? i < 4 : isDay }));
const fill = (n, code) => Array(n).fill(code);
const says = (codes, want, isDay) => check(() => assert.equal(story.hourSentence(hours(codes, isDay)), want));

// ---- the hours
says([63, 63, 61, 61, ...fill(8, 3)], 'Rain easing around 18:00');
says(fill(12, 63), 'Rain for the next 12 hours');
says([63, 63, 95, 95, ...fill(8, 3)], 'Rain easing around 18:00');     // a storm is no end of the rain
says(fill(12, 73), 'Snow for the next 12 hours');
says([73, 73, ...fill(10, 3)], 'Snow easing around 16:00');
says([95, 95, 63, ...fill(9, 3)], 'Storm easing around 16:00');
says(fill(12, 95), 'Storms for the next 12 hours');
says([95, 63, 95, 63, ...fill(8, 3)], 'Storm easing around 17:00');      // a break of an hour is no end
says([63, 3, 63, 3, 3, 63, ...fill(6, 3)], 'Rain easing around 17:00'); // ... two hours are
says([...fill(11, 63), 3], 'Rain easing around 01:00');
says([3, 3, 61, 61, ...fill(8, 3)], 'Brief rain around 16:00');
says([3, 3, 61, 61, 61, ...fill(7, 3)], 'Rain starts around 16:00');
says([...fill(11, 3), 61], 'Rain starts around 01:00');                // goes on past what is shown
says([3, 71, ...fill(10, 3)], 'Brief snow around 15:00');
says([3, 71, 71, 71, ...fill(8, 3)], 'Snow starts around 15:00');
says([2, 2, 95, 61, ...fill(8, 3)], 'Storm around 16:00');
says([0, 0, 0, ...fill(9, 61)], 'Rain starts around 17:00');           // rain matters more than sun
says([45, 45, 45, ...fill(9, 3)], 'Fog clears around 17:00');
says(fill(12, 45), 'Fog for the next 12 hours');
says([0, 0, ...fill(10, 3)], 'Clear until 16:00');
says(fill(12, 0), 'Clear for the next 12 hours');
says([0, 0, 0, 0, ...fill(8, 2)], 'Clear for the next 12 hours');      // a few clouds at night: the ribbon shows one night
says([2, 2, 2, 2, ...fill(8, 2)], 'Dry for the next 12 hours');        // ... but that is no clearing up
says([3, 3, 3, ...fill(9, 0)], 'Clearing up around 17:00');
says(fill(12, 3), 'Dry for the next 12 hours');
says(fill(5, 3), 'Dry for the next 5 hours');
says([], '');
check(() => assert.equal(story.hourSentence([{ time: '2 PM', code: 0, isDay: true }, { time: '3 PM', code: 3, isDay: true }]), 'Clear until 3 PM'));

// The first hour is now: what is measured, not what was forecast.
check(() => {
    const list = story.hours({ temperature_2m: 27.4, weather_code: 63, is_day: 0 }, hours(fill(14, 3)));
    assert.equal(list.length, 12);
    assert.deepEqual([list[0].temperature, list[0].code, list[0].isDay, list[0].time], [27.4, 63, false, '14:00']);
    assert.deepEqual([list[1].temperature, list[1].code, list[1].isDay], [20, 3, true]);
});
check(() => assert.equal(story.hours({}, hours([3]))[0].code, 3));      // nothing measured: the forecast
check(() => assert.equal(story.hours({ weather_code: 0 }, hours([3]))[0].temperature, 20));
check(() => assert.deepEqual(plain(story.hours(undefined, undefined)), []));

// Equal hours are one piece; day and night of the same clear sky are two.
check(() => assert.deepEqual(plain(story.ribbon(hours([0, 0, 0, 0, 0, 2, 3, 3]))).map((p) => [p.scene, p.start, p.count]),
                             [['clear', 0, 4], ['night', 4, 2], ['cloudy', 6, 2]]));
check(() => assert.equal(plain(story.ribbon(hours([61, 80, 65]))).length, 1));
check(() => assert.deepEqual(plain(story.ribbon([])), []));

// ---- the days: 2026-12-24 is a Thursday
const days = (codes, highs, lows) => codes.map((code, i) => ({ day: '?', date: `2026-12-${24 + i}`, code,
    maximum: highs[i], minimum: (lows || highs.map((h) => h - 8))[i] }));
const tells = (codes, highs, want, freezing) => check(() => assert.equal(story.daySentence(days(codes, highs), freezing), want));
const mild = [31, 32, 32, 32, 32];

tells([63, 80, 95, 1, 0], mild, 'Dry again from Sunday');
tells([63, 0, 0, 0, 0], mild, 'Dry again from tomorrow');
tells([63, 0, 0, 0, 63], [31, 32, 34, 32, 32], 'Saturday is the warmest, 34°'); // dry days, but not for good
tells([0, 0, 63, 63, 0], mild, 'Rain from Saturday');
tells([0, 0, 63, 0, 63], mild, 'Rain on Saturday');
tells([0, 95, 0, 0, 0], mild, 'Rain tomorrow');
tells([0, 63, 63, 0, 0], mild, 'Rain from tomorrow');
tells([0, 0, 0, 0, 73], mild, 'Snow on Monday');
tells([0, 0, 0, 0, 0], [31, 34, 34, 34, 35], 'Warmer tomorrow, 34°');
tells([0, 0, 0, 0, 0], [31, 28, 28, 28, 28], 'Cooler tomorrow, 28°');
tells([0, 0, 0, 0, 0], [80, 84, 84, 84, 90], 'Monday is the warmest, 90°', 32);  // 4 °F is not much
tells([0, 0, 0, 0, 0], [80, 85, 85, 85, 90], 'Warmer tomorrow, 85°', 32);
tells([0, 0, 0, 0, 0], [31, 31, 31, 34, 33], 'Sunday is the warmest, 34°');
tells([0, 0, 0, 0, 0], [33, 32, 31, 31, 30], 'Today is the warmest, 33°');
tells([0, 0, 0, 0, 0], [31, 33, 31, 31, 30], 'Tomorrow is the warmest, 33°');
tells([0, 0, 0, 0, 0], [31, 31.4, 31, 31, 30.6], 'Around 31° every day');
tells([73, 73, 73, 0, 73], [-1, -2, 0, 2, -1], 'Above freezing on Sunday');
tells([73, 73, 0, 0, 0], [-1, 2, 2, 2, 2], 'Above freezing tomorrow');
tells([73, 73, 73, 0, 0], [-1, -2, -1, -2, -2], 'Dry again from Sunday');
tells([0, 0, 0, 0, 0], [30, 28, 34, 28, 28], 'Above freezing on Saturday', 32);
tells([0], [31], '');
check(() => assert.equal(story.daySentence([]), ''));
check(() => assert.equal(story.daySentence(undefined), ''));
check(() => assert.equal(story.daySentence([{ code: 0, maximum: null }, { code: 0, maximum: undefined }]), ''));

// ---- small things
check(() => assert.deepEqual([-6.4, -0.4, 0, 27.5, 33].map(story.degrees), ['−6°', '0°', '0°', '28°', '33°']));
check(() => assert.deepEqual([null, undefined, '', 'x', NaN].map(story.degrees), Array(5).fill('–')));
check(() => assert.deepEqual(['2026-12-24', '2026-12-27', '2027-01-01T00:00', 'x', undefined].map(story.weekday),
                             ['Thursday', 'Sunday', 'Friday', '', '']));

// The bars share one scale.
check(() => {
    const b = story.bars(days([0, 0, 0], [30, 34, 32], [24, 24, 26]));
    assert.deepEqual([b.high, b.low], [34, 24]);
    assert.deepEqual(plain(b.rows).map((r) => [r.from, r.size]), [[0.4, 0.6], [0, 1], [0.2, 0.6]]);
    assert.equal(b.rows[1].day.date, '2026-12-25');
    assert.equal(b.place(29), 0.5);
});
check(() => {   // every day the same, and a day without numbers
    const b = story.bars(days([0, 0], [20, 20], [20, 20]));
    assert.deepEqual(plain(b.rows).map((r) => [r.from, r.size]), [[0, 0], [0, 0]]);
    const gap = story.bars([{ maximum: null, minimum: 3 }, { maximum: 9, minimum: 3 }]);
    assert.deepEqual(plain(gap.rows).map((r) => [r.from, r.size]), [[0, 0], [0, 1]]);
    assert.deepEqual(plain(story.bars(undefined).rows), []);
});

console.log(`WeatherStory tests passed (${cases} cases).`);
