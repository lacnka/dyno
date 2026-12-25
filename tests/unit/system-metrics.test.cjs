const assert = require('node:assert/strict');
const load = require('./_load.cjs');
const m = load('components/data/SystemMetrics.js');
const plain = v => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = fn => { fn(); cases++; };

const SAMPLE = [
  '--cpu', 'cpu  100 0 50 800 50 0 0 0 0 0',
  '--load', '0.52 0.40 0.31 1/500 1234',
  '--mem', 'MemTotal:       16000000 kB', 'MemAvailable:    4000000 kB', 'SwapTotal:       2000000 kB', 'SwapFree:        1500000 kB',
  '--temp', '45000', '61000', '0', '-5',
  '--net', 'Inter-|   Receive', ' face |bytes', '    lo: 999 1 0 0 0 0 0 0 999 1 0 0 0 0 0 0',
  '  eth0: 1000 10 0 0 0 0 0 0 2000 20 0 0 0 0 0 0', ' wlan0: 500 5 0 0 0 0 0 0 100 2 0 0 0 0 0 0'
].join('\n');

const s = m.parseSnapshot(SAMPLE);
check(() => assert.deepEqual(plain(s.cpu), { total: 1000, idle: 850 }));
check(() => assert.deepEqual(plain(s.load), [0.52, 0.4, 0.31]));
check(() => assert.deepEqual(plain(s.mem), { total: 16000000, available: 4000000, swapTotal: 2000000, swapFree: 1500000 }));
check(() => assert.equal(s.temp, 61));
check(() => assert.deepEqual(plain(s.net), { rx: 1500, tx: 2100 }));

check(() => assert.deepEqual(plain(m.parseNet(['docker0: 5 0 0 0 0 0 0 0 5 0', 'veth1: 9 0 0 0 0 0 0 0 9 0', 'eth0: 7 0 0 0 0 0 0 0 3 0'])), { rx: 7, tx: 3 }));

// R75: a VPN, a bond or a container sends the same bytes over the real interface as well.
check(() => assert.deepEqual(plain(m.parseNet(['wg0', 'tailscale0', 'proton0', 'nordlynx', 'bond0', 'podman1', 'br0', 'vnet3', 'enp3s0', 'wlp2s0', 'wwan0', 'usb0', 'eth1']
    .map(n => n + ': 7 0 0 0 0 0 0 0 3 0'))), { rx: 35, tx: 15 }));

// Missing / garbage input never throws and yields nulls
const empty = m.parseSnapshot('');
check(() => assert.deepEqual(plain(empty), { cpu: null, load: null, mem: null, temp: null, net: null }));
check(() => assert.equal(m.parseSnapshot(undefined).cpu, null));
check(() => assert.equal(m.parseSnapshot('--cpu\ncpu a b c d').cpu, null));
check(() => assert.equal(m.parseSnapshot('--temp\n200000').temp, null));
check(() => assert.equal(m.parseSnapshot('--net\n    lo: 1 1 0 0 0 0 0 0 1 1').net, null));

// CPU percentage from two counters
check(() => assert.equal(m.cpuPercent({ total: 1000, idle: 850 }, { total: 1200, idle: 950 }), 50));
check(() => assert.equal(m.cpuPercent({ total: 1000, idle: 850 }, { total: 1000, idle: 850 }), null));
check(() => assert.equal(m.cpuPercent(null, { total: 1, idle: 1 }), null));
check(() => assert.equal(m.cpuPercent({ total: 0, idle: 0 }, { total: 100, idle: 100 }), 0));
check(() => assert.equal(m.cpuPercent({ total: 0, idle: 0 }, { total: 100, idle: 0 }), 100));

// Network rates
check(() => assert.deepEqual(plain(m.netRate({ rx: 0, tx: 0 }, { rx: 2048, tx: 1024 }, 2)), { down: 1024, up: 512 }));
check(() => assert.deepEqual(plain(m.netRate({ rx: 500, tx: 500 }, { rx: 10, tx: 10 }, 2)), { down: 0, up: 0 }));
check(() => assert.deepEqual(plain(m.netRate(null, { rx: 1, tx: 1 }, 2)), { down: 0, up: 0 }));
check(() => assert.deepEqual(plain(m.netRate({ rx: 0, tx: 0 }, { rx: 1, tx: 1 }, 0)), { down: 0, up: 0 }));

// Formatting
check(() => assert.equal(m.formatRate(0), '0 B/s'));
check(() => assert.equal(m.formatRate(512), '512 B/s'));
check(() => assert.equal(m.formatRate(1536), '1.5 KB/s'));
check(() => assert.equal(m.formatRate(2048), '2 KB/s'));
check(() => assert.equal(m.formatRate(300 * 1024), '300 KB/s'));
check(() => assert.equal(m.formatRate(5.5 * 1048576), '5.5 MB/s'));
check(() => assert.equal(m.formatRate(NaN), '0 B/s'));

// History
check(() => assert.deepEqual(plain(m.pushSample([1, 2], 3, 3)), [1, 2, 3]));
check(() => assert.deepEqual(plain(m.pushSample([1, 2, 3], 4, 3)), [2, 3, 4]));
check(() => assert.deepEqual(plain(m.pushSample(undefined, 'x', 3)), [0]));

// Swap
check(() => assert.equal(m.swapPercent(s.mem), 25));
check(() => assert.equal(m.swapPercent({ swapTotal: 0, swapFree: 0 }), null));
check(() => assert.equal(m.swapPercent(null), null));

console.log(`SystemMetrics tests passed (${cases} cases).`);
