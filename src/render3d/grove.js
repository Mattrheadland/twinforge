// Moonlit Grove: the first fully 3D arena in the locked art direction (docs/ART_BIBLE.md).
// Everything is carved geometry: faceted hills, twisted trees, glowing crystal clusters,
// mushrooms and stones, all in the same faceted toon paint and ink as the toys. No painted
// backdrop. Depth comes from colour: things further back are mixed toward the night haze,
// so the toys in front always read first.
// Animated bits: fireflies, a slow mist, crystals that breathe, and every big hit makes
// the crystals flare and the mushrooms bounce (`excite`).
// Arena interface (same as Room3D / ImageArena3D): group, excite, placeFront(halfW), update(t), dispose().
import * as THREE from 'three';
import { toonMat, glowMat, part, inked } from './toon.js';
import { Rng } from '../logic/rng.js';
import { batchStatic } from './static-batch.js';

const CAM_Z = 870;
const FRONT_Z = 380;
const HAZE = new THREE.Color(0x3d3170);

// Mix a colour toward the night haze by how far back it stands (z), so depth reads as colour.
function hazed(hex, z, k = 1) {
  // in four steps, so the set merges into a few meshes (render3d/static-batch.js batches by paint)
  const u = Math.round(THREE.MathUtils.clamp((-z - 200) / 1100, 0, 0.82) * 4) / 4 * k;
  return '#' + new THREE.Color(hex).lerp(HAZE, u).getHexString();
}

// Nudge every vertex a little so primitives look hand-carved, not machine-made.
function carve(geo, rng, amt, keepBottom = false) {
  const g = geo.index ? geo.toNonIndexed() : geo;
  const p = g.getAttribute('position');
  const seen = new Map();
  for (let i = 0; i < p.count; i++) {
    const key = `${p.getX(i).toFixed(2)},${p.getY(i).toFixed(2)},${p.getZ(i).toFixed(2)}`;
    let d = seen.get(key);
    if (!d) { d = [rng.range(-amt, amt), rng.range(-amt, amt), rng.range(-amt, amt)]; seen.set(key, d); }
    if (keepBottom && p.getY(i) <= geo.boundingBox?.min.y + 0.01) continue;
    p.setXYZ(i, p.getX(i) + d[0], p.getY(i) + d[1], p.getZ(i) + d[2]);
  }
  p.needsUpdate = true;
  return g;
}

let glowTex = null;
function glow() {
  if (glowTex) return glowTex;
  const c = document.createElement('canvas');
  c.width = c.height = 64;
  const g = c.getContext('2d');
  const r = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  r.addColorStop(0, 'rgba(255,255,255,1)');
  r.addColorStop(0.35, 'rgba(255,255,255,0.45)');
  r.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = r;
  g.fillRect(0, 0, 64, 64);
  glowTex = new THREE.CanvasTexture(c);
  return glowTex;
}
const halo = (color, size, opacity = 0.6) => {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(size, size), new THREE.MeshBasicMaterial({ map: glow(), color, transparent: true, opacity, depthWrite: false, blending: THREE.AdditiveBlending }));
  m.raycast = () => {};
  return m;
};

// The sky: a deep violet dome with a warm glow low on the horizon.
function skyMesh() {
  const mat = new THREE.ShaderMaterial({
    uniforms: { uTop: { value: new THREE.Color(0x120d33) }, uMid: { value: new THREE.Color(0x3b2a78) }, uLow: { value: new THREE.Color(0xd8667a) } },
    vertexShader: 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }',
    fragmentShader: `uniform vec3 uTop; uniform vec3 uMid; uniform vec3 uLow; varying vec2 vUv;
      void main(){ float y = vUv.y; vec3 c = y > 0.42 ? mix(uMid, uTop, smoothstep(0.42, 0.95, y)) : mix(uLow, uMid, smoothstep(0.16, 0.42, y));
        float band = floor(y * 22.0) / 22.0; c = mix(c, c * 0.94, step(0.5, fract(band * 11.0)) * 0.5);
        gl_FragColor = vec4(c, 1.0); }`,
    depthWrite: false,
  });
  const m = new THREE.Mesh(new THREE.PlaneGeometry(6000, 2200), mat);
  m.position.set(0, 420, -1500);
  return m;
}

// A ridge line of faceted hills (flat, unlit: it is far away and in haze).
function ridge(rng, { z, y0, height, color, width = 5200, steps = 26 }) {
  const shape = new THREE.Shape();
  shape.moveTo(-width / 2, -200);
  for (let i = 0; i <= steps; i++) {
    const x = -width / 2 + (width * i) / steps;
    const peak = (Math.sin(i * 0.9 + z) * 0.5 + 0.5) * height * 0.6 + rng.range(0, height * 0.5);
    shape.lineTo(x, y0 + peak);
  }
  shape.lineTo(width / 2, -200);
  const m = new THREE.Mesh(new THREE.ShapeGeometry(shape), glowMat(color));
  m.position.z = z;
  return m;
}

const TRUNK = 0x5b3b45, TRUNK_DARK = 0x3f2a3d;
const LEAVES = [0x2f8a63, 0x3fae76, 0x23705a, 0x52b88a];
const CRYSTAL = [0x6cf2ff, 0xff6ce0, 0xb78cff];

export class Grove3D {
  constructor() {
    this.group = new THREE.Group();
    this.excite = 0;
    this.rng = new Rng(20261128);
    this.rng.range = (a, b) => a + this.rng.next() * (b - a);
    this.glows = []; // crystals and caps that breathe and flare
    this.bouncers = []; // mushrooms that hop on a big hit
    this.build();
    // static toon parts merged by paint: the whole grove draws in a few dozen calls (render3d/static-batch.js)
    this.saved = batchStatic(this.group, [this.front, ...this.bouncers.map((b) => b.g)]);
    // the set takes no rim light: rim is for the toys, so they pop off the grove behind them
    const noRim = { value: 0 };
    this.group.traverse((o) => { if (o.material && o.material.isToon) o.material.uniforms.uRimK = noRim; });
  }

  build() {
    const r = this.rng, G = this.group;
    G.add(skyMesh());
    // moon with a soft halo, up behind the hero's side
    const moon = new THREE.Mesh(new THREE.IcosahedronGeometry(70, 1), glowMat(0xfff1cf));
    moon.position.set(-520, 560, -1400);
    G.add(moon);
    const mh = halo(0xffd9a8, 520, 0.55);
    mh.position.set(-520, 560, -1395);
    G.add(mh);
    // stars: a few dozen pin points
    const sp = new Float32Array(70 * 3);
    for (let i = 0; i < 70; i++) { sp[i * 3] = r.range(-2600, 2600); sp[i * 3 + 1] = r.range(380, 1100); sp[i * 3 + 2] = -1480; }
    const sg = new THREE.BufferGeometry();
    sg.setAttribute('position', new THREE.BufferAttribute(sp, 3));
    G.add(new THREE.Points(sg, new THREE.PointsMaterial({ color: 0xfff6e0, size: 5, sizeAttenuation: false, transparent: true, opacity: 0.85, depthWrite: false })));
    // hills, far to near
    G.add(ridge(r, { z: -1300, y0: 40, height: 300, color: 0x5a3f8c }));
    G.add(ridge(r, { z: -1100, y0: 10, height: 220, color: 0x3f3378 }));
    G.add(ridge(r, { z: -900, y0: -10, height: 150, color: 0x2c2b62 }));
    // the grove floor: carved into shallow facets
    const floorGeo = carve(new THREE.PlaneGeometry(4200, 2000, 42, 20), r, 9);
    floorGeo.rotateX(-Math.PI / 2);
    const floor = part(floorGeo, 0x2f5d4e, { ink: false });
    floor.position.set(0, -6, -400);
    G.add(floor);
    // the clearing the toys fight on: packed earth with a ring of flat stones
    const clearGeo = carve(new THREE.CircleGeometry(1, 18), r, 0.06);
    clearGeo.rotateX(-Math.PI / 2);
    const clearing = part(clearGeo, 0x7a5a4c, { ink: false, scale: [520, 1, 180], pos: [0, 0.8, 0] });
    G.add(clearing);
    for (let i = 0; i < 22; i++) {
      const a = (i / 22) * Math.PI * 2;
      const x = Math.cos(a) * 560, z = Math.sin(a) * 205;
      if (z > 120) continue; // keep the stones out of the toys' way at the front
      const s = carve(new THREE.CylinderGeometry(1, 1.1, 1, 6), r, 0.12);
      G.add(part(s, hazed(0x8b84a8, z, 0.6), { ink: 1.4, scale: [r.range(18, 30), r.range(5, 9), r.range(12, 20)], pos: [x, 2, z], rot: [0, r.range(0, 3), 0] }));
    }
    // back trees: two rows, kept clear in the middle so the moonlit hills show between the toys
    const back = [[-980, -620], [-760, -520], [-560, -700], [-430, -460], [600, -720], [460, -470], [760, -540], [1000, -640], [-150, -900], [220, -950]];
    back.forEach(([x, z], i) => (i % 3 === 2 ? this.bareTree(x, z, r.range(260, 360)) : this.tree(x, z, r.range(240, 340))));
    // crystal clusters: the same crystal the answers are cut from (ui strike gems, render3d/strike-fx.js)
    this.crystals(-430, -330, 1.25, 0);
    this.crystals(520, -360, 1.1, 1);
    this.crystals(-120, -560, 0.8, 2);
    this.crystals(300, -620, 0.75, 0);
    // rocks and glowing mushrooms along the clearing's edge
    for (const [x, z, s] of [[-700, -240, 34], [690, -210, 30], [-300, -300, 20], [180, -330, 24], [880, -330, 40], [-900, -330, 44]]) {
      const g = carve(new THREE.DodecahedronGeometry(1, 0), r, 0.18);
      G.add(part(g, hazed(0x6d6890, z, 0.7), { ink: 1.6, scale: [s * 1.3, s, s], pos: [x, s * 0.4, z], rot: [r.range(0, 3), r.range(0, 3), 0] }));
    }
    for (const [x, z, s, c] of [[-610, -180, 1, 0xff7ad9], [-560, -205, 0.7, 0x7af7ff], [640, -170, 0.9, 0x7af7ff], [700, -150, 0.6, 0xff7ad9], [-250, -260, 0.6, 0xb9ff6a]]) this.mushroom(x, z, s, c);
    // fireflies and low mist
    this.flies();
    this.mist = [];
    for (const [y, z, sp, k] of [[30, -420, 1 / 9000, 0.28], [60, -760, 1 / 12000, 0.22]]) {
      const m = new THREE.Mesh(new THREE.PlaneGeometry(2400, 200), new THREE.MeshBasicMaterial({ map: glow(), color: 0x9a8cff, transparent: true, opacity: k, depthWrite: false, blending: THREE.AdditiveBlending }));
      m.position.set(0, y, z);
      G.add(m);
      this.mist.push({ m, sp, ph: z });
    }
    // front framing: two big carved trunks at the screen edges, placed in placeFront
    this.front = new THREE.Group();
    this.frontL = this.bigTrunk(1);
    this.frontR = this.bigTrunk(-1);
    this.front.add(this.frontL, this.frontR);
    G.add(this.front);
  }

  trunkGeo(h, rad, bend) {
    const g = carve(new THREE.CylinderGeometry(rad * 0.55, rad, h, 7, 4), this.rng, rad * 0.12);
    const p = g.getAttribute('position');
    for (let i = 0; i < p.count; i++) { const y = p.getY(i) / h + 0.5; p.setX(i, p.getX(i) + Math.sin(y * 2.4) * bend * y); }
    p.needsUpdate = true;
    g.translate(0, h / 2, 0);
    return g;
  }

  tree(x, z, h) {
    const r = this.rng;
    const t = new THREE.Group();
    t.add(part(this.trunkGeo(h * 0.55, h * 0.07, r.range(-20, 20)), hazed(TRUNK, z), { ink: 2 }));
    const n = 3 + r.int(0, 2);
    for (let i = 0; i < n; i++) {
      const s = h * r.range(0.2, 0.3);
      const g = carve(new THREE.IcosahedronGeometry(1, 0), r, 0.14);
      t.add(part(g, hazed(LEAVES[(i + Math.abs(x | 0)) % LEAVES.length], z), { ink: 2.2, scale: [s * 1.2, s, s], pos: [r.range(-0.18, 0.18) * h, h * r.range(0.55, 0.85), r.range(-0.1, 0.1) * h], rot: [r.range(0, 3), r.range(0, 3), r.range(0, 3)] }));
    }
    t.position.set(x, 0, z);
    this.group.add(t);
  }

  // a spooky bare tree: twisted trunk and crooked branches (Spooky Tree's cousins)
  bareTree(x, z, h) {
    const r = this.rng;
    const t = new THREE.Group();
    t.add(part(this.trunkGeo(h * 0.75, h * 0.06, r.range(-30, 30)), hazed(TRUNK_DARK, z), { ink: 2 }));
    for (let i = 0; i < 4; i++) {
      const L = h * r.range(0.25, 0.4);
      const b = part(this.trunkGeo(L, h * 0.022, r.range(-12, 12)), hazed(TRUNK_DARK, z), { ink: 1.6 });
      b.position.set(0, h * r.range(0.4, 0.68), 0);
      b.rotation.set(r.range(-0.3, 0.3), r.range(0, 6), (i % 2 ? 1 : -1) * r.range(0.6, 1.1));
      t.add(b);
    }
    t.position.set(x, 0, z);
    this.group.add(t);
  }

  // one unlit tip material per crystal colour, shared and merged into one mesh; it still breathes
  tipMat(col) {
    this.tips = this.tips || new Map();
    if (!this.tips.has(col)) {
      const mat = glowMat(col);
      mat.userData.batch = true;
      this.tips.set(col, mat);
      this.glows.push({ mat, base: new THREE.Color(col), ph: this.tips.size * 2.1 });
    }
    return this.tips.get(col);
  }

  crystals(x, z, s, ci) {
    const r = this.rng;
    const g = new THREE.Group();
    const base = carve(new THREE.DodecahedronGeometry(1, 0), r, 0.2);
    g.add(part(base, hazed(0x4f4a72, z, 0.6), { ink: 1.8, scale: [46 * s, 22 * s, 36 * s], pos: [0, 6, 0] }));
    const col = CRYSTAL[ci % CRYSTAL.length];
    for (let i = 0; i < 5; i++) {
      const h = (i === 0 ? 120 : r.range(50, 95)) * s;
      const w = h * 0.2;
      const shaft = new THREE.CylinderGeometry(w * 0.75, w, h, 6);
      shaft.translate(0, h / 2, 0);
      const tip = new THREE.ConeGeometry(w * 0.75, h * 0.32, 6);
      tip.translate(0, h + h * 0.16, 0);
      const c = new THREE.Group();
      const mat = this.tipMat(col);
      const facetMat = toonMat(col, { shiny: true });
      const body = new THREE.Mesh(shaft, facetMat);
      const point = new THREE.Mesh(tip, mat);
      c.add(body, point);
      inked(body, 1.4);
      inked(point, 1.4);
      c.position.set(r.range(-24, 24) * s, 10 * s, r.range(-14, 14) * s);
      c.rotation.set(r.range(-0.4, 0.4), r.range(0, 6), (i === 0 ? 0 : 1) * r.range(-0.6, 0.6));
      g.add(c);
    }
    const hl = halo(col, 260 * s, 0.35);
    hl.position.set(0, 60 * s, 20);
    g.add(hl);
    this.glows.push({ halo: hl, k: 0.35, ph: r.range(0, 6) });
    g.position.set(x, 0, z);
    this.group.add(g);
  }

  mushroom(x, z, s, color) {
    const g = new THREE.Group();
    const stem = carve(new THREE.CylinderGeometry(6, 9, 34, 6), this.rng, 1.2);
    stem.translate(0, 17, 0);
    g.add(part(stem, 0xe9dcc8, { ink: 1.4 }));
    const capGeo = new THREE.SphereGeometry(24, 7, 4, 0, Math.PI * 2, 0, Math.PI / 2);
    const capMat = glowMat(color);
    const cap = new THREE.Mesh(capGeo, capMat);
    cap.position.y = 30;
    cap.scale.set(1, 0.7, 1);
    g.add(cap);
    const hl = halo(color, 120, 0.4);
    hl.position.set(0, 32, 8);
    g.add(hl);
    g.scale.setScalar(s);
    g.position.set(x, 0, z);
    this.group.add(g);
    this.glows.push({ mat: capMat, base: new THREE.Color(color), ph: x });
    this.bouncers.push({ g, ph: x * 0.01, s });
  }

  bigTrunk(side) {
    const t = new THREE.Group();
    const h = 900;
    t.add(part(this.trunkGeo(h, 46, side * 40), 0x2a1f33, { ink: false }));
    const root = carve(new THREE.DodecahedronGeometry(1, 0), this.rng, 0.15);
    t.add(part(root, 0x2a1f33, { ink: false, scale: [90, 34, 70], pos: [side * 14, 8, 0] }));
    const leaves = carve(new THREE.IcosahedronGeometry(1, 0), this.rng, 0.15);
    t.add(part(leaves, 0x1b4038, { ink: false, scale: [200, 120, 150], pos: [side * -70, 560, 0] }));
    return t;
  }

  flies() {
    const r = this.rng, n = 36;
    const pos = new Float32Array(n * 3), col = new Float32Array(n * 3), base = new Float32Array(n * 3);
    const cols = [new THREE.Color(0xd4ff7a), new THREE.Color(0x8af2ff), new THREE.Color(0xffc2f0)];
    const seeds = [];
    for (let i = 0; i < n; i++) {
      const c = cols[i % cols.length];
      base.set([c.r, c.g, c.b], i * 3);
      seeds.push({ x: r.range(-1100, 1100), y: r.range(40, 320), z: r.range(-700, 60), s: r.range(0.6, 1.4), a: r.range(0, 6), b: r.range(0, 6) });
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    g.setAttribute('color', new THREE.BufferAttribute(col, 3));
    const pts = new THREE.Points(g, new THREE.PointsMaterial({ map: glow(), size: 26, vertexColors: true, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, sizeAttenuation: true }));
    pts.frustumCulled = false;
    this.group.add(pts);
    this.fliesData = { pos, col, base, seeds, pts };
  }

  placeFront(halfW) {
    const hw = (z) => (halfW * (CAM_Z - z)) / (CAM_Z - FRONT_Z);
    const z = FRONT_Z - 20;
    this.frontL.position.set(-hw(z) * 1.12, -40, z);
    this.frontR.position.set(hw(z) * 1.14, -40, z - 10);
  }

  update(t) {
    const ex = this.excite;
    for (const gl of this.glows) {
      const b = 0.82 + 0.18 * Math.sin(t / 700 + gl.ph);
      if (gl.mat) gl.mat.color.copy(gl.base).multiplyScalar(Math.min(1.6, b + ex * 0.7));
      if (gl.halo) gl.halo.material.opacity = gl.k * (b + ex * 1.4);
    }
    for (const m of this.bouncers) {
      const hop = ex > 0.05 ? Math.abs(Math.sin(t / 90 + m.ph)) * ex * 14 : 0;
      m.g.position.y = hop;
      m.g.scale.set(m.s * (1 + hop * 0.004), m.s * (1 - hop * 0.006), m.s * (1 + hop * 0.004));
    }
    for (const m of this.mist) m.m.position.x = Math.sin(t * m.sp + m.ph) * 300;
    const f = this.fliesData;
    if (f) {
      f.seeds.forEach((s, i) => {
        f.pos[i * 3] = s.x + Math.sin((t / 2100) * s.s + s.a) * 70;
        f.pos[i * 3 + 1] = s.y + Math.sin((t / 1300) * s.s + s.b) * 40;
        f.pos[i * 3 + 2] = s.z + Math.cos((t / 2500) * s.s + s.a) * 40;
        const blink = 0.35 + 0.65 * Math.max(0, Math.sin((t / 380) * s.s + s.b * 3));
        f.col[i * 3] = f.base[i * 3] * blink; f.col[i * 3 + 1] = f.base[i * 3 + 1] * blink; f.col[i * 3 + 2] = f.base[i * 3 + 2] * blink;
      });
      f.pts.geometry.attributes.position.needsUpdate = true;
      f.pts.geometry.attributes.color.needsUpdate = true;
    }
  }

  dispose() {
    this.group.traverse((o) => {
      if (o.geometry) o.geometry.dispose();
      if (o.material && o.material.map !== glowTex) o.material.dispose();
    });
  }
}
