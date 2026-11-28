// Question audit: makes thousands of questions at every level and lists the silly
// ones (answer printed on the card, look-alike choices, two right answers, wrong
// sums). Run: node scripts/question-audit.mjs [perKind=1500] [--json out.json]
import fs from 'node:fs';
import '../test/_words.mjs';
import { makeMath, makeReading, kindsAt, MAX_CHALLENGE_LEVEL } from '../src/logic/challenges.js';
import { auditQuestion, visibleText } from '../test/_question-audit.mjs';
import { Rng } from '../src/logic/rng.js';

const per = Number(process.argv[2]) || 1500;
const jsonOut = process.argv.includes('--json') ? process.argv[process.argv.indexOf('--json') + 1] : null;
const rows = [];
const samples = {};
let total = 0, flagged = 0;
for (let lv = 1; lv <= MAX_CHALLENGE_LEVEL; lv++) {
  for (const domain of ['math', 'reading']) {
    const make = domain === 'math' ? makeMath : makeReading;
    for (const kind of kindsAt(domain, lv)) {
      const rng = new Rng(lv * 1009 + kind.length * 31);
      const counts = {}; const ex = {}; let n = 0, f = 0;
      for (let i = 0; i < per; i++) {
        const ch = make(lv, rng, kind);
        n++; total++;
        const probs = auditQuestion(ch);
        if (probs.length) { f++; flagged++; }
        for (const p of probs) { counts[p.code] = (counts[p.code] || 0) + 1; (ex[p.code] ||= []).length < 2 && ex[p.code].push(p.why); }
        if (i < 3) (samples[`L${lv}`] ||= []).push({ kind, card: visibleText(ch), answer: ch.answer, options: ch.options, problems: probs.map((p) => p.code) });
      }
      rows.push({ level: lv, domain, kind, n, flagged: f, pct: +(100 * f / n).toFixed(1), counts, examples: ex });
    }
  }
}
console.log(`checked ${total} questions, ${flagged} flagged (${(100 * flagged / total).toFixed(1)}%)\n`);
for (const r of rows.filter((r) => r.flagged)) {
  console.log(`L${r.level} ${r.domain}/${r.kind}: ${r.pct}% flagged ${JSON.stringify(r.counts)}`);
  for (const [, list] of Object.entries(r.examples)) for (const w of list) console.log(`    - ${w}`);
}
if (jsonOut) fs.writeFileSync(jsonOut, JSON.stringify({ total, flagged, rows, samples }, null, 1));
