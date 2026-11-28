// Emma, the game's recorded narrator (Kokoro "bf_emma", picked by Matt Nov 28).
// Every kid-facing line and question is a clip in public/voice/emma/ (tools/voice_build.py).
// Questions with many number combinations are joined from recorded pieces at play time
// (audio/voice-key.js planPhrase). A line with any phrase that has no clip is not played here:
// speech.js then reads the whole line with the phone's voice, so one line never mixes voices.
// Clips are fetched only when a line needs them and kept in a small cache, so nothing heavy
// loads up front.
import { planPhrase } from './voice-key.js';

const BASE = 'voice/emma/';
const KEEP = 160; // decoded clips kept in memory (about 2 MB)
let engine = null; // the game's Audio (audio.js): its AudioContext and master volume
let manifest = null;
let loading = null;
const buffers = new Map(); // manifest key → Promise<AudioBuffer>, oldest first
let playing = []; // sources of the line now playing
let lineGain = null;

export function useEngine(audio) { engine = audio; }
export const clipVoicePossible = () => typeof window !== 'undefined' && !!(window.AudioContext || window.webkitAudioContext);

export function loadVoice() {
  if (!loading) {
    loading = (typeof fetch === 'function' ? fetch(BASE + 'manifest.json') : Promise.reject(new Error('no fetch')))
      .then((r) => (r.ok ? r.json() : null))
      .then((m) => { manifest = m && m.clips ? m : null; return manifest; })
      .catch(() => null);
  }
  return loading;
}

// Ready to speak right now: clips listed, and the game's audio running (iOS starts it on a tap).
export const clipVoiceReady = () => !!(manifest && engine && engine.ctx && engine.ctx.state === 'running');

// parts: phrases(text) from speech.js. Returns one key list per phrase, or null if any phrase is missing.
export function planLine(parts) {
  if (!manifest) return null;
  const has = (k) => Object.prototype.hasOwnProperty.call(manifest.clips, k);
  const plans = parts.map((p) => planPhrase(p, has));
  return plans.every((p) => p && p.length) ? plans : null;
}

function clip(key) {
  let p = buffers.get(key);
  if (p) { buffers.delete(key); buffers.set(key, p); return p; } // most recently used goes last
  const ctx = engine.ctx;
  p = fetch(`${BASE}c/${manifest.clips[key]}.mp3`)
    .then((r) => { if (!r.ok) throw new Error(r.status); return r.arrayBuffer(); })
    .then((ab) => new Promise((ok, bad) => { const q = ctx.decodeAudioData(ab, ok, bad); if (q && q.then) q.then(ok, bad); }));
  p.catch(() => buffers.delete(key));
  buffers.set(key, p);
  while (buffers.size > KEEP) buffers.delete(buffers.keys().next().value);
  return p;
}

// Fetch a few lines ahead of time (cheers, battle calls), quietly.
export function warm(lines, phrasesOf) {
  if (!manifest || !engine || !engine.ctx) return;
  for (const line of lines) {
    const plans = planLine(phrasesOf(line));
    if (plans) for (const k of plans.flat()) clip(k).catch(() => {});
  }
}

export function stopClips() {
  const now = engine && engine.ctx ? engine.ctx.currentTime : 0;
  for (const s of playing) { try { s.onended = null; s.stop(now); } catch { /* already stopped */ } }
  playing = [];
  if (lineGain) { try { lineGain.disconnect(); } catch { /* ignore */ } lineGain = null; }
}

// Play a planned line. Resolves true once it has started, false if the clips could not be had
// in time (the caller falls back to the phone's voice). onEnd runs when the last clip finishes.
export async function playLine(plans, { volume = 1, slow = false, current = () => true, onStart, onEnd } = {}) {
  if (!clipVoiceReady()) return false;
  const ctx = engine.ctx;
  let bufs;
  try {
    const all = Promise.all(plans.map((keys) => Promise.all(keys.map(clip))));
    bufs = await Promise.race([all, new Promise((_, bad) => setTimeout(() => bad(new Error('slow')), 2500))]);
  } catch {
    return false;
  }
  if (!current() || ctx.state !== 'running') return current() ? false : true;
  stopClips();
  const g = ctx.createGain();
  g.gain.value = Math.max(0, Math.min(1, volume)) * 1.1;
  g.connect(engine.master || ctx.destination);
  lineGain = g;
  const rate = slow ? 0.93 : 1;
  const gapPhrase = slow ? 0.42 : 0.26; // a breath between sentences, longer when "Voice speed" is slow
  const gapPiece = slow ? 0.07 : 0.025; // pieces of one sentence run on, with a hair of space
  let t = ctx.currentTime + 0.04;
  const srcs = [];
  bufs.forEach((phrase, i) => {
    if (i) t += gapPhrase;
    phrase.forEach((buf, j) => {
      if (j) t += gapPiece;
      const s = ctx.createBufferSource();
      s.buffer = buf;
      s.playbackRate.value = rate;
      s.connect(g);
      s.start(t);
      srcs.push(s);
      t += buf.duration / rate;
    });
  });
  playing = srcs;
  const last = srcs[srcs.length - 1];
  if (last) last.onended = () => { if (playing === srcs) { playing = []; if (onEnd) onEnd(); } };
  if (onStart) onStart();
  return true;
}
