// Nothing personal ships: favourite letters come from the name a grown-up types on the device.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { makeLetter, setFavoriteLetters } from '../src/logic/challenges.js';
import { Rng } from '../src/logic/rng.js';

const share = (seed, letters) => {
  const rng = new Rng(seed);
  let hits = 0;
  for (let i = 0; i < 4000; i++) if (letters.includes(makeLetter(1, rng).answer)) hits++;
  return hits / 4000;
};

test('favourite letters follow the player name set on the device', () => {
  setFavoriteLetters('Player 1');
  const base = share(7, ['Z', 'O', 'E']);
  setFavoriteLetters('Zoe');
  const boosted = share(7, ['Z', 'O', 'E']);
  setFavoriteLetters(null);
  assert.ok(boosted > base * 1.3, `name letters should come up more often (${base} -> ${boosted})`);
});

test('no default or empty name adds letters', () => {
  for (const n of ['', null, undefined, 'Player 2', 'player 3', '123']) {
    setFavoriteLetters(n);
    for (let i = 0; i < 50; i++) assert.match(makeLetter(1, new Rng(i)).answer, /^[A-Z]$/);
  }
});

test("shipped files don't carry a child's name", () => {
  const files = ['src/index.html', 'public/manifest.webmanifest', 'README.md'];
  const walk = (d) => fs.readdirSync(d, { withFileTypes: true }).flatMap((f) => (f.isDirectory() ? walk(`${d}/${f.name}`) : [`${d}/${f.name}`]));
  for (const f of [...files, ...walk('src').filter((f) => f.endsWith('.js'))]) {
    assert.doesNotMatch(fs.readFileSync(f, 'utf8'), /\bluca\b/i, f);
  }
});
