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
  }

  // ---------- helpers ----------
  sprite(color, size, opacity = 1) {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: glow(), color, transparent: true, opacity, depthWrite: false, blending: THREE.AdditiveBlending }));
    m.scale.setScalar(size);
    m.renderOrder = 5;
    this.group.add(m);
    return m;
  }

  kill(o) {
    this.group.remove(o);
    o.traverse((c) => { c.geometry && c.geometry.dispose(); c.material && c.material.dispose(); });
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
    const m = new THREE.Mesh(new THREE.RingGeometry(0.82, 1, 40), new THREE.MeshBasicMaterial({ color, transparent: true, opacity, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide }));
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
  bolt(from, to, color, { big = false, ms = 330 } = {}) {
    const k = big ? 1.45 : 1;
    const geo = facetGeo(new THREE.OctahedronGeometry(1, 0), 3);
    geo.scale(15 * k, 26 * k, 15 * k);
    const gem = new THREE.Mesh(geo, toonMat(color, { shiny: true }));
    inked(gem, 1.6);
    gem.renderOrder = 7;
    this.group.add(gem);
    const halo = this.sprite(color, 110 * k, 0.9);
    const trail = Array.from({ length: this.reduced ? 4 : 9 }, (_, i) => this.sprite(color, (70 - i * 6) * k, 0.55 - i * 0.05));
    const hist = [];
    const mid = from.clone().lerp(to, 0.5).add(new THREE.Vector3(0, 110 + from.distanceTo(to) * 0.12, 40));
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
    const geo = facetGeo(new THREE.CylinderGeometry(1, 1, 1, 7, 1, true), 0);
    geo.translate(0, 0.5, 0);
    geo.rotateX(Math.PI / 2); // along +z, starting at the origin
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
    const geo = facetGeo(new THREE.IcosahedronGeometry(1, 1), 11);
    const shell = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ vertexColors: true, color, transparent: true, opacity: 0.0, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide }));
    const edges = new THREE.LineSegments(new THREE.EdgesGeometry(new THREE.IcosahedronGeometry(1, 1)), new THREE.LineBasicMaterial({ color: 0xe8fbff, transparent: true, opacity: 0 }));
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
    this.group.traverse((c) => { c.geometry && c.geometry.dispose(); c.material && c.material.dispose(); });
  }
}
