// Writes the game's data tables (src/data) as JSON for the Godot port (godot/data/).
// One source of truth: edit src/data, then run `node tools/export-godot-data.mjs`.
import { writeFileSync, mkdirSync } from 'node:fs';
import { CHARACTERS, ROSTER, MINIONS, MINION_OF } from '../src/data/characters.js';
import { STRIKE_MOVES, strikeSet } from '../src/data/strike-moves.js';
import { ARENAS, SLICE_ARENAS, READY_NEW_ARENAS } from '../src/data/arenas.js';
import { NEW_ARENAS, NEW_HOME } from '../src/data/arenas-new-four.js';

const out = new URL('../godot/data/', import.meta.url);
mkdirSync(out, { recursive: true });
const strike = {};
for (const id of Object.keys(CHARACTERS)) {
  try { strike[id] = strikeSet(CHARACTERS[id]); } catch { /* not every def has a set */ }
}
const w = (name, obj) => writeFileSync(new URL(name, out), JSON.stringify(obj, null, 1) + '\n');
w('characters.json', { characters: CHARACTERS, roster: ROSTER, minions: MINIONS, minion_of: MINION_OF });
w('strike_moves.json', { raw: STRIKE_MOVES, sets: strike });
w('arenas.json', { arenas: ARENAS, slice: SLICE_ARENAS, ready_new: READY_NEW_ARENAS, new_arenas: NEW_ARENAS, new_home: NEW_HOME });
console.log('wrote', Object.keys(CHARACTERS).length, 'characters,', Object.keys(strike).length, 'strike sets');
