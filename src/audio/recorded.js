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
  // any toy raising its guard, and the dizzy stars (every fighter can use these, so they load with the rest)
  shieldUp: [{ file: 'shield-up', gain: 0.5 }],
  dizzy: [{ file: 'dizzy', gain: 0.55 }],
};

// Character move sounds: each toy's special move and its own move sounds, designed by
// tools/sfx_moves.py (own work, docs/ASSET_RIGHTS.md 3h). These load per fighter when a battle or the
// gallery shows that toy (FIGHTER_SOUNDS), so a phone only decodes the two fighters it needs.
// Several reuse the name of the synth sound they replace (giggle, howl, orbitalStrike...), so the
// recording wins and the synth stays as the fallback.
export const MOVE_SAMPLES = {
  // Battle Rex
  rexRoar: [{ file: 'rex-roar', gain: 0.8 }],
  rexCannon: [{ file: 'rex-cannon', gain: 0.95 }],
  // Spooky Tree
  hauntedForest: [{ file: 'haunted-forest', gain: 0.8 }],
  // Rockfish
  tidalRage: [{ file: 'tidal-rage', gain: 0.95 }],
  splash: [{ file: 'splash', gain: 0.75, jitter: 0.05 }],
  splashSmall: [{ file: 'splash', gain: 0.32, rate: 1.4, jitter: 0.1 }],
  // Young Arthur
  stoneRumble: [{ file: 'stone-rumble', gain: 0.8 }],
  swordDraw: [{ file: 'sword-draw', gain: 0.75 }],
  // Wicked Wanda
  potionStorm: [{ file: 'potion-storm', gain: 0.7 }],
  glassPop: [{ file: 'glass-pop', gain: 0.55, jitter: 0.08 }],
  // Czernobog
  midnightStorm: [{ file: 'midnight-storm', gain: 0.8 }],
  // Remy Roo
  powerPaws: [{ file: 'power-paws', gain: 0.75 }],
  pawStamp: [{ file: 'paw-stamp', gain: 0.55, jitter: 0.08 }],
  // William Bassford
  freshBatteries: [{ file: 'fresh-batteries', gain: 0.75 }],
  plaqueSwing: [{ file: 'plaque-swing', gain: 0.75 }],
  // Capt'n Crookhook
  hookShing: [{ file: 'hook-shing', gain: 0.65, jitter: 0.04 }],
  squawk: [{ file: 'squawk', gain: 0.6, jitter: 0.04 }],
  barrelClonk: [{ file: 'barrel-clonk', gain: 0.8 }],
  cannonShot: [{ file: 'cannon-shot', gain: 0.75, jitter: 0.05 }],
  // Jack-Knife
  boneRattle: [{ file: 'bone-rattle', gain: 0.6, jitter: 0.05 }],
  giggle: [{ file: 'giggle', gain: 0.7 }],
  pumpkinThonk: [{ file: 'pumpkin-thonk', gain: 0.85, jitter: 0.08 }],
  snikt: [{ file: 'snikt', gain: 0.7 }],
  slideWhistle: [{ file: 'slide-whistle', gain: 0.6 }],
  // Big Bad Wolfgang
  sniff: [{ file: 'sniff', gain: 0.7 }],
  pawThud: [{ file: 'paw-stamp', gain: 0.75, rate: 0.78, jitter: 0.05 }],
  howl: [{ file: 'howl', gain: 0.65 }],
  baa: [{ file: 'baa', gain: 0.65 }],
  huffPuff: [{ file: 'huff-puff', gain: 0.85 }],
  // Commander Payne (a crackling plasma sweep, never a beam-sword hum; no breathing)
  halberdHum: [{ file: 'plasma-sweep', gain: 0.6, jitter: 0.04 }],
  gravityVwoom: [{ file: 'gravity-vwoom', gain: 0.7 }],
  shieldZap: [{ file: 'shield-zap', gain: 0.65 }],
  orbitalStrike: [{ file: 'orbital-strike', gain: 0.95 }],
  servoStep: [{ file: 'servo-step', gain: 0.75, jitter: 0.04 }],
  // the minions' specials
  babyRoar: [{ file: 'rex-roar', gain: 0.5, rate: 1.7 }],
  leafSwirl: [{ file: 'leaf-swirl', gain: 0.65 }],
  toyTrumpet: [{ file: 'toy-trumpet', gain: 0.6 }],
  ribbit: [{ file: 'ribbit', gain: 0.75 }],
  impJig: [{ file: 'imp-jig', gain: 0.6 }],
  nutStash: [{ file: 'nut-stash', gain: 0.65 }],
  crabClack: [{ file: 'crab-clack', gain: 0.8 }],
};

// Which move sounds each fighter can make (heroes and minions). Loaded when that fighter appears.
export const FIGHTER_SOUNDS = {
  rex: ['rexRoar', 'rexCannon'],
  tree: ['hauntedForest'],
  rockfish: ['tidalRage', 'splash', 'splashSmall'],
  arthur: ['stoneRumble', 'swordDraw'],
  witch: ['potionStorm', 'glassPop'],
  nightwing: ['midnightStorm'],
  roo: ['powerPaws', 'pawStamp'],
  bass: ['freshBatteries', 'plaqueSwing'],
  crookhook: ['hookShing', 'squawk', 'barrelClonk', 'cannonShot', 'splash'],
  jackknife: ['boneRattle', 'giggle', 'pumpkinThonk', 'snikt', 'slideWhistle'],
  wolfgang: ['sniff', 'pawThud', 'howl', 'baa', 'huffPuff'],
  payne: ['halberdHum', 'gravityVwoom', 'shieldZap', 'orbitalStrike', 'servoStep'],
  rexlet: ['babyRoar'], sprout: ['leafSwirl'], minnow: ['splash'], squire: ['toyTrumpet'], frog: ['ribbit'],
  imp: ['impJig'], bones: ['boneRattle'], squirrel: ['nutStash'], crab: ['crabClack'],
};

const filesOf = (layers) => (layers || []).flatMap((l) => l.files || [l.file]);
// The layers for any sound name (core or move).
export const layersFor = (name) => SAMPLES[name] || MOVE_SAMPLES[name];
// The files that load after the first tap (core sounds only).
export const sampleFiles = () => new Set(Object.values(SAMPLES).flatMap(filesOf));
// The files one sound needs, and the files a set of fighters need.
export const filesForSound = (name) => filesOf(layersFor(name));
export const fighterFiles = (ids) => new Set(ids.flatMap((id) => (FIGHTER_SOUNDS[id] || []).flatMap(filesForSound)));
// Every sound-effect file (for the sound-check page and offline precaching).
export const allSampleFiles = () => new Set([...sampleFiles(), ...Object.values(MOVE_SAMPLES).flatMap(filesOf)]);
