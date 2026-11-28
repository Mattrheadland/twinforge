// Reads questions aloud. First choice is Emma, the game's recorded narrator (audio/voice.js, Nov 28);
// the phone's built-in voice (Web Speech API, works offline on iPhone) is the fallback for any
// line without clips, or when the game's audio hasn't started yet.
// Grown-up settings: "Read questions aloud", "Voice" volume and "Voice speed".
// iOS only lets a page speak after a tap, so unlockSpeech() runs on taps until the phone's voice has
// really started once (Nov 28: it used to try only on the very first touch, and a touch that didn't
// count left the voice off for the whole session); after that the game can speak on its own.
// iPhone quirks handled here: speak() right after cancel() is dropped, a stuck voice needs resume(),
// some voices never start (we retry once with the phone's default voice). When the voice still
// doesn't start, onVoiceTrouble() tells the card, which shows the line for a grown-up to read.
//
// v6 narration (directive §5): numbers and sums are turned into words before the phone sees them
// (so "3 + 2 = ?" is "three plus two equals what?", never "three plus two equals question mark"),
// each sentence is its own utterance so there is a natural pause between them, the music dips
// while the voice talks (onSpeaking → audio.duck), and the voice has its own volume and speed.
// What a question SAYS is decided in logic/challenges.js; test/narration.test.mjs checks that no
// reading or spelling question gives its answer away by sound.
import { clipVoicePossible, clipVoiceReady, planLine, playLine, stopClips } from './voice.js';

let enabled = true;
let volume = 1;
let rate = 0.88; // a touch slower than normal for little ears; 'slow' is 0.74
let unlocked = false;
let voice = null;
let duck = null; // (on: boolean) => void, set by the app (music dips while speaking)
let talking = 0;
let started = false; // the phone's voice has really spoken once (an utterance fired onstart)
let trouble = null; // (text) => void, set by the card: the voice didn't start for this line
let gen = 0; // each say() gets a number; late timers from an older line do nothing
const live = []; // keep utterances referenced until they end (Chrome drops events otherwise)

export const RATES = { normal: 0.88, slow: 0.74 };

export const canSpeak = () =>
  typeof window !== 'undefined' && 'speechSynthesis' in window && typeof window.SpeechSynthesisUtterance === 'function';

// on: read aloud at all; vol: 0..1 voice volume; speed: 'normal' | 'slow'
export function setSpeech(on, vol = 1, speed = 'normal') {
  enabled = !!on;
  volume = Math.max(0, Math.min(1, Number.isFinite(+vol) ? +vol : 1));
  rate = RATES[speed] || RATES.normal;
  if (!enabled) stopSpeech();
}
export const speechOn = () => enabled && volume > 0 && (canSpeak() || clipVoicePossible());
export function onSpeaking(fn) { duck = typeof fn === 'function' ? fn : null; }
export function onVoiceTrouble(fn) { trouble = typeof fn === 'function' ? fn : null; }
export const voiceStarted = () => started;

let plainVoice = false; // after a voice that never started: use the phone's own default English voice
function pickVoice() {
  try {
    const vs = window.speechSynthesis.getVoices() || [];
    const en = vs.filter((v) => /^en[-_]/i.test(v.lang));
    if (plainVoice) { voice = en.find((v) => v.default) || vs.find((v) => v.default && /^en/i.test(v.lang)) || en[0] || null; return; }
    // warm, clear voices first; local (offline) voices before network ones
    const local = (list) => list.filter((v) => v.localService !== false);
    const pref = /Samantha|Ava|Allison|Karen|Moira|Tessa|Serena|Google US English/i;
    voice = local(en).find((v) => pref.test(v.name)) || en.find((v) => pref.test(v.name)) ||
      local(en).find((v) => /en[-_]US/i.test(v.lang)) || en.find((v) => /en[-_]US/i.test(v.lang)) || en[0] || null;
  } catch {
    voice = null;
  }
}

// Runs on taps (touchend, click, key) until the voice has started once. Safari only counts a speak()
// made inside one of those as permission, so a near-silent word is spoken right there.
export function unlockSpeech() {
  if (started || !canSpeak()) return;
  try {
    const s = window.speechSynthesis;
    if (!unlocked) { pickVoice(); s.onvoiceschanged = pickVoice; }
    unlocked = true;
    if (s.speaking || s.pending) return; // a real line is already on its way
    s.resume();
    const u = new window.SpeechSynthesisUtterance('ok');
    u.volume = 0.01;
    u.rate = 2;
    u.lang = 'en-US';
    u.onstart = () => { started = true; };
    u.onend = u.onerror = () => forget(u);
    live.push(u);
    s.speak(u);
  } catch { /* no voice: the grown-up reads the line */ }
}

function forget(u) {
  const i = live.indexOf(u);
  if (i >= 0) live.splice(i, 1);
}

// ---- turning written questions into clear speech (pure; tested) ----
const ONES = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve',
  'thirteen', 'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen'];
const TENS = ['', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety'];
export function numberWord(n) {
  n = Math.floor(n);
  if (n < 0) return 'minus ' + numberWord(-n);
  if (n < 20) return ONES[n];
  if (n < 100) return TENS[Math.floor(n / 10)] + (n % 10 ? '-' + ONES[n % 10] : '');
  if (n < 1000) return ONES[Math.floor(n / 100)] + ' hundred' + (n % 100 ? ' and ' + numberWord(n % 100) : '');
  return String(n);
}

// "3 + 2 = ?" → "three plus two equals what?"; "c_t" → "c, blank, t"; quotes and symbols dropped.
export function speakable(text) {
  let s = String(text ?? '');
  s = s.replace(/[“”"«»]/g, '');
  s = s.replace(/\b([a-z]*)_([a-z]*)\b/gi, (m, a, b) => [a && a.split('').join(', '), 'blank', b && b.split('').join(', ')].filter(Boolean).join(', '));
  s = s.replace(/=\s*\?/g, ' equals what?');
  s = s.replace(/\s*\+\s*/g, ' plus ').replace(/(\d)\s*[−–-]\s*(\d)/g, '$1 minus $2').replace(/(\d)\s*[×x]\s*(\d)/g, '$1 times $2').replace(/\s*=\s*/g, ' equals ');
  s = s.replace(/\b\d{1,3}\b/g, (d) => numberWord(+d));
  return s.replace(/\s+/g, ' ').trim();
}

// One utterance per sentence: the phone pauses naturally between them.
export function phrases(text) {
  return speakable(text).split(/(?<=[.?!:])\s+(?=\S)/).map((p) => p.trim()).filter((p) => /[a-z0-9]/i.test(p));
}

function done(u) {
  forget(u);
  talking = Math.max(0, talking - 1);
  if (!talking && duck) duck(false);
}

function queue(parts, my, retried) {
  const s = window.speechSynthesis;
  if (!voice) pickVoice();
  let begun = false;
  talking = 0;
  for (const p of parts) {
    const u = new window.SpeechSynthesisUtterance(p);
    if (voice) u.voice = voice;
    u.lang = voice ? voice.lang : 'en-US';
    u.rate = rate;
    u.pitch = 1.1;
    u.volume = volume;
    u.onstart = () => { begun = true; started = true; };
    u.onend = u.onerror = () => done(u);
    live.push(u);
    talking++;
    s.speak(u);
  }
  if (talking && duck) duck(true);
  // never heard a word of it: try once more with the phone's default voice, then tell the card
  setTimeout(() => {
    if (my !== gen || begun) return;
    if (!retried) {
      plainVoice = true;
      voice = null;
      try { s.cancel(); } catch { /* ignore */ }
      setTimeout(() => { if (my === gen) { try { s.resume(); queue(parts, my, true); } catch { /* ignore */ } } }, 90);
    } else {
      talking = 0;
      if (duck) duck(false);
      if (trouble) trouble(parts.join(' '));
    }
  }, 1600);
  // iOS sometimes never fires onend: never leave the music ducked for long
  const n = talking;
  setTimeout(() => { if (my === gen && talking === n && talking) { talking = 0; if (duck) duck(false); } }, 1500 + 900 * parts.join(' ').split(/\s+/).length / rate);
}

export function say(text) {
  if (!text || !speechOn()) return;
  const my = ++gen;
  const parts = phrases(text);
  if (!parts.length) return;
  const plans = clipVoiceReady() ? planLine(parts) : null;
  if (plans) {
    stopDevice();
    talking = 1;
    if (duck) duck(true);
    playLine(plans, {
      volume, slow: rate < RATES.normal, current: () => my === gen,
      onStart: () => { started = true; },
      onEnd: () => { if (my === gen) { talking = 0; if (duck) duck(false); } },
    }).then((ok) => { if (!ok && my === gen) { talking = 0; deviceSay(parts, my); } });
    return;
  }
  deviceSay(parts, my);
}

function stopDevice() {
  try { if (canSpeak()) { const s = window.speechSynthesis; if (s.speaking || s.pending) s.cancel(); } } catch { /* ignore */ }
}

function deviceSay(parts, my) {
  if (!canSpeak()) { if (duck) duck(false); if (trouble) trouble(parts.join(' ')); return; }
  try {
    const s = window.speechSynthesis;
    s.resume(); // a voice left paused (app sent to the background) stays silent until resumed
    if (s.speaking || s.pending) {
      // Safari drops a speak() made straight after cancel(): give it a moment
      s.cancel();
      setTimeout(() => { if (my === gen) queue(parts, my, false); }, 90);
    } else queue(parts, my, false);
  } catch { /* ignore */ }
}

export function stopSpeech() {
  gen++;
  stopClips();
  try { if (canSpeak()) window.speechSynthesis.cancel(); } catch { /* ignore */ }
  if (talking && duck) duck(false);
  talking = 0;
}
