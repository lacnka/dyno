#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/LayoutMemory.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
const eq = (a, b) => assert.deepEqual(plain(a), plain(b));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.address('0x55D1F2'), '55d1f2'));
check(() => assert.equal(m.address('55d1f2'), '55d1f2'));
check(() => assert.equal(m.address(''), ''));
check(() => assert.equal(m.address('zz'), ''));
check(() => assert.equal(m.address('1'.repeat(17)), ''));

// A new window keeps the layout and is remembered with it.
let r = m.focus(m.empty(), 'aaa', 0);
check(() => assert.equal(r.switchTo, -1));
check(() => eq(r.state.layouts, { aaa: 0 }));
// The person switches to layout 1 in it.
let s = m.layoutChanged(r.state, 1);
check(() => eq(s.layouts, { aaa: 1 }));
// Another window: new, keeps layout 1.
r = m.focus(s, 'bbb', 1);
check(() => assert.equal(r.switchTo, -1));
s = m.layoutChanged(r.state, 0);
check(() => eq(s.layouts, { aaa: 1, bbb: 0 }));
// Back to the first: switch to its layout.
r = m.focus(s, '0xAAA', 0);
check(() => assert.equal(r.switchTo, 1));
check(() => assert.equal(r.state.window, 'aaa'));
// Focusing a window that already has its layout switches nothing.
check(() => assert.equal(m.focus(s, 'bbb', 0).switchTo, -1));
// No window (empty workspace): nothing remembered, nothing switched.
r = m.focus(s, '', 1);
check(() => assert.equal(r.switchTo, -1));
check(() => eq(m.layoutChanged(r.state, 0).layouts, s.layouts));
// Unknown current layout: a new window is not remembered.
check(() => eq(m.focus(m.empty(), 'ccc', -1).state.layouts, {}));
check(() => eq(m.layoutChanged({ window: 'aaa', layouts: {}, order: [] }, -1).layouts, {}));
// Closing forgets.
s = m.closed(s, 'aaa');
check(() => eq(s.layouts, { bbb: 0 }));
check(() => eq(s.order, ['bbb']));
check(() => eq(m.closed(s, 'nope').layouts, { bbb: 0 }));
check(() => assert.equal(m.closed({ window: 'bbb', layouts: { bbb: 0 }, order: ['bbb'] }, 'bbb').window, ''));
// Reset keeps the focused window only.
check(() => eq(m.reset({ window: 'bbb', layouts: { bbb: 0 }, order: ['bbb'] }), { window: 'bbb', layouts: {}, order: [] }));
check(() => eq(m.reset(null), { window: '', layouts: {}, order: [] }));
// The oldest windows are forgotten past the limit.
check(() => {
    let st = m.empty();
    for (let i = 0; i < m.MAX_WINDOWS + 5; i++) st = m.focus(st, i.toString(16), 0).state;
    assert.equal(st.order.length, m.MAX_WINDOWS);
    assert.equal(Object.keys(st.layouts).length, m.MAX_WINDOWS);
    assert.equal(st.layouts['0'], undefined);
    assert.equal(st.layouts[(m.MAX_WINDOWS + 4).toString(16)], 0);
});
// The input state is never changed.
check(() => {
    const before = { window: 'a', layouts: { a: 0 }, order: ['a'] };
    m.layoutChanged(before, 3); m.focus(before, 'b', 1); m.closed(before, 'a');
    eq(before, { window: 'a', layouts: { a: 0 }, order: ['a'] });
});

console.log(`ok   layout-memory: ${cases} cases`);
