#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/WeatherModel.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// URLs
check(() => assert.equal(m.searchName('Jakarta, Indonesia'), 'Jakarta'));
check(() => assert.equal(m.geocodingUrl('', 'ID'), ''));
check(() => assert.equal(m.geocodingUrl('  ', 'ID'), ''));
check(() => assert.match(m.geocodingUrl('São Paulo, Brazil', 'br'), /name=S%C3%A3o%20Paulo.*&countryCode=br$/));
check(() => assert.ok(!m.geocodingUrl('Oslo', '').includes('countryCode')));
check(() => assert.ok(!m.geocodingUrl('Oslo', undefined).includes('countryCode')));

check(() => {
    const url = m.forecastUrl(-6.2, 106.8, 'fahrenheit', 'mph', 3);
    assert.match(url, /latitude=-6\.2&longitude=106\.8/);
    assert.match(url, /temperature_unit=fahrenheit&wind_speed_unit=mph/);
    assert.match(url, /forecast_days=3$/);
});
check(() => assert.match(m.forecastUrl(0, 0, 'kelvin', 'warp', 99), /temperature_unit=celsius&wind_speed_unit=kmh.*forecast_days=7$/));
check(() => assert.match(m.forecastUrl(0, 0, 'celsius', 'kmh', 'x'), /forecast_days=5$/));
check(() => assert.match(m.forecastUrl(0, 0, 'celsius', 'kmh', 0), /forecast_days=1$/));

// Geocoding
check(() => assert.equal(m.parseGeocoding({}), null));
check(() => assert.equal(m.parseGeocoding({ results: [] }), null));
check(() => assert.equal(m.parseGeocoding({ results: [{ name: 'X', latitude: 'a', longitude: 1 }] }), null));
check(() => assert.deepEqual(
    plain(m.parseGeocoding({ results: [{ name: 'Jakarta', latitude: -6.2, longitude: 106.8, admin1: 'Jakarta' }, { name: 'Other' }] })),
    { latitude: -6.2, longitude: 106.8, label: 'Jakarta, Jakarta' }));
check(() => assert.equal(
    m.parseGeocoding({ results: [{ name: 'Oslo', latitude: 59.9, longitude: 10.7, country: 'Norway' }] }).label, 'Oslo, Norway'));
check(() => assert.equal(
    m.parseGeocoding({ results: [{ name: 'Nowhere', latitude: 1, longitude: 2 }] }).label, 'Nowhere'));

// Forecast
check(() => assert.equal(m.formatHour('2026-12-18T14:00'), '14:00'));
check(() => assert.equal(m.formatHour('garbage'), ''));

const hours = [];
for (let h = 0; h < 48; ++h)
    hours.push(`2026-12-${18 + Math.floor(h / 24)}T${String(h % 24).padStart(2, '0')}:00`);
const sample = {
    current: { time: '2026-12-18T05:15', temperature_2m: 27, weather_code: 3, is_day: 0 },
    hourly: {
        time: hours,
        temperature_2m: hours.map((_, i) => 20 + i),
        precipitation_probability: hours.map(() => 10),
        weather_code: hours.map(() => 1),
    },
    daily: {
        time: ['2026-12-18', '2026-12-19', '2026-12-20'],
        weather_code: [1, 2, 3],
        temperature_2m_max: [31, 32, 33],
        temperature_2m_min: [23, 24, 25],
        sunrise: ['2026-12-18T05:50', '2026-12-19T05:50', '2026-12-20T05:51'],
        sunset: ['2026-12-18T18:00', '2026-12-19T18:00', '2026-12-20T18:01'],
    },
};

check(() => {
    const out = plain(m.parseForecast(sample, 4, 2, (d) => 'D' + d.slice(8)));
    assert.deepEqual(out.hourly.map(x => x.time), ['05:00', '06:00', '07:00', '08:00']);
    assert.equal(out.hourly[0].isDay, false);   // before sunrise 05:50
    assert.equal(out.hourly[1].isDay, true);
    assert.equal(out.hourly[0].temperature, 25);
    assert.deepEqual(out.daily.map(x => x.day), ['D18', 'D19']);
    assert.deepEqual(out.daily[1], { day: 'D19', date: '2026-12-19', code: 2, maximum: 32, minimum: 24 });
    assert.equal(out.current.temperature_2m, 27);
});
check(() => assert.equal(m.parseForecast(sample, 6, 5).daily.length, 3));          // capped by data
check(() => assert.equal(m.parseForecast(sample, 100, 5).hourly.length, 48 - 5));  // capped by data and 48 limit
check(() => assert.equal(m.parseForecast(sample, 3, 1).daily[0].day, '2026-12-18')); // default label
check(() => assert.equal(m.parseForecast({ current: {}, hourly: {} }, 6, 5), null));
check(() => assert.equal(m.parseForecast(null, 6, 5), null));
check(() => assert.equal(m.parseForecast({ current: { time: 'x' }, hourly: {}, daily: {} }, 6, 5), null));
check(() => assert.equal(m.isDayAt('2030-01-01T12:00', sample.daily), true));        // unknown date -> daytime
check(() => assert.equal(m.isDayAt('2026-12-18T18:00', sample.daily), false));       // sunset boundary is night
// R67: the hourly row follows the 12-hour clock setting.
check(() => assert.equal(m.formatHour('2026-12-18T14:00'), '14:00'));
check(() => assert.equal(m.formatHour('2026-12-18T14:00', false), '14:00'));
check(() => assert.equal(m.formatHour('2026-12-18T00:00', true), '12 AM'));
check(() => assert.equal(m.formatHour('2026-12-18T12:00', true), '12 PM'));
check(() => assert.equal(m.formatHour('2026-12-18T14:00', true), '2 PM'));
check(() => assert.equal(m.formatHour('2026-12-18T09:30', true), '9:30 AM'));
check(() => assert.equal(m.formatHour('nonsense', true), ''));
check(() => assert.deepEqual(plain(m.parseForecast(sample, 2, 1, null, true)).hourly.map(x => x.time), ['5 AM', '6 AM']));

console.log(`WeatherModel tests passed (${cases} cases).`);
