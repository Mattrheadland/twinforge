// Named standard attacks for the answer-is-the-attack fight (docs/decisions/007-answer-is-the-attack.md).
// Every toy has three named standard attacks. The first is its own power move from
// characters.js; the next two are new. Matt asked for attack names on screen and more than
// one standard attack per character (Nov 28).
//
// Which one fires: the Attack button climbs with the combo. A first-try answer after a miss
// (or the first attack of the fight) is attack 1, the next first-try answer in a row is
// attack 2, and the third and on is attack 3, the toy's finisher. The toy always plays the
// attack the button showed when pressed; a second try then drops the button back to attack 1. Damage is unchanged (the combo multiplier in logic/battle.js already rewards the
// streak), so the sim bands and the learning-off fairness check are untouched.
// With questions off there is no streak, so each Attack plays the next of the three in turn.
// As the foe, a toy cycles through its three in order.
//
// Fields (as in characters.js): name, icon (ui/icons.js), color, anim ('lunge' | 'shot' |
//   'ground' or a toy's own), dash, shots, lob.
//   sig   the attack's own 3D look as it lands (render3d/strike-fx.js signature):
//         'bite' 'slash' 'quake' 'spikes' 'nova' 'rain' 'spiral'. None: the plain crystal hit.
//   n     slash only: how many cuts.
// The live game (no strike flag) never reads this file.

const A = (name, icon, color, anim, more = {}) => ({ slot: 'power', name, icon, color, anim, ...more });

export const STRIKE_MOVES = {
  // the roster
  rex: { first: { sig: 'bite' }, more: [
    A('Stomp Quake', 'stone', '#FF7A1A', 'ground', { sig: 'quake' }),
    A('Dino Dash', 'charge', '#D7263D', 'lunge', { dash: true, sig: 'nova' }),
  ] },
  tree: { first: { sig: 'spikes' }, more: [
    A('Thorn Volley', 'branch', '#FF8A1F', 'shot', { shots: 3, sig: 'slash', n: 3 }),
    A('Lantern Glare', 'fire', '#FF8A1F', 'shot', { sig: 'nova' }),
  ] },
  rockfish: { first: {}, more: [
    A('Riptide Hook', 'wave', '#33AFE4', 'lunge', { sig: 'spiral' }),
    A('Depth Charge', 'ball', '#4EA8DE', 'shot', { lob: true, sig: 'quake' }),
  ] },
  arthur: { first: { sig: 'slash' }, more: [
    A('Shield Bash', 'shield', '#A9B4C8', 'lunge', { sig: 'nova' }),
    A('Starfall Strike', 'star', '#FFC914', 'lunge', { dash: true, sig: 'rain' }),
  ] },
  witch: { first: { sig: 'quake' }, more: [
    A('Broom Swoop', 'broom', '#A777E0', 'lunge', { dash: true, sig: 'slash' }),
    A('Hex Swirl', 'potion', '#5CE07A', 'shot', { sig: 'spiral' }),
  ] },
  nightwing: { first: { sig: 'spiral' }, more: [
    A('Shadow Dive', 'wings', '#8A5CD8', 'lunge', { dash: true, sig: 'slash' }),
    A('Ember Rain', 'flames', '#FF7A1A', 'shot', { lob: true, sig: 'rain' }),
  ] },
  roo: { first: {}, more: [
    A('Pounce', 'paw', '#C9822E', 'lunge', { dash: true, sig: 'quake' }),
    A('Tail Spin', 'tail', '#FFC914', 'lunge', { sig: 'spiral' }),
  ] },
  bass: { first: {}, more: [
    A('Flip Flop Splash', 'fin', '#33AFE4', 'lunge', { sig: 'quake' }),
    A('Bass Drop', 'notes', '#FFC914', 'shot', { lob: true, sig: 'nova' }),
  ] },
  crookhook: { first: {}, more: [
    A('Anchor Drop', 'ball', '#8E9AAE', 'shot', { lob: true, sig: 'quake' }),
    A('Cutlass Twirl', 'sword', '#FFC914', 'lunge', { dash: true, sig: 'slash', n: 3 }),
  ] },
  jackknife: { first: {}, more: [
    A('Scarecrow Spin', 'gust', '#FFB21A', 'lunge', { sig: 'spiral' }),
    A("Jack-o'-Blast", 'flame', '#FF7A1A', 'shot', { sig: 'nova' }),
  ] },
  wolfgang: { first: {}, more: [
    A('Moon Pounce', 'moon', '#FFD84A', 'lunge', { dash: true, sig: 'slash' }),
    A('Thunder Paws', 'paw', '#B9D8FF', 'ground', { sig: 'quake' }),
  ] },
  payne: { first: {}, more: [
    A('Plasma Volley', 'spark', '#4EE8FF', 'shot', { shots: 3, sig: 'spiral' }),
    A('Meteor Call', 'star', '#B98CFF', 'ground', { sig: 'rain' }),
  ] },
  // the minions (foes on the campaign map)
  rexlet: { first: {}, more: [
    A('Little Stomp', 'stone', '#FF7A1A', 'ground', { sig: 'quake' }),
    A('Head Bonk', 'fist', '#D7263D', 'lunge', { dash: true, sig: 'nova' }),
  ] },
  sprout: { first: { sig: 'spikes' }, more: [
    A('Seed Spit', 'ball', '#8BC34A', 'shot', { shots: 2 }),
    A('Leaf Whirl', 'gust', '#5CE07A', 'lunge', { sig: 'spiral' }),
  ] },
  minnow: { first: {}, more: [
    A('Splash Hop', 'fin', '#33AFE4', 'lunge', { dash: true, sig: 'quake' }),
    A('Bubble Ring', 'wave', '#9FD8FF', 'shot', { sig: 'spiral' }),
  ] },
  squire: { first: { sig: 'slash' }, more: [
    A('Pot-Lid Bash', 'shield', '#A9B4C8', 'lunge', { sig: 'nova' }),
    A('Spring Bounce', 'charge', '#FFC914', 'ground', { sig: 'quake' }),
  ] },
  frog: { first: { sig: 'quake' }, more: [
    A('Lily Leap', 'zoom', '#5CE07A', 'lunge', { dash: true, sig: 'quake' }),
    A('Firefly Swarm', 'spark', '#FFE45C', 'shot', { shots: 3, sig: 'spiral' }),
  ] },
  imp: { first: {}, more: [
    A('Sneaky Swipe', 'claw', '#B98CFF', 'lunge', { dash: true, sig: 'slash' }),
    A('Gloom Rain', 'ghost', '#8A5CD8', 'shot', { lob: true, sig: 'rain' }),
  ] },
  bones: { first: {}, more: [
    A('Bone Boomerang', 'roll', '#E6D8FF', 'shot', { sig: 'spiral' }),
    A('Grave Rumble', 'stone', '#B98CFF', 'ground', { sig: 'quake' }),
  ] },
  squirrel: { first: {}, more: [
    A('Nut Barrage', 'ball', '#C9822E', 'shot', { shots: 3, sig: 'rain' }),
    A('Cheek Puff Pounce', 'zoom', '#FFC914', 'lunge', { dash: true, sig: 'nova' }),
  ] },
  crab: { first: {}, more: [
    A('Side Scuttle', 'claw', '#FF6B4A', 'lunge', { dash: true, sig: 'slash' }),
    A('Sand Burrow', 'stone', '#E0B95A', 'ground', { sig: 'quake' }),
  ] },
};

const cache = new Map();

// A toy's three named standard attacks, first one being its own power move.
export function strikeSet(def) {
  if (!def) return [];
  if (cache.has(def)) return cache.get(def);
  const own = def.moves.find((m) => m.slot === 'power');
  const s = STRIKE_MOVES[def.id];
  const set = own ? [{ ...own, ...(s?.first || {}) }] : [];
  for (const m of s?.more || []) set.push({ id: `${def.id}-${m.name.toLowerCase().replace(/[^a-z]+/g, '-')}`, ...m });
  cache.set(def, set);
  return set;
}

// Which of the three the hero's Attack fires, from its first-try streak.
//   upcoming: before the answer (streak = first-try answers in a row so far)
//   landed:   after the hit (streak already counts this one; 0 = a second try)
export function strikeStep(streak, landed = false) {
  const n = landed ? (streak > 0 ? streak - 1 : 0) : streak || 0;
  return Math.min(Math.max(n, 0), 2);
}
