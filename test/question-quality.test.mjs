// No silly questions: nothing that gives its answer away on the card (the old
// "C = C" letter match), no two choices that look the same, no second right
// answer, no wrong sums. Checks thousands of questions at every level L1-L6.
// The rules live in test/_question-audit.mjs; `node scripts/question-audit.mjs`
// prints the same check as a report.
import test from 'node:test';
import assert from 'node:assert/strict';
import './_words.mjs';
import { makeMath, makeReading, kindsAt, MAX_CHALLENGE_LEVEL, makeLetter } from '../src/logic/challenges.js';
import { pickQuestion, rememberAnswer, defaultMem } from '../src/logic/question-picker.js';
import { auditQuestion } from './_question-audit.mjs';
import { Rng } from '../src/logic/rng.js';

const fail = (ch, probs) => `L${ch.level} ${ch.kind}: ${probs.map((p) => `${p.code} (${p.why})`).join('; ')}`;

test('every question type at every level: no give-aways, look-alike choices, second right answers or wrong sums', () => {
  let n = 0;
  for (let lv = 1; lv <= MAX_CHALLENGE_LEVEL; lv++) {
    for (const [domain, make] of [['math', makeMath], ['reading', makeReading]]) {
      for (const kind of kindsAt(domain, lv)) {
        const rng = new Rng(lv * 7919 + kind.length * 104729);
        for (let i = 0; i < 400; i++) {
          const ch = make(lv, rng, kind);
          const probs = auditQuestion(ch);
          assert.equal(probs.length, 0, fail(ch, probs));
          n++;
        }
      }
    }
  }
  assert.ok(n > 30000, `checked ${n}`);
});

test('the questions a child really gets (picker, reviews, eased strands) pass the same check', () => {
  for (const domain of ['math', 'reading']) for (let lv = 1; lv <= MAX_CHALLENGE_LEVEL; lv++) {
    const rng = new Rng(lv * 53 + domain.length), mem = defaultMem();
    for (let i = 0; i < 500; i++) {
      const ch = pickQuestion(domain, lv, rng, { mem, pathway: lv >= 6 ? 'older' : lv >= 3 ? 'growing' : 'early' });
      const probs = auditQuestion(ch);
      assert.equal(probs.length, 0, fail(ch, probs));
      rememberAnswer(mem, ch, i % 4 ? 'indep' : 'support');
    }
  }
});

test('letters are never matched to themselves', () => {
  const rng = new Rng(3);
  for (let lv = 1; lv <= 5; lv++) for (let i = 0; i < 2000; i++) {
    const ch = makeLetter(lv, rng);
    if (ch.mode === 'hear') assert.equal(ch.shown, null, `L${lv} hear: nothing printed to copy`);
    else assert.notEqual(ch.shown, ch.answer, `L${lv}: ${ch.shown} = ${ch.answer}`);
  }
  // reading level 1 is all letters: by ear, three capitals, none printed above
  const one = makeReading(1, new Rng(9));
  assert.equal(one.mode, 'hear');
  assert.match(one.say, /^Find the letter [A-Z]\.$/);
});

test('the check itself still catches the old silly questions', () => {
  // if these stop being caught, the test above checks nothing
  const caught = (ch, code) => assert.ok(auditQuestion(ch).some((p) => p.code === code), `${ch.kind} should be ${code}`);
  caught({ kind: 'letter', mode: 'case', level: 1, prompt: 'Find the same letter.', optType: 'letter', shown: 'C', answer: 'C', options: ['C', 'X', 'M'] }, 'give-away');
  caught({ kind: 'letter', mode: 'case', level: 4, prompt: 'Find its small letter.', optType: 'letter', shown: 'C', answer: 'c', options: ['c', 'h', 'm'] }, 'give-away');
  caught({ kind: 'shape', level: 1, prompt: 'Find the same shape.', optType: 'shape', target: 'star', answer: 'star', options: ['star', 'circle', 'heart'] }, 'give-away');
  caught({ kind: 'starts', level: 3, prompt: 'What does cat start with?', optType: 'letter', word: 'cat', answer: 'C', options: ['C', 'M', 'T'] }, 'give-away');
  caught({ kind: 'missing', level: 3, prompt: 'Which letter is missing in sun?', optType: 'letter', word: 'sun', pos: 0, answer: 's', options: ['s', 'b', 'f'] }, 'give-away');
  caught({ kind: 'spell', mode: 'copy', level: 2, prompt: 'Copy the word.', optType: 'letter', word: 'pen', answer: 'pen', steps: [{ answer: 'p', options: ['p', 'b', 'k'] }], options: ['p', 'b', 'k'] }, 'give-away');
  caught({ kind: 'comprehend', ask: 'color', level: 7, prompt: 'What color is the ball?', optType: 'word', show: 'Rex has a red ball.', answer: 'red', options: ['red', 'blue', 'green', 'yellow'] }, 'give-away');
  caught({ kind: 'count', level: 1, prompt: 'How many?', optType: 'num', n: 3, answer: 3, options: [3, 3, 5] }, 'duplicate-choice');
  caught({ kind: 'add', level: 3, prompt: '2 and 2 more.', optType: 'num', a: 2, b: 2, answer: 5, options: [5, 4, 3] }, 'wrong-answer');
  caught({ kind: 'sight', level: 4, prompt: 'Listen, then pick.', optType: 'word', word: 'the', answer: 'the', options: ['the', 'The', 'go'] }, 'duplicate-choice');
});
