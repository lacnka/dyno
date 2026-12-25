#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/PointerTools.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const IMG = m.XCURSOR_IMAGE;

// A small XCursor file as numbers: two images (8 and 16 px) and one comment entry.
function cursorFile() {
    const img = (size, color) => [36, IMG, size, 1, size, size, 1, 2, 50].concat(new Array(size * size).fill(color));
    const header = [m.XCURSOR_MAGIC, 16, 65536, 3];
    const toc = [IMG, 8, 0, 4294770689, 1, 0, IMG, 16, 0];
    const first = (header.length + toc.length) * 4;
    toc[2] = first;
    const a = img(8, 0xff000000);
    toc[8] = first + a.length * 4;
    return { header: header.concat(toc), images: [a, img(16, 0x80800000)] };
}

check(() => assert.deepEqual(plain(m.numbers(' 1 2\n 3  x -4 5.5')), [1, 2, 3]));
check(() => {
    const f = cursorFile();
    const entries = plain(m.tocEntries(f.header));
    assert.equal(entries.length, 2, 'the comment entry is skipped');
    assert.deepEqual(entries.map(e => e.size), [8, 16]);
    assert.equal(m.pickImage(entries, 32).size, 16);
    assert.equal(m.pickImage(entries, 8).size, 8);
    assert.equal(m.pickImage(entries, 12).size, 16, 'a tie takes the larger');
    assert.equal(m.pickImage([], 32), null);
    assert.equal(m.pickImage([{ size: 200, position: 0 }], 32), null, 'too big is never read');
});
check(() => assert.deepEqual(plain(m.tocEntries([1, 16, 0, 1])), [], 'not an XCursor file'));
check(() => assert.deepEqual(plain(m.tocEntries([])), []));
check(() => assert.deepEqual(plain(m.tocEntries([m.XCURSOR_MAGIC, 15, 0, 1, IMG, 8, 0])), [], 'odd header size'));
check(() => assert.equal(m.chunkBytes(32), 36 + 32 * 32 * 8));
check(() => assert.equal(m.chunkBytes(500), 36 + 64 * 64 * 8));
check(() => {
    const image = m.imageFromChunk(cursorFile().images[0]);
    assert.equal(image.width, 8); assert.equal(image.height, 8); assert.equal(image.xhot, 1); assert.equal(image.yhot, 2);
    // One run per row of one colour.
    const runs = plain(m.runs(image));
    assert.equal(runs.length, 8);
    assert.deepEqual(runs[0], { x: 0, y: 0, w: 8, color: 'rgba(0,0,0,1)' });
});
check(() => assert.equal(m.imageFromChunk([36, IMG, 8, 1, 8, 8, 0, 0, 0, 1, 2]), null, 'short pixel data'));
check(() => assert.equal(m.imageFromChunk([36, IMG, 8, 1, 99, 8, 0, 0, 0]), null, 'too wide'));
check(() => assert.equal(m.imageFromChunk([1, 2, 3]), null));
// Premultiplied alpha is undone; a clear pixel is not painted.
check(() => assert.equal(m.cssColor(0x80800000), 'rgba(255,0,0,0.502)'));
check(() => assert.equal(m.cssColor(0x00ffffff), ''));
check(() => assert.equal(m.cssColor(0xffffffff), 'rgba(255,255,255,1)'));

// Theme scan output.
check(() => {
    const f = cursorFile();
    const text = [
        'T\tZeta\t/home/u/.icons/Zeta\txcursor\t/home/u/.icons/Zeta/cursors/left_ptr',
        'H\t ' + f.header.join(' '),
        'T\tHypr\t/usr/share/icons/Hypr\thyprcursor\t',
        'T\tZeta\t/usr/share/icons/Zeta\txcursor\t/usr/share/icons/Zeta/cursors/left_ptr',
        'H\t1 2 3',
        'T\tWeird\t/x\tpng\t',
        'T\tbad/name\t/x\txcursor\t',
        'garbage',
        'T\talpha\t/a\tboth\t/a/cursors/default'
    ].join('\n');
    const themes = plain(m.parseThemeScan(text));
    assert.deepEqual(themes.map(t => t.name), ['alpha', 'Hypr', 'Zeta'], 'sorted, first folder wins, junk dropped');
    assert.equal(themes[2].folder, '/home/u/.icons/Zeta');
    assert.equal(themes[2].entries.length, 2);
    assert.equal(themes[0].entries.length, 0, 'no H line: no entries');
    const asks = plain(m.previewRequests(themes, 32));
    assert.deepEqual(asks, [{ name: 'Zeta', file: '/home/u/.icons/Zeta/cursors/left_ptr', position: f.header.length * 4 + (9 + 64) * 4, bytes: m.chunkBytes(16) }]);
    const previews = plain(m.parsePreviews('I\tZeta\t' + f.images[1].join(' ') + '\nI\tBroken\t1 2 3\njunk'));
    assert.deepEqual(Object.keys(previews), ['Zeta']);
    assert.equal(previews.Zeta.width, 16);
    assert.equal(previews.Zeta.runs.length, 16);
});
check(() => {
    let text = '';
    for (let i = 0; i < 40; i++) text += `T\tt${String(i).padStart(2, '0')}\t/x\txcursor\t\n`;
    assert.equal(m.parseThemeScan(text).length, m.MAX_THEMES);
});
check(() => assert.equal(m.themeLabel('Bibata-Modern_Ice'), 'Bibata Modern Ice'));

// A real theme on this machine, when there is one (the test machine may have none).
const fs = require('node:fs');
const cp = require('node:child_process');
const real = '/usr/share/icons/Adwaita/cursors/left_ptr';
if (fs.existsSync(real)) {
    check(() => {
        const header = cp.execFileSync('od', ['-An', '-v', '-tu4', '-N', '784', real]).toString();
        const entry = m.pickImage(m.tocEntries(m.numbers(header)), 32);
        assert.ok(entry !== null);
        const chunk = cp.execFileSync('od', ['-An', '-v', '-tu4', '-j', String(entry.position), '-N', String(m.chunkBytes(entry.size)), real]).toString();
        const image = m.imageFromChunk(m.numbers(chunk));
        assert.ok(image !== null && image.width >= 16 && m.runs(image).length > 10);
    });
}

// Test area.
check(() => assert.equal(m.doubleClickVerdict(100, 400), 'Quick double-click'));
check(() => assert.equal(m.doubleClickVerdict(300, 400), 'Double-click'));
check(() => assert.ok(m.doubleClickVerdict(600, 400).startsWith('Two single clicks')));
check(() => assert.equal(m.doubleClickVerdict(-1, 400), ''));
check(() => assert.equal(m.doubleClickVerdict(NaN, 400), ''));
check(() => {
    let t = [];
    for (let i = 0; i < 30; i++) t = m.trailWith(t, i, i, 1000 + i * 10, 500, 20);
    assert.equal(t.length, 20, 'at most 20 points');
    assert.equal(t[t.length - 1].x, 29);
    assert.deepEqual(plain(m.trailAfter(t, 1000 + 29 * 10 + 600, 500)), [], 'all faded');
    assert.equal(m.trailAfter(t, 1500, 500).length, 20);
});
check(() => assert.equal(m.wheelNotches(240), 2));
check(() => assert.equal(m.wheelNotches(-30), -0.25));
check(() => assert.equal(m.wheelNotches('x'), 0));
check(() => assert.equal(m.meterLevel(-5, 10), 0.5));
check(() => assert.equal(m.meterLevel(50, 10), 1));
check(() => assert.equal(m.meterLevel(5, 0), 0));

console.log(`ok   pointer-tools: ${cases} cases`);
