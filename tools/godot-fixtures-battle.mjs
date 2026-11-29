// Writes godot/tests/fixtures/battle.json: deterministic inputs and the JS rules' outputs,
// so godot/tests/test_battle.gd can prove the GDScript port (godot/core/*.gd) matches 1:1.
//   node tools/godot-fixtures-battle.mjs
// Characters are read from godot/data/characters.json (the same data the Godot side loads),
// plus a few synthetic characters (extraChars) that reach the rules' default branches.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import * as battle from '../src/logic/battle.js';
import * as outcome from '../src/logic/outcome.js';
import * as skillInput from '../src/logic/skill-input.js';
import * as progression from '../src/logic/progression.js';
import * as firstSession from '../src/logic/first-session.js';
import * as gear from '../src/logic/gear.js';
import * as modes from '../src/game/modes.js';
import { strikeSet, strikeStep } from '../src/data/strike-moves.js';
import { arenaFor } from '../src/data/arenas.js';
import { Rng } from '../src/logic/rng.js';
import { playBattle, winRate } from '../test/_sim.mjs';

const root = new URL('../', import.meta.url);
const data = JSON.parse(readFileSync(new URL('godot/data/characters.json', root), 'utf8'));
const ROSTER = data.roster;
const MINIONS = Object.keys(data.minions);

// Synthetic toys for the default branches (no attackBonus / foePower / foePattern, a missing
// slot, a move without an id, an empty pattern, 'attack' and a bare 'slam' in a pattern).
const extraChars = {
  _bare: {
    id: '_bare', name: 'Bare', maxHp: 77,
    moves: [{ slot: 'quick', name: 'Poke' }, { slot: 'power', id: 'barePow', name: 'Bonk' }],
  },
  _nopattern: {
    id: '_nopattern', name: 'No Pattern', maxHp: 61, attackBonus: 1, foePattern: [],
    moves: [{ slot: 'quick', id: 'np1' }, { slot: 'power', id: 'np2' }, { slot: 'guard', id: 'np3', guard: 'reflect' }, { slot: 'special', id: 'np4', power: 1.3, effect: 'shield', energyCost: 2 }],
  },
  _odd: {
    id: '_odd', name: 'Odd', maxHp: 90, attackBonus: 4, foePower: 1.3, startEnergy: 1,
    foePattern: ['attack', 'slam', 'charge', 'slam', 'slam', 'power'],
    moves: [{ slot: 'quick', id: 'o1' }, { slot: 'power', id: 'o2' }, { slot: 'guard', id: 'o3', guard: 'dodge' }, { slot: 'special', id: 'o4', effect: 'heal', hits: 2 }],
  },
};
const CH = { ...data.characters, ...extraChars };
const ALL = Object.keys(CH);
const REAL = Object.keys(data.characters);

const rt = (x) => (x === undefined ? null : JSON.parse(JSON.stringify(x)));
const SUB = (v, chars) => {
  if (v === '$chars') return chars;
  if (Array.isArray(v)) return v.map((x) => SUB(x, chars));
  if (v && typeof v === 'object') {
    if ('$rnd' in v) { const r = new Rng(v.$rnd); return () => r.next(); }
    return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, SUB(x, chars)]));
  }
  return v;
};
const MODS = { battle, outcome, skillInput, progression, firstSession, gear, modes: { ...modes, arenaFor }, strike: { strikeSet, strikeStep } };
const BOOL = new Set(['battle.isValidBattle']);

// ---- plain function calls ---------------------------------------------------------------------
const calls = [];
function call(fn, ...args) {
  const [m, f] = fn.split('.');
  let out;
  try {
    out = MODS[m][f](...SUB(args, CH));
    if (BOOL.has(fn)) out = !!out;
    out = rt(out);
  } catch (e) {
    out = { error: e.message };
  }
  calls.push({ fn, args, out });
}

// battle helpers
for (const slot of ['power', 'special', 'attack']) for (const q of battle.QUALITIES) if (slot !== 'attack') call('battle.hitFor', slot, q);
for (const a of ['quick', 'power', 'guard', 'special', 'attack', 'defend', 'jab']) { call('battle.slotOf', a); call('battle.learningFor', a); }
for (const id of ALL) for (const slot of ['quick', 'power', 'guard', 'special', 'attack', 'defend']) call('battle.moveFor', CH[id], slot);
for (const pw of ['early', 'growing', 'older', 'bogus']) for (const boss of [false, true]) {
  call('battle.stakesFor', { pathway: pw, boss });
  call('battle.pipsFor', { pathway: pw, boss });
  call('battle.strikeSlots', { pathway: pw });
}
call('battle.stakesFor', null); call('battle.pipsFor', null); call('battle.strikeSlots', null);
for (const n of [0, 1, 2, 3, 7]) call('battle.comboOf', { hero: { combo: n } });
call('battle.comboOf', { hero: {} }); call('battle.comboOf', null);
call('battle.createBattle', { heroId: 'nobody', foeId: 'rex', chars: '$chars' });
call('battle.createBattle', { heroId: 'rex', foeId: 'nobody', chars: '$chars' });
for (const st of [{ result: 'win', hero: { hp: 70, maxHp: 100 } }, { result: 'win', hero: { hp: 61, maxHp: 100 } }, { result: 'win', hero: { hp: 60, maxHp: 100 } },
  { result: 'win', hero: { hp: 31, maxHp: 100 } }, { result: 'win', hero: { hp: 30, maxHp: 100 } }, { result: 'win', hero: { hp: 1, maxHp: 100 } }, { result: 'lose', hero: { hp: 0, maxHp: 100 } }, { result: null, hero: { hp: 9, maxHp: 10 } }]) call('battle.starsFor', st);
{
  const ok = battle.createBattle({ heroId: 'rex', foeId: 'tree', chars: CH });
  call('battle.isValidBattle', ok, '$chars');
  call('battle.isValidBattle', { ...ok, v: 1 }, '$chars');
  call('battle.isValidBattle', { ...ok, heroId: 'x' }, '$chars');
  call('battle.isValidBattle', { ...ok, turn: 'nobody' }, '$chars');
  call('battle.isValidBattle', { ...ok, hero: { ...ok.hero, energy: 4 } }, '$chars');
  call('battle.isValidBattle', { ...ok, hero: { ...ok.hero, hp: -1 } }, '$chars');
  call('battle.isValidBattle', { ...ok, foe: { ...ok.foe, hp: 'x' } }, '$chars');
  call('battle.isValidBattle', null, '$chars');
  call('battle.meterOf', ok);
  call('battle.meterOf', { ...ok, foe: { hp: 3 } });
  call('battle.canAct', null, 'quick');
  call('battle.canAct', { ...ok, result: 'win' }, 'quick');
  for (const a of ['quick', 'power', 'guard', 'special', 'attack', 'defend', 'jab']) call('battle.canAct', ok, a);
  call('battle.canAct', { ...ok, hero: { ...ok.hero, lastSlot: 'guard' } }, 'defend');
  call('battle.canAct', { ...ok, hero: { ...ok.hero, energy: 2, specialCost: 2 } }, 'special');
  call('battle.canAct', { ...ok, hero: { ...ok.hero, energy: 3, specialCost: 0 } }, 'special');
  call('battle.heroAct', ok, 'power', 'great', '$chars');
  call('battle.foeAct', ok, '$chars');
  call('battle.foeAct', null, '$chars');
}

// outcome
{
  const w = { ...battle.createBattle({ heroId: 'witch', foeId: 'roo', chars: CH, arenaId: 'castle', boss: true, pathway: 'growing' }), result: 'win' };
  const l = { ...w, result: 'lose', foeScale: 1.22, from: 'space', at: 7, runMode: 'tournament' };
  const hp = (s, hp) => ({ ...s, hero: { ...s.hero, hp } });
  for (const st of [w, hp(w, 50), hp(w, 20), l, { ...l, foeId: 'tree' }]) {
    for (const save of [{ progress: {}, player: {} }, { progress: { battles: 4, wins: 2, stars: 5, lossStreak: { foeId: 'roo', n: 1 } }, player: { xp: 40, level: 1, name: 'K' } },
      { progress: { battles: 9, lossStreak: { foeId: 'tree', n: 3 } }, player: { xp: 101960, level: 99 } }]) call('outcome.settleBattle', save, st);
    call('outcome.retryStop', st);
  }
  call('outcome.retryStop', { foeId: 'rex' });
  for (const pr of [null, {}, { lossStreak: { foeId: 'roo', n: 1 } }, { lossStreak: { foeId: 'roo', n: 2 } }, { lossStreak: { foeId: 'roo', n: 5 } }, { lossStreak: { foeId: 'tree', n: 5 } }]) {
    call('outcome.retryHand', pr, 'roo');
    call('outcome.retryBattle', l, '$chars', pr);
  }
  call('outcome.retryBattle', { heroId: 'rex', foeId: 'tree' }, '$chars');
}

// skill input
for (const pw of ['early', 'growing', 'older', null, '']) for (const o of [undefined, {}, { timing: true }, { timing: false }, { timing: null }]) o === undefined ? call('skillInput.offInputFor', pw) : call('skillInput.offInputFor', pw, o);
for (let ms = -40; ms <= 5400; ms += 23) call('skillInput.judgeRing', ms);
for (const ms of [null, 'abc', 0, 1460, 1461, 1740, 1741, 1280, 1279, 800, 2400, 5120, 5121, 4800.5, 1599.999]) call('skillInput.judgeRing', ms);
for (const ms of [0, 333, 500, 999, 1000, 1001, 2100]) call('skillInput.judgeRing', ms, { beat: 1000, perfect: 50, close: 200, loops: 2 });
call('skillInput.ringTimeout'); call('skillInput.ringTimeout', { beat: 1000, perfect: 50, close: 200, loops: 2 });
for (const q of [...battle.QUALITIES, 'x']) call('skillInput.xpQualityFor', q);

// progression
for (let n = -1; n <= 102; n++) call('progression.xpForLevel', n);
call('progression.xpForLevel', 3.7); call('progression.xpForLevel', '5');
for (const x of [0, 1, 49, 50, 51, 119, 120, 209, 210, 1169, 1170, 4370, 25970, 101969, 101970, 999999, -5, 12.9, '320', 'junk', null, true]) {
  call('progression.levelForXp', x); call('progression.xpProgress', x);
}
for (let x = 0; x < 110000; x += 997) call('progression.levelForXp', x);
for (const q of [...battle.QUALITIES, 'win', 'space', 'x', null]) call('progression.xpForAnswer', q);
for (const s of [undefined, 0, 1, 2, 3, 4, -1, 2.7, null]) s === undefined ? call('progression.xpForWin') : call('progression.xpForWin', s);
for (const [p, a] of [[{ xp: 0, level: 1 }, 50], [{ xp: 40, level: 1, name: 'A' }, 10], [{}, 120], [null, 30], ['junk', 5], [{ xp: 'x', level: 'y' }, 7], [{ xp: 100, level: 7 }, 5],
  [{ xp: 101900, level: 99 }, 9999], [{ xp: 10, level: 1 }, -5], [{ xp: 10, level: 1 }, 'abc'], [{ xp: 10.9, level: 2.5 }, 3.9], [{ xp: 10, level: 150 }, 1]]) call('progression.awardXp', p, a);

// first session
for (const [d, n] of [[null, 1], [{}, 1], [{ battle: {} }, 1], [{ progress: { battles: 0, wins: 0 } }, 1], [{ progress: { battles: 1 } }, 1], [{ progress: { wins: 2 } }, 1], [{ progress: {} }, 2], [{ progress: {} }, undefined]])
  n === undefined ? call('firstSession.isFirstSession', d) : call('firstSession.isFirstSession', d, n);

// gear
for (let n = 0; n <= 101; n += 1) call('gear.toyXpForLevel', n);
for (const x of [0, 35, 36, 215, 216, 503, 504, 1595, 1596, 7956, 26496, 61775, 61776, 99999, -3, 'x', null, 77.7]) { call('gear.toyLevelForXp', x); call('gear.toyProgress', x); }
for (const lv of [0, 1, 14, 15, 34, 35, 64, 65, 100]) { call('gear.evolutionFor', lv); call('gear.formsUnlocked', lv); }
const RECS = [null, {}, { level: 1 }, { level: 5 }, { level: 8 }, { level: 10 }, { level: 15 }, { level: 20 }, { level: 25 }, { level: 30 }, { level: 35 }, { level: 64 }, { level: 65 }, { level: 100 }, { xp: 1596 }, { xp: 26496, level: 2 }, { level: 'x', xp: 'y' }, { level: 300 }];
for (const r of RECS) { call('gear.unlocks', r); call('gear.hasChoices', r); call('gear.levelOf', r); call('gear.nextUnlock', r); }
call('gear.defaultKit');
const KITS = [
  null, {}, { armor: 'tough' }, { armor: 'legend', moves: { quick: 'zippy', power: 'healing', guard: 'counter', special: 'superSpecial' }, form: 3 },
  { armor: 'swift', moves: { quick: 'zippy', power: 'heavy', guard: 'signature', special: 'quickSpecial' }, form: 1 },
  { armor: 'mighty', moves: { power: 'heavy', special: 'superSpecial' }, form: 2 }, { armor: 'nope', moves: { quick: 'bogus' }, form: 1.5 }, { armor: 'mighty', moves: 'x', form: 9 },
  { armor: 'tough', moves: { guard: 'counter', special: 'quickSpecial' }, form: 0 },
];
for (const k of KITS) for (const r of [{ level: 1 }, { level: 12 }, { level: 30 }, { level: 40 }, { level: 70 }]) call('gear.normalizeKit', k, r);
const kitCases = [];
for (const id of [...REAL, '_bare', '_odd']) for (const [i, k] of KITS.entries()) {
  if ((REAL.indexOf(id) + i) % 3 !== 0 && id !== 'rex') continue;
  const r = [{ level: 1 }, { level: 40 }, { level: 70 }][(i + id.length) % 3];
  call('gear.kitDef', CH[id], gear.normalizeKit(k, r), r);
  kitCases.push({ id, kit: k, rec: r });
}
call('gear.kitDef', CH.rex, { armor: 'legend', moves: { quick: 'zippy', power: 'healing', guard: 'counter', special: 'superSpecial' }, form: 1 }, { level: 1 });
call('gear.kitDef', CH.roo, undefined, { level: 70 });
call('gear.kitChars', '$chars', 'nobody', {}, {});
for (const [toys, id, amt] of [[{}, 'rex', 50], [null, 'rex', 216], [{ rex: { xp: 200, level: 4 } }, 'rex', 16], [{ rex: { xp: 1500, level: 14 } }, 'rex', 7000], [{ tree: { xp: 5 }, rex: 'bad' }, 'rex', 99999],
  [{ rex: { xp: 10, level: 1, nick: 'R' } }, 'rex', -4], [{ rex: { xp: 10 } }, 'rex', 'zz'], [{ rex: { level: 66, xp: 0 } }, 'rex', 70000], [{}, 'tree', 504.9]]) call('gear.awardToyXp', toys, id, amt);

// modes
for (const id of [...ALL, 'nobody']) call('modes.arenaFor', id);
const runs = [];
for (const [i, heroId] of ROSTER.entries()) {
  for (const mode of ['tournament', 'arcade', 'campaign']) {
    const args = [mode, heroId, { chars: '$chars', roster: ROSTER, rnd: { $rnd: 1000 + i * 7 + mode.length } }];
    call('modes.newRun', ...args);
    runs.push(modes.newRun(...SUB(args, CH)));
  }
  call('modes.newRun', 'arcade', heroId, { chars: '$chars', roster: ROSTER, rnd: { $rnd: i }, foeId: ROSTER[(i + 3) % ROSTER.length], arenaId: 'castle' });
  call('modes.newRun', 'arcade', heroId, { chars: '$chars', roster: ROSTER, rnd: { $rnd: i }, foeId: heroId, arenaId: 'moon' });
}
call('modes.newRun', 'tournament', 'rex', { chars: '$chars', roster: [...ROSTER, ...MINIONS], rnd: { $rnd: 77 } });
call('modes.newRun', 'tournament', 'rex', { chars: '$chars', roster: ['rex', 'roo', 'bass', 'witch'], rnd: { $rnd: 78 } });
for (const run of runs.slice(0, 9)) {
  call('modes.current', run);
  let r = run;
  for (let k = 0; k < run.path.length; k++) { r = modes.winStop(r, (k % 3) + 1); }
  call('modes.winStop', run, 2);
  call('modes.current', r);
  call('modes.isValidRun', run, '$chars');
  call('modes.isValidRun', r, '$chars');
  call('modes.recordRun', { trophies: 2, campaignCleared: { roo: true } }, r);
  call('modes.recordRun', null, run);
  call('modes.recordRun', undefined, { ...r, mode: 'campaign' });
}
call('modes.isValidRun', null, '$chars');
call('modes.isValidRun', { ...runs[0], path: [{ foeId: 'rex', arenaId: 'moon' }] }, '$chars');
call('modes.isValidRun', { ...runs[0], step: 9 }, '$chars');
call('modes.defaultRecords');

// strike
for (const id of ALL) call('strike.strikeSet', CH[id]);
call('strike.strikeSet', null);
for (const s of [0, 1, 2, 3, 4, 9, -1, null]) { call('strike.strikeStep', s); call('strike.strikeStep', s, true); }

// rng
const rng = [];
for (const seed of [0, 1, 7, 42, 9, 123456789, 4294967295, 4294967296, -1, -123, 2.9, 1700000000000]) {
  const r = new Rng(seed);
  const next = Array.from({ length: 40 }, () => r.next());
  const ints = Array.from({ length: 20 }, () => r.int(-3, 9));
  const picks = Array.from({ length: 10 }, () => r.pick(ROSTER));
  const shuffled = r.shuffle(ROSTER);
  rng.push({ seed, state0: new Rng(seed).state, next, ints, picks, shuffled, stateEnd: r.state });
}

// ---- battles, step by step --------------------------------------------------------------------
const battles = [];
const probe = (s, chars) => ({
  intent: rt(battle.foeIntent(s, chars)),
  can: Object.fromEntries(['quick', 'power', 'guard', 'special', 'attack', 'defend'].map((a) => [a, battle.canAct(s, a)])),
  meter: battle.meterOf(s),
  combo: battle.comboOf(s),
  stars: battle.starsFor(s),
  valid: !!battle.isValidBattle(s, chars),
});

function scenario(name, { create = null, start = null, kit = null, seed = 1, maxSteps = 70, script = null }) {
  let chars = CH;
  if (kit) chars = gear.kitChars(CH, (create || start).heroId, kit.kit, kit.rec);
  let s = start ? rt(start) : battle.createBattle({ ...create, chars });
  const initial = rt(s);
  const r = new Rng(seed);
  const steps = [];
  const doStep = (st) => {
    let out;
    try {
      out = st.op === 'hero' ? battle.heroAct(s, st.action, st.quality, chars) : battle.foeAct(s, chars);
      s = out.state;
      out = rt(out);
    } catch (e) {
      out = { error: e.message };
    }
    steps.push({ ...st, out, probe: rt(probe(s, chars)) });
  };
  if (script) {
    for (const st of script) doStep(st);
  } else {
    let n = 0;
    while (n++ < maxSteps) {
      const x = r.next();
      if (s.result) { doStep(x < 0.5 ? { op: 'foe' } : { op: 'hero', action: 'quick', quality: 'none' }); break; }
      if (s.turn === 'foe') {
        doStep(x < 0.05 ? { op: 'hero', action: 'quick', quality: 'none' } : { op: 'foe' });
        continue;
      }
      if (x < 0.03) { doStep({ op: 'foe' }); continue; }
      if (x < 0.06) { doStep({ op: 'hero', action: 'special', quality: 'indep' }); continue; }
      if (x < 0.08) { doStep({ op: 'hero', action: 'power', quality: 'great' }); continue; }
      const legal = ['quick', 'power', 'guard', 'special', 'attack', 'defend'].filter((a) => battle.canAct(s, a));
      const action = legal.includes('special') && r.next() < 0.7 ? 'special' : r.pick(legal);
      const asks = action === 'power' || action === 'special' || action === 'attack';
      const y = r.next();
      const quality = !asks ? (y < 0.8 ? 'none' : y < 0.9 ? null : r.pick(battle.QUALITIES)) : y < 0.05 ? null : r.pick(battle.QUALITIES);
      doStep({ op: 'hero', action, quality });
    }
  }
  battles.push({ name, create, start: start ? initial : null, kit, initial, steps });
}

// every toy: two foes each, cycling pathway / strike / quality habits
const PW = ['early', 'growing', 'older'];
let seed = 100;
for (const [i, heroId] of ALL.entries()) {
  const foes = [ALL[(i + 1) % ALL.length], ALL[(i + 5) % ALL.length], ALL[(i + 11) % ALL.length]].filter((f) => f !== heroId);
  for (const [j, foeId] of foes.entries()) {
    const k = i * 3 + j;
    scenario(`${heroId}-v-${foeId}-${k}`, { create: { heroId, foeId, pathway: PW[k % 3], strike: k % 2 === 1 }, seed: seed++ });
  }
}
// options: giants, guided, retry hands, odd arenas, bad pathway, strike giants
const opt = [
  ['boss-early', { heroId: 'rex', foeId: 'nightwing', boss: true, pathway: 'early' }],
  ['boss-growing', { heroId: 'witch', foeId: 'tree', boss: true, pathway: 'growing' }],
  ['boss-older', { heroId: 'payne', foeId: 'rockfish', boss: true, pathway: 'older' }],
  ['boss-older-strike', { heroId: 'arthur', foeId: 'wolfgang', boss: true, pathway: 'older', strike: true }],
  ['boss-growing-strike', { heroId: 'bass', foeId: 'crookhook', boss: true, pathway: 'growing', strike: true }],
  ['guided', { heroId: 'rex', foeId: 'tree', guided: true }],
  ['guided-growing', { heroId: 'roo', foeId: 'payne', guided: true, pathway: 'growing' }],
  ['guided-strike-boss', { heroId: 'nightwing', foeId: 'wolfgang', guided: true, strike: true, boss: true, pathway: 'older' }],
  ['retry-1', { heroId: 'tree', foeId: 'rex', startEnergy: 1, arenaId: 'castle' }],
  ['retry-5', { heroId: 'jackknife', foeId: 'roo', startEnergy: 5, pathway: 'older' }],
  ['retry-neg', { heroId: 'wolfgang', foeId: 'bass', startEnergy: -2 }],
  ['bogus-pathway', { heroId: 'crookhook', foeId: 'witch', pathway: 'bogus', arenaId: null }],
  ['odd-hero', { heroId: '_odd', foeId: 'rex', startEnergy: 1, pathway: 'growing', strike: true }],
  ['bare-hero', { heroId: '_bare', foeId: '_odd', pathway: 'older' }],
  ['nopattern-foe', { heroId: 'roo', foeId: '_nopattern', pathway: 'growing' }],
  ['odd-foe-strike', { heroId: 'payne', foeId: '_odd', pathway: 'older', strike: true }],
];
for (const [name, create] of opt) for (const s of [1, 2]) scenario(`${name}-${s}`, { create, seed: seed++ });
// loadouts
for (const [i, kc] of kitCases.entries()) {
  if (i % 2) continue;
  const foeId = REAL[(i * 5) % REAL.length] === kc.id ? 'tree' : REAL[(i * 5) % REAL.length];
  scenario(`kit-${kc.id}-${i}`, { create: { heroId: kc.id, foeId, pathway: PW[i % 3], strike: i % 4 === 0 }, kit: { kit: kc.kit, rec: kc.rec }, seed: seed++ });
}
// hand-built states: old saves without v6 fields, braced foes, wind-ups, guards in place
{
  const base = battle.createBattle({ heroId: 'arthur', foeId: 'rockfish', chars: CH, pathway: 'growing', strike: true });
  const old = rt(base);
  delete old.foe.meter; delete old.foe.windup; delete old.foe.windupFresh; delete old.hero.quickStreak; delete old.hero.secondWind; delete old.hero.specialCost; delete old.strike;
  scenario('old-save', { start: old, seed: seed++ });
  const braced = rt(base); braced.foe.braced = true; braced.foe.charged = true; braced.hero.energy = 3; braced.hero.combo = 2;
  scenario('braced-shatter', { start: braced, script: [{ op: 'hero', action: 'special', quality: 'indep' }, { op: 'foe' }, { op: 'hero', action: 'power', quality: 'indep' }, { op: 'foe' }] });
  scenario('braced-armored', { start: braced, script: [{ op: 'hero', action: 'power', quality: 'hint' }, { op: 'foe' }, { op: 'hero', action: 'quick', quality: 'indep' }, { op: 'foe' }] });
  const wind = rt(base); wind.foe.meter = 2; wind.foe.windup = true; wind.foe.windupFresh = false;
  for (const g of ['guard', 'quick']) scenario(`windup-${g}`, { start: wind, script: [{ op: 'hero', action: g, quality: 'none' }, { op: 'foe' }] });
  const dodge = rt(battle.createBattle({ heroId: 'witch', foeId: 'tree', chars: CH, pathway: 'older', boss: true })); dodge.foe.windup = true; dodge.foe.charged = true;
  scenario('dodge-charged-slam', { start: dodge, script: [{ op: 'hero', action: 'guard', quality: 'none' }, { op: 'foe' }, { op: 'hero', action: 'guard', quality: 'none' }, { op: 'hero', action: 'power', quality: 'support' }, { op: 'foe' }] });
  const refl = rt(battle.createBattle({ heroId: 'tree', foeId: 'payne', chars: CH, pathway: 'older' })); refl.foe.hp = 5; refl.foe.windup = true;
  scenario('reflect-ko', { start: refl, script: [{ op: 'hero', action: 'guard', quality: 'none' }, { op: 'foe' }, { op: 'foe' }] });
  const low = rt(battle.createBattle({ heroId: 'roo', foeId: 'nightwing', chars: CH, pathway: 'older' })); low.hero.hp = 40; low.foe.meter = 1;
  scenario('second-wind', { start: low, script: [{ op: 'hero', action: 'quick', quality: 'none' }, { op: 'foe' }, { op: 'hero', action: 'quick', quality: 'none' }, { op: 'foe' }, { op: 'hero', action: 'quick', quality: 'none' }, { op: 'foe' }] });
  const ko = rt(battle.createBattle({ heroId: 'bass', foeId: 'crab', chars: CH })); ko.hero.hp = 3;
  scenario('hero-ko', { start: ko, script: [{ op: 'hero', action: 'quick', quality: 'none' }, { op: 'foe' }, { op: 'foe' }, { op: 'hero', action: 'quick', quality: 'none' }] });
  const gko = rt(battle.createBattle({ heroId: 'bass', foeId: 'crab', chars: CH, guided: true })); gko.hero.hp = 3;
  scenario('guided-floor', { start: gko, script: [{ op: 'hero', action: 'quick', quality: 'none' }, { op: 'foe' }, { op: 'hero', action: 'quick', quality: 'none' }, { op: 'foe' }] });
  const cheer = rt(battle.createBattle({ heroId: 'rex', foeId: 'tree', chars: CH }));
  const cs = []; for (let i = 0; i < 8; i++) cs.push({ op: 'hero', action: i % 2 ? 'attack' : 'power', quality: 'cheer' }, { op: 'foe' });
  scenario('cheer-brave', { start: cheer, script: cs });
  const qs = []; for (let i = 0; i < 6; i++) qs.push({ op: 'hero', action: 'quick', quality: 'none' }, { op: 'foe' });
  scenario('quick-read', { start: cheer, script: qs });
}

// ---- whole seeded battles through the test simulator (TFSim on the Godot side) ----------------
const sims = [];
const simCases = [];
for (const pathway of PW) for (const accuracy of [0.9, 0.5, 'random']) simCases.push({ pathway, accuracy });
for (const [i, c] of simCases.entries()) {
  for (const extra of [{}, { boss: true }, { strike: true }, { strike: true, plan: 'smart' }, { mode: 'off' }, { mode: 'off', input: 'cheer' }, { guided: true }]) {
    const sd = 500 + sims.length;
    const heroId = ROSTER[(i + sims.length) % ROSTER.length];
    const foeId = ROSTER[(i * 3 + sims.length + 1) % ROSTER.length] === heroId ? 'tree' : ROSTER[(i * 3 + sims.length + 1) % ROSTER.length];
    const opts = { heroId, foeId, pathway: c.pathway, accuracy: c.accuracy, ...extra };
    const r = new Rng(sd);
    const res = playBattle({ ...opts, chars: CH, rng: r });
    sims.push({ opts, seed: sd, out: res, rngState: r.state });
  }
}
const rates = [];
for (const pathway of PW) for (const accuracy of [0.9, 0.5, 'random']) rates.push({ opts: { pathway, accuracy, rounds: 1, seed: 7 }, out: winRate({ chars: CH, roster: ROSTER, pathway, accuracy, rounds: 1, seed: 7 }) });
rates.push({ opts: { pathway: 'older', accuracy: 0.5, rounds: 1, seed: 9, boss: true }, out: winRate({ chars: CH, roster: ROSTER, pathway: 'older', accuracy: 0.5, rounds: 1, seed: 9, boss: true }) });
rates.push({ opts: { pathway: 'growing', accuracy: 0.5, rounds: 1, seed: 3, strike: true, plan: 'smart' }, out: winRate({ chars: CH, roster: ROSTER, pathway: 'growing', accuracy: 0.5, rounds: 1, seed: 3, strike: true, plan: 'smart' }) });
rates.push({ opts: { pathway: 'growing', accuracy: 'random', rounds: 1, seed: 4, mode: 'off' }, out: winRate({ chars: CH, roster: ROSTER, pathway: 'growing', accuracy: 'random', rounds: 1, seed: 4, mode: 'off' }) });

// coverage of event types and branches (printed, so a thin fixture shows up)
const seen = {};
for (const b of battles) for (const st of b.steps) {
  if (st.out.error) { seen['error:' + st.out.error.split(':')[0]] = (seen['error:' + st.out.error.split(':')[0]] || 0) + 1; continue; }
  for (const e of st.out.events) {
    const k = e.type + (e.charged ? ':charged' : '') + (e.shatter ? ':shatter' : '') + (e.armored ? ':armored' : '') + (e.dodged ? ':dodged' : '') + (e.combo ? ':combo' : '') + (e.kind === 'reflect' ? ':reflect' : '') + (e.reason ? ':' + e.reason : '');
    seen[k] = (seen[k] || 0) + 1;
  }
}

const fixture = { generated: 'tools/godot-fixtures-battle.mjs', extraChars, roster: ROSTER, rules: rt(battle.RULES), constants: rt({ SLOTS: battle.SLOTS, QUALITIES: battle.QUALITIES, BATTLE_VERSION: battle.BATTLE_VERSION, PATHWAY_DEFAULT: battle.PATHWAY_DEFAULT, XP: progression.XP, MAX_LEVEL: progression.MAX_LEVEL, RING: skillInput.RING, GUIDED: firstSession.GUIDED, FIRST_BATTLE: firstSession.FIRST_BATTLE, COACH: firstSession.COACH, EVOLUTIONS: gear.EVOLUTIONS, ARMORS: gear.ARMORS, ARMOR_ORDER: gear.ARMOR_ORDER, STYLES: gear.STYLES, TOY_MAX_LEVEL: gear.TOY_MAX_LEVEL, MODES: modes.MODES, ARENA_IDS: modes.ARENA_IDS, BOSS_HP: modes.BOSS_HP, BOSS_SCALE: modes.BOSS_SCALE, TOURNAMENT_STOPS: modes.TOURNAMENT_STOPS }), calls, rng, battles, sims, rates };
const out = new URL('godot/tests/fixtures/', root);
mkdirSync(out, { recursive: true });
const text = JSON.stringify(fixture);
writeFileSync(new URL('battle.json', out), text + '\n');
console.log(`wrote godot/tests/fixtures/battle.json (${(text.length / 1e6).toFixed(2)} MB): ${calls.length} calls, ${battles.length} battles, ${battles.reduce((n, b) => n + b.steps.length, 0)} steps, ${sims.length} sims, ${rates.length} win rates, ${rng.length} rng seeds`);
console.log('coverage:', Object.entries(seen).sort().map(([k, v]) => `${k}=${v}`).join(' '));
