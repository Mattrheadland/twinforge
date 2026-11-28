// Designer review quick wins (Nov 28 2026): the retro looks start off, learning off earns the same XP,
// and the speed readout's numbers are right.
import test from 'node:test';
import assert from 'node:assert/strict';
import { CHARACTERS as C } from '../src/data/characters.js';
import { PerfMeter, grade, short, BUDGET, SLOW_MS } from '../src/engine/perf-meter.js';
import { describeDevice } from '../src/engine/device-info.js';
import { xpForAnswer, XP } from '../src/logic/progression.js';
import { xpQualityFor, judgeRing, RING } from '../src/logic/skill-input.js';

const mem = new Map();
globalThis.window = {
  localStorage: {
    getItem: (k) => (mem.has(k) ? mem.get(k) : null),
    setItem: (k, v) => mem.set(k, String(v)),
    removeItem: (k) => mem.delete(k),
  },
};
const { SaveStore, defaultSave, migrate, LOOK_REV } = await import('../src/save.js');

// ---------- 1. scanlines and retro resolution off by default ----------
test('look: a new device starts with scanlines and retro resolution off', () => {
  const d = defaultSave();
  assert.equal(d.settings.tvLook, false);
  assert.equal(d.settings.pixelArt, false);
  assert.equal(d.settings.lookRev, LOOK_REV);
  mem.clear();
  const s = new SaveStore(C);
  assert.equal(s.data.settings.tvLook, false);
  assert.equal(s.data.settings.pixelArt, false);
});

test('look: a device saved before the change (both on, written into the save) switches both off once', () => {
  mem.clear();
  const old = migrate({ v: 1 }, C);
  old.settings.tvLook = true;
  old.settings.pixelArt = true;
  delete old.settings.lookRev;
  old.progress.stars = 17;
  mem.set('tbb.save', JSON.stringify(old));
  // the household index of an older build carries the look too
  mem.set('tbb.profiles', JSON.stringify({ v: 1, active: 0, profiles: [{ name: 'Player 1', avatar: 'tree', pathway: 'early' }, null, null], device: { music: 0.3, tvLook: true, pixelArt: true } }));
  const s = new SaveStore(C);
  assert.equal(s.data.settings.tvLook, false);
  assert.equal(s.data.settings.pixelArt, false);
  assert.equal(s.data.settings.music, 0.3, 'other household settings are kept');
  assert.equal(s.data.progress.stars, 17, 'progress is untouched');
  s.save();
  assert.equal(JSON.parse(mem.get('tbb.profiles')).device.lookRev, LOOK_REV);
});

test('look: a grown-up who turns them back on keeps that choice', () => {
  mem.clear();
  const s = new SaveStore(C);
  s.data.settings.tvLook = true;
  s.data.settings.pixelArt = true;
  s.save();
  const again = new SaveStore(C);
  assert.equal(again.data.settings.tvLook, true);
  assert.equal(again.data.settings.pixelArt, true);
});

// ---------- 2. learning off earns the same XP ----------
test('xp: every learning-off result earns the same XP as the matching answer, never zero', () => {
  for (const q of ['indep', 'hint', 'support', 'cheer']) {
    const xp = xpForAnswer(xpQualityFor(q));
    assert.ok(xp > 0, `${q} earns XP`);
  }
  assert.equal(xpForAnswer(xpQualityFor('indep')), XP.indep, 'spot-on timing = right first try');
  assert.equal(xpForAnswer(xpQualityFor('hint')), XP.hint);
  assert.equal(xpForAnswer(xpQualityFor('support')), XP.support, 'a missed ring = right with the answer shown');
  assert.equal(xpForAnswer(xpQualityFor('cheer')), XP.hint, 'the cheer tap = right on the second try');
  // a ring tapped spot on the beat is the top quality
  assert.equal(xpForAnswer(xpQualityFor(judgeRing(RING.beat))), XP.indep);
});

test('xp: the battle gives learning-off moves player and toy XP (both branches award both)', async () => {
  const fs = await import('node:fs');
  const src = fs.readFileSync(new URL('../src/game/battle-controller.js', import.meta.url), 'utf8');
  const off = src.slice(src.indexOf('} else if (learningFor(kind)) {'), src.indexOf('this.setPhase(PHASE.HERO_ANIM)'));
  assert.match(off, /awardXp\(/);
  assert.match(off, /awardToyXp\(/);
});

// ---------- 3. speed readout ----------
const feed = (m, ms, n) => { for (let i = 0; i < n; i++) m.add(ms); };

test('speed: a steady 60 fps phone reads SMOOTH', () => {
  const m = new PerfMeter();
  feed(m, 1000 / 60, 600);
  const s = m.stats();
  assert.equal(s.fps, 60);
  assert.equal(s.slow, 0);
  assert.equal(grade(s), 'good');
});

test('speed: hitches show as worst frame and slow share', () => {
  const m = new PerfMeter();
  feed(m, 1000 / 60, 570);
  feed(m, 80, 6);
  const s = m.stats();
  assert.equal(s.worst, 80);
  assert.ok(s.slow > 0.9 && s.slow < 1.2, `slow ${s.slow}%`);
  assert.equal(grade(s), 'ok', 'a few long frames drop it out of SMOOTH');
});

test('speed: under 30 fps reads SLOW, an even 30 reads OK', () => {
  const slow = new PerfMeter();
  feed(slow, 45, 200);
  assert.equal(grade(slow.stats()), 'slow');
  const even30 = new PerfMeter();
  feed(even30, 1000 / 30 - 0.1, 300); // Low Power Mode: the screen itself runs at 30
  assert.equal(grade(even30.stats()), 'ok');
});

test('speed: only the last 10 seconds count, and pauses are ignored', () => {
  const m = new PerfMeter();
  feed(m, 50, 400); // 20 s of slow frames
  feed(m, 1000 / 60, 700); // then 11.7 s of smooth ones
  m.add(5000); // a hidden tab
  const s = m.stats();
  assert.equal(s.fps, 60);
  assert.equal(s.worst, 17);
});

test('speed: budget floor is 30 fps and the target is 60', () => {
  assert.equal(BUDGET.floor.fps, 30);
  assert.ok(BUDGET.target.fps >= 58);
  assert.ok(SLOW_MS > 33 && SLOW_MS < 34);
  assert.equal(short(1234567), '1.23M');
  assert.equal(short(45600), '45.6k');
  assert.equal(short(812), '812');
});

test('device: iPhones are named by screen size, iPads by touch', () => {
  const ip = describeDevice({ ua: 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X)', sw: 393, sh: 852, dpr: 3, gpu: 'Apple GPU' });
  assert.match(ip.name, /15 Pro/);
  assert.equal(ip.os, 'iOS 18.1');
  assert.match(ip.line, /393x852@3x/);
  const pad = describeDevice({ ua: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)', platform: 'MacIntel', touch: 5, sw: 820, sh: 1180, dpr: 2 });
  assert.equal(pad.name, 'iPad');
  const odd = describeDevice({ ua: 'Mozilla/5.0 (iPhone; CPU iPhone OS 19_0 like Mac OS X)', sw: 999, sh: 2000, dpr: 3 });
  assert.equal(odd.name, 'iPhone', 'an unknown size still says iPhone');
});

test('speed: shaders are built when the fighters are placed, not mid-fight', async () => {
  // A source check: three.js builds a hidden thing's shader the first time it shows, which froze an
  // iPhone for 136 ms when a power-up aura first appeared. setFighters must warm them all up front,
  // with the hidden auras switched on for the warm-up and back off after.
  const fs = await import('node:fs');
  const src = fs.readFileSync(new URL('../src/render3d/stage3d.js', import.meta.url), 'utf8');
  const setF = src.slice(src.indexOf('  setFighters('), src.indexOf('  warmShaders()'));
  assert.match(setF, /this\.warmShaders\(\)/);
  const warm = src.slice(src.indexOf('  warmShaders()'), src.indexOf('  render() {'));
  assert.match(warm, /renderer\.compile\(this\.scene/);
  assert.match(warm, /auraMesh/);
  assert.match(warm, /f\.root/);
  assert.match(warm, /finally[\s\S]*o\.visible = vis/);
});
