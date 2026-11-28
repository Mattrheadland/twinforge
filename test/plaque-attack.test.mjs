// Plaque Attack: William Bassford guards by swinging his wall plaque round like a
// shield, in place of the real toy's head-turn-to-sing (docs/decisions/005).
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { CHARACTERS } from '../src/data/characters.js';
import { SFX } from '../src/audio/audio.js';

test('William Bassford guards with his plaque, and it has its own sound', () => {
  const bass = CHARACTERS.bass;
  assert.equal(bass.shieldStyle, 'plaque');
  const guard = bass.moves.find((m) => m.slot === 'guard');
  assert.equal(guard.name, 'Wall Mount'); // the label stays (PR 20)
  assert.equal(guard.guard, 'block'); // and so does what it does in a fight
  assert.equal(typeof SFX[guard.sfx], 'function', `sound "${guard.sfx}" exists`);
});

test('no head-turn toward the player when he sings (the real toy\'s signature)', () => {
  const src = fs.readFileSync(new URL('../src/render3d/family-rigs.js', import.meta.url), 'utf8');
  const bass = src.slice(src.indexOf('export function buildBass'));
  assert.doesNotMatch(bass, /head\.rotation\.y\s*=/);
});

test('the plaque swaps in for the energy shield only on a toy that asks for it', () => {
  const src = fs.readFileSync(new URL('../src/render3d/stage3d.js', import.meta.url), 'utf8');
  assert.match(src, /def\.shieldStyle === 'plaque'/);
  const others = Object.values(CHARACTERS).filter((c) => c.shieldStyle === 'plaque').map((c) => c.id);
  assert.deepEqual(others, ['bass']);
});
