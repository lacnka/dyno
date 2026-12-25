#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/ConnectivityModel.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// ---- signal ---------------------------------------------------------------
check(() => assert.equal(m.signalPercent(0.5), 50));
check(() => assert.equal(m.signalPercent(1), 100));
check(() => assert.equal(m.signalPercent(0), 0));
check(() => assert.equal(m.signalPercent(1.7), 100));
check(() => assert.equal(m.signalPercent(-0.4), 0));
check(() => assert.equal(m.signalPercent(0.666), 67));
for (const odd of [undefined, null, NaN, 'x', {}, Infinity])
    check(() => assert.equal(m.signalPercent(odd), 0, String(odd)));

check(() => assert.equal(m.signalWord(100), 'Excellent'));
check(() => assert.equal(m.signalWord(75), 'Excellent'));
check(() => assert.equal(m.signalWord(74), 'Good'));
check(() => assert.equal(m.signalWord(50), 'Good'));
check(() => assert.equal(m.signalWord(49), 'Fair'));
check(() => assert.equal(m.signalWord(25), 'Fair'));
check(() => assert.equal(m.signalWord(24), 'Weak'));
check(() => assert.equal(m.signalWord(0), 'Weak'));

check(() => assert.deepEqual([0, 1, 24, 25, 49, 50, 74, 75, 100].map(m.signalBars), [0, 1, 1, 2, 2, 3, 3, 4, 4]));
check(() => assert.equal(m.signalBars(NaN), 0));

// ---- security -------------------------------------------------------------
check(() => assert.equal(m.securityLabel('psk'), 'WPA/WPA2'));
check(() => assert.equal(m.securityLabel('sae'), 'WPA3'));
check(() => assert.equal(m.securityLabel('open'), 'Open'));
check(() => assert.equal(m.securityLabel('nonsense'), 'Unknown security'));
check(() => assert.equal(m.securityLabel('toString'), 'Unknown security'));

check(() => assert.equal(m.needsPassword('psk', false), true));
check(() => assert.equal(m.needsPassword('sae', false), true));
check(() => assert.equal(m.needsPassword('wep', false), true));
check(() => assert.equal(m.needsPassword('psk', true), false));
check(() => assert.equal(m.needsPassword('open', false), false));
check(() => assert.equal(m.needsPassword('owe', false), false));
check(() => assert.equal(m.needsPassword('eap', false), false));

check(() => assert.equal(m.needsExternalSetup('eap', false), true));
check(() => assert.equal(m.needsExternalSetup('eap', true), false));
check(() => assert.equal(m.needsExternalSetup('psk', false), false));

// ---- password -------------------------------------------------------------
check(() => assert.equal(m.passwordProblem('psk', ''), 'Enter the password.'));
check(() => assert.equal(m.passwordProblem('psk', undefined), 'Enter the password.'));
check(() => assert.equal(m.passwordProblem('psk', '1234567'), 'A WPA password has at least 8 characters.'));
check(() => assert.equal(m.passwordProblem('psk', '12345678'), ''));
check(() => assert.equal(m.passwordProblem('psk', 'x'.repeat(63)), ''));
check(() => assert.equal(m.passwordProblem('psk', 'x'.repeat(64)), 'A WPA password has at most 63 characters.'));
check(() => assert.equal(m.passwordProblem('psk', 'a'.repeat(64)), '')); // 64 hex digits is a raw key
check(() => assert.equal(m.passwordProblem('psk', 'g'.repeat(64)), 'A WPA password has at most 63 characters.'));
check(() => assert.equal(m.passwordProblem('sae', 'x'), ''));
check(() => assert.equal(m.passwordProblem('sae', ''), 'Enter the password.'));
for (const len of [5, 13, 10, 26])
    check(() => assert.equal(m.passwordProblem('wep', 'a'.repeat(len)), '', 'wep ' + len));
check(() => assert.match(m.passwordProblem('wep', 'abcd'), /WEP key/));

// ---- wifi state, text, actions -------------------------------------------
check(() => assert.equal(m.wifiState('connected', true), 'connected'));
check(() => assert.equal(m.wifiState('connecting', false), 'connecting'));
check(() => assert.equal(m.wifiState('disconnecting', true), 'disconnecting'));
check(() => assert.equal(m.wifiState('disconnected', true), 'saved'));
check(() => assert.equal(m.wifiState('disconnected', false), 'available'));
check(() => assert.equal(m.wifiState('unknown', false), 'available'));

check(() => assert.equal(m.failureText('needs-password'), 'The password was not accepted.'));
check(() => assert.equal(m.failureText('auth-timeout'), 'Authentication timed out.'));
check(() => assert.equal(m.failureText('whatever'), 'Could not connect.'));
check(() => assert.equal(m.failureText('constructor'), 'Could not connect.'));

check(() => assert.equal(m.wifiStatusText('connected', 'psk', 90, ''), 'Connected · WPA/WPA2 · Excellent (90 %)'));
check(() => assert.equal(m.wifiStatusText('saved', 'sae', 30, ''), 'Saved · WPA3 · Fair (30 %)'));
check(() => assert.equal(m.wifiStatusText('available', 'open', 10, ''), 'Open · Weak (10 %)'));
check(() => assert.equal(m.wifiStatusText('connecting', 'psk', 60, ''), 'Connecting... · WPA/WPA2 · Good (60 %)'));
check(() => assert.equal(m.wifiStatusText('saved', 'psk', 60, 'Could not connect.'), 'Could not connect. · WPA/WPA2 · Good (60 %)'));
check(() => assert.equal(m.wifiShortText('connected', 'psk', 90, ''), 'Connected · WPA · 90%'));
check(() => assert.equal(m.wifiShortText('saved', 'eap', 30, ''), 'Saved · Enterprise · 30%'));
check(() => assert.equal(m.wifiShortText('available', 'sae', 10, ''), 'Available · WPA3 · 10%'));
check(() => assert.equal(m.wifiShortText('available', 'eap', 10, ''), 'Enterprise · see Settings'));
check(() => assert.equal(m.wifiShortText('saved', 'psk', 60, 'Could not connect.'), 'Could not connect. · WPA · 60%'));

check(() => assert.deepEqual(plain(m.wifiActions('connected', 'psk', true)), ['disconnect']));
check(() => assert.deepEqual(plain(m.wifiActions('connecting', 'psk', false)), ['cancel']));
check(() => assert.deepEqual(plain(m.wifiActions('disconnecting', 'psk', true)), []));
check(() => assert.deepEqual(plain(m.wifiActions('saved', 'psk', true)), ['connect', 'forget']));
check(() => assert.deepEqual(plain(m.wifiActions('available', 'psk', false)), ['connect']));
check(() => assert.deepEqual(plain(m.wifiActions('available', 'eap', false)), []));
check(() => assert.deepEqual(plain(m.wifiActions('saved', 'eap', true)), ['connect', 'forget']));

// ---- wifi grouping --------------------------------------------------------
const net = (name, signal, o = {}) => ({ name, signal, connected: false, known: false, ...o });

check(() => {
    const g = plain(m.groupWifi([
        net('Cafe', 40),
        net('Home', 90, { known: true }),
        net('Office', 70, { connected: true, known: true }),
        net('Neighbour', 80),
        net('Hotel', 80, { known: true }),
    ]));
    assert.deepEqual(g.connected.map(n => n.name), ['Office']);
    assert.deepEqual(g.saved.map(n => n.name), ['Home', 'Hotel']);
    assert.deepEqual(g.available.map(n => n.name), ['Neighbour', 'Cafe']);
});
check(() => {
    // Equal signal: by name.
    const g = plain(m.groupWifi([net('b', 50), net('a', 50), net('c', 50)]));
    assert.deepEqual(g.available.map(n => n.name), ['a', 'b', 'c']);
});
check(() => {
    // Hidden networks (no name) are left out.
    const g = plain(m.groupWifi([net('', 80), net('   ', 80), net(undefined, 80), net('Real', 10)]));
    assert.deepEqual(g.available.map(n => n.name), ['Real']);
});
check(() => {
    // The same name twice keeps the stronger one.
    const g = plain(m.groupWifi([net('Dup', 20), net('Dup', 70)]));
    assert.equal(g.available.length, 1);
    assert.equal(g.available[0].signal, 70);
});
check(() => {
    // ...but a connected entry wins over a stronger one.
    const g = plain(m.groupWifi([net('Dup', 90), net('Dup', 20, { connected: true })]));
    assert.equal(g.connected.length, 1);
    assert.equal(g.available.length, 0);
});
check(() => assert.deepEqual(plain(m.groupWifi(null)), { connected: [], saved: [], available: [] }));
check(() => assert.deepEqual(plain(m.groupWifi([null, undefined, 5])), { connected: [], saved: [], available: [] }));

// ---- bluetooth ------------------------------------------------------------
check(() => assert.equal(m.deviceTitle('Buds', 'Model X', 'AA:BB'), 'Buds'));
check(() => assert.equal(m.deviceTitle('  ', 'Model X', 'AA:BB'), 'Model X'));
check(() => assert.equal(m.deviceTitle('', '', 'AA:BB'), 'AA:BB'));
check(() => assert.equal(m.deviceTitle(undefined, null, ''), 'Unknown device'));

check(() => assert.equal(m.bluetoothState('connected', true, false), 'connected'));
check(() => assert.equal(m.bluetoothState('connecting', true, false), 'connecting'));
check(() => assert.equal(m.bluetoothState('disconnecting', true, false), 'disconnecting'));
check(() => assert.equal(m.bluetoothState('disconnected', false, true), 'pairing'));
check(() => assert.equal(m.bluetoothState('disconnected', true, false), 'paired'));
check(() => assert.equal(m.bluetoothState('disconnected', false, false), 'available'));

check(() => assert.equal(m.bluetoothStatusText('connected', 0.8), 'Connected · Battery 80 %'));
check(() => assert.equal(m.bluetoothStatusText('connected', -1), 'Connected'));
check(() => assert.equal(m.bluetoothStatusText('paired', undefined), 'Paired'));
check(() => assert.equal(m.bluetoothStatusText('available', 1.5), 'Available · Battery 100 %'));
check(() => assert.equal(m.bluetoothStatusText('pairing', 0), 'Pairing... · Battery 0 %'));
check(() => assert.equal(m.bluetoothStatusText('bogus', -1), 'Available'));

check(() => assert.deepEqual(plain(m.bluetoothActions('connected')), ['disconnect']));
check(() => assert.deepEqual(plain(m.bluetoothActions('paired')), ['connect', 'forget']));
check(() => assert.deepEqual(plain(m.bluetoothActions('available')), ['pair']));
check(() => assert.deepEqual(plain(m.bluetoothActions('pairing')), ['cancel']));
check(() => assert.deepEqual(plain(m.bluetoothActions('connecting')), []));
check(() => assert.deepEqual(plain(m.bluetoothActions('disconnecting')), []));

check(() => {
    const dev = (name, state, paired) => ({ name, state, paired });
    const g = plain(m.groupBluetooth([
        dev('Zed', 'available', false), dev('Buds', 'connected', true), dev('Mouse', 'paired', true),
        dev('Alpha', 'connecting', true), dev('Phone', 'available', false),
    ]));
    assert.deepEqual(g.connected.map(d => d.name), ['Buds']);
    assert.deepEqual(g.paired.map(d => d.name), ['Alpha', 'Mouse']);
    assert.deepEqual(g.nearby.map(d => d.name), ['Phone', 'Zed']);
});
check(() => assert.deepEqual(plain(m.groupBluetooth(undefined)), { connected: [], paired: [], nearby: [] }));

// ---- bluetooth details ------------------------------------------------------
check(() => assert.equal(m.bluetoothKind('audio-headset'), 'Headset'));
check(() => assert.equal(m.bluetoothKind('audio-headphones'), 'Headphones'));
check(() => assert.equal(m.bluetoothKind('audio-card'), 'Speaker'));
check(() => assert.equal(m.bluetoothKind('input-keyboard'), 'Keyboard'));
check(() => assert.equal(m.bluetoothKind('input-mouse'), 'Mouse'));
check(() => assert.equal(m.bluetoothKind('input-gaming'), 'Game controller'));
check(() => assert.equal(m.bluetoothKind('phone'), 'Phone'));
check(() => assert.equal(m.bluetoothKind('Computer'), 'Computer'));
check(() => assert.equal(m.bluetoothKind('input-unknownthing'), 'Input device'));
check(() => assert.equal(m.bluetoothKind('something-else'), 'Other'));
check(() => assert.equal(m.bluetoothKind(''), 'Unknown'));
check(() => assert.equal(m.bluetoothKind(undefined), 'Unknown'));
check(() => assert.equal(m.bluetoothKind('phonebook'), 'Phone'));
check(() => assert.equal(m.batteryText(0.8), '80 %'));
check(() => assert.equal(m.batteryText(1.4), '100 %'));
check(() => assert.equal(m.batteryText(0), '0 %'));
check(() => assert.equal(m.batteryText(-1), ''));
check(() => assert.equal(m.batteryText(undefined), ''));
check(() => assert.equal(m.batteryText(null), ''));
check(() => assert.equal(m.deviceNameProblem('Buds'), ''));
check(() => assert.equal(m.deviceNameProblem('   '), 'Type a name.'));
check(() => assert.equal(m.deviceNameProblem(undefined), 'Type a name.'));
check(() => assert.equal(m.deviceNameProblem('x'.repeat(65)), 'Use at most 64 characters.'));
check(() => assert.equal(m.deviceNameProblem('x'.repeat(64)), ''));
check(() => assert.equal(m.bluetoothPairingText(true, true, true, false), 'Paired and bonded, trusted'));
check(() => assert.equal(m.bluetoothPairingText(true, false, false, false), 'Paired'));
check(() => assert.equal(m.bluetoothPairingText(false, false, false, false), 'Not paired'));
check(() => assert.equal(m.bluetoothPairingText(true, true, true, true), 'Blocked'));

// ---- network --------------------------------------------------------------
check(() => assert.equal(m.internetText('full'), 'Connected to the internet'));
check(() => assert.equal(m.internetText('limited'), 'Connected, but the internet may not be reachable'));
check(() => assert.equal(m.internetText('portal'), 'Sign-in needed (captive portal)'));
check(() => assert.equal(m.internetText('none'), 'Not connected'));
check(() => assert.equal(m.internetText('unknown'), 'Not checked'));
check(() => assert.equal(m.internetText('???'), 'Not checked'));

check(() => assert.equal(m.linkSpeedText(1000), '1 Gbit/s'));
check(() => assert.equal(m.linkSpeedText(2500), '2.5 Gbit/s'));
check(() => assert.equal(m.linkSpeedText(100), '100 Mbit/s'));
check(() => assert.equal(m.linkSpeedText(0), ''));
check(() => assert.equal(m.linkSpeedText(undefined), ''));
check(() => assert.equal(m.linkSpeedText(-5), ''));

check(() => assert.equal(m.wiredStatusText('connected', true), 'Connected'));
check(() => assert.equal(m.wiredStatusText('connecting', true), 'Connecting...'));
check(() => assert.equal(m.wiredStatusText('disconnected', false), 'Cable unplugged'));
check(() => assert.equal(m.wiredStatusText('disconnected', true), 'Not connected'));

const deq = (a, b, msg) => assert.deepEqual(plain(a), plain(b), msg);
// ---- R51: list options ------------------------------------------------------
check(() => {
    const g = plain(m.groupWifi([net('b', 90), net('a', 10), net('C', 50)], 'name'));
    deq(g.available.map(n => n.name), ['a', 'b', 'C']);
});
check(() => {
    const g = plain(m.groupWifi([net('b', 90), net('a', 10), net('C', 50)], 'signal'));
    deq(g.available.map(n => n.name), ['b', 'C', 'a']);
});
check(() => {
    const g = plain(m.groupWifi([net('b', 90), net('a', 10)], 'bogus'));
    deq(g.available.map(n => n.name), ['b', 'a'], 'an unknown order is the strongest-first default');
});
check(() => deq(m.visibleAvailable([net('a', 10), net('b', 25), net('c', 90)], false).map(n => n.name), ['a', 'b', 'c']));
check(() => deq(m.visibleAvailable([net('a', 10), net('b', 25), net('c', 90)], true).map(n => n.name), ['b', 'c']));
check(() => deq(plain(m.visibleAvailable([net('a', 24)], true)), []));
check(() => deq(plain(m.visibleAvailable(null, true)), []));
check(() => deq(m.visibleAvailable([null, net('x', 80)], true).map(n => n.name), ['x']));
check(() => assert.equal(m.hiddenWeakCount([net('a', 10), net('b', 5), net('c', 90)], true), 2));
check(() => assert.equal(m.hiddenWeakCount([net('a', 10)], false), 0));
check(() => assert.equal(m.hiddenWeakCount(undefined, true), 0));

check(() => assert.equal(m.hasRealName('Buds', ''), true));
check(() => assert.equal(m.hasRealName('', 'Model X'), true));
check(() => assert.equal(m.hasRealName('  ', undefined), false));
check(() => assert.equal(m.hasRealName(null, null), false));
const dev = (name, named) => ({ name, named });
check(() => deq(m.visibleNearby([dev('A', true), dev('11:22', false)], false).map(d => d.name), ['A', '11:22']));
check(() => deq(m.visibleNearby([dev('A', true), dev('11:22', false)], true).map(d => d.name), ['A']));
check(() => deq(m.visibleNearby([{ name: 'old' }], true).map(d => d.name), ['old'], 'no flag counts as named'));
check(() => deq(plain(m.visibleNearby(5, true)), []));

check(() => assert.equal(m.connectedSummary([]), 'No device is connected'));
check(() => assert.equal(m.connectedSummary(['Buds']), 'Buds is connected'));
check(() => assert.equal(m.connectedSummary(['Buds', ' ', 'Mouse']), 'Buds and Mouse are connected'));
check(() => assert.equal(m.connectedSummary(['A', 'B', 'C', 'D']), 'A, B and 2 more are connected'));
check(() => assert.equal(m.connectedSummary(null), 'No device is connected'));

check(() => deq(m.visibleTimeChoices(180).map(c => c.value), [60, 180, 300, 600, 0]));
check(() => deq(m.visibleTimeChoices(0).map(c => c.value), [60, 180, 300, 600, 0]));
check(() => {
    const list = m.visibleTimeChoices(120);
    deq(list.map(c => c.value), [60, 180, 300, 600, 120, 0]);
    assert.equal(list[4].label, '2 minutes');
});
check(() => assert.equal(m.visibleTimeChoices(45)[4].label, '45 seconds'));
check(() => deq(m.visibleTimeChoices('x').map(c => c.value), [60, 180, 300, 600, 0]));

check(() => assert.equal(m.signalSummary(82), 'Excellent signal · 82%'));
check(() => assert.equal(m.signalSummary(140), 'Excellent signal · 100%'));
check(() => assert.equal(m.signalSummary(undefined), 'Weak signal · 0%'));

check(() => assert.equal(m.internetHeading('full'), 'Online'));
check(() => assert.equal(m.internetHeading('none'), 'Offline'));
check(() => assert.equal(m.internetHeading('portal'), 'Sign-in needed'));
check(() => assert.equal(m.internetHeading('limited'), 'Limited connection'));
check(() => assert.equal(m.internetHeading(undefined), 'Status unknown'));

console.log(`ok   connectivity-model: ${cases} cases`);
