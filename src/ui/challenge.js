// Learning challenge overlay. Picture-first, no timer. A small prompt line is
// there for a grown-up to read aloud; every challenge works without it.
// 1st wrong: that choice drifts away + a gentle visual hint.
// 2nd wrong: only the right answer is left, glowing, with full support shown.
import { h, onTap, onTapUp } from './dom.js';
import { ICON } from './icons.js';
import { qualityFor, PICS, wordLabel } from '../logic/challenges.js';
import { say, speechOn, onVoiceTrouble } from '../audio/speech.js';
import { PRAISE, HELPED, pick } from '../audio/lines.js';
import { answerGate } from './answer-gate.js';
import { UPPER_KINDS, UPPER_MATH_KINDS } from '../logic/challenges-upper.js';

const INK = '#14111A';
const ITEM_SVG = {
  block: (c) => `<svg viewBox="0 0 60 60"><rect x="6" y="6" width="48" height="48" rx="6" fill="${c}" stroke="${INK}" stroke-width="5"/><path d="M54 22 L54 48 Q54 54 48 54 L22 54 Z" fill="${INK}" opacity=".28"/><path d="M12 17 L24 11 L30 12 L15 20 Z" fill="#fff" opacity=".9"/></svg>`,
  star: () => `<svg viewBox="0 0 60 60"><path d="M30 5 L37 22 L55 23 L41 34 L46 52 L30 42 L14 52 L19 34 L5 23 L23 22 Z" fill="#FFC914" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/></svg>`,
  ball: (c) => `<svg viewBox="0 0 60 60"><circle cx="30" cy="30" r="24" fill="${c}" stroke="${INK}" stroke-width="5"/><path d="M8 26 Q30 36 52 26" fill="none" stroke="#fff" stroke-width="5"/><path d="M52 30 A22 22 0 0 1 22 52 A26 26 0 0 0 52 30 Z" fill="${INK}" opacity=".28"/><path d="M14 22 L22 13 L26 14 L17 24 Z" fill="#fff" opacity=".9"/></svg>`,
  duck: () => `<svg viewBox="0 0 60 60"><path d="M10 34 Q10 52 30 52 Q52 52 52 36 Q52 28 44 28 Q46 12 32 10 Q20 10 20 22 Q20 28 26 30 Q16 30 10 34 Z" fill="#FFC914" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/><path d="M42 18 L54 20 L44 25 Z" fill="#F46036" stroke="${INK}" stroke-width="3.5" stroke-linejoin="round"/><circle cx="35" cy="18" r="3" fill="${INK}"/></svg>`,
};
const ITEM_COLORS = ['#D7263D', '#1B4FD8', '#2E9E44', '#6A3FA0', '#F46036'];
const OPT_COLORS = ['#FF8A5C', '#6CC4F0', '#8FE07A', '#C9A0F2'];
// answer gems in the strike fight (opts.strike): the same crystal colours as the grove and the 3D bolt
export const GEM_COLORS = ['#5FE3FF', '#FF6FD8', '#B58CFF', '#FFC94A'];
const TOKEN_HEX = { red: '#D7263D', blue: '#1B4FD8', yellow: '#FFC914', green: '#2E9E44', purple: '#6A3FA0' };

const SHAPE_PATH = {
  circle: '<circle cx="30" cy="30" r="22"/>',
  square: '<rect x="9" y="9" width="42" height="42" rx="3"/>',
  triangle: '<path d="M30 7 L54 51 L6 51 Z"/>',
  star: '<path d="M30 5 L37 22 L55 23 L41 34 L46 52 L30 42 L14 52 L19 34 L5 23 L23 22 Z"/>',
  heart: '<path d="M30 52 C10 38 4 28 7 19 C10 10 23 8 30 19 C37 8 50 10 53 19 C56 28 50 38 30 52 Z"/>',
  diamond: '<path d="M30 5 L53 30 L30 55 L7 30 Z"/>',
};
const shapeSvg = (shape, color) =>
  `<svg viewBox="0 0 60 60"><g fill="${color}" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round">${SHAPE_PATH[shape]}</g></svg>`;
const tokenSvg = (tok) => {
  const [shape, color] = tok.split(':');
  return shapeSvg(shape, TOKEN_HEX[color] || color);
};

const MATH_KINDS = new Set(['count', 'flash', 'add', 'sub', 'story', 'numeral', 'compare', 'shape', 'pattern', 'oneMore', 'seq', 'bigger', 'teen', ...UPPER_MATH_KINDS]);
// dice faces on a 3×3 grid (cells 0–8), for the quick-look dots
const DICE = { 1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8] };

export class ChallengeUI {
  constructor(layer, audio, buzz) {
    this.layer = layer;
    this.audio = audio;
    this.buzz = buzz;
  }

  item(ch, i, extraClass = '') {
    const color = ITEM_COLORS[(i + (ch.n || 0)) % ITEM_COLORS.length];
    return h('span', { class: `cnt-item ${extraClass}`, style: { '--d': i * 55 + 'ms' }, html: ITEM_SVG[ch.item](color) + `<b class="cnt-num">${i + 1}</b>` });
  }

  tray(ch, n, items, startIndex = 0, crossFrom = Infinity) {
    const perRow = n > 5 ? 5 : n;
    const rows = [];
    for (let i = 0; i < n; i++) {
      const crossed = startIndex + i >= crossFrom;
      const it = this.item(ch, startIndex + i, crossed ? 'crossed' : '');
      if (!crossed) items.push(it);
      if (i % perRow === 0) rows.push(h('div', { class: 'cnt-row' }));
      rows[rows.length - 1].appendChild(it);
    }
    return h('div', { class: `cnt-tray ${n > 10 ? 'many' : ''}` }, ...rows);
  }

  dots(n) {
    const per = n > 6 ? 4 : 3;
    return h('span', { class: 'dots', style: { '--per': per } },
      ...Array.from({ length: n }, (_, i) => h('i', { style: { '--c': ITEM_COLORS[i % ITEM_COLORS.length] } })));
  }

  // Quick-look dots: dice faces (two dice past 6) that hide after a moment.
  flashBox(n) {
    const die = (k) => h('span', { class: 'die' }, ...Array.from({ length: 9 }, (_, i) => h('i', { class: DICE[k].includes(i) ? 'on' : '' })));
    const dice = n <= 6 ? [die(n)] : [die(5), die(n - 5)];
    return h('div', { class: 'flash-box' }, ...dice, h('span', { class: 'flash-cover' }, '?'));
  }

  tenFrame(k) {
    return h('span', { class: 'ten-frame' }, ...Array.from({ length: 10 }, (_, i) => h('i', { class: i < k ? 'on' : '' })));
  }

  // Builds the "question" part of the card. Returns { body, items, target }.
  buildBody(ch) {
    const items = [];
    let body, target;
    switch (ch.kind) {
      case 'count':
        body = this.tray(ch, ch.n, items);
        break;
      case 'add':
        body = h('div', { class: 'math-row' },
          this.tray(ch, ch.a, items, 0),
          h('span', { class: 'math-op' }, '+'),
          this.tray(ch, ch.b, items, ch.a));
        break;
      case 'sub':
        body = this.tray(ch, ch.a, items, 0, ch.a - ch.b);
        break;
      case 'story':
        body = ch.op === 'add'
          ? h('div', { class: 'math-row' }, this.tray(ch, ch.a, items, 0), h('span', { class: 'math-op' }, '+'), this.tray(ch, ch.b, items, ch.a))
          : this.tray(ch, ch.a, items, 0, ch.a - ch.b);
        break;
      case 'flash':
        body = target = this.flashBox(ch.n);
        break;
      case 'teen':
        body = target = h('div', { class: 'ten-frames' }, this.tenFrame(10), this.tenFrame(ch.n - 10));
        break;
      case 'oneMore':
        body = target = h('div', { class: 'num-row' },
          h('span', { class: 'num-tile' }, String(ch.n)),
          h('span', { class: `step-badge ${ch.dir}` }, ch.dir === 'more' ? '+1' : '−1'),
          h('span', { class: 'num-tile tile-q' }, '?'));
        break;
      case 'seq':
        body = target = h('div', { class: `num-row seq ${ch.dir}` },
          ...ch.seq.map((x, i) => h('span', { class: `num-tile ${x == null ? 'tile-q' : ''}`, style: { '--d': i * 60 + 'ms' } }, x == null ? '?' : String(x))));
        break;
      case 'bigger':
        body = target = h('span', { class: `cmp-card cmp-${ch.mode === 'biggest' ? 'most' : 'fewest'}`, html: ch.mode === 'biggest' ? ICON.most : ICON.fewest });
        break;
      case 'numeral':
        body = target = h('span', { class: 'ltr-card num-card' }, String(ch.n));
        break;
      case 'compare':
        body = target = h('span', { class: `cmp-card cmp-${ch.mode}`, html: ch.mode === 'most' ? ICON.most : ICON.fewest });
        break;
      case 'shape': // hear the shape's name, find it (it used to be drawn here, then matched to itself)
        body = target = h('button', { class: 'hear-btn', 'aria-label': 'Hear the shape again', html: ICON.sound });
        onTapUp(body, () => say(ch.say), 300);
        break;
      case 'pattern':
        body = target = h('div', { class: 'pattern-row' },
          ...ch.seq.map((t, i) => h('span', { class: 'tok', style: { '--d': i * 70 + 'ms' }, html: tokenSvg(t) })),
          h('span', { class: 'tok tok-q' }, '?'));
        break;
      case 'letter':
        if (ch.mode === 'hear') { // hear the letter's name, find it: nothing printed to copy
          body = target = h('button', { class: 'hear-btn', 'aria-label': 'Hear the letter again', html: ICON.sound });
          onTapUp(body, () => say(ch.say), 300);
        } else { // big to small (or small to big): the two cases look different
          body = h('div', { class: 'ltr-target' },
            target = h('span', { class: 'ltr-card' }, ch.shown),
            h('span', { class: 'ltr-eq', html: '<i></i><i></i>' }));
        }
        break;
      case 'starts':
        body = target = h('span', { class: 'pic-card' }, h('span', { class: 'emoji' }, ch.pic), h('b', { class: 'pic-word' }, wordLabel(ch.word)));
        break;
      case 'rhyme':
        body = h('div', { class: 'ltr-target' },
          target = h('span', { class: 'pic-card' }, h('span', { class: 'emoji' }, ch.pic), h('b', { class: 'pic-word show' }, wordLabel(ch.word))),
          h('span', { class: 'rhyme-note', html: ICON.note }));
        break;
      case 'word':
        body = target = h('span', { class: 'word-card' }, ch.word);
        break;
      case 'pickStart':
        body = target = h('span', { class: 'ltr-card' }, ch.letter);
        break;
      case 'ends':
        body = h('div', { class: 'ltr-target' },
          target = h('span', { class: 'pic-card' }, h('span', { class: 'emoji' }, ch.pic), h('b', { class: 'pic-word' }, wordLabel(ch.word))),
          h('span', { class: 'sound-pos end' }, h('i'), h('i'), h('i')));
        break;
      case 'missing':
      case 'spell': {
        const slots = [...ch.word].map((c, i) => h('span', { class: `slot ${ch.kind === 'missing' && i === ch.pos ? 'slot-q' : ''} ${ch.kind === 'spell' ? 'empty' : ''}` },
          ch.kind === 'spell' ? '' : i === ch.pos ? '?' : c));
        this.slots = slots;
        this.wordLetters = null;
        this.coverEl = null;
        if (ch.kind === 'spell' && ch.mode !== 'sound') {
          // copy: the word stays printed above the slots; peek: it hides after a moment
          this.wordLetters = [...(ch.printed || ch.word)].map((c) => h('span', { class: 'wl' }, c));
          const printed = h('span', { class: `word-card spell-word ${ch.mode}` }, ...this.wordLetters, h('span', { class: 'word-cover' }, '?'));
          if (ch.mode === 'peek') this.coverEl = printed;
          body = h('div', { class: 'spell-body' },
            h('div', { class: 'ltr-target' }, h('span', { class: 'pic-card' }, h('span', { class: 'emoji' }, ch.pic)), printed),
            target = h('div', { class: 'slots' }, ...slots));
        } else {
          body = h('div', { class: 'ltr-target' },
            h('span', { class: 'pic-card' }, h('span', { class: 'emoji' }, ch.pic)),
            target = h('div', { class: 'slots' }, ...slots));
        }
        break;
      }
      case 'sight':
        body = target = h('button', { class: 'hear-btn', 'aria-label': 'Hear the word again', html: ICON.sound });
        onTapUp(body, () => say(ch.say), 300);
        break;
      // upper ladder (logic/challenges-upper.js)
      case 'groups':
        body = target = h('div', { class: 'groups-row' }, ...Array.from({ length: ch.a }, () => h('span', { class: 'group-box' }, this.dots(ch.b))));
        break;
      case 'tens':
        body = target = ch.form !== 'text' && ch.b <= 9
          ? h('div', { class: 'ten-frames many' }, ...Array.from({ length: ch.a }, () => this.tenFrame(10)), ch.b ? this.tenFrame(ch.b) : null)
          : h('span', { class: 'word-card sent-card' }, ch.show);
        break;
      case 'skip':
        body = target = h('div', { class: 'num-row seq up' },
          ...ch.seq.map((x, i) => h('span', { class: `num-tile ${x == null ? 'tile-q' : ''}`, style: { '--d': i * 60 + 'ms' } }, x == null ? '?' : String(x))));
        break;
      case 'digraph':
        body = h('div', { class: 'ltr-target' },
          target = h('span', { class: 'pic-card' }, h('span', { class: 'emoji' }, ch.pic), h('b', { class: 'pic-word' }, ch.word)),
          h('span', { class: `sound-pos ${ch.pos === 'end' ? 'end' : ''}` }, h('i'), h('i'), h('i')));
        break;
      default:
        if (UPPER_KINDS.has(ch.kind)) body = target = h('span', { class: `word-card ${ch.show.length > 14 ? 'sent-card' : ''} ${ch.show.length > 80 ? 'story-card' : ''}` }, ch.show);
    }
    return { body, items, target };
  }

  optionContent(ch, o) {
    switch (ch.optType) {
      case 'num':
      case 'letter':
      case 'word':
        return { text: String(o) };
      case 'pic':
        return { html: `<span class="emoji">${PICS[o]}</span>` };
      case 'group':
        return { node: this.dots(o) };
      case 'shape':
        return { html: shapeSvg(o, '#ffffff') };
      case 'token':
        return { html: tokenSvg(o) };
    }
    return { text: String(o) };
  }

  // Resolves with a quality ('indep' | 'hint' | 'support') once answered correctly.
  // Afterwards this.lastStats = { wrongPicks, firstMs, totalMs } for the learning report.
  // Spelling is answered in steps (one letter at a time); everything else is one step.
  // cfg.strike: the answer-is-the-attack fight (docs/decisions/007-answer-is-the-attack.md).
  //   The question sits in a slim banner at the top, the fight stays on screen, and the
  //   answers float in the arena as crystal gems. cfg.onRight(button, quality) fires the
  //   moment the right gem is tapped (the gem flies into the toy); cfg.onWrong(button) when
  //   a wrong gem cracks. Hints and the second-try help are exactly the same as the card.
  run(ch, actionKind, move, cfg = {}) {
    const strike = !!cfg.strike;
    return new Promise((resolve) => {
      let wrongs = 0; // across all steps
      let stepWrongs = 0;
      let busy = false;
      const t0 = performance.now();
      let firstMs = null;
      const wrongPicks = [];
      this.lastStats = null;
      this.slots = null;
      this.wordLetters = null;
      this.coverEl = null;
      const steps = ch.steps || [{ answer: ch.answer, options: ch.options }];
      let si = 0;
      const { body, items, target } = this.buildBody(ch);
      const slots = this.slots, wordLetters = this.wordLetters;
      // what hides after a moment: the quick-look dots, or the peeked word
      const coverEl = ch.kind === 'flash' ? target : this.coverEl;
      const optsBox = h('div', { class: `ch-opts ${(ch.options || []).length > 3 ? 'four' : ''} ${strike ? 'gems' : ''}` });
      let opts = [];
      const isMath = MATH_KINDS.has(ch.kind);
      const badge = h('div', { class: `ch-badge ch-badge-${actionKind}`, style: move ? { '--mc': move.color } : null, html: actionKind === 'special' ? ICON.bolt : ICON.fist });
      // the grown-up line; the sight-word target is only printed when nobody can hear it
      const promptText = !speechOn() && ch.reveal ? ch.reveal : ch.prompt;
      const speak = h('button', { class: `ch-speak ${speechOn() ? '' : 'hidden'}`, 'aria-label': 'Say it again', html: ICON.sound });
      onTapUp(speak, () => say(ch.say || ch.prompt), 300);
      // a listening card with no voice can't be answered: "Can't hear it?" (or the voice failing to
      // start) puts the line on the card for a grown-up to read, with the usual cause underneath
      const promptEl = h('div', { class: 'ch-prompt' }, promptText);
      let heardHelp = null;
      const showLine = () => {
        if (!ch.reveal || promptEl.classList.contains('revealed')) return;
        promptEl.classList.add('revealed');
        promptEl.replaceChildren(h('span', { class: 'ch-reveal' }, ch.reveal),
          h('small', { class: 'ch-nosound' }, 'No voice? Turn off Silent mode and turn the volume up.'));
      };
      if (speechOn() && ch.reveal) {
        heardHelp = h('button', { class: 'ch-cant-hear', 'aria-label': "Can't hear it? Show the words" }, "Can't hear it?");
        onTapUp(heardHelp, showLine, 300);
        promptEl.append(heardHelp);
        onVoiceTrouble(showLine);
      } else onVoiceTrouble(null);
      const card = h('div', { class: `ch-card ch-${ch.kind} ${isMath ? 'ch-math' : 'ch-read'}` },
        badge, speak,
        promptEl,
        h('div', { class: 'ch-body' }, body),
        strike ? null : optsBox);
      const root = h('div', { class: `challenge ${strike ? 'strike' : ''}` }, card, strike ? optsBox : null);
      // the card covers the whole screen, so every tap while it is up lands here
      // first (capture) and the gate sees the whole burst, not just answer taps
      const gate = answerGate(t0);
      let mayAnswer = false;
      root.addEventListener('pointerdown', () => { mayAnswer = gate.down(performance.now()); }, true);
      this.layer.appendChild(root);
      requestAnimationFrame(() => root.classList.add('in'));
      this.audio.sfx('pop');
      setTimeout(() => say(ch.say || ch.prompt), 250);

      const countable = ch.kind === 'count' || ch.kind === 'add' || ch.kind === 'sub' || ch.kind === 'story';
      // quick look / peek: the dots or the word hide after a moment; a wrong tap
      // shows them again briefly
      let coverTimer = null;
      const flashFor = (ms) => {
        if (!coverEl) return;
        coverEl.classList.remove('covered');
        clearTimeout(coverTimer);
        coverTimer = setTimeout(() => { if (!card.classList.contains('support') && !card.classList.contains('solved')) coverEl.classList.add('covered'); }, ms);
      };
      flashFor(ch.ms + 400);

      const showStep = () => {
        stepWrongs = 0;
        opts = steps[si].options.map((o, i) => {
          const c = this.optionContent(ch, o);
          const b = strike
            ? h('button', { class: `opt gem opt-${ch.optType}`, style: { '--c': GEM_COLORS[i], '--d': (si ? 60 : 250) + i * 90 + 'ms', '--i': i } },
              h('span', { class: 'gem-cut' }), h('span', { class: 'gem-val', html: c.html }, c.text || null, c.node || null))
            : h('button', {
              class: `opt opt-${ch.optType}`,
              style: { '--c': OPT_COLORS[i], '--d': (si ? 60 : 250) + i * 90 + 'ms' },
              html: c.html,
            }, c.text || null, c.node || null);
          b.dataset.value = String(o);
          onTap(b, () => choose(o, b), 200);
          return b;
        });
        optsBox.replaceChildren(...opts);
        if (slots) slots.forEach((sl, k) => sl.classList.toggle('now', ch.kind === 'spell' && k === si));
        if (wordLetters) wordLetters.forEach((wl, k) => { wl.classList.toggle('now', k === si); wl.classList.toggle('done', k < si); });
      };

      const finish = async (b) => {
        busy = true;
        clearTimeout(coverTimer);
        const q = qualityFor(Math.min(2, wrongs));
        this.lastStats = { wrongPicks, firstMs, totalMs: performance.now() - t0 };
        b.classList.add('right');
        if (strike && cfg.onRight) cfg.onRight(b, q);
        card.classList.remove('support');
        card.classList.add('solved');
        if (coverEl) coverEl.classList.remove('covered');
        if (wordLetters) wordLetters.forEach((wl) => { wl.classList.remove('now'); wl.classList.add('done'); });
        this.audio.sfx(q === 'support' ? 'supportCorrect' : 'correct');
        this.buzz('light');
        card.classList.add(q === 'indep' ? 'win-big' : 'win');
        // the narrator says the finished word, or cheers ("Great job!"; gentler after a helped answer)
        if (ch.kind === 'spell' || ch.kind === 'missing') say(ch.word);
        else say(pick(q === 'support' ? HELPED : PRAISE));
        if (countable && q !== 'support') await this.countAlong(items, Math.min(140, 1300 / Math.max(1, items.length)));
        await wait(strike ? 280 : q === 'indep' ? 650 : 560);
        root.classList.remove('in');
        root.classList.add('out');
        await wait(strike ? 180 : 260);
        root.remove();
        onVoiceTrouble(null);
        resolve(q);
      };

      const choose = async (o, b) => {
        // answers pop in first, and hammering that started on the move button never answers (ui/answer-gate.js)
        if (busy || b.classList.contains('gone') || !mayAnswer) return;
        if (firstMs == null) firstMs = performance.now() - t0;
        const step = steps[si];
        if (String(o) === String(step.answer)) {
          if (slots && ch.kind === 'spell') { slots[si].textContent = String(o); slots[si].classList.remove('empty'); slots[si].classList.add('filled'); }
          if (slots && ch.kind === 'missing') { slots[ch.pos].textContent = String(o); slots[ch.pos].classList.add('filled'); }
          if (si < steps.length - 1) {
            busy = true;
            b.classList.add('right');
            this.audio.sfx('select');
            card.classList.remove('support');
            await wait(320);
            si++;
            showStep();
            busy = false;
            return;
          }
          return finish(b);
        }
        busy = true;
        wrongs++;
        stepWrongs++;
        wrongPicks.push(o);
        this.audio.sfx('tryAgain');
        b.classList.add('nope');
        if (strike && cfg.onWrong) cfg.onWrong(b);
        await wait(420);
        b.classList.add('gone');
        if (stepWrongs === 1) {
          if (countable) this.pulseItems(items); // hint plays while the card stays tappable (no 3 s dead tap at level 5)
          else if (coverEl) flashFor(ch.ms);
          else if (target) {
            target.classList.remove('wiggle');
            void target.offsetWidth;
            target.classList.add('wiggle');
          }
          if (ch.say && !countable && ch.kind !== 'flash') say(ch.kind === 'spell' ? `${ch.word}. ${step.answer}.` : ch.say);
        } else {
          const right = opts.find((x) => x.dataset.value === String(step.answer));
          if (countable) await this.countAlong(items, 260, true);
          if (coverEl) { clearTimeout(coverTimer); coverEl.classList.remove('covered'); }
          right.classList.add('glow');
          card.classList.add('support');
        }
        busy = false;
      };

      showStep();
    });
  }

  async pulseItems(items) {
    for (const it of items) {
      it.classList.remove('pulse');
      void it.offsetWidth;
      it.classList.add('pulse');
      await wait(150);
    }
  }

  async countAlong(items, step, withNumbers = true) {
    for (let i = 0; i < items.length; i++) {
      const it = items[i];
      it.querySelector('.cnt-num').textContent = String(i + 1);
      it.classList.add(withNumbers ? 'counted' : 'pulse');
      this.audio.sfx('count', i + 1);
      await wait(step);
    }
  }
}

const wait = (ms) => new Promise((r) => setTimeout(r, ms));
