// 3D effects for the answer-is-the-attack fight (docs/decisions/007-answer-is-the-attack.md).
// They live in the scene with the toys, lit and depth-sorted with them, instead of being
// painted flat on top (the "cheap flash" the review called out). Each one matches what it is:
//   bolt     the answer gem you tapped flies into your toy as a spinning crystal with a trail
//   charge   your toy drinks it in: a ring of light and sparks around it
//   impact   the hit lands: crystal shards burst off the target, a shock ring, a flare.
//            Bigger answers and combos throw more and bigger shards.
//   brace    the foe charges up inside a crystal cage (Growing and Older); a normal hit
//            sparks off it, a Special shatters it into falling shards
//   crack    a wrong answer gem breaks into a puff of shards
//   signature each named attack's own look as it lands (data/strike-moves.js sig):
//            bite (jaws snap), slash (crossing arcs), quake (floor ring + spikes),
//            spikes (crystals up out of the floor), nova (finisher bloom), rain
//            (crystals from the sky), spiral (shards whirl in, then fling out)
// Budget: one instanced mesh for every shard (one draw call), a handful of glow sprites.
// Reduced motion keeps every effect but with fewer, slower pieces.
import * as THREE from 'three';
import { toonMat, inked } from './toon.js';

const MAX_SHARDS = 160;
const G = 0.0018; // gravity, world units per ms²

let glowTex = null;
function glow() {
  if (glowTex) return glowTex;
  const c = document.createElement('canvas');
  c.width = c.height = 64;
  const g = c.getContext('2d');
  const r = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  r.addColorStop(0, 'rgba(255,255,255,1)');
  r.addColorStop(0.3, 'rgba(255,255,255,0.5)');
  r.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = r;
  g.fillRect(0, 0, 64, 64);
  glowTex = new THREE.CanvasTexture(c);
  return glowTex;
}

// A crystal cut with flat facets: each face gets its own brightness so it reads as cut
// stone even under an unlit material.
function facetGeo(geo, seed = 1) {
  const g = geo.index ? geo.toNonIndexed() : geo;
  const n = g.getAttribute('position').count;
  const col = new Float32Array(n * 3);
  let s = seed;
  for (let i = 0; i < n; i += 3) {
    s = (s * 9301 + 49297) % 233280;
    const k = 0.62 + (s / 233280) * 0.5;
    for (let j = 0; j < 3; j++) col.set([k, k, k], (i + j) * 3);
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  return g;
}

const ease = (u) => 1 - Math.pow(1 - u, 3);

export class StrikeFX {
  constructor(stage) {
    this.stage = stage;
    this.scene = stage.scene;
    this.group = new THREE.Group();
    this.scene.add(this.group);
    this.live = []; // running tweens: { t0, ms, step(u, dt), done() }
    this.reduced = !!stage.reduced;
    // shard pool
    const shard = facetGeo(new THREE.OctahedronGeometry(1, 0), 7);
    shard.scale(0.7, 1.3, 0.7);
    this.shards = new THREE.InstancedMesh(shard, new THREE.MeshBasicMaterial({ vertexColors: true, transparent: true, depthWrite: false }), MAX_SHARDS);
    this.shards.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    this.shards.frustumCulled = false;
    this.shards.setColorAt(0, new THREE.Color(1, 1, 1)); // makes the colour buffer before the first draw
    this.shards.count = 0;
    this.shardData = [];
    this.group.add(this.shards);
    this._m = new THREE.Matrix4();
    this._q = new THREE.Quaternion();
    this._e = new THREE.Euler();
    this._s = new THREE.Vector3();
    this._c = new THREE.Color();
    this.cage = null;
    this.shapes = new Map(); // unit shapes the effects share (shape()), freed in dispose()
    this.hulls = new Set(); // their ink outlines (cached in toon.js), freed in dispose()
    this.warm();
  }

  // Build every effect's shader now, while the fight is starting, instead of on the first hit that
  // uses it. Each effect makes its own material and frees it when it ends, and three.js deletes a
  // compiled shader as soon as no material uses it, so a phone could rebuild the same shader on hit
  // after hit (a visible hitch each time). One hidden mesh per material kind stays in the group for
  // the whole fight and keeps those shaders alive. It is never drawn, so the picture is unchanged.
  warm() {
    const r = this.stage.renderer;
    if (!r || this.stage.lost) return;
    const T = { transparent: true, depthWrite: false };
    const card = this.shape('plane', () => new THREE.PlaneGeometry(1, 1));
    const faceted = this.beamShape();
    const kit = new THREE.Group();
    kit.visible = false;
    kit.add(
      new THREE.Mesh(card, new THREE.MeshBasicMaterial({ ...T, map: glow() })), // glow sprites: flare, halo, trail
      new THREE.Mesh(card, new THREE.MeshBasicMaterial({ ...T, side: THREE.DoubleSide })), // rings, arc core
      new THREE.Mesh(faceted, new THREE.MeshBasicMaterial({ ...T, vertexColors: true, side: THREE.DoubleSide })), // arc shell, cage
      new THREE.Mesh(faceted, new THREE.MeshBasicMaterial({ ...T })), // beam core
      new THREE.Mesh(faceted, new THREE.MeshBasicMaterial({ ...T, vertexColors: true })), // beam shell, spikes, rain, spiral
      new THREE.LineSegments(this.shape('cageEdges', () => new THREE.EdgesGeometry(new THREE.IcosahedronGeometry(1, 1))), new THREE.LineBasicMaterial({ ...T })), // cage edges
    );
    const gem = new THREE.Mesh(this.gemShape(false), toonMat(0xffffff, { shiny: true })); // the answer crystal
    inked(gem, 1.6);
    for (const c of gem.children) if (c.name === 'ink') this.hulls.add(c.geometry);
    kit.add(gem);
    this.group.add(kit);
    this.kit = kit;
    try {
      r.compile(this.group, this.stage.camera, this.scene); // the kit and the shard pool
      r.initTexture(glow()); // the glow picture goes up now too, not on the first hit
    } catch (e) {
      console.warn('effect warm-up skipped', e);
    }
  }

  // A shape every hit reuses, scaled per use, instead of a new one built and freed on every hit
  // (each new shape is a fresh upload to the graphics chip). Same shape, so the same picture.
  shape(key, make) {
    let g = this.shapes.get(key);
    if (!g) { g = make(); g.userData.fxShared = true; this.shapes.set(key, g); }
    return g;
  }

  // The special's beam: a faceted shaft along +z, starting at the origin.
  beamShape() {
    return this.shape('beam', () => {
      const g = facetGeo(new THREE.CylinderGeometry(1, 1, 1, 7, 1, true), 0);
      g.translate(0, 0.5, 0);
      g.rotateX(Math.PI / 2);
      return g;
    });
  }

  // The answer crystal (bolt): plain or big.
  gemShape(big) {
    const k = big ? 1.45 : 1;
    return this.shape(big ? 'gemBig' : 'gem', () => {
      const geo = facetGeo(new THREE.OctahedronGeometry(1, 0), 3);
      geo.scale(15 * k, 26 * k, 15 * k);
      return geo;
    });
  }

  // ---------- helpers ----------
  sprite(color, size, opacity = 1) {
    const m = new THREE.Mesh(this.shape('plane', () => new THREE.PlaneGeometry(1, 1)), new THREE.MeshBasicMaterial({ map: glow(), color, transparent: true, opacity, depthWrite: false, blending: THREE.AdditiveBlending }));
    m.scale.setScalar(size);
    m.renderOrder = 5;
    this.group.add(m);
    return m;
  }

  kill(o) {
    this.group.remove(o);
    o.traverse((c) => {
      // an ink outline's shape and material are cached in toon.js and shared with the toys: freeing
      // the material made the phone rebuild the outline shader on the next frame
      if (c.name === 'ink') return;
      if (c.geometry && !c.geometry.userData.fxShared) c.geometry.dispose();
      c.material && c.material.dispose();
    });
  }

  tween(ms, step) {
    return new Promise((resolve) => this.live.push({ t0: this.stage.clock.time, ms, step, resolve }));
  }

  // n shards from `at`, flying out at `speed` (world units per ms), coloured `color`
  burst(at, color, { n = 16, speed = 0.55, size = 9, up = 0.35, life = 700, spread = 1, dir = null } = {}) {
    if (this.reduced) { n = Math.ceil(n * 0.5); speed *= 0.7; }
    const base = new THREE.Color(color);
    for (let i = 0; i < n && this.shardData.length < MAX_SHARDS; i++) {
      const a = Math.random() * Math.PI * 2, b = (Math.random() - 0.3) * Math.PI * 0.9 * spread;
      const v = new THREE.Vector3(Math.cos(a) * Math.cos(b), Math.sin(b) + up, Math.sin(a) * Math.cos(b) * 0.6);
      if (dir) v.addScaledVector(dir, 0.9);
      v.normalize().multiplyScalar(speed * (0.5 + Math.random() * 0.8));
      const c = base.clone().lerp(new THREE.Color(0xffffff), Math.random() * 0.45);
      this.shardData.push({ p: at.clone(), v, rot: new THREE.Vector3(Math.random() * 6, Math.random() * 6, Math.random() * 6),
        spin: new THREE.Vector3((Math.random() - 0.5) * 0.02, (Math.random() - 0.5) * 0.02, (Math.random() - 0.5) * 0.02),
        size: size * (0.5 + Math.random() * 0.9), age: 0, life: life * (0.7 + Math.random() * 0.6), c });
    }
  }

  ring(at, color, { r0 = 20, r1 = 170, ms = 380, opacity = 0.9 } = {}) {
    const m = new THREE.Mesh(this.shape('ring', () => new THREE.RingGeometry(0.82, 1, 40)), new THREE.MeshBasicMaterial({ color, transparent: true, opacity, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide }));
    m.position.copy(at);
    m.renderOrder = 6;
    this.group.add(m);
    return this.tween(ms, (u) => {
      const e = ease(u);
      m.scale.setScalar(r0 + (r1 - r0) * e);
      m.material.opacity = opacity * (1 - u);
      m.quaternion.copy(this.stage.camera.quaternion);
    }).then(() => this.kill(m));
  }

  flare(at, color, { size = 260, ms = 320, opacity = 1 } = {}) {
    const s = this.sprite(color, size * 0.4, opacity);
    s.position.copy(at);
    return this.tween(ms, (u) => {
      s.scale.setScalar(size * (0.4 + 0.6 * ease(Math.min(1, u * 2))));
      s.material.opacity = opacity * (1 - u) * (1 - u);
      s.quaternion.copy(this.stage.camera.quaternion);
    }).then(() => this.kill(s));
  }

  // ---------- effects ----------
  // The tapped answer as a spinning crystal flying from `from` to `to` on an arc.
  bolt(from, to, color, { big = false, ms = 330, arc = null } = {}) {
    const k = big ? 1.45 : 1;
    const gem = new THREE.Mesh(this.gemShape(big), toonMat(color, { shiny: true }));
    inked(gem, 1.6);
    for (const c of gem.children) if (c.name === 'ink') this.hulls.add(c.geometry);
    gem.renderOrder = 7;
    this.group.add(gem);
    const halo = this.sprite(color, 110 * k, 0.9);
    const trail = Array.from({ length: this.reduced ? 4 : 9 }, (_, i) => this.sprite(color, (70 - i * 6) * k, 0.55 - i * 0.05));
    const hist = [];
    const mid = from.clone().lerp(to, 0.5).add(new THREE.Vector3(0, arc ?? 110 + from.distanceTo(to) * 0.12, 40));
    const at = new THREE.Vector3();
    return this.tween(ms, (u) => {
      const e = u * u * (3 - 2 * u);
      // quadratic Bézier from the gem, up over, into the toy
      at.copy(from).multiplyScalar((1 - e) * (1 - e)).addScaledVector(mid, 2 * (1 - e) * e).addScaledVector(to, e * e);
      gem.position.copy(at);
      gem.rotation.set(u * 9, u * 14, 0.3);
      halo.position.copy(at);
      halo.quaternion.copy(this.stage.camera.quaternion);
      hist.unshift(at.clone());
      trail.forEach((s, i) => {
        const p = hist[Math.min(hist.length - 1, i + 1)];
        s.position.copy(p);
        s.quaternion.copy(this.stage.camera.quaternion);
      });
    }).then(() => { this.kill(gem); this.kill(halo); trail.forEach((s) => this.kill(s)); });
  }

  // A special's beam: a faceted crystal shaft that punches out from the muzzle to the target,
  // holds for a beat and thins away, with shards blown off both ends. Resolves when it is gone.
  beam(from, to, color, { width = 46, ms = 700 } = {}) {
    const len = from.distanceTo(to);
    const geo = this.beamShape();
    const core = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, depthWrite: false }));
    const shell = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ color, vertexColors: true, transparent: true, opacity: 0.75, depthWrite: false, blending: THREE.AdditiveBlending }));
    for (const m of [core, shell]) { m.position.copy(from); m.lookAt(to); m.renderOrder = 8; this.group.add(m); }
    const muzzle = this.sprite(color, width * 5, 1);
    muzzle.position.copy(from);
    this.flare(to, color, { size: width * 4.5, ms: ms * 0.5, opacity: 0.8 });
    this.burst(from, color, { n: 10, speed: 0.4, size: 6, life: 420, up: 0.2 });
    const dir = to.clone().sub(from).normalize();
    this.burst(to, color, { n: 18, speed: 0.7, size: 9, life: 700, up: 0.4, dir });
    return this.tween(ms, (u) => {
      const grow = Math.min(1, u / 0.18);
      const w = width * (u < 0.7 ? 1 + 0.12 * Math.sin(u * 40) : 1 - (u - 0.7) / 0.3);
      core.scale.set(w * 0.42, w * 0.42, len * ease(grow));
      shell.scale.set(w, w, len * ease(grow));
      shell.rotation.z = u * 6;
      muzzle.quaternion.copy(this.stage.camera.quaternion);
      muzzle.material.opacity = Math.max(0, 1 - u * 1.6);
    }).then(() => { this.kill(core); this.kill(shell); this.kill(muzzle); });
  }

  // The toy takes the crystal in: a flare, a ring and a ring of sparks.
  charge(at, color, { big = false } = {}) {
    this.flare(at, color, { size: big ? 340 : 240, ms: 360 });
    this.ring(at, color, { r0: 30, r1: big ? 200 : 150, ms: 340 });
    this.burst(at, color, { n: big ? 18 : 10, speed: 0.35, size: 6, up: 0.6, life: 520 });
  }

  // A hit landing on the target. power 1..2, combo 0..3. armored: it sparks off the brace.
  impact(at, color, { power = 1, combo = 0, armored = false, shatter = false } = {}) {
    if (armored) {
      // deflected: white-gold sparks, a tight ring, no big flare
      this.burst(at, 0xfff2b8, { n: 12, speed: 0.6, size: 5, life: 380, up: 0.2 });
      this.ring(at, 0xfff2b8, { r0: 30, r1: 120, ms: 260 });
      this.cageFlash();
      return;
    }
    const n = Math.round(14 * power + combo * 8 + (shatter ? 20 : 0));
    this.burst(at, color, { n, speed: 0.5 + 0.18 * power, size: 8 + power * 3 + combo, life: 760 });
    this.ring(at, color, { r0: 30, r1: 150 + power * 70 + combo * 25, ms: 420 });
    this.flare(at, color, { size: 240 + power * 120 + combo * 40, ms: 360 });
    if (combo >= 2) this.ring(at, 0xffffff, { r0: 20, r1: 260, ms: 520, opacity: 0.6 });
  }

  // A wrong answer gem breaking (from: 3D point of the gem).
  crack(at, color) {
    this.burst(at, color, { n: 8, speed: 0.3, size: 6, up: 0.5, life: 520 });
  }

  // ---------- the brace (crystal cage) ----------
  brace(fighter, color = 0x9fe8ff) {
    if (this.cage) return;
    const c = fighter.world('center');
    const top = fighter.world('top');
    const r = Math.max(70, (top.y - fighter.root.position.y) * 0.62);
    const geo = this.shape('cage', () => facetGeo(new THREE.IcosahedronGeometry(1, 1), 11));
    const shell = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ vertexColors: true, color, transparent: true, opacity: 0.0, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide }));
    const edges = new THREE.LineSegments(this.shape('cageEdges', () => new THREE.EdgesGeometry(new THREE.IcosahedronGeometry(1, 1))), new THREE.LineBasicMaterial({ color: 0xe8fbff, transparent: true, opacity: 0 }));
    const cage = new THREE.Group();
    cage.add(shell, edges);
    cage.scale.set(r * 0.85, r, r * 0.75);
    cage.position.set(c.x, (top.y + fighter.root.position.y) / 2 + 8, c.z);
    cage.renderOrder = 4;
    this.group.add(cage);
    this.cage = { g: cage, shell, edges, r, color: new THREE.Color(color), t0: this.stage.clock.time, flash: 0 };
    this.flare(cage.position, color, { size: r * 4, ms: 420, opacity: 0.8 });
    return this.tween(380, (u) => {
      const e = ease(u);
      cage.scale.set(r * 0.85 * (0.6 + 0.4 * e), r * (0.6 + 0.4 * e), r * 0.75 * (0.6 + 0.4 * e));
      shell.material.opacity = 0.26 * e;
      edges.material.opacity = 0.9 * e;
    });
  }

  cageFlash() { if (this.cage) this.cage.flash = 1; }

  // The brace drops (the slam came, or it was guarded): it fades away.
  unbrace() {
    const c = this.cage;
    if (!c) return;
    this.cage = null;
    return this.tween(300, (u) => {
      c.shell.material.opacity = 0.26 * (1 - u);
      c.edges.material.opacity = 0.9 * (1 - u);
    }).then(() => this.kill(c.g));
  }

  // A Special breaks the brace: every face flies off as a shard.
  shatter() {
    const c = this.cage;
    if (!c) return;
    this.cage = null;
    const at = c.g.position.clone();
    this.burst(at, c.color.getHex(), { n: 46, speed: 0.75, size: 14, up: 0.45, life: 1100 });
    this.burst(at, 0xffffff, { n: 14, speed: 0.9, size: 7, life: 600 });
    this.ring(at, c.color.getHex(), { r0: c.r, r1: c.r * 3.2, ms: 520 });
    this.flare(at, 0xffffff, { size: c.r * 6, ms: 420 });
    this.kill(c.g);
  }

  // ---------- signature moves (data/strike-moves.js) ----------
  // Each named attack lands with a look of its own, in the same cut-crystal language as the
  // rest. at: the target's centre (world). Unknown kinds play nothing extra.
  signature(kind, at, color, { n = 2, power = 1 } = {}) {
    const f = {
      bite: () => this.bite(at, color),
      slash: () => this.slash(at, color, { n }),
      quake: () => this.quake(at, color, { power }),
      spikes: () => this.spikes(at, color, { count: 6, height: 150 }),
      nova: () => this.nova(at, color, { power }),
      rain: () => this.rain(at, color),
      spiral: () => this.spiral(at, color),
    }[kind];
    return f ? f() : null;
  }

  // A crescent of light: a thin faceted arc that sweeps through the target and fades.
  arc(at, color, { size = 130, tilt = 0, sweep = 1.4, ms = 360, delay = 0, len = 0.85 } = {}) {
    const geo = this.shape('arc' + len, () => {
      const g = facetGeo(new THREE.TorusGeometry(1, 0.075, 3, 30, Math.PI * len), 5);
      g.rotateZ(-Math.PI * len * 0.5); // centred on +x
      return g;
    });
    const shell = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ color, vertexColors: true, transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide }));
    const core = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide }));
    core.scale.setScalar(0.985);
    const g = new THREE.Group();
    g.add(shell, core);
    g.position.copy(at);
    g.renderOrder = 8;
    this.group.add(g);
    const z = new THREE.Quaternion(), axis = new THREE.Vector3(0, 0, 1);
    const k = delay / (ms + delay);
    return this.tween(ms + delay, (u) => {
      const v = u < k ? 0 : (u - k) / (1 - k);
      g.quaternion.copy(this.stage.camera.quaternion).multiply(z.setFromAxisAngle(axis, tilt - sweep * 0.5 + sweep * ease(v)));
      g.scale.setScalar(size * (0.55 + 0.45 * ease(v)));
      const o = v <= 0 ? 0 : v < 0.25 ? v / 0.25 : 1 - (v - 0.25) / 0.75;
      shell.material.opacity = 0.95 * o;
      core.material.opacity = o;
    }).then(() => this.kill(g));
  }

  // n cuts crossing the target, one after another, with sparks off each.
  slash(at, color, { n = 2 } = {}) {
    const tilts = [0.6, -0.6, 0, 1.2, -1.2];
    const ps = [];
    for (let i = 0; i < n; i++) {
      ps.push(this.arc(at, color, { tilt: tilts[i % tilts.length] + Math.PI * (i % 2), delay: i * 90, size: 120 + i * 12 }));
      setTimeout(() => this.burst(at, color, { n: 8, speed: 0.55, size: 6, life: 420, up: 0.15 }), i * 90 + 120);
    }
    return Promise.all(ps);
  }

  // Jaws: two arcs, top and bottom, snapping shut on the target.
  bite(at, color) {
    const ps = [
      this.arc(at.clone().add(new THREE.Vector3(0, 34, 0)), color, { tilt: Math.PI * 0.5, sweep: 0.0001, size: 100, ms: 300, len: 0.7 }),
      this.arc(at.clone().add(new THREE.Vector3(0, -34, 0)), color, { tilt: -Math.PI * 0.5, sweep: 0.0001, size: 100, ms: 300, len: 0.7 }),
    ];
    setTimeout(() => this.burst(at, color, { n: 12, speed: 0.6, size: 7, life: 480, up: 0.2 }), 110);
    return Promise.all(ps);
  }

  // Crystal spikes punching up out of the floor around the target, then sinking back.
  spikes(at, color, { count = 5, height = 130, spread = 70, ms = 700 } = {}) {
    const geo = this.shape('spike', () => facetGeo(new THREE.ConeGeometry(1, 1, 5, 1), 9).translate(0, 0.5, 0));
    const mat = new THREE.MeshBasicMaterial({ color, vertexColors: true, transparent: true, depthWrite: false });
    const list = [];
    for (let i = 0; i < count; i++) {
      const m = new THREE.Mesh(geo, mat);
      const a = (i / count) * Math.PI * 2 + Math.random() * 0.6;
      const r = spread * (0.35 + Math.random() * 0.65);
      m.position.set(at.x + Math.cos(a) * r, 2, at.z + Math.sin(a) * r * 0.6);
      m.rotation.set((Math.random() - 0.5) * 0.5, Math.random() * 3, (Math.random() - 0.5) * 0.5);
      m.userData.h = height * (0.6 + Math.random() * 0.5);
      m.userData.w = 14 + Math.random() * 10;
      m.userData.d = Math.random() * 0.18;
      m.renderOrder = 6;
      this.group.add(m);
      list.push(m);
    }
    this.burst(new THREE.Vector3(at.x, 6, at.z), color, { n: 12, speed: 0.45, size: 7, up: 0.9, life: 620 });
    return this.tween(ms, (u) => {
      for (const m of list) {
        const v = Math.max(0, (u - m.userData.d) / (1 - m.userData.d));
        const up = v < 0.2 ? ease(v / 0.2) : v < 0.7 ? 1 : 1 - ease((v - 0.7) / 0.3);
        m.scale.set(m.userData.w, Math.max(0.001, m.userData.h * up), m.userData.w);
      }
      mat.opacity = u < 0.8 ? 1 : 1 - (u - 0.8) / 0.2;
    }).then(() => { list.forEach((m) => this.group.remove(m)); mat.dispose(); });
  }

  // A shock ring racing out along the floor, spikes behind it, the camera rattling.
  quake(at, color, { power = 1 } = {}) {
    const floor = new THREE.Vector3(at.x, 4, at.z);
    const m = new THREE.Mesh(this.shape('quakeRing', () => new THREE.RingGeometry(0.8, 1, 48)), new THREE.MeshBasicMaterial({ color, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide }));
    m.rotation.x = -Math.PI / 2;
    m.position.copy(floor);
    m.renderOrder = 6;
    this.group.add(m);
    if (this.stage.shake) this.stage.shake(0.35 * power);
    this.spikes(at, color, { count: 4, height: 90, spread: 110, ms: 560 });
    this.burst(floor, 0xffffff, { n: 8, speed: 0.4, size: 5, up: 1, life: 500 });
    return this.tween(520, (u) => {
      m.scale.setScalar(30 + 260 * ease(u));
      m.material.opacity = 0.9 * (1 - u);
    }).then(() => this.kill(m));
  }

  // A finisher: a white core blooms, two rings, a big radial burst of shards.
  nova(at, color, { power = 1 } = {}) {
    this.flare(at, 0xffffff, { size: 300 * power, ms: 300 });
    this.ring(at, color, { r0: 20, r1: 260, ms: 460 });
    setTimeout(() => this.ring(at, 0xffffff, { r0: 20, r1: 320, ms: 520, opacity: 0.6 }), 90);
    this.burst(at, color, { n: 26, speed: 0.85, size: 9, up: 0.25, life: 820 });
    return this.flare(at, color, { size: 420 * power, ms: 480, opacity: 0.85 });
  }

  // Crystals falling out of the sky onto the target, one after another.
  rain(at, color, { count = 5 } = {}) {
    const geo = this.shape('rain', () => facetGeo(new THREE.OctahedronGeometry(1, 0), 13).scale(10, 20, 10));
    const mat = new THREE.MeshBasicMaterial({ color, vertexColors: true, transparent: true, depthWrite: false });
    const ps = [];
    for (let i = 0; i < count; i++) {
      const m = new THREE.Mesh(geo, mat);
      const end = at.clone().add(new THREE.Vector3((Math.random() - 0.5) * 90, (Math.random() - 0.5) * 50, (Math.random() - 0.5) * 30));
      const start = end.clone().add(new THREE.Vector3(-60, 420, 0));
      m.renderOrder = 7;
      m.visible = false;
      this.group.add(m);
      const delay = i * 70, ms = 260;
      ps.push(this.tween(delay + ms, (u) => {
        const t = u * (delay + ms);
        if (t < delay) return;
        const v = (t - delay) / ms;
        m.visible = true;
        m.position.copy(start).lerp(end, v * v);
        m.rotation.set(0.3, v * 6, -0.3);
      }).then(() => {
        this.group.remove(m);
        this.burst(end, color, { n: 7, speed: 0.45, size: 6, life: 420, up: 0.5 });
        this.flare(end, color, { size: 140, ms: 220, opacity: 0.8 });
      }));
    }
    return Promise.all(ps).then(() => mat.dispose());
  }

  // Shards whirling in around the target, then flung outward.
  spiral(at, color, { count = 8, ms = 480 } = {}) {
    const geo = this.shape('spiral', () => facetGeo(new THREE.OctahedronGeometry(1, 0), 17).scale(7, 13, 7));
    const mat = new THREE.MeshBasicMaterial({ color, vertexColors: true, transparent: true, depthWrite: false });
    const list = Array.from({ length: count }, () => {
      const m = new THREE.Mesh(geo, mat);
      m.renderOrder = 7;
      this.group.add(m);
      return m;
    });
    const trail = this.sprite(color, 220, 0.5);
    trail.position.copy(at);
    return this.tween(ms, (u) => {
      list.forEach((m, i) => {
        const a = (i / count) * Math.PI * 2 + u * 9;
        const r = 130 * (1 - ease(u)) + 18;
        m.position.set(at.x + Math.cos(a) * r, at.y - 50 + u * 90 + Math.sin(a * 2) * 8, at.z + Math.sin(a) * r * 0.5);
        m.rotation.set(a, u * 8, 0);
      });
      trail.quaternion.copy(this.stage.camera.quaternion);
      trail.material.opacity = 0.5 * (1 - u);
      trail.scale.setScalar(220 * (1 - 0.5 * u));
    }).then(() => {
      list.forEach((m) => this.group.remove(m));
      mat.dispose();
      this.kill(trail);
      this.burst(at.clone().add(new THREE.Vector3(0, 30, 0)), color, { n: 16, speed: 0.7, size: 8, life: 620, up: 0.3 });
      this.ring(at, color, { r0: 20, r1: 200, ms: 360 });
    });
  }

  // ---------- frame ----------
  update(t, dt) {
    dt = Math.min(dt, 50);
    for (let i = this.live.length - 1; i >= 0; i--) {
      const w = this.live[i];
      const u = Math.min(1, (t - w.t0) / w.ms);
      w.step(u, dt);
      if (u >= 1) { this.live.splice(i, 1); w.resolve(); }
    }
    if (this.cage) {
      const c = this.cage;
      c.g.rotation.y += dt * 0.0006;
      c.flash = Math.max(0, c.flash - dt / 220);
      if (t - c.t0 > 380) {
        c.shell.material.opacity = 0.22 + 0.06 * Math.sin((t - c.t0) / 260) + c.flash * 0.5;
        c.edges.material.opacity = 0.85 + c.flash * 0.15;
      }
    }
    // shards: fall, spin, shrink out
    const d = this.shardData;
    let n = 0;
    for (let i = 0; i < d.length; i++) {
      const s = d[i];
      s.age += dt;
      if (s.age >= s.life) continue;
      s.v.y -= G * dt;
      s.p.addScaledVector(s.v, dt);
      if (s.p.y < 2) { s.p.y = 2; s.v.y *= -0.35; s.v.x *= 0.7; s.v.z *= 0.7; }
      s.rot.addScaledVector(s.spin, dt);
      const k = s.size * (1 - Math.pow(s.age / s.life, 3));
      this._q.setFromEuler(this._e.set(s.rot.x, s.rot.y, s.rot.z));
      this._m.compose(s.p, this._q, this._s.set(k, k, k));
      this.shards.setMatrixAt(n, this._m);
      this.shards.setColorAt(n, s.c);
      d[n++] = s;
    }
    d.length = n;
    this.shards.count = n;
    this.shards.instanceMatrix.needsUpdate = true;
    if (this.shards.instanceColor) this.shards.instanceColor.needsUpdate = true;
  }

  dispose() {
    for (const w of this.live) w.resolve();
    this.live = [];
    this.scene.remove(this.group);
    this.group.traverse((c) => {
      if (c.name === 'ink') return; // shared with the toys (toon.js); its shape is freed below
      if (c.geometry && !c.geometry.userData.fxShared) c.geometry.dispose();
      c.material && c.material.dispose();
    });
    for (const g of this.shapes.values()) g.dispose();
    for (const g of this.hulls) g.dispose();
    this.shapes.clear();
    this.hulls.clear();
  }
}
