#!/usr/bin/env node
'use strict';

// Lock screen rules: phases, texts and parsers (components/data/LockScreen.js).

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/LockScreen.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// ---- phases ---------------------------------------------------------------
const T = m.transition;
check(() => assert.deepEqual(plain(m.PHASES), ['unlocked', 'locking', 'locked', 'checking', 'unlocking']));

// The normal path.
check(() => {
    let p = 'unlocked';
    for (const [event, want] of [['lock', 'locking'], ['shown', 'locked'], ['submit', 'checking'],
                                 ['failure', 'locked'], ['submit', 'checking'], ['success', 'unlocking'],
                                 ['released', 'unlocked']]) {
        p = T(p, event);
        assert.equal(p, want, `after ${event}`);
    }
});

// Typing before the lock animation ends, and a fingerprint while waiting.
check(() => assert.equal(T('locking', 'submit'), 'checking'));
check(() => assert.equal(T('locking', 'success'), 'unlocking'));
check(() => assert.equal(T('locked', 'success'), 'unlocking'));
// The lock animation ending while a check runs changes nothing.
check(() => assert.equal(T('checking', 'shown'), 'checking'));

// Only the password unlocks: no event other than success leaves the locked phases
// towards "unlocked", except the compositor ending the lock.
check(() => {
    const events = ['lock', 'shown', 'submit', 'failure', 'released', 'bogus', '', undefined];
    for (const phase of ['locking', 'locked', 'checking'])
        for (const e of events)
            assert.notEqual(T(phase, e), 'unlocked', `${phase} + ${e} must not unlock`);
    for (const e of events)
        assert.notEqual(T('locked', e), 'unlocking', `locked + ${e} must not start the unlock`);
});
// The unlock animation cannot be stopped by a late failure or a second lock.
check(() => assert.equal(T('unlocking', 'failure'), 'unlocking'));
check(() => assert.equal(T('unlocking', 'lock'), 'unlocking'));
check(() => assert.equal(T('unlocking', 'submit'), 'unlocking'));
// A second lock while locked does nothing.
check(() => assert.equal(T('locked', 'lock'), 'locked'));
// Success while unlocked (a late PAM answer) does nothing.
check(() => assert.equal(T('unlocked', 'success'), 'unlocked'));
check(() => assert.equal(T('unlocked', 'submit'), 'unlocked'));
// The compositor ending the lock always ends it.
for (const phase of ['unlocked', 'locking', 'locked', 'checking', 'unlocking'])
    check(() => assert.equal(T(phase, 'lost'), 'unlocked'));
// Unknown phases fall back to unlocked.
check(() => assert.equal(T('weird', 'lock'), 'unlocked'));

check(() => assert.deepEqual(plain(m.PHASES.map(p => m.isLockedPhase(p))), [false, true, true, true, true]));
check(() => assert.deepEqual(plain(m.PHASES.map(p => m.acceptsInput(p))), [false, true, true, false, false]));

// ---- user ------------------------------------------------------------------
check(() => assert.equal(m.displayName('alex:x:1000:1000:Alex Morgan,,,:/home/alex:/bin/bash\n', 'alex'), 'Alex Morgan'));
check(() => assert.equal(m.displayName('alex:x:1000:1000::/home/alex:/usr/bin/fish', 'alex'), 'alex'));
check(() => assert.equal(m.displayName('alex:x:1000:1000:  ,room 1:/home/alex:/bin/sh', 'alex'), 'alex'));
check(() => assert.equal(m.displayName('', 'alex'), 'alex'));
check(() => assert.equal(m.displayName('garbage', 'alex'), 'alex'));
check(() => assert.equal(m.displayName('other:x:1:1:Someone Else:/h:/s', 'alex'), 'alex', 'a line for another user is ignored'));
check(() => assert.equal(m.displayName(undefined, undefined), ''));

check(() => assert.equal(m.initials('Alex Morgan'), 'AM'));
check(() => assert.equal(m.initials('alex'), 'A'));
check(() => assert.equal(m.initials('  maria  del  carmen  '), 'MC'));
check(() => assert.equal(m.initials(''), '?'));
check(() => assert.equal(m.initials(null), '?'));

// ---- texts -----------------------------------------------------------------
check(() => assert.equal(m.dateText(new Date(2026, 11, 19, 9, 41)), 'Saturday 19 December'));
check(() => assert.equal(m.dateText(new Date(2027, 0, 4)), 'Monday 4 January'));
check(() => assert.equal(m.dateText(new Date('nope')), ''));
check(() => assert.equal(m.dateText('2026-12-19'), ''));

check(() => assert.equal(m.resultText('success', 'x'), ''));
check(() => assert.equal(m.resultText('failed', ''), 'Incorrect password. Try again.'));
check(() => assert.equal(m.resultText('failed', 'The account is locked due to 3 failed logins.'),
                         'The account is locked due to 3 failed logins.'));
check(() => assert.match(m.resultText('maxtries', ''), /Too many attempts/));
check(() => assert.match(m.resultText('timeout', 'ignored'), /did not answer/));
check(() => assert.match(m.resultText('start-failed', ''), /could not start/));
check(() => assert.match(m.resultText('error', ''), /could not be checked/));
check(() => assert.equal(m.resultText('error', 'pam broke'), 'pam broke'));

check(() => assert.equal(m.placeholder(''), 'Enter Password'));
check(() => assert.equal(m.placeholder('Password: '), 'Enter Password'));
check(() => assert.equal(m.placeholder('password:'), 'Enter Password'));
check(() => assert.equal(m.placeholder('Verification code:'), 'Verification code'));

// ---- power buttons -----------------------------------------------------------
check(() => assert.deepEqual(plain(m.POWER_ACTIONS.map(a => a.id)), ['suspend', 'reboot', 'shutdown']));
check(() => assert.deepEqual(plain(m.POWER_ACTIONS.map(a => a.label)), ['Sleep', 'Restart', 'Shut Down']));
check(() => assert.equal(m.powerAction('reboot').confirm, 'Restart'));
check(() => assert.equal(m.powerAction('lock'), null, 'lock/logout are not lock screen buttons'));
check(() => assert.equal(m.powerAction(''), null));

// ---- crash recovery ------------------------------------------------------------
check(() => assert.equal(m.RESTORE_LUA, 'hl.config({ misc = { allow_session_lock_restore = true } })'));
check(() => assert.equal(m.stateFilePath('/run/user/1000'), '/run/user/1000/dynoshell-lock-state'));
check(() => assert.equal(m.stateFilePath('/run/user/1000///'), '/run/user/1000/dynoshell-lock-state'));
check(() => assert.equal(m.stateFilePath(''), '', 'no runtime dir: no state file (never /tmp)'));
check(() => assert.equal(m.stateFilePath(undefined), ''));
check(() => assert.equal(m.stateFilePath('relative/dir'), ''));
check(() => assert.equal(m.stateSaysLocked('locked\n'), true));
check(() => assert.equal(m.stateSaysLocked(''), false));
check(() => assert.equal(m.stateSaysLocked('unlocked'), false));
check(() => assert.equal(m.stateSaysLocked(null), false));

console.log(`ok   lock-screen: ${cases} cases`);
