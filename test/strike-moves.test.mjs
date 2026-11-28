// Named standard attacks (data/strike-moves.js): every toy has three, each named and drawable.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { CHARACTERS } from '../src/data/characters.js';
import { STRIKE_MOVES, strikeSet, strikeStep } from '../src/data/strike-moves.js';
import { ICON } from '../src/ui/icons.js';

const SIGS = new Set(['bite', 'slash', 'quake', 'spikes', 'nova', 'rain', 'spiral']);
const ANIMS = new Set(['lunge', 'shot', 'ground', 'parrot', 'howl', 'pumpkinToss', 'gravity', 'dancers', 'river']);

test('every character has three named standard attacks', () => {
  for (const def of Object.values(CHARACTERS)) {
    const set = strikeSet(def);
    assert.equal(set.length, 3, `${def.id} has ${set.length}`);
    assert.equal(set[0].id, def.moves.find((m) => m.slot === 'power').id, `${def.id}: first is its own power move`);
    const names = set.map((m) => m.name);
    assert.equal(new Set(names).size, 3, `${def.id}: names repeat`);
    for (const m of def.moves) if (m.slot !== 'power') assert.ok(!names.includes(m.name), `${def.id}: ${m.name} clashes with another slot`);
    for (const m of set) {
      assert.equal(m.slot, 'power');
      assert.ok(ICON[m.icon], `${def.id} ${m.name}: icon ${m.icon}`);
      assert.match(m.color, /^#[0-9A-Fa-f]{6}$/);
      assert.ok(ANIMS.has(m.anim || 'lunge'), `${def.id} ${m.name}: anim ${m.anim}`);
      if (m.sig) assert.ok(SIGS.has(m.sig), `${def.id} ${m.name}: sig ${m.sig}`);
    }
  }
});

test('no stray entries for characters that do not exist', () => {
  for (const id of Object.keys(STRIKE_MOVES)) assert.ok(CHARACTERS[id], id);
});

test('the Attack button climbs with the first-try streak', () => {
  // upcoming (before the answer): streak so far
  assert.deepEqual([0, 1, 2, 3, 7].map((n) => strikeStep(n)), [0, 1, 2, 2, 2]);
  // landed (after the hit): this hit already counted; 0 means a second try
  assert.deepEqual([0, 1, 2, 3, 9].map((n) => strikeStep(n, true)), [0, 0, 1, 2, 2]);
});
