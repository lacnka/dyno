#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/Keybindings.js');
const routes = load('components/data/IpcRoutes.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// What SystemShortcuts.js suggests (1.4.0).
const SYSTEM = {
    terminal: 'SUPER+Return',
    'volume-up': 'XF86AudioRaiseVolume', 'volume-down': 'XF86AudioLowerVolume', 'volume-mute': 'XF86AudioMute', 'microphone-mute': 'XF86AudioMicMute',
    'brightness-up': 'XF86MonBrightnessUp', 'brightness-down': 'XF86MonBrightnessDown',
    'media-play': 'XF86AudioPlay', 'media-next': 'XF86AudioNext', 'media-previous': 'XF86AudioPrev',
};

// Normalisation
check(() => assert.equal(m.normalizeSpec('super+space'), 'SUPER+space'));
check(() => assert.equal(m.normalizeSpec('Alt + Shift + super + k'), 'SUPER+SHIFT+ALT+K'));
check(() => assert.equal(m.normalizeSpec('win+c'), 'SUPER+C'));
check(() => assert.equal(m.normalizeSpec('control+f5'), 'CTRL+F5'));
check(() => assert.equal(m.normalizeSpec('SUPER+XF86AudioPlay'), 'SUPER+XF86AudioPlay'));
check(() => assert.equal(m.normalizeSpec('SUPER+esc'), 'SUPER+Escape'));
for (const bad of ['', 'space', 'SUPER+', '+C', 'SUPER+SUPER+C', 'FOO+C', 'SUPER+ab', 'SUPER+F13', 'SUPER+;', 'SUPER+a,exec', 'SUPER+C; rm', undefined, null])
    check(() => assert.equal(m.normalizeSpec(bad), '', `normalizeSpec(${bad})`));

// Parse / serialise
check(() => assert.deepEqual(plain(m.parseBindings('{"spotlight":"super+space","nope":"SUPER+X","dnd":"junk"}')), { spotlight: 'SUPER+space' }));
check(() => assert.deepEqual(plain(m.parseBindings('garbage')), {}));
check(() => assert.deepEqual(plain(m.parseBindings('[1]')), {}));
check(() => assert.equal(m.serialize({ dnd: 'SUPER+N', spotlight: 'SUPER+space' }), '{"spotlight":"SUPER+space","dnd":"SUPER+N"}'));

// Editing
let r = m.setBinding('{}', 'spotlight', 'super+space');
check(() => assert.deepEqual(plain(r), { ok: true, text: '{"spotlight":"SUPER+space"}', error: '', conflict: null }));
r = m.setBinding(r.text, 'dashboard', 'SUPER+SPACE');
check(() => assert.equal(r.ok, false));
check(() => assert.match(r.error, /already used by Spotlight/));
check(() => assert.equal(m.setBinding('{"dnd":"SUPER+N"}', 'dnd', '').text, '{}'));
check(() => assert.equal(m.setBinding('{}', 'dnd', 'oops').ok, false));
check(() => assert.equal(m.setBinding('{}', 'bogus', 'SUPER+N').ok, false));
check(() => assert.equal(m.setBinding('{"dnd":"SUPER+N"}', 'dnd', 'super+n').ok, true));   // same action, same key is not a clash
check(() => assert.deepEqual(plain(m.parseBindings(m.suggested())), { spotlight: 'SUPER+space', 'control-centre': 'SUPER+C', dashboard: 'SUPER+D', input: 'SUPER+period', ...SYSTEM }));

// Shell quoting and the qs selector
const pre = ['qs', '-c', 'dynoshell'];
check(() => assert.deepEqual(plain(m.ipcPrefix('/home/u/.config/quickshell/dynoshell/shell.qml', '/home/u/.config')), ['qs', '-c', 'dynoshell']));
check(() => assert.deepEqual(plain(m.ipcPrefix('/home/u/.config/quickshell/other/shell.qml', '/home/u/.config')), ['qs', '-c', 'other']));
check(() => assert.deepEqual(plain(m.ipcPrefix('/home/u/src/dynoshell/shell.qml', '/home/u/.config')), ['qs', '-p', '/home/u/src/dynoshell']));
check(() => assert.deepEqual(plain(m.ipcPrefix('/home/u/.config/quickshell/shell.qml', '/home/u/.config')), ['qs', '-p', '/home/u/.config/quickshell']));   // the "default" config itself
check(() => assert.deepEqual(plain(m.ipcPrefix('/x/y z/shell.qml', '')), ['qs', '-p', '/x/y z']));
check(() => assert.equal(m.ipcCommandLine('dnd', pre), 'qs -c dynoshell ipc call toggles dnd'));
check(() => assert.equal(m.ipcCommandLine('dnd', ['qs', '-p', '/x/y z']), "qs -p '/x/y z' ipc call toggles dnd"));
check(() => assert.equal(m.ipcCommandLine('bogus', pre), ''));

// Lua output
check(() => assert.equal(m.bindLua('spotlight', 'SUPER+space', pre), 'hl.bind("SUPER + space", hl.dsp.exec_cmd("qs -c dynoshell ipc call island toggle spotlight"), { description = "DynoShell: Spotlight" })'));
check(() => assert.equal(m.bindLua('dnd', 'SUPER+SHIFT+N', pre), 'hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("qs -c dynoshell ipc call toggles dnd"), { description = "DynoShell: Do Not Disturb" })'));
// A path with quotes and spaces is escaped for the shell first, then for Lua.
check(() => assert.equal(m.bindLua('close', 'SUPER+Escape', ['qs', '-p', '/a "b"/c']), 'hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs -p \'/a \\"b\\"/c\' ipc call island close"), { description = "DynoShell: Close popups" })'));
check(() => assert.equal(m.bindLua('bogus', 'SUPER+N', pre), ''));
// hl.unbind compares text, so a bind is taken away under every name it can have.
check(() => assert.equal(m.unbindLua('SUPER+space'), 'free({ "space" }, { "SUPER" })'));
check(() => assert.equal(m.unbindLua('SUPER+SHIFT+2'), 'free({ "code:11", "2" }, { "SUPER", "SHIFT" })'));
check(() => assert.equal(m.unbindLua('SUPER+Prior'), 'free({ "Prior", "Page_Up" }, { "SUPER" })'));
// A digit is bound by its place: with AZERTY no key is called "1" (the key gives "ampersand").
check(() => assert.match(m.bindLua('dnd', 'SUPER+1', pre), /^hl\.bind\("SUPER \+ code:10", /));
check(() => assert.match(m.bindLua('dnd', 'SUPER+SHIFT+0', pre), /^hl\.bind\("SUPER \+ SHIFT \+ code:19", /));
check(() => assert.equal(m.confText({}, pre).split('\n').filter(l => l.startsWith('hl.')).length, 0));
check(() => assert.equal(m.confText({ close: 'SUPER+Escape' }, pre).includes('hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs -c dynoshell ipc call island close"), { description = "DynoShell: Close popups" })\n'), true));
check(() => assert.equal(m.confText({ dnd: 'SUPER+N' }, pre).startsWith('-- Generated by DynoShell'), true));

// Live changes: add, replace, remove, no-op
const ev = (lua) => ['hyprctl', 'eval', lua];
// The line that unbinds a key, after the function it calls.
const free = (spec) => m.FREE_LUA + '\n' + m.unbindLua(spec);
const unbinds = (lua) => lua.startsWith(m.FREE_LUA + '\nfree(');
// The new key is unbound before it is bound (keybinds.lua may already have bound it: a second bind would fire twice).
check(() => assert.deepEqual(plain(m.liveCommands({}, { spotlight: 'SUPER+space' }, pre)),
    [ev(free('SUPER+space')), ev(m.bindLua('spotlight', 'SUPER+space', pre))]));
check(() => assert.deepEqual(plain(m.liveCommands({ spotlight: 'SUPER+space' }, { spotlight: 'SUPER+SHIFT+S' }, pre)),
    [ev(free('SUPER+space')), ev(free('SUPER+SHIFT+S')), ev(m.bindLua('spotlight', 'SUPER+SHIFT+S', pre))]));
check(() => assert.deepEqual(plain(m.liveCommands({ spotlight: 'SUPER+space' }, {}, pre)), [ev(free('SUPER+space'))]));
check(() => assert.deepEqual(plain(m.liveCommands({ dnd: 'SUPER+N' }, { dnd: 'SUPER+N' }, pre)), []));
// Swapping two shortcuts between actions: both old keys are unbound before any bind of the same key
check(() => {
    const cmds = plain(m.liveCommands({ dnd: 'SUPER+N', caffeine: 'SUPER+M' }, { dnd: 'SUPER+M', caffeine: 'SUPER+N' }, pre));
    assert.equal(cmds.length, 4);   // each key is unbound once, even though two actions use it
    assert.deepEqual(cmds.map(c => unbinds(c[2])), [true, true, false, false]);   // unbinds first
});
// No key is unbound twice
check(() => {
    const cmds = plain(m.liveCommands({}, { dnd: 'SUPER+N', caffeine: 'SUPER+M' }, pre)).map(c => c[2]).filter(c => unbinds(c));
    assert.equal(new Set(cmds).size, cmds.length);
});
check(() => assert.deepEqual(plain(m.startupCommands({ dnd: 'SUPER+N' }, pre)), [ev(free('SUPER+N')), ev(m.bindLua('dnd', 'SUPER+N', pre))]));
check(() => assert.deepEqual(plain(m.startupCommands({}, pre)), []));

// Full re-apply: unwanted shortcuts that were bound earlier in the session are unbound too
check(() => assert.deepEqual(plain(m.resyncCommands({ 'SUPER+N': true, 'SUPER+M': true }, { dnd: 'SUPER+N' }, pre)),
    [ev(free('SUPER+M')), ev(free('SUPER+N')), ev(m.bindLua('dnd', 'SUPER+N', pre))]));
check(() => assert.deepEqual(plain(m.resyncCommands({ 'SUPER+N': true }, {}, pre)), [ev(free('SUPER+N'))]));
check(() => assert.deepEqual(plain(m.resyncCommands({}, {}, pre)), []));
check(() => assert.deepEqual(plain(m.resyncCommands(undefined, { dnd: 'SUPER+N' }, pre)), plain(m.startupCommands({ dnd: 'SUPER+N' }, pre))));
check(() => assert.deepEqual(plain(m.specSet({ dnd: 'SUPER+N', caffeine: 'SUPER+M' })), { 'SUPER+N': true, 'SUPER+M': true }));

// hyprctl reports failure in its output, not always in the exit code
check(() => assert.equal(m.evalSucceeded(0, 'ok\n'), true));
check(() => assert.equal(m.evalSucceeded(0, 'OK'), true));
check(() => assert.equal(m.evalSucceeded(0, 'error: attempt to call a nil value'), false));
check(() => assert.equal(m.evalSucceeded(0, ''), false));
check(() => assert.equal(m.evalSucceeded(1, 'ok'), false));

// Keyboard layouts
check(() => assert.equal(m.layoutLua('us,de'), 'hl.config({ input = { kb_layout = "us,de" } })'));
check(() => assert.equal(m.layoutLua('us"x'), 'hl.config({ input = { kb_layout = "us\\"x" } })'));
check(() => assert.equal(m.layoutFileText('us').trim().split('\n').pop(), 'hl.config({ input = { kb_layout = "us" } })'));
check(() => assert.equal(m.layoutLua('us,de', ',nodeadkeys'), 'hl.config({ input = { kb_layout = "us,de", kb_variant = ",nodeadkeys" } })'));
check(() => assert.equal(m.layoutLua('us', ''), 'hl.config({ input = { kb_layout = "us", kb_variant = "" } })'));
check(() => assert.equal(m.layoutLua('us', 'x"y'), 'hl.config({ input = { kb_layout = "us", kb_variant = "x\\"y" } })'));
check(() => assert.equal(m.layoutFileText('de', 'neo').trim().split('\n').pop(), 'hl.config({ input = { kb_layout = "de", kb_variant = "neo" } })'));

// Key capture (Qt key codes)
const META = 0x10000000, SHIFT = 0x02000000, CTRL = 0x04000000;
check(() => assert.equal(m.specFromQtKey(0x20, META), 'SUPER+space'));
check(() => assert.equal(m.specFromQtKey(0x43, META | SHIFT), 'SUPER+SHIFT+C'));
check(() => assert.equal(m.specFromQtKey(0x01000030, CTRL), 'CTRL+F1'));
check(() => assert.equal(m.specFromQtKey(0x43, 0), ''));          // a bare key is not a shortcut
check(() => assert.equal(m.specFromQtKey(0x01000020, META), '')); // Shift key alone
check(() => assert.equal(m.specFromQtKey(0x2c, META), 'SUPER+comma'));

check(() => assert.equal(m.specFromQtKey(0x01000000, META), 'SUPER+Escape'));
check(() => assert.equal(m.specFromQtKey(0x01000016, META), 'SUPER+Prior'));     // Page Up
check(() => assert.equal(m.normalizeSpec('SUPER+Prior'), 'SUPER+Prior'));       // and the stored form is valid again
check(() => assert.equal(m.specFromQtKey(0x01000017, CTRL), 'CTRL+Next'));
check(() => assert.equal(m.specFromQtKey(0x01000007, META), 'SUPER+Delete'));
check(() => assert.equal(m.specFromQtKey(0x01000002, META | SHIFT), 'SUPER+SHIFT+Tab'));   // Shift+Tab arrives as Backtab
// SHIFT+digit arrives as a symbol; the key itself is bound
check(() => assert.equal(m.specFromQtKey(0x21, META | SHIFT), 'SUPER+SHIFT+1'));   // "!"
check(() => assert.equal(m.specFromQtKey(0x29, META | SHIFT), 'SUPER+SHIFT+0'));   // ")"
check(() => assert.equal(m.specFromQtKey(0x3c, META | SHIFT), 'SUPER+SHIFT+comma'));   // "<"
check(() => assert.equal(m.specFromQtKey(0x21, META), ''));                          // "!" without Shift is not a known key
check(() => assert.equal(m.specFromQtKey(0x7e, META | SHIFT), 'SUPER+SHIFT+grave'));

// A shortcut needs SUPER, CTRL or ALT (SHIFT alone would take capital letters from every program)
check(() => assert.equal(m.setBinding('{}', 'dnd', 'SHIFT+A').ok, false));
check(() => assert.match(m.setBinding('{}', 'dnd', 'SHIFT+A').error, /SUPER, CTRL or ALT/));
check(() => assert.equal(m.setBinding('{}', 'dnd', 'ALT+SHIFT+A').ok, true));
check(() => assert.equal(m.setBinding('{}', 'dnd', 'CTRL+F5').ok, true));
// ...but a shortcut already stored without one stays valid (old settings files)
check(() => assert.deepEqual(plain(m.parseBindings('{"dnd":"SHIFT+A"}')), { dnd: 'SHIFT+A' }));
check(() => assert.equal(m.hasCommandModifier('SUPER+SHIFT+A'), true));
check(() => assert.equal(m.hasCommandModifier('SHIFT+F5'), false));

// "Use suggested" keeps what the user set for actions that have no suggestion
check(() => {
    const r = plain(m.applySuggested(JSON.stringify({ calendar: 'SUPER+K', spotlight: 'CTRL+space' })));
    assert.deepEqual(plain(m.parseBindings(r.text)), { spotlight: 'SUPER+space', 'control-centre': 'SUPER+C', dashboard: 'SUPER+D', input: 'SUPER+period', calendar: 'SUPER+K', ...SYSTEM });
    assert.deepEqual(r.skipped, []);
});
check(() => assert.deepEqual(plain(m.parseBindings(m.applySuggested('{}').text)), plain(m.parseBindings(m.suggested()))));
// A kept shortcut that blocks a suggestion wins; the suggestion is reported, not forced
check(() => {
    const r = plain(m.applySuggested(JSON.stringify({ weather: 'SUPER+C' })));
    assert.deepEqual(r.skipped, ['Control Centre']);
    assert.equal(plain(m.parseBindings(r.text)).weather, 'SUPER+C');
    assert.equal(plain(m.parseBindings(r.text))['control-centre'], undefined);
});
// Never loses an action's own shortcut when its suggestion cannot be used
check(() => {
    const r = plain(m.applySuggested(JSON.stringify({ weather: 'SUPER+C', 'control-centre': 'ALT+C' })));
    assert.equal(plain(m.parseBindings(r.text))['control-centre'], 'ALT+C');
});
check(() => assert.deepEqual(plain(m.parseBindings(m.applySuggested('not json').text)), plain(m.parseBindings(m.suggested()))));

// Clashes are reported with what holds the keys, and taken only when asked.
check(() => {
    const r = plain(m.setBinding('{"dashboard":"SUPER+D"}', 'calendar', 'super+d'));
    assert.equal(r.ok, false);
    assert.deepEqual(r.conflict, { kind: 'action', spec: 'SUPER+D', id: 'dashboard', label: 'System dashboard' });
    assert.equal(r.text, '{"dashboard":"SUPER+D"}');
});
check(() => {
    const r = plain(m.setBinding('{"dashboard":"SUPER+D","dnd":"SUPER+N"}', 'calendar', 'SUPER+D', { replace: true }));
    assert.equal(r.ok, true);
    assert.deepEqual(plain(m.parseBindings(r.text)), { calendar: 'SUPER+D', dnd: 'SUPER+N' });
});
const foreign = { 'SUPER+Q': 'killactive', 'SUPER+L': '' };
check(() => {
    const r = plain(m.setBinding('{}', 'calendar', 'SUPER+Q', { foreign }));
    assert.equal(r.ok, false);
    assert.deepEqual(r.conflict, { kind: 'hyprland', spec: 'SUPER+Q', label: 'killactive' });
    assert.match(r.error, /your Hyprland config \(killactive\)/);
});
check(() => assert.equal(m.setBinding('{}', 'lock', 'SUPER+L', { foreign }).error, 'SUPER+L is used by your Hyprland config.'));
check(() => assert.equal(m.setBinding('{}', 'calendar', 'SUPER+Q', { foreign, allowForeign: true }).text, '{"calendar":"SUPER+Q"}'));
// Keeping a key the action already has is not a new clash.
check(() => assert.equal(m.setBinding('{"calendar":"SUPER+Q"}', 'calendar', 'SUPER+Q', { foreign }).ok, true));
// An action clash is asked first (replace alone does not silently take a Hyprland key too).
check(() => assert.equal(m.setBinding('{}', 'calendar', 'SUPER+Q', { foreign, replace: true }).ok, false));
// Clearing never asks.
check(() => assert.equal(m.setBinding('{"calendar":"SUPER+Q"}', 'calendar', '', { foreign }).text, '{}'));
check(() => assert.match(m.conflictQuestion({ kind: 'action', spec: 'SUPER+D', id: 'dashboard', label: 'System dashboard' }, 'calendar'), /^SUPER\+D is already used by System dashboard\. Move it to Calendar\? System dashboard will then have no shortcut\.$/));
check(() => assert.match(m.conflictQuestion({ kind: 'hyprland', spec: 'SUPER+Q', label: 'killactive' }, 'calendar'), /^SUPER\+Q is used by your Hyprland config \(killactive\)\. Use it for Calendar anyway\?/));
check(() => assert.match(m.conflictQuestion({ kind: 'hyprland', spec: 'SUPER+L', label: '' }, 'lock'), /^SUPER\+L is used by your Hyprland config\. Use it for Lock screen/));
check(() => assert.equal(m.conflictQuestion(null, 'lock'), ''));
check(() => assert.equal(m.conflictQuestion({ kind: 'action', spec: 'X', label: 'Y' }, 'bogus'), ''));
// "Use suggested" never takes a key from the person's Hyprland config.
check(() => {
    const r = plain(m.applySuggested('{}', { 'SUPER+D': 'exec rofi', 'SUPER+C': '' }));
    assert.deepEqual(r.skipped, ['Control Centre', 'System dashboard']);
    assert.deepEqual(plain(m.parseBindings(r.text)), { spotlight: 'SUPER+space', input: 'SUPER+period', ...SYSTEM });
});
check(() => {
    // Already its own key: kept, not skipped.
    const r = plain(m.applySuggested('{"dashboard":"SUPER+D"}', { 'SUPER+D': 'x' }));
    assert.deepEqual(r.skipped, []);
    assert.equal(plain(m.parseBindings(r.text)).dashboard, 'SUPER+D');
});

// Hyprland's binds -> shortcuts (modifier bits from src/input/Keys.hpp)
check(() => assert.equal(m.specFromHypr(64, 'q'), 'SUPER+Q'));
check(() => assert.equal(m.specFromHypr(64 | 1, '1'), 'SUPER+SHIFT+1'));
check(() => assert.equal(m.specFromHypr(4 | 8, 'Delete'), 'CTRL+ALT+Delete'));
check(() => assert.equal(m.specFromHypr(64, 'Return'), 'SUPER+Return'));
check(() => assert.equal(m.specFromHypr(0, 'Q'), ''));          // no modifier: never a DynoShell shortcut
check(() => assert.equal(m.specFromHypr(0, 'Print'), 'Print'));   // but for the keys nobody types with
check(() => assert.equal(m.specFromHypr(0, 'XF86AudioMute'), 'XF86AudioMute'));
check(() => assert.equal(m.specFromHypr(64 | 16, 'q'), ''));        // Num Lock bit
check(() => assert.equal(m.specFromHypr(64 | 2, 'q'), ''));         // Caps Lock bit
check(() => assert.equal(m.specFromHypr(64, '', 24), ''));          // the place of a key that is no digit
check(() => assert.equal(m.specFromHypr(64, '', 10), 'SUPER+1'));   // "SUPER + code:10"
check(() => assert.equal(m.specFromHypr(65, '', 19), 'SUPER+SHIFT+0'));
check(() => assert.equal(m.specFromHypr(64, 'Page_Up', 0), 'SUPER+Prior'));
// Windows can be moved with a mouse button (R70), so those of the person's config count too.
check(() => assert.equal(m.specFromHypr(64, 'mouse:272'), 'SUPER+mouse-left'));
check(() => assert.equal(m.specFromHypr(64, 'mouse_down'), 'SUPER+wheel-down'));
check(() => assert.equal(m.specFromHypr(64, 'mouse:299'), ''));
check(() => assert.equal(m.specFromHypr('x', 'q'), ''));
const bindsJson = JSON.stringify([
    { modmask: 64, key: 'q', submap: '', dispatcher: 'killactive', arg: '' },
    { modmask: 64, key: 'L', submap: '', description: 'Lock the screen', dispatcher: 'function: 0x55', arg: '3' },
    { modmask: 64, key: 'Return', submap: '', dispatcher: 'function: 0x56', arg: '4' },
    { modmask: 64, key: 'E', submap: '', dispatcher: 'exec', arg: 'nautilus' },
    { modmask: 64, key: 'space', submap: '', description: 'DynoShell: Spotlight' },
    { modmask: 64, key: 'D', submap: '', dispatcher: 'exec', arg: 'rofi' },
    { modmask: 0, key: 'Escape', submap: 'resize', dispatcher: 'submap', arg: 'reset' },
    { modmask: 64, key: 'R', submap: 'resize', dispatcher: 'exec', arg: 'x' },
    { modmask: 64, key: 'U', submap: 'resize', submap_universal: 'true', dispatcher: 'exec', arg: 'y' },   // as Hyprland writes it
    { modmask: 64, key: 'I', submap: 'resize', submap_universal: 'false', dispatcher: 'function: 0x57', arg: '5' },
    { modmask: 0, key: 'Escape', submap: 'dynoshell-capture', description: 'x' },
    { modmask: 64, key: '', keycode: 12, submap: '', dispatcher: 'HL.Dispatcher(focus)', arg: '6' },
    { modmask: 64, key: 'mouse_down', submap: '', allow_input_capture: false, dispatcher: 'HL.Dispatcher(focus)', arg: '7' },
    { modmask: 64, key: 'mouse:272', mouse: true, submap: '', dispatcher: 'movewindow' },
    { modmask: 0, key: '', catch_all: true, submap: 'x' },
    { modmask: 64, key: 'X', submap: '', description: 'A'.repeat(80) },
    null, 5
]);
check(() => assert.deepEqual(plain(m.foreignBinds(bindsJson, { dashboard: 'SUPER+D' })), {
    'SUPER+Q': 'killactive',
    'SUPER+L': 'Lock the screen',
    'SUPER+Return': '',
    'SUPER+E': 'exec nautilus',
    // hl.unbind takes a key out of every submap too, so it is asked about first.
    'SUPER+R': 'exec x, in the submap resize',
    'SUPER+U': 'exec y',
    'SUPER+I': 'in the submap resize',
    'SUPER+3': 'focus',
    'SUPER+wheel-down': 'focus',
    'SUPER+mouse-left': 'movewindow',
    'SUPER+X': 'A'.repeat(57) + '...'
}));
// Hyprland 0.55 (no allow_input_capture) calls the wheel turned down mouse_up.
check(() => assert.deepEqual(plain(m.foreignBinds('[{"modmask":64,"key":"mouse_up","dispatcher":"x"},{"modmask":64,"key":"mouse_down","dispatcher":"y"}]', {})),
    { 'SUPER+wheel-down': 'x', 'SUPER+wheel-up': 'y' }));
// Hyprland 0.55.4's own answer to `hyprctl --batch "j/binds;binds"` for a bind on "SUPER + code:11"
// (shortened): the JSON has no key and no code, the text has it. Its dispatcher says nothing.
const binds055 = `[
{
    "mouse": false,
    "modmask": 64,
    "submap": "",
    "submap_universal": "false",
    "key": "Q",
    "keycode": 0,
    "catch_all": false,
    "description": "a\\nkey: x",
    "dispatcher": "__lua",
    "arg": "5"
},
{
    "mouse": false,
    "modmask": 64,
    "submap": "",
    "submap_universal": "false",
    "key": "",
    "keycode": 0,
    "catch_all": false,
    "description": "",
    "dispatcher": "__lua",
    "arg": "11"
}]


bindd
	modmask: 64
	submap: 
	key: Q
	keycode: 0
	catchall: false
	description: a
key: x
	dispatcher: __lua
	arg: 5

bind
	modmask: 64
	submap: 
	key: SUPER + code:11
	keycode: 0
	catchall: false
	description: 
	dispatcher: __lua
	arg: 11

`;
check(() => assert.deepEqual(plain(m.BINDS_COMMAND), ['hyprctl', '--batch', 'j/binds;binds']));
check(() => assert.deepEqual(plain(m.foreignBinds(binds055, {})), { 'SUPER+Q': 'a\nkey: x', 'SUPER+2': '' }));
check(() => assert.deepEqual(plain(m.foreignBinds(binds055, { 'win-workspace': 'SUPER+number' })), { 'SUPER+Q': 'a\nkey: x' }));
// 0.57 writes a line of flags too; when the two lists do not match, the JSON alone counts.
check(() => assert.deepEqual(plain(m.foreignBinds(binds055.replace(/\tmodmask/g, '\tflags: none\n\tmodmask'), {})), { 'SUPER+Q': 'a\nkey: x', 'SUPER+2': '' }));
check(() => assert.deepEqual(plain(m.foreignBinds(binds055.replace('bindd\n', 'x\n'), {})), { 'SUPER+Q': 'a\nkey: x' }));
check(() => assert.deepEqual(plain(m.foreignBinds('not json', {})), {}));
check(() => assert.deepEqual(plain(m.foreignBinds('{"a":1}', {})), {}));
check(() => assert.deepEqual(plain(m.foreignBinds('', {})), {}));
// The first bind of a key names it.
check(() => assert.deepEqual(plain(m.foreignBinds(JSON.stringify([
    { modmask: 64, key: 'q', dispatcher: 'killactive' }, { modmask: 64, key: 'Q', dispatcher: 'exec', arg: 'z' }]), {})), { 'SUPER+Q': 'killactive' }));

// Shortcut capture submap
check(() => assert.equal(m.CAPTURE_SUBMAP, 'dynoshell-capture'));
check(() => {
    const lua = m.captureBeginLua(true);
    assert.ok(lua.includes('hl.define_submap("dynoshell-capture", function() hl.bind("Escape", hl.dsp.submap("reset"), { description = "DynoShell: leave shortcut capture" }) end)'));
    assert.ok(lua.indexOf('define_submap') < lua.indexOf('hl.dispatch(hl.dsp.submap("dynoshell-capture"))'));
    assert.ok(lua.includes('timeout = 30000, type = "oneshot"'));
    assert.ok(lua.includes('if hl.timer then'));
    assert.ok(lua.startsWith('DYNOSHELL_CAPTURE = (DYNOSHELL_CAPTURE or 0) + 1\nlocal token = DYNOSHELL_CAPTURE'));
    assert.ok(lua.includes('if DYNOSHELL_CAPTURE == token then hl.dispatch(hl.dsp.submap("reset")) end'));
});
check(() => assert.ok(!m.captureBeginLua(false).includes('define_submap')));
check(() => assert.ok(m.captureBeginLua(false).includes('hl.dispatch(hl.dsp.submap("dynoshell-capture"))')));
check(() => assert.equal(m.captureEndLua(), 'DYNOSHELL_CAPTURE = (DYNOSHELL_CAPTURE or 0) + 1\nhl.dispatch(hl.dsp.submap("reset"))'));

// Consistency with the shell: every action must have an IPC target in shell.qml.
const shell = fs.readFileSync(path.join(__dirname, '../../shell.qml'), 'utf8');
const popupNames = plain(routes.names());
for (const id of plain(m.actionIds())) {
    const [target, fn, arg] = plain(m.action(id).ipc);
    check(() => assert.ok(shell.includes(`target: "${target}"`), `no IpcHandler "${target}"`));
    check(() => assert.match(shell, new RegExp(`function ${fn}\\(`), `no IPC function ${fn}`));
    if (fn === 'toggle' && target === 'island')
        check(() => assert.ok(popupNames.includes(arg), `unknown popup ${arg}`));
}
// Unique ids, unique suggestions.
check(() => assert.equal(new Set(plain(m.actionIds())).size, m.actionIds().length));
const sugg = Object.values(plain(m.parseBindings(m.suggested())));
check(() => assert.equal(new Set(sugg).size, sugg.length));

// ---- apps, terminal and media keys (SystemShortcuts.js) ----
const sys = load('components/data/SystemShortcuts.js');
// A key that nobody types with needs no modifier; every other does.
check(() => assert.equal(m.normalizeSpec('print'), 'Print'));
check(() => assert.equal(m.normalizeSpec('XF86AudioMute'), 'XF86AudioMute'));
check(() => assert.equal(m.normalizeSpec('XF86Launch1'), 'XF86Launch1'));
for (const bad of ['Return', 'F5', 'A', '1', 'number', 'mouse-left', 'wheel-up', 'XF86', 'XF86-x'])
    check(() => assert.equal(m.normalizeSpec(bad), '', bad));
check(() => assert.equal(m.setBinding('{}', 'screenshot', 'Print').text, '{"screenshot":"Print"}'));
check(() => assert.equal(m.setBinding('{}', 'screenshot', 'SHIFT+Print').ok, true));
check(() => assert.match(m.setBinding('{}', 'screenshot', 'SHIFT+F5').error, /only SHIFT/));
check(() => assert.equal(m.specFromQtKey(0x01000072, 0, 0), 'XF86AudioRaiseVolume'));
check(() => assert.equal(m.specFromQtKey(0x01000009, 0, 0), 'Print'));
check(() => assert.equal(m.specFromQtKey(0x41, 0, 0), ''));

const both = { qs: pre, terminal: '' };
check(() => assert.equal(m.bindLua('volume-down', 'XF86AudioLowerVolume', both),
    'hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { description = "DynoShell: Volume down", repeating = true, locked = true })'));
check(() => assert.equal(m.unbindLua('XF86AudioMute'), 'free({ "XF86AudioMute" }, {  })'));
// R78: DynoShell is asked first, because only it knows the external monitors.
check(() => assert.ok(m.bindLua('brightness-up', 'XF86MonBrightnessUp', { qs: ['qs', '-p', '/x/my shell'] })
    .includes('hl.dsp.exec_cmd("qs -p \'/x/my shell\' ipc call brightness up || brightnessctl --class=backlight set 5%+")')));
check(() => assert.ok(m.bindLua('brightness-down', 'XF86MonBrightnessDown', ['qs']).includes('"qs ipc call brightness down || brightnessctl --class=backlight -n set 5%-"')));
// Play also takes Pause: some keyboards and headsets send that.
check(() => assert.deepEqual(m.bindLua('media-play', 'XF86AudioPlay', both).split('\n').map(l => l.slice(0, 24)), ['hl.bind("XF86AudioPlay",', 'hl.bind("XF86AudioPause"']));
check(() => assert.deepEqual(plain(m.eachSpec('SUPER+XF86AudioPlay')), ['SUPER+XF86AudioPlay', 'SUPER+XF86AudioPause']));
// The selector alone still works, and the object gives the same command.
check(() => assert.equal(m.bindLua('dnd', 'SUPER+N', both), m.bindLua('dnd', 'SUPER+N', pre)));

// The terminal: the chosen one first, and the same list as config/hyprland.lua.
const base = fs.readFileSync(path.join(__dirname, '../../config/hyprland.lua'), 'utf8');
check(() => assert.ok(base.includes('[[' + sys.terminalLine('') + ']]')));
check(() => assert.match(sys.terminalLine('kitty'), /^for t in kitty "\$TERMINAL" xdg-terminal-exec ghostty alacritty /));
check(() => assert.equal(sys.terminalLine('x; rm -rf ~'), sys.terminalLine('')));
check(() => assert.ok(m.bindLua('terminal', 'SUPER+Return', { qs: pre, terminal: 'foot' }).includes('for t in foot \\"$TERMINAL\\"')));

// Apps: the id holds the name and the command.
const firefox = sys.appId('Fire: fox', 'firefox --new-window', false);
const htop = sys.appId('htop', 'htop', true);
check(() => assert.equal(firefox, 'run:Fire%3A%20fox:firefox --new-window'));
check(() => assert.equal(m.action(firefox).label, 'Fire: fox'));
check(() => assert.equal(m.action(firefox).exec, 'firefox --new-window'));
for (const bad of ['run:x', 'run::', 'run:%zz:a', 'run:a b:c', 'run:a: c', 'run:a:b\nc', 'other:a:b', 'run:' + 'x'.repeat(70) + ':a'])
    check(() => assert.equal(m.action(bad), null, bad));
check(() => assert.equal(sys.appId('x', 'y'.repeat(401), false), ''));
check(() => assert.equal(sys.appId('x', ' ', false), ''));
check(() => assert.equal(sys.entryCommand({ command: ['/opt/my app/run', '--x=1', "it's"] }), "'/opt/my app/run' --x=1 'it'\\''s'"));
check(() => assert.equal(sys.entryCommand(null), ''));
let apps = m.setBinding('{"dnd":"SUPER+N"}', firefox, 'SUPER+B').text;
apps = m.setBinding(apps, htop, 'SUPER+SHIFT+M').text;
check(() => assert.deepEqual(plain(m.parseBindings(apps)), { dnd: 'SUPER+N', [firefox]: 'SUPER+B', [htop]: 'SUPER+SHIFT+M' }));
check(() => assert.match(m.setBinding(apps, 'weather', 'SUPER+B').error, /already used by Fire: fox/));
check(() => assert.equal(m.setBinding(apps, firefox, '').text, JSON.stringify({ dnd: 'SUPER+N', [htop]: 'SUPER+SHIFT+M' })));
check(() => assert.ok(m.confText(m.parseBindings(apps), both).includes('hl.bind("SUPER + B", hl.dsp.exec_cmd("firefox --new-window"), { description = "DynoShell: Fire: fox" })\n')));
check(() => assert.match(m.confText(m.parseBindings(apps), both), /kitty\|foot\) exec \\"\$t\\" htop;;/));
check(() => assert.equal(m.liveCommands(m.parseBindings(apps), {}, both).length, 3));
check(() => assert.equal(m.startupCommands(m.parseBindings(apps), both).length, 6));
check(() => assert.deepEqual(Object.keys(plain(m.specSet(m.parseBindings(apps)))).sort(), ['SUPER+B', 'SUPER+N', 'SUPER+SHIFT+M']));
check(() => assert.ok(plain(m.cheatSheet(m.parseBindings(apps), {})).some(e => e.label === 'Fire: fox' && e.key === 'B')));
check(() => assert.equal(plain(m.parseBindings(m.applySuggested(apps, {}).text))[firefox], 'SUPER+B'));
check(() => assert.equal(m.cleared(apps, false), '{}'));
check(() => assert.equal(m.cleared(apps, true), m.serialize(m.parseBindings(apps))));
// No more than 40, and the ones there are can still change.
check(() => {
    const many = Object.fromEntries(Array.from({ length: 45 }, (_, i) => [sys.appId('a' + i, 'a' + i, false), 'SUPER+XF86Launch' + i]));
    const text = JSON.stringify(many);
    const kept = Object.keys(plain(m.parseBindings(text)));
    assert.equal(kept.length, 40);
    assert.match(m.setBinding(text, firefox, 'SUPER+B').error, /40 apps/);
    assert.equal(m.setBinding(text, kept[0], 'SUPER+B').ok, true);
});

check(() => assert.equal(m.shownSpec('XF86AudioRaiseVolume'), 'Volume up key'));
check(() => assert.equal(m.shownSpec('SUPER+XF86Launch1'), 'SUPER+Launch1 key'));
check(() => assert.equal(m.shownSpec('SUPER+B'), 'SUPER+B'));

// R75: what Hyprland gets is run by a real Lua where there is one: one bind that
// is refused leaves the others, and is named at the end.
{
    const cp = require('node:child_process');
    const lua = ['lua', 'lua5.4', 'lua5.5'].find(name => cp.spawnSync(name, ['-v']).status === 0);
    const binds = m.parseBindings(JSON.stringify({ spotlight: 'SUPER+space', dnd: 'XF86Nonsense', weather: 'SUPER+W' }));
    const run = (text) => cp.spawnSync(lua, ['-'], { encoding: 'utf8', input: `
        hl = { dsp = { exec_cmd = function(c) return c end }, get_config = function() end,
               unbind = function() end, bind = function(k) if k:find("Nonsense") then error("invalid key") end io.write(k, ";") end }
        ${text}` });
    const file = m.confText(binds, ['qs']);
    const packed = m.packed(Array(5).fill(m.startupCommands(binds, ['qs'])).flat()).map(c => c[2]);

    check(() => assert.ok(file.trim().split('\n').pop().startsWith('if DYNOSHELL_CONFIG then if #bad > 0')));
    check(() => assert.equal(packed.length, 1));
    if (lua) {
        const own = run('DYNOSHELL_CONFIG = "/c"\n' + file), theirs = run(file + '\nio.write("after")'), many = run(packed[0]);
        check(() => assert.equal(own.stdout, 'SUPER + space;SUPER + W;'));
        check(() => assert.match(own.stderr, /XF86Nonsense: .*invalid key/));
        check(() => assert.deepEqual([theirs.stdout, theirs.status], ['SUPER + space;SUPER + W;after', 0]));
        check(() => assert.equal(many.stdout, 'SUPER + space;SUPER + W;'.repeat(5)));
        check(() => assert.match(many.stderr, /XF86Nonsense: .*invalid key/));

        // A key that custom.lua took over is not freed, however it is written there.
        const freed = (before) => cp.spawnSync(lua, ['-'], { encoding: 'utf8', input:
            `hl = { unbind = function(k) io.write(k, ";") end }\n${before}\n${m.FREE_LUA}\n${m.unbindLua('SUPER+W')}\n${m.unbindLua('SUPER+Prior')}` }).stdout.split(';');
        const names = ['WIN + W', 'LOGO + W', 'MOD4 + W', 'META + W', 'SUPER + Prior', 'WIN + Page_Up'];
        check(() => assert.ok(['SUPER + W', ...names].every(k => freed('').includes(k))));
        const kept = freed('DYNOSHELL_YIELDED = { ["SUPER+W"] = true, ["WIN+W"] = true, ["SUPER+PAGE_UP"] = true }');
        check(() => assert.deepEqual([kept.includes('SUPER + W'), kept.includes('WIN + W'), kept.includes('SUPER + Page_Up'), kept.includes('SUPER + Prior')], [false, false, false, true]));
        check(() => assert.ok(freed('DYNOSHELL_YIELDED = { ["SUPER+W"] = true }\n' + m.TAKE_BACK_LUA).includes('SUPER + W')));
    }
}
check(() => assert.equal(m.onlyThisRefused(['hyprctl', 'eval', 'hl.bind("A", x)'], 0, 'error: invalid key'), true));
check(() => assert.equal(m.onlyThisRefused(['hyprctl', 'eval', 'hl.bind("A", x)'], 0, 'eval is only supported with the lua config manager'), false));
check(() => assert.equal(m.onlyThisRefused(['hyprctl', 'eval', 'hl.bind("A", x)'], 0, ''), false));
check(() => assert.equal(m.onlyThisRefused(['hyprctl', 'eval', 'hl.bind("A", x)'], 4, 'error'), false));

check(() => assert.equal(m.onlyThisRefused(m.liveCommands({}, { spotlight: 'SUPER+space' }, ['qs'])[0], 0, 'error: boom'), false));

{
    const theirs = { kind: 'hyprland', spec: 'SUPER+D', label: 'my menu' };
    check(() => assert.match(m.conflictQuestion(theirs, 'dashboard'), /^SUPER\+D is used by your Hyprland config \(my menu\)\. .*stops working while/));
    check(() => assert.match(m.conflictQuestion(theirs, 'dashboard', true), /^SUPER\+D is used by your custom\.lua \(my menu\)\. .*Take the line out of custom\.lua too/));
}

console.log(`Keybindings tests passed (${cases} cases).`);
