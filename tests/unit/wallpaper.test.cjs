#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/Wallpaper.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// pictures
check(() => assert.equal(m.isImage('/a/b.JPG'), true));
check(() => assert.equal(m.isImage('/a/b.webp'), true));
check(() => assert.equal(m.isImage('/a/b.txt'), false));
check(() => assert.equal(m.isImage('/a/noext'), false));
check(() => assert.equal(m.isImage(null), false));

// paths
check(() => assert.equal(m.expandHome('~/Pictures/Wallpapers/', '/home/me'), '/home/me/Pictures/Wallpapers'));
check(() => assert.equal(m.expandHome('~', '/home/me'), '/home/me'));
check(() => assert.equal(m.expandHome('relative/x', '/home/me'), ''));
check(() => assert.equal(m.expandHome('/a\nb', '/home/me'), ''));
check(() => assert.equal(m.expandHome('/', '/home/me'), '/'));
check(() => assert.equal(m.fileUrl('/home/me/my #1?.png'), 'file:///home/me/my%20%231%3F.png'));
check(() => assert.equal(m.fileUrl('x.png'), ''));
check(() => assert.equal(m.fileName('/a/b/c.png'), 'c.png'));

// the folder listing
check(() => assert.deepEqual(plain(m.parseList('/w/b.png\n/w/A.jpg\n/w/notes.txt\nrelative.png\n/w/b.png\n\n/w/c.JPEG\n')), ['/w/A.jpg', '/w/b.png', '/w/c.JPEG']));
check(() => assert.deepEqual(plain(m.parseList('')), []));
// R44: pictures in subfolders are kept together, hidden folders are left out
check(() => assert.deepEqual(plain(m.parseList('/w/z.png\n/w/nature/b.jpg\n/w/.thumbnails/x.png\n/w/nature/.cache/y.png\n/w/a.png\n/w/city/c.png\n', '/w')),
    ['/w/a.png', '/w/city/c.png', '/w/nature/b.jpg', '/w/z.png']));
check(() => assert.deepEqual(plain(m.parseList('/home/me/.local/share/wallpapers/a.png\n', '/home/me/.local/share/wallpapers')), ['/home/me/.local/share/wallpapers/a.png']));
check(() => assert.equal(m.parseList(Array.from({ length: 2500 }, (_, i) => '/w/p' + i + '.png').join('\n'), '/w').length, m.MAX_PICTURES));
// R44: the usual folders are found by themselves
check(() => assert.equal(m.picturesDir('# comment\nXDG_DESKTOP_DIR="$HOME/Desktop"\nXDG_PICTURES_DIR="$HOME/Gambar"\n', '/home/me'), '/home/me/Gambar'));
check(() => assert.equal(m.picturesDir('XDG_PICTURES_DIR="/data/pics"', '/home/me'), '/data/pics'));
check(() => assert.equal(m.picturesDir('XDG_PICTURES_DIR="$HOME/"', '/home/me'), ''));
check(() => assert.equal(m.picturesDir('', '/home/me'), ''));
check(() => {
    const g = m.folderGuesses('/home/me', '/home/me/Gambar');
    assert.equal(g[0], '/home/me/Gambar/Wallpapers');
    assert.ok(g.indexOf('/home/me/Pictures/Wallpapers') > 0 && g.indexOf('/home/me/Wallpapers') > g.indexOf('/home/me/Pictures/Wallpapers'));
    assert.equal(g[g.length - 1], '/home/me/Pictures');
    assert.equal(new Set(g).size, g.length);
});
check(() => assert.deepEqual(plain(m.folderGuesses('', '')), []));
check(() => assert.deepEqual(plain(m.guessCommand(['/a', 'rel', '/b'])), ['find', '-L', '/a', '/b', '-maxdepth', '0', '-type', 'd']));
check(() => assert.deepEqual(plain(m.guessCommand([])), []));
check(() => assert.equal(m.chooseFolder('/h/Wallpapers\n/h/Pictures/Wallpapers\n', ['/h/Pictures/Wallpapers', '/h/Wallpapers']), '/h/Pictures/Wallpapers'));
check(() => assert.equal(m.chooseFolder('', ['/h/a']), ''));
check(() => assert.equal(m.tildePath('/home/me/Pictures/W', '/home/me'), '~/Pictures/W'));
check(() => assert.equal(m.tildePath('/home/meow/x', '/home/me'), '/home/meow/x'));
check(() => {
    const c = m.listCommand('/home/me/Pictures');
    assert.deepEqual(plain(c.slice(0, 8)), ['find', '-L', '/home/me/Pictures/', '-maxdepth', '4', '-type', 'f', '(']);
    assert.equal(c[c.length - 1], ')');
    assert.ok(c.includes('*.webp'));
    assert.equal(c.filter(x => x === '-o').length, m.EXTENSIONS.length - 1);
});
check(() => assert.deepEqual(plain(m.listCommand('rel')), []));
check(() => assert.deepEqual(plain(m.listCommand('')), []));

// slideshow
check(() => assert.equal(m.nextPath(['/a', '/b', '/c'], '/b'), '/c'));
check(() => assert.equal(m.nextPath(['/a', '/b', '/c'], '/c'), '/a'));
check(() => assert.equal(m.nextPath(['/a', '/b'], '/zzz'), '/a'));
check(() => assert.equal(m.nextPath([], '/a'), ''));
check(() => assert.equal(m.shufflePath([], '/a', 0.5), ''));
check(() => assert.equal(m.shufflePath(['/a'], '/a', 0.7), '/a', 'one picture: that one'));
check(() => assert.equal(m.shufflePath(['/a', '/b', '/c'], '/zzz', 0), '/a', 'unknown current: any'));
check(() => assert.equal(m.shufflePath(['/a', '/b', '/c'], '/zzz', 0.99), '/c'));
check(() => assert.equal(m.shufflePath(['/a', '/b', '/c'], '/a', 0), '/b', 'never the current one'));
check(() => assert.equal(m.shufflePath(['/a', '/b', '/c'], '/a', 0.99), '/c'));
check(() => assert.equal(m.shufflePath(['/a', '/b', '/c'], '/b', 0), '/a'));
check(() => assert.equal(m.shufflePath(['/a', '/b', '/c'], '/b', 0.6), '/c'));
check(() => assert.equal(m.shufflePath(['/a', '/b', '/c'], '/c', 0.99), '/b'));
check(() => assert.equal(m.shufflePath(['/a', '/b'], '/a', 1), '/b', 'random is clamped below 1'));
check(() => assert.equal(m.shufflePath(['/a', '/b'], '/b', 'x'), '/a', 'a bad random counts as 0'));
check(() => {
    // Every other picture is reachable, the current one never is.
    const list = ['/a', '/b', '/c', '/d', '/e'];
    const seen = new Set();
    for (let k = 0; k < 100; ++k) seen.add(m.shufflePath(list, '/c', k / 100));
    assert.deepEqual([...seen].sort(), ['/a', '/b', '/d', '/e']);
});
check(() => assert.equal(m.slideshowRuns(true, 3, false, true), true));
check(() => assert.equal(m.slideshowRuns(true, 3, true, true), false, 'paused on battery'));
check(() => assert.equal(m.slideshowRuns(true, 3, true, false), true, 'on mains power it runs'));
check(() => assert.equal(m.slideshowRuns(true, 1, false, false), false, 'one picture: nothing to change'));
check(() => assert.equal(m.slideshowRuns(false, 5, false, false), false));

// per screen
check(() => assert.deepEqual(plain(m.parsePerScreen('{"DP-1":"/w/a.png","bad name":"/w/b.png","HDMI-A-1":"rel.png","eDP-1":"/w/c.jpg"}')), { 'DP-1': '/w/a.png', 'eDP-1': '/w/c.jpg' }));
check(() => assert.deepEqual(plain(m.parsePerScreen('[1]')), {}));
check(() => assert.deepEqual(plain(m.parsePerScreen('nope')), {}));
check(() => assert.equal(m.withScreen({}, 'DP-1', '/w/a.png'), '{"DP-1":"/w/a.png"}'));
check(() => assert.equal(m.withScreen({ 'DP-1': '/w/a.png', 'eDP-1': '/w/c.png' }, 'DP-1', ''), '{"eDP-1":"/w/c.png"}'));
check(() => assert.equal(m.withScreen({ b: '/2', a: '/1' }, '-x', '/3'), '{"a":"/1","b":"/2"}'));
check(() => assert.equal(m.pathFor('DP-1', { 'DP-1': '/own.png' }, '/slide.png', '/common.png'), '/own.png'));
check(() => assert.equal(m.pathFor('eDP-1', { 'DP-1': '/own.png' }, '/slide.png', '/common.png'), '/slide.png'));
check(() => assert.equal(m.pathFor('eDP-1', {}, '', '/common.png'), '/common.png'));
check(() => assert.equal(m.pathFor('eDP-1', {}, '', ''), ''));

// fitting
check(() => assert.deepEqual(plain(m.fill('fill')), { fillMode: 'PreserveAspectCrop', screenSized: true }));
check(() => assert.deepEqual(plain(m.fill('fit')), { fillMode: 'PreserveAspectFit', screenSized: true }));
check(() => assert.deepEqual(plain(m.fill('stretch')), { fillMode: 'Stretch', screenSized: true }));
check(() => assert.deepEqual(plain(m.fill('center')), { fillMode: 'Pad', screenSized: false }));
check(() => assert.deepEqual(plain(m.fill('tile')), { fillMode: 'Tile', screenSized: false }));
check(() => assert.deepEqual(plain(m.fill('bogus')), { fillMode: 'PreserveAspectCrop', screenSized: true }));

// other wallpaper programs
check(() => assert.deepEqual(plain(m.RUNNING_COMMAND), ['pgrep', '-l', '-x', 'swww-daemon|awww-daemon|hyprpaper|swaybg|mpvpaper|wpaperd']));
check(() => assert.deepEqual(plain(m.parseRunning('1234 swww-daemon\n99 hyprpaper\n1235 swww-daemon\n7 bash\nweird\n')), ['swww-daemon', 'hyprpaper']));
check(() => assert.deepEqual(plain(m.parseRunning('')), []));
check(() => assert.deepEqual(plain(m.stopCommand('awww-daemon')), ['pkill', '-x', 'awww-daemon']));
check(() => assert.deepEqual(plain(m.stopCommand('Hyprland')), []));

// parallax
check(() => assert.equal(m.parallaxPosition(1, 10), 0));
check(() => assert.equal(m.parallaxPosition(10, 10), 1));
check(() => assert.equal(m.parallaxPosition(4, 10), 1 / 3));
check(() => assert.equal(m.parallaxPosition(15, 10), 1, 'past the last stays at the end'));
check(() => assert.equal(m.parallaxPosition(2, 2), 1));
check(() => assert.equal(m.parallaxPosition(-98, 10), -1, 'special workspace keeps the place'));
check(() => assert.equal(m.parallaxPosition(0, 10), -1));
check(() => assert.equal(m.parallaxPosition(undefined, 10), -1));
check(() => assert.equal(m.parallaxPosition(6, 1), 5 / 9, 'a bad count falls back to 10'));
check(() => assert.deepEqual(plain(m.parallaxBox(1920, 1080, 10, 'horizontal', 0)), { x: 0, y: 0, width: 2112, height: 1080 }));
check(() => assert.deepEqual(plain(m.parallaxBox(1920, 1080, 10, 'horizontal', 1)), { x: -192, y: 0, width: 2112, height: 1080 }));
check(() => assert.deepEqual(plain(m.parallaxBox(1920, 1080, 10, 'horizontal', 0.5)), { x: -96, y: 0, width: 2112, height: 1080 }));
check(() => assert.deepEqual(plain(m.parallaxBox(1920, 1080, 20, 'vertical', 1)), { x: 0, y: -216, width: 1920, height: 1296 }));
check(() => assert.deepEqual(plain(m.parallaxBox(1920, 1080, 0, 'horizontal', 1)), { x: 0, y: 0, width: 1920, height: 1080 }, 'off: the screen'));
check(() => assert.deepEqual(plain(m.parallaxBox(100, 100, 500, 'horizontal', 9)), { x: -50, y: 0, width: 150, height: 100 }, 'amount and position are clamped'));

// R75: where a slideshow starts depends on the time only.
{
    const list = ['/a', '/b', '/c', '/d', '/e'];
    check(() => assert.equal(m.turnAt(Date.UTC(2026, 3, 2, 1), 1440, 0) - m.turnAt(Date.UTC(2026, 3, 1, 23), 1440, 0), 1));
    check(() => assert.equal(m.turnAt(Date.UTC(2026, 3, 1, 17, 30), 1440, -420), m.turnAt(Date.UTC(2026, 3, 1, 18), 1440, -420), 'half past midnight in Jakarta'));
    check(() => assert.equal(m.turnAt(Date.UTC(2026, 3, 1, 16, 30), 1440, -420) + 1, m.turnAt(Date.UTC(2026, 3, 1, 17, 30), 1440, -420), 'midnight in Jakarta'));
    check(() => assert.equal([0, 1, 2, 3, 4, 5].map((t) => m.startPath(list, t, false)).join(), '/a,/b,/c,/d,/e,/a'));
    for (const round of [0, 1, 77, 4109])
        check(() => assert.equal([0, 1, 2, 3, 4].map((t) => m.startPath(list, round * 5 + t, true)).sort().join(), list.join(), 'shuffled: every picture once a round'));
    check(() => assert.notEqual([0, 1, 2, 3, 4].map((t) => m.startPath(list, t, true)).join(), [5, 6, 7, 8, 9].map((t) => m.startPath(list, t, true)).join()));
    check(() => assert.equal(m.startPath([], 3, true), ''));
}

console.log(`ok   wallpaper: ${cases} cases`);
