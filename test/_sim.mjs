// Deterministic battle simulator for balance tests (test/balance.test.mjs).
// Plays whole battles through the pure rules in logic/battle.js with a seeded RNG
// and a scripted child:
//   accuracy p   each tap on a question is right with chance p, so a question is
//                'indep' (p), 'hint' ((1−p)·p) or 'support' (the rest); buttons:
//                special when ready, guard on a visible threat half the time,
//                otherwise power (3 in 4) or quick
//   'random'     taps any button and any answer: 1 in 3 right first, then 1 in 2
// mode 'off' (learning questions off, design fix 1): power moves and specials use the
// learning-off skill input for the pathway (logic/skill-input.js) instead of a question:
//   ring    accuracy p: the tap lands spot on with chance p, else close with chance p,
//           else misses; 'random' taps at a random moment and the real judge scores it
//   cheer   always 'cheer' (it can't miss)
import { createBattle, heroAct, foeAct, canAct, foeIntent, SLOTS, strikeSlots } from '../src/logic/battle.js';
import { Rng } from '../src/logic/rng.js';
import { offInputFor, judgeRing, RING } from '../src/logic/skill-input.js';

function answer(rng, accuracy) {
  if (accuracy === 'random') {
    const r = rng.next();
    return r < 1 / 3 ? 'indep' : r < 2 / 3 ? 'hint' : 'support';
  }
  if (rng.next() < accuracy) return 'indep';
  if (rng.next() < accuracy) return 'hint';
  return 'support';
}

// Strike fights (logic/battle.js RULES.strike) offer strikeSlots(s), and a child can play
// them two ways at the same accuracy:
//   'naive'   the button habits above, with the strike fight's buttons
//   'smart'   uses the choices: Special to break a brace, Guard every visible threat,
//             Special when ready, otherwise Attack (Jab 1 in 4 past Early)
function chooseStrike(rng, s, chars, accuracy, plan) {
  const slots = strikeSlots(s).filter((k) => canAct(s, k));
  if (accuracy === 'random') return rng.pick(slots);
  const threat = s.foe.windup || foeIntent({ ...s, turn: 'foe' }, chars) === 'slam';
  if (plan === 'smart') {
    if (s.foe.braced && slots.includes('special')) return 'special';
    if (threat && slots.includes('guard')) return 'guard';
    if (slots.includes('special')) return 'special';
    return slots.includes('quick') && rng.next() < 0.25 ? 'quick' : 'power';
  }
  if (slots.includes('special')) return 'special';
  if (threat && slots.includes('guard') && rng.next() < 0.5) return 'guard';
  return slots.includes('quick') && rng.next() < 0.25 ? 'quick' : 'power';
}

function choose(rng, s, chars, accuracy, plan) {
  if (s.strike) return chooseStrike(rng, s, chars, accuracy, plan);
  if (accuracy === 'random') return rng.pick(SLOTS.filter((k) => canAct(s, k)));
  if (canAct(s, 'special')) return 'special';
  const threat = s.foe.windup || foeIntent({ ...s, turn: 'foe' }, chars) === 'slam';
  if (threat && canAct(s, 'guard') && rng.next() < 0.5) return 'guard';
  return rng.next() < 0.75 ? 'power' : 'quick';
}

function offInput(rng, input, accuracy) {
  if (input === 'cheer') return 'cheer';
  if (accuracy === 'random') return judgeRing(350 + rng.next() * RING.beat * RING.loops, RING);
  return answer(rng, accuracy);
}

// One battle. Returns { result, turns, charged } (charged: charged attacks the foe threw).
// mode: 'on' (questions) | 'off' (learning off); input overrides the pathway's off input.
// guided: the first-session battle (logic/first-session.js).
// strike: an answer-is-the-attack fight; plan: 'naive' | 'smart' (chooseStrike).
export function playBattle({ heroId, foeId, chars, pathway, accuracy, rng, boss = false, mode = 'on', input = null, guided = false, strike = false, plan = 'naive' }) {
  let s = createBattle({ heroId, foeId, chars, pathway, boss, guided, strike });
  let turns = 0, charged = 0;
  const off = mode === 'off' ? input || offInputFor(pathway) : null;
  while (!s.result && turns++ < 80) {
    const slot = choose(rng, s, chars, accuracy, plan);
    const asks = slot === 'power' || slot === 'special';
    const q = !asks ? 'none' : off ? offInput(rng, off, accuracy) : answer(rng, accuracy);
    s = heroAct(s, slot, q, chars).state;
    if (s.result) break;
    const r = foeAct(s, chars);
    if (r.events.some((e) => e.type === 'action' && e.charged)) charged++;
    s = r.state;
  }
  return { result: s.result, turns, charged };
}

// Every hero against every other toy, `rounds` times each. Returns the win rate.
export function winRate({ chars, roster, pathway, accuracy, rounds = 2, seed = 1, boss = false, mode = 'on', input = null, strike = false, plan = 'naive' }) {
  const rng = new Rng(seed);
  let wins = 0, n = 0, charged = 0, turns = 0;
  for (let k = 0; k < rounds; k++) {
    for (const heroId of roster) for (const foeId of roster) {
      if (heroId === foeId) continue;
      const r = playBattle({ heroId, foeId, chars, pathway, accuracy, rng, boss, mode, input, strike, plan });
      n++;
      if (r.result === 'win') wins++;
      charged += r.charged;
      turns += r.turns;
    }
  }
  return { rate: wins / n, battles: n, chargedPerBattle: charged / n, turns: turns / n };
}
