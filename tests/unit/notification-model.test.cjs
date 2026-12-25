#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/NotificationModel.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// Actions
check(() => assert.deepEqual(plain(m.normalizeActions({ default: 'Open', reply: 'Reply', mute: 'Mute' })),
    [{ key: 'reply', label: 'Reply' }, { key: 'mute', label: 'Mute' }]));
check(() => assert.deepEqual(plain(m.normalizeActions([{ key: 'a', label: 'A' }, ['b', 'B'], { key: 'c' }])),
    [{ key: 'a', label: 'A' }, { key: 'b', label: 'B' }, { key: 'c', label: 'c' }]));
check(() => assert.deepEqual(plain(m.normalizeActions(null)), []));
check(() => assert.deepEqual(plain(m.normalizeActions('x')), []));
check(() => assert.deepEqual(plain(m.normalizeActions({ default: 'Open' })), []));
check(() => assert.deepEqual(plain(m.normalizeActions({ empty: '' })), []));

// Normalising keeps the original fields
check(() => {
    const item = m.normalize({ id: 5, app_name: ' Slack ', summary: 'Hi', actions: { reply: 'Reply' } });
    assert.equal(item.app, 'Slack');
    assert.equal(item.summary, 'Hi');
    assert.equal(item.id, 5);
    assert.deepEqual(plain(item.actions), [{ key: 'reply', label: 'Reply' }]);
});
check(() => assert.equal(m.normalize({ id: 1 }).app, 'Application'));

// Arranging: newest first, grouped by app, most recent app on top
check(() => {
    const list = m.arrange([
        { id: 1, app_name: 'Mail' }, { id: 2, app_name: 'Slack' },
        { id: 3, app_name: 'mail' }, { id: 4, app_name: 'Slack' }, { id: 5, app_name: 'Slack' }]);
    assert.deepEqual(plain(list.map((i) => i.id)), [5, 4, 2, 3, 1]);
    assert.deepEqual(plain(list.map((i) => i.groupCount)), [3, 3, 3, 2, 2]);
});
check(() => assert.deepEqual(plain(m.arrange(undefined)), []));
check(() => assert.deepEqual(plain(m.arrange([null, { summary: 'no id' }])), []));
check(() => assert.deepEqual(plain(m.arrange([{ id: 10, app_name: 'A' }, { id: 9, app_name: 'B' }]).map((i) => i.id)), [10, 9]));

// Mute list
check(() => assert.deepEqual(plain(m.parseMuted('["Slack","  Mail "]')), ['Slack', 'Mail']));
check(() => assert.deepEqual(plain(m.parseMuted('not json')), []));
check(() => assert.deepEqual(plain(m.parseMuted('{"a":1}')), []));
check(() => assert.deepEqual(plain(m.parseMuted(undefined)), []));
check(() => assert.equal(m.isMuted('["Slack"]', 'slack'), true));
check(() => assert.equal(m.isMuted('["Slack"]', 'Mail'), false));
check(() => assert.equal(m.isMuted('["Slack"]', ''), false));
check(() => assert.equal(m.toggleMuted('[]', 'Slack'), '["Slack"]'));
check(() => assert.equal(m.toggleMuted('["Slack"]', 'SLACK'), '[]'));
check(() => assert.equal(m.toggleMuted('["Slack"]', 'Mail'), '["Slack","Mail"]'));
check(() => assert.equal(m.toggleMuted('garbage', 'Mail'), '["Mail"]'));
check(() => assert.equal(m.toggleMuted('["a"]', '  '), '["a"]'));

// Invoke command
check(() => assert.deepEqual(plain(m.invokeCommand(12, 'reply')), ['makoctl', 'invoke', '-n', '12', 'reply']));
check(() => assert.equal(m.invokeCommand(-1, 'x'), null));
check(() => assert.equal(m.invokeCommand('1.5', 'x'), null));
check(() => assert.equal(m.invokeCommand('abc', 'x'), null));
check(() => assert.equal(m.invokeCommand(3, 'a b'), null));
check(() => assert.equal(m.invokeCommand(3, '--help'), null));   // a key can never look like a flag
check(() => assert.equal(m.invokeCommand(3, ''), null));

// Banner suppression
check(() => assert.deepEqual(plain(m.suppressCommand(true)), ['makoctl', 'mode', '-a', 'dynoshell']));
check(() => assert.deepEqual(plain(m.suppressCommand(false)), ['makoctl', 'mode', '-r', 'dynoshell']));

// Application names that collide with Object.prototype must not break grouping
for (const name of ['constructor', 'toString', '__proto__', 'hasOwnProperty', 'valueOf']) {
    check(() => {
        const out = plain(m.arrange([{ id: 1, app_name: name }, { id: 2, app_name: name }, { id: 3, app_name: 'Mail' }]));
        assert.equal(out.length, 3, name);
        assert.deepEqual(out.filter(i => i.app === name).map(i => i.groupCount), [2, 2], name);
    });
}

// Banner candidates: mute and Do Not Disturb
const inbox = [{ id: 1, app: 'Mail', urgency: 1 }, { id: 2, app: 'Slack', urgency: 1 }, { id: 3, app: 'Alarm', urgency: 2 }, { id: 4, app: 'Sys', urgency: 'critical' }];
const ids = (list) => plain(list).map(i => i.id);
check(() => assert.deepEqual(ids(m.bannerCandidates(inbox, '[]', false)), [1, 2, 3, 4]));
check(() => assert.deepEqual(ids(m.bannerCandidates(inbox, '["slack"]', false)), [1, 3, 4]));
check(() => assert.deepEqual(ids(m.bannerCandidates(inbox, '[]', true)), [3, 4]));                 // DND: only critical
check(() => assert.deepEqual(ids(m.bannerCandidates(inbox, '["Alarm"]', true)), [4]));             // mute still wins
check(() => assert.deepEqual(ids(m.bannerCandidates(undefined, '[]', true)), []));
check(() => assert.equal(m.isCritical({ urgency: '2' }), true));
check(() => assert.equal(m.isCritical({ urgency: 'CRITICAL' }), true));
check(() => assert.equal(m.isCritical({ urgency: 0 }), false));
check(() => assert.equal(m.isCritical({}), false));

// Markup is removed, entities decoded
check(() => assert.equal(m.plainText('<img src="http://example.test/x.png">Hello'), 'Hello'));
check(() => assert.equal(m.plainText('<b>bold</b> and <i>it</i>'), 'bold and it'));
check(() => assert.equal(m.plainText('<a href="http://x.test">link</a>'), 'link'));
check(() => assert.equal(m.plainText('a<br>b<br/>c'), 'a\nb\nc'));
check(() => assert.equal(m.plainText('Tom &amp; Jerry &lt;3 &quot;q&quot; &#39;s&#39; &#x41;&nbsp;z'), 'Tom & Jerry <3 "q" \'s\' A z'));
check(() => assert.equal(m.plainText('&lt;b&gt;literal&lt;/b&gt;'), '<b>literal</b>'));          // escaped markup stays visible, not interpreted
check(() => assert.equal(m.plainText('5 < 6 and 7 > 3'), '5 < 6 and 7 > 3'));                   // not a tag
check(() => assert.equal(m.plainText('&#0; &#xD800; &unknown;'), '  &unknown;'));
check(() => assert.equal(m.plainText(undefined), ''));
check(() => {
    const [n] = plain(m.arrange([{ id: 1, app_name: '<b>Mail</b>', summary: '<img src=x>Hi &amp; bye', body: '<u>b</u>', actions: { open: '<i>Open</i>' } }]));
    assert.equal(n.app, 'Mail'); assert.equal(n.summary, 'Hi & bye'); assert.equal(n.body, 'b'); assert.equal(n.actions[0].label, 'Open');
});

// Group headers the list shows (the panel is sized to rows + headers)
check(() => assert.equal(m.sectionCount([], 8), 0));
check(() => assert.equal(m.sectionCount([{ app: 'A' }], 8), 1));
check(() => assert.equal(m.sectionCount([{ app: 'A' }, { app: 'A' }, { app: 'B' }], 8), 2));
check(() => assert.equal(m.sectionCount([{ app: 'A' }, { app: 'B' }, { app: 'C' }], 2), 2));        // only the visible rows count
check(() => assert.equal(m.sectionCount([{ app: 'A' }, { app: 'A' }, { app: 'B' }], 0), 0));
check(() => assert.equal(m.sectionCount(null, 3), 0));
check(() => assert.equal(m.sectionCount([{ app: 'A' }, null, { app: 'A' }], 3), 3));                  // an unreadable entry is its own run, never a crash
check(() => assert.equal(m.sectionCount([{ app: 'constructor' }, { app: 'toString' }], 2), 2));

// knownApps: the muted and the seen applications, once each
check(() => assert.deepEqual(plain(m.knownApps('[]', [])), []));
check(() => assert.deepEqual(plain(m.knownApps('["Slack"]', [])), [{ name: 'Slack', muted: true }]));
check(() => assert.deepEqual(plain(m.knownApps('[]', [{ app: 'Mail' }, { app: 'mail' }, { app: 'Chat' }])),
    [{ name: 'Chat', muted: false }, { name: 'Mail', muted: false }]));
check(() => assert.deepEqual(plain(m.knownApps('["slack"]', [{ app: 'Slack' }, { app: 'Mail' }])),
    [{ name: 'Mail', muted: false }, { name: 'slack', muted: true }]));          // the mute list keeps its spelling
check(() => assert.deepEqual(plain(m.knownApps('["Mail"]', [{ app_name: 'MAIL' }])), [{ name: 'Mail', muted: true }]));
check(() => assert.deepEqual(plain(m.knownApps('[]', [{ app: '' }, { app: '   ' }, {}, null, undefined])), []));
check(() => assert.deepEqual(plain(m.knownApps('broken', 'not a list')), []));
check(() => assert.deepEqual(plain(m.knownApps('[]', [{ app: 'zeta' }, { app: 'Alpha' }, { app: 'beta' }]).map((a) => a.name)), ['Alpha', 'beta', 'zeta']));
check(() => assert.deepEqual(plain(m.knownApps('[]', [{ app: 'constructor' }, { app: '__proto__' }]).map((a) => a.name)), ['__proto__', 'constructor']));

// R67: DynoShell's own notices play their own sound, not the notification sound as well.
const own = [{ id: 7, app: 'DynoShell', urgency: 2 }, { id: 8, app: 'Mail', urgency: 1 }, { id: 9, app: ' dynoshell ' }];
check(() => assert.deepEqual(ids(m.audibleCandidates(own, '[]')), [8]));
check(() => assert.deepEqual(ids(m.audibleCandidates(own, '["Mail"]')), []));
check(() => assert.deepEqual(ids(m.bannerCandidates(own, '[]', false)), [7, 8, 9]));   // still shown
check(() => assert.deepEqual(ids(m.audibleCandidates(undefined, '[]')), []));

// R75: the lines of a real dbus-monitor as a program takes and loses the name.
{
    const head = 'signal time=1798133438.774948 sender=org.freedesktop.DBus -> destination=(null destination) serial=3 path=/org/freedesktop/DBus; interface=org.freedesktop.DBus; member=';
    const owners = (lines) => { let state = 0; const out = []; for (const l of lines) { const r = m.ownerLine(state, l); state = r.state; if (r.owner !== null) out.push(r.owner); } return out; };
    assert.deepEqual(owners([head + 'NameAcquired', '   string ":1.0"', head + 'NameLost', '   string ":1.0"',
        head + 'NameOwnerChanged', '   string "org.freedesktop.Notifications"', '   string ""', '   string ":1.1"',
        head + 'NameOwnerChanged', '   string "org.freedesktop.Notifications"', '   string ":1.1"', '   string ""',
        head + 'PropertiesChanged', '   string "fr.emersion.Mako"', '   array [', '   ]']), [':1.1', '']);
    assert.deepEqual(m.changedItems([{ id: 1, summary: 'a' }, { id: 2, summary: 'b' }, { id: 3, summary: 'c' }],
        [{ id: 1, summary: 'a' }, { id: 2, summary: 'B' }]).map((i) => i.id), [2, 3]);
}

console.log(`NotificationModel tests passed (${cases} cases).`);
