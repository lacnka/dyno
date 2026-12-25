#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const data = load('components/data/EmojiData.js');
const groups = JSON.parse(JSON.stringify(data.groups));
const emojis = JSON.parse(JSON.stringify(data.emojis));

assert.ok(groups.length > 0 && emojis.length > 1000, 'emoji table looks truncated');

const seen = new Set();
const used = new Set();
for (const item of emojis) {
    assert.ok(item.emoji && item.name && item.group && item.subgroup, `incomplete entry: ${JSON.stringify(item)}`);
    assert.ok(groups.includes(item.group), `unknown group "${item.group}" for ${item.name}`);
    assert.ok(!seen.has(item.emoji), `duplicate emoji ${item.emoji} (${item.name})`);
    seen.add(item.emoji);
    used.add(item.group);
}
for (const group of groups)
    assert.ok(used.has(group), `group "${group}" has no emoji`);

console.log(`EmojiData tests passed (${emojis.length} emoji, ${groups.length} groups).`);
