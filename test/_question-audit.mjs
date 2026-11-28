// What a child actually sees on a question card, and the ways a question can be
// silly: the answer printed on the card (the "C = C" problem), a wrong choice that
// looks the same as the right one, a second right answer, a broken prompt.
// Used by test/question-quality.test.mjs and scripts/question-audit.mjs.
import { PICS, STARTS, RHYMES, SAME_SOUND } from '../src/logic/words.js';

// Capitals whose small letter is the same shape, only smaller (C c, O o, S s...).
// Matching one to the other tests nothing.
export const SAME_SHAPE_CASE = new Set('CJKOPSUVWXYZ'.split(''));

const COMPUTED = new Set(['add', 'sub', 'story', 'add20', 'sub20', 'add100', 'sub100', 'missingAdd', 'groups', 'times', 'divide', 'fraction', 'twoStep', 'tens']);
const words = (s) => String(s || '').toLowerCase().split(/[^a-z0-9]+/).filter(Boolean);

// Text and pictures on the card, as ui/challenge.js draws it. speech: is "read
// questions aloud" on (the default)? With it off, a grown-up reads ch.reveal aloud.
export function visibleText(ch, { speech = true } = {}) {
  const out = [];
  out.push(!speech && ch.reveal ? ch.reveal : ch.prompt);
  if (ch.kind === 'letter' && ch.shown) out.push(ch.shown);
  if (ch.show) out.push(ch.show);
  if (ch.kind === 'pickStart') out.push(ch.letter);
  if (['word', 'rhyme'].includes(ch.kind)) out.push(ch.word);
  if (ch.kind === 'digraph' && ch.showWord) out.push(ch.word);
  if (ch.kind === 'spell' && ch.mode !== 'sound') out.push(ch.printed || ch.word);
  if (ch.kind === 'missing') out.push([...ch.word].map((c, i) => (i === ch.pos ? '_' : c)).join(''));
  if (ch.seq && ch.optType === 'num') out.push(ch.seq.filter((x) => x != null).join(' '));
  if (ch.kind === 'oneMore' || ch.kind === 'numeral') out.push(String(ch.n));
  return out.filter(Boolean).join(' · ');
}

// How a choice looks on its button, so two choices that look alike are caught.
function looks(ch, o) {
  if (ch.optType === 'pic') return PICS[o] || `?${o}`;
  if (ch.optType === 'letter' || ch.optType === 'word') return String(o).toLowerCase() === String(o) ? String(o) : String(o);
  return String(o);
}

export function auditQuestion(ch, { speech = true } = {}) {
  const problems = [];
  const bad = (code, why) => problems.push({ code, why });
  const steps = ch.steps || [{ answer: ch.answer, options: ch.options }];

  // broken text
  for (const t of [ch.prompt, ch.say, ch.show, ch.reveal]) {
    if (t != null && /undefined|NaN|null|\[object/.test(String(t))) bad('broken-text', `prompt reads "${t}"`);
  }
  if (!ch.prompt) bad('broken-text', 'no prompt');

  // choices: the right one exactly once, nothing that looks the same twice
  for (const st of steps) {
    const shown = st.options.map((o) => looks(ch, o));
    if (new Set(shown).size !== shown.length) bad('duplicate-choice', `two choices look the same: ${shown.join(' / ')}`);
    if (ch.optType === 'letter' || ch.optType === 'word') {
      const low = st.options.map((o) => String(o).toLowerCase());
      if (new Set(low).size !== low.length) bad('duplicate-choice', `two choices are the same word: ${st.options.join(' / ')}`);
    }
    if (st.options.filter((o) => String(o) === String(st.answer)).length !== 1) bad('answer-missing', `answer ${st.answer} not offered once`);
  }

  // the answer given away on the card
  const vis = visibleText(ch, { speech });
  const visWords = words(vis);
  const a = String(ch.answer);
  switch (ch.kind) {
    case 'letter': {
      if (ch.mode === 'hear') {
        if (speech && visWords.includes(a.toLowerCase())) bad('give-away', `the letter ${a} is printed on the card: "${vis}"`);
        break;
      }
      // a match: the shown letter and its answer must look different
      if (ch.shown === a) bad('give-away', `${ch.shown} = ${a}: the same letter, matched to itself`);
      else if (ch.shown.toLowerCase() === a.toLowerCase() && SAME_SHAPE_CASE.has(a.toUpperCase())) bad('give-away', `${ch.shown} = ${a}: the same shape, only smaller`);
      break;
    }
    case 'shape':
      if (ch.mode !== 'hear' || (speech && visWords.includes(a))) bad('give-away', `the ${a} is shown, then matched to itself`);
      break;
    case 'starts': case 'ends': case 'missing': case 'digraph':
      if (visWords.includes(String(ch.word).toLowerCase())) bad('give-away', `the word "${ch.word}" is printed, so its ${ch.kind === 'ends' ? 'last' : ch.kind === 'missing' ? 'missing' : 'first'} letter is on the card: "${vis}"`);
      break;
    case 'spell':
      if (ch.mode === 'copy' && (ch.printed || ch.word) === ch.word) bad('give-away', `copy mode prints "${ch.word}" in the same letters as the buttons`);
      if (speech && ch.mode === 'sound' && visWords.includes(ch.word)) bad('give-away', `"${ch.word}" printed in sound mode`);
      break;
    case 'sight':
      if (speech && visWords.includes(a.toLowerCase())) bad('give-away', `"${a}" printed on the card`);
      break;
    case 'comprehend': case 'paragraph': {
      // the text must be read, not scanned: at least two choices appear in it
      if (ch.ask !== 'total') {
        const inText = ch.options.filter((o) => words(ch.show).includes(String(o).toLowerCase())).length;
        if (inText < 2) bad('give-away', `only one choice appears in the story, so "${a}" can be spotted without reading`);
      }
      break;
    }
    case 'vocab':
      if (String(ch.word).toLowerCase() === a.toLowerCase()) bad('give-away', 'the answer is the word asked about');
      break;
    default:
      // number questions with nothing to work out (count, one more, a missing number in a row...)
      // must not print the answer; a sum may share a number with its answer (6 take away 3)
      if (ch.optType === 'num' && !COMPUTED.has(ch.kind) && visWords.includes(a)) bad('give-away', `the answer ${a} is printed on the card: "${vis}"`);
      if (ch.optType === 'word' && visWords.includes(a.toLowerCase())) bad('give-away', `the answer "${a}" is printed on the card`);
  }

  // a second right answer
  if (ch.kind === 'starts') {
    const extra = ch.options.filter((o) => o !== ch.answer && (STARTS[o]?.includes(ch.word) || SAME_SOUND[ch.answer]?.includes(o)));
    if (extra.length) bad('two-right', `${extra.join(', ')} also fits ${ch.word}`);
  }
  if (ch.kind === 'rhyme') {
    const extra = ch.options.filter((o) => o !== ch.answer && RHYMES.some((g) => g.includes(ch.word) && g.includes(o)));
    if (extra.length) bad('two-right', `${extra.join(', ')} also rhymes with ${ch.word}`);
  }
  if (ch.kind === 'bigger' || ch.kind === 'compare') {
    const s = [...ch.options].sort((x, y) => x - y);
    if (s[0] === s[1] || s.at(-1) === s.at(-2)) bad('two-right', `tie in ${ch.options}`);
  }

  // answers worked out again from scratch
  const truth = {
    add: () => ch.a + ch.b, sub: () => ch.a - ch.b, story: () => (ch.op === 'add' ? ch.a + ch.b : ch.a - ch.b),
    add20: () => ch.a + ch.b, sub20: () => ch.a - ch.b, add100: () => ch.a + ch.b, sub100: () => ch.a - ch.b,
    missingAdd: () => ch.b - ch.a, groups: () => ch.a * ch.b, times: () => ch.a * ch.b, divide: () => ch.a / ch.b,
    fraction: () => ch.a / ch.b, twoStep: () => ch.a * ch.b - ch.give,
    oneMore: () => ch.n + (ch.dir === 'less' ? -1 : 1), tens: () => ch.a * 10 + ch.b, count: () => ch.n, flash: () => ch.n, teen: () => ch.n, numeral: () => ch.n,
  }[ch.kind];
  if (truth && truth() !== ch.answer) bad('wrong-answer', `answer ${ch.answer}, should be ${truth()}`);
  // sums with nothing to do: add or take away zero, times or share by one
  if (['add', 'sub', 'add20', 'sub20', 'add100', 'sub100', 'missingAdd'].includes(ch.kind) && (ch.b === 0 || ch.a === 0 || ch.answer === 0 && ch.kind !== 'sub')) bad('trivial', `${ch.a} and ${ch.b}`);
  if (['times', 'divide', 'groups'].includes(ch.kind) && (ch.a === 1 || ch.b === 1)) bad('trivial', `${ch.a} and ${ch.b}`);
  return problems;
}
