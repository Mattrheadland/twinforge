// Fixtures for the Godot port of the question / learning system.
// Runs the JS modules with seeded Rngs and records inputs + exact outputs into
// godot/tests/fixtures/questions.json; godot/tests/test_questions.gd replays them
// through godot/core/*.gd and deep-compares.
//   TZ=UTC node tools/godot-fixtures-questions.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Rng } from '../src/logic/rng.js';
import { setWords } from '../src/logic/words.js';
import * as C from '../src/logic/challenges.js';
import * as D from '../src/logic/difficulty.js';
import * as E from '../src/logic/elo.js';
import * as P from '../src/logic/question-picker.js';
import * as LL from '../src/logic/learning-log.js';

process.env.TZ = process.env.TZ || 'UTC';
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const words = JSON.parse(fs.readFileSync(path.join(ROOT, 'public/words.json'), 'utf8'));
setWords(words);

const clone = (x) => JSON.parse(JSON.stringify(x));
const out = { tz: process.env.TZ, rng: [], make: [], direct: [], favorites: [], tables: {}, invalid: [], difficulty: [], elo: {}, picker: [], learning: [], notReady: [] };

// ---------- rng ----------
for (const seed of [0, 1, 2, 42, 123456, 4294967295, 2 ** 31, 987654321, 7.9, -5]) {
  const r = new Rng(seed);
  out.rng.push({ seed, vals: Array.from({ length: 20 }, () => r.next() * 4294967296), state: r.state }); // next() * 2^32: exact integers (Godot's JSON reader can be ULPs off on long decimals)
}

// ---------- questions ----------
const DOMAINS = ['math', 'reading'];
const make = (domain, level, rng, force, off) => (domain === 'math' ? C.makeMath(level, rng, force, off) : C.makeReading(level, rng, force, off));
function rec(fn, args, seed, f) {
  const rng = new Rng(seed);
  let ch;
  try { ch = f(rng); } catch (e) { return; }
  out.make.push({
    fn, args, seed, out: clone(ch), after: rng.state,
    key: C.keyOf(ch), skill: C.skillOf(ch), valid: C.validate(ch), describe: LL.describe(ch),
    labels: (ch.options || []).map((o) => LL.optLabel(ch, o)), correct: (ch.options || []).map((o) => C.isCorrect(ch, o)),
  });
}
let seedN = 1000;
// unforced, every level (and out-of-range levels)
for (const domain of DOMAINS)
  for (const level of [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 2.6, null])
    for (let i = 0; i < 40; i++) rec(domain, [level, null, null], seedN++, (rng) => make(domain, level, rng, undefined, undefined));
// forced, every kind at every level it appears
for (const domain of DOMAINS)
  for (let level = 1; level <= 8; level++)
    for (const kind of C.kindsAt(domain, level))
      for (let i = 0; i < 30; i++) rec(domain, [level, kind, null], seedN++, (rng) => make(domain, level, rng, kind, undefined));
// forced kinds at levels outside their own
for (const kind of Object.keys(C.KINDS)) {
  const domain = C.KINDS[kind].domain;
  for (let level = 1; level <= 8; level++) for (let i = 0; i < 3; i++) rec(domain, [level, kind, null], seedN++, (rng) => make(domain, level, rng, kind, undefined));
}
// with kinds switched off
{
  const r = new Rng(77);
  for (const domain of DOMAINS)
    for (let level = 1; level <= 8; level++)
      for (let i = 0; i < 12; i++) {
        const all = C.kindsAt(domain, level);
        const off = all.filter(() => r.next() < 0.5);
        if (i === 0) off.push(...all); // everything off: falls back to the full mix
        rec(domain, [level, null, off], seedN++, (rng) => make(domain, level, rng, undefined, off));
      }
}
// direct makers
for (let level = 0; level <= 9; level++)
  for (let i = 0; i < 15; i++) {
    rec('counting', [level], seedN++, (rng) => C.makeCounting(level, rng));
    rec('letter', [level], seedN++, (rng) => C.makeLetter(level, rng));
  }
// favourite letters (the player's name)
for (const name of ['Luca', 'Player 2', '', null, 'Zoë-Ann', 'player 10', 'XXX', '  bob  ']) {
  C.setFavoriteLetters(name);
  for (const level of [1, 2, 3])
    for (let i = 0; i < 10; i++) rec('letter', [level, name], seedN++, (rng) => C.makeLetter(level, rng));
}
C.setFavoriteLetters('');

// ---------- tables ----------
out.tables = {
  KINDS: C.KINDS,
  kindsAt: Object.fromEntries(DOMAINS.flatMap((d) => [0, 1, 2, 3, 4, 5, 6, 7, 8, 9].map((l) => [`${d}:${l}`, C.kindsAt(d, l)]))),
  LADDER: C.LADDER, MATH_KINDS: C.MATH_KINDS, READ_KINDS: C.READ_KINDS, REVIEW_AS: C.REVIEW_AS, SPELL_MODE: C.SPELL_MODE,
  spellBank: Object.fromEntries([1, 2, 3, 4, 5, 6, 7, 8].map((l) => [l, C.spellBank(l)])),
  qualityFor: [0, 1, 2, 3].map(C.qualityFor),
  KIND_LABEL: LL.KIND_LABEL, KIND_ORDER: LL.KIND_ORDER,
  defaultSkills: D.defaultSkills(), PATHWAY_BANDS: D.PATHWAY_BANDS, defaultMem: P.defaultMem(), defaultLearning: LL.defaultLearning(),
};

// ---------- validate on broken questions ----------
for (const m of out.make.filter((_, i) => i % 7 === 0)) {
  const ch = clone(m.out);
  const muts = [];
  if (Array.isArray(ch.options)) {
    muts.push({ ...ch, options: [ch.options[0], ...ch.options.slice(0, -1)] }); // a duplicate
    muts.push({ ...ch, options: ch.options.slice(1) }); // too few
    muts.push({ ...ch, answer: ch.options.find((o) => String(o) !== String(ch.answer)) }); // a wrong answer
  }
  muts.push({ ...ch, kind: 'nope' });
  for (const x of muts) out.invalid.push({ ch: clone(x), valid: C.validate(x) });
}

// ---------- difficulty ----------
{
  const r = new Rng(31337);
  const Q = ['indep', 'hint', 'support'];
  const bands = [null, ...Object.values(D.PATHWAY_BANDS), { min: 2, max: 3 }];
  for (let s = 0; s < 60; s++) {
    let skill = s % 5 === 0 ? { level: r.int(1, 8), auto: s % 10 !== 0, streak: 0, recent: [] } : clone(D.defaultSkills()[s % 2 ? 'math' : 'letters']);
    const init = clone(skill);
    const band = bands[s % bands.length];
    const steps = [];
    for (let i = 0; i < 40; i++) {
      const q = r.next() < 0.6 ? 'indep' : r.pick(Q);
      skill = D.recordResult(skill, q, band);
      steps.push({ q, skill: clone(skill) });
    }
    out.difficulty.push({ init, band, steps });
  }
  out.playLevel = [];
  for (const level of [undefined, null, 0, 1, 2, 3.7, 4, 5, 6, 8, 9, 12, '3', 'x', NaN, Infinity])
    for (const pathway of ['early', 'growing', 'older', 'nope', undefined])
      out.playLevel.push({ level: level === undefined ? '__undef' : Number.isNaN(level) ? '__nan' : level === Infinity ? '__inf' : level, pathway: pathway ?? '__undef', out: D.playLevel(level === undefined ? {} : { level }, pathway) });
  out.playLevel.push({ level: '__noskill', pathway: 'growing', out: D.playLevel(null, 'growing') });
}

// ---------- elo ----------
{
  const r = new Rng(2024);
  out.elo.predict = [];
  for (let rating = 0; rating <= 9; rating += 0.75)
    for (let level = 1; level <= 8; level++) for (const ch of [undefined, 2, 3, 4]) out.elo.predict.push({ rating, level, choices: ch ?? null, p: E.predict(rating, level, ch) });
  out.elo.update = [];
  for (let s = 0; s < 30; s++) {
    const elo = {};
    const steps = [];
    for (let i = 0; i < 50; i++) {
      const kind = r.pick(['add', 'sub', 'digraph', 'letter', 'times']);
      const level = r.int(1, 8);
      const quality = r.pick(['indep', 'indep', 'hint', 'support', 'bogus']);
      const choices = r.next() < 0.3 ? r.pick([3, 4]) : null;
      E.updateElo(elo, kind, level, quality, choices ?? undefined);
      steps.push({ kind, level, quality, choices, elo: clone(elo) });
    }
    out.elo.update.push(steps);
  }
  out.elo.choose = [];
  for (let s = 0; s < 40; s++) {
    const elo = {};
    for (const k of ['add', 'sub', 'count', 'seq', 'story']) if (r.next() < 0.7) elo[k] = { r: Math.round(r.next() * 9000) / 1000, n: r.int(0, 20) };
    const kinds = ['add', 'sub', 'count', 'seq', 'story', 'teen'].filter(() => r.next() < 0.8);
    const level = r.int(1, 8);
    const pathway = r.pick(['early', 'growing', 'older', 'nope']);
    const seed = 5000 + s;
    const rr = new Rng(seed);
    const picks = Array.from({ length: 10 }, () => E.chooseKind(elo, kinds, level, pathway, rr) ?? null);
    const lf = kinds.map((k) => E.levelFor(elo, k, level, (lv) => lv % 2 === 0));
    out.elo.choose.push({ elo, kinds, level, pathway, seed, picks, levelFor: lf });
  }
  out.elo.normalize = [
    null, 5, 'x', {}, { add: { r: 3.2, n: 4 } }, { add: { r: 12, n: -3 }, sub: { r: -1, n: 2.7 }, bad: { r: 'x', n: 1 }, nul: null, inf: { r: Infinity, n: 1 } },
  ].map((raw) => ({ raw: raw === undefined ? null : raw, out: E.normalizeElo(raw) }));
  out.elo.normalize[5].raw.inf.r = '__inf';
}

// ---------- picker sessions ----------
{
  const r = new Rng(99);
  let s = 0;
  for (const pathway of ['early', 'growing', 'older']) for (const domain of DOMAINS) for (let k = 0; k < 3; k++) {
    const seed = 7000 + s++;
    const level = pathway === 'early' ? r.int(1, 4) : pathway === 'growing' ? r.int(3, 6) : r.int(5, 8);
    const off = k === 2 ? C.kindsAt(domain, level).filter(() => r.next() < 0.3) : [];
    const rng = new Rng(seed);
    const mem = P.defaultMem();
    const steps = [];
    let lv = level;
    for (let i = 0; i < 70; i++) {
      if (i % 25 === 24) lv = Math.max(1, Math.min(8, lv + r.pick([-1, 1])));
      const ch = P.pickQuestion(domain, lv, rng, { mem, pathway, off });
      const q = r.next() < 0.55 ? 'indep' : r.pick(['hint', 'support']);
      const chOut = clone(ch);
      P.rememberAnswer(mem, ch, q);
      steps.push({ level: lv, q, ch: chOut, mem: clone(mem), after: rng.state });
    }
    out.picker.push({ seed, domain, pathway, off, steps });
  }
  // no mem / forced
  const rng = new Rng(4242);
  const plain = [];
  for (let i = 0; i < 20; i++) plain.push(clone(P.pickQuestion(DOMAINS[i % 2], 1 + (i % 8), rng, i % 3 ? {} : { force: i % 2 ? 'letter' : 'count', mem: P.defaultMem() })));
  out.pickerPlain = { seed: 4242, out: plain, after: rng.state };
  out.normalizeMem = [null, 3, {}, { recent: { math: ['a', 2, 'b'], reading: 'x' }, review: [{ kind: 'add', skill: 'fact:3' }, { kind: 'zzz', skill: 'x' }, null, { kind: 'letter', skill: 4 }], asked: { math: 3.9, reading: '7' }, elo: { add: { r: 2, n: 1 } } },
    { recent: { math: Array.from({ length: 40 }, (_, i) => `k${i}`) }, review: Array.from({ length: 12 }, (_, i) => ({ kind: 'count', skill: `number:${i}` })) }]
    .map((m) => ({ m, out: P.normalizeMem(m) }));
}

// ---------- learning log ----------
{
  const r = new Rng(555);
  for (let s = 0; s < 6; s++) {
    const pathway = ['early', 'growing', 'older'][s % 3];
    const seed = 9000 + s;
    const rng = new Rng(seed);
    let L = LL.defaultLearning();
    const skills = D.defaultSkills();
    if (s === 4) skills.math.auto = false;
    let now = Date.UTC(2026, 9, 1, 15, 0, 0) + s * 864e5;
    const steps = [];
    const n = s < 2 ? 320 : 90;
    for (let i = 0; i < n; i++) {
      const domain = r.next() < 0.5 ? 'math' : 'reading';
      const key = domain === 'math' ? 'math' : 'letters';
      const lv = D.playLevel(skills[key], pathway);
      const ch = P.pickQuestion(domain, lv, rng, { mem: L.mem, pathway });
      const q = r.next() < 0.6 ? 'indep' : r.pick(['hint', 'support']);
      const wrong = q === 'indep' ? [] : (ch.options || []).filter((o) => !C.isCorrect(ch, o)).slice(0, q === 'hint' ? 1 : 2);
      const stats = { wrongPicks: wrong, totalMs: 1 };
      const msKind = r.next();
      if (msKind < 0.8) stats.firstMs = r.next() * (msKind < 0.1 ? 30000 : 9000);
      else if (msKind < 0.9) stats.firstMs = Math.round(r.next() * 4) * 250 + 14500;
      const chIn = clone(ch);
      LL.recordAnswer(L, ch, q, stats, now);
      const before = skills[key].level;
      skills[key] = D.recordResult(skills[key], q, D.bandFor(pathway));
      LL.noteLevel(L, key, before, skills[key].level, i % 17 === 0 ? 'manual' : 'auto', now);
      steps.push({ domain, key, lv, q, ch: chIn, stats, now, entry: clone(L.log[L.log.length - 1]), skill: clone(skills[key]) });
      now += Math.floor(r.next() * (s < 2 ? 5 * 3600e3 : 600e3));
    }
    const off = s % 2 ? ['add', 'letter'] : [];
    const report = LL.buildReport(L, skills, off, now);
    const text = LL.reportText(report).split('\n').slice(1);
    out.learning.push({ seed, pathway, steps, final: clone(L), skills: clone(skills), off, now, report: clone(report), text });
  }
  out.normalizeLearning = [null, 'x', {}, { stats: { add: { n: 1, indep: 1 } }, log: Array.from({ length: 130 }, (_, i) => ({ t: i })), levels: 'x', days: [], mem: null }]
    .map((raw) => ({ raw, out: LL.normalizeLearning(raw) }));
  out.dayKey = [0, 1e12, 1767225599999, 1767225600000, Date.UTC(2026, 1, 28, 23, 59, 59)].map((t) => ({ t, out: LL.dayKey(t) }));
  out.secs = [null, 0, 1, 49, 50, 51, 950, 1049, 1050, 1150, 1250, 1350, 2750, 14999, 15000, 15050, 15150, 8123.5, 9999.5].map((ms) => ({ ms, out: ms == null ? '–' : `${(ms / 1000).toFixed(1)}` }));
}

// ---------- before the word list arrives ----------
setWords({ PICS: {}, RHYMES: [], CVC: [], LONG_WORDS: [], SPELL: [] });
for (let i = 0; i < 20; i++) {
  const rng = new Rng(300 + i);
  const level = 1 + (i % 8);
  out.notReady.push({ seed: 300 + i, level, out: clone(C.makeReading(level, rng, i % 3 ? undefined : 'rhyme')), after: rng.state });
}
setWords(words);

const file = path.join(ROOT, 'godot/tests/fixtures/questions.json');
fs.mkdirSync(path.dirname(file), { recursive: true });
fs.writeFileSync(file, JSON.stringify(out));
console.log(`wrote ${file}: ${out.make.length} questions, ${out.invalid.length} invalid checks, ${out.difficulty.length} difficulty runs, ${out.picker.length} picker sessions, ${out.learning.length} learning sessions, ${(fs.statSync(file).size / 1e6).toFixed(1)} MB`);
