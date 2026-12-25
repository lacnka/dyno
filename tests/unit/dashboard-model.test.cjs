#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/DashboardModel.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.shortOs('Arch Linux'), 'Arch Linux'));
check(() => assert.equal(m.shortOs('Ubuntu 24.04.1 LTS'), 'Ubuntu 24.04'));
check(() => assert.equal(m.shortOs('Fedora Linux 40 (Workstation Edition)'), 'Fedora 40'));
check(() => assert.equal(m.shortOs('Debian GNU/Linux 12 (bookworm)'), 'Debian 12'));
check(() => assert.equal(m.shortOs(''), 'Linux'));
check(() => assert.equal(m.shortOs(undefined), 'Linux'));

check(() => assert.equal(m.shortKernel('6.8.9-arch1-1'), '6.8.9'));
check(() => assert.equal(m.shortKernel('6.12'), '6.12'));
check(() => assert.equal(m.shortKernel(''), '--'));

check(() => assert.equal(m.shortCpu('AMD Ryzen 7 5800H with Radeon Graphics'), 'Ryzen 7 5800H'));
check(() => assert.equal(m.shortCpu('Intel(R) Core(TM) i7-1165G7 @ 2.80GHz'), 'i7-1165G7'));
check(() => assert.equal(m.shortCpu('Unavailable'), '--'));
check(() => assert.equal(m.shortCpu(''), '--'));

check(() => assert.equal(m.shortGpu('NVIDIA Corporation GA106M [GeForce RTX 3060 Mobile / Max-Q] (rev a1)'), 'GeForce RTX 3060 Mobile / Max-Q'));
check(() => assert.equal(m.shortGpu('Intel Corporation Alder Lake-P GT2 [Iris Xe Graphics] (rev 0c)'), 'Iris Xe Graphics'));
check(() => assert.equal(m.shortGpu('Unavailable'), '--'));

check(() => assert.deepEqual(plain(m.parseUsage('7.9|15.6')), { available: true, used: 7.9, total: 15.6, percent: m.parseUsage('7.9|15.6').percent }));
check(() => assert.ok(Math.abs(m.parseUsage('50|200|25%').percent - 25) < 1e-9));
check(() => assert.equal(m.parseUsage('Unavailable').available, false));
check(() => assert.equal(m.parseUsage('1|0').available, false));
check(() => assert.equal(m.parseUsage('a|b').available, false));
check(() => assert.equal(m.parseUsage('300|200').percent, 100));

check(() => assert.equal(m.gib(7.94), '7.9'));
check(() => assert.equal(m.gib(120.4), '120'));
check(() => assert.equal(m.gib(8), '8'));
check(() => assert.equal(m.usageText(m.parseUsage('7.9|15.6')), '7.9 / 15.6 GB'));
check(() => assert.equal(m.usageText(m.parseUsage('x')), '--'));
check(() => assert.equal(m.clampPercent(150), 100));
check(() => assert.equal(m.clampPercent('abc'), 0));

// ---- colours and levels (R39) ----
check(() => assert.equal(m.seriesColor('memory', true), '#338ced'));
check(() => assert.equal(m.seriesColor('memory', false), '#257de0'));
check(() => assert.equal(m.seriesColor('cpu', true), '#e76624'));
check(() => assert.equal(m.seriesColor('nope', true), '#9c9c9c'));
check(() => assert.notEqual(m.seriesColor('down', false), m.seriesColor('up', false)));
check(() => assert.equal(m.temperatureLevel(61), 'good'));
check(() => assert.equal(m.temperatureLevel(70), 'warning'));
check(() => assert.equal(m.temperatureLevel(90), 'critical'));
check(() => assert.equal(m.temperatureLevel(null), ''));
check(() => assert.equal(m.temperatureLevel('x'), ''));
check(() => assert.equal(m.temperatureFraction(65), 0.5));
check(() => assert.equal(m.temperatureFraction(10), 0));
check(() => assert.equal(m.temperatureFraction(150), 1));
check(() => assert.equal(m.temperatureFraction(null), 0));
check(() => assert.deepEqual(plain(m.loadBars([0.5, 4, 20], 8)), [0.0625, 0.5, 1]));
check(() => assert.deepEqual(plain(m.loadBars([1, 2, 3, 4], 0)), [1, 1, 1]));
check(() => assert.deepEqual(plain(m.loadBars(null, 8)), []));
check(() => assert.deepEqual(plain(m.loadBars([-1, 'x', 2], 4)), [0, 0, 0.5]));

console.log(`dashboard-model: ${cases} checks passed`);
