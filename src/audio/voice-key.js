// How a spoken phrase maps to recorded clips (public/voice/<voice>/manifest.json).
// Shared by the game (audio/voice.js) and the recording script (scripts/voice-build.mjs),
// so both always agree on what a clip is called.
//
// A phrase is split into lower-case word tokens, each with the punctuation that follows it.
// A whole-phrase clip is keyed "words words|end" (end = ? ! or . of the phrase).
// A piece (a number, a word, "take away") is keyed "words|end", where end is the punctuation
// after its last word ('' for none or a comma), so "nine?" can rise and "nine" can stay level.

export function tokens(phrase) {
  const out = [];
  const re = /([A-Za-z0-9][A-Za-z0-9'’-]*)([^A-Za-z0-9'’]*)/g;
  let m;
  while ((m = re.exec(String(phrase || '')))) {
    const p = m[2].replace(/\s+/g, '');
    out.push({ raw: m[1], w: m[1].toLowerCase().replace(/’/g, "'"), end: /\?/.test(p) ? '?' : /!/.test(p) ? '!' : /\./.test(p) ? '.' : /[,:;]/.test(p) ? ',' : '' });
  }
  return out;
}

const endOf = (t) => (t === ',' ? '' : t);
export const pieceKey = (toks) => toks.map((t) => t.w).join(' ') + '|' + endOf(toks[toks.length - 1].end);
export const phraseKey = (phrase) => {
  const t = tokens(phrase);
  return t.length ? t.map((x) => x.w).join(' ') + '|' + (endOf(t[t.length - 1].end) || '.') : '';
};

// Plan a phrase as clips: one whole-phrase clip if recorded, else the fewest recorded pieces
// that cover every word in order. Returns a list of manifest keys, or null if a word is missing
// (the caller then uses the phone's voice for the whole line, so one line never mixes voices).
export function planPhrase(phrase, has) {
  const whole = phraseKey(phrase);
  if (!whole) return [];
  if (has(whole)) return [whole];
  const t = tokens(phrase);
  const n = t.length;
  const best = new Array(n + 1).fill(null);
  best[0] = [];
  for (let i = 0; i < n; i++) {
    if (!best[i]) continue;
    for (let j = Math.min(n, i + 6); j > i; j--) {
      const seg = t.slice(i, j);
      const k = pieceKey(seg);
      const plain = seg.map((x) => x.w).join(' ') + '|';
      const hit = has(k) ? k : has(plain) ? plain : null;
      if (hit && (!best[j] || best[j].length > best[i].length + 1)) best[j] = [...best[i], hit];
    }
  }
  return best[n];
}

// The text the voice model reads for a phrase (recording only): single letters become letter
// names ("c, a, t" is "see, ay, tee"; Z is "zee", never "zed"), but "a" and "I" as words stay.
const LETTER = { a: 'ay', b: 'bee', c: 'see', d: 'dee', e: 'ee', f: 'eff', g: 'jee', h: 'aitch', i: 'eye', j: 'jay', k: 'kay', l: 'ell', m: 'em', n: 'en', o: 'oh', p: 'pee', q: 'cue', r: 'ar', s: 'ess', t: 'tee', u: 'you', v: 'vee', w: 'double-you', x: 'ex', y: 'why', z: 'zee' };
export function spokenText(phrase) {
  const t = tokens(phrase);
  const parts = t.map((x, i) => {
    let w = x.raw;
    if (/^[A-Za-z]$/.test(w)) {
      const prev = t[i - 1];
      const asWord = /^[ai]$/i.test(w) && !x.end && !(prev && prev.end === ',') && t.length > 1;
      if (!asWord) w = LETTER[w.toLowerCase()];
    }
    return w + ({ '?': '?', '!': '!', '.': '.', ',': ',' }[x.end] || '');
  });
  return parts.join(' ');
}
