// Lists every line the narrator can say, as recording jobs: node scripts/voice-lines.mjs > voice-lines.json
// Questions are made from word lists and numbers, so they are walked over many seeds. A question
// with no numbers is recorded whole. A question with numbers is recorded in pieces (the words
// between the numbers, plus every number 0-100 three ways: level, asking "?" and closing ".")
// and the game joins them (audio/voice-key.js planPhrase). test/voice.test.mjs checks
// that fresh questions are all covered.
import fs from 'node:fs';
import { setWords } from '../src/logic/words.js';
import { makeMath, makeReading, MATH_KINDS, READ_KINDS, MAX_CHALLENGE_LEVEL } from '../src/logic/challenges.js';
import { Rng } from '../src/logic/rng.js';
import { phrases, numberWord } from '../src/audio/speech.js';
import { tokens, pieceKey, phraseKey, spokenText } from '../src/audio/voice-key.js';
import { COACH } from '../src/logic/first-session.js';
import { PRAISE, HELPED, CALLS } from '../src/audio/lines.js';

setWords(JSON.parse(fs.readFileSync(new URL('../public/words.json', import.meta.url), 'utf8')));

// every phrase a question can say (the same calls ui/challenge.js makes)
export function questionPhrases(seeds = 2000, seed0 = 0) {
  const out = new Set();
  const add = (text) => { for (const p of phrases(text)) out.add(p); };
  for (let lv = 1; lv <= MAX_CHALLENGE_LEVEL; lv++) {
    for (const [KINDS, mk] of [[MATH_KINDS, makeMath], [READ_KINDS, makeReading]]) {
      for (const kind of new Set(KINDS[lv])) {
        for (let s = seed0; s < seed0 + seeds; s++) {
          let ch;
          try { ch = mk(lv, new Rng(s * 7919 + lv * 31 + kind.length), kind); } catch { continue; }
          add(ch.say || ch.prompt);
          if (ch.kind === 'spell' || ch.kind === 'missing') add(ch.word);
          if (ch.steps) for (const st of ch.steps) if (st.answer != null) add(`${ch.word}. ${st.answer}.`);
        }
      }
    }
  }
  return out;
}

export const STATIC_LINES = [
  ...Object.values(COACH), 'Tap when the ring lands!', 'Tap the star to cheer!',
  ...PRAISE, ...HELPED, ...Object.values(CALLS),
];

export const NUMBERS = Array.from({ length: 101 }, (_, i) => numberWord(i));
const isNum = (w) => NUMBERS.includes(w);

export function recordingJobs(seeds = 2000) {
  const jobs = new Map();
  const job = (key, text, kind) => { if (key && !jobs.has(key)) jobs.set(key, { key, text, kind }); };
  const all = new Set(questionPhrases(seeds));
  for (const l of STATIC_LINES) for (const p of phrases(l)) all.add(p);
  // a phrase whose numbers make many versions of it (a "template") is joined from pieces;
  // a one-off that happens to hold a number word ("Now spell ten.") is recorded whole
  const tmpl = (p) => tokens(p).map((x) => (isNum(x.w) ? '#' : x.w) + x.end).join(' ');
  const count = new Map();
  for (const p of all) count.set(tmpl(p), (count.get(tmpl(p)) || 0) + 1);
  for (const p of all) {
    const t = tokens(p);
    if (!t.some((x) => isNum(x.w)) || count.get(tmpl(p)) <= 3) { job(phraseKey(p), spokenText(p), 'line'); continue; }
    // pieces: runs of non-number words, each keyed with the punctuation after its last word
    let run = [];
    const flush = () => { if (run.length) job(pieceKey(run), spokenText(run.map((x) => x.raw + ({ '?': '?', '!': '!', '.': '.' }[x.end] || '')).join(' ')), 'piece'); run = []; };
    for (const x of t) { if (isNum(x.w)) flush(); else run.push(x); }
    flush();
  }
  for (const n of NUMBERS) {
    job(`${n}|`, n, 'number');
    job(`${n}|?`, `${n}?`, 'number');
    job(`${n}|.`, `${n}.`, 'number');
  }
  return [...jobs.values()];
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const jobs = recordingJobs(+process.argv[2] || 2000);
  process.stdout.write(JSON.stringify(jobs, null, 1));
  console.error(`${jobs.length} clips: ${['line', 'piece', 'number'].map((k) => `${jobs.filter((j) => j.kind === k).length} ${k}`).join(', ')}`);
}
