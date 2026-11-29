// Fixture for the Godot question screen test (godot/tests/test_challenge_view.gd):
// real questions from src/logic/challenges.js, a few of every kind at the levels where
// each appears (plus the spell modes, letter modes and the upper word-card kinds), so
// the Godot view renders exactly what the game asks.
// Run: node tools/godot-fixtures-challenges.mjs  ->  godot/tests/fixtures/challenges.json
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { setWords } from '../src/logic/words.js';
import { makeMath, makeReading, MATH_KINDS, READ_KINDS, validate } from '../src/logic/challenges.js';
import { Rng } from '../src/logic/rng.js';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
setWords(JSON.parse(fs.readFileSync(path.join(root, 'public/words.json'), 'utf8')));

const PER_KIND = 3;
const out = [];
const seen = new Map(); // variant key -> count
const variant = (ch) => [ch.kind, ch.mode || '', ch.form || '', ch.op || '', ch.pos || '', ch.dir || ''].join(':');
for (const [table, make, domain] of [[MATH_KINDS, makeMath, 'math'], [READ_KINDS, makeReading, 'reading']]) {
  for (let lv = 1; lv <= 8; lv++) {
    for (const kind of new Set(table[lv])) {
      const rng = new Rng(lv * 7919 + kind.length * 31);
      for (let i = 0; i < 40; i++) {
        const ch = make(lv, rng, kind);
        if (!validate(ch)) throw new Error(`invalid ${kind}`);
        const k = variant(ch);
        const n = seen.get(k) || 0;
        if (n >= PER_KIND) continue;
        seen.set(k, n + 1);
        out.push({ domain, ...ch });
      }
    }
  }
}
const file = path.join(root, 'godot/tests/fixtures/challenges.json');
fs.mkdirSync(path.dirname(file), { recursive: true });
fs.writeFileSync(file, JSON.stringify(out, null, 0) + '\n');
console.log(`wrote ${out.length} questions (${new Set(out.map((c) => c.kind)).size} kinds, ${seen.size} variants) to godot/tests/fixtures/challenges.json`);
