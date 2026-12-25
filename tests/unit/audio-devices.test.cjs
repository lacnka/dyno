#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/AudioDevices.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const vol = (l, r) => ({ 'front-left': { value: 0, value_percent: l + '%', db: '' }, 'front-right': { value: 0, value_percent: r + '%', db: '' } });

// info
check(() => assert.deepEqual(plain(m.parseInfo('{"server_name":"PulseAudio (on PipeWire 1.2.0)","default_sink_name":"alsa_output.pci","default_source_name":"alsa_input.pci"}')),
    { defaultSink: 'alsa_output.pci', defaultSource: 'alsa_input.pci' }));
check(() => assert.deepEqual(plain(m.parseInfo('not json')), { defaultSink: '', defaultSource: '' }));
check(() => assert.deepEqual(plain(m.parseInfo('[1,2]')), { defaultSink: '', defaultSource: '' }));
check(() => assert.deepEqual(plain(m.parseInfo('{"default_sink_name":null}')), { defaultSink: '', defaultSource: '' }));

// volume: the loudest channel; unknown is -1
check(() => assert.equal(m.volumePercent(vol(40, 55)), 55));
check(() => assert.equal(m.volumePercent({ mono: { value_percent: '120%' } }), 120));
check(() => assert.equal(m.volumePercent({ mono: { error: '(invalid)' } }), -1));
check(() => assert.equal(m.volumePercent(null), -1));

// sinks: the default first, then by name; label from description
const sinks = JSON.stringify([
    { index: 51, name: 'alsa_output.pci.hdmi', description: 'HDMI / DisplayPort', mute: false, volume: vol(100, 100), properties: { 'device.icon_name': 'video-display' }, monitor_source: 'alsa_output.pci.hdmi.monitor' },
    { index: 52, name: 'bluez_output.AA_BB', description: 'Sony WH-1000XM4', mute: true, volume: vol(30, 30), properties: { 'device.form_factor': 'headphone' } },
    { index: 50, name: 'alsa_output.pci.analog', description: 'Built-in Audio', mute: false, volume: vol(45, 50), properties: {} },
]);
check(() => {
    const d = plain(m.parseDevices(sinks, 'bluez_output.AA_BB', 'sink'));
    assert.deepEqual(d.map(x => x.name), ['bluez_output.AA_BB', 'alsa_output.pci.analog', 'alsa_output.pci.hdmi']);
    assert.deepEqual(d[0], { index: 52, name: 'bluez_output.AA_BB', label: 'Sony WH-1000XM4', volume: 30, muted: true, isDefault: true, icon: 'headphones', ports: [], activePort: '', stereo: false, balance: 0, dummy: false, card: '' });
    assert.equal(d[1].volume, 50);
    assert.equal(d[1].icon, 'sound');
    // A sink's own monitor_source does not hide it.
    assert.equal(d.length, 3);
});
// no description: the device description property, then the name
check(() => {
    const d = plain(m.parseDevices(JSON.stringify([{ index: 1, name: 'x_out', properties: { 'device.description': 'Desk speakers' } }, { index: 2, name: 'y_out' }]), '', 'sink'));
    assert.deepEqual(d.map(x => x.label), ['Desk speakers', 'y_out']);
    assert.ok(d.every(x => x.isDefault === false));
});

// sources: monitors are not microphones
const sources = JSON.stringify([
    { index: 60, name: 'alsa_output.pci.analog.monitor', description: 'Monitor of Built-in Audio', mute: false, volume: vol(100, 100), monitor_source: 'alsa_output.pci.analog', properties: { 'device.class': 'monitor' } },
    { index: 61, name: 'alsa_input.pci.analog', description: 'Built-in Microphone', mute: false, volume: vol(70, 70), monitor_source: '', properties: {} },
    { index: 62, name: 'bluez_input.AA_BB', description: 'Headset microphone', mute: true, volume: vol(80, 80), properties: { 'device.form_factor': 'headset' } },
    { index: 63, name: 'easyeffects_source', description: 'Easy Effects', properties: { 'device.class': 'monitor' } },
    { index: 64, name: 'weird.monitor', description: 'Weird' },
    { index: 65, name: 'mic_na', description: 'Mic n/a', monitor_source: 'n/a' },
]);
check(() => {
    const d = plain(m.parseDevices(sources, 'alsa_input.pci.analog', 'source'));
    assert.deepEqual(d.map(x => x.name), ['alsa_input.pci.analog', 'bluez_input.AA_BB', 'mic_na']);
    assert.equal(d[0].icon, 'mic');
    assert.equal(d[1].icon, 'headphones');
    assert.equal(d[1].muted, true);
});
check(() => assert.deepEqual(plain(m.parseDevices('', '', 'sink')), []));
check(() => assert.deepEqual(plain(m.parseDevices('{"a":1}', '', 'sink')), []));
check(() => assert.deepEqual(plain(m.parseDevices('[null, 3, {"index": 1}]', '', 'sink')), []));

// chosen: the default, else the first
check(() => assert.equal(m.chosen(m.parseDevices(sinks, 'alsa_output.pci.analog', 'sink')).name, 'alsa_output.pci.analog'));
check(() => assert.equal(m.chosen(m.parseDevices(sinks, 'gone', 'sink')).name, 'alsa_output.pci.analog'));
check(() => assert.equal(m.chosen([]), null));

// streams: apps, sorted; event sounds left out
const streams = JSON.stringify([
    { index: 90, sink: 50, corked: false, mute: false, volume: vol(80, 80), properties: { 'application.name': 'Spotify', 'media.name': 'Song title', 'application.icon_name': 'spotify' } },
    { index: 88, sink: 50, corked: true, mute: true, volume: vol(100, 100), properties: { 'application.name': 'Firefox', 'media.name': 'Firefox' } },
    { index: 91, sink: 50, properties: { 'application.name': 'GNOME Shell', 'media.role': 'event' } },
    { index: 92, sink: 50, volume: vol(20, 20), properties: { 'application.process.binary': 'mpv' } },
    { index: 93, sink: 50, properties: {} },
    { sink: 50, properties: { 'application.name': 'No index' } },
]);
check(() => {
    const s = plain(m.parseStreams(streams));
    assert.deepEqual(s.map(x => x.label), ['Firefox', 'mpv', 'Spotify', 'Unknown app']);
    assert.deepEqual(s[0], { index: 88, label: 'Firefox', detail: '', volume: 100, muted: true, paused: true, iconName: '', sink: 50 });
    assert.deepEqual(s[2], { index: 90, label: 'Spotify', detail: 'Song title', volume: 80, muted: false, paused: false, iconName: 'spotify', sink: 50 });
    assert.equal(s[3].volume, -1);
});
check(() => assert.deepEqual(plain(m.parseStreams('oops')), []));

// events
check(() => assert.equal(m.isDeviceEvent("Event 'change' on sink #50"), true));
check(() => assert.equal(m.isDeviceEvent("Event 'new' on sink-input #93"), true));
check(() => assert.equal(m.isDeviceEvent("Event 'remove' on source #62"), true));
check(() => assert.equal(m.isDeviceEvent("Event 'change' on server #4294967295"), true));
check(() => assert.equal(m.isDeviceEvent("Event 'change' on client #12"), false));
check(() => assert.equal(m.isDeviceEvent("Event 'new' on source-output #7"), false));
check(() => assert.equal(m.isDeviceEvent('garbage'), false));

// commands
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', 'bluez_output.AA_BB.1')), ['pactl', 'set-default-sink', 'bluez_output.AA_BB.1']));
check(() => assert.deepEqual(plain(m.setDefaultCommand('source', 'alsa_input.pci-0000_00_1f.3.analog-stereo')), ['pactl', 'set-default-source', 'alsa_input.pci-0000_00_1f.3.analog-stereo']));
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', '-h')), []));
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', 'a b')), []));
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', 'x;rm')), []));
check(() => assert.deepEqual(plain(m.setDefaultCommand('card', 'x')), []));
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', '')), []));
check(() => assert.deepEqual(plain(m.setDeviceVolumeCommand('source', 'mic_a', 64.6)), ['pactl', 'set-source-volume', 'mic_a', '65%']));
check(() => assert.deepEqual(plain(m.setDeviceVolumeCommand('sink', 'out', 400)), ['pactl', 'set-sink-volume', 'out', '150%']));
check(() => assert.deepEqual(plain(m.setDeviceVolumeCommand('sink', 'out', -5)), ['pactl', 'set-sink-volume', 'out', '0%']));
check(() => assert.deepEqual(plain(m.setDeviceVolumeCommand('sink', 'out', 'x')), []));
check(() => assert.deepEqual(plain(m.setDeviceMuteCommand('source', 'mic_a', true)), ['pactl', 'set-source-mute', 'mic_a', '1']));
check(() => assert.deepEqual(plain(m.setDeviceMuteCommand('source', 'mic_a', false)), ['pactl', 'set-source-mute', 'mic_a', '0']));
check(() => assert.deepEqual(plain(m.setStreamVolumeCommand(90, 30)), ['pactl', 'set-sink-input-volume', '90', '30%']));
check(() => assert.deepEqual(plain(m.setStreamVolumeCommand(-1, 30)), []));
check(() => assert.deepEqual(plain(m.setStreamVolumeCommand(1.5, 30)), []));
check(() => assert.deepEqual(plain(m.setStreamVolumeCommand('9; x', 30)), []));
check(() => assert.deepEqual(plain(m.setStreamMuteCommand(88, false)), ['pactl', 'set-sink-input-mute', '88', '0']));
check(() => assert.deepEqual(plain(m.setStreamMuteCommand(undefined, true)), []));

// R43: ports, channel layout, the Dummy Output
check(() => {
    const d = plain(m.parseDevices(JSON.stringify([{ index: 50, name: 'alsa_output.pci.analog', description: 'Built-in Audio', channel_map: 'front-left,front-right', balance: -0.25,
        ports: [{ name: 'analog-output-speaker', description: 'Speakers', availability: 'availability unknown' }, { name: 'analog-output-headphones', description: 'Headphones', availability: 'not available' }, { description: 'no name' }, null],
        active_port: 'analog-output-speaker', properties: { 'device.name': 'alsa_card.pci-0000_00_1f.3' } }]), '', 'sink'));
    assert.deepEqual(d[0].ports, [{ name: 'analog-output-speaker', label: 'Speakers', available: true }, { name: 'analog-output-headphones', label: 'Headphones', available: false }]);
    assert.equal(d[0].activePort, 'analog-output-speaker');
    assert.equal(d[0].stereo, true);
    assert.equal(d[0].balance, -0.25);
    assert.equal(d[0].dummy, false);
    assert.equal(d[0].card, 'alsa_card.pci-0000_00_1f.3');
});
check(() => assert.deepEqual(plain(m.parsePorts('x')), []));
check(() => assert.deepEqual(plain(m.parsePorts([{ name: 'p' }])), [{ name: 'p', label: 'p', available: true }]));
check(() => assert.equal(m.isStereo('front-left, front-right'), true));
check(() => assert.equal(m.isStereo('mono'), false));
check(() => assert.equal(m.isStereo('front-left,front-right,rear-left,rear-right'), false));
check(() => assert.equal(m.isStereo(undefined), false));
check(() => assert.equal(m.isDummy({ name: 'auto_null', description: 'Dummy Output' }), true));
check(() => assert.equal(m.isDummy({ name: 'auto_null.monitor' }), true));
check(() => assert.equal(m.isDummy({ name: 'my_null', description: 'Dummy', properties: { 'factory.name': 'support.null-audio-sink' } }), true));
// A virtual sink the user made on purpose is not the Dummy Output.
check(() => assert.equal(m.isDummy({ name: 'effects_sink', description: 'Effects', properties: { 'factory.name': 'support.null-audio-sink' } }), false));
check(() => assert.equal(m.isDummy({ name: 'alsa_output.pci' }), false));
check(() => assert.equal(m.isDummy(null), false));
check(() => {
    const d = plain(m.parseDevices(JSON.stringify([{ index: 1, name: 'auto_null', description: 'Dummy Output' }]), 'auto_null', 'sink'));
    assert.equal(d[0].dummy, true);
});
check(() => assert.equal(plain(m.parseStreams(JSON.stringify([{ index: 3, properties: { 'application.name': 'A' } }])))[0].sink, -1));

// cards and profiles
const cards = JSON.stringify([
    { index: 0, name: 'alsa_card.pci-0000_00_1f.3', active_profile: 'off', properties: { 'device.description': 'Built-in Audio' },
      profiles: { off: { description: 'Off', sinks: 0, sources: 0, priority: 0, available: true },
                  'output:hdmi-stereo': { description: 'Digital Stereo (HDMI) Output', sinks: 1, sources: 0, priority: 5900, available: false },
                  'output:analog-stereo+input:analog-stereo': { description: 'Analog Stereo Duplex', sinks: 1, sources: 1, priority: 6565, available: true },
                  'input:analog-stereo': { description: 'Analog Stereo Input', sinks: 0, sources: 1, priority: 6999, available: true } } },
    { index: 1, name: 'bluez_card.AA', active_profile: 'a2dp-sink', properties: { 'alsa.card_name': 'Headset' }, profiles: { 'a2dp-sink': { description: 'High Fidelity', sinks: 1, sources: 0, priority: 10 } } },
    { index: 2, name: 'empty_card', active_profile: null, profiles: {} },
    { index: 3 },
]);
check(() => {
    const c = plain(m.parseCards(cards));
    assert.deepEqual(c.map(x => x.label), ['Built-in Audio', 'empty_card', 'Headset']);
    assert.deepEqual(c[0].profiles.map(p => p.name), ['input:analog-stereo', 'output:analog-stereo+input:analog-stereo', 'output:hdmi-stereo', 'off']);
    assert.equal(c[0].off, true);
    // The best profile has an output and is available: not the input-only one, not the unplugged HDMI.
    assert.equal(c[0].bestProfile, 'output:analog-stereo+input:analog-stereo');
    assert.deepEqual(c[0].profiles[2], { name: 'output:hdmi-stereo', label: 'Digital Stereo (HDMI) Output', sinks: 1, sources: 0, available: false, priority: 5900 });
    assert.equal(c[2].off, false);
    assert.equal(c[2].activeProfile, 'a2dp-sink');
    assert.equal(c[2].profiles[0].available, true);
    assert.equal(c[1].off, true);
    assert.equal(c[1].bestProfile, '');
    assert.deepEqual(c[1].profiles, []);
});
check(() => assert.deepEqual(plain(m.parseCards('nope')), []));
check(() => assert.deepEqual(plain(m.parseCards('{}')), []));

// commands
check(() => assert.deepEqual(plain(m.setCardProfileCommand('alsa_card.pci', 'output:analog-stereo')), ['pactl', 'set-card-profile', 'alsa_card.pci', 'output:analog-stereo']));
check(() => assert.deepEqual(plain(m.setCardProfileCommand('', 'off')), []));
check(() => assert.deepEqual(plain(m.setCardProfileCommand('-x', 'off')), []));
check(() => assert.deepEqual(plain(m.setPortCommand('sink', 'alsa_output.pci', 'analog-output-headphones')), ['pactl', 'set-sink-port', 'alsa_output.pci', 'analog-output-headphones']));
check(() => assert.deepEqual(plain(m.setPortCommand('source', 'alsa_input.pci', 'analog-input-mic')), ['pactl', 'set-source-port', 'alsa_input.pci', 'analog-input-mic']));
// R75: ports and profiles with a name for people
check(() => assert.deepEqual(plain(m.setPortCommand('sink', 'alsa_output.pci', '[Out] Speaker')), ['pactl', 'set-sink-port', 'alsa_output.pci', '[Out] Speaker']));
check(() => assert.deepEqual(plain(m.setCardProfileCommand('alsa_card.pci', 'HiFi (HDMI1, HDMI2, Mic1, Speaker)')), ['pactl', 'set-card-profile', 'alsa_card.pci', 'HiFi (HDMI1, HDMI2, Mic1, Speaker)']));
for (const bad of ['-x', 'two\nlines', '', null])
    check(() => assert.deepEqual(plain(m.setPortCommand('sink', 'alsa_output.pci', bad)), [], JSON.stringify(bad)));
// R75: some versions of pactl write "(null)" for a name with letters outside ASCII
const named = (description, properties) => m.parseDevices(JSON.stringify([{ index: 1, name: 'alsa_output.usb', description, properties, ports: [], volume: {} }]), '', 'sink')[0].label;
check(() => assert.equal(named('Speaker', { 'node.nick': 'USB' }), 'Speaker'));
check(() => assert.equal(named('(null)', { 'device.description': '(null)', 'node.nick': 'USB', 'alsa.card_name': 'Card' }), 'USB'));
check(() => assert.equal(named('(null)', { 'alsa.card_name': 'Card' }), 'Card'));
check(() => assert.equal(named('(null)', {}), 'alsa_output.usb'));
check(() => assert.deepEqual(plain(m.setPortCommand('card', 'a', 'b')), []));
check(() => assert.deepEqual(plain(m.setPortCommand('sink', 'a', '')), []));
check(() => assert.deepEqual(plain(m.moveStreamCommand(88, 'bluez_output.AA')), ['pactl', 'move-sink-input', '88', 'bluez_output.AA']));
check(() => assert.deepEqual(plain(m.moveStreamCommand('x', 'a')), []));
check(() => assert.deepEqual(plain(m.moveStreamCommand(3, '')), []));
check(() => assert.deepEqual(plain(m.balanceLevels(80, 0)), { left: 80, right: 80 }));
check(() => assert.deepEqual(plain(m.balanceLevels(80, 0.5)), { left: 40, right: 80 }));
check(() => assert.deepEqual(plain(m.balanceLevels(80, -1)), { left: 80, right: 0 }));
check(() => assert.deepEqual(plain(m.balanceLevels(80, 7)), { left: 0, right: 80 }));
check(() => assert.equal(m.balanceLevels('x', 0), null));
check(() => assert.deepEqual(plain(m.setBalanceCommand('sink', 'alsa_output.pci', 60, -0.5)), ['pactl', 'set-sink-volume', 'alsa_output.pci', '60%', '30%']));
check(() => assert.deepEqual(plain(m.setBalanceCommand('card', 'a', 60, 0)), []));
check(() => assert.deepEqual(plain(m.setBalanceCommand('sink', '', 60, 0)), []));

// services and the kernel's cards
check(() => assert.deepEqual(plain(m.SERVICE_STATUS_COMMAND), ['systemctl', '--user', 'is-active', 'pipewire.service', 'pipewire-pulse.service', 'wireplumber.service']));
check(() => assert.deepEqual(plain(m.RESTART_COMMAND), ['systemctl', '--user', 'restart', 'pipewire.service', 'pipewire-pulse.service', 'wireplumber.service']));
check(() => assert.deepEqual(plain(m.parseServiceStatus('active\ninactive\nfailed\n')), { pipewire: 'active', 'pipewire-pulse': 'inactive', wireplumber: 'failed' }));
check(() => assert.deepEqual(plain(m.parseServiceStatus('')), { pipewire: 'unknown', 'pipewire-pulse': 'unknown', wireplumber: 'unknown' }));
check(() => assert.equal(m.alsaCardCount(' 0 [PCH            ]: HDA-Intel - HDA Intel PCH\n                      HDA Intel PCH at 0x6001 irq 140\n 1 [NVidia         ]: HDA-Intel - HDA NVidia\n'), 2));
check(() => assert.equal(m.alsaCardCount('--- no soundcards ---\n'), 0));
check(() => assert.equal(m.alsaCardCount(''), 0));

// diagnose: each case
const real = [{ name: 'alsa_output.pci', dummy: false }];
const dummy = [{ name: 'auto_null', dummy: true }];
const up = { pipewire: 'active', 'pipewire-pulse': 'active', wireplumber: 'active' };
const offCard = plain(m.parseCards(cards))[0];
check(() => assert.equal(m.diagnose({ available: true, outputs: real, cards: [], services: {}, alsaCards: -1 }), null));
check(() => assert.equal(m.diagnose({ available: false, problem: 'pactl is not installed' }).code, 'no-pactl'));
check(() => {
    const d = m.diagnose({ available: false, problem: 'Connection refused', services: { pipewire: 'inactive', 'pipewire-pulse': 'failed', wireplumber: 'inactive' } });
    assert.equal(d.code, 'server-down');
    assert.equal(d.action, 'restart');
    assert.match(d.detail, /inactive/);
});
check(() => {
    const d = m.diagnose({ available: false, problem: 'Connection refused', services: up });
    assert.equal(d.code, 'server-unreadable');
    assert.equal(d.detail, 'Connection refused');
});
check(() => assert.equal(m.diagnose({ available: true, outputs: dummy, cards: [offCard], services: { pipewire: 'active', 'pipewire-pulse': 'active', wireplumber: 'failed' }, alsaCards: 1 }).code, 'wireplumber-down'));
check(() => {
    const d = plain(m.diagnose({ available: true, outputs: dummy, cards: [offCard], services: up, alsaCards: 1 }));
    assert.equal(d.code, 'card-off');
    assert.equal(d.action, 'profile');
    assert.equal(d.card, 'alsa_card.pci-0000_00_1f.3');
    assert.equal(d.profile, 'output:analog-stereo+input:analog-stereo');
    assert.match(d.detail, /Analog Stereo Duplex/);
});
check(() => assert.equal(m.diagnose({ available: true, outputs: dummy, cards: [], services: up, alsaCards: 2 }).code, 'cards-hidden'));
check(() => {
    const d = m.diagnose({ available: true, outputs: dummy, cards: [], services: up, alsaCards: 0 });
    assert.equal(d.code, 'no-hardware');
    assert.equal(d.action, '');
    assert.match(d.detail, /sof-firmware/);
});
check(() => assert.equal(m.diagnose({ available: true, outputs: dummy, cards: [], services: up, alsaCards: -1 }).code, 'only-dummy'));
check(() => assert.equal(m.diagnose({ available: true, outputs: [], cards: [], services: up, alsaCards: -1 }).code, 'only-dummy'));

// test sound and microphone test
check(() => assert.deepEqual(plain(m.testSoundCommand('alsa_output.pci', '/x/speaker-test.wav')), ['paplay', '--device=alsa_output.pci', '--', '/x/speaker-test.wav']));
check(() => assert.deepEqual(plain(m.testSoundCommand('', '/x.wav')), []));
check(() => assert.deepEqual(plain(m.testSoundCommand('a', 'x\ny')), []));
check(() => assert.deepEqual(plain(m.recordCommand('alsa_input.pci', '/run/user/1000/m.wav', 3)), ['timeout', '-s', 'INT', '3', 'parecord', '--device=alsa_input.pci', '--file-format=wav', '--', '/run/user/1000/m.wav']));
check(() => assert.equal(m.recordCommand('a', '/m.wav', 99)[3], '10'));
check(() => assert.equal(m.recordCommand('a', '/m.wav', 0)[3], '1'));
check(() => assert.deepEqual(plain(m.recordCommand('', '/m.wav', 3)), []));

console.log(`ok   audio-devices: ${cases} cases`);
