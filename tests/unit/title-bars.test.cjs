#!/usr/bin/env node
'use strict';

// Title bars (R71): what is kept, and what the plugin is told.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const t = load('components/data/TitleBars.js');
const root = path.join(__dirname, '..', '..');

let count = 0;
const check = fn => { fn(); count++; };
const plain = v => JSON.parse(JSON.stringify(v));

// The table ---------------------------------------------------------------------
for (const o of plain(t.OPTIONS)) {
    check(() => assert.ok(t.SECTIONS.some(s => s.id === o.section), o.key));
    check(() => assert.ok(fs.existsSync(path.join(root, 'assets/icons/settings', o.icon + '.svg')), o.icon));
    check(() => assert.notEqual(plain(t.values('{}'))[o.key], undefined, o.key));
}

// Off, and with every value as the plugin itself has it, unless chosen.
const hpp = fs.readFileSync(path.join(root, 'plugins/titlebars/options.hpp'), 'utf8');
const inPlugin = name => new RegExp('\\n {8}(?:int|bool) +' + name + '\\s*=\\s*([^;]+);').exec(hpp)[1];
for (const [key, name] of [['height', 'height'], ['button', 'button'], ['gap', 'gap'], ['size', 'textSize'], ['weight', 'weight'], ['grey', 'greyIdle'], ['line', 'line'], ['title', 'title'], ['floating', 'floatingOnly']])
    check(() => assert.equal(String(plain(t.values('{}'))[key]), inPlugin(name), key));

for (const bad of ['', 'null', '[]', '5', '{"on":1}', '{"height":"x","look":"odd","apps":5}'])
    check(() => assert.deepEqual(plain(t.parse(bad)), {}, bad));
check(() => assert.equal(t.values('{}').on, false));
check(() => assert.deepEqual(plain(t.parse('{"on":true,"height":400,"button":13,"look":"glass"}')), { on: true, height: 56, look: 'glass' }, 'in range, and only what is not as usual'));

const on = t.withValue('{}', 'on', true);
check(() => assert.equal(on, '{"on":true}'));
check(() => assert.equal(t.withValue(t.withValue(on, 'height', 40), 'height', undefined), on));
check(() => assert.equal(t.withValue(on, 'on', false), '{}'));

// Single apps -------------------------------------------------------------------
const apps = t.withApp(t.withApp(on, 'firefox', 'never'), 'org.kde.*', 'glass');
check(() => assert.deepEqual(plain(t.parse(apps)).apps, [{ app: 'firefox', as: 'never' }, { app: 'org.kde.*', as: 'glass' }]));
check(() => assert.equal(t.appChoice(apps, 'Firefox'), 'never'));
check(() => assert.equal(t.appChoice(apps, 'foot'), 'auto'));
check(() => assert.deepEqual(plain(t.parse(t.withApp(apps, 'firefox', 'auto'))).apps, [{ app: 'org.kde.*', as: 'glass' }]));
// "Code|code": the names one app can have.
const both = t.withApp(on, 'Code|code', 'never');
check(() => assert.deepEqual(plain(t.parse(both)).apps, [{ app: 'Code|code', as: 'never' }]));
check(() => assert.equal(t.appChoice(both, 'code'), 'never'));
check(() => assert.equal(t.appChoice(both, 'other|Code'), 'never'));
check(() => assert.deepEqual(plain(t.parse(t.withApp(both, 'code', 'glass'))).apps, [{ app: 'code', as: 'glass' }], 'not two for one app'));
check(() => assert.equal(t.withApp(on, '', 'never'), on));
check(() => assert.equal(t.withApp(on, 'a\nb', 'never'), on));

// For the plugin ----------------------------------------------------------------
const THEME = { bar: '#202020', idle: '#80101010', text: '#ffffff', dim: '#aaaaaa', island: '#000000', islandText: '#ffffff' };
const read = (text, extra) => {
    const line = t.command(text, THEME, extra || { font: 'Inter & Co' });
    assert.ok(line.startsWith('set '), line);
    return line.slice(4).split('&').map(p => { const [k, v] = p.split('='); return [k, decodeURIComponent(v)]; });
};
check(() => assert.equal(t.command('{}', THEME, {}), 'off'));
const cpp = fs.readFileSync(path.join(root, 'plugins/titlebars/options.cpp'), 'utf8');
const said = read(apps);
const get = key => said.filter(p => p[0] === key).map(p => p[1]);
check(() => assert.deepEqual(get('font'), ['Inter & Co']));
check(() => assert.deepEqual(get('height'), ['32']));
check(() => assert.deepEqual(get('hidden'), ['special:hidden']));
check(() => assert.deepEqual(get('theme'), ['202020ff,10101080,ffffffff,aaaaaaff,ffffff1a']));
// As many colours as the plugin wants, and glass is see-through.
for (const look of ['theme', 'glass', 'black'])
    check(() => assert.equal(get(look)[0].split(',').length, Number(/parts\.size\(\) != (\d)\)\s*return p;\s*p\.bar /.exec(cpp)[1]), look));
check(() => assert.ok(parseInt(get('glass')[0].split(',')[0].slice(6), 16) < 255));
// R77: windows without focus lose colour, with title bars and without them.
check(() => assert.deepEqual(get('fade'), ['0'], 'nothing is faded unless it was turned on'));
check(() => assert.deepEqual(read(on, { fade: 40 }).filter(p => p[0] === 'fade' || p[0] === 'bars'), [['fade', '40']]));
check(() => assert.equal(t.command('{}', THEME, { fade: 40 }), 'set bars=0&fade=40'));
check(() => assert.equal(t.command('{}', THEME, { fade: 0 }), 'off'));
check(() => assert.equal(t.command('{}', THEME, { fade: 250 }), 'set bars=0&fade=100'));
for (const key of ['bars', 'fade'])
    check(() => assert.ok(cpp.includes(`key == "${key}"`), key));
// The words under the two switches that need the plugin.
check(() => assert.match(t.switchWords(false, 'off', '', 'x'), /builds a small Hyprland plugin.*No password/));
check(() => assert.match(t.switchWords(true, 'building', '0.57.2', 'x'), /0\.57\.2/));
check(() => assert.equal(t.switchWords(true, 'on', '0.57.2', 'All is well.'), 'All is well.'));
for (const phase of ['problem', 'waiting'])
    check(() => assert.equal(t.switchWords(true, phase, '', 'x'), '', 'a banner says it'));
check(() => assert.deepEqual(get('app'), ['firefox|never', 'org.kde.*|auto|glass', 'org.quickshell|never'], 'the Settings window draws its own'));
check(() => assert.deepEqual(read(on, { scale: 1.5 }).filter(p => p[0] === 'size'), [['size', '20']]));
check(() => assert.deepEqual(read(both).filter(p => p[0] === 'app').map(p => p[1]), ['Code|never', 'code|never', 'org.quickshell|never'], 'each name'));
// Every key is one the plugin reads.
for (const key of new Set(said.map(p => p[0])))
    check(() => assert.ok(cpp.includes(`key == "${key}"`), key));

// Building ------------------------------------------------------------------------
const build = fs.readFileSync(path.join(root, 'plugins/titlebars/build.sh'), 'utf8');
check(() => assert.equal(t.buildProblem(0), ''));
for (const code of [1, 3, 4, 5, 6]) {
    check(() => assert.ok(t.buildProblem(code, '0.60.1').length > 20));
    check(() => assert.match(build, new RegExp(`exit ${code}\\b`)));
}
check(() => assert.deepEqual(plain(t.hyprland('{"version":"0.57.2","commit":"ABCDEF1234567","tag":"v0.57.2"}')), { version: '0.57.2', commit: 'abcdef1234567' }));
check(() => assert.deepEqual(plain(t.hyprland('{"commit":"x","tag":"v0.55.4-3-gabc"}')), { version: '0.55.4', commit: '' }));
for (const bad of ['', '{}', 'null', '[]'])
    check(() => assert.equal(t.hyprland(bad), null));
for (const v of ['0.55.4', '0.56.0', '0.57.2'])
    check(() => assert.ok(t.supported(v) && build.includes(v.slice(0, 4) + '*'), v));
for (const v of ['0.54.3', '0.58.0', '0.5', '1.57.0', ''])
    check(() => assert.ok(!t.supported(v), v));
// What titlebars.sh says, and nothing it can say is unknown here.
const steps = { building: ['building', false], loading: ['loading', false], ready: ['on', false], 'problem build 3': ['problem', true], 'problem build 6': ['waiting', true],
    'problem login': ['waiting', true], 'problem crashed': ['problem', true], 'problem hyprland': ['problem', true], 'problem load no thank you': ['problem', true] };
for (const [line, [phase, words]] of Object.entries(steps))
    check(() => { const p = t.progress(line, '0.57.2'); assert.equal(p.phase, phase, line); assert.equal(p.problem !== '', words, line); });
check(() => assert.match(t.progress('problem load no thank you').problem, /no thank you$/));
check(() => assert.equal(t.progress('something else'), null));
const loader = fs.readFileSync(path.join(root, 'plugins/titlebars/titlebars.sh'), 'utf8');
for (const [, word] of loader.matchAll(/^ *echo ([a-z]+)$/gm))
    check(() => assert.ok(t.progress(word) !== null, word));
for (const [, word] of loader.matchAll(/ problem ([a-z]+)/g))
    check(() => assert.ok(Object.keys(steps).some(s => s.startsWith('problem ' + word)), word));

// Apps with their own bar ----------------------------------------------------------
check(() => assert.equal(t.gtkLayout('{}'), 'close,minimize,maximize:'));
check(() => assert.equal(t.gtkLayout('{"side":"right"}'), ':minimize,maximize,close'));
const lights = fs.readFileSync(path.join(root, 'components/settings/TrafficLights.qml'), 'utf8');
for (const version of [3, 4]) {
    const css = t.gtkCss('{"button":16,"gap":10}', version);
    for (const colour of ['#ff5f57', '#febc2e', '#28c840'])
        check(() => assert.ok(css.includes(colour) && lights.includes(colour), colour));
    check(() => assert.ok(css.includes('min-width: 16px') && css.includes('margin: 0 5px')));
    check(() => assert.ok(css.includes(':backdrop') && !t.gtkCss('{"grey":false}', version).includes(':backdrop')));
    check(() => assert.equal(css.split('{').length, css.split('}').length));
    // Each reads only what it knows: GTK 3 logs a warning for anything else.
    check(() => assert.equal(css.includes('windowcontrols'), version === 4));
    check(() => assert.equal(css.includes('titlebutton'), version === 3));
    check(() => assert.equal(css.includes('-gtk-icon-size'), version === 4));
}

check(() => assert.equal(t.state('unknown request'), null));
check(() => assert.equal(t.state('{"version":"1","on":true,"windows":[]}').on, true));

console.log(`ok   title-bars: ${count} cases`);
