#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/SystemLevels.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.deepEqual(plain(m.parseVolume('Volume: 0.45\n')), { percent: 45, muted: false }));
check(() => assert.deepEqual(plain(m.parseVolume('Volume: 0.45 [MUTED]')), { percent: 45, muted: true }));
check(() => assert.deepEqual(plain(m.parseVolume('Volume: 1.00')), { percent: 100, muted: false }));
// Why the volume cannot be read, one line for the log (R37).
check(() => assert.equal(m.volumeProblem(1, "Translate ID error: '@DEFAULT_AUDIO_SINK@' is not a valid ID\n\n", ''),
    "Translate ID error: '@DEFAULT_AUDIO_SINK@' is not a valid ID (exit code 1)"));
check(() => assert.equal(m.volumeProblem(0, "\n  Stream 'x' does not support volume \nmore", ''), "Stream 'x' does not support volume"));
check(() => assert.equal(m.volumeProblem(0, '', 'Volume: n/a\n'), 'unexpected answer: Volume: n/a'));
check(() => assert.equal(m.volumeProblem(3, '', ''), 'wpctl exited with code 3'));
check(() => assert.equal(m.volumeProblem(0, undefined, null), 'wpctl printed nothing'));
check(() => assert.equal(m.volumeProblem(1, 'x'.repeat(500), '').length, 200 + ' (exit code 1)'.length));
// A parsed line wins: several streams print "<group>: Volume: 0.40" (the development version of wpctl, not released yet).
check(() => assert.deepEqual(plain(m.parseVolume('playback_FL: Volume: 0.40\nplayback_FR: Volume: 0.40\n')), { percent: 40, muted: false }));
check(() => assert.deepEqual(plain(m.parseVolume('Volume: 1.20')), { percent: 100, muted: false }));   // boost capped
check(() => assert.deepEqual(plain(m.parseVolume('Volume: 0.00')), { percent: 0, muted: false }));
check(() => assert.deepEqual(plain(m.parseVolume('Volume: .5')), { percent: 50, muted: false }));
check(() => assert.equal(m.parseVolume(''), null));
check(() => assert.equal(m.parseVolume(undefined), null));
check(() => assert.equal(m.parseVolume('Could not connect to PipeWire'), null));

check(() => assert.equal(m.parseBrightness('intel_backlight,backlight,4800,50%,9600\n'), 50));
check(() => assert.equal(m.parseBrightness('amdgpu_bl1,backlight,255,100%,255'), 100));
check(() => assert.equal(m.parseBrightness('\nx,leds,0,0%,1\ny,backlight,5,12%,40'), 12));  // other classes are ignored
check(() => assert.equal(m.parseBrightness('a,backlight,1,10%,10\nb,backlight,5,50%,10'), 10));  // first backlight wins
check(() => assert.equal(m.parseBrightness('kbd_backlight,leds,0,0%,3'), null));
check(() => assert.deepEqual(plain(m.BRIGHTNESS_QUERY_COMMAND), ['brightnessctl', '--class=backlight', '-m']));
check(() => assert.equal(m.isVolumeEvent("Event 'change' on sink #52"), true));
// R53: backlight change events from `udevadm monitor --kernel`.
check(() => assert.equal(m.isBacklightEvent('KERNEL[5120.334812] change   /devices/pci0000:00/0000:00:02.0/drm/card1/card1-eDP-1/intel_backlight (backlight)'), true));
check(() => assert.equal(m.isBacklightEvent('KERNEL[12.5] change /devices/platform/backlight/acpi_video0 (backlight)\n'), true));
check(() => assert.equal(m.isBacklightEvent('monitor will print the received events for:'), false));
check(() => assert.equal(m.isBacklightEvent('KERNEL - the kernel uevent'), false));
check(() => assert.equal(m.isBacklightEvent('KERNEL[12.5] add      /devices/x/intel_backlight (backlight)'), false));
check(() => assert.equal(m.isBacklightEvent('KERNEL[12.5] change   /devices/x/card1 (drm)'), false));
check(() => assert.equal(m.isBacklightEvent(undefined), false));
check(() => assert.deepEqual([...m.BACKLIGHT_EVENTS_COMMAND], ['udevadm', 'monitor', '--kernel', '--subsystem-match=backlight']));
check(() => assert.equal(m.isVolumeEvent("Event 'change' on server #-1"), true));
check(() => assert.equal(m.isVolumeEvent("Event 'new' on sink #3\n"), true));
check(() => assert.equal(m.isVolumeEvent("Event 'change' on sink-input #7"), false));
check(() => assert.equal(m.isVolumeEvent("Event 'change' on source #1"), false));
check(() => assert.equal(m.isVolumeEvent(''), false));
check(() => assert.equal(m.isVolumeEvent(null), false));
check(() => assert.deepEqual([0, 1, 2, 3, 5, 9, 50].map(m.restartDelay), [1000, 2000, 4000, 8000, 30000, 30000, 30000]));
check(() => assert.equal(m.restartDelay('x'), 1000));
check(() => assert.equal(m.parseBrightness(''), null));
check(() => assert.equal(m.parseBrightness('No devices found'), null));
check(() => assert.equal(m.parseBrightness('a,b,c'), null));

check(() => assert.deepEqual(plain(m.volumeSetCommand(45)), ['wpctl', 'set-volume', '-l', '1.0', '@DEFAULT_AUDIO_SINK@', '0.45']));
check(() => assert.equal(m.volumeSetCommand(250)[5], '1.00'));
check(() => assert.equal(m.volumeSetCommand(-3)[5], '0.00'));
check(() => assert.equal(m.volumeSetCommand('x')[5], '0.00'));
check(() => assert.deepEqual(plain(m.brightnessSetCommand(60)), ['brightnessctl', '--class=backlight', 'set', '60%']));
check(() => assert.equal(m.brightnessSetCommand(0)[3], `${m.MINIMUM_BRIGHTNESS}%`));   // never fully dark
check(() => assert.equal(m.brightnessSetCommand(1000)[3], '100%'));


// DDC/CI external monitors
const detect = [
    'Display 1',
    '   I2C bus:             /dev/i2c-6',
    '   DRM connector:       card1-DP-1',
    '   Monitor:             DEL:DELL U2720Q:ABC123',
    '',
    'Invalid display',
    '   I2C bus:             /dev/i2c-4',
    '   Monitor:             :BAD:',
    '',
    'Display 2',
    '   I2C bus:             /dev/i2c-9',
    '',
].join('\n');
check(() => assert.deepEqual(plain(m.parseDdcDisplays(detect)), [{ bus: 6, name: 'DELL U2720Q', output: 'DP-1' }, { bus: 9, name: '', output: '' }]));
// ddcutil 3: more kinds of blocks, and a line of its own for the number of the connector.
check(() => assert.deepEqual(plain(m.parseDdcDisplays([
    'Display 1', '   I2C bus:          /dev/i2c-14', '   DRM connector:    card1-HDMI-A-1', '   drm_connector_id: 267', '   Monitor:          GSM:LG ULTRAGEAR:', '',
    'Phantom display', '   Associated non-phantom display: bus dev/i2c-14', '   I2C bus:          /dev/i2c-15', '   DRM connector:    card1-HDMI-A-1', '',
    'Busy display', '   I2C bus:          /dev/i2c-16', '   DRM connector:    card1-DP-2', ''
].join('\n'))), [{ bus: 14, name: 'LG ULTRAGEAR', output: 'HDMI-A-1' }]));

// Which screens there are, and why one cannot be set (R78)
check(() => assert.deepEqual(plain(m.externalScreens(['eDP-1', 'DP-1', '', 'HEADLESS-2', 'HDMI-A-1'])), ['DP-1', 'HDMI-A-1']));
check(() => assert.equal(m.builtInIsOn([]), true));
check(() => assert.equal(m.builtInIsOn(['DP-1', 'eDP-1']), true));
check(() => assert.equal(m.builtInIsOn(['DP-1']), false));
check(() => assert.equal(m.ddcProblem(127, ''), 'missing'));
check(() => assert.equal(m.ddcProblem(1, 'No /dev/i2c devices exist.\nddcutil requires module i2c-dev.\n'), 'module'));
check(() => assert.equal(m.ddcProblem(0, 'Devices possibly used for DDC/CI communication cannot be opened: /dev/i2c-4\nSee https://www.ddcutil.com/i2c_permissions\n'), 'permission'));
check(() => assert.equal(m.ddcProblem(0, ''), ''));
{
    const on = (output) => ({ bus: 6, output });
    const left = (...a) => plain(m.unreachableScreens(...a)).map((s) => s.output + ':' + Object.keys(m.DDC_REASONS).find((k) => m.DDC_REASONS[k] === s.reason));
    check(() => assert.deepEqual(left(['DP-1'], [on('DP-1')], '', []), []));
    check(() => assert.deepEqual(left(['DP-1', 'DP-2'], [on('DP-1')], '', []), ['DP-2:silent']));
    check(() => assert.deepEqual(left(['DP-1', 'DP-2'], [], '', ['DP-2']), ['DP-1:silent', 'DP-2:refused']));
    check(() => assert.deepEqual(left(['DP-1'], [], 'missing', []), ['DP-1:missing']));
    check(() => assert.deepEqual(left(['DP-1'], [], 'module', []), ['DP-1:module']));
    // A driver that does not name the connector: as many as there are screens is all of them.
    check(() => assert.deepEqual(left(['DP-1'], [on('')], '', []), []));
    check(() => assert.deepEqual(left(['DP-1', 'DP-2'], [on('')], '', []), [':silent']));
}
check(() => assert.deepEqual(plain(m.parseDdcDisplays('')), []));
check(() => assert.deepEqual(plain(m.parseDdcDisplays('No displays found.\n')), []));
check(() => assert.deepEqual(plain(m.parseDdcDisplays('Display 1\n   DRM connector: x\n')), []));   // no bus -> unusable
check(() => assert.deepEqual(plain(m.parseDdcBrightness('VCP 10 C 40 100\n')), { percent: 40, max: 100 }));
check(() => assert.deepEqual(plain(m.parseDdcBrightness('VCP 10 C 150 300')), { percent: 50, max: 300 }));
check(() => assert.equal(m.parseDdcBrightness('VCP 10 ERR'), null));
check(() => assert.equal(m.parseDdcBrightness('VCP 10 C 5 0'), null));
check(() => assert.equal(m.parseDdcBrightness(undefined), null));
check(() => assert.deepEqual(plain(m.ddcGetCommand(6)), ['ddcutil', '--bus', '6', 'getvcp', '10', '--brief']));
check(() => assert.deepEqual(plain(m.DDC_DETECT_COMMAND), ['ddcutil', 'detect', '--brief']));
{
    const cmd = plain(m.ddcSetCommand([{ bus: 6, max: 100 }, { bus: 9, max: 255 }], 50));
    assert.equal(cmd[0], 'sh'); assert.equal(cmd[1], '-c'); assert.equal(cmd[3], 'sh');
    assert.deepEqual(cmd.slice(4), ['6:50', '9:128']); cases++;
    assert.deepEqual(plain(m.ddcSetCommand([], 50)).slice(4), []); cases++;
    assert.deepEqual(plain(m.ddcSetCommand([{ bus: 6, max: 100 }], 0)).slice(4), ['6:5']); cases++;   // never fully dark
    assert.ok(!m.ddcSetCommand([{ bus: 6, max: 100 }], 50)[2].includes('6:50')); cases++;             // values never inside the script
}

// R57: output switches and the settle window
check(() => assert.equal(m.isOutputSwitchEvent("Event 'new' on sink #61"), true));
check(() => assert.equal(m.isOutputSwitchEvent("Event 'remove' on sink #61\n"), true));
check(() => assert.equal(m.isOutputSwitchEvent("Event 'change' on server #-1"), true));
check(() => assert.equal(m.isOutputSwitchEvent("Event 'change' on sink #52"), false));      // a volume change
check(() => assert.equal(m.isOutputSwitchEvent("Event 'new' on sink-input #90"), false));   // a stream
check(() => assert.equal(m.isOutputSwitchEvent("Event 'new' on source #4"), false));
check(() => assert.equal(m.isOutputSwitchEvent(undefined), false));
check(() => assert.equal(m.withinSettle(1000, 0), false));                 // never switched
check(() => assert.equal(m.withinSettle(1000, 1000), true));
check(() => assert.equal(m.withinSettle(1000 + m.OUTPUT_SETTLE_MS - 1, 1000), true));
check(() => assert.equal(m.withinSettle(1000 + m.OUTPUT_SETTLE_MS, 1000), false));
check(() => assert.equal(m.withinSettle(999, 1000), false));               // clock went back

console.log(`SystemLevels tests passed (${cases} cases).`);
