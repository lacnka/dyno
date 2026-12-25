#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/PowerRules.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// minutes and options
check(() => assert.equal(m.minutesLabel(0), 'Never'));
check(() => assert.equal(m.minutesLabel(1), '1 minute'));
check(() => assert.equal(m.minutesLabel(15), '15 minutes'));
check(() => assert.equal(m.minutesLabel(60), '1 hour'));
check(() => assert.equal(m.minutesLabel(120), '2 hours'));
check(() => assert.equal(m.minutesLabel(90), '1 h 30 min'));
check(() => {
    const options = plain(m.idleOptions('After'));
    assert.equal(options.length, m.IDLE_CHOICES.length);
    assert.deepEqual(options[0], { value: '0', label: 'Never' });
    assert.deepEqual(options[4], { value: '5', label: 'After 5 minutes' });
    assert.ok(options.every(o => typeof o.value === 'string'));
});
check(() => assert.ok(m.validLevel(5) && m.validLevel(50) && !m.validLevel(4) && !m.validLevel(51) && !m.validLevel(12.5)));

// saverWanted
const want = (o) => m.saverWanted(Object.assign({ available: true, onBattery: true, percent: 60, onBatteryRule: false, belowPercent: 0 }, o));
check(() => assert.equal(want({}), false));
check(() => assert.equal(want({ onBatteryRule: true }), true));
check(() => assert.equal(want({ onBatteryRule: true, onBattery: false }), false));
check(() => assert.equal(want({ onBatteryRule: true, available: false }), false));
check(() => assert.equal(want({ belowPercent: 20, percent: 21 }), false));
check(() => assert.equal(want({ belowPercent: 20, percent: 20 }), true));
check(() => assert.equal(want({ belowPercent: 20, percent: 5, onBattery: false }), false, 'charging needs no saving'));
check(() => assert.equal(want({ belowPercent: 20, percent: -1 }), false));
check(() => assert.equal(m.saverWanted(null), false));

// saverStep: unplugged on Balanced -> eco; our change arrives; plugged -> back
let st = m.freshSaver();
let r = m.saverStep(st, true, 'lite');
check(() => assert.equal(r.setMode, 'eco'));
check(() => assert.deepEqual(plain(r.state), { auto: true, previous: 'lite', pending: true, settled: false }));
st = r.state;
r = m.saverStep(st, true, 'lite');            // the change has not arrived yet
check(() => assert.equal(r.setMode, ''));
check(() => assert.equal(r.state.auto, true, 'a late change is not taken as the user\'s'));
r = m.saverStep(r.state, true, 'eco');        // it arrived
check(() => assert.equal(r.setMode, '') );
check(() => assert.equal(r.state.pending, false));
r = m.saverStep(r.state, false, 'eco');       // plugged in
check(() => assert.equal(r.setMode, 'lite'));
check(() => assert.deepEqual(plain(r.state), plain(m.freshSaver())));

// performance comes back too
r = m.saverStep(m.freshSaver(), true, 'max');
check(() => assert.equal(r.setMode, 'eco'));
r = m.saverStep(m.saverStep(r.state, true, 'eco').state, false, 'eco');
check(() => assert.equal(r.setMode, 'max'));

// the user picks Balanced while the saver is on: kept, and not set back later
r = m.saverStep(m.freshSaver(), true, 'lite');
r = m.saverStep(r.state, true, 'eco');
r = m.saverStep(r.state, true, 'lite');
check(() => assert.equal(r.setMode, ''));
check(() => assert.equal(r.state.auto, false));
check(() => assert.equal(r.state.settled, true));
r = m.saverStep(r.state, true, 'lite');       // still on battery: not forced again
check(() => assert.equal(r.setMode, ''));
r = m.saverStep(r.state, false, 'lite');      // plugged in: nothing to undo
check(() => assert.equal(r.setMode, ''));
check(() => assert.deepEqual(plain(r.state), plain(m.freshSaver())));
r = m.saverStep(r.state, true, 'lite');       // next unplug: the rule works again
check(() => assert.equal(r.setMode, 'eco'));

// already on Power saver by hand: nothing to set, nothing to undo
r = m.saverStep(m.freshSaver(), true, 'eco');
check(() => assert.equal(r.setMode, ''));
check(() => assert.equal(r.state.auto, false));
check(() => assert.equal(m.saverStep(r.state, false, 'eco').setMode, ''));

// no power-profiles-daemon
check(() => assert.equal(m.saverStep(m.freshSaver(), true, 'unknown').setMode, ''));

// plugged in before our change arrived: the previous mode is still set back
r = m.saverStep(m.freshSaver(), true, 'lite');
check(() => assert.equal(m.saverStep(r.state, false, 'lite').setMode, 'lite'));

// not wanted and not active: nothing
check(() => assert.equal(m.saverStep(m.freshSaver(), false, 'lite').setMode, ''));
check(() => assert.equal(m.saverStep(undefined, true, 'lite').setMode, 'eco'));

// noticeStep
const input = (o) => Object.assign({ available: true, discharging: true, percent: 60, lowEnabled: true, level: 15, fullEnabled: true, full: false }, o);
let n = m.noticeStep(m.freshNotices(), input({ percent: 16 }));
check(() => assert.equal(n.notify, ''));
n = m.noticeStep(n.state, input({ percent: 15 }));
check(() => assert.equal(n.notify, 'low'));
n = m.noticeStep(n.state, input({ percent: 14 }));
check(() => assert.equal(n.notify, '', 'once'));
n = m.noticeStep(n.state, input({ percent: 5 }));
check(() => assert.equal(n.notify, 'critical'));
n = m.noticeStep(n.state, input({ percent: 3 }));
check(() => assert.equal(n.notify, ''));
n = m.noticeStep(n.state, input({ percent: 4, discharging: false }));   // plugged in
check(() => assert.equal(n.notify, ''));
check(() => assert.deepEqual(plain(n.state), { low: false, critical: false, full: false }));
n = m.noticeStep(n.state, input({ percent: 10 }));                     // unplugged again, still low
check(() => assert.equal(n.notify, 'low'));
// already very low at start: only the critical one
n = m.noticeStep(m.freshNotices(), input({ percent: 4 }));
check(() => assert.equal(n.notify, 'critical'));
check(() => assert.equal(m.noticeStep(n.state, input({ percent: 4 })).notify, ''));
// level 5: one notice only
n = m.noticeStep(m.freshNotices(), input({ percent: 5, level: 5 }));
check(() => assert.equal(n.notify, 'low'));
check(() => assert.equal(m.noticeStep(n.state, input({ percent: 2, level: 5 })).notify, ''));
// off, unknown, no battery
check(() => assert.equal(m.noticeStep(m.freshNotices(), input({ percent: 3, lowEnabled: false })).notify, ''));
check(() => assert.equal(m.noticeStep(m.freshNotices(), input({ percent: -1 })).notify, ''));
check(() => assert.equal(m.noticeStep(m.freshNotices(), input({ available: false, percent: 3 })).notify, ''));
check(() => assert.equal(m.noticeStep(m.freshNotices(), input({ percent: 15, level: 99 })).notify, 'low', 'a bad level falls back to 15'));
// full
n = m.noticeStep(m.freshNotices(), input({ discharging: false, full: true, percent: 100 }));
check(() => assert.equal(n.notify, 'full'));
check(() => assert.equal(m.noticeStep(n.state, input({ discharging: false, full: true, percent: 100 })).notify, ''));
n = m.noticeStep(n.state, input({ percent: 99 }));                     // unplugged
n = m.noticeStep(n.state, input({ discharging: false, full: true, percent: 100 }));
check(() => assert.equal(n.notify, 'full', 'again after time on battery'));
check(() => assert.equal(m.noticeStep(m.freshNotices(), input({ discharging: false, full: true, fullEnabled: false })).notify, ''));

// commands
check(() => assert.deepEqual(plain(m.noticeCommand('low', 14.6, '1 hr 5 min remaining')),
    ['notify-send', '--app-name=DynoShell', '--urgency=normal', '--icon=battery-low', 'Battery low', '15% left (1 hr 5 min remaining). Plug in the charger soon.']));
check(() => assert.deepEqual(plain(m.noticeCommand('critical', 4, 'On battery')).slice(2, 6),
    ['--urgency=critical', '--icon=battery-caution', 'Battery almost empty', '4% left. Plug in the charger now or save your work.']));
check(() => assert.equal(m.noticeCommand('full', 100, '')[4], 'Battery fully charged'));
check(() => assert.deepEqual(plain(m.noticeCommand('other', 1, '')), []));
check(() => assert.deepEqual(plain(m.screensCommand(false)), ['hyprctl', 'eval', 'hl.dispatch(hl.dsp.dpms({ action = "off" }))']));
check(() => assert.equal(m.screensCommand(true)[2], 'hl.dispatch(hl.dsp.dpms({ action = "on" }))'));

// suspend
check(() => assert.equal(m.suspendAllowed(false, false, false), true));
check(() => assert.equal(m.suspendAllowed(true, true, true), true));
check(() => assert.equal(m.suspendAllowed(false, true, true), false));
check(() => assert.equal(m.suspendAllowed(true, true, false), false, 'a desktop never counts as on battery'));

// summary
check(() => assert.equal(m.idleSummary(0, 0, 0), 'Nothing happens when you leave the computer alone.'));
check(() => assert.equal(m.idleSummary(5, 10, 30), 'When you leave the computer alone: lock after 5 minutes, then screens off after 10 minutes, then sleep after 30 minutes.'));
check(() => assert.equal(m.idleSummary(10, 3, 0), 'When you leave the computer alone: screens off after 3 minutes, then lock after 10 minutes.'));

// devices
check(() => assert.equal(m.deviceKind(5), 'Mouse'));
check(() => assert.equal(m.deviceKind(19), 'Headphones'));
check(() => assert.equal(m.deviceKind(99), 'Device'));
check(() => assert.equal(m.devicePercent(0.42), 42));
check(() => assert.equal(m.devicePercent(85), 85));
check(() => assert.equal(m.devicePercent(140), 100));
check(() => assert.equal(m.devicePercent(-1), -1));
check(() => assert.equal(m.devicePercent('x'), -1));

// Charging blink (R46): drawn in steps of at least 100 ms, never every screen refresh.
check(() => assert.ok(m.BLINK_FRAME_MS >= 100));
check(() => assert.equal(m.blinkPulse(0, 2000), 1));
check(() => assert.ok(Math.abs(m.blinkPulse(2000, 2000) - m.BLINK_LOW) < 1e-9));
check(() => assert.ok(Math.abs(m.blinkPulse(4000, 2000) - 1) < 1e-9));
check(() => assert.ok(Math.abs(m.blinkPulse(1000, 2000) - (1 + m.BLINK_LOW) / 2) < 1e-9));
check(() => assert.ok(m.blinkPulse(500, 1200) < 1 && m.blinkPulse(500, 1200) > m.BLINK_LOW));
// Dims, then brightens again: it never goes outside BLINK_LOW..1.
check(() => {
    for (let t = 0; t <= 4000; t += m.BLINK_FRAME_MS) {
        const p = m.blinkPulse(t, 2000);
        assert.ok(p >= m.BLINK_LOW - 1e-9 && p <= 1 + 1e-9, `t=${t}: ${p}`);
        if (t > 0 && t <= 2000) assert.ok(p < m.blinkPulse(t - m.BLINK_FRAME_MS, 2000));
    }
});
check(() => assert.equal(m.blinkPulse(100, 0), 1));
check(() => assert.equal(m.blinkPulse('x', 2000), 1));
check(() => assert.equal(m.blinkPulse(100, -5), 1));

// R75: the saver after a restart
check(() => assert.deepEqual(plain(m.keptSaver('')), plain(m.freshSaver())));
check(() => assert.deepEqual(plain(m.keptSaver('eco')), plain(m.freshSaver())));
check(() => assert.equal(m.saverStep(m.keptSaver('max'), false, 'eco').setMode, 'max'));
check(() => assert.equal(m.saverStep(m.keptSaver('max'), false, 'lite').setMode, '', 'changed by hand meanwhile'));
check(() => assert.equal(m.saverStep(m.keptSaver('max'), true, 'eco').setMode, ''));

console.log(`ok   power-rules: ${cases} cases`);
