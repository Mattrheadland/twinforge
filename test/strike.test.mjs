// The answer-is-the-attack fight (docs/decisions/007-answer-is-the-attack.md).
// Strike rules live in logic/battle.js (RULES.strike) and only apply to battles created
// with strike: true, so every other battle (and test/balance.test.mjs) is unchanged.
//
// Bands, measured with these seeds in brackets (396 battles a cell, test/_sim.mjs):
//   Early (3-5)    90%: >= 97% wins [100]   50%: >= 90% [99.7]   random: 80-97%, so it
//                  sometimes loses [92.7]
//   Growing (5-7)  90%: >= 95% [100]        50%: 80-97% [92.7]   random: 40-70% [54.0]
//   Older (8-10)   90%: >= 95% [100]        50%: 70-92% [83.8]   random: 30-60% [42.7]
//   Using the choices (Special to break a brace, Guard every threat) at the same 50%
//   accuracy wins more past Early: Growing [98.0], Older [95.7].
//   Learning off keeps the same damage math: a 70% ring tapper wins as often as a 70%
//   question answerer, in every band.
import test from 'node:test';
import assert from 'node:assert/strict';
import { CHARACTERS as C, ROSTER } from '../src/data/characters.js';
import { createBattle, heroAct, foeAct, foeIntent, RULES, hitFor, strikeSlots, comboOf, canAct } from '../src/logic/battle.js';
import { winRate } from './_sim.mjs';

const fresh = (pathway = 'growing', extra = {}) => createBattle({ heroId: 'rex', foeId: 'tree', chars: C, pathway, strike: true, ...extra });
// Rex's own power hit (his attack bonus included)
const pw = (q) => hitFor('power', q) + (C.rex.attackBonus || 0);
const hitOf = (r) => r.events.find((e) => e.type === 'damage' && e.target === 'foe');
// hand the turn back to the hero without the foe doing anything
const back = (s) => ({ ...s, turn: 'hero', hero: { ...s.hero, lastSlot: null } });

test('strike is off unless asked for: a plain battle has no strike fields', () => {
  const s = createBattle({ heroId: 'rex', foeId: 'tree', chars: C, pathway: 'older' });
  assert.equal(s.strike, undefined);
  const r = heroAct(s, 'power', 'indep', C);
  assert.equal(hitOf(r).amount, pw('indep'));
  assert.equal(hitOf(r).combo, undefined);
});

test('back-to-back first-try attacks build a combo; a second try ends it but still hits', () => {
  let s = fresh();
  let r = heroAct(s, 'power', 'indep', C);
  const first = hitOf(r).amount;
  assert.equal(first, pw('indep'));
  r = heroAct(back(r.state), 'power', 'indep', C);
  assert.equal(hitOf(r).combo, 2);
  assert.equal(hitOf(r).amount, Math.round(pw('indep') * RULES.strike.combo[1]));
  r = heroAct(back(r.state), 'power', 'indep', C);
  assert.equal(hitOf(r).amount, Math.round(pw('indep') * RULES.strike.combo[2]));
  r = heroAct(back(r.state), 'power', 'indep', C);
  assert.equal(hitOf(r).amount, Math.round(pw('indep') * RULES.strike.combo[2]), 'capped');
  r = heroAct(back(r.state), 'power', 'hint', C);
  assert.equal(r.state.hero.combo, 0);
  assert.equal(hitOf(r).amount, pw('hint'));
  r = heroAct(back(r.state), 'power', 'support', C);
  assert.ok(hitOf(r).amount >= pw('support') && hitOf(r).amount > 0, 'never zero');
});

test('guard and jab leave the combo alone', () => {
  let r = heroAct(fresh(), 'power', 'indep', C);
  r = heroAct(back(r.state), 'guard', 'none', C);
  assert.equal(r.state.hero.combo, 1);
  r = heroAct(back(r.state), 'quick', 'none', C);
  assert.equal(r.state.hero.combo, 1);
  assert.equal(comboOf(r.state).next, RULES.strike.combo[1]);
});

function toCharge(s) {
  // play foe turns (hero guards or jabs) until the foe's next move is its charge
  for (let i = 0; i < 8 && foeIntent({ ...s, turn: 'foe' }, C) !== 'charge'; i++) {
    s = heroAct(s, canAct(s, 'guard') ? 'guard' : 'quick', 'none', C).state;
    s = foeAct(s, C).state;
  }
  return s;
}

test('Growing and Older: a charging foe braces; normal hits do half, a Special shatters it', () => {
  let s = toCharge(fresh('older'));
  s = heroAct(s, 'quick', 'none', C).state;
  const charge = foeAct(s, C);
  assert.ok(charge.events.some((e) => e.type === 'brace' && e.on));
  s = charge.state;
  assert.equal(s.foe.braced, true);
  assert.equal(foeIntent({ ...s, turn: 'foe' }, C), 'slam');
  // a normal attack on the brace does half
  const half = heroAct(s, 'power', 'indep', C);
  assert.equal(hitOf(half).armored, true);
  assert.equal(hitOf(half).amount, Math.round(pw('indep') * RULES.strike.armor));
  // a Special breaks it: more damage, stunned, no slam
  const full = { ...s, hero: { ...s.hero, energy: RULES.maxEnergy } };
  const sp = heroAct(full, 'special', 'indep', C);
  assert.equal(hitOf(sp).shatter, true);
  assert.ok(sp.events.some((e) => e.type === 'shatter' && e.cancelledCharge));
  assert.equal(sp.state.foe.braced, false);
  assert.equal(foeIntent({ ...sp.state, turn: 'foe' }, C), 'dizzy');
  // guard still blocks the slam, and the brace drops with it
  const g = heroAct(s, 'guard', 'none', C);
  const slam = foeAct(g.state, C);
  const hurt = slam.events.find((e) => e.type === 'damage' && e.target === 'hero');
  assert.equal(hurt.blocked, true);
  assert.equal(slam.state.foe.braced, false);
});

test('Early never braces and shows at most three buttons; older bands get Jab', () => {
  let s = toCharge(fresh('early'));
  s = heroAct(s, 'power', 'indep', C).state;
  s = foeAct(s, C).state;
  assert.ok(!s.foe.braced);
  assert.ok(strikeSlots(s).length <= 3);
  assert.ok(!strikeSlots(s).includes('quick'));
  assert.ok(strikeSlots(fresh('older')).includes('quick'));
});

const BANDS = {
  early: { 0.9: [0.97, 1], 0.5: [0.9, 1], random: [0.8, 0.97] },
  growing: { 0.9: [0.95, 1], 0.5: [0.8, 0.97], random: [0.4, 0.7] },
  older: { 0.9: [0.95, 1], 0.5: [0.7, 0.92], random: [0.3, 0.6] },
};
const rate = (pathway, accuracy, extra = {}) => winRate({ chars: C, roster: ROSTER, pathway, accuracy, rounds: 3, seed: 7, strike: true, ...extra }).rate;
const pct = (x) => `${(x * 100).toFixed(1)}%`;
const rates = {};
for (const p of Object.keys(BANDS)) {
  rates[p] = { 0.9: rate(p, 0.9), 0.5: rate(p, 0.5), random: rate(p, 'random'), smart50: rate(p, 0.5, { plan: 'smart' }), on70: rate(p, 0.7), off70: rate(p, 0.7, { mode: 'off' }) };
}

for (const [p, bands] of Object.entries(BANDS)) {
  test(`strike ${p}: win rates stay in their bands`, (t) => {
    t.diagnostic(`${p}: ` + Object.entries(rates[p]).map(([k, v]) => `${k}=${pct(v)}`).join(' '));
    for (const [k, [lo, hi]] of Object.entries(bands)) {
      const r = rates[p][k];
      assert.ok(r >= lo && r <= hi, `${p} ${k}: ${pct(r)} not in ${pct(lo)}-${pct(hi)}`);
    }
  });
}

test('strike: a random tapper sometimes loses in every band, and loses often past Early', () => {
  for (const p of Object.keys(BANDS)) assert.ok(rates[p].random < 0.97, p);
  assert.ok(rates.growing.random < 0.75 && rates.older.random < 0.65);
});

test('strike: using the choices wins more than button habits at the same accuracy (6-10)', () => {
  for (const p of ['growing', 'older']) assert.ok(rates[p].smart50 > rates[p][0.5] + 0.03, `${p} ${pct(rates[p].smart50)} vs ${pct(rates[p][0.5])}`);
});

test('strike: learning off plays on the same damage math', () => {
  for (const p of ['growing', 'older']) assert.ok(Math.abs(rates[p].off70 - rates[p].on70) <= 0.03, p);
});
