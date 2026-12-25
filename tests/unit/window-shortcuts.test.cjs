#!/usr/bin/env node
'use strict';

// Settings > Windows, the Shortcuts tab (R70): the table of what windows can
// do, the Lua it becomes, and how it shares keys with the shell's shortcuts.

const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const load = require('./_load.cjs');

const w = load('components/data/WindowShortcuts.js');
const k = load('components/data/Keybindings.js');
const { ACTIONS, GROUPS } = w;

let count = 0;
const check = fn => { fn(); count++; };
const plain = v => JSON.parse(JSON.stringify(v));

// The table ------------------------------------------------------------------
const ids = plain(ACTIONS).map(a => a.id);
check(() => assert.equal(new Set(ids).size, ids.length));
check(() => assert.equal(new Set(plain(ACTIONS).map(a => a.label)).size, ids.length, 'two actions have the same name'));
check(() => assert.ok(ids.length >= 120));
for (const g of plain(GROUPS))
    check(() => assert.ok(w.inGroup(g.id).length > 0, `${g.id} is empty`));
for (const a of ACTIONS) {
    check(() => assert.match(a.id, /^win-[a-z-]+$/));
    check(() => assert.ok(GROUPS.some(g => g.id === a.group), a.id));
    check(() => assert.equal(['dsp', 'run', 'layouts', 'place', 'exec', 'ipc'].filter(kind => a[kind] !== undefined).length, 1, a.id));
    check(() => assert.ok(!(a.mouse && a.repeating), `${a.id}: Hyprland refuses a drag that repeats`));
    check(() => assert.equal(k.action(a.id).label, a.label));
    // A shell action never hides one for windows.
    check(() => assert.ok(!plain(k.actionIds()).includes(a.id)));
}

// Suggested keys: valid, fit their action, and never the same twice, also not
// with the shell's own suggestions.
const taken = {};
for (const a of k.ALL) {
    if (!a.suggested)
        continue;
    check(() => assert.equal(k.normalizeSpec(a.suggested), a.suggested, a.id));
    check(() => assert.equal(k.misfit(a, a.suggested), '', a.id));
    for (const one of k.eachSpec(a.suggested)) {
        check(() => assert.equal(taken[one], undefined, `${one}: ${a.id} and ${taken[one]}`));
        taken[one] = a.id;
    }
}
// hyprlock often has it (Keybindings.js, the lock action).
check(() => assert.equal(taken['SUPER+L'], undefined));

// The Lua --------------------------------------------------------------------
const bind = (id, spec) => k.bindLua(id, spec, ['qs', '-c', 'dynoshell']);
check(() => assert.equal(bind('win-close', 'SUPER+Q'), 'hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "DynoShell: Close" })'));
check(() => assert.equal(bind('win-nudge-up', 'SUPER+CTRL+up'), 'hl.bind("SUPER + CTRL + up", hl.dsp.window.move({ x = 0, y = -40, relative = true }), { description = "DynoShell: Nudge a floating window up", repeating = true })'));
check(() => assert.equal(bind('win-drag', 'SUPER+mouse-left'), 'hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { description = "DynoShell: Move a window", mouse = true })'));
// Turning the wheel down is mouse_down (src/keybinds/Manager.cpp), in 0.55 mouse_up.
check(() => assert.ok(bind('win-wheel-next', 'SUPER+wheel-down').startsWith('hl.bind("SUPER + " .. (hl.get_config("decoration.motion_blur.enabled") == nil and "mouse_up" or "mouse_down"), ')));
check(() => assert.equal(bind('win-gaming', 'SUPER+SHIFT+G'), 'hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd("qs -c dynoshell ipc call windows gaming"), { description = "DynoShell: Gaming mode" })'));
check(() => assert.match(bind('win-reload', 'SUPER+R'), /hl\.dsp\.exec_cmd\("hyprctl reload"\)/));

// One shortcut for ten numbers; 0 is the tenth.
const ten = bind('win-to-workspace', 'SUPER+SHIFT+number').split('\n');
check(() => assert.equal(ten.length, 10));
check(() => assert.equal(ten[0], 'hl.bind("SUPER + SHIFT + code:10", hl.dsp.window.move({ workspace = 1 }), { description = "DynoShell: Take the window to workspace 1" })'));
check(() => assert.match(ten[9], /^hl\.bind\("SUPER \+ SHIFT \+ code:19", hl\.dsp\.window\.move\(\{ workspace = 10 \}\)/));
check(() => assert.equal(k.unbindLua('SUPER+number').split('\n').length, 10));
check(() => assert.match(bind('win-group-number', 'ALT+number').split('\n')[2], /size >= 3 then hl\.dispatch\(hl\.dsp\.group\.active\(\{ index = 3 \}\)\)/));

// In a layout that has nothing like it the keys do nothing.
check(() => assert.ok(bind('win-turn', 'SUPER+J').includes('({ dwindle = "togglesplit", master = "orientationnext" })[s.tiled_layout] if m then')));

// Every line stands alone: keybinds.lua and one eval take many of them.
for (const a of ACTIONS) {
    const lua = bind(a.id, a.numbers ? 'SUPER+number' : a.mouse ? 'SUPER+mouse-left' : 'SUPER+X');
    check(() => assert.equal(lua.split('\n').length, a.numbers ? 10 : 1, a.id));
    check(() => assert.ok(!lua.includes(w.NUMBER), a.id));
}

// Real Lua reads all of it (when luac is here), and a part of the screen gets
// the size the same window has when it is tiled there.
const which = name => { try { return execFileSync('sh', ['-c', `command -v ${name}`]).toString().trim(); } catch (e) { return ''; } };
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'window-shortcuts-'));
try {
    const all = k.confText(Object.fromEntries(plain(ACTIONS).map(a => [a.id, a.numbers ? 'SUPER+number' : 'SUPER+X'])), ['qs']);
    fs.writeFileSync(path.join(dir, 'all.lua'), all);
    if (which('luac'))
        check(() => execFileSync('luac', ['-p', path.join(dir, 'all.lua')]));

    if (which('lua')) {
        const run = (name, text) => { const file = path.join(dir, name); fs.writeFileSync(file, text); return execFileSync('lua', [file]).toString().trim(); };
        // One gap for all sides, or [top, right, bottom, left].
        const sides = gap => { const [t, r, b, l] = Array.isArray(gap) ? gap : [gap, gap, gap, gap]; return `{ top = ${t}, right = ${r}, bottom = ${b}, left = ${l} }`; };
        const place = (at, monitor, gaps, before = '') => {
            const file = path.join(dir, 'place.lua');
            fs.writeFileSync(file, `
                local size, at
                local conf = { ["general.gaps_out"] = ${sides(gaps[0])}, ["general.gaps_in"] = ${sides(gaps[1])}, ["general.border_size"] = ${gaps[2]} }
                hl = {
                    get_config = function(k) return conf[k] end,
                    get_active_window = function() return { monitor = ${monitor} } end,
                    dispatch = function() end,
                    dsp = { window = { fullscreen_state = function() end, float = function() end,
                        resize = function(t) size = t end, move = function(t) at = t end } }
                }
                ${before}
                ;(${w.dispatcherLua({ place: at })})()
                print(at.x, at.y, size.x, size.y)`);
            return execFileSync('lua', [file]).toString().trim().split(/\s+/).map(Number);
        };
        // "Wider" is wider on both sides of a split: Hyprland moves the edge
        // between the two windows, which makes the right one narrower.
        const wider = (id, side) => {
            const file = path.join(dir, 'wider.lua');
            fs.writeFileSync(file, `
                local win = { size = { x = 600, y = 400 } }
                hl = {
                    get_active_window = function() return win end,
                    dispatch = function(t) win.size = { x = win.size.x + t.x * ${side}, y = win.size.y + t.y * ${side} } end,
                    dsp = { window = { resize = function(t) return t end } }
                }
                ;(${w.dispatcherLua(w.action(id))})()
                print(win.size.x, win.size.y)`);
            return execFileSync('lua', [file]).toString().trim().split(/\s+/).map(Number);
        };
        for (const side of [1, -1]) {
            check(() => assert.deepEqual(wider('win-wider', side), [640, 400]));
            check(() => assert.deepEqual(wider('win-shorter', side), [600, 360]));
            check(() => assert.deepEqual(wider('win-bigger', side), [640, 440]));
        }
        // Measured in Hyprland 0.57.2: tiled left and right halves of 1280x800 with
        // gaps 18 and 11 and a border of 3 are 21,21 605x758 and 654,21 605x758.
        const screen = '{ x = 0, y = 0, width = 1280, height = 800, scale = 1, transform = 0 }';
        check(() => assert.deepEqual(place([0, 0, 0.5, 1], screen, [18, 11, 3]), [21, 21, 605, 758]));
        check(() => assert.deepEqual(place([0.5, 0, 0.5, 1], screen, [18, 11, 3]), [654, 21, 605, 758]));
        check(() => assert.deepEqual(place([0, 0.5, 1, 0.5], screen, [18, 11, 3]), [21, 414, 1238, 365]));
        // Every side has its own gap: 20 at the top, 5 elsewhere, and 4 and 6 between two.
        check(() => assert.deepEqual(place([0, 0, 0.5, 1], screen, [[20, 5, 5, 5], [0, 4, 0, 6], 0]), [5, 20, 631, 775]));
        check(() => assert.deepEqual(place([0.5, 0, 0.5, 1], screen, [[20, 5, 5, 5], [0, 4, 0, 6], 0]), [646, 20, 629, 775]));
        // A bar at the top, a scaled screen right of another one, and one that is turned.
        check(() => assert.deepEqual(place([0, 0, 1, 1], '{ x = 1920, y = 0, width = 3840, height = 2160, scale = 2, transform = 0, reserved = { top = 40, bottom = 0, left = 0, right = 0 } }', [10, 5, 2]), [1932, 52, 1896, 1016]));
        check(() => assert.deepEqual(place([0, 0, 1, 1], '{ x = 0, y = 0, width = 1920, height = 1080, scale = 1, transform = 1 }', [0, 0, 0]), [0, 0, 1080, 1920]));
        // Hyprland 0.55 does not say what panels keep free: DynoShell's own strip is told, for its own screen.
        const strip = name => `{ name = "${name}", x = 0, y = 0, width = 1000, height = 800, scale = 1, transform = 0 }`;
        check(() => assert.deepEqual(place([0, 0, 1, 1], strip('DP-1'), [0, 0, 0], w.reservedLua('DP-1', 56)), [0, 56, 1000, 744]));
        check(() => assert.deepEqual(place([0, 0, 1, 1], strip('DP-2'), [0, 0, 0], w.reservedLua('DP-1', 56)), [0, 0, 1000, 800]));

        // hyprland.lua may write a bind in any order and with other names: all are taken away.
        const freed = spec => new Set(run('free.lua', `hl = { unbind = function(t) print((t:gsub("%s", ""):lower())) end }
            ${k.FREE_LUA}
            ${k.unbindLua(spec)}`).split('\n'));
        check(() => assert.deepEqual([...freed('SUPER+Q')].sort(), ['logo+q', 'meta+q', 'mod4+q', 'super+q', 'win+q']));
        check(() => { const all = freed('SUPER+SHIFT+CTRL+2');
            assert.equal(all.size, 6 * 5 * 2 * 2);
            for (const t of ['super+shift+ctrl+code:11', 'shift+super+ctrl+2', 'control+win+shift+2']) assert.ok(all.has(t), t); });

        // "Small and always on top" only puts back what it made small itself.
        const small = (before, reload) => run('small.lua', `
            local win = { address = "0x1", tags = {}, floating = ${before.floating}, pinned = ${!!before.pinned}, at = { x = 50, y = 60 }, size = { x = 500, y = 400 }, monitor = ${screen} }
            local W = {}
            hl = {
                get_config = function(k) return k == "general.border_size" and 0 or ${sides(0)} end,
                get_active_window = function() return win end,
                dispatch = function(d) if d then d() end end,
                dsp = { window = {
                    fullscreen_state = function() end,
                    float = function(t) return function() win.floating = t.action == "enable" end end,
                    pin = function(t) return function() win.pinned = t.action == "enable" end end,
                    resize = function(t) return function() win.size = t end end,
                    move = function(t) return function() win.at = t end end,
                    tag = function(t) return function() if t.tag:sub(1, 1) == "+" then win.tags = { t.tag:sub(2) } else win.tags = {} end end end } }
            }
            local function say() io.write(win.at.x, ",", win.at.y, " ", win.size.x, "x", win.size.y, " ", tostring(win.floating), " ", tostring(win.pinned), " ", #win.tags, "|") end
            local press = ${w.dispatcherLua(w.action('win-pip'))}
            press() say() ${reload ? 'DYNOSHELL_SMALL = nil' : ''} press() say()`);
        check(() => assert.equal(small({ floating: false }), '896,560 384x240 true true 1|896,560 384x240 false false 0|'));
        check(() => assert.equal(small({ floating: true }), '896,560 384x240 true true 1|50,60 500x400 true false 0|'));
        check(() => assert.equal(small({ floating: true, pinned: true }), '896,560 384x240 true true 1|50,60 500x400 true true 0|'));
        check(() => assert.match(small({ floating: true }, true), /false false 0\|$/));

        // Hyprland's own "urgent or last" goes to an old window when none is urgent.
        const urgent = there => run('urgent.lua', `hl = { get_urgent_window = function() return ${there} end, dispatch = print, dsp = { focus = function(t) return tostring(t.window) .. " " .. tostring(t.last) end } }
            ;(${w.dispatcherLua(w.action('win-urgent'))})()`);
        check(() => assert.equal(urgent('"w"'), 'w nil'));
        check(() => assert.equal(urgent('nil'), 'nil true'));
    }
} finally {
    fs.rmSync(dir, { recursive: true, force: true });
}

// Keys shared with the shell -------------------------------------------------
check(() => assert.equal(k.normalizeSpec('super+Mouse-Left'), 'SUPER+mouse-left'));
check(() => assert.equal(k.normalizeSpec('win+number'), 'SUPER+number'));
check(() => assert.equal(k.normalizeSpec('mouse-left'), ''));
check(() => assert.deepEqual(plain(k.eachSpec('SUPER+Q')), ['SUPER+Q']));
check(() => assert.deepEqual(plain(k.eachSpec('')), []));

const set = (text, id, spec, options) => plain(k.setBinding(text, id, spec, options));
// Any number stands for all ten.
check(() => assert.equal(set('{}', 'win-workspace', 'SUPER+3').text, '{"win-workspace":"SUPER+number"}'));
check(() => assert.match(set('{}', 'win-workspace', 'SUPER+Q').error, /any number/));
check(() => assert.match(set('{}', 'win-close', 'SUPER+number').error, /1 to 10/));
check(() => assert.match(set('{}', 'win-drag', 'SUPER+Q').error, /mouse button/));
check(() => assert.match(set('{}', 'win-drag', 'SUPER+wheel-up').error, /mouse button/));
check(() => assert.match(set('{}', 'spotlight', 'SUPER+mouse-left').error, /only work for windows/));
check(() => assert.equal(set('{}', 'win-close', 'SUPER+mouse-middle').ok, true));
check(() => assert.match(set('{}', 'win-close', 'SHIFT+mouse-middle').error, /SUPER, CTRL or ALT/));
// What does not fit is dropped from a stored text too.
check(() => assert.deepEqual(plain(k.parseBindings('{"win-drag":"SUPER+Q","win-close":"SUPER+Q","win-nothing":"SUPER+Z","dnd":"SUPER+number"}')), { 'win-close': 'SUPER+Q' }));

// One of the ten is a clash, both ways, and "use it anyway" frees them all.
const three = '{"dnd":"SUPER+3","caffeine":"SUPER+5","win-close":"SUPER+Q"}';
check(() => assert.equal(set(three, 'win-workspace', 'SUPER+1').conflict.id, 'dnd'));
check(() => assert.deepEqual(JSON.parse(set(three, 'win-workspace', 'SUPER+1', { replace: true }).text), { 'win-close': 'SUPER+Q', 'win-workspace': 'SUPER+number' }));
check(() => assert.equal(set('{"win-workspace":"SUPER+number"}', 'dnd', 'SUPER+7').conflict.id, 'win-workspace'));
check(() => assert.match(set('{}', 'win-workspace', 'SUPER+1', { foreign: { 'SUPER+4': 'focus' } }).error, /^SUPER\+4 is used by your Hyprland config \(focus\)/));
check(() => assert.equal(set('{}', 'win-close', 'SUPER+Q', { foreign: { 'SUPER+Q': '' } }).conflict.kind, 'hyprland'));

// Use suggested --------------------------------------------------------------
const win = { windows: true };
check(() => {
    const r = plain(k.applySuggested('{}', {}, win));
    assert.equal(r.added, ACTIONS.filter(a => a.suggested).length);
    assert.deepEqual(r.skipped, []);
    // None of the shell's own.
    assert.ok(Object.keys(JSON.parse(r.text)).every(id => id.startsWith('win-')));
});
check(() => {
    // What the person chose stays, for windows and for the shell.
    const r = plain(k.applySuggested('{"win-close":"SUPER+W","dnd":"SUPER+F"}', { 'SUPER+left': 'focus', 'SUPER+7': '', 'SUPER+mouse-left': 'drag' }, win));
    const b = JSON.parse(r.text);
    assert.equal(b['win-close'], 'SUPER+W');
    assert.equal(b.dnd, 'SUPER+F');
    for (const id of ['win-focus-left', 'win-workspace', 'win-drag', 'win-fullscreen'])
        assert.equal(b[id], undefined, id);
    assert.equal(r.why['win-focus-left'], 'SUPER+left is used by your Hyprland config (focus)');
    assert.equal(r.why['win-workspace'], 'SUPER+7 is used by your Hyprland config');
    assert.equal(r.why['win-fullscreen'], 'SUPER+F is used by Do Not Disturb');
    assert.equal(r.skipped.length, 4);
    // Again changes nothing.
    assert.equal(plain(k.applySuggested(r.text, { 'SUPER+left': 'focus', 'SUPER+7': '', 'SUPER+mouse-left': 'drag' }, win)).added, 0);
});
// The shell's "Use suggested" and "Clear all" leave the windows alone.
check(() => assert.equal(JSON.parse(k.applySuggested('{"win-close":"SUPER+Q"}', {}).text)['win-close'], 'SUPER+Q'));
check(() => assert.deepEqual(plain(k.applySuggested('{"win-hide":"SUPER+D"}', {})).skipped, ['System dashboard']));
check(() => assert.equal(k.cleared('{"win-close":"SUPER+Q","dnd":"SUPER+N"}', false), '{"win-close":"SUPER+Q"}'));
check(() => assert.equal(k.cleared('{"win-close":"SUPER+Q","dnd":"SUPER+N"}', true), '{"dnd":"SUPER+N"}'));

// Calls to Hyprland ----------------------------------------------------------
check(() => {
    // Every shortcut at once goes in a few calls, and none is lost or reordered.
    const all = k.parseBindings(k.applySuggested('{}', {}, win).text);
    const commands = k.startupCommands(all, ['qs']);
    const few = k.packed(commands);
    assert.ok(few.length <= 6, `${few.length} calls`);
    assert.ok(few.every(c => c[0] === 'hyprctl' && c[1] === 'eval' && c[2].split('\n').length <= 60));
    // The same lines in the same order; the function they call once in each call,
    // and what keeps a refused key from stopping the others around each (R75).
    const once = [k.FREE_LUA, k.TRY_LUA, k.BAD_LUA];
    const lines = list => list.map(c => c[2]).join('\n').split('\n').filter(l => !once.includes(l.trim())).map(l => l.trim()).join('\n');
    assert.equal(lines(few), lines(commands));
    assert.ok(few.filter(c => c[2].includes('hl.bind("')).every(c => c[2].split(k.TRY_LUA).length === 2 && c[2].split(k.BAD_LUA).length === 2));
    assert.ok(few.every(c => c[2].split(k.FREE_LUA).length === (/^free\(/m.test(c[2]) ? 2 : 1)));
});
check(() => assert.equal(k.packed(k.startupCommands({ dnd: 'SUPER+N' }, ['qs'])).length, 2));
// From one shortcut for ten to a single one of them: all unbinds come first.
check(() => {
    const lines = k.liveCommands({ 'win-workspace': 'SUPER+number' }, { dnd: 'SUPER+3' }, ['qs']).map(c => c[2]).join('\n').split('\n');
    assert.equal(lines.filter(l => l.startsWith('free(')).length, 11);
    assert.match(lines[lines.length - 1], /^hl\.bind\("SUPER \+ code:12"/);
});

// Reading what Hyprland has ---------------------------------------------------
check(() => {
    const binds = JSON.stringify([
        { modmask: 64, key: 'mouse:272', mouse: true, submap: '', dispatcher: 'HL.Dispatcher(drag)', arg: '1' },
        { modmask: 64, key: 'mouse_up', submap: '', allow_input_capture: false, dispatcher: 'HL.Dispatcher(toggle_special)', arg: '2' },
        { modmask: 64, key: '1', submap: '', description: 'DynoShell: Workspace 1', dispatcher: 'x' },
        { modmask: 64, key: '2', submap: '', dispatcher: 'HL.Dispatcher(focus)', arg: '3' }]);
    // The names of a Lua config, without Hyprland's own number.
    assert.deepEqual(plain(k.foreignBinds(binds, {})), { 'SUPER+mouse-left': 'drag', 'SUPER+wheel-up': 'toggle special', 'SUPER+2': 'focus' });
    // Keys this shell binds are not the person's, also one of ten.
    assert.deepEqual(plain(k.foreignBinds(binds, { 'win-workspace': 'SUPER+number' })), { 'SUPER+mouse-left': 'drag', 'SUPER+wheel-up': 'toggle special' });
});
check(() => {
    const sheet = plain(k.cheatSheet({ 'win-workspace': 'SUPER+number', 'win-drag': 'SUPER+mouse-left' }, { 'SUPER+4': 'mine', 'SUPER+T': 'kitty' }));
    assert.deepEqual(sheet.map(e => e.key), ['1 to 0', 'Left button', 'T']);
});

// What the field hears -------------------------------------------------------
const SUPER = 0x10000000, SHIFT = 0x02000000;
check(() => assert.equal(k.specFromQtButton(1, SUPER), 'SUPER+mouse-left'));
check(() => assert.equal(k.specFromQtButton(8, SUPER | SHIFT), 'SUPER+SHIFT+mouse-back'));
check(() => assert.equal(k.specFromQtButton(1, 0), ''));
check(() => assert.equal(k.specFromQtButton(1024, SUPER), ''));
check(() => assert.equal(k.specFromQtWheel(-120, SUPER), 'SUPER+wheel-down'));
check(() => assert.equal(k.specFromQtWheel(120, SUPER), 'SUPER+wheel-up'));
check(() => assert.equal(k.specFromQtWheel(0, SUPER), ''));
check(() => assert.equal(k.specFromQtKey(0x5b, SUPER), 'SUPER+bracketleft'));
// SHIFT+2 gives a quote on a German keyboard; the key's place says it is the 2.
check(() => assert.equal(k.specFromQtKey(0x22, SUPER | SHIFT, 11), 'SUPER+SHIFT+2'));
check(() => assert.equal(k.specFromQtKey(0x3d, SUPER | SHIFT, 19), 'SUPER+SHIFT+0'));
check(() => assert.equal(k.specFromQtKey(0x22, SUPER | SHIFT), 'SUPER+SHIFT+apostrophe'));
check(() => assert.equal(k.specFromQtKey(0x41, SUPER | SHIFT, 38), 'SUPER+SHIFT+A'));

// Told to Hyprland 0.55: only a real screen name and a real height.
check(() => assert.equal(w.reservedLua('eDP-1', 56.4), 'DYNOSHELL_RESERVED = { ["eDP-1"] = { top = 56 } }'));
for (const [name, top] of [['', 56], [null, 56], ['DP-1"] = os.exit()', 56], ['DP-1', 0], ['DP-1', NaN]])
    check(() => assert.equal(w.reservedLua(name, top), '', String(name)));

console.log(`ok   window-shortcuts: ${count} cases`);
