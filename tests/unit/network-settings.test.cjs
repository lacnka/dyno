#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/NetworkSettings.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };
const eq = (actual, expected, message) => check(() => assert.deepEqual(plain(actual), expected, message));

const UUID = '11111111-2222-3333-4444-555555555555';
const UUID2 = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';

// ---- terse output -----------------------------------------------------------

eq(m.splitTerse('a:b:c'), ['a', 'b', 'c']);
eq(m.splitTerse('a\\:b:c'), ['a:b', 'c'], 'an escaped colon stays in the value');
eq(m.splitTerse('a\\\\b:c'), ['a\\b', 'c'], 'an escaped backslash');
eq(m.splitTerse(''), ['']);
eq(m.splitTerse(null), ['']);
eq(m.splitTerse('trailing\\'), ['trailing\\'], 'a lone backslash at the end is kept');
eq(m.splitTerse('AA\\:BB\\:CC'), ['AA:BB:CC']);

const connections = [
    `Home:${UUID}:wifi:wlan0`,
    `Wired connection 1:${UUID2}:ethernet:enp1s0`,
    'My\\: VPN:99999999-2222-3333-4444-555555555555:vpn:',
    'wg0:88888888-2222-3333-4444-555555555555:wireguard:',
    'broken line',
    'x:not-a-uuid:wifi:',
    ''
].join('\n');

const parsed = plain(m.parseConnections(connections));
check(() => assert.equal(parsed.length, 4));
check(() => assert.deepEqual(parsed[0], { name: 'Home', uuid: UUID, type: 'wifi', kind: 'wifi', device: 'wlan0' }));
check(() => assert.equal(parsed[2].name, 'My: VPN'));
check(() => assert.equal(parsed[2].kind, 'vpn'));
check(() => assert.equal(parsed[3].kind, 'wireguard'));
eq(m.parseConnections(''), []);
eq(m.parseConnections(undefined), []);

check(() => assert.equal(m.kindOfType('802-11-wireless'), 'wifi'));
check(() => assert.equal(m.kindOfType('802-3-ethernet'), 'ethernet'));
check(() => assert.equal(m.kindOfType('bridge'), 'other'));
check(() => assert.equal(m.kindOfType(undefined), 'other'));

// ---- finding the profile of a network ---------------------------------------

const list = m.parseConnections([
    `Home:${UUID}:wifi:`,
    `Home:${UUID2}:wifi:wlan0`,
    'Cafe:33333333-2222-3333-4444-555555555555:wifi:',
    'Wired connection 1:44444444-2222-3333-4444-555555555555:ethernet:',
    'Office LAN:55555555-2222-3333-4444-555555555555:ethernet:enp1s0'
].join('\n'));

check(() => assert.equal(m.findProfile(list, 'wifi', 'Home', 'wlan0').uuid, UUID2, 'the active one is preferred'));
check(() => assert.equal(m.findProfile(list, 'wifi', 'Cafe', '').name, 'Cafe'));
check(() => assert.equal(m.findProfile(list, 'wifi', 'Nope', ''), null));
check(() => assert.equal(m.findProfile(list, 'ethernet', 'x', 'enp1s0').name, 'Office LAN', 'wired: by device'));
check(() => assert.equal(m.findProfile(list, 'ethernet', 'Wired connection 1', 'eth9').name, 'Wired connection 1'));
check(() => assert.equal(m.findProfile([{ name: 'Wired connection 1', uuid: UUID, kind: 'ethernet', device: '' }], 'ethernet', '', 'enp1s0').uuid, UUID, 'an unplugged cable: its only profile'));
check(() => assert.equal(m.findProfile([{ name: 'A', uuid: UUID, kind: 'ethernet', device: '' }, { name: 'B', uuid: UUID2, kind: 'ethernet', device: '' }], 'ethernet', '', 'enp1s0'), null, 'two profiles: no guess'));
check(() => assert.equal(m.findProfile(null, 'wifi', 'Home', ''), null));
check(() => assert.equal(m.findProfile(list, 'vpn', 'Home', ''), null, 'kind must match'));
{
    const numbered = [
        { name: 'Cafe Wifi 1', uuid: UUID, kind: 'wifi', device: '' },
        { name: 'Cafe Wifi 2', uuid: UUID2, kind: 'wifi', device: 'wlan0' },
        { name: 'Cafe Wifi Plus', uuid: UUID, kind: 'wifi', device: '' },
        { name: 'Bar 12345', uuid: UUID, kind: 'wifi', device: '' }
    ];
    check(() => assert.equal(m.findProfile(numbered, 'wifi', 'Cafe Wifi', '').uuid, UUID2, 'a numbered profile is found, the active one first'));
    check(() => assert.equal(m.findProfile(numbered, 'wifi', 'Cafe', ''), null, 'only a number may follow the name'));
    check(() => assert.equal(m.findProfile(numbered, 'wifi', 'Bar', ''), null, 'at most three digits'));
    check(() => assert.equal(m.findProfile(numbered, 'wifi', '', ''), null));
    check(() => assert.equal(m.findProfile(numbered.concat([{ name: 'Cafe Wifi', uuid: UUID, kind: 'wifi', device: '' }]), 'wifi', 'Cafe Wifi', '').name, 'Cafe Wifi', 'the bare name wins'));
    check(() => assert.equal(m.findProfile([{ name: 'Office 1', uuid: UUID, kind: 'ethernet', device: '' }], 'ethernet', 'Office', ''), null, 'Wi-Fi only'));
}

// ---- profile fields ----------------------------------------------------------

const profileText = [
    'connection.autoconnect:yes',
    'connection.autoconnect-priority:10',
    'connection.metered:yes',
    '802-11-wireless.cloned-mac-address:random',
    '802-11-wireless.mtu:auto',
    'ipv4.method:manual',
    'ipv4.addresses:192.168.1.50/24',
    'ipv4.gateway:192.168.1.1',
    'ipv4.dns:1.1.1.1,1.0.0.1',
    'ipv4.dns-search:home.lan',
    'ipv4.ignore-auto-dns:yes',
    'ipv6.dns:',
    'ipv6.ignore-auto-dns:no'
].join('\n');

const p = plain(m.parseProfile(profileText));
check(() => assert.equal(p.autoconnect, true));
check(() => assert.equal(p.priority, 10));
check(() => assert.equal(p.metered, 'yes'));
check(() => assert.equal(p.macMode, 'random'));
check(() => assert.equal(p.ipv4Method, 'manual'));
check(() => assert.equal(p.ipv4Address, '192.168.1.50'));
check(() => assert.equal(p.ipv4Prefix, 24));
check(() => assert.equal(p.ipv4Gateway, '192.168.1.1'));
check(() => assert.deepEqual(p.dns4, ['1.1.1.1', '1.0.0.1']));
check(() => assert.deepEqual(p.dnsSearch, ['home.lan']));
check(() => assert.equal(p.ignoreAutoDns, true));
check(() => assert.equal(p.mtu, 0));

const empty = plain(m.parseProfile(''));
check(() => assert.equal(empty.autoconnect, true, 'no answer: the default'));
check(() => assert.equal(empty.ipv4Method, 'auto'));
check(() => assert.equal(empty.metered, 'unknown'));
check(() => assert.deepEqual(empty.dns4, []));
check(() => assert.equal(m.parseProfile('connection.metered:guess-yes').metered, 'unknown', 'guessed values count as unknown'));
check(() => assert.equal(m.parseProfile('ipv4.gateway:--').ipv4Gateway, ''));
check(() => assert.equal(m.parseProfile('ipv4.addresses:--').ipv4Address, ''));
check(() => assert.equal(m.parseProfile('802-3-ethernet.mtu:1400').mtu, 1400));
check(() => assert.equal(m.parseProfile('802-11-wireless.mtu:1280').mtu, 1280));
check(() => assert.equal(m.parseProfile('connection.autoconnect:no').autoconnect, false));
check(() => assert.equal(m.parseProfile('connection.autoconnect-priority:abc').priority, 0));

// ---- device ---------------------------------------------------------------------

const dev = plain(m.parseDevice([
    'GENERAL.DEVICE:wlan0',
    'GENERAL.HWADDR:AA\\:BB\\:CC\\:00\\:11\\:22',
    'GENERAL.MTU:1500',
    'GENERAL.CONNECTION:Home',
    'IP4.ADDRESS[1]:192.168.1.50/24',
    'IP4.ADDRESS[2]:10.0.0.5/8',
    'IP4.GATEWAY:192.168.1.1',
    'IP4.DNS[1]:192.168.1.1',
    'IP4.DNS[2]:8.8.8.8',
    'IP4.DOMAIN[1]:home.lan',
    'IP6.ADDRESS[1]:fe80\\:\\:1/64'
].join('\n')));
check(() => assert.equal(dev.device, 'wlan0'));
check(() => assert.equal(dev.hardwareAddress, 'AA:BB:CC:00:11:22'));
check(() => assert.equal(dev.address, '192.168.1.50'));
check(() => assert.equal(dev.prefix, 24));
check(() => assert.equal(dev.gateway, '192.168.1.1'));
check(() => assert.deepEqual(dev.dns, ['192.168.1.1', '8.8.8.8']));
check(() => assert.deepEqual(dev.domains, ['home.lan']));
check(() => assert.deepEqual(dev.address6, ['fe80::1/64']));
check(() => assert.equal(dev.mtu, 1500));
const idle = plain(m.parseDevice('GENERAL.DEVICE:wlan0\nGENERAL.CONNECTION:--\nIP4.GATEWAY:--'));
check(() => assert.equal(idle.connection, ''));
check(() => assert.equal(idle.address, ''));
check(() => assert.equal(idle.gateway, ''));

// ---- access point ----------------------------------------------------------------

const wifi = [
    ' :Other:11:2462 MHz:130 Mbit/s:40:WPA2:11\\:22\\:33\\:44\\:55\\:66',
    '*:Home:36:5180 MHz:540 Mbit/s:82:WPA2 WPA3:AA\\:BB\\:CC\\:DD\\:EE\\:FF'
].join('\n');
const ap = plain(m.parseActiveAccessPoint(wifi));
check(() => assert.equal(ap.ssid, 'Home'));
check(() => assert.equal(ap.channel, 36));
check(() => assert.equal(ap.band, '5 GHz'));
check(() => assert.equal(ap.rate, '540 Mbit/s'));
check(() => assert.equal(ap.signal, 82));
check(() => assert.equal(ap.bssid, 'AA:BB:CC:DD:EE:FF'));
check(() => assert.equal(m.parseActiveAccessPoint(' :Other:11:2462 MHz:130 Mbit/s:40:WPA2:11\\:22\\:33\\:44\\:55\\:66'), null));
check(() => assert.equal(m.parseActiveAccessPoint(''), null));
check(() => assert.equal(m.bandFromFrequency('2412'), '2.4 GHz'));
check(() => assert.equal(m.bandFromFrequency('5955'), '6 GHz'));
check(() => assert.equal(m.bandFromFrequency('abc'), ''));

// ---- addresses -----------------------------------------------------------------------

for (const good of ['192.168.1.1', '10.0.0.1', '255.255.255.255', '0.0.0.0', '1.1.1.1'])
    check(() => assert.equal(m.validIPv4(good), true, good));

for (const bad of ['', '1.1.1', '1.1.1.1.1', '256.1.1.1', '1.1.1.01', 'a.b.c.d', '1.1.1.1 ', ' 1.1.1.1', '1..1.1', '-1.1.1.1', '1.1.1.1/24', null, undefined, '1.1.1.١'])
    check(() => assert.equal(m.validIPv4(bad), false, String(bad)));

for (const good of ['192.168.1.50', '10.1.2.3', '8.8.8.8'])
    check(() => assert.equal(m.usableIPv4(good), true, good));

for (const bad of ['0.0.0.0', '127.0.0.1', '224.0.0.1', '255.255.255.255', 'x'])
    check(() => assert.equal(m.usableIPv4(bad), false, bad));

for (const good of ['::1', 'fe80::1', '2001:db8::8a2e:370:7334', '2606:4700:4700::1111', '1:2:3:4:5:6:7:8', '::'])
    check(() => assert.equal(m.validIPv6(good), true, good));

for (const bad of ['', ':', ':::', '1::2::3', '12345::1', 'g::1', '1:2:3:4:5:6:7', '1:2:3:4:5:6:7:8:9', 'fe80::1%eth0', '1.1.1.1'])
    check(() => assert.equal(m.validIPv6(bad), false, bad));

// ---- masks ------------------------------------------------------------------------------

check(() => assert.equal(m.prefixFrom('24'), 24));
check(() => assert.equal(m.prefixFrom('/24'), 24));
check(() => assert.equal(m.prefixFrom(' 16 '), 16));
check(() => assert.equal(m.prefixFrom('255.255.255.0'), 24));
check(() => assert.equal(m.prefixFrom('255.255.0.0'), 16));
check(() => assert.equal(m.prefixFrom('255.255.255.255'), 32));
check(() => assert.equal(m.prefixFrom('255.255.255.252'), 30));
check(() => assert.equal(m.prefixFrom('255.0.255.0'), -1, 'holes in a mask'));
check(() => assert.equal(m.prefixFrom('0.0.0.0'), -1));
check(() => assert.equal(m.prefixFrom('0'), -1));
check(() => assert.equal(m.prefixFrom('33'), -1));
check(() => assert.equal(m.prefixFrom(''), -1));
check(() => assert.equal(m.prefixFrom('abc'), -1));
check(() => assert.equal(m.maskText(24), '255.255.255.0'));
check(() => assert.equal(m.maskText(20), '255.255.240.0'));
check(() => assert.equal(m.maskText(40), ''));
check(() => assert.equal(m.sameSubnet('192.168.1.50', '192.168.1.1', 24), true));
check(() => assert.equal(m.sameSubnet('192.168.1.50', '192.168.2.1', 24), false));
check(() => assert.equal(m.sameSubnet('192.168.1.50', '192.168.2.1', 16), true));

// ---- the manual IPv4 setup ----------------------------------------------------------------------

check(() => assert.equal(m.ipv4Problem('192.168.1.50', '255.255.255.0', '192.168.1.1'), ''));
check(() => assert.equal(m.ipv4Problem('192.168.1.50', '24', ''), '', 'no router is allowed'));
check(() => assert.notEqual(m.ipv4Problem('', '24', ''), ''));
check(() => assert.notEqual(m.ipv4Problem('999.1.1.1', '24', ''), ''));
check(() => assert.notEqual(m.ipv4Problem('192.168.1.50', '255.0.255.0', ''), ''));
check(() => assert.notEqual(m.ipv4Problem('192.168.1.50', '24', 'abc'), ''));
check(() => assert.notEqual(m.ipv4Problem('192.168.1.50', '24', '192.168.1.50'), ''));
check(() => assert.notEqual(m.ipv4Problem('192.168.1.50', '24', '192.168.2.1'), ''));
check(() => assert.notEqual(m.ipv4Problem('127.0.0.1', '24', ''), ''));

// ---- DNS -------------------------------------------------------------------------------------------

eq(m.parseDnsServers('1.1.1.1, 8.8.8.8'), { ok: true, v4: ['1.1.1.1', '8.8.8.8'], v6: [], problem: '' });
eq(m.parseDnsServers('1.1.1.1;1.1.1.1'), { ok: true, v4: ['1.1.1.1'], v6: [], problem: '' }, 'duplicates are dropped');
eq(m.parseDnsServers('2606:4700:4700::1111 1.1.1.1'), { ok: true, v4: ['1.1.1.1'], v6: ['2606:4700:4700::1111'], problem: '' });
eq(m.parseDnsServers(''), { ok: true, v4: [], v6: [], problem: '' });
check(() => assert.equal(m.parseDnsServers('1.1.1.1, nope').ok, false));
check(() => assert.match(m.parseDnsServers('1.1.1.1, nope').problem, /nope/));
check(() => assert.equal(m.parseDnsServers('0.0.0.0').ok, false));
check(() => assert.equal(m.parseDnsServers('::').ok, false));
check(() => assert.equal(m.parseDnsServers('1.1.1.1 2.2.2.2 3.3.3.3 4.4.4.4 5.5.5.5 6.6.6.6 7.7.7.7').ok, false, 'at most 6'));
check(() => assert.equal(m.parseDnsServers('$(reboot)').ok, false));
check(() => assert.equal(m.parseDnsServers('1.1.1.1\n--evil').ok, false));
check(() => assert.match(m.parseDnsServers('x'.repeat(500)).problem, /^"x{40}"/, 'long text is cut in the message'));

eq(m.parseDomains('home.lan, example.com'), { ok: true, domains: ['home.lan', 'example.com'], problem: '' });
eq(m.parseDomains(''), { ok: true, domains: [], problem: '' });
for (const bad of ['-bad.com', 'a b!.com', 'under_score..com', 'x'.repeat(64) + '.com', 'a;b$c', '../etc'])
    check(() => assert.equal(m.parseDomains(bad).ok, false, bad));
check(() => assert.equal(m.parseDomains('a.com b.com c.com d.com e.com f.com g.com').ok, false));

// ---- MTU, names, files ------------------------------------------------------------------------------

eq(m.parseMtu(''), { ok: true, mtu: 0, problem: '' });
eq(m.parseMtu(' auto '), { ok: true, mtu: 0, problem: '' });
eq(m.parseMtu('1500'), { ok: true, mtu: 1500, problem: '' });
eq(m.parseMtu('576'), { ok: true, mtu: 576, problem: '' });
eq(m.parseMtu('9000'), { ok: true, mtu: 9000, problem: '' });
for (const bad of ['575', '9001', '12', '15 00', 'abc', '-1500', '1500.5', '99999'])
    check(() => assert.equal(m.parseMtu(bad).ok, false, bad));

check(() => assert.equal(m.ssidProblem('Home'), ''));
check(() => assert.equal(m.ssidProblem('Café 5G'), ''));
check(() => assert.equal(m.ssidProblem('-dash'), '', 'a leading dash is allowed in a name'));
check(() => assert.notEqual(m.ssidProblem(''), ''));
check(() => assert.notEqual(m.ssidProblem('   '), ''));
check(() => assert.notEqual(m.ssidProblem('a\nb'), ''));
check(() => assert.notEqual(m.ssidProblem('x'.repeat(33)), ''));
check(() => assert.equal(m.ssidProblem('x'.repeat(32)), ''));
check(() => assert.notEqual(m.ssidProblem('é'.repeat(17)), '', 'bytes, not letters'));
check(() => assert.equal(m.ssidProblem('é'.repeat(16)), ''));

check(() => assert.equal(m.vpnFileProblem('/home/me/wg0.conf'), ''));
check(() => assert.notEqual(m.vpnFileProblem(''), ''));
check(() => assert.notEqual(m.vpnFileProblem('wg0.conf'), ''));
check(() => assert.notEqual(m.vpnFileProblem('-rf'), ''));
check(() => assert.notEqual(m.vpnFileProblem('/a\nb'), ''));
check(() => assert.equal(m.vpnKindFromPath('/x/a.ovpn'), 'openvpn'));
check(() => assert.equal(m.vpnKindFromPath('/x/A.OVPN'), 'openvpn'));
check(() => assert.equal(m.vpnKindFromPath('/x/wg0.conf'), 'wireguard'));

// ---- DNS choices -------------------------------------------------------------------------------------------

check(() => assert.equal(m.dnsChoice({ dns4: [], dns6: [] }), 'automatic'));
check(() => assert.equal(m.dnsChoice({ dns4: ['1.1.1.1', '1.0.0.1'], dns6: [] }), 'cloudflare'));
check(() => assert.equal(m.dnsChoice({ dns4: ['8.8.8.8', '8.8.4.4'], dns6: [] }), 'google'));
check(() => assert.equal(m.dnsChoice({ dns4: ['9.9.9.9', '149.112.112.112'], dns6: [] }), 'quad9'));
check(() => assert.equal(m.dnsChoice({ dns4: ['1.0.0.1', '1.1.1.1'], dns6: [] }), 'custom', 'order counts'));
check(() => assert.equal(m.dnsChoice({ dns4: ['1.1.1.1'], dns6: [] }), 'custom'));
check(() => assert.equal(m.dnsChoice({ dns4: ['1.1.1.1', '1.0.0.1'], dns6: ['::1'] }), 'custom'));
check(() => assert.equal(m.dnsChoice(null), 'automatic'));
check(() => assert.equal(m.dnsPresetLabel('quad9'), 'Quad9'));
check(() => assert.equal(m.dnsPresetLabel('toString'), ''));
eq(m.dnsPresetIds(), ['cloudflare', 'google', 'quad9']);

// ---- commands --------------------------------------------------------------------------------------------------

eq(m.modifyCommand(UUID, 'wifi', { autoconnect: false }), ['nmcli', 'connection', 'modify', 'uuid', UUID, 'connection.autoconnect', 'no']);
eq(m.modifyCommand(UUID, 'wifi', { autoconnect: true, priority: -10, metered: 'yes' }),
    ['nmcli', 'connection', 'modify', 'uuid', UUID, 'connection.autoconnect', 'yes', 'connection.autoconnect-priority', '-10', 'connection.metered', 'yes']);
eq(m.modifyCommand(UUID, 'wifi', { macMode: 'random' }), ['nmcli', 'connection', 'modify', 'uuid', UUID, '802-11-wireless.cloned-mac-address', 'random']);
eq(m.modifyCommand(UUID, 'wifi', { mtu: 1400 }), ['nmcli', 'connection', 'modify', 'uuid', UUID, '802-11-wireless.mtu', '1400']);
eq(m.modifyCommand(UUID, 'ethernet', { mtu: 0 }), ['nmcli', 'connection', 'modify', 'uuid', UUID, '802-3-ethernet.mtu', 'auto']);
eq(m.modifyCommand(UUID, 'wifi', { ipv4: { method: 'auto' } }),
    ['nmcli', 'connection', 'modify', 'uuid', UUID, 'ipv4.method', 'auto', 'ipv4.addresses', '', 'ipv4.gateway', '']);
eq(m.modifyCommand(UUID, 'wifi', { ipv4: { method: 'manual', address: '192.168.1.50', prefix: '255.255.255.0', gateway: '192.168.1.1' } }),
    ['nmcli', 'connection', 'modify', 'uuid', UUID, 'ipv4.method', 'manual', 'ipv4.addresses', '192.168.1.50/24', 'ipv4.gateway', '192.168.1.1']);
eq(m.modifyCommand(UUID, 'wifi', { dns: { v4: ['1.1.1.1', '1.0.0.1'], v6: [] } }),
    ['nmcli', 'connection', 'modify', 'uuid', UUID, 'ipv4.dns', '1.1.1.1 1.0.0.1', 'ipv6.dns', '', 'ipv4.ignore-auto-dns', 'yes', 'ipv6.ignore-auto-dns', 'no']);
eq(m.modifyCommand(UUID, 'wifi', { dns: { v4: [], v6: [] } }),
    ['nmcli', 'connection', 'modify', 'uuid', UUID, 'ipv4.dns', '', 'ipv6.dns', '', 'ipv4.ignore-auto-dns', 'no', 'ipv6.ignore-auto-dns', 'no']);
eq(m.modifyCommand(UUID, 'wifi', { dnsSearch: ['home.lan'] }), ['nmcli', 'connection', 'modify', 'uuid', UUID, 'ipv4.dns-search', 'home.lan']);

// Anything that did not pass its check gives no command at all.
for (const [name, changes, kind] of [
    ['bad uuid', { autoconnect: true }, 'wifi'],
    ['empty', {}, 'wifi'],
    ['unknown key', { shell: 'x' }, 'wifi'],
    ['autoconnect text', { autoconnect: 'yes' }, 'wifi'],
    ['priority range', { priority: 1000 }, 'wifi'],
    ['priority float', { priority: 1.5 }, 'wifi'],
    ['priority text', { priority: '5; reboot' }, 'wifi'],
    ['metered word', { metered: 'maybe' }, 'wifi'],
    ['mac mode word', { macMode: '00:11:22:33:44:55' }, 'wifi'],
    ['mac mode on ethernet', { macMode: 'random' }, 'ethernet'],
    ['mtu low', { mtu: 100 }, 'wifi'],
    ['mtu text', { mtu: '1500' }, 'wifi'],
    ['mtu on a VPN', { mtu: 1500 }, 'vpn'],
    ['manual without address', { ipv4: { method: 'manual', prefix: 24 } }, 'wifi'],
    ['manual bad mask', { ipv4: { method: 'manual', address: '192.168.1.5', prefix: '255.0.255.0' } }, 'wifi'],
    ['manual gateway elsewhere', { ipv4: { method: 'manual', address: '192.168.1.5', prefix: 24, gateway: '10.0.0.1' } }, 'wifi'],
    ['ipv4 other method', { ipv4: { method: 'shared' } }, 'wifi'],
    ['dns bad v4', { dns: { v4: ['1.1.1.1; reboot'], v6: [] } }, 'wifi'],
    ['dns v6 in v4', { dns: { v4: ['::1'], v6: [] } }, 'wifi'],
    ['dns search bad', { dnsSearch: ['a b'] }, 'wifi'],
    ['dns search not a list', { dnsSearch: 'a.com' }, 'wifi']
]) {
    const uuid = name === 'bad uuid' ? '; rm -rf /' : UUID;

    check(() => assert.equal(m.modifyCommand(uuid, kind, changes), null, name));
}

check(() => assert.equal(m.needsReactivate({ autoconnect: true }), false));
check(() => assert.equal(m.needsReactivate({ priority: 1, metered: 'no' }), false));
check(() => assert.equal(m.needsReactivate({ ipv4: { method: 'auto' } }), true));
check(() => assert.equal(m.needsReactivate({ dns: { v4: [], v6: [] } }), true));
check(() => assert.equal(m.needsReactivate({ macMode: 'random' }), true));
check(() => assert.equal(m.needsReactivate({ mtu: 0 }), true));
check(() => assert.equal(m.needsReactivate(null), false));

eq(m.upCommand(UUID), ['nmcli', '-w', '40', 'connection', 'up', 'uuid', UUID]);
check(() => assert.equal(m.UP_WAIT_SECONDS, 40));
eq(m.downCommand(UUID), ['nmcli', 'connection', 'down', 'uuid', UUID]);
eq(m.deleteCommand(UUID), ['nmcli', 'connection', 'delete', 'uuid', UUID]);
for (const f of [m.upCommand, m.downCommand, m.deleteCommand, m.showCommand, m.passwordCommand, m.upWithPasswordCommand])
    check(() => assert.equal(f('--help'), null, 'a name is never taken for a UUID'));

check(() => assert.deepEqual(plain(m.showCommand(UUID)).slice(0, 4), ['nmcli', '-t', '-f', m.profileFieldList()]));
check(() => assert.equal(m.listCommand()[0], 'nmcli'));
eq(m.deviceShowCommand('wlan0').slice(-3), ['device', 'show', 'wlan0']);
check(() => assert.equal(m.deviceShowCommand('-x'), null));
check(() => assert.equal(m.deviceShowCommand('a b'), null));
check(() => assert.equal(m.deviceShowCommand(''), null));
check(() => assert.equal(m.wifiListCommand('wlan0;reboot'), null));
// Reading the details never starts a Wi-Fi scan (that can take seconds).
eq(m.wifiListCommand('wlan0').slice(-4), ['--rescan', 'no', 'ifname', 'wlan0']);
check(() => assert.equal(m.deviceNameOk('enp1s0'), true));
check(() => assert.equal(m.deviceNameOk('wlp3s0f1u2'), true));
check(() => assert.equal(m.deviceNameOk('a'.repeat(16)), false));
eq(m.passwordCommand(UUID), ['nmcli', '--show-secrets', '-g', '802-11-wireless-security.psk', 'connection', 'show', 'uuid', UUID]);
eq(m.connectivityCommand(), ['nmcli', 'networking', 'connectivity', 'check']);

eq(m.addHiddenCommand('Secret Net', true, 'wlan0'),
    ['nmcli', 'connection', 'add', 'type', 'wifi', 'con-name', 'Secret Net', 'ssid', 'Secret Net', 'wifi.hidden', 'yes', 'ifname', 'wlan0', 'wifi-sec.key-mgmt', 'wpa-psk']);
eq(m.addHiddenCommand('Open', false, ''), ['nmcli', 'connection', 'add', 'type', 'wifi', 'con-name', 'Open', 'ssid', 'Open', 'wifi.hidden', 'yes']);
check(() => assert.equal(m.addHiddenCommand('', true, 'wlan0'), null));
check(() => assert.equal(m.addHiddenCommand('x', true, '-bad'), null));

// The password is never part of a command; it travels on standard input.
const withPassword = m.upWithPasswordCommand(UUID);
check(() => assert.equal(withPassword[0], 'sh'));
check(() => assert.equal(withPassword[withPassword.length - 1], UUID));
check(() => assert.ok(!/\$1/.test(String(withPassword[2]).replace('"$1"', '')), 'the id is only used as "$1"'));
check(() => assert.match(withPassword[2], /umask 077/));
check(() => assert.match(withPassword[2], /passwd-file/));
check(() => assert.match(withPassword[2], /rm -f/));
// The file goes away on every way out, also when the script is stopped
// (EXIT trap; HUP/INT/TERM leave through exit, which runs it).
check(() => assert.match(withPassword[2], /trap 'rm -f "\$f"' EXIT/));
check(() => assert.match(withPassword[2], /trap 'exit 143' HUP INT TERM/));
check(() => assert.ok(withPassword[2].indexOf('trap') < withPassword[2].indexOf('read -r'), 'cleanup is set up before the password is read'));
// nmcli answers before the manager gives up, with its own exit code.
check(() => assert.match(withPassword[2], /nmcli -w 40 connection up uuid "\$1" passwd-file "\$f"$/));
eq(m.passwordLine('hunter2 with space'), 'hunter2 with space\n');
check(() => assert.equal(m.passwordLine('bad\nline'), null));
check(() => assert.equal(m.passwordLine('bad\rline'), null));

eq(m.hotspotCommand('My Phone', 'wlan0'),
    ['nmcli', '-w', '40', 'device', 'wifi', 'hotspot', 'ifname', 'wlan0', 'con-name', 'DynoShell Hotspot', 'ssid', 'My Phone']);
check(() => assert.equal(m.hotspotCommand('', 'wlan0'), null));
check(() => assert.equal(m.hotspotCommand('x', ''), null));
check(() => assert.ok(!m.hotspotCommand('x', 'wlan0').includes('password'), 'nmcli makes the password'));

eq(m.importCommand('wireguard', '/home/me/wg0.conf'), ['nmcli', 'connection', 'import', 'type', 'wireguard', 'file', '/home/me/wg0.conf']);
eq(m.importCommand('openvpn', ' /home/me/work.ovpn '), ['nmcli', 'connection', 'import', 'type', 'openvpn', 'file', '/home/me/work.ovpn']);
check(() => assert.equal(m.importCommand('pptp', '/x.conf'), null));
check(() => assert.equal(m.importCommand('wireguard', 'x.conf'), null));
check(() => assert.equal(m.importCommand('wireguard', ''), null));

// Nothing that reaches a command can be taken for another argument by a shell: all are lists.
for (const command of [m.modifyCommand(UUID, 'wifi', { metered: 'no' }), m.upCommand(UUID), m.listCommand(), m.hotspotCommand('a; b', 'wlan0')])
    check(() => assert.ok(Array.isArray(command)));

// ---- words ----------------------------------------------------------------------------------------------------------

check(() => assert.equal(m.failureText('Error: NetworkManager is not running.'), 'NetworkManager is not running.'));
check(() => assert.match(m.failureText('Error: Connection activation failed: (7) Secrets were required, but not provided.'), /password/i));
check(() => assert.match(m.failureText('Error: Failed to add/activate new connection: Not authorized to control networking.'), /did not allow/));
check(() => assert.match(m.failureText('Error: No suitable device found for this connection.'), /adapter/));
check(() => assert.match(m.failureText('Error: unknown connection \'x\'.'), /no longer exists/));
check(() => assert.match(m.failureText('Error: failed to import "x.conf"'), /imported/));
check(() => assert.equal(m.failureText('something odd'), 'NetworkManager did not accept the change.'));
check(() => assert.equal(m.failureText('something odd', 'Mine'), 'Mine'));
check(() => assert.equal(m.failureText(undefined), 'NetworkManager did not accept the change.'));

check(() => assert.equal(m.connectivityState('full\n'), 'good'));
check(() => assert.equal(m.connectivityState('portal'), 'good'));
check(() => assert.equal(m.connectivityState('none'), 'bad'));
check(() => assert.equal(m.connectivityState('limited'), 'bad'));
check(() => assert.equal(m.connectivityState('unknown'), 'unknown'));
check(() => assert.equal(m.connectivityState(''), 'unknown'));
check(() => assert.equal(m.shouldRevert('good', 'bad'), true));
check(() => assert.equal(m.shouldRevert('good', 'good'), false));
check(() => assert.equal(m.shouldRevert('good', 'unknown'), false, 'no answer: do not undo'));
check(() => assert.equal(m.shouldRevert('bad', 'bad'), false, 'it was already broken'));
check(() => assert.equal(m.shouldRevert('unknown', 'bad'), false));

check(() => assert.equal(m.priorityChoice(10), 'high'));
check(() => assert.equal(m.priorityChoice(-3), 'low'));
check(() => assert.equal(m.priorityChoice(0), 'normal'));
check(() => assert.equal(m.priorityValue('high'), 10));
check(() => assert.equal(m.priorityValue('low'), -10));
check(() => assert.equal(m.priorityValue('x'), 0));

// ---- VPN lists ------------------------------------------------------------------------------------------------------

const all = m.parseConnections(connections);
const vpns = plain(m.vpnList(all, ['88888888-2222-3333-4444-555555555555']));
check(() => assert.equal(vpns.length, 2));
check(() => assert.equal(vpns[0].name, 'My: VPN'));
check(() => assert.equal(vpns[0].active, false));
check(() => assert.equal(vpns[1].name, 'wg0'));
check(() => assert.equal(vpns[1].active, true));
eq(m.vpnList(null, null), []);
check(() => assert.equal(m.vpnKindLabel('wireguard'), 'WireGuard'));
check(() => assert.equal(m.vpnKindLabel('vpn'), 'VPN'));
eq(m.activeUuids(`${UUID}\n\nnot-one\n${UUID2}\n`), [UUID, UUID2]);

// ---- active list, copy, added profile ----------------------------------------------------------------------------

eq(m.activeCommand(), ['nmcli', '-t', '-f', 'UUID', 'connection', 'show', '--active']);
check(() => assert.deepEqual(plain(m.copyCommand()).slice(0, 2), ['sh', '-c']));
check(() => assert.ok(!m.copyCommand().join(' ').includes('secret'), 'no text in the command'));
check(() => assert.ok(m.copyCommand()[2].includes('wl-copy')));
check(() => assert.equal(m.addedUuid(`Connection 'Hidden' (${UUID}) successfully added.\n`), UUID));
check(() => assert.equal(m.addedUuid('Error: nope'), ''));
check(() => assert.equal(m.addedUuid("Connection 'x' (not-a-uuid-not-a-uuid-not-a-uuid-zzzz) added"), ''));
check(() => assert.equal(m.addedUuid(null), ''));

// ---- default MAC mode, Wi-Fi password, undoing a change ------------------------------------------------------------

eq(m.modifyCommand(UUID, 'wifi', { macMode: 'default' }), ['nmcli', 'connection', 'modify', 'uuid', UUID, '802-11-wireless.cloned-mac-address', '']);
check(() => assert.equal(m.modifyCommand(UUID, 'ethernet', { macMode: 'default' }), null));
check(() => assert.equal(m.wifiPasswordProblem('12345678'), ''));
check(() => assert.equal(m.wifiPasswordProblem('a'.repeat(63)), ''));
check(() => assert.equal(m.wifiPasswordProblem('f'.repeat(64)), ''));
check(() => assert.notEqual(m.wifiPasswordProblem('1234567'), ''));
check(() => assert.notEqual(m.wifiPasswordProblem('g'.repeat(64)), '', '64 characters that are not hex'));
check(() => assert.notEqual(m.wifiPasswordProblem('abcdefgh\nijk'), ''));
check(() => assert.notEqual(m.wifiPasswordProblem(null), ''));

const was = { ipv4Method: 'manual', ipv4Address: '192.168.1.50', ipv4Prefix: 24, ipv4Gateway: '192.168.1.1', dns4: ['1.1.1.1'], dns6: [], ignoreAutoDns: true, mtu: 1400, macMode: 'random' };
eq(m.revertChanges({ ipv4: { method: 'auto' } }, was), { ipv4: { method: 'manual', address: '192.168.1.50', prefix: 24, gateway: '192.168.1.1' } });
eq(m.revertChanges({ ipv4: { method: 'manual' } }, { ipv4Method: 'auto' }), { ipv4: { method: 'auto' } });
eq(m.revertChanges({ dns: { v4: [] } }, was), { dns: { v4: ['1.1.1.1'], v6: [], ignoreAuto: true } });
eq(m.revertChanges({ mtu: 0 }, was), { mtu: 1400 });
eq(m.revertChanges({ macMode: 'permanent' }, was), { macMode: 'random' });
eq(m.revertChanges({ macMode: 'random' }, { macMode: '' }), { macMode: 'default' });
check(() => assert.equal(m.revertChanges({ autoconnect: false }, was), null, 'harmless changes are not undone'));
check(() => assert.equal(m.revertChanges({ ipv4: { method: 'auto' } }, { ipv4Method: 'shared' }), null, 'a method this app does not edit'));
check(() => assert.equal(m.revertChanges(null, null), null));
// What is built from an undo must pass the same checks as any other change.
check(() => assert.ok(m.modifyCommand(UUID, 'wifi', m.revertChanges({ ipv4: {}, dns: {}, mtu: 0, macMode: 'x' }, was))));

const deq = (a, b, msg) => assert.deepEqual(plain(a), plain(b), msg);
// ---- R51: saved connections ---------------------------------------------------
const UUID3 = '33333333-3333-3333-3333-333333333333';
const UUID4 = '44444444-4444-4444-4444-444444444444';
const UUID5 = '55555555-5555-5555-5555-555555555555';
const saved = [
    { name: 'Office', uuid: UUID, type: '802-11-wireless', kind: 'wifi', device: '' },
    { name: 'Wired connection 1', uuid: UUID2, type: '802-3-ethernet', kind: 'ethernet', device: 'enp1s0' },
    { name: 'lo', uuid: UUID3, type: 'loopback', kind: 'other', device: 'lo' },
    { name: 'wg0', uuid: UUID4, type: 'wireguard', kind: 'wireguard', device: '' },
    { name: 'docker0', uuid: UUID5, type: 'bridge', kind: 'other', device: 'docker0' },
    { name: 'broken', uuid: 'nope', type: 'vpn', kind: 'vpn', device: '' },
    null
];
check(() => deq(m.savedConnections(saved, [UUID2], 'all').map(c => c.name), ['Wired connection 1', 'docker0', 'Office', 'wg0']));
check(() => deq(m.savedConnections(saved, [], 'vpn').map(c => c.name), ['wg0']));
check(() => deq(m.savedConnections(saved, [], 'other').map(c => c.label), ['Bridge']));
check(() => deq(m.savedConnections(saved, [], 'wifi').map(c => c.label), ['Wi-Fi']));
check(() => assert.equal(m.savedConnections(saved, [UUID2], 'ethernet')[0].active, true));
check(() => assert.equal(m.savedConnections(saved, [], undefined).length, 4, 'no filter is all'));
check(() => deq(plain(m.savedConnections(null, null, 'all')), []));
eq(m.savedConnectionCounts(saved), { all: 4, wifi: 1, ethernet: 1, vpn: 1, other: 1 });
eq(m.savedConnectionCounts(undefined), { all: 0, wifi: 0, ethernet: 0, vpn: 0, other: 0 });
check(() => assert.equal(m.connectionKindLabel('other', 'gsm'), 'Mobile broadband'));
check(() => assert.equal(m.connectionKindLabel('other', 'whatever'), 'Other'));
check(() => assert.equal(m.connectionKindLabel('vpn', 'vpn'), 'VPN'));
check(() => assert.equal(m.connectionGroup('wireguard'), 'vpn'));
check(() => assert.equal(m.connectionGroup('other'), 'other'));

// ---- R51: VPN files in a folder ------------------------------------------------
eq(m.vpnFilesIn(['b.ovpn', 'a.conf', 'notes.txt', 'x.CONF', 'dir/c.conf', '', 'bad\nname.conf']),
    [{ name: 'a.conf', kind: 'wireguard' }, { name: 'b.ovpn', kind: 'openvpn' }, { name: 'x.CONF', kind: 'wireguard' }]);
check(() => assert.equal(m.vpnFilesIn(Array.from({ length: 30 }, (_, i) => `f${String(i).padStart(2, '0')}.conf`)).length, 20));
check(() => assert.equal(m.vpnFilesIn(['a.conf', 'b.conf', 'c.conf'], 2).length, 2));
check(() => deq(plain(m.vpnFilesIn(null)), []));
check(() => assert.equal(m.joinPath('/home/you/Downloads/', 'a.conf'), '/home/you/Downloads/a.conf'));
check(() => assert.equal(m.joinPath('/home/you/Downloads', 'a.conf'), '/home/you/Downloads/a.conf'));
check(() => assert.equal(m.vpnFileProblem(m.joinPath('/home/you/Downloads', 'a.conf')), ''));

console.log(`ok   network-settings: ${cases} cases`);
