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
  shieldUp: [{ file: 'shield-up', gain: 0.7 }],
  dizzy: [{ file: 'dizzy', gain: 0.7 }],
};

// Character move sounds, second pass (Nov 29): each toy's special move, its finishing hit and its own move
// sounds, designed in layers by tools/sfx_moves.py with each toy's own instruments from the GeneralUser GS
// SoundFont (docs/ASSET_RIGHTS.md 3h). These load per fighter when a battle or the gallery shows that toy
// (FIGHTER_SOUNDS), so a phone only decodes the two fighters it needs, all before the first move.
// Every file is mastered to a loudness target, so the gains below are set by kind, not by ear per file:
// specials 0.75, finishing hits 0.67, hits 0.56, other moves 0.67, voices 0.75, small cues 0.7.
// files lists takes: a different one plays each time (never the same twice in a row). jitter is a small
// random pitch change, kept tiny on the specials so their instruments stay in tune with the music.
// duck dips the music for that many seconds so the special cuts through. Every move sound also varies
// its level by up to 1 dB (audio.js), so nothing sounds copied.
const SP = { gain: 0.75, jitter: 0.012 };
const FIN = { gain: 0.67, jitter: 0.01, duck: 1.6 };
const HIT = { gain: 0.56, jitter: 0.04 };
const MOVE = { gain: 0.67, jitter: 0.03 };
const VOX = { gain: 0.75, jitter: 0.03 };
const takes = (name) => [name, `${name}-b`, `${name}-c`];
export const MOVE_SAMPLES = {
  // Battle Rex: brass and taiko in a big hall
  rexRoar: [{ file: 'rex-roar', ...SP, duck: 1.6 }],
  rexCannon: [{ file: 'rex-cannon', ...SP, duck: 1.4 }],
  rexFinish: [{ file: 'rex-finish', ...FIN }],
  // Spooky Tree: celesta, pizzicato and bassoon in the woods
  hauntedForest: [{ file: 'haunted-forest', ...SP, duck: 2.2 }],
  treeFinish: [{ file: 'tree-finish', ...FIN }],
  // Rockfish: harp and horns by the sea
  tidalRage: [{ file: 'tidal-rage', ...SP, duck: 2.6 }],
  splash: [{ file: 'splash', ...HIT }],
  splashSmall: [{ files: takes('splash-small'), ...HIT, gain: 0.45 }],
  rockfishFinish: [{ file: 'rockfish-finish', ...FIN }],
  // Young Arthur: trumpets, choir and bells in a castle
  stoneRumble: [{ file: 'stone-rumble', ...SP, duck: 2.0 }],
  swordDraw: [{ file: 'sword-draw', ...SP, duck: 2.2 }],
  arthurFinish: [{ file: 'arthur-finish', ...FIN }],
  // Wicked Wanda: celesta, clarinet and harp magic
  potionStorm: [{ file: 'potion-storm', ...SP, duck: 1.8 }],
  glassPop: [{ files: takes('glass-pop'), ...HIT }],
  witchFinish: [{ file: 'witch-finish', ...FIN }],
  // Czernobog: low brass, choir and a storm sky (dramatic, never scary)
  midnightStorm: [{ file: 'midnight-storm', ...SP, duck: 2.6 }],
  nightwingFinish: [{ file: 'nightwing-finish', ...FIN, duck: 2.0 }],
  // Remy Roo: boxing bell, xylophone and brass stabs
  powerPaws: [{ file: 'power-paws', ...SP, duck: 1.4 }],
  pawStamp: [{ files: takes('paw-stamp'), ...HIT }],
  rooFinish: [{ file: 'roo-finish', ...FIN }],
  // William Bassford: his own tune on a toy speaker, kalimba and music box
  freshBatteries: [{ file: 'fresh-batteries', ...SP, duck: 2.0 }],
  plaqueSwing: [{ file: 'plaque-swing', ...MOVE }],
  bassFinish: [{ file: 'bass-finish', ...FIN }],
  // Capt'n Crookhook: accordion, tuba and timpani cannons at sea
  hookShing: [{ file: 'hook-shing', ...MOVE }],
  squawk: [{ file: 'squawk', ...VOX }],
  barrelClonk: [{ file: 'barrel-clonk', ...MOVE }],
  cannonShot: [{ files: takes('cannon-shot'), ...HIT, duck: 1.0 }],
  crookhookFinish: [{ file: 'crookhook-finish', ...FIN }],
  // Jack-Knife: music box, bassoon and pizzicato
  boneRattle: [{ file: 'bone-rattle', ...MOVE }],
  giggle: [{ file: 'giggle', ...VOX }],
  pumpkinThonk: [{ files: takes('pumpkin-thonk'), ...HIT }],
  snikt: [{ file: 'snikt', ...MOVE }],
  slideWhistle: [{ file: 'slide-whistle', ...MOVE, duck: 1.2 }],
  jackknifeFinish: [{ file: 'jackknife-finish', ...FIN }],
  // Big Bad Wolfgang: tuba, bassoon and French horn in the woods
  sniff: [{ file: 'sniff', ...VOX, gain: 0.7 }],
  pawThud: [{ file: 'paw-thud', ...HIT }],
  howl: [{ file: 'howl', ...VOX }],
  baa: [{ file: 'baa', ...VOX }],
  huffPuff: [{ file: 'huff-puff', ...SP, duck: 2.4 }],
  wolfgangFinish: [{ file: 'wolfgang-finish', ...FIN }],
  // Commander Payne: synth brass on a starship (a crackling plasma sweep, never a beam-sword hum; no breathing)
  halberdHum: [{ file: 'plasma-sweep', ...MOVE }],
  gravityVwoom: [{ file: 'gravity-vwoom', ...MOVE }],
  shieldZap: [{ file: 'shield-zap', ...MOVE }],
  orbitalStrike: [{ file: 'orbital-strike', ...SP, duck: 2.2 }],
  servoStep: [{ file: 'servo-step', ...HIT }],
  payneFinish: [{ file: 'payne-finish', ...FIN }],
  // the minions' specials, each drawn from its leader's sound
  babyRoar: [{ file: 'baby-roar', ...VOX }],
  leafSwirl: [{ file: 'leaf-swirl', ...MOVE }],
  toyTrumpet: [{ file: 'toy-trumpet', ...MOVE }],
  ribbit: [{ file: 'ribbit', ...VOX }],
  impJig: [{ file: 'imp-jig', ...MOVE }],
  nutStash: [{ file: 'nut-stash', ...MOVE }],
  crabClack: [{ file: 'crab-clack', ...MOVE }],
};

// Each toy's finishing hit, played with the KA-BOOM word at the end of its special (game/director.js
// finishSpecial). Until the file has loaded the shared boom plays instead (FALLBACK_SAMPLE).
export const SPECIAL_FINISH = {
  rexCannon: 'rexFinish', hauntedForest: 'treeFinish', tidalRage: 'rockfishFinish', swordInStone: 'arthurFinish',
  potionStorm: 'witchFinish', midnightStorm: 'nightwingFinish', powerPaws: 'rooFinish', encore: 'bassFinish',
  cannonBroadside: 'crookhookFinish', pumpkinBarrage: 'jackknifeFinish', huffAndPuff: 'wolfgangFinish', orbitalStrike: 'payneFinish',
};
export const FALLBACK_SAMPLE = Object.fromEntries(Object.values(SPECIAL_FINISH).map((n) => [n, 'boom']));

// Which move sounds each fighter can make (heroes and minions). Loaded when that fighter appears.
export const FIGHTER_SOUNDS = {
  rex: ['rexRoar', 'rexCannon', 'rexFinish'],
  tree: ['hauntedForest', 'treeFinish'],
  rockfish: ['tidalRage', 'splash', 'splashSmall', 'rockfishFinish'],
  arthur: ['stoneRumble', 'swordDraw', 'arthurFinish'],
  witch: ['potionStorm', 'glassPop', 'witchFinish'],
  nightwing: ['midnightStorm', 'nightwingFinish'],
  roo: ['powerPaws', 'pawStamp', 'rooFinish'],
  bass: ['freshBatteries', 'plaqueSwing', 'bassFinish'],
  crookhook: ['hookShing', 'squawk', 'barrelClonk', 'cannonShot', 'splash', 'crookhookFinish'],
  jackknife: ['boneRattle', 'giggle', 'pumpkinThonk', 'snikt', 'slideWhistle', 'jackknifeFinish'],
  wolfgang: ['sniff', 'pawThud', 'howl', 'baa', 'huffPuff', 'wolfgangFinish'],
  payne: ['halberdHum', 'gravityVwoom', 'shieldZap', 'orbitalStrike', 'servoStep', 'payneFinish'],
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
