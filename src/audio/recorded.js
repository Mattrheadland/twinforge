// Recorded audio (Nov 28): which game sounds and music tracks have a recorded file, and how to play it.
// The synthesized versions in audio.js stay as the fallback (file missing, slow network, ?synth in the address).
// Music: public/music/<track>.mp3, made by tools/music_render.mjs from the tunes in music.js, played
// on sampled instruments. The loop length comes from the tune itself (loopSeconds), so the loop is seamless.
export const loopSeconds = (tr) => (tr.length * 60) / tr.bpm / ((tr.grid || 8) / 4);

export const MUSIC = {
  "battle": { file: 'music/battle.mp3' },
  "boss": { file: 'music/boss.mp3' },
  "title": { file: 'music/title.mp3' },
  "board": { file: 'music/board.mp3' },
  "victory": { file: 'music/victory.mp3', loop: false },
  "nap": { file: 'music/nap.mp3', loop: false },
  "czernobog": { file: 'music/czernobog.mp3' },
  "battle-castle": { file: 'music/battle-castle.mp3' },
  "battle-fishing-pier": { file: 'music/battle-fishing-pier.mp3' },
  "battle-bog-shack": { file: 'music/battle-bog-shack.mp3' },
  "battle-haunted-forest": { file: 'music/battle-haunted-forest.mp3' },
  "battle-skull-cove": { file: 'music/battle-skull-cove.mp3' },
  "battle-pumpkin-patch": { file: 'music/battle-pumpkin-patch.mp3' },
  "battle-grandmas-woods": { file: 'music/battle-grandmas-woods.mp3' },
  "battle-star-bridge": { file: 'music/battle-star-bridge.mp3' },
};

// Sound effects: public/sfx/<file>.mp3, designed in layers by tools/sfx_design.py (sources and
// licences in docs/ASSET_RIGHTS.md). Each game sound plays one or more layers. gain is per layer;
// files lists round-robin takes (one is picked each time, so repeated hits don't sound copied);
// rate jitter adds a little more variety; byArg lets a sound rise with its argument (the count
// goes up the scale, each star rings higher).
export const SAMPLES = {
  tap: [{ file: 'press', gain: 0.8 }],
  select: [{ file: 'select', gain: 0.6 }],
  whoosh: [{ file: 'whoosh', gain: 0.52, jitter: 0.08 }],
  whooshBig: [{ file: 'whoosh-big', gain: 0.62, jitter: 0.04 }],
  hit: [{ files: ['hit-1', 'hit-2', 'hit-3'], gain: 0.84, jitter: 0.04 }],
  bigHit: [{ file: 'impact', gain: 1.0, jitter: 0.03 }, { file: 'whoosh', gain: 0.3, rate: 0.8 }],
  softHit: [{ files: ['hit-1', 'hit-2', 'hit-3'], gain: 0.5, rate: 1.12, jitter: 0.04 }],
  boom: [{ file: 'boom', gain: 1.0 }, { file: 'impact', gain: 0.45, rate: 0.85 }],
  land: [{ file: 'land', gain: 0.73, jitter: 0.04 }],
  powerUp: [{ file: 'level-up', gain: 0.65 }],
  star: [{ file: 'gem', gain: 0.37, byArg: 0.12 }],
  coin: [{ file: 'coin', gain: 0.34 }],
  correct: [{ file: 'success', gain: 0.73 }],
  supportCorrect: [{ file: 'reward', gain: 0.53 }],
  tryAgain: [{ file: 'retry', gain: 0.28 }],
  ready: [{ file: 'start', gain: 0.86 }],
  warn: [{ file: 'warning', gain: 0.56 }],
  count: [{ file: 'step', gain: 1.0, byArg: 0.059 }],
  perfect: [{ file: 'streak', gain: 0.66 }],
  charge: [{ file: 'charge', gain: 0.45 }],
  jump: [{ file: 'jump', gain: 0.55, jitter: 0.05 }],
  fall: [{ file: 'fall', gain: 0.6 }],
  block: [{ file: 'block', gain: 1.0, jitter: 0.03 }],
  pop: [{ file: 'pop', gain: 0.49, jitter: 0.08 }],
  turn: [{ file: 'turn', gain: 0.42 }],
  foeTurn: [{ file: 'foe-turn', gain: 0.41 }],
  thunder: [{ file: 'thunder', gain: 0.68 }],
  cheer: [{ file: 'cheer', gain: 0.75 }],
  ooh: [{ file: 'ooh', gain: 0.6 }],
};

// Every file a sound effect can use (for loading and for the sound-check page).
export const sampleFiles = () => new Set(Object.values(SAMPLES).flat().flatMap((l) => l.files || [l.file]));
