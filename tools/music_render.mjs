// Plays each world's theme (src/audio/music.js) on sampled instruments and saves loopable
// audio for the game: node tools/music_render.mjs <GeneralUser.sf2> <out dir> [track names, default all]
// Needs spessasynth_core (Apache 2.0) installed next to this repo, not in package.json:
//   npm i --no-save --ignore-scripts spessasynth_core@4.4.5 generaluser@1.47.1
// The tunes are the game's own (Matt's brief, Oct 15); only the instruments change. Each loop
// is rendered with its reverb tail folded back onto the start, so it repeats without a seam.
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { TRACKS } from '../src/audio/music.js';
import { loopSeconds } from '../src/audio/recorded.js';

const [sf2, outDir, ...only] = process.argv.slice(2);
const { BasicMIDI, SoundBankLoader, SpessaSynthProcessor, SpessaSynthSequencer } = await import('spessasynth_core');

// General MIDI programs (0-based) for each synth voice, per track. ROCK is the default band.
const ROCK = { supersaw: 30, lead: 81, pluck: 27, bass: 34, sub: 38, pad: 48, brass: 61, bell: 9 };
const STYLE = {
  battle: { ...ROCK, kit: 16 },
  boss: { ...ROCK, pad: 49, kit: 16 },
  title: { supersaw: 48, lead: 73, pluck: 46, bass: 33, sub: 38, pad: 49, brass: 61, bell: 9, kit: 0 },
  board: { supersaw: 25, lead: 73, pluck: 46, bass: 33, sub: 38, pad: 48, brass: 60, bell: 9, kit: 0 },
  minigame: { supersaw: 25, lead: 12, pluck: 45, bass: 58, sub: 38, pad: 48, brass: 56, bell: 9, kit: 0 },
  victory: { supersaw: 56, lead: 56, pluck: 46, bass: 33, sub: 38, pad: 48, brass: 61, bell: 9, kit: 0 },
  nap: { supersaw: 48, lead: 73, pluck: 46, bass: 33, sub: 33, pad: 89, brass: 61, bell: 10, kit: 0 },
  czernobog: { supersaw: 48, lead: 42, pluck: 45, bass: 42, sub: 43, pad: 44, brass: 57, bell: 14, kit: 48 },
  'battle-castle': { supersaw: 48, lead: 56, pluck: 46, bass: 33, sub: 38, pad: 48, brass: 61, bell: 9, kit: 48 },
  'battle-fishing-pier': { supersaw: 62, lead: 26, pluck: 27, bass: 36, sub: 38, pad: 48, brass: 61, bell: 11, kit: 0 },
  'battle-bog-shack': { supersaw: 22, lead: 22, pluck: 105, bass: 33, sub: 33, pad: 48, brass: 61, bell: 11, kit: 0 },
  'battle-haunted-forest': { supersaw: 81, lead: 81, pluck: 45, bass: 38, sub: 38, pad: 19, brass: 61, bell: 8, kit: 16 },
  'battle-skull-cove': { supersaw: 30, lead: 81, pluck: 21, bass: 34, sub: 38, pad: 48, brass: 61, bell: 9, kit: 16 },
  'battle-pumpkin-patch': { supersaw: 27, lead: 30, pluck: 27, bass: 32, sub: 32, pad: 48, brass: 61, bell: 8, kit: 0 },
  'battle-grandmas-woods': { supersaw: 25, lead: 25, pluck: 25, bass: 33, sub: 33, pad: 48, brass: 60, bell: 10, kit: 0 },
  'battle-star-bridge': { supersaw: 81, lead: 81, pluck: 45, bass: 38, sub: 38, pad: 89, brass: 62, bell: 9, kit: 25 },
};
const VEL = { supersaw: 100, lead: 92, pluck: 92, bass: 104, sub: 90, pad: 66, brass: 96, bell: 84 };
const DRUM = { k: [36, 116], s: [38, 104], c: [39, 92], h: [42, 66], o: [46, 78], r: [49, 100], t: [45, 100] };
const NOTE = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const midiNum = (n) => { const m = /^([A-G])(#|b)?(\d)$/.exec(n); return m ? 12 * (+m[3] + 1) + NOTE[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0) : 0; };


// ---- a tiny type-1 MIDI writer ----
const vlq = (n) => { const b = [n & 0x7f]; while ((n >>= 7)) b.unshift((n & 0x7f) | 0x80); return b; };
function track(events) { // events: [tick, bytes[]]
  events.sort((a, b) => a[0] - b[0] || (a[2] ?? 0) - (b[2] ?? 0));
  const out = []; let t = 0;
  for (const [tick, bytes] of events) { out.push(...vlq(tick - t), ...bytes); t = tick; }
  out.push(0, 0xff, 0x2f, 0);
  return [0x4d, 0x54, 0x72, 0x6b, (out.length >>> 24) & 255, (out.length >>> 16) & 255, (out.length >>> 8) & 255, out.length & 255, ...out];
}

function toMidi(name, tr, loops) {
  const style = STYLE[name] || { ...ROCK, kit: 0 };
  const PPQ = 480, STEP = (PPQ * 4) / (tr.grid || 8), L = tr.length; // grid 16 = sixteenth notes, as audio.js plays them
  const tempo = Math.round(60e6 / tr.bpm);
  const tracks = [track([[0, [0xff, 0x51, 3, (tempo >> 16) & 255, (tempo >> 8) & 255, tempo & 255]]])];
  const hasBass = tr.parts.some((p) => p.inst === 'bass');
  let ch = 0;
  for (const part of tr.parts) {
    if (part.kind === 'riser') continue;
    if (part.inst === 'sub' && hasBass) continue; // the sampled bass already sits low
    const drum = part.kind === 'drum';
    const c = drum ? 9 : ch++ === 9 ? ch++ : ch - 1;
    const ev = [];
    const prog = drum ? style.kit : style[part.inst] ?? 0;
    ev.push([0, [0xc0 | c, prog]], [0, [0xb0 | c, 7, drum ? 110 : 100]], [0, [0xb0 | c, 91, part.verb ? Math.min(90, 30 + part.verb * 90) : 34]], [0, [0xb0 | c, 93, part.inst === 'pad' ? 40 : 10]]);
    ev.push([0, [0xb0 | c, 10, { pad: 52, pluck: 80, bell: 76, brass: 50, lead: 46 }[part.inst] ?? 64]]);
    for (let lp = 0; lp < loops; lp++) {
      for (let i = 0; i < L; i++) {
        const note = part.notes[i];
        if (note == null || note === '-' || note === '.') continue;
        let hold = 1;
        while (part.notes[(i + hold) % L] === '-' && hold < 32) hold++;
        const t0 = (lp * L + i) * STEP;
        if (drum) {
          for (const k of String(note)) { const d = DRUM[k]; if (d) ev.push([t0, [0x99, d[0], Math.round(d[1] * (part.gain ?? 1))], 1], [t0 + 60, [0x89, d[0], 0], 0]); }
          continue;
        }
        const dur = Math.max(30, Math.round(hold * STEP * (part.legato ?? 0.9)));
        for (const n of String(note).split('+')) {
          let m = midiNum(n); if (!m) continue;
          if (part.inst === 'sub') m += 12;
          ev.push([t0, [0x90 | c, m, VEL[part.inst] ?? 90], 1], [t0 + dur, [0x80 | c, m, 0], 0]);
        }
      }
    }
    tracks.push(track(ev));
  }
  const head = [0x4d, 0x54, 0x68, 0x64, 0, 0, 0, 6, 0, 1, 0, tracks.length, PPQ >> 8, PPQ & 255];
  return { bytes: Uint8Array.from([...head, ...tracks.flat()]), seconds: loopSeconds(tr) * loops };
}

const SR = 44100;
const bank = SoundBankLoader.fromArrayBuffer(fs.readFileSync(sf2).buffer);
fs.mkdirSync(outDir, { recursive: true });
const report = {};
for (const [name, tr] of Object.entries(TRACKS)) {
  if (only.length && !only.includes(name)) continue;
  const loop = tr.loop !== false;
  const { bytes, seconds } = toMidi(name, tr, loop ? 2 : 1);
  const synth = new SpessaSynthProcessor(SR, { eventsEnabled: false });
  synth.soundBankManager.addSoundBank(bank, 'main');
  await synth.ready;
  synth.setSystemParameter?.('autoAllocateVoices', true);
  const seq = new SpessaSynthSequencer(synth);
  seq.loadNewSongList([BasicMIDI.fromArrayBuffer(bytes.buffer)]);
  seq.play();
  const total = Math.ceil(SR * (seconds + 3));
  const Lc = new Float32Array(total), Rc = new Float32Array(total);
  for (let f = 0; f < total; f += 128) { seq.processTick(); synth.process(Lc, Rc, f, Math.min(128, total - f)); }
  // a loop: take the second pass (its start already carries the first pass's tail), so it repeats seamlessly
  const one = Math.round(SR * (loop ? seconds / 2 : seconds));
  const from = loop ? one : 0, len = loop ? one : Math.min(total, one + SR * 2.5);
  const raw = path.join(outDir, `${name}.f32`);
  const inter = new Float32Array(len * 2);
  for (let i = 0; i < len; i++) { inter[i * 2] = Lc[from + i]; inter[i * 2 + 1] = Rc[from + i]; }
  fs.writeFileSync(raw, Buffer.from(inter.buffer));
  const mp3 = path.join(outDir, `${name}.mp3`);
  execFileSync('ffmpeg', ['-loglevel', 'error', '-y', '-f', 'f32le', '-ar', String(SR), '-ac', '2', '-i', raw,
    '-af', 'loudnorm=I=-17:TP=-1.5:LRA=9', '-ar', String(SR), '-b:a', '112k', mp3]);
  fs.unlinkSync(raw);
  report[name] = { seconds: len / SR, loop, kb: Math.round(fs.statSync(mp3).size / 1024) };
  console.log(name, report[name]);
}
fs.writeFileSync(path.join(outDir, 'music.json'), JSON.stringify(report, null, 1));
