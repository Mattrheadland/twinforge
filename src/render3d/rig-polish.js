// v7 character overhaul (Nov 2026): the code-built toys get the same finish as the imported
// ones, and draw in far fewer calls than before.
//
//   polishMaker(flash)  smooth-shaded paint (the modelMat look the imported toys use: real
//                       vertex normals, three cel bands, rim light) instead of one flat
//                       normal per polygon, with the usual ink outline
//   box/ico/cyl/cone    rounder primitives: bevelled boxes, smoother spheres and cylinders.
//                       Low side counts (3 to 5) are kept on purpose: a tricorn brim, a claw,
//                       a spike stay sharp
//   batchRig(rig)       merges every part that never moves on its own into one mesh per paint
//                       (plus one ink outline) inside the nearest group that does move.
//                       A code toy drew 160 to 210 meshes a frame; batched it draws ~30 to 50.
//
// Why batching can't change the picture: which parts move is found by posing the toy through
// every pose the battle uses and watching each part's own transform. A part whose transform
// never changes relative to its parent is baked into that parent's space, so it renders
// exactly where it did. Moving groups (arms, head, cape, jaw) keep their own merged meshes.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import { mergeGeometries, mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { modelMat, inked, inkHullMat } from './toon.js';

// ---------- primitives ----------
export const box = (w, h, d, r) => {
  const m = Math.min(w, h, d);
  const rad = r ?? Math.min(m * 0.22, 4);
  return rad < 0.25 ? new THREE.BoxGeometry(w, h, d) : new RoundedBoxGeometry(w, h, d, 2, rad);
};
const ICO = [3, 4, 5, 5];
export const ico = (d = 1) => new THREE.IcosahedronGeometry(1, ICO[Math.min(3, d)]);
const sides = (s) => (s >= 6 ? Math.max(20, s * 2) : s === 5 ? 14 : s);
export const cyl = (rt, rb, h, s = 7, hs = 1, open = false, t0 = 0, tl = Math.PI * 2) => new THREE.CylinderGeometry(rt, rb, h, sides(s), hs, open, t0, tl);
export const cone = (r, h, s = 5) => new THREE.ConeGeometry(r, h, sides(s));
export const torus = (r, tube, rs, ts, arc = Math.PI * 2) => new THREE.TorusGeometry(r, tube, Math.max(8, rs * 2), Math.max(16, ts * 2), arc);
export const capsule = (r, len, cs = 6, rs = 16) => new THREE.CapsuleGeometry(r, len, cs, rs);

// ---------- paint ----------
const PAINTS = new Map();
export function paint(color, flash, shiny = false) {
  const k = `${color}|${shiny ? 1 : 0}`;
  let byFlash = PAINTS.get(flash);
  if (!byFlash) PAINTS.set(flash, (byFlash = new Map()));
  if (!byFlash.has(k)) {
    const m = modelMat({ color, flash, shiny, smooth: true }); // same paint as the imported toys: 10 cel steps, vivid sat
    m.userData.paint = k;
    byFlash.set(k, m);
  }
  return byFlash.get(k);
}

// Same call shape as roster-rigs.js maker(): P(geo, color, { pos, rot, scale, ink, shiny })
export function polishMaker(flash) {
  return (geo, color, o = {}) => {
    const m = new THREE.Mesh(geo, o.mat || paint(color, flash, !!o.shiny));
    if (o.scale) m.scale.set(...o.scale);
    if (o.pos) m.position.set(...o.pos);
    if (o.rot) m.rotation.set(...o.rot);
    if (o.ink !== false) inked(m, o.ink ?? 3);
    return m;
  };
}

// ---------- batching ----------
// every pose value the battle choreography feeds a rig (game/director.js, render/fighter.js)
const SAMPLE_POSES = (() => {
  const out = [];
  const eyes = ['open', 'angry', 'happy', 'squint', 'closed', 'swirl'];
  const mouths = ['smile', 'open', 'o', 'grit', 'flat'];
  const poses = [undefined, 'victory', 'tired'];
  const actions = ['idle', 'attack', 'hit', 'win', 'special', 'guard'];
  for (let i = 0; i < 18; i++) {
    out.push({
      t: 137 + i * 977, action: actions[i % actions.length], eyes: eyes[i % eyes.length], mouth: mouths[i % mouths.length],
      pose: poses[i % 3], armF: [-0.2, 1.2, -1][i % 3], armB: [0.25, -0.8, 1.1][i % 3], headBob: [0, 3, -2][i % 3],
      hurt: i % 4 === 1 ? 0.8 : 0, fly: i % 5 === 2 ? 1 : 0, lunge: [0, 40, 90, -30][i % 4], shield: i % 6 === 3 ? 1 : 0,
      puff: i % 4 === 2 ? 1 : 0, tail: i % 3 === 1 ? 0.3 : 0, charge: i % 5 === 1 ? 1 : 0, cannon: i % 2, lean: i % 3 ? 0.2 : 0,
    });
  }
  return out;
})();

const _m = new THREE.Matrix4();
function sig(o) { return o.matrix.elements.map((v) => v.toFixed(4)).join(',') + (o.visible ? 'v' : 'h'); }

// Which objects move relative to their parent across the battle's poses.
function findMoving(rig) {
  const all = [];
  rig.root.traverse((o) => { if (o !== rig.root) all.push(o); });
  const first = new Map();
  const moving = new Set();
  for (const p of SAMPLE_POSES) {
    rig.apply(p);
    for (const o of all) {
      o.updateMatrix();
      const s = sig(o);
      if (!first.has(o)) first.set(o, s);
      else if (first.get(o) !== s) moving.add(o);
    }
  }
  return moving;
}

function bakeBody(mesh, toHost) {
  const src = mesh.geometry;
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', src.getAttribute('position').clone());
  g.setAttribute('normal', src.getAttribute('normal').clone());
  if (src.index) g.setIndex(src.index.clone());
  const out = g.index ? g.toNonIndexed() : g;
  out.applyMatrix4(toHost); // normals follow (applyMatrix4 uses the normal matrix)
  if (toHost.determinant() < 0) {
    // mirrored part: flip the winding so it stays front-facing
    const p = out.getAttribute('position'), n = out.getAttribute('normal');
    for (let i = 0; i < p.count; i += 3) {
      for (const a of [p, n]) { const x = a.getX(i + 1), y = a.getY(i + 1), z = a.getZ(i + 1); a.setXYZ(i + 1, a.getX(i + 2), a.getY(i + 2), a.getZ(i + 2)); a.setXYZ(i + 2, x, y, z); }
    }
  }
  return out;
}

const _n = new THREE.Vector3(), _p = new THREE.Vector3();
function bakeHull(hull, toHost) {
  const src = hull.geometry, thick = hull.material.uniforms.uThick.value;
  const pos = src.getAttribute('position'), nrm = src.getAttribute('normal');
  const out = new Float32Array(pos.count * 3);
  for (let i = 0; i < pos.count; i++) {
    _p.fromBufferAttribute(pos, i).addScaledVector(_n.fromBufferAttribute(nrm, i), thick).applyMatrix4(toHost);
    out[i * 3] = _p.x; out[i * 3 + 1] = _p.y; out[i * 3 + 2] = _p.z;
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(out, 3));
  if (src.index) g.setIndex(src.index.clone());
  const o = g.index ? g.toNonIndexed() : g;
  if (toHost.determinant() < 0) {
    const p = o.getAttribute('position');
    for (let i = 0; i < p.count; i += 3) { const x = p.getX(i + 1), y = p.getY(i + 1), z = p.getZ(i + 1); p.setXYZ(i + 1, p.getX(i + 2), p.getY(i + 2), p.getZ(i + 2)); p.setXYZ(i + 2, x, y, z); }
  }
  return o;
}

const MIN_INK_R = 3.2;
const _s = new THREE.Vector3();
function worldRadius(o) {
  if (!o.geometry.boundingSphere) o.geometry.computeBoundingSphere();
  o.getWorldScale(_s);
  return o.geometry.boundingSphere.radius * Math.max(Math.abs(_s.x), Math.abs(_s.y), Math.abs(_s.z));
}

// Merges the rig's static toon parts. Returns { before, after } mesh counts.
export function batchRig(rig) {
  const moving = findMoving(rig);
  rig.apply({ t: 0, action: 'idle', eyes: 'open', mouth: 'smile' });
  rig.root.updateMatrixWorld(true);
  // host = nearest ancestor that moves (or the root): parts are baked into its space
  const hostOf = (o) => { let h = o.parent; while (h !== rig.root && !moving.has(h)) h = h.parent; return h; };
  const groups = new Map(); // host -> { bodies: Map(paintKey -> {mat, list}), hulls: [] }
  const gone = [];
  let before = 0;
  rig.root.traverse((o) => { if (o.isMesh) before++; });
  rig.root.traverse((o) => {
    if (!o.isMesh || o.name === 'ink' || moving.has(o) || !o.material?.userData?.paint) return;
    if (o.children.some((c) => c.name !== 'ink')) return; // carries something else: leave it
    const host = hostOf(o);
    const inv = new THREE.Matrix4().copy(host.matrixWorld).invert();
    const g = groups.get(host) || groups.set(host, { bodies: new Map(), hulls: [] }).get(host);
    const k = o.material.userData.paint;
    (g.bodies.get(k) || g.bodies.set(k, { mat: o.material, list: [] }).get(k)).list.push(bakeBody(o, _m.multiplyMatrices(inv, o.matrixWorld).clone()));
    // tiny trims (rivets, buttons, studs) skip their own outline: at phone size it's a smudge, and it doubles their triangles
    if (worldRadius(o) >= MIN_INK_R) for (const c of o.children) if (c.name === 'ink') g.hulls.push(bakeHull(c, new THREE.Matrix4().multiplyMatrices(inv, c.matrixWorld)));
    gone.push(o);
  });
  for (const o of gone) o.parent.remove(o);
  for (const [host, g] of groups) {
    for (const b of g.bodies.values()) {
      const merged = mergeVertices(mergeGeometries(b.list), 1e-4);
      const m = new THREE.Mesh(merged, b.mat);
      m.name = 'batch';
      host.add(m);
    }
    if (g.hulls.length) {
      const ink = new THREE.Mesh(mergeGeometries(g.hulls), inkHullMat(0));
      ink.name = 'ink-batch';
      ink.raycast = () => {};
      host.add(ink);
    }
  }
  for (const o of gone) o.traverse((c) => c.geometry && c.geometry.dispose());
  let after = 0;
  rig.root.traverse((o) => { if (o.isMesh) after++; });
  return { before, after };
}
