'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const source = fs.readFileSync(path.join(__dirname, '../../components/data/SpotlightSelection.js'), 'utf8')
    .replace('.pragma library', '');
const m = new Function(`${source}; return { NONE, move, clamp, target };`)();

let cases = 0;
function check(fn) { fn(); cases++; }

// No selection until the first arrow press; that press selects the first result.
check(() => assert.equal(m.move(-1, 'down', 5), 0));
check(() => assert.equal(m.move(-1, 'up', 5), 0));
check(() => assert.equal(m.move(undefined, 'down', 5), 0));

// After that the arrows move the selection and stop at the ends.
check(() => assert.equal(m.move(0, 'down', 5), 1));
check(() => assert.equal(m.move(3, 'down', 5), 4));
check(() => assert.equal(m.move(4, 'down', 5), 4));
check(() => assert.equal(m.move(4, 'up', 5), 3));
check(() => assert.equal(m.move(0, 'up', 5), 0));
check(() => assert.equal(m.move(7, 'down', 5), 4));          // stale index is pulled back into the list

// Nothing to select in an empty list.
check(() => assert.equal(m.move(-1, 'down', 0), -1));
check(() => assert.equal(m.move(2, 'down', 0), -1));
check(() => assert.equal(m.move(0, 'down', 'x'), -1));

// Results changed under the selection.
check(() => assert.equal(m.clamp(2, 5), 2));
check(() => assert.equal(m.clamp(5, 5), -1));
check(() => assert.equal(m.clamp(-1, 5), -1));
check(() => assert.equal(m.clamp(0, 0), -1));

// Enter: selected, else first, else nothing.
check(() => assert.equal(m.target(-1, 5), 0));
check(() => assert.equal(m.target(3, 5), 3));
check(() => assert.equal(m.target(9, 5), 0));
check(() => assert.equal(m.target(-1, 0), -1));
check(() => assert.equal(m.target(0, 0), -1));

console.log(`SpotlightSelection tests passed (${cases} cases).`);
