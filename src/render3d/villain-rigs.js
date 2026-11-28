// Code-built low-poly rigs for the four new original toys (handoff 2026-10-14):
// Capt'n Crookhook, Jack-Knife, Big Bad Wolfgang and Galactic Hunter (was Commander Payne).
// Conventions as in roster-rigs.js: ~190 units tall, feet at y = 0, facing +x,
// camera side is +z, posed by the same values the battle choreography animates
// (armF/armB, headBob, eyes, mouth, pose, t). They stand in until Astra's
// sheets come back and the Hunyuan models are imported (models.js).
import * as THREE from 'three';
import { glowMat } from './toon.js';
import { group, faceCanvas, faceUpdater, paintEyes, paintMouth } from './roster-rigs.js';
// v7: smooth paint, rounder primitives and static-part batching (rig-polish.js)
import { polishMaker as maker, box, ico, cyl, cone, batchRig } from './rig-polish.js';

const INK = '#14111A';

// A painted face that hugs a round head: a patch of a sphere instead of a flat
// plane, so it never floats off the surface when the toy turns.
function sphereDecal(parent, r, arcW, arcH, cw, ch, pos, scale = [1, 1, 1]) {
  const fc = faceCanvas(cw, ch);
  const geo = new THREE.SphereGeometry(r, 28, 20, Math.PI - arcW / 2, arcW, Math.PI / 2 - arcH / 2, arcH);
  const m = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({
    map: fc.tex, transparent: true, alphaTest: 0.4, depthWrite: false,
    polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
  }));
  m.position.set(...pos);
  m.scale.set(...scale);
  m.renderOrder = 2;
  parent.add(m);
  return fc;
}

function baseApply(rig, p) {
  if (rig.armF) rig.armF.rotation.z = -(p.armF ?? -0.2) + (rig.armFRest || 0);
  if (rig.armB) rig.armB.rotation.z = -(p.armB ?? 0.25) + (rig.armBRest || 0);
  if (rig.head) rig.head.position.y = rig.headY + (p.headBob || 0);
  const tired = p.pose === 'tired';
  rig.root.rotation.z = tired ? 0.12 : 0;
  if (rig.head) rig.head.rotation.z = tired ? -0.18 : 0;
}

// eight-point star badge, extruded, facing +x
function starBadge(outer, inner, depth, points = 8) {
  const s = new THREE.Shape();
  for (let i = 0; i < points * 2; i++) {
    const r = i % 2 ? inner : outer, a = Math.PI / 2 + (i * Math.PI) / points;
    const x = Math.cos(a) * r, y = Math.sin(a) * r;
    i ? s.lineTo(x, y) : s.moveTo(x, y);
  }
  s.closePath();
  const g = new THREE.ExtrudeGeometry(s, { depth, bevelEnabled: false });
  g.translate(0, 0, -depth / 2);
  g.rotateY(Math.PI / 2);
  return g;
}


// v6 (Founder, 2026-10-16): "each of the new 4 needs a unique body shape and build".
// Astra's sheets drew all four on one blocky template; these rigs keep each costume but
// give every toy its own body plan, checked with scripts/silhouette-sheet.mjs:
// (body shapes from the Founder's references; outfits and colours from the poster):
//   Crookhook        stocky, broad-chested pirate on short sturdy legs, long open coat
//   Jack-Knife       very tall and thin, legs over half his height, long spidery arms
//   Wolfgang         lean, muscular upright wolf on long reverse-jointed legs, long arms
//   Galactic Hunter  walking fortress: huge spiked pauldrons, small sunken helmet, wide stance

const UP = new THREE.Vector3(0, 1, 0);
// a tapered limb from point a to point b (local to `parent`)
function seg(P, parent, a, b, r0, r1, color, o = {}) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b);
  const d = new THREE.Vector3().subVectors(B, A);
  const m = P(cyl(r1, r0, d.length(), o.sides || 6), color, { ink: o.ink, shiny: o.shiny });
  m.position.copy(A).addScaledVector(d, 0.5);
  m.quaternion.setFromUnitVectors(UP, d.normalize());
  parent.add(m);
  return m;
}
// rig-space position of a point given in some part's local space (root is identity at build)
function anchorAt(root, obj, x = 0, y = 0, z = 0) {
  root.updateMatrixWorld(true);
  return obj.localToWorld(new THREE.Vector3(x, y, z));
}

// ======================= Capt'n Crookhook =======================
// v8 sculpt helpers (Crookhook only). They build smooth, closed, thick shells so coat
// panels, cuffs, the tricorn and the sash have real edges and depth, and take a crisp
// ink outline like carved wood.

// smooth r(y) through [y, r] control points (y ascending)
function crookProfile(pts) {
  const s = new THREE.SplineCurve(pts.map(([y, r]) => new THREE.Vector2(y, r))).getPoints(240);
  return (y) => {
    if (y <= s[0].x) return s[0].y;
    for (let i = 1; i < s.length; i++) {
      if (s[i].x >= y) { const a = s[i - 1], b = s[i]; return a.y + ((b.y - a.y) * (y - a.x)) / (b.x - a.x || 1); }
    }
    return s[s.length - 1].y;
  };
}

// concat non-indexed geometries (position + normal)
function crookMerge(geos) {
  let n = 0;
  for (const g of geos) n += g.getAttribute('position').array.length;
  const p = new Float32Array(n), q = new Float32Array(n);
  let o = 0;
  for (const g of geos) { p.set(g.getAttribute('position').array, o); q.set(g.getAttribute('normal').array, o); o += g.getAttribute('position').array.length; }
  const out = new THREE.BufferGeometry();
  out.setAttribute('position', new THREE.BufferAttribute(p, 3));
  out.setAttribute('normal', new THREE.BufferAttribute(q, 3));
  return out;
}

// A closed slab over a (u, v) patch: at(u, v) -> [x, y, z, dx, dy, dz] gives the outer surface
// point and its outward direction; the inner face sits `t` inside. Smooth faces, flat rims.
// closedU wraps u into a ring. t = 0 gives a single outer skin; inner = false drops the
// inner face of a part that lies flat on another (rims stay, so the edge keeps its depth).
function crookSlab(at, nu, nv, t, closedU = false, inner = true) {
  const cu = closedU ? nu : nu + 1, V = cu * (nv + 1);
  const out = new Float32Array(V * 3), inn = new Float32Array(V * 3);
  for (let j = 0; j <= nv; j++) for (let i = 0; i < cu; i++) {
    const k = (j * cu + i) * 3, [x, y, z, dx, dy, dz] = at(i / nu, j / nv), l = Math.hypot(dx, dy, dz) || 1;
    out[k] = x; out[k + 1] = y; out[k + 2] = z;
    inn[k] = x - (dx / l) * t; inn[k + 1] = y - (dy / l) * t; inn[k + 2] = z - (dz / l) * t;
  }
  const id = (i, j) => j * cu + (i % cu);
  const v3 = (a, k) => new THREE.Vector3(a[k * 3], a[k * 3 + 1], a[k * 3 + 2]);
  const tri = [];
  for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = id(i, j), b = id(i + 1, j), c = id(i, j + 1), d = id(i + 1, j + 1); tri.push(a, b, d, a, d, c); }
  // which way is out: test a middle quad against the outward direction
  const mi = Math.floor(nu / 2), mj = Math.floor(nv / 2), a0 = id(mi, mj);
  const n0 = new THREE.Vector3().crossVectors(v3(out, id(mi + 1, mj)).sub(v3(out, a0)), v3(out, id(mi + 1, mj + 1)).sub(v3(out, a0)));
  const outward = t > 0 ? v3(out, a0).sub(v3(inn, a0)) : (() => { const r = at(mi / nu, mj / nv); return new THREE.Vector3(r[3], r[4], r[5]); })();
  const flip = n0.dot(outward) < 0;
  const skin = (arr, rev) => {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(arr.slice(), 3));
    const ix = tri.slice();
    if (flip !== rev) for (let i = 0; i < ix.length; i += 3) { const s = ix[i + 1]; ix[i + 1] = ix[i + 2]; ix[i + 2] = s; }
    g.setIndex(ix);
    g.computeVertexNormals();
    return g.toNonIndexed();
  };
  const parts = [skin(out, false)];
  if (t > 0) {
    if (inner) parts.push(skin(inn, true));
    const rim = [], edge = (p, q, inner) => {
      const Op = v3(out, p), Oq = v3(out, q), Ip = v3(inn, p), Iq = v3(inn, q);
      const n = new THREE.Vector3().crossVectors(Oq.clone().sub(Op), Iq.clone().sub(Op));
      const quad = n.dot(Op.clone().sub(v3(out, inner))) >= 0 ? [Op, Oq, Iq, Op, Iq, Ip] : [Op, Iq, Oq, Op, Ip, Iq];
      for (const v of quad) rim.push(v.x, v.y, v.z);
    };
    for (let i = 0; i < nu; i++) { edge(id(i, 0), id(i + 1, 0), id(i, 1)); edge(id(i, nv), id(i + 1, nv), id(i, nv - 1)); }
    if (!closedU) for (let j = 0; j < nv; j++) { edge(id(0, j), id(0, j + 1), id(1, j)); edge(id(nu, j), id(nu, j + 1), id(nu - 1, j)); }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(rim, 3));
    g.computeVertexNormals();
    parts.push(g);
  }
  return crookMerge(parts);
}

// a smooth tube along points, radius r(u) (number, [r0, r1] or function), no caps
function crookTube(pts, r, rs = 8, segs = 0, closed = false) {
  const curve = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)), closed, 'centripetal');
  const n = segs || Math.max(10, pts.length * 5);
  const fr = curve.computeFrenetFrames(n, closed), P = new THREE.Vector3(), pos = [], ix = [];
  const rad = typeof r === 'function' ? r : Array.isArray(r) ? (u) => r[0] + (r[1] - r[0]) * u : () => r;
  for (let i = 0; i <= n; i++) {
    curve.getPointAt(i / n, P);
    const R = rad(i / n), N = fr.normals[i], B = fr.binormals[i];
    for (let k = 0; k < rs; k++) {
      const a = (k / rs) * Math.PI * 2, c = Math.cos(a) * R, s = Math.sin(a) * R;
      pos.push(P.x + c * N.x + s * B.x, P.y + c * N.y + s * B.y, P.z + c * N.z + s * B.z);
    }
  }
  for (let i = 0; i < n; i++) for (let k = 0; k < rs; k++) {
    const a = i * rs + k, b = i * rs + ((k + 1) % rs), c = (i + 1) * rs + k, d = (i + 1) * rs + ((k + 1) % rs);
    ix.push(a, b, c, b, d, c);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(ix);
  g.computeVertexNormals();
  return g;
}

// point a part's local +x along `dir`
const crookX = new THREE.Vector3(1, 0, 0);
function crookFace(m, dir) { m.quaternion.setFromUnitVectors(crookX, new THREE.Vector3(...dir).normalize()); return m; }

// Body (Founder's reference, 2026-10-16): a stocky, heavy-set pirate. Very broad chest
// and shoulders, thick arms held away from the body, big cuffs and hands, a long coat
// open at the front that flares below the hips, short sturdy legs in a wide stance, big
// boots. Outfit and colours from the poster: teal coat, gold epaulets and cuffs, red
// sash, cream shirt, big black tricorn with a teal plume, white beard, eyepatch, silver
// hook. He sways his weight from boot to boot and puffs his chest.
// v8 (Nov 2026): sculpted barrel chest and coat (lapels, piping, flared tails with a back
// vent and pocket flaps), shaped sleeves with big flared cuffs and lace, real boots with
// turned-down tops and heels, a carved tricorn with a curled, braided brim, a fuller
// forked beard and handlebar moustache, a 3D eyepatch, a tapered hook and a curved cutlass.
export function buildCrookhook(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const TEAL = 0x1f8a8a, TEAL2 = 0x176b6b, GOLD = 0xffc914, RED = 0xd7263d, CREAM = 0xf0e2c0, SKIN = 0xe0a878;
  const SILVER = 0xc4cad8, HAT = 0x22202a, BOOT = 0x2a2430, PANTS = 0x3a2a24, STEEL = 0x7d8798, WHITE = 0xeef0f5;
  const TAN = 0x8a5a3c, BLADE = 0xdde6f2;
  const B1 = new THREE.IcosahedronGeometry(1, 1), B2 = new THREE.IcosahedronGeometry(1, 2), B3 = new THREE.IcosahedronGeometry(1, 3);
  const PI = Math.PI, smooth = (x) => { const c = Math.min(1, Math.max(0, x)); return c * c * (3 - 2 * c); };
  const gold = (geo, o = {}) => P(geo, GOLD, { shiny: true, ink: false, ...o });

  // ---------- legs: short, thick, wide apart; knee breeches into big turned-down boots ----------
  const pantsG = new THREE.LatheGeometry([[0.1, 28], [11.5, 29], [12.4, 38], [12.8, 46], [14, 56], [14.2, 62], [11, 67], [0.1, 68]].map(([r, y]) => new THREE.Vector2(r, y)), 16);
  const shaftG = new THREE.LatheGeometry([[0.1, 4], [11, 5], [11.6, 14], [12.2, 24], [12.6, 33], [0.1, 34]].map(([r, y]) => new THREE.Vector2(r, y)), 16);
  const cuffG = crookSlab((u, v) => { const a = u * PI * 2, r = 17.5 - 4.6 * v + 0.5 * Math.sin(a * 6) * (1 - v); return [Math.cos(a) * r, 40 - 12 * v, Math.sin(a) * r, Math.cos(a), 0.35, Math.sin(a)]; }, 24, 2, 1.8, true);
  const footG = new THREE.CapsuleGeometry(1, 1.5, 4, 14); footG.rotateZ(PI / 2);
  for (const z of [-19, 19]) {
    const lg = group(root, 0, 0, z);
    lg.rotation.x = z > 0 ? -0.07 : 0.07;
    lg.add(P(pantsG, PANTS));
    lg.add(P(shaftG, BOOT, { shiny: true }));
    lg.add(P(cuffG, TAN, { ink: 1.6 })); // turned-down top, lighter leather lining
    // foot: sculpted instep and toe, heel block and sole
    lg.add(P(footG, BOOT, { scale: [9.2, 8, 11.5], pos: [8, 7.5, 0], rot: [0, 0, -0.1], shiny: true }));
    lg.add(P(box(27, 3, 21, 0), HAT, { pos: [14, 1.5, 0], ink: 1.4 }));
    lg.add(P(box(11, 7, 17, 0), HAT, { pos: [-4, 3.5, 0], ink: 1.4 })); // heel
    lg.add(P(box(3, 4, 22, 0), BOOT, { pos: [11, 11.5, 0], rot: [0, 0, -0.5], ink: 1 })); // instep strap
    lg.add(gold(new THREE.TorusGeometry(3.6, 1.1, 4, 4), { pos: [13, 13, 0], rot: [0, PI / 2, PI / 4], ink: 0.8 }));
  }
  root.add(P(B2, PANTS, { scale: [24, 13, 31], pos: [0, 64, 0] }));

  // `upper` carries everything from the hips up, so he can sway his weight
  const upper = group(root, 0, 62, 0);
  const SX = 0.84; // torso and coat depth vs width
  const Rt = crookProfile([[-8, 0.1], [-6, 22], [-2, 28], [4, 29.5], [12, 31], [24, 36], [40, 41], [54, 42], [64, 40], [71, 35.5], [77, 26], [81, 15], [83, 0.1]]);
  const tp = (a, y, d = 0) => { const r = Rt(y) + d; return [SX * r * Math.cos(a), y, r * Math.sin(a), Math.cos(a) / SX, 0, Math.sin(a)]; };
  const openT = crookProfile([[0, 0.3], [24, 0.31], [44, 0.38], [62, 0.52], [80, 0.8]]);
  const lapW = (y) => (y < 28 ? 0 : y < 62 ? 0.46 * smooth((y - 28) / 34) : 0.46 - ((y - 62) / 14) * 0.2);

  // ---------- coat skirt: open at the front, flared tails, deeper at the back, a back vent ----------
  const SK_Y = 16, SK_L = 38;
  const skR = (v, a) => (32.5 + 20 * Math.pow(v, 1.8)) * (1 + 0.03 * v * Math.sin(7 * a));
  const skOpen = (v) => 0.36 + 0.62 * Math.pow(v, 1.3), skVent = (v) => Math.max(0, (v - 0.45) / 0.55) * 0.13;
  const skY = (v, a) => -v * (SK_L + (7 * (1 - Math.cos(a))) / 2);
  const skPt = (a, v, d = 0) => { const r = skR(v, a) + d; return [SX * r * Math.cos(a), skY(v, a), r * Math.sin(a), Math.cos(a) / SX, 0.5, Math.sin(a)]; };
  const skirt = group(upper, 0, SK_Y, 0);
  for (const s of [1, -1]) {
    const aAt = (u, v) => { const a0 = skOpen(v), a1 = PI - skVent(v); return s * (a0 + u * (a1 - a0)); };
    skirt.add(P(crookSlab((u, v) => skPt(aAt(u, v), v), 16, 6, 2.4), TEAL, { ink: 2.2 }));
    // gold piping: front edge, hem, vent edge
    const front = [], hem = [], vent = [];
    for (let i = 0; i <= 10; i++) { const v = 0.12 + (i / 10) * 0.88; front.push(skPt(aAt(0, v), v, 0.3).slice(0, 3)); }
    for (let i = 0; i <= 16; i++) hem.push(skPt(aAt(i / 16, 1), 1, 0.1).slice(0, 3).map((c, k) => (k === 1 ? c + 0.6 : c)));
    for (let i = 0; i <= 5; i++) { const v = 0.45 + (i / 5) * 0.55; vent.push(skPt(aAt(1, v), v, 0.3).slice(0, 3)); }
    skirt.add(gold(crookTube(front, 1.2, 4, 20)));
    skirt.add(gold(crookTube(hem, 1.6, 4, 32)));
    skirt.add(gold(crookTube(vent, 1.0, 4, 10)));
    // pocket flap with piping and three buttons
    const fa = s * 1.5, flap = (u, v) => { const a = fa + s * (u - 0.5) * 0.56, vv = 0.33 + v * 0.13; return skPt(a, vv, 2.2 + 0.4 * v); };
    skirt.add(P(crookSlab(flap, 8, 3, 1.8, false, false), TEAL2, { ink: 1.2 }));
    const fl = [];
    for (let i = 0; i <= 8; i++) fl.push(flap(i / 8, 1).slice(0, 3));
    skirt.add(gold(crookTube(fl, 0.9, 4, 12)));
    for (const u of [0.22, 0.5, 0.78]) { const p = flap(u, 0.6); skirt.add(crookFace(gold(B1, { scale: [1.4, 2.1, 2.1], pos: [p[0] + p[3] * 1.2, p[1], p[2] + p[5] * 1.2], ink: false }), [p[3], 0, p[5]])); }
    // back waist buttons
    const bp = skPt(PI + s * 0.16, 0.3, 0.8);
    skirt.add(crookFace(gold(B1, { scale: [1.6, 3, 3], pos: bp.slice(0, 3), ink: false }), [bp[3], 0, bp[5]]));
  }
  // sash tails hang over the coat on his hook side, ending in gold fringe
  for (const [a0, len, da] of [[0.9, 0.62, -0.08], [1.06, 0.5, 0.1]]) {
    const tail = (u, v) => { const vv = 0.06 + v * len, a = a0 + da * v + (u - 0.5) * 0.13; return skPt(a, vv, 2.6 + 1.2 * Math.sin(v * 3)); };
    skirt.add(P(crookSlab(tail, 3, 8, 1.6, false, false), RED, { ink: 1.3 }));
    for (let i = 0; i < 4; i++) { const p = tail((i + 0.5) / 4, 1); skirt.add(gold(cone(1.3, 6, 4), { pos: [p[0], p[1] - 2.8, p[2]], rot: [0, 0, PI], ink: 0.5 })); }
  }

  // ---------- torso: barrel chest under the open coat ----------
  const chest = group(upper, 0, 0, 0);
  const pr = [];
  for (let y = -8; y <= 83; y += 5) pr.push(new THREE.Vector2(Math.max(0.1, Rt(y)), y));
  chest.add(P(new THREE.LatheGeometry(pr, 28), TEAL, { scale: [SX, 1, 1] }));
  // cream shirt down the opening, with gold studs
  chest.add(P(crookSlab((u, v) => { const y = -5 + v * 87, w = openT(y) + 0.07; return tp(-w + u * 2 * w, y, 0.35); }, 10, 20, 0), CREAM, { ink: false }));
  for (const y of [24, 33, 42]) { const p = tp(0, y, 1); chest.add(gold(B1, { scale: [1.3, 1.8, 1.8], pos: p.slice(0, 3), ink: false })); }
  for (const s of [1, -1]) {
    // lapels: folded-back, thick, darker teal, gold piped
    const lap = (u, v) => { const y = 28 + v * 48, a = openT(y) + u * lapW(y); return tp(s * a, y, 2.7); };
    chest.add(P(crookSlab(lap, 5, 10, 2.3, false, false), TEAL2, { ink: 1.6 }));
    const edge = [];
    for (let y = 2; y <= 76; y += 4) edge.push(tp(s * (openT(y) + lapW(y)), y, y < 28 ? 0.9 : 2.9).slice(0, 3));
    chest.add(gold(crookTube(edge, 1.2, 4, 36)));
    // buttons beside the lapel
    for (const y of [22, 32, 42, 52]) {
      const p = tp(s * (openT(y) + lapW(y) + 0.17), y, 0.9);
      chest.add(crookFace(gold(B1, { scale: [1.6, 3, 3], pos: p.slice(0, 3), ink: 0.8 }), [p[3], 0, p[5]]));
    }
  }
  // standing collar at the back of the neck
  const col = (u, v) => { const a = 0.95 + u * (2 * PI - 1.9), y = 71 + v * 14, r = (Rt(71) + 0.6) * (1 - v) + 23 * v; return [SX * r * Math.cos(a), y, r * Math.sin(a), Math.cos(a), 0.6, Math.sin(a)]; };
  chest.add(P(crookSlab(col, 20, 2, 2), TEAL2, { ink: 1.6 }));
  const ct = [];
  for (let i = 0; i <= 24; i++) ct.push(col(i / 24, 1).slice(0, 3));
  chest.add(gold(crookTube(ct, 1.1, 4, 30)));
  // red sash over the coat waist: soft folds, a big square gold buckle, a knot on his hook side
  const sashR = (y) => Math.max(Rt(y), y < SK_Y ? skR((SK_Y - y) / SK_L, 0) : 0);
  chest.add(P(crookSlab((u, v) => { const a = u * PI * 2, y = 6 + 14 * v; const r = sashR(y) + 1.6 + 1.3 * Math.sin(v * PI) + 0.35 * Math.cos(v * 4 * PI); return [SX * r * Math.cos(a), y, r * Math.sin(a), Math.cos(a) / SX, 0, Math.sin(a)]; }, 32, 3, 2.2, true, false), RED, { ink: 1.6 }));
  const bx = SX * (sashR(13) + 3.6);
  chest.add(gold(new THREE.TorusGeometry(6.2, 1.8, 4, 4), { pos: [bx + 0.4, 13, 0], rot: [0, PI / 2, PI / 4], ink: 1.2 }));
  chest.add(gold(box(1.6, 9, 1.6, 0), { pos: [bx + 1.4, 13, 0], ink: 0.6 }));
  { const r = sashR(12) + 4.5; chest.add(P(B2, RED, { scale: [5.5, 6.5, 6], pos: [SX * r * Math.cos(0.95), 11, r * Math.sin(0.95)], ink: 1.3 })); }

  // ---------- head: short thick neck, big white beard down the chest ----------
  const HEADY = 98; // in `upper` space
  const head = group(upper, 8, HEADY, 0);
  const skull = P(B3, SKIN, { scale: [19, 21, 19] });
  head.add(skull);
  head.add(P(B3, SKIN, { scale: [7.2, 6.5, 8], pos: [20.5, -5, 0], ink: 1.6 })); // big round nose
  for (const z of [-19, 19]) head.add(P(B1, SKIN, { scale: [4, 6, 3], pos: [-2, -1, z], ink: 1.2 }));
  head.add(gold(new THREE.TorusGeometry(3.2, 0.8, 4, 12), { pos: [-1.5, -8.5, 20.5], ink: 0.6 })); // earring
  for (const z of [-1, 1]) { // silver side hair, two carved locks a side
    head.add(P(B1, SILVER, { scale: [9, 9, 6.5], pos: [-9, 0, z * 16], ink: 1.4 }));
    head.add(P(B1, SILVER, { scale: [7, 8, 5.5], pos: [-14, -8, z * 14], rot: [0, 0, 0.4], ink: 1.2 }));
  }
  // 3D eyepatch over his right eye (canvas left), strap under the hat
  const pd = new THREE.Vector3(18.8, 2.5, 5.0).normalize();
  head.add(crookFace(P(B2, HAT, { scale: [2.2, 6.4, 6.6], pos: [pd.x * 20.4, 2 + pd.y * 20.4, pd.z * 20.4], ink: 1.2 }), pd.toArray()));
  const strap = new THREE.TorusGeometry(20.3, 0.9, 4, 32);
  const sv = new THREE.Vector3(0.3, 0.75, -0.6).normalize(), sn = new THREE.Vector3().crossVectors(pd, sv).normalize();
  const strapM = P(strap, HAT, { pos: [0, 2, 0], ink: 0.6 });
  strapM.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), sn);
  head.add(strapM);
  // beard: a full jaw, carved locks, a handlebar moustache, a forked point with gold rings
  head.add(P(B2, WHITE, { scale: [17, 16, 23], pos: [9, -17, 0], ink: 2 }));
  const beard = group(head, 14, -26, 0);
  beard.add(P(B2, WHITE, { scale: [13, 18, 18], pos: [4, -8, 0], ink: 1.8 }));
  for (const z of [-1, 1]) beard.add(P(B2, WHITE, { scale: [10, 15, 9], pos: [1, -6, z * 12], rot: [z * -0.2, 0, 0.1], ink: 1.5 }));
  for (const [z, l] of [[-9, 13], [-3, 15], [3, 15], [9, 13]]) beard.add(P(B1, WHITE, { scale: [3.4, l, 3.6], pos: [11.5, -9, z], rot: [z * 0.02, 0, 0.18], ink: 1 }));
  for (const z of [-1, 1]) {
    beard.add(P(cone(6.5, 20, 6), WHITE, { pos: [7, -29, z * 5], rot: [z * -0.22, 0, PI + 0.22], ink: 1.5 }));
    beard.add(gold(new THREE.TorusGeometry(3.6, 1.2, 4, 10), { pos: [6.2, -27, z * 5.2], rot: [PI / 2 + z * 0.22, -0.22, 0], ink: 0.8 }));
  }
  for (const z of [-1, 1]) {
    const m = [[25.6, -11.2, 0], [25.4, -12, z * 5], [23.6, -11.6, z * 11], [20.6, -7.5, z * 16], [18, -2.5, z * 18.5], [17.6, 0.5, z * 17.6]];
    head.add(P(crookTube(m, (u) => 4.6 * (1 - u) + 0.9 + 1.4 * Math.sin(u * PI), 7, 16), WHITE, { ink: 1 }));
  }
  const face = sphereDecal(head, 19.6, 1.5, 1.3, 180, 160, [0, 2, 0]);
  const updFace = faceUpdater(face, (g, W, H, e, m, t) => {
    g.clearRect(0, 0, W, H);
    g.save(); g.translate(0, H * 0.06); g.scale(1, 0.62); paintEyes(g, W, H, e, { iris: '#2F8FD0', lid: '#E0A878', brow: '#C4CAD8', size: H * 0.31, gap: W * 0.17 }, t); g.restore();
    g.strokeStyle = '#EEF0F5'; g.lineWidth = H * 0.085; g.lineCap = 'round';
    g.beginPath(); g.moveTo(W * 0.16, H * 0.17); g.lineTo(W * 0.46, H * 0.24); g.stroke();
    g.beginPath(); g.moveTo(W * 0.54, H * 0.25); g.lineTo(W * 0.86, H * 0.15); g.stroke();
    g.save(); g.translate(0, H * 0.58); g.scale(1, 0.42); paintMouth(g, W, H, m, { inside: '#7A1E2A' }); g.restore();
  });

  // ---------- tricorn: domed crown, three walls turned up to crisp points, gold-braided rim ----------
  const hat = group(head, -3, 20, 0);
  hat.scale.setScalar(1.38);
  hat.add(P(new THREE.LatheGeometry([[0.1, -1], [17.6, -1], [18, 4], [17.2, 14], [15, 20], [10, 23.5], [0.1, 24.5]].map(([r, y]) => new THREE.Vector2(r, y)), 28), HAT));
  const corner = (a) => Math.pow(1 - Math.abs(Math.sin(1.5 * (a - PI / 3))), 2.2);
  const wall = (a, v) => { const c = corner(a), r = 17.4 + v * (3.5 + 16 * c) + 3.4 * v * v * v, y = -1.5 + v * (14.5 + 6 * c); return [Math.cos(a) * r, y, Math.sin(a) * r, Math.cos(a), 0.25 - 0.5 * v, Math.sin(a)]; };
  hat.add(P(crookSlab((u, v) => wall(u * 2 * PI, v), 54, 3, 2.2, true), HAT, { ink: 1.5 }));
  const rim = [];
  for (let i = 0; i < 72; i++) { const p = wall((i / 72) * 2 * PI, 1); rim.push([p[0] - Math.cos((i / 72) * 2 * PI) * 1.1, p[1] + 0.3, p[2] - Math.sin((i / 72) * 2 * PI) * 1.1]); }
  hat.add(gold(crookTube(rim, 1.6, 4, 72, true)));
  // gold anchor badge on the front wall
  const anchor = group(hat, 21.6, 8.5, 0);
  anchor.rotation.z = -0.3;
  anchor.add(gold(box(2, 11, 2.4, 0), { ink: 0.8 }));
  anchor.add(gold(box(2, 2.2, 9, 0), { pos: [0, 3.2, 0], ink: 0.8 }));
  anchor.add(gold(new THREE.TorusGeometry(1.8, 0.7, 4, 10), { pos: [0, 7.2, 0], rot: [0, PI / 2, 0], ink: 0.6 }));
  const ac = new THREE.TorusGeometry(4.6, 1.1, 5, 14, PI); ac.rotateY(PI / 2); ac.rotateX(PI);
  anchor.add(gold(ac, { pos: [0, -2.6, 0], ink: 0.8 }));
  for (const z of [-1, 1]) anchor.add(gold(cone(1.8, 3.6, 4), { pos: [0, -2.2, z * 4.8], rot: [z * -0.6, 0, 0], ink: 0.6 }));
  // teal ostrich plume: a gold quill arcing up and back with fronds on both sides
  const plume = group(hat, -12, 18, 5);
  const fe = group(plume, 0, 0, 0);
  fe.rotation.z = -0.5; // plume.rotation.z (about 0.5) swings it back to this shape
  const quill = new THREE.CatmullRomCurve3([[0, -3, 0], [-5, 6, 0], [-15, 13, 0], [-28, 15.5, 0], [-41, 13, 0], [-51, 6, 0]].map((q) => new THREE.Vector3(...q)));
  fe.add(gold(crookTube(quill.getPoints(8).map((q) => q.toArray()), [1.4, 0.5], 4, 24)));
  const PL = [TEAL, 0x2fb5b5, 0x5fd6d0];
  for (let i = 0; i < 7; i++) {
    const u = 0.1 + i * 0.128, q = quill.getPointAt(u), tg = quill.getTangentAt(u), ang = Math.atan2(tg.y, tg.x);
    for (const s of [-1, 1]) {
      const l = 12 - i * 0.7, w = 5.4 - i * 0.35, off = s * (w * 0.55);
      fe.add(P(B1, PL[Math.min(2, Math.floor(i / 3))], { scale: [l, w, 2.4], pos: [q.x - Math.sin(ang) * off - tg.x * 3, q.y + Math.cos(ang) * off - tg.y * 3, s * 0.6], rot: [0, 0, ang - s * 0.55], ink: 1 }));
    }
  }

  // ---------- arms: thick shaped sleeves, gold epaulets, big flared cuffs with lace ----------
  const sleeveG = new THREE.LatheGeometry([[0.1, -48], [11.4, -47], [12.4, -39], [12, -29], [13.4, -19], [14.6, -9], [14.4, -1], [11, 5], [0.1, 7]].map(([r, y]) => new THREE.Vector2(r, y)), 18);
  const armCuffG = crookSlab((u, v) => { const a = u * PI * 2, r = 18 - 4.4 * v; return [Math.cos(a) * r, -40 - 14 * v, Math.sin(a) * r, Math.cos(a), 0.3, Math.sin(a)]; }, 24, 2, 2.2, true);
  const bandG = crookSlab((u, v) => { const a = u * PI * 2, r = 17 - 4.4 * (0.24 + v * 0.14) + 0.7; return [Math.cos(a) * r, -43.4 - 2 * v, Math.sin(a) * r, Math.cos(a), 0, Math.sin(a)]; }, 24, 1, 0.8, true, false);
  const laceG = crookSlab((u, v) => { const a = u * PI * 2, r = 12 + 2.6 * v + 1.1 * v * Math.sin(a * 10); return [Math.cos(a) * r, -54 - 5 * v, Math.sin(a) * r, Math.cos(a), -0.4, Math.sin(a)]; }, 24, 1, 1.2, true);
  const fringeG = cyl(1.3, 1.0, 9, 4);
  const arm = (z, back) => {
    const pv = group(upper, 0, 70, z);
    const c = back ? TEAL2 : TEAL;
    pv.add(P(B2, c, { scale: [15.5, 15, 14.5] }));
    pv.add(P(sleeveG, c, { rot: [0, 0, 0.05] }));
    for (const s of [-1, 1]) pv.add(P(B1, TEAL2, { scale: [1.2, 1.4, 7], pos: [10.4, -28 + s * 2.5, 0], rot: [0, 0, s * 0.25], ink: false })); // elbow creases
    // epaulet: domed gold board, braided rim, star and fringe
    pv.add(gold(B2, { scale: [16.5, 5, 16], pos: [1, 11.5, 0], ink: 1.4 }));
    pv.add(gold(new THREE.TorusGeometry(15.6, 1.4, 4, 28), { pos: [1, 10, 0], rot: [PI / 2, 0, 0], ink: 0.8 }));
    pv.add(gold(starBadge(6, 2.6, 1.6, 5), { pos: [1, 16.6, 0], rot: [0, 0, PI / 2], ink: 0.8 }));
    for (let i = 0; i < 12; i++) { const a = (i / 12) * PI * 2; pv.add(gold(fringeG, { pos: [1 + Math.sin(a) * 16.4, 4.5, Math.cos(a) * 16.4], ink: false })); }
    pv.add(gold(armCuffG, { ink: 1.6, rot: [0, 0, 0.05] }));
    pv.add(P(bandG, TEAL2, { ink: false, rot: [0, 0, 0.05] }));
    pv.add(P(laceG, CREAM, { ink: 1, rot: [0, 0, 0.05] }));
    return pv;
  };
  const armB = arm(-52, true), armF = arm(52, false);
  // hook hand: steel socket with a gold band and a tapered silver hook
  armF.add(P(cyl(9.2, 7.8, 12, 8), STEEL, { pos: [3, -62, 0], shiny: true, ink: 1.4 }));
  armF.add(gold(new THREE.TorusGeometry(9, 1.3, 4, 16), { pos: [3, -57.5, 0], rot: [PI / 2, 0, 0.05], ink: 0.6 }));
  for (let i = 0; i < 4; i++) { const a = (i / 4) * PI * 2 + PI / 4; armF.add(gold(B1, { scale: [1.4, 1.4, 1.4], pos: [3 + Math.cos(a) * 8.6, -63, Math.sin(a) * 8.6], ink: false })); }
  const hookPts = [[3, -66, 0], [3.5, -76, 0], [7, -86, 0], [15, -90, 0], [22, -86, 0], [24.5, -78, 0], [23, -72, 0]];
  armF.add(P(crookTube(hookPts, (u) => 4 - 3.2 * u * u, 7, 24), SILVER, { shiny: true, ink: 1.4 }));
  armF.add(P(cone(1.1, 4.5, 5), SILVER, { pos: [22.4, -70.2, 0], rot: [0, 0, 0.35], shiny: true, ink: 0.8 }));
  // sword hand: a big fist round a curved cutlass with a gold knuckle-bow guard
  armB.add(P(B2, SKIN, { scale: [10, 9.5, 10.5], pos: [3, -63, 0], ink: 1.4 }));
  for (let i = 0; i < 4; i++) armB.add(P(B1, SKIN, { scale: [3.6, 3.4, 3.2], pos: [9.5 + i * 1.1, -66.5 + i * 2.4, -5.5], ink: 0.9 }));
  armB.add(P(B2, SKIN, { scale: [3.4, 6, 3.4], pos: [8, -58, 6], rot: [0, 0, -0.9], ink: 0.9 }));
  const cut = group(armB, 3, -63, 0);
  const bl = new THREE.Shape();
  bl.moveTo(-2.2, 6);
  for (let y = 6; y <= 62; y += 7) bl.lineTo(2.4 + 2.4 * ((y - 6) / 56) - 0.0016 * (y - 6) ** 2, y);
  bl.lineTo(-2.6 - 0.0019 * 62 * 62 + 0.5, 72);
  for (let y = 62; y >= 6; y -= 7) bl.lineTo(-2.2 - 0.0016 * (y - 6) ** 2, y);
  const blG = new THREE.ExtrudeGeometry(bl, { depth: 1.6, bevelEnabled: true, bevelThickness: 0.7, bevelSize: 0.7, bevelSegments: 1 });
  blG.translate(0, 0, -0.8);
  cut.add(P(blG, BLADE, { shiny: true, ink: 1.1 }));
  cut.add(gold(B1, { scale: [5.5, 2.2, 7], pos: [0, 5, 0], ink: 1 }));
  cut.add(gold(crookTube([[4, 5, 0], [8, 0, 0], [8, -8, 0], [4, -13, 0]], 1.1, 6, 16), { ink: 0.8 }));
  cut.add(P(cyl(2.2, 2.2, 11, 6), PANTS, { pos: [0, -3, 0], ink: 1 }));
  cut.add(gold(B1, { scale: [2.8, 2.8, 2.8], pos: [0, -9.5, 0], ink: 0.8 }));
  cut.rotation.z = -1.15;

  const rig = {
    root, head, faceParts: [skull, hat], headY: HEADY, armF, armB, armFRest: 0.05, armBRest: 0.05,
    anchors: {
      head: anchorAt(root, head, 6, 0, 0), top: anchorAt(root, hat, -2, 34, 0),
      center: anchorAt(root, chest, 0, 38, 0), muzzle: anchorAt(root, head, 22, -6, 0),
    },
    headR: 50,
  };
  rig.apply = (p) => {
    baseApply(rig, p);
    updFace(p);
    const t = p.t || 0;
    const hurt = p.hurt ? Math.sin(t / 30) * 0.05 * Math.min(1, p.hurt) : 0;
    upper.rotation.x = Math.sin(t / 800) * 0.025; // weight from boot to boot
    upper.rotation.z = (p.pose === 'victory' ? -0.12 : 0) + hurt;
    upper.position.y = 62 + Math.sin(t / 400) * 0.8;
    chest.scale.set(1 + Math.sin(t / 420) * 0.012, 1, 1 + Math.sin(t / 420) * 0.018);
    armF.rotation.x = -0.24; armB.rotation.x = 0.24; // thick arms held away from the body
    beard.rotation.z = Math.sin(t / 420) * 0.06 + (p.fly ? -0.25 : 0);
    plume.rotation.z = 0.5 + Math.sin(t / 360) * 0.08;
    skirt.rotation.z = Math.sin(t / 380) * 0.03 - (p.fly ? 0.25 : 0) - Math.min(0.3, Math.abs(p.lunge || 0) / 250);
  };
  return rig;
}

// ======================= Jack-Knife face =======================
function paintPumpkinFace(g, W, H, eyes, mouth, t) {
  g.clearRect(0, 0, W, H);
  const glow = '#FFB21A', core = '#FFF6C8'; // poster: warm candle-orange glow
  g.lineJoin = 'round'; g.lineCap = 'round';
  const fillGlow = (path) => {
    g.save();
    g.shadowColor = glow; g.shadowBlur = H * 0.08;
    g.fillStyle = glow; path(); g.fill();
    g.shadowBlur = 0;
    g.strokeStyle = '#3A1A08'; g.lineWidth = H * 0.035; path(); g.stroke();
    g.restore();
  };
  const ey = H * 0.3, er = H * 0.13;
  for (const side of [-1, 1]) {
    const x = W / 2 + side * W * 0.2, inner = -side;
    if (eyes === 'open' || eyes === 'angry') {
      const ang = eyes === 'angry';
      fillGlow(() => {
        g.beginPath();
        g.moveTo(x - er, ey + er * 0.8);
        g.lineTo(x + er, ey + er * 0.8);
        if (ang) { g.lineTo(x + inner * er, ey - er * 0.05); g.lineTo(x - inner * er, ey - er * 0.95); }
        else g.lineTo(x, ey - er * 1.05);
        g.closePath();
      });
      g.fillStyle = core; g.beginPath(); g.arc(x - (ang ? inner * er * 0.2 : 0), ey + er * 0.35, er * 0.22, 0, Math.PI * 2); g.fill();
    } else if (eyes === 'happy') {
      fillGlow(() => { g.beginPath(); g.moveTo(x - er, ey + er * 0.4); g.quadraticCurveTo(x, ey - er * 1.3, x + er, ey + er * 0.4); g.quadraticCurveTo(x, ey - er * 0.3, x - er, ey + er * 0.4); g.closePath(); });
    } else if (eyes === 'squint') {
      fillGlow(() => { g.beginPath(); g.moveTo(x - inner * er, ey - er * 0.8); g.lineTo(x + inner * er * 0.9, ey); g.lineTo(x - inner * er, ey + er * 0.8); g.lineTo(x - inner * er * 0.6, ey); g.closePath(); });
    } else if (eyes === 'closed') {
      fillGlow(() => { g.beginPath(); g.moveTo(x - er, ey); g.quadraticCurveTo(x, ey + er * 0.9, x + er, ey); g.quadraticCurveTo(x, ey + er * 0.4, x - er, ey); g.closePath(); });
    } else if (eyes === 'swirl') {
      g.save(); g.shadowColor = glow; g.shadowBlur = H * 0.06; g.strokeStyle = glow; g.lineWidth = H * 0.03;
      g.beginPath();
      for (let a = 0; a < 13; a += 0.35) { const rr = a * er * 0.075, px = x + Math.cos(a + t / 110) * rr, py = ey + Math.sin(a + t / 110) * rr; a ? g.lineTo(px, py) : g.moveTo(px, py); }
      g.stroke(); g.restore();
    }
  }
  // nose: little triangle
  fillGlow(() => { g.beginPath(); g.moveTo(W / 2 - W * 0.04, H * 0.5); g.lineTo(W / 2 + W * 0.04, H * 0.5); g.lineTo(W / 2, H * 0.42); g.closePath(); });
  // mouth: carved zig-zag grin in different shapes
  const mx0 = W * 0.2, mx1 = W * 0.8, my = H * 0.66;
  if (mouth === 'o') {
    fillGlow(() => { g.beginPath(); g.ellipse(W / 2, my + H * 0.04, W * 0.07, H * 0.1, 0, 0, Math.PI * 2); });
  } else if (mouth === 'flat') {
    fillGlow(() => { g.beginPath(); g.moveTo(W * 0.32, my); g.lineTo(W * 0.68, my); g.lineTo(W * 0.68, my + H * 0.05); g.lineTo(W * 0.32, my + H * 0.05); g.closePath(); });
  } else {
    const open = mouth === 'open' ? 0.2 : mouth === 'grit' ? 0.12 : 0.1;
    const lift = mouth === 'smile' ? H * 0.08 : 0;
    fillGlow(() => {
      g.beginPath();
      g.moveTo(mx0, my - lift);
      // top edge with teeth notches
      const n = 6;
      for (let i = 1; i <= n; i++) {
        const x = mx0 + ((mx1 - mx0) * i) / n;
        const curve = Math.sin((Math.PI * i) / n) * lift;
        g.lineTo(x - (mx1 - mx0) / n / 2, my - lift + curve + (i % 2 ? H * 0.06 : 0));
        g.lineTo(x, my - lift + Math.sin((Math.PI * i) / n) * lift * 0 + (i === n ? 0 : curve * 0.2));
      }
      g.quadraticCurveTo(W / 2, my + H * open + lift * 2.2, mx0, my - lift);
      g.closePath();
    });
    if (mouth === 'grit') {
      g.strokeStyle = '#3A1A08'; g.lineWidth = H * 0.03;
      g.beginPath(); g.moveTo(mx0 + W * 0.06, my + H * 0.06); g.lineTo(mx1 - W * 0.06, my + H * 0.06); g.stroke();
    }
  }
}

// ======================= Jack-Knife =======================
// v8 sculpt helpers (Jack-Knife only): lofted cloth, lathed bones, a ribbed pumpkin.

// smooth normals across the duplicated seam / pole vertices of spheres and lathes
function jkSmooth(geo) {
  geo.computeVertexNormals();
  const p = geo.attributes.position, n = geo.attributes.normal, acc = new Map();
  const key = (i) => `${p.getX(i).toFixed(2)},${p.getY(i).toFixed(2)},${p.getZ(i).toFixed(2)}`;
  for (let i = 0; i < p.count; i++) {
    const k = key(i), a = acc.get(k) || [0, 0, 0];
    a[0] += n.getX(i); a[1] += n.getY(i); a[2] += n.getZ(i);
    acc.set(k, a);
  }
  for (let i = 0; i < p.count; i++) {
    const a = acc.get(key(i)), l = Math.hypot(a[0], a[1], a[2]) || 1;
    n.setXYZ(i, a[0] / l, a[1] / l, a[2] / l);
  }
  return geo;
}

// closed surface through a stack of rings (each a closed loop of [x,y,z], same count),
// sides oriented outward, flat caps on both ends (crisp hem edges)
function jkLoft(rings, caps = true) {
  const N = rings[0].length, M = rings.length, pos = [], idx = [];
  for (const r of rings) for (const q of r) pos.push(q[0], q[1], q[2]);
  const C = [0, 0, 0];
  for (let i = 0; i < pos.length; i += 3) { C[0] += pos[i]; C[1] += pos[i + 1]; C[2] += pos[i + 2]; }
  for (let k = 0; k < 3; k++) C[k] /= pos.length / 3;
  const v = (i) => [pos[i * 3] - C[0], pos[i * 3 + 1] - C[1], pos[i * 3 + 2] - C[2]];
  let vol = 0;
  for (let j = 0; j < M - 1; j++) for (let i = 0; i < N; i++) {
    const a = j * N + i, b = j * N + ((i + 1) % N), c = a + N, d = b + N;
    idx.push(a, c, b, b, c, d);
  }
  for (let t = 0; t < idx.length; t += 3) {
    const A = v(idx[t]), B = v(idx[t + 1]), D = v(idx[t + 2]);
    vol += A[0] * (B[1] * D[2] - B[2] * D[1]) - A[1] * (B[0] * D[2] - B[2] * D[0]) + A[2] * (B[0] * D[1] - B[1] * D[0]);
  }
  if (vol < 0) for (let t = 0; t < idx.length; t += 3) { const s = idx[t + 1]; idx[t + 1] = idx[t + 2]; idx[t + 2] = s; }
  if (caps) {
    for (const [j, nb] of [[0, 1], [M - 1, M - 2]]) {
      const ring = rings[j], cen = [0, 0, 0], oth = [0, 0, 0];
      for (const q of ring) for (let k = 0; k < 3; k++) cen[k] += q[k] / N;
      for (const q of rings[nb]) for (let k = 0; k < 3; k++) oth[k] += q[k] / N;
      const base = pos.length / 3;
      pos.push(...cen);
      for (const q of ring) pos.push(...q);
      const S = [0, 0, 0];
      for (let i = 0; i < N; i++) {
        const a = ring[i], b = ring[(i + 1) % N];
        const ax = a[0] - cen[0], ay = a[1] - cen[1], az = a[2] - cen[2], bx = b[0] - cen[0], by = b[1] - cen[1], bz = b[2] - cen[2];
        S[0] += ay * bz - az * by; S[1] += az * bx - ax * bz; S[2] += ax * by - ay * bx;
      }
      const flip = S[0] * (cen[0] - oth[0]) + S[1] * (cen[1] - oth[1]) + S[2] * (cen[2] - oth[2]) < 0;
      for (let i = 0; i < N; i++) {
        const a = base + 1 + i, b = base + 1 + ((i + 1) % N);
        flip ? idx.push(base, b, a) : idx.push(base, a, b);
      }
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  return g;
}

// one ring of a thick cloth band: an arc a0..a1 around (0,0), outer face then inner face.
// f(a, u) -> [y, rx, rz] (u runs 0..1 along the arc)
function jkBand(n, a0, a1, th, f) {
  const out = [], inn = [];
  for (let i = 0; i <= n; i++) {
    const u = i / n, a = a0 + (a1 - a0) * u, [y, rx, rz] = f(a, u);
    out.push([Math.cos(a) * rx, y, Math.sin(a) * rz]);
    inn.push([Math.cos(a) * (rx - th), y, Math.sin(a) * (rz - th)]);
  }
  return out.concat(inn.reverse());
}

// a lathed bone along -y from 0 to -len: knobbly ends, waisted shaft
function jkBone(len, r0, r1, r2, seg = 10) {
  const pts = [
    [0.01, -len], [r2 * 0.7, -len], [r2, -len * 0.95], [r2 * 0.9, -len * 0.86], [r1 * 1.1, -len * 0.7],
    [r1, -len * 0.5], [r1 * 1.08, -len * 0.3], [r0 * 0.9, -len * 0.13], [r0, -len * 0.05], [r0 * 0.7, 0], [0.01, 0],
  ].map(([r, y]) => new THREE.Vector2(r, y));
  return jkSmooth(new THREE.LatheGeometry(pts, seg));
}

// the carved pumpkin: 10 fat lobes with a groove at the front centre (the nose sits in
// it, the eyes on the lobes either side), flattened, dimpled where the stem sits
const JK_LOBES = 10, JK_SQ = 0.84;
function jkPumpkinXYZ(x, y, z, R, off) {
  const l = Math.hypot(x, y, z) || 1;
  x /= l; y /= l; z /= l;
  const rib = Math.abs(Math.sin((JK_LOBES * Math.atan2(z, x)) / 2));
  const s = Math.hypot(x, z);
  const k = (1 - 0.17 * (1 - Math.pow(rib, 0.75)) * Math.min(1, s * 1.4)) * (1 - 0.08 * Math.pow(Math.abs(y), 6));
  const r = R * k + off;
  const dimple = Math.sign(y) * R * 0.16 * Math.pow(Math.max(0, Math.abs(y) - 0.72) / 0.28, 2);
  return [x * r, (y * r - dimple) * JK_SQ, z * r];
}
function jkPumpkinGeo(R, geo, off = 0) {
  const p = geo.attributes.position;
  for (let i = 0; i < p.count; i++) p.setXYZ(i, ...jkPumpkinXYZ(p.getX(i), p.getY(i), p.getZ(i), R, off));
  p.needsUpdate = true;
  return geo;
}
// the painted face, a patch of the same ribbed surface so it hugs the grooves
function jkFaceDecal(parent, R, arcW, arcH, cw, ch) {
  const fc = faceCanvas(cw, ch);
  const geo = jkPumpkinGeo(R, new THREE.SphereGeometry(1, 40, 14, Math.PI - arcW / 2, arcW, Math.PI / 2 - arcH / 2, arcH), 0.5);
  const m = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({
    map: fc.tex, transparent: true, alphaTest: 0.4, depthWrite: false,
    polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
  }));
  m.renderOrder = 2;
  parent.add(m);
  return fc;
}

// a tube along a list of points (vines, piping, chains)
function jkTube(pts, r, seg = 24, rs = 6) {
  return new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((q) => new THREE.Vector3(...q))), seg, r, rs, false);
}

// a long bony finger: three phalanges with knuckles, curling forward, a hooked claw
function jkFinger(P, parent, c, claw, lens, r, curl, side, K1, K0) {
  let g = parent;
  lens.forEach((len, i) => {
    const j = group(g, 0, 0, 0);
    j.rotation.z = i ? curl : 0;
    j.rotation.x = i ? side * 0.08 : 0;
    j.add(P(K0, c, { scale: [r * 1.35, r * 1.25, r * 1.35], ink: 0.6 }));
    j.add(P(new THREE.CylinderGeometry(r * 0.85, r, len, 7, 1, true), c, { pos: [0, -len / 2, 0], ink: 0.6 }));
    const nx = group(j, 0, -len, 0);
    g = nx;
  });
  g.rotation.z = curl * 1.2;
  const cl = new THREE.ConeGeometry(r * 1.05, r * 4.2, 4); cl.translate(0, -r * 2.1, 0); cl.rotateY(Math.PI / 4);
  g.add(P(K0, c, { scale: [r * 1.2, r * 1.1, r * 1.2], ink: 0.6 }));
  g.add(P(cl, claw, { rot: [0, 0, 0.35], scale: [1, 1, 0.75], shiny: true, ink: 0.6 }));
}

// ======================= Jack-Knife =======================
// Body (Founder's reference, 2026-10-16): very tall and very thin. Legs are well over half
// his height, a short narrow torso, narrow shoulders, long thin arms with long spidery
// fingers held a little out from the body, a slight stoop, the head on a thin neck.
// Outfit and colours from the poster: carved pumpkin head, gold vest with buttons over
// the ribs, vine belt, long purple cape with a tall collar, green-and-purple striped
// socks, black buckled boots. Loose, dangly movement; Fold Up folds the long legs.
// v8 (2026-11-28, "skinny"): same body plan, now with presence: lathed bones with knobbly
// joints, a full ribcage over a dark cavity, a sculpted pelvis and spine, bony hands with
// claws, a ribbed pumpkin with a fluted stem, a full folded cape with a high gold-edged
// collar, a fitted vest with piping and buttons, calf-shaped striped socks, curled boots.
export function buildJackKnife(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const BONE = 0xf0e8d0, BONE2 = 0xd8ccae, PUMP = 0xf2781f, STEM = 0x3f7d2c, LEAF = 0x46c25a, VEST = 0xf2b52e,
    PURPLE = 0x6c3fa6, LINING = 0x3b2268, VINE = 0x2e9e44, BOOT = 0x2b2535, GOLD = 0xffc914, CAVITY = 0x2a1838,
    CLAW = 0x30283c, GEM = 0x52f07a;
  const HIP = 114, THIGH = 56, SHIN = 52, REST = 0.06;
  const K0 = new THREE.IcosahedronGeometry(1, 0), K1 = new THREE.IcosahedronGeometry(1, 1), K2 = new THREE.IcosahedronGeometry(1, 2);

  // ---- legs: long lathed femurs, knobbly knees, calf-shaped striped socks, curled boots
  const legs = [];
  const femur = jkBone(THIGH - 3, 4, 3.15, 4.4);
  const sockR = (t) => 3.2 + 1.5 * Math.sin(Math.PI * Math.pow(t, 0.62)) + (1 - t) * 0.35;
  const S0 = -8, S1 = -SHIN + 2, NS = 9;
  const sockPts = [new THREE.Vector2(0.01, S1)];
  for (let i = 10; i >= 0; i--) { const t = i / 10; sockPts.push(new THREE.Vector2(sockR(t), S0 + (S1 - S0) * t)); }
  sockPts.push(new THREE.Vector2(0.01, S0));
  const sock = jkSmooth(new THREE.LatheGeometry(sockPts, 12));
  // boot: a lofted foot with a pointed toe that curls up
  const footRings = [];
  const FX = [[-5.5, 3.4, 6.2, 0], [-2, 4.1, 7, 0], [3, 4.3, 6.4, 0], [8, 3.9, 5, 0.2], [12.5, 3.1, 3.8, 0.9], [16, 2.2, 2.8, 2.2], [19, 1.3, 2, 4.2], [21, 0.5, 1.2, 6.4]];
  for (const [x, w, h, lift] of FX) {
    const ring = [];
    for (let i = 0; i < 20; i++) {
      const a = (i / 20) * Math.PI * 2, ca = Math.cos(a), sa = Math.sin(a);
      const yy = ca < 0 ? -Math.pow(-ca, 0.35) : Math.pow(ca, 0.9);
      ring.push([x - lift * 0.15, -6 + h / 2 + lift + yy * h / 2, sa * w]);
    }
    footRings.push(ring);
  }
  const foot = jkLoft(footRings);
  for (const z of [-8, 8]) {
    const back = z < 0, c = back ? BONE2 : BONE, o = back ? -1 : 1;
    const hip = group(root, 0, HIP, z);
    hip.add(P(K1, c, { scale: [5, 5, 5], ink: 1.1 }));
    hip.add(P(K0, c, { scale: [2.6, 3.4, 2.6], pos: [-1, -5, o * 3.3], ink: 0.9 })); // trochanter
    hip.add(P(femur, c, { pos: [0, -1.5, 0], ink: 1.1 }));
    const knee = group(hip, 0, -THIGH, 0);
    for (const dz of [-2.2, 2.2]) knee.add(P(K1, c, { scale: [4, 3.7, 3.4], pos: [-0.5, 0.8, dz], ink: 1 }));
    knee.add(P(K1, c, { scale: [2.4, 3.3, 3.3], pos: [3.2, 1, 0], ink: 1 })); // kneecap
    knee.add(P(cyl(3.3, 2.9, 6, 5), c, { pos: [0, -3.5, 0], ink: 1 }));
    // sock: folded purple cuff, purple base with green stripes
    knee.add(P(cyl(5.4, 5, 4.4, 6), PURPLE, { pos: [0, -7.2, 0], ink: 1 }));
    knee.add(P(new THREE.TorusGeometry(5.2, 0.9, 6, 18), PURPLE, { pos: [0, -5, 0], rot: [Math.PI / 2, 0, 0], ink: false }));
    knee.add(P(sock, PURPLE, { ink: 1 }));
    for (let i = 1; i < NS; i += 2) {
      const t0 = i / NS, t1 = (i + 1) / NS, h = (S0 - S1) / NS;
      knee.add(P(cyl(sockR(t0) + 0.18, sockR(t1) + 0.18, h, 6, 1, true), VINE, { pos: [0, S0 - h * (i + 0.5), 0], ink: false }));
    }
    const boot = group(knee, 0, -SHIN, 0);
    boot.add(P(foot, BOOT, { shiny: true, ink: 1.1 }));
    boot.add(P(cyl(4.4, 4.2, 9, 6), BOOT, { pos: [-0.5, 1.5, 0], shiny: true, ink: 1 })); // shaft
    boot.add(P(cyl(6, 4.6, 4, 6), BOOT, { pos: [-0.5, 7, 0], shiny: true, ink: 1 }));
    boot.add(P(box(6.5, 2.6, 7.2, 0), BOOT, { pos: [-3.5, -6.6, 0], shiny: true, ink: 0.9 })); // heel
    boot.add(P(new THREE.TorusGeometry(4.4, 0.7, 5, 16), BOOT, { pos: [4.4, -2.6, 0], rot: [0, Math.PI / 2, 0], scale: [1, 0.95, 1], shiny: true, ink: false })); // strap
    boot.add(P(box(1.6, 3.6, 4.2, 0), GOLD, { pos: [6.6, -0.6, 0], rot: [0, 0, -0.5], shiny: true, ink: 0.8 })); // buckle
    boot.add(P(K1, GOLD, { scale: [1.6, 1.6, 1.6], pos: [20.2, 1.6, 0], shiny: true, ink: 0.8 })); // toe bauble
    hip.rotation.x = back ? -0.05 : 0.05;
    legs.push({ hip, knee, boot, back });
  }

  // ---- pelvis, lumbar spine, vine belt
  const body = group(root, 0, HIP, 0);
  for (const s of [-1, 1]) {
    body.add(P(K1, BONE, { scale: [4.2, 6.4, 6.2], pos: [-0.5, 4.5, s * 6.2], rot: [s * 0.55, s * 0.3, 0], ink: 1.1 })); // iliac wing
    body.add(P(K0, BONE2, { scale: [2.4, 2.8, 3], pos: [2.4, -1.6, s * 3.6], ink: 0.9 })); // pubis
  }
  body.add(P(cone(4.4, 9, 6), BONE2, { pos: [-3.2, 1, 0], rot: [0, 0, Math.PI - 0.25], ink: 1 })); // sacrum
  body.add(P(new THREE.TorusGeometry(3.2, 1.2, 8, 16, Math.PI), BONE, { pos: [3.4, -1, 0], rot: [0, Math.PI / 2, Math.PI], ink: 0.9 })); // pubic arch
  for (let i = 0; i < 3; i++) {
    const y = 8 + i * 3.6;
    body.add(P(cyl(3.3, 3.5, 2.6, 5), BONE, { pos: [-1.6, y, 0], ink: 0.9 }));
    body.add(P(box(2.2, 1.6, 9 - i, 0), BONE2, { pos: [-2.4, y, 0], ink: 0.8 }));
    body.add(P(cone(1.4, 4, 4), BONE2, { pos: [-5.2, y - 0.4, 0], rot: [0, 0, Math.PI / 2 + 0.3], ink: 0.8 }));
  }
  const vinePts = [];
  for (let i = 0; i <= 40; i++) { const a = (i / 40) * Math.PI * 2; vinePts.push([Math.cos(a) * 8.6 - 0.6, 6.5 + Math.sin(a * 5) * 0.8, Math.sin(a) * 10.4]); }
  body.add(P(jkTube(vinePts, 1.5, 44, 6), VINE, { ink: 0.9 }));
  const vinePts2 = vinePts.map(([x, y, z], i) => [x * 1.02, y + Math.cos((i / 40) * Math.PI * 10) * 1.1, z * 1.02]);
  body.add(P(jkTube(vinePts2, 0.8, 44, 4), STEM, { ink: false }));
  for (const [a, r] of [[0.7, 0.4], [-0.9, -0.5], [2.3, 1.1], [-2.4, -1]]) {
    body.add(P(cone(3.4, 8, 4), LEAF, { pos: [Math.cos(a) * 9.4, 6, Math.sin(a) * 11], rot: [Math.PI / 2 + r, a, -0.3], scale: [1, 1, 0.35], ink: 0.9 }));
  }
  // gold buckle at the front
  body.add(P(new THREE.TorusGeometry(2.9, 0.9, 6, 4), GOLD, { pos: [8.3, 6.5, 0], rot: [0, Math.PI / 2, Math.PI / 4], shiny: true, ink: 0.8 }));
  body.add(P(box(1, 3.2, 1, 0), GOLD, { pos: [8.6, 6.5, 0], shiny: true, ink: false }));

  // ---- chest: ribcage over a dark cavity, sternum, fitted vest, capelet, collar clasp
  const chest = group(body, -1, 17, 0);
  // the rib profile up the chest: [y, rx, rz]
  const RIBS = [[28, 6.6, 7.6], [23.6, 8, 9.2], [19.2, 8.8, 10], [14.8, 9.1, 10.3], [10.4, 8.8, 10], [6.2, 8, 9.2]];
  chest.add(P(ico(0), CAVITY, { scale: [7.6, 14.5, 9.4], pos: [-0.3, 16.5, 0], ink: false }));
  RIBS.forEach(([y, rx, rz], i) => {
    for (const s of [-1, 1]) {
      const pts = [], a1 = 0.2 + i * 0.07;
      for (let k = 0; k <= 10; k++) {
        const a = 1.6 + (a1 - 1.6) * (k / 10);
        pts.push([Math.cos(a) * rx, y - 2.6 * (1 + Math.cos(a)) * 0.5 + (i > 3 ? 0.8 * (1 + Math.cos(a)) : 0), s * Math.sin(a) * rz]);
      }
      chest.add(P(jkTube(pts, i === 0 ? 1.5 : 1.75, 10, 5), i % 2 ? BONE2 : BONE, { ink: 0.8 }));
    }
  });
  // sternum: manubrium, body, pointed xiphoid
  chest.add(P(box(2.6, 5, 5.6, 0), BONE, { pos: [7.2, 26.6, 0], rot: [0, 0, -0.18], ink: 0.9 }));
  chest.add(P(box(2.4, 13, 3.8, 0), BONE, { pos: [8.3, 17.5, 0], rot: [0, 0, -0.1], ink: 0.9 }));
  chest.add(P(cone(1.9, 4.5, 4), BONE, { pos: [8.9, 9, 0], rot: [Math.PI, Math.PI / 4, 0], scale: [0.7, 1, 1], ink: 0.8 }));
  // thoracic spine behind
  for (let i = 0; i < 6; i++) chest.add(P(cyl(2.8, 3, 3, 5), BONE2, { pos: [-6.5, 3 + i * 5, 0], ink: false }));
  // collarbones
  for (const s of [-1, 1]) seg(P, chest, [7, 29.5, s * 1.5], [1, 31.5, s * 11], 1.6, 1.9, BONE, { ink: 0.8 });

  // the fitted gold vest: wraps the ribs, open at the front in a V, pointed front hems
  const vestAt = (y) => { // rib profile + room for the cloth
    const t = Math.max(0, Math.min(1, (y - 2) / 29));
    const rx = 8.5 + 2 * Math.sin(Math.PI * Math.min(1, t * 1.25)) - (t > 0.8 ? (t - 0.8) * 9 : 0);
    const rz = 10.6 + 2.3 * Math.sin(Math.PI * Math.min(1, t * 1.25)) - (t > 0.8 ? (t - 0.8) * 10 : 0);
    return [rx, rz, 0.34 + t * 0.42];
  };
  const vestRings = [];
  const VY = [-1.5, 4, 11, 18, 25, 30.5];
  VY.forEach((y, j) => {
    const [rx, rz, gap] = vestAt(Math.max(2, y));
    vestRings.push(jkBand(32, gap, Math.PI * 2 - gap, 1.3, (a, u) => {
      let yy = y;
      if (j === 0) { const e = Math.min(u, 1 - u) * (Math.PI * 2 - 2 * gap); yy = 3 - 5.5 * Math.max(0, 1 - e / 1.1); } // pointed tips
      return [yy, rx, rz];
    }));
  });
  chest.add(P(jkLoft(vestRings), VEST, { pos: [-0.4, 0, 0], ink: 1.1 }));
  // purple piping down the front edges and round the hem, gold buttons
  for (const s of [-1, 1]) {
    const edge = [];
    for (const y of [30.5, 27, 23, 18, 13, 8, 4.5]) { const [rx, rz, gap] = vestAt(y); edge.push([Math.cos(gap) * rx - 0.4, y, s * Math.sin(gap) * rz]); }
    { const [rx, rz, gap] = vestAt(2); edge.push([Math.cos(gap) * rx - 0.4, -2.4, s * Math.sin(gap) * rz]); }
    chest.add(P(jkTube(edge, 0.85, 20, 5), PURPLE, { ink: 0.7 }));
    const hem = [];
    for (let k = 0; k <= 10; k++) {
      const [rx, rz, gap] = vestAt(2), a = gap + (Math.PI - gap) * (k / 10), e = (a - gap);
      hem.push([Math.cos(a) * rx - 0.4, 3 - 5.5 * Math.max(0, 1 - e / 1.1), s * Math.sin(a) * rz]);
    }
    chest.add(P(jkTube(hem, 0.8, 14, 5), PURPLE, { ink: 0.7 }));
    for (const y of [7, 13, 19]) {
      const [rx, rz, gap] = vestAt(y), a = gap + 0.3;
      chest.add(P(K1, GOLD, { scale: [1.5, 1.5, 1.1], pos: [Math.cos(a) * (rx + 0.2) - 0.4, y, s * Math.sin(a) * (rz + 0.2)], rot: [0, -s * a, 0], shiny: true, ink: 0.6 }));
    }
    // pocket welt
    const pa = 1.15, [prx, prz] = vestAt(9);
    chest.add(P(box(1, 1.4, 5, 0), PURPLE, { pos: [Math.cos(pa) * (prx + 0.1) - 0.4, 9, s * Math.sin(pa) * (prz + 0.1)], rot: [0, -s * pa + s * Math.PI / 2, 0], ink: false }));
  }

  // purple capelet over the shoulders with pointed scallops and a gold hem
  const capeletRings = [];
  const CL = [[36.5, 6.5, 8.5], [34, 9.5, 13], [30.5, 11.5, 16.6], [27, 12.6, 18.2]];
  CL.forEach(([y, rx, rz], j) => capeletRings.push(jkBand(42, 0.55, Math.PI * 2 - 0.55, 1.4, (a, u) => {
    const sc = j === CL.length - 1 ? Math.pow(Math.abs(Math.sin(u * Math.PI * 7)), 0.7) * 4.5 : 0;
    return [y - sc, rx, rz];
  })));
  chest.add(P(jkLoft(capeletRings), PURPLE, { pos: [-1, 0, 0], ink: 1.2 }));
  const hemTrim = [];
  for (let k = 0; k <= 96; k++) {
    const u = k / 96, a = 0.55 + (Math.PI * 2 - 1.1) * u, sc = Math.pow(Math.abs(Math.sin(u * Math.PI * 7)), 0.7) * 4.5;
    hemTrim.push([Math.cos(a) * 12.7 - 1, 27 - sc + 0.2, Math.sin(a) * 18.3]);
  }
  chest.add(P(jkTube(hemTrim, 0.55, 84, 4), GOLD, { shiny: true, ink: false }));
  // collar clasp: gold ring with a green gem
  chest.add(P(new THREE.TorusGeometry(2.6, 0.8, 6, 14), GOLD, { pos: [6.6, 33.2, 0], rot: [0, Math.PI / 2, 0], shiny: true, ink: 0.8 }));
  chest.add(P(new THREE.IcosahedronGeometry(2.1, 0), GEM, { pos: [6.9, 33.2, 0], scale: [0.8, 1, 1], shiny: true, ink: 0.7 }));

  // ---- neck: a proper cervical spine
  const neck = group(chest, 3, 34, 0);
  for (let i = 0; i < 3; i++) {
    const y = 1.6 + i * 3.6;
    neck.add(P(cyl(2.9, 3.3, 2.8, 5), BONE, { pos: [i * 0.5, y, 0], ink: 0.8 }));
    neck.add(P(box(2, 1.5, 8.4 - i, 0), BONE2, { pos: [i * 0.5 - 0.6, y, 0], ink: 0.7 }));
    neck.add(P(cone(1.2, 3.6, 4), BONE2, { pos: [i * 0.5 - 3.6, y - 0.3, 0], rot: [0, 0, Math.PI / 2 + 0.35], ink: 0.7 }));
  }

  // ---- cape: full, folded, ragged hem, purple lining; high flared collar with gold edge
  const CAPE_A = 1.5, LEN = 84, BACK = Math.PI;
  const cape = group(chest, -5, 33, 0);
  const capeShape = (inset, n) => {
    const rings = [];
    for (let j = 0; j <= 5; j++) {
      const v = j / 5;
      rings.push(jkBand(n, BACK - CAPE_A, BACK + CAPE_A, 1.5, (a, u) => {
        const fold = 1 + (0.02 + 0.09 * v) * Math.cos((a - BACK) * 7.5);
        const rx = (7.5 + 9 * Math.pow(v, 0.8)) * fold - inset, rz = (13 + 11 * Math.pow(v, 0.8)) * fold - inset;
        const tooth = j === 5 ? Math.pow(Math.abs(Math.sin(u * Math.PI * 5.5)), 1.6) * 9 : 0;
        return [-LEN * v - tooth + (j === 0 ? 0 : 0), rx, rz];
      }));
    }
    return jkLoft(rings);
  };
  cape.add(P(capeShape(0, 46), PURPLE, { ink: 1.3 }));
  cape.add(P(capeShape(1.7, 30), LINING, { pos: [0, 0.6, 0], ink: false }));
  // collar: rises behind and beside the pumpkin, three points along the top
  const COL_A = 1.78;
  const colTop = (u) => 31 + 15 * Math.pow(Math.sin(Math.PI * u), 1.3) + 2.5 * Math.pow(Math.abs(Math.sin(u * Math.PI * 4)), 4);
  const collarShape = (inset, th, n) => {
    const rings = [];
    for (let j = 0; j <= 4; j++) {
      const v = j / 4;
      rings.push(jkBand(n, BACK - COL_A, BACK + COL_A, th, (a, u) => {
        const rx = 7 + 15 * Math.pow(v, 1.3) - inset, rz = 9 + 29 * Math.pow(v, 1.25) - inset;
        return [v * colTop(u), rx, rz];
      }));
    }
    return jkLoft(rings);
  };
  cape.add(P(collarShape(0, 1.6, 40), PURPLE, { ink: 1.3 }));
  cape.add(P(collarShape(1.8, 0.6, 28), LINING, { ink: false }));
  const colEdge = [];
  for (let k = 0; k <= 80; k++) {
    const u = k / 80, a = BACK - COL_A + 2 * COL_A * u;
    colEdge.push([Math.cos(a) * 21.2, colTop(u) - 0.3, Math.sin(a) * 37.2]);
  }
  cape.add(P(jkTube(colEdge, 0.7, 60, 4), GOLD, { shiny: true, ink: false }));

  // ---- pumpkin head: ribbed, glossy, fluted curving stem, a leaf and a curly tendril
  const HEADY = 27.5;
  const head = group(neck, 3.5, HEADY, 0);
  const R = 27;
  head.add(P(jkSmooth(jkPumpkinGeo(R, new THREE.SphereGeometry(1, 50, 20))), PUMP, { ink: 1.6 }));
  const TOP = R * JK_SQ * 0.86;
  const stem = new THREE.CylinderGeometry(2.8, 4.6, 14, 20, 6);
  {
    const p = stem.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), z = p.getZ(i), a = Math.atan2(z, x), t = (y + 7) / 14;
      const fl = (1 + 0.16 * Math.cos(a * 6)) * (1 + (t < 0.15 ? (0.15 - t) * 3 : 0));
      p.setXYZ(i, x * fl - 5 * t * t, y + 7, z * fl);
    }
    jkSmooth(stem);
  }
  head.add(P(stem, STEM, { pos: [-1.5, TOP - 2, 0], rot: [0, 0, 0.12], ink: 1.2 }));
  const leaf = new THREE.SphereGeometry(1, 16, 10);
  {
    const p = leaf.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), z = p.getZ(i);
      const tip = Math.max(0, x); // pointed at +x, curled up at the tip
      p.setXYZ(i, x * 9, y * 0.7 + tip * tip * 3.5, z * 5 * (1 - tip * 0.6));
    }
    jkSmooth(leaf);
  }
  head.add(P(leaf, LEAF, { pos: [-9, TOP + 2.5, 6], rot: [0.3, 2.6, 0.25], ink: 0.9 }));
  const curl = [];
  for (let i = 0; i <= 30; i++) { // a spring-curl tendril out of the stem, tilted to face the camera
    const t = i / 30, a = Math.PI + t * Math.PI * 3, r = 6 * (1 - t * 0.7), lx = Math.cos(a) * r + 6, ly = Math.sin(a) * r;
    curl.push([-3 - lx * 0.6, TOP + 5 + ly + t * 3, 2 + lx * 0.8]);
  }
  head.add(P(jkTube(curl, 0.75, 36, 4), STEM, { ink: 0.6 }));
  const face = jkFaceDecal(head, R, 1.75, 1.6, 220, 200);
  const updFace = faceUpdater(face, paintPumpkinFace);

  // ---- arms: long lathed bones, paired forearm bones, bony clawed hands
  const humerus = jkBone(40, 3.5, 2.7, 3.7);
  const forearm = jkBone(33, 2.35, 1.8, 2.45, 8);
  const arm = (z, back) => {
    const pv = group(chest, 1, 31, z);
    const c = back ? BONE2 : BONE, s = back ? -1 : 1;
    pv.add(P(K2, c, { scale: [4.8, 4.8, 4.8], ink: 1.1 }));
    pv.add(P(humerus, c, { pos: [0, -2, 0], ink: 1 }));
    const elbow = group(pv, 0, -44, 0);
    for (const dz of [-1.9, 1.9]) elbow.add(P(K1, c, { scale: [3.3, 3.2, 2.9], pos: [0, 1, dz], ink: 1 }));
    elbow.add(P(K1, c, { scale: [2.6, 3, 2.6], pos: [-2.4, 1.6, 0], ink: 0.9 })); // elbow point
    for (const dz of [-2, 2]) elbow.add(P(forearm, c, { pos: [0, -0.5, dz], rot: [dz > 0 ? -0.03 : 0.03, 0, 0], ink: 0.8 }));
    // wrist and palm
    const hand = group(elbow, 0.6, -35, 0);
    hand.rotation.y = -s * 0.65;
    hand.add(P(K1, c, { scale: [3.2, 2.6, 3], ink: 0.9 }));
    const KX = [[-2.9, -0.32], [-1, -0.1], [1, 0.12], [2.9, 0.34]];
    KX.forEach(([kx, sp], i) => {
      hand.add(P(new THREE.CylinderGeometry(1.15, 1.35, 7, 7, 1, true), c, { pos: [kx * 0.67, -4.2, s * -0.15], rot: [0, 0, Math.atan2(kx * 0.65, 6.5)], ink: 0.6 }));
      const f = group(hand, kx, -7.5, s * -0.3);
      f.rotation.z = sp;
      jkFinger(P, f, c, CLAW, [[6, 5, 4], [7, 5.5, 4.5], [7, 5.5, 4.5], [5.5, 4.5, 3.5]][i], 1.25, 0.2, s, K1, K0);
    });
    const th = group(hand, 2.6, -2, s * -1.2);
    th.rotation.set(s * 0.5, 0, 0.9);
    jkFinger(P, th, c, CLAW, [5, 4], 1.2, 0.15, s, K1, K0);
    pv.userData.elbow = elbow;
    return pv;
  };
  const armB = arm(-12, true), armF = arm(12, false);

  // rest pose: a slight stoop, head a little forward
  const STOOP = -0.12;
  chest.rotation.z = STOOP;
  neck.rotation.z = -0.1;
  head.rotation.z = -STOOP * 1.4;
  const rig = { root, head, headY: HEADY, armF, armB, armFRest: 0.05, armBRest: 0.0 };
  for (const L of legs) { L.hip.rotation.z = REST; L.knee.rotation.z = -2 * REST; L.boot.rotation.z = REST; }
  rig.anchors = {
    head: anchorAt(root, head, 6, 0, 0), top: anchorAt(root, head, -2, TOP + 16, 0),
    center: anchorAt(root, chest, 0, 10, 0), muzzle: anchorAt(root, head, R * 0.9, -6, 0),
  };
  rig.headR = R * 1.45;
  rig.apply = (p) => {
    baseApply(rig, p);
    updFace(p);
    const t = p.t || 0;
    const fold = Math.max(0, Math.min(1, p.shield || 0));
    const hurt = p.hurt ? Math.sin(t / 22) * 0.14 * Math.min(1, p.hurt) : 0;
    const a = REST + Math.sin(t / 300) * 0.02 + fold * 1.05;
    const kick = Math.max(0, Math.min(1, ((p.lunge || 0) - 15) / 60));
    for (const L of legs) {
      const k = !L.back ? kick : 0;
      L.hip.rotation.z = a + k * 1.3;
      L.knee.rotation.z = -2 * a + k * (2 * a + 0.1);
      L.boot.rotation.z = a - k * 0.3;
    }
    body.position.y = HIP - (THIGH + SHIN) * (1 - Math.cos(a));
    for (const L of legs) L.hip.position.y = body.position.y;
    body.rotation.z = -fold * 0.3 + (p.pose === 'victory' ? Math.sin(t / 140) * 0.08 : 0);
    chest.rotation.z = STOOP + Math.sin(t / 650) * 0.03 - fold * 0.35 + hurt * 0.5;
    head.rotation.z = -STOOP * 1.4 + Math.sin(t / 520) * 0.05;
    head.rotation.x = Math.sin(t / 410) * 0.07 + hurt;
    head.position.y -= fold * 16;
    // long arms hang a little out from the body and swing loose
    for (const [pv, ph] of [[armF, 0], [armB, 2.1]]) {
      const sw = Math.sin(t / 470 + ph);
      pv.rotation.x = (pv === armF ? -0.2 : 0.2) + sw * 0.06 + hurt * (ph ? -1 : 1) + fold * (pv === armF ? 0.7 : -0.7);
      pv.userData.elbow.rotation.z = 0.1 + Math.sin(t / 470 + ph - 0.7) * 0.08 + fold * 1.4;
      pv.userData.elbow.rotation.x = pv === armF ? -0.12 : 0.12;
    }
    cape.rotation.z = Math.sin(t / 460) * 0.04 + (p.fly ? 0.35 : 0) + fold * 0.3 - STOOP;
    cape.position.y = 33 - fold * 12; // folded up, the cape gathers so the collar stays round the head
    cape.scale.y = 1 - fold * 0.3;
  };
  return rig;
}

// ======================= Big Bad Wolfgang =======================
// v8 sculpt helpers (Wolfgang only).
// A smooth solid of revolution along +y: pts = [[y, r], ...] from the bottom pole to the top
// pole, squashed by sx (front-back) and sz (side to side). Normals follow the squash exactly.
function wolfLathe(pts, sx = 1, sz = 1, segs = 14) {
  const g = new THREE.LatheGeometry(pts.map(([y, r]) => new THREE.Vector2(r, y)), segs);
  const p = g.attributes.position, n = g.attributes.normal;
  for (let i = 0; i < p.count; i++) {
    p.setXYZ(i, p.getX(i) * sx, p.getY(i), p.getZ(i) * sz);
    const nx = n.getX(i) / sx, ny = n.getY(i), nz = n.getZ(i) / sz, l = Math.hypot(nx, ny, nz) || 1;
    n.setXYZ(i, nx / l, ny / l, nz / l);
  }
  return g;
}
// A sculpted limb from a to b: prof = [[t, r], ...] with t 0..1 along the bone (domed ends
// a little past 0 and 1), so muscles bulge where the profile says, not a straight tube.
function wolfLimb(P, parent, a, b, prof, color, o = {}) {
  const A = new THREE.Vector3(...a), d = new THREE.Vector3(...b).sub(A), len = d.length();
  const m = P(wolfLathe(prof.map(([t, r]) => [t * len, r]), o.sx, o.sz, o.segs || 14), color, { ink: o.ink, shiny: o.shiny });
  m.position.copy(A);
  m.quaternion.setFromUnitVectors(UP, d.normalize());
  parent.add(m);
  return m;
}
// A flat bevelled strip (lapel, piping, braid) from a to b, its thin side facing `out`.
function wolfStrip(P, parent, a, b, w, t, color, out = [1, 0, 0], o = {}) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b);
  const Y = B.clone().sub(A), len = Y.length(); Y.normalize();
  const X = new THREE.Vector3(...out).normalize(); X.addScaledVector(Y, -X.dot(Y)).normalize();
  const Z = new THREE.Vector3().crossVectors(X, Y);
  const m = P(box(t, len, w, o.r ?? Math.min(t, w) * 0.3), color, { ink: o.ink, shiny: o.shiny });
  m.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(X, Y, Z));
  m.position.copy(A).add(B).multiplyScalar(0.5);
  parent.add(m);
  return m;
}
// One band (f0..f1 of the full length, 0 = waist) of the long coat skirt: a flared cone open
// at the front, with cloth folds that deepen toward the hem and tails that hang longer behind.
const WOLF_SKIRT = { rT: 16, rB: 31, h: 62, open: 0.95, vent: 0.07, folds: 11, amp: 0.1, tail: 0.38, sx: 0.9 };
function wolfSkirtXYZ(th, f, rs = 1) {
  const S = WOLF_SKIRT, r = (S.rT + (S.rB - S.rT) * f) * rs * (1 + S.amp * f * Math.sin(th * S.folds));
  const back = Math.max(0, -Math.sin(th));
  return [r * Math.sin(th) * S.sx, -S.h * f * (1 + S.tail * back * back), r * Math.cos(th)];
}
function wolfSkirtBand(t0, t1, f0, f1, rs = 1, flip = false, cols = 22, rows = 6) {
  const pos = [], idx = [];
  for (let j = 0; j <= rows; j++) for (let i = 0; i <= cols; i++) pos.push(...wolfSkirtXYZ(t0 + (t1 - t0) * (i / cols), f0 + (f1 - f0) * (j / rows), rs));
  for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) {
    const a = j * (cols + 1) + i, b = a + 1, c = a + cols + 1, d = c + 1;
    if (flip) idx.push(a, b, c, b, d, c); else idx.push(a, c, b, b, c, d);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  return g;
}

// Epaulette bullion fringe: a flared gold band ridged like a row of twisted cords.
function wolfBullion(rT, rB, h, cords = 22) {
  const g = new THREE.CylinderGeometry(rT, rB, h, cords * 3, 2, true);
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i), th = Math.atan2(x, z);
    const k = 1 + 0.07 * Math.abs(Math.sin((th * cords) / 2)) * (0.5 - y / h);
    p.setXYZ(i, x * k, y, z * k);
  }
  g.computeVertexNormals();
  return g;
}
// Wolfgang's snarl: a wide toothy grin (zigzag teeth, two fangs) instead of the plain tooth box.
function wolfMouth(g, W, H, m) {
  g.clearRect(0, 0, W, H);
  if (m !== 'smile' && m !== 'flat' && m !== 'grit') { paintMouth(g, W, H, m, { inside: '#7A2030', fangs: true }); return; }
  const x0 = W * 0.2, x1 = W * 0.8, yt = H * 0.4, yb = m === 'flat' ? H * 0.58 : H * 0.66;
  g.lineJoin = 'round'; g.lineCap = 'round';
  g.beginPath(); g.moveTo(x0, yt - H * 0.06); g.quadraticCurveTo(W / 2, yt + H * 0.08, x1, yt - H * 0.06); g.quadraticCurveTo(W / 2, yb + H * 0.12, x0, yt - H * 0.06); g.closePath();
  g.fillStyle = '#7A2030'; g.fill();
  g.save(); g.clip();
  g.fillStyle = '#ffffff';
  const n = 6;
  for (let i = 0; i < n; i++) { const a = x0 + ((x1 - x0) * i) / n, b = a + (x1 - x0) / n; g.beginPath(); g.moveTo(a, yt - H * 0.1); g.lineTo(b, yt - H * 0.1); g.lineTo((a + b) / 2, yt + H * 0.1); g.fill(); }
  for (let i = 0; i < n - 1; i++) { const a = x0 + ((x1 - x0) * (i + 0.5)) / n, b = a + (x1 - x0) / n; g.beginPath(); g.moveTo(a, yb + H * 0.12); g.lineTo(b, yb + H * 0.12); g.lineTo((a + b) / 2, yb - H * 0.06); g.fill(); }
  g.restore();
  g.strokeStyle = INK; g.lineWidth = H * 0.08;
  g.beginPath(); g.moveTo(x0, yt - H * 0.06); g.quadraticCurveTo(W / 2, yt + H * 0.08, x1, yt - H * 0.06); g.quadraticCurveTo(W / 2, yb + H * 0.12, x0, yt - H * 0.06); g.closePath(); g.stroke();
}

// Body (Founder's reference, 2026-10-16): a lean, muscular upright wolf. Long
// reverse-jointed wolf legs (he stands on his toes, heel high), a broad chest over a
// narrow waist, a slight forward lean with the head and long muzzle ahead of the chest,
// long arms that reach mid-thigh ending in big clawed hands, pointed ears, a bushy tail.
// Outfit and colours from the poster: grey fur, cream chest ruff, red long coat open at
// the front with black lapels and gold buttons, dark ragged trousers, toothy snarl.
// v8 (Nov 2026, "sculpted, but flashy"): every limb is now a sculpted muscle profile instead
// of a tube: shaped coat sleeves with puffed sleeve heads, gold epaulettes and flared cuffs,
// clawed four-finger hands, digitigrade legs with thigh and calf mass and fur at the hocks,
// toed paws. A tapered muzzle, cheek ruffs, two-tone ears, a layered chest ruff, gold
// frogging and piping, and coat tails with folds and a dark lining.
export function buildWolfgang(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const FUR = 0x7d8494, FUR2 = 0x5d5a72, CREAM = 0xf0ebe0, RED = 0xd01f35, RED2 = 0xa3172b, LINING = 0x4a1226,
    BLACK = 0x24222c, PANTS = 0x363444, PANTS2 = 0x2b2936, GOLD = 0xffc914, EARIN = 0xd47a8e, NOSE = 0x17141c, MOUTH = 0x9a2840;
  const lo = (d) => new THREE.IcosahedronGeometry(1, d);
  const lock = (r, l) => cone(r, l, 4).rotateY(Math.PI / 4).scale(0.42, 1, 1.15); // a flat carved lock of fur
  const HIP = 102;

  // ---------- legs: thigh forward to the knee, calf back to the high hock, long foot to the toes ----------
  const legs = [];
  for (const z of [-13.5, 13.5]) {
    const back = z < 0, pc = back ? PANTS2 : PANTS;
    const hip = group(root, 0, HIP, z);
    const K = [16, -36, 0], H = [-10, -72, 0], B = [6, -96, 0];
    // muscular thigh in the dark trousers: quad mass high and to the front
    wolfLimb(P, hip, [-1, 6, 0], K, [[-0.08, 0], [0, 9.6], [0.12, 12], [0.32, 12.6], [0.6, 11.2], [0.88, 9.4], [1, 8.8], [1.1, 0]], pc, { sx: 1.12, sz: 0.84, segs: 16 });
    const tp = [[0.06, 9.9], [0.32, 12.6], [0.62, 11.1], [0.9, 9.3]].map(([t, r]) => new THREE.Vector3(-1 + 17 * t, 6 - 42 * t, Math.sign(z) * (r * 0.84 + 0.2)));
    hip.add(P(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(tp), 10, 1.05, 5), GOLD, { shiny: true, ink: 0.6 }));
    // ragged hem below the knee: long and short torn points
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * Math.PI * 2, L = i % 2 ? 6 : 9.5;
      hip.add(P(cone(2.8, L, 3), pc, { pos: [K[0] + Math.cos(a) * 8.6, K[1] - 3 - L / 2, Math.sin(a) * 7.6], rot: [-Math.sin(a) * 0.25, 0, Math.PI + Math.cos(a) * 0.25], ink: 0.8 }));
    }
    // wolf calf: fat at the top behind the knee, slim to the hock
    wolfLimb(P, hip, [K[0] + 1, K[1] + 3, 0], H, [[-0.08, 0], [0, 7.6], [0.18, 9], [0.42, 7.4], [0.75, 5.3], [1, 5], [1.1, 0]], FUR, { sx: 1.2, sz: 0.95 });
    hip.add(P(ico(0), FUR, { scale: [6.2, 6.4, 5.6], pos: H, ink: 1.1 })); // hock
    // furry ankle: tufts flaring back off the hock
    for (const [dy, dz, l] of [[3, 0, 11], [-2, -3.5, 9], [-2, 3.5, 9], [7, 0, 8]]) hip.add(P(cone(2.6, l, 4), FUR, { pos: [H[0] - 5, H[1] + dy, dz], rot: [dz * 0.08, 0, 1.25 + dy * 0.03], ink: 0.9 }));
    // long foot (metatarsal) down to the ball of the paw
    wolfLimb(P, hip, H, B, [[-0.1, 0], [0, 5], [0.5, 4.4], [1, 4.8], [1.12, 0]], FUR, { sx: 1.1, sz: 1 });
    const paw = group(hip, B[0], B[1], 0);
    paw.add(P(lo(2), FUR, { scale: [10, 5.4, 8.4], pos: [4, 0.4, 0] }));
    for (const [dz, dx] of [[-6.2, 0], [-2.1, 2], [2.1, 2], [6.2, 0]]) {
      paw.add(P(lo(1), FUR, { scale: [5.2, 3.9, 3.2], pos: [12 + dx, -1.6, dz * 1.05], ink: 1 }));
      paw.add(P(cone(1.6, 7, 4), CREAM, { pos: [18.4 + dx, -2.6, dz * 1.1], rot: [0, 0, -Math.PI / 2 - 0.35], ink: 0.8 }));
    }
    paw.add(P(cone(2.2, 7, 4), FUR, { pos: [-6, 1, 0], rot: [0, 0, Math.PI / 2 + 0.3], ink: 0.8 })); // heel tuft
    legs.push({ hip, back });
  }
  root.add(P(ico(0), PANTS, { scale: [15.5, 13, 20.5], pos: [0, HIP + 2, 0] }));

  // ---------- bushy tail ----------
  const tail = group(root, -14, HIP + 2, 0);
  tail.add(P(lo(2), FUR, { scale: [16, 8.5, 9], pos: [-10, -5, 0], rot: [0, 0, 0.45] }));
  tail.add(P(lo(2), FUR, { scale: [19, 12, 12.5], pos: [-27, -19, 0], rot: [0, 0, 0.75] }));
  tail.add(P(lo(2), CREAM, { scale: [11, 10, 10], pos: [-38, -33, 0], rot: [0, 0, 1.0], ink: 1.6 }));
  for (const [x, y, z, rz, l] of [[-22, -8, 0, 1.0, 14], [-31, -14, 5, 1.25, 12], [-31, -14, -5, 1.25, 12], [-17, -12, 6, 1.6, 10], [-17, -12, -6, 1.6, 10]]) tail.add(P(cone(4, l, 4), FUR, { pos: [x, y, z], rot: [z * 0.06, 0, rz], ink: 1 }));
  for (const [dz, rz] of [[0, 2.45], [4, 2.25], [-4, 2.25]]) tail.add(P(cone(4.4, 12, 4), CREAM, { pos: [-43, -40, dz], rot: [-dz * 0.06, 0, rz], ink: 1 }));

  // ---------- torso: lean V, a slight forward lean ----------
  const LEAN = -0.18;
  const torso = group(root, 0, HIP + 4, 0);
  torso.rotation.z = LEAN;
  const SX = 0.72;
  // chest/coat body profile [torso y, half-width]: narrow waist, deep ribcage, square shoulders
  const CH = [[2, 0], [2, 14.5], [6, 15.5], [14, 16.6], [24, 19.6], [36, 24.6], [48, 28.6], [58, 30.6], [64, 30.2], [69, 27.4], [73, 20], [75, 10], [75.5, 0]];
  const chR = (y) => { for (let i = 1; i < CH.length; i++) if (y <= CH[i][0]) { const [y0, r0] = CH[i - 1], [y1, r1] = CH[i]; return r0 + ((r1 - r0) * (y - y0)) / (y1 - y0 || 1); } return 0; };
  const surf = (y, z, off = 0) => SX * Math.sqrt(Math.max(0, chR(y) ** 2 - z * z)) + off;
  // belt and buckle (static, the chest breathes above it)
  torso.add(P(wolfLathe([[0.5, 0], [0.5, 16.4], [7.5, 16.4], [7.5, 0]], 0.76, 1, 22), BLACK, { pos: [0, 0, 0], ink: 1 }));
  torso.add(P(box(3, 8.6, 10, 1), GOLD, { pos: [12.6, 4, 0], shiny: true, ink: 1 }));
  torso.add(P(box(2, 4.4, 5.4, 0.6), BLACK, { pos: [13.6, 4, 0], ink: false }));
  for (const z of [-5.5, 5.5]) torso.add(P(lo(2), GOLD, { scale: [2.4, 2.8, 2.8], pos: [-11.4, 12, z], shiny: true, ink: 0.8 }));
  // the chest group breathes and puffs (apply scales it)
  const CY = 38;
  const chest = group(torso, 0, CY, 0);
  const cp = (x, y, z) => [x, y - CY, z];
  chest.add(P(wolfLathe(CH.map(([y, r]) => [y - CY, r]), SX, 1, 22), RED));
  // cream fur showing through the open coat, layered into a full ruff under the chin
  chest.add(P(ico(0), CREAM, { scale: [9, 22, 12.5], pos: cp(surf(44, 0, -6), 44, 0), ink: 1.4 }));
  chest.add(P(ico(0), CREAM, { scale: [10, 11, 16], pos: cp(surf(64, 0, -3), 65, 0), ink: 1.4 }));
  for (const [y, zs, l] of [[69, [-13, -6.5, 0, 6.5, 13], 15], [60, [-9.75, -3.25, 3.25, 9.75], 14], [51, [-6.5, 0, 6.5], 13], [42, [-3.25, 3.25], 12], [33, [0], 11]]) {
    for (const z of zs) chest.add(P(lock(5.2, l), CREAM, { pos: cp(surf(y, z, 0.5), y - l * 0.38, z * 1.02), rot: [-z * 0.025, 0, Math.PI - 0.32], ink: 1 }));
  }
  // black lapels with gold piping, gold frogging and buttons on each front panel
  for (const s of [-1, 1]) {
    const lt = [surf(70, 15, 1.2), 70, s * 15], lb = [surf(20, 7.5, 1.2), 20, s * 7.5];
    wolfStrip(P, chest, cp(...lt), cp(...lb), 7.5, 3, BLACK, [1, 0, s * 0.5], { ink: 1.1, r: 0.9 });
    const pt = [surf(70, 19, 1.4), 70.5, s * 19.2], pb = [surf(20, 11.5, 1.4), 19.5, s * 11.4];
    wolfStrip(P, chest, cp(...pt), cp(...pb), 1.5, 3.4, GOLD, [1, 0, s * 0.8], { shiny: true, ink: 0.7, r: 0 });
    for (const [i, y] of [52, 41, 30].entries()) {
      const zIn = 11.5 + (y - 20) * 0.155, zOut = zIn + 7 - i * 1.2;
      wolfStrip(P, chest, cp(surf(y, zIn, 0.6), y, s * zIn), cp(surf(y, zOut, 0.6), y, s * zOut), 1.7, 1.7, GOLD, [1, 0, s * 0.2], { shiny: true, ink: 0.6, r: 0 });
      chest.add(P(lo(2), GOLD, { scale: [2.6, 2.6, 2.6], pos: cp(surf(y, zOut + 1.2, 0.4), y, s * (zOut + 1.2)), shiny: true, ink: 0.8 }));
    }
  }
  // long coat skirt: open at the front so the wolf legs show, split tails behind, gold hem
  const S = WOLF_SKIRT;
  const skirt = group(torso, -2, 8, 0);
  const tA = Math.PI / 2 + S.open, tB = (3 * Math.PI) / 2 - S.vent, tC = (3 * Math.PI) / 2 + S.vent, tD = (5 * Math.PI) / 2 - S.open;
  for (const [a, b] of [[tA, tB], [tC, tD]]) {
    skirt.add(P(wolfSkirtBand(a, b, 0, 0.94, 1), RED2));
    skirt.add(P(wolfSkirtBand(a, b, 0.02, 0.96, 0.95, true), LINING, { ink: false }));
    skirt.add(P(wolfSkirtBand(a, b, 0.92, 1, 1.035, false, 22, 1), GOLD, { shiny: true, ink: 1 }));
    skirt.add(P(wolfSkirtBand(a, b, 0.92, 1, 0.985, true, 22, 1), GOLD, { shiny: true, ink: false }));
  }
  // gold piping down both front edges of the coat
  for (const th of [tA, tD]) {
    const curve = new THREE.CatmullRomCurve3([0, 0.2, 0.4, 0.6, 0.8, 0.95].map((f) => new THREE.Vector3(...wolfSkirtXYZ(th, f, 1.0))));
    skirt.add(P(new THREE.TubeGeometry(curve, 14, 1.3, 6), GOLD, { shiny: true, ink: 0.7 }));
  }
  // high military collar with a gold rim, and the neck
  torso.add(P(cyl(22, 15, 16, 8, 1, false), RED2, { pos: [-6, 70, 0], scale: [0.7, 1, 1.1] }));
  torso.add(P(new THREE.TorusGeometry(22, 1.3, 8, 40), GOLD, { pos: [-6, 78, 0], rot: [Math.PI / 2, 0, 0], scale: [0.7, 1.1, 1], shiny: true, ink: 0.8 }));
  wolfLimb(P, torso, [5, 62, 0], [19, 82, 0], [[-0.1, 0], [0, 12], [0.5, 10.6], [1, 10], [1.1, 0]], FUR, { sx: 1, sz: 1.05 });
  for (const [z, rz] of [[-8, 2.1], [0, 1.9], [8, 2.1]]) torso.add(P(cone(4.5, 14, 4), FUR, { pos: [-2, 84, z], rot: [-z * 0.05, 0, rz], ink: 1 })); // nape fur over the collar

  // ---------- head ----------
  const HEADY = 86;
  const head = group(torso, 26, HEADY, 0);
  head.rotation.z = -LEAN * 0.8;
  const wskull = P(ico(1), FUR, { scale: [20, 19, 20] });
  head.add(wskull);
  // cheek ruffs: pointed fur fanning back from the jaw line (the wolf silhouette head-on)
  for (const s of [-1, 1]) {
    head.add(P(ico(0), CREAM, { scale: [8.6, 7.6, 6.4], pos: [7, -9.5, s * 13], ink: 1.4 }));
    for (const [y, rz, l] of [[-7, 1.95, 15], [-12, 2.45, 13]]) head.add(P(lock(5.4, l), CREAM, { pos: [1, y, s * 15], rot: [-s * 0.5, s * 0.5, rz], ink: 1 }));
    for (const [x, y, rz, rx, l] of [[-3, 1, 1.75, 0.8, 18], [-1, -6, 2.15, 0.95, 17], [2, -12, 2.6, 0.8, 13]]) head.add(P(cone(5.6, l, 4), y < -10 ? CREAM : FUR, { pos: [x, y, s * 16.5], rot: [-s * rx, 0, rz], ink: 1 }));
  }
  // tapered muzzle with a raised bridge, cream lip pads, a glossy nose
  const muz = wolfLathe([[-0.5, 0], [0, 12.2], [8, 11.6], [18, 9.8], [28, 8], [34, 7.2], [37.5, 0]], 0.82, 1, 18); muz.rotateZ(-Math.PI / 2);
  const snoutM = P(muz, FUR, { pos: [10, -4, 0] });
  head.add(snoutM);
  head.add(P(box(30, 5, 7, 2.2), FUR, { pos: [28, 3.2, 0], rot: [0, 0, -0.16], ink: 1 }));
  head.add(P(ico(1), CREAM, { scale: [10.3, 8.2, 10.3], pos: [35, -10, 0], ink: 1.4 })); // upper lip: the mouth paint sits on it
  head.add(P(ico(0), CREAM, { scale: [12, 6, 8.4], pos: [26, -11, 0], ink: 1.2 }));
  head.add(P(ico(0), NOSE, { scale: [5.4, 4.6, 7.4], pos: [46.5, 0.4, 0], rot: [0, 0, -0.2], shiny: true, ink: 1.2 }));
  for (const z of [-5, 5]) head.add(P(cone(1.5, 6, 4), CREAM, { pos: [41.5, -17.6, z], rot: [0, 0, Math.PI], ink: 0.6 })); // upper fangs
  // ears: fur shells with rose insides and a cream tuft, tipped forward
  const ears = [];
  for (const z of [-1, 1]) {
    const ear = group(head, -6, 14, z * 11);
    const tilt = group(ear, 0, 0, 0);
    tilt.rotation.set(z * -0.24, 0, 0.18);
    tilt.add(P(cone(8.4, 29, 4), FUR, { pos: [0, 11.5, 0], rot: [0, Math.PI / 4, 0], scale: [0.62, 1, 1] }));
    tilt.add(P(cone(5.4, 21, 4), EARIN, { pos: [2.6, 9.5, 0], rot: [0, Math.PI / 4, 0], scale: [0.4, 1, 1], ink: false }));
    ears.push(ear);
  }
  head.add(P(cone(4.5, 12, 4), FUR2, { pos: [-5, 20, 0], rot: [0, 0, 0.5], ink: 1.2 }));
  head.add(P(cone(4, 10, 4), FUR2, { pos: [-13, 15, 0], rot: [0, 0, 0.95], ink: 1.1 }));
  // jaw: cream lower jaw, tongue, little fangs
  const jaw = group(head, 18, -14, 0);
  jaw.add(P(wolfLathe([[-0.5, 0], [0, 7.6], [12, 6.6], [22, 4.4], [26.5, 0]], 0.55, 1, 14).rotateZ(-Math.PI / 2), CREAM, { pos: [2, -3.5, 0], ink: 1.4 }));
  jaw.add(P(lo(2), MOUTH, { scale: [10, 2.2, 5], pos: [12, -1.2, 0], ink: false }));
  for (const z of [-4.2, 4.2]) jaw.add(P(cone(1.4, 5, 4), CREAM, { pos: [21, 0.6, z], ink: 0.6 }));
  const eyes = sphereDecal(head, 20.4, 1.45, 0.62, 180, 76, [0, 6, 0], [1, 1, 1]);
  const mouthD = sphereDecal(head, 10.5, 1.7, 1.2, 120, 72, [35, -10, 0], [1, 0.8, 1]);
  const updEyes = faceUpdater(eyes, (g, W, H, e, m, t) => paintEyes(g, W, H, e === 'open' ? 'angry' : e, { iris: '#FFC914', lid: '#7D8494', brow: '#2A2832', size: H * 0.32, gap: W * 0.26 }, t));
  const updMouth = faceUpdater(mouthD, (g, W, H, e, m) => wolfMouth(g, W, H, m));

  // ---------- arms: shaped coat sleeves, epaulettes, flared cuffs, big clawed hands ----------
  const arm = (z) => {
    const s = Math.sign(z);
    const pv = group(torso, 2, 62, z);
    pv.add(P(ico(0), RED, { scale: [12.4, 12.6, 11.6] })); // puffed sleeve head
    // epaulette: gold board and fringe on the outer shoulder
    pv.add(P(cyl(9.2, 10.4, 2.6, 7), GOLD, { pos: [0, 12.4, s * 2], rot: [s * 0.3, 0, 0], shiny: true, ink: 0.9 }));
    pv.add(P(lo(1), RED, { scale: [4.2, 1.4, 4.2], pos: [0, 13.8, s * 2.4], rot: [s * 0.3, 0, 0], ink: 0.6 }));
    pv.add(P(wolfBullion(9.6, 11.6, 6.5), GOLD, { pos: [0, 8.6, s * 2.6], rot: [s * 0.3, 0, 0], shiny: true, ink: 0.7 }));
    // upper sleeve: deltoid into a lean biceps, slimming to the elbow
    wolfLimb(P, pv, [0, 2, 0], [-1.5, -44, 0], [[-0.06, 0], [0, 9], [0.14, 10.8], [0.42, 10.4], [0.72, 8.6], [1, 7.9], [1.08, 0]], RED, { sx: 1.12, sz: 0.94 });
    // forearm sleeve: swells below the elbow, tapers into the cuff
    wolfLimb(P, pv, [-1.5, -42, 0], [3.5, -70, 0], [[-0.08, 0], [0, 7.8], [0.25, 8.9], [0.7, 7.4], [1, 6.9], [1.08, 0]], RED, { sx: 1.08, sz: 0.94 });
    pv.add(P(new THREE.TorusGeometry(8.2, 0.9, 4, 16, Math.PI * 0.9), RED, { pos: [-0.6, -46, 0], rot: [Math.PI / 2, 0, -Math.PI * 0.45 + 0.12], ink: 0.6 })); // fold inside the elbow
    // flared black cuff with gold piping and two buttons
    pv.add(P(cyl(8.2, 10.6, 10, 7), BLACK, { pos: [3.6, -71, 0], ink: 1.3 }));
    pv.add(P(new THREE.TorusGeometry(10.5, 1.1, 4, 22), GOLD, { pos: [3.6, -76, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: 0.6 }));
    pv.add(P(new THREE.TorusGeometry(8.5, 0.9, 4, 22), GOLD, { pos: [3.6, -66.4, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: 0.6 }));
    for (const dy of [-69, -73]) pv.add(P(lo(1), GOLD, { scale: [1.7, 1.7, 1.7], pos: [3.6, dy, s * (dy === -69 ? 9.4 : 10.2)], shiny: true, ink: 0.6 }));
    // fur at the wrist, a lean palm, four curled fingers with long claws and a thumb
    for (let i = 0; i < 6; i++) { const a = (i / 6) * Math.PI * 2; pv.add(P(cone(2.6, 8, 4), FUR, { pos: [3.6 + Math.cos(a) * 6.4, -79, Math.sin(a) * 6.4], rot: [-Math.sin(a) * 0.3, 0, Math.PI + Math.cos(a) * 0.3], ink: 0.7 })); }
    pv.add(P(ico(0), FUR, { scale: [8.2, 10, 9.4], pos: [4, -85, 0] }));
    for (const fz of [-5.4, -1.8, 1.8, 5.4]) {
      const f0 = [6.5, -90, fz], f1 = [9, -98, fz * 1.15], f2 = [8, -104, fz * 1.2];
      wolfLimb(P, pv, f0, f1, [[-0.15, 0], [0, 2.7], [1, 2.3], [1.15, 0]], FUR, { segs: 8, ink: 0.9 });
      wolfLimb(P, pv, f1, f2, [[-0.15, 0], [0, 2.3], [1, 1.9], [1.2, 0]], FUR, { segs: 8, ink: 0.9 });
      pv.add(P(cone(1.7, 10, 4), CREAM, { pos: [7.4, -108, fz * 1.22], rot: [0, 0, Math.PI + 0.15], ink: 0.8 }));
    }
    wolfLimb(P, pv, [6, -83, -s * 6.5], [11, -90, -s * 8], [[-0.15, 0], [0, 2.8], [1, 2.3], [1.2, 0]], FUR, { segs: 8, ink: 0.9 });
    pv.add(P(cone(1.6, 8, 4), CREAM, { pos: [14, -93, -s * 8.6], rot: [0, 0, Math.PI + 0.75], ink: 0.8 }));
    return pv;
  };
  const armB = arm(-32), armF = arm(32);

  const rig = { root, head, faceParts: [wskull, snoutM], headY: HEADY, armF, armB, armFRest: -LEAN * 0.5, armBRest: -LEAN * 0.5 };
  rig.anchors = {
    head: anchorAt(root, head, 14, 0, 0), top: anchorAt(root, head, -4, 44, 0),
    center: anchorAt(root, torso, 0, 30, 0), muzzle: anchorAt(root, head, 50, -4, 0),
  };
  rig.headR = 50;
  rig.apply = (p) => {
    baseApply(rig, p);
    updEyes(p); updMouth(p);
    const t = p.t || 0;
    const puff = p.puff || 0;
    const heave = Math.sin(t / 520);
    torso.rotation.z = LEAN + heave * 0.02 + (p.pose === 'victory' ? 0.22 : 0);
    torso.position.y = HIP + 4 + heave * 1.0;
    chest.scale.set(1 + puff * 0.21 + heave * 0.012, 1 + puff * 0.1, 1 + puff * 0.16 + heave * 0.012);
    const sniff = (t % 4200) < 500 ? Math.sin(((t % 4200) / 500) * Math.PI * 4) * 0.05 : 0;
    head.rotation.z = -LEAN * 0.8 - (p.pose === 'victory' ? 0.5 : 0) + sniff;
    ears.forEach((e, i) => { e.rotation.z = (p.hurt ? 0.5 : 0) + Math.sin(t / 900 + i) * 0.05; });
    tail.rotation.z = Math.sin(t / 300) * 0.14 + (p.tail || 0) + (p.hurt ? -0.4 : 0);
    tail.rotation.x = Math.sin(t / 450) * 0.15;
    jaw.rotation.z = p.mouth === 'open' ? -0.4 : p.mouth === 'o' ? -0.22 : 0;
    armF.rotation.x = -0.14; armB.rotation.x = 0.14;
    skirt.rotation.z = -(p.fly ? 0.3 : 0) - Math.min(0.3, Math.abs(p.lunge || 0) / 250);
    const spring = Math.max(0, Math.min(1, Math.abs(p.lunge || 0) / 70));
    for (const L of legs) L.hip.rotation.z = L.back ? -spring * 0.5 : spring * 0.35;
  };
  return rig;
}

// ======================= Galactic Hunter (was Commander Payne) =======================
// v8 helpers (Galactic Hunter only): carved armour plates. Each plate is a 2D outline
// extruded with a hard chamfer, so it keeps crisp planes and edge highlights (the sculpted
// look) instead of reading as a plain box.
const payneV2 = (pts) => pts.map(([x, y]) => new THREE.Vector2(x, y));
// a chamfered slab: outline in x/y, `d` deep along z, centred on z
function payneSlab(pts, d, bev = 1.2) {
  const core = Math.max(0.2, d - 2 * bev);
  const g = new THREE.ExtrudeGeometry(new THREE.Shape(payneV2(pts)), {
    depth: core, bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev * 0.8, bevelSegments: 1, curveSegments: 4,
  });
  g.translate(0, 0, -core / 2);
  return g;
}
// the same slab turned to face +x (outline then lies in the z/y plane; outline x = world -z)
function payneFront(pts, d, bev) { return payneSlab(pts, d, bev).rotateY(Math.PI / 2); }
// a curved armour band: ring sector r0..r1 between angles a0..a1, `d` deep along z
function payneArc(r0, r1, a0, a1, d, bev = 1, seg = 10) {
  const pts = [];
  for (let i = 0; i <= seg; i++) { const a = a0 + ((a1 - a0) * i) / seg; pts.push([Math.cos(a) * r1, Math.sin(a) * r1]); }
  if (r0 <= 0) pts.push([0, 0]);
  else for (let i = seg; i >= 0; i--) { const a = a0 + ((a1 - a0) * i) / seg; pts.push([Math.cos(a) * r0, Math.sin(a) * r0]); }
  return payneSlab(pts, d, bev);
}
// a carved fan plate: polar outline [[degrees, radius], ...] between inner scale k0 and outer k1
function payneFan(keys, k0, k1, d, bev = 1) {
  const pol = (k) => keys.map(([a, r]) => [Math.cos((a * Math.PI) / 180) * r * k, Math.sin((a * Math.PI) / 180) * r * k]);
  const pts = k0 > 0 ? [...pol(k1), ...pol(k0).reverse()] : [...pol(k1), [0, 0]];
  return payneSlab(pts, d, bev);
}
// faceted (flat-shaded) prism or cone: crisp planes for greaves, gauntlets, the chest core
function payneFacet(rt, rb, h, sides = 8, turn = Math.PI / sides) {
  const g = new THREE.CylinderGeometry(rt, rb, h, sides, 1).toNonIndexed();
  g.rotateY(turn);
  g.computeVertexNormals();
  return g;
}
// a curved, tapering spike (horns, pauldron spikes) along a smooth path, faceted
function paynePoints(pts) { return new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p))); }
function payneSpike(pts, r, radial = 6, segs = 10) {
  const curve = paynePoints(pts);
  const g = new THREE.TubeGeometry(curve, segs, r, radial, false);
  const pos = g.getAttribute('position'), c = new THREE.Vector3(), v = new THREE.Vector3();
  for (let i = 0; i <= segs; i++) {
    curve.getPointAt(i / segs, c);
    const k = i === segs ? 0.02 : 1 - 0.92 * (i / segs) ** 0.9;
    for (let j = 0; j <= radial; j++) {
      const n = i * (radial + 1) + j;
      v.fromBufferAttribute(pos, n).sub(c).multiplyScalar(k).add(c);
      pos.setXYZ(n, v.x, v.y, v.z);
    }
  }
  const out = g.toNonIndexed();
  out.computeVertexNormals();
  return out;
}
// Glow accents: all the static neon on one moving part merged into ONE unlit mesh with
// vertex colours (cyan strips, white-hot cores, red lights), so the extra glow costs one
// draw call per part instead of one per strip.
function payneGlow(host) {
  const parts = [];
  const q = new THREE.Quaternion(), e = new THREE.Euler();
  const api = {
    add(geo, color, pos = [0, 0, 0], rot = [0, 0, 0], scale = [1, 1, 1], pre = null) {
      const m = new THREE.Matrix4().compose(new THREE.Vector3(...pos), q.setFromEuler(e.set(...rot)), new THREE.Vector3(...scale));
      if (pre) m.premultiply(pre);
      parts.push([geo, new THREE.Color(color), m]);
      return api;
    },
    done() {
      const flat = parts.map(([geo, c, m]) => [(geo.index ? geo.toNonIndexed() : geo).getAttribute('position'), c, m]);
      const n = flat.reduce((a, [p]) => a + p.count, 0);
      const pos = new Float32Array(n * 3), col = new Float32Array(n * 3), v = new THREE.Vector3();
      let o = 0;
      for (const [p, c, m] of flat) {
        const flip = m.determinant() < 0;
        for (let i = 0; i < p.count; i++, o++) {
          const j = flip && i % 3 ? (i % 3 === 1 ? i + 1 : i - 1) : i;
          v.fromBufferAttribute(p, j).applyMatrix4(m);
          pos[o * 3] = v.x; pos[o * 3 + 1] = v.y; pos[o * 3 + 2] = v.z;
          col[o * 3] = c.r; col[o * 3 + 1] = c.g; col[o * 3 + 2] = c.b;
        }
      }
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
      g.setAttribute('color', new THREE.BufferAttribute(col, 3));
      const mesh = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true }));
      mesh.raycast = () => {};
      host.add(mesh);
      return mesh;
    },
  };
  return api;
}
// a static mirror for one side (z flipped): parts are written once for the +z side
function payneSide(parent, s) { const g = new THREE.Group(); g.scale.z = s; parent.add(g); return g; }

// A walking fortress (Matt, 2026-10-15 + v6): enormous layered, spiked pauldrons that
// make him nearly as wide as he is tall, a horned helmet sunk deep between them
// behind a high armored collar, a massive chest with the cyan reactor, gauntlets the size
// of his head, short thick legs planted wide, crimson cape, jet pack, a halberd taller
// than he is. Moves like a machine: stepped, servo-snapping idle.
// v8 (Nov 2026): carved, layered armour: chamfered plates with trim piping, sculpted
// pauldrons with curved spikes, segmented limbs, armoured boots, a bigger crested helmet
// (+30%), and neon that pops (white-hot cores in cyan strips, a spinning reactor turbine).
export function buildPayne(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const GUN = 0x3a3358, GUN2 = 0x221d36, TRIM = 0xb8c2d8, CYAN = 0x4ee8ff, HOT = 0xd8fdff, VISOR = 0xff2a44, CAPE = 0x9a1430, CAPE2 = 0x5e0c20;
  // one paint per role keeps the merged draw count low: GUN always shiny, TRIM always shiny
  const gun = (geo, o = {}) => P(geo, GUN, { shiny: true, ...o });
  const dark = (geo, o = {}) => P(geo, GUN2, o);
  const trim = (geo, o = {}) => P(geo, TRIM, { shiny: true, ink: 1, ...o });
  const rivet = new THREE.IcosahedronGeometry(1, 1);
  // a neon strip: cyan bar with a white-hot core, along local y, facing +x
  const neon = (gl, len, w, pos, rot = [0, 0, 0], pre = null) => {
    gl.add(new THREE.BoxGeometry(1.4, len, w), CYAN, pos, rot, [1, 1, 1], pre);
    const m = new THREE.Matrix4().compose(new THREE.Vector3(...pos), new THREE.Quaternion().setFromEuler(new THREE.Euler(...rot)), new THREE.Vector3(1, 1, 1));
    gl.add(new THREE.BoxGeometry(1.4, Math.max(1, len - w * 0.6), w * 0.42), HOT, [0.5, 0, 0], [0, 0, 0], [1, 1, 1], pre ? m.premultiply(pre) : m);
  };

  // ---------- legs: short, thick, planted wide; armoured sabatons, faceted greaves ----------
  const legGlow = payneGlow(root);
  for (const z of [-27, 27]) {
    const back = z < 0, s = Math.sign(z), c = back ? GUN2 : GUN;
    const lg = group(root, 0, 0, z);
    lg.rotation.x = back ? 0.06 : -0.06;
    const legM = new THREE.Matrix4().makeTranslation(0, 0, z).multiply(new THREE.Matrix4().makeRotationX(lg.rotation.x));
    const shell = (geo, o = {}) => (back ? dark(geo, o) : gun(geo, o));
    // sabaton: wedge foot, layered toe lames, heel spur, sole
    lg.add(dark(box(52, 5, 36, 1.2), { pos: [7, 2.5, 0] }));
    lg.add(shell(payneSlab([[-16, 3], [30, 3], [35, 7], [31, 11], [12, 18], [-13, 22], [-18, 14]], 32, 1.6)));
    lg.add(trim(payneSlab([[17, 3], [33, 3], [38.5, 7.5], [34, 12], [21, 14.5]], 35, 1.4)));
    lg.add(dark(payneSlab([[8, 12.5], [24, 8], [27, 11.5], [11, 18]], 33.5, 1)));
    lg.add(trim(payneSlab([[-20, 4], [-12, 4], [-12, 16], [-19, 13]], 18, 1)));
    for (const rz of [-12, 12]) lg.add(trim(rivet, { pos: [36.6, 8, rz * 0.8], scale: [1.6, 1.6, 1.6], ink: false }));
    // ankle cuff and faceted greave
    lg.add(trim(payneFacet(14, 15, 5, 8), { pos: [0, 21, 0] }));
    lg.add(dark(payneFacet(13.5, 15.5, 32, 8), { pos: [0, 38, 0] }));
    lg.add(shell(payneFront([[-8, -15], [8, -15], [10.5, 9], [0, 17], [-10.5, 9]], 6, 1.2), { pos: [13.4, 38, 0], rot: [0, 0, 0.06] }));
    lg.add(shell(payneSlab([[-14, 23], [-6, 23], [-4, 52], [-16, 50]], 10, 1.4), { pos: [0, 0, s * 12], rot: [0, 0, 0] }));
    neon(legGlow, 22, 2.4, [17.1, 37, 0], [0, 0, 0.06], legM);
    legGlow.add(new THREE.OctahedronGeometry(5.2), CYAN, [17.2, 59, 0], [0, 0, 0], [0.7, 1, 1], legM);
    legGlow.add(new THREE.OctahedronGeometry(2.6), HOT, [19.2, 59, 0], [0, 0, 0], [0.7, 1, 1], legM);
    // knee: axle, layered fan on the outside, pointed cop with a cyan gem
    const axle = cyl(10, 10, 26, 8); axle.rotateX(Math.PI / 2);
    lg.add(dark(axle, { pos: [2, 58, 0] }));
    lg.add(shell(payneSlab([[-9, -7], [10, -9], [7, 9], [-11, 11]], 4, 1), { pos: [2, 58, s * 14] }));
    lg.add(trim(payneFront([[0, -13], [10.5, 0], [0, 14], [-10.5, 0]], 7, 1.4), { pos: [12.5, 59, 0] }));
    // thigh: faceted, with a front plate and trim band at the hip
    lg.add(dark(payneFacet(15.5, 13, 22, 8), { pos: [0, 71, 0] }));
    lg.add(shell(payneFront([[-10, -9], [10, -9], [11, 9], [-11, 9]], 6, 1.2), { pos: [12, 71, 0], rot: [0, 0, -0.08] }));
  }
  // waist: faceted belt, buckle with a red light, layered tassets over the thighs
  root.add(trim(payneFacet(32, 31, 9, 8), { pos: [0, 84, 0], scale: [1, 1, 0.95], ink: 1.2 }));
  root.add(dark(payneFront([[-9, -8], [9, -8], [12, 0], [9, 8], [-9, 8], [-12, 0]], 6, 1.2), { pos: [30, 84, 0] }));
  legGlow.add(payneFront([[-4, -3.2], [4, -3.2], [5.5, 0], [4, 3.2], [-4, 3.2], [-5.5, 0]], 2, 0), VISOR, [33.4, 84, 0]);
  legGlow.add(new THREE.BoxGeometry(1, 2, 6), 0xffb0bb, [34.5, 84, 0]);
  for (const s of [-1, 1]) {
    root.add(gun(payneFront([[-12, 0], [12, 0], [10, -14], [-10, -14]], 4, 1), { pos: [18, 82, s * 22], rot: [0, 0, -0.32] }));
    root.add(dark(payneFront([[-10, 0], [10, 0], [8.5, -9], [-8.5, -9]], 3.5, 0.9), { pos: [22, 71, s * 22], rot: [0, 0, -0.28] }));
    root.add(trim(new THREE.BoxGeometry(1.5, 1.6, 20), { pos: [22.4, 62.5, s * 22], rot: [0, 0, -0.28], ink: false }));
    const hip = payneSide(root, s);
    hip.add(gun(payneSlab([[-14, 0], [14, 0], [11, -16], [-11, -16]], 4, 1), { pos: [0, 82, 33], rot: [-0.35, 0, 0] }));
  }
  legGlow.done();

  // ---------- upper body on `hull`, for the stepped machine motion ----------
  const hull = group(root, 0, 0, 0);
  const hullGlow = payneGlow(hull);
  // segmented abdomen: three faceted bands over a dark core, plated front
  hull.add(dark(payneFacet(25, 26, 24, 8), { pos: [0, 97, 0], scale: [1, 1, 0.95] }));
  [[90, 26.5, 27.5], [97, 27.5, 28.5], [104, 28.5, 29.5]].forEach(([y, rt, rb]) => hull.add(gun(payneFacet(rt, rb, 5.5, 8), { pos: [0, y, 0], scale: [1, 1, 0.95], ink: 1.2 })));
  for (const s of [-1, 1]) for (const [y, w] of [[91, 9], [98, 9.5]]) hull.add(gun(payneFront([[-w / 2, -2.6], [w / 2, -2.6], [w / 2, 2.6], [-w / 2, 2.6]], 3.5, 0.8), { pos: [26.6, y, s * 6.5] }));
  // chest core: faceted, wide at the top
  hull.add(dark(payneFacet(50, 30, 50, 8), { pos: [0, 130, 0], scale: [0.9, 1, 1] }));
  hull.add(trim(payneFacet(50.8, 50.8, 3, 8), { pos: [0, 155.5, 0], scale: [0.9, 1, 1] }));
  // breastplate frame: a thick carved shield with pectoral plates, trim piping, the reactor
  const chest = new THREE.Group(); chest.position.set(26, 130, 0); chest.rotation.z = -0.24; hull.add(chest);
  const chestM = () => { chest.updateMatrix(); return chest.matrix.clone(); };
  chest.add(dark(payneFront([[-35, 24], [35, 24], [40, 15], [26, -14], [10, -25], [-10, -25], [-26, -14], [-40, 15]], 24, 2.6)));
  const pec = [[5, 21], [35, 21], [38, 14], [24, -11], [9, -6], [5, 2]];
  for (const s of [-1, 1]) {
    const side = payneSide(chest, s);
    side.add(gun(payneFront(pec, 5, 1.4), { pos: [13.2, 0, 0] }));
    side.add(trim(payneFront([[24, -11], [38, 14], [40, 13], [26.5, -12.5]], 5.6, 0.6), { pos: [13.3, 0, 0], ink: false }));
    side.add(trim(payneFront([[6, 21], [34, 21], [34, 23.5], [6, 23.5]], 5.6, 0.6), { pos: [13.3, 0, 0], ink: false }));
    for (const [rz, ry] of [[-31, 18], [-10, 18]]) side.add(trim(rivet, { pos: [16.2, ry, rz], scale: [1.4, 1.4, 1.4], ink: false }));
    // V glow strips along the pec's lower edge, toward the reactor
    const m = new THREE.Matrix4().makeScale(1, 1, s).premultiply(chestM());
    neon(hullGlow, 15, 2.4, [16.4, -10.2, -16.5], [1.249, 0, 0], m);
  }
  // reactor: dark well, trim housing with bolts, glow ring, spinning turbine core
  const well = cyl(15, 15, 6, 8); well.rotateZ(Math.PI / 2);
  chest.add(dark(well, { pos: [13, 0, 0], ink: 1.2 }));
  const ring = new THREE.TorusGeometry(13.5, 2.6, 8, 24); ring.rotateY(Math.PI / 2);
  chest.add(trim(ring, { pos: [16.2, 0, 0], ink: 1.2 }));
  for (let i = 0; i < 6; i++) { const a = (i / 6) * Math.PI * 2 + Math.PI / 6; chest.add(trim(rivet, { pos: [17.6, Math.sin(a) * 13.5, Math.cos(a) * 13.5], scale: [1.6, 1.6, 1.6], ink: false })); }
  const halo = new THREE.TorusGeometry(10.6, 1.2, 4, 24); halo.rotateY(Math.PI / 2);
  hullGlow.add(halo, CYAN, [16.4, 0, 0], [0, 0, 0], [1, 1, 1], chestM());
  const turbine = (() => {
    const geos = [];
    const core = new THREE.IcosahedronGeometry(5.2, 1).toNonIndexed();
    const add = (g, color) => { const p = g.getAttribute('position'); const c = new THREE.Color(color); const col = new Float32Array(p.count * 3); for (let i = 0; i < p.count; i++) col.set([c.r, c.g, c.b], i * 3); g.setAttribute('color', new THREE.BufferAttribute(col, 3)); geos.push(g); };
    add(core, HOT);
    for (let i = 0; i < 6; i++) {
      const b = new THREE.BoxGeometry(1.6, 6.2, 2.6).toNonIndexed();
      b.translate(0, 6.6, 0); b.rotateX((i / 6) * Math.PI * 2); add(b, CYAN);
    }
    const n = geos.reduce((a, g) => a + g.getAttribute('position').count, 0);
    const pos = new Float32Array(n * 3), col = new Float32Array(n * 3); let o = 0;
    for (const g of geos) { pos.set(g.getAttribute('position').array, o * 3); col.set(g.getAttribute('color').array, o * 3); o += g.getAttribute('position').count; }
    const t = new THREE.BufferGeometry();
    t.setAttribute('position', new THREE.BufferAttribute(pos, 3)); t.setAttribute('color', new THREE.BufferAttribute(col, 3));
    return t;
  })();
  const reactor = new THREE.Mesh(turbine, new THREE.MeshBasicMaterial({ vertexColors: true }));
  reactor.position.set(16.6, 0, 0); chest.add(reactor);
  // high armored collar the helmet sits down inside: a crown of flared plates, trimmed
  for (const deg of [62, 100, 140, 180, 220, 260, 298]) {
    const a = (deg * Math.PI) / 180, R = 28.5;
    const px = 2 + Math.cos(a) * R, pz = Math.sin(a) * R;
    const tall = deg === 180 ? 30 : deg === 62 || deg === 298 ? 15 : 27;
    hull.add(dark(payneFront([[-9, 0], [9, 0], [11, tall], [-11, tall]], 6, 1.2), { pos: [px, 152, pz], rot: [0, -a, -0.22] }));
    hull.add(trim(payneFront([[-11, tall - 2.5], [11, tall - 2.5], [11.3, tall + 0.5], [-11.3, tall + 0.5]], 6.8, 0.6), { pos: [px, 152, pz], rot: [0, -a, -0.22], ink: false }));
  }
  hull.add(gun(payneFront([[-16, 0], [16, 0], [12, 8], [-12, 8]], 5, 1.2), { pos: [27, 152, 0], rot: [0, 0, -0.5] }));
  // jet pack: carved housing, vent fins, two thrusters with trim bells
  hull.add(dark(payneSlab([[-26, 108], [-44, 110], [-52, 124], [-52, 150], [-44, 160], [-26, 158]], 50, 2.4)));
  for (const y of [120, 128, 136]) hull.add(trim(new THREE.BoxGeometry(3, 2.4, 30), { pos: [-52.4, y, 0], ink: false }));
  for (const z of [-18, 18]) {
    hull.add(gun(payneFacet(7.5, 9, 26, 8), { pos: [-49, 152, z], rot: [0, 0, -0.35] }));
    hull.add(trim(payneFacet(9.8, 9.8, 3, 8), { pos: [-45, 163, z], rot: [0, 0, -0.35] }));
    hull.add(trim(cyl(8.6, 11, 6, 8), { pos: [-54.4, 137.4, z], rot: [0, 0, -0.35], ink: 0.8 }));
  }
  // jet flames: both thrusters' cyan flames with white-hot cores in one mesh (scaled from the nozzles)
  const flameG = (() => {
    const gl = payneGlow(new THREE.Group());
    for (const z of [-18, 18]) {
      const o = new THREE.ConeGeometry(7, 22, 7); o.translate(0, 11, 0);
      const i = new THREE.ConeGeometry(3.6, 13, 6); i.translate(0, 6.5, 0);
      gl.add(o, CYAN, [0, 0, z]).add(i, HOT, [0, 0, z]);
    }
    return gl.done();
  })();
  flameG.removeFromParent();
  flameG.position.set(-55.2, 135.1, 0); flameG.rotation.z = Math.PI - 0.35;
  hull.add(flameG);
  // crimson cape: wide, from under the pauldrons to the ankles, with folds and a trim hem
  const cape = group(hull, -28, 158, 0);
  const BACK = Math.PI * 1.5;
  const folds = (g, amp) => {
    const p = g.getAttribute('position');
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), zz = p.getZ(i), a = Math.atan2(x, zz), down = Math.min(1, -y / 150);
      const k = 1 + Math.sin((a - BACK) * 9) * amp * (0.25 + down);
      p.setXYZ(i, x * k, y, zz * k);
    }
    g.computeVertexNormals();
    return g;
  };
  const drape = folds(new THREE.CylinderGeometry(42, 58, 150, 40, 6, false, BACK - 1.35, 2.7), 0.045); drape.translate(0, -75, 0);
  cape.add(P(drape, CAPE, { pos: [24, 0, 0], scale: [0.7, 1, 1] }));
  const lining = folds(new THREE.CylinderGeometry(40.5, 56.5, 148, 40, 6, true, BACK - 1.32, 2.64), 0.045); lining.translate(0, -75, 0);
  const lm = new THREE.Mesh(lining, new THREE.MeshBasicMaterial({ color: CAPE2, side: THREE.BackSide })); lm.position.x = 24; lm.scale.set(0.7, 1, 1); cape.add(lm);
  for (const s of [-1, 1]) hull.add(trim(cyl(6, 6, 4, 8), { pos: [-30, 156, s * 30], rot: [Math.PI / 2, 0, 0] }));

  // ---------- head: a bigger crested helmet sunk between the collar plates ----------
  const HEADY = 171;
  const head = group(hull, 6, HEADY, 0);
  head.scale.set(0.95, 0.95, 0.9); // was 0.72: the helmet now reads at a glance
  const headGlow = payneGlow(head);
  head.add(gun(new THREE.SphereGeometry(24, 32, 22), { scale: [1, 1.05, 1] }));
  // visor slit: a dark recessed band the glowing eyes sit in
  head.add(dark(new THREE.SphereGeometry(24.4, 36, 10, Math.PI - 0.82, 1.64, Math.PI / 2 - 0.42, 0.6), { ink: false }));
  // angry brow ridge with a central point, carved cheek guards, pointed chin guard with grille
  const brow = new THREE.TorusGeometry(22.8, 3, 6, 28, 2.2); brow.rotateX(Math.PI / 2); brow.rotateY(1.1);
  head.add(gun(brow, { pos: [0, 12.5, 0], scale: [1, 0.8, 1], ink: 1.3 }));
  for (const s of [-1, 1]) {
    const side = payneSide(head, s);
    side.add(dark(payneSlab([[4, -4], [21, -5], [19, -15], [6, -24], [-7, -12], [-6, -3]], 4.5, 1.1), { pos: [0, 0, 21], rot: [0, 0.45, 0], ink: 1.4 }));
    side.add(trim(payneSlab([[-7, -1], [8, -2.5], [8, -0.5], [-7, 1]], 5, 0.6), { pos: [0, 0, 21.1], rot: [0, 0.45, 0], ink: false }));
    // swept horns, curved and faceted, with trim sockets
    side.add(dark(payneSpike([[-4, 12, 18], [-10, 26, 27], [-22, 40, 31], [-38, 50, 30]], 6.5, 6, 10), { ink: 1.3 }));
    const sock = cyl(7.5, 8, 4, 8); sock.rotateX(-0.9);
    side.add(trim(sock, { pos: [-3, 11, 17.5] }));
  }
  head.add(gun(payneFront([[-4, 0], [4, 0], [0, -6.5]], 4, 0.8), { pos: [24.2, 12.6, 0], rot: [0, 0, -0.3], ink: 1.2 }));
  const jawG = new THREE.ConeGeometry(14, 22, 4); jawG.rotateZ(Math.PI); jawG.rotateY(Math.PI / 4);
  head.add(dark(jawG, { pos: [14, -14, 0], scale: [1.1, 1, 1.25], ink: 1.6 }));
  for (const y of [-7, -11, -15]) { const k = (y + 25) / 22; head.add(trim(new THREE.BoxGeometry(2, 1.6, 19.8 * k), { pos: [14.6 + 10.9 * k, y, 0], rot: [0, 0, -0.46], ink: false })); }
  // crest: a carved fin from the brow over the dome, trimmed, with a red light line
  head.add(dark(payneSlab([[18, 18], [6, 27], [-14, 40], [-34, 56], [-30, 34], [-16, 23], [-2, 20]], 4.2, 1.1), { ink: 1.4 }));
  head.add(trim(payneSlab([[17, 19.5], [5, 28.5], [-14, 41.5], [-34, 57.5], [-33, 55], [-14, 38.5], [5, 25.5], [16, 17.5]], 4.8, 0.4), { ink: false }));
  headGlow.add(payneSlab([[14, 21.5], [4, 28], [-14, 39.5], [-28, 51], [-15, 36.5], [3, 25]], 5.4, 0), VISOR);
  headGlow.add(payneFront([[0, -3.5], [3, 0], [0, 3.5], [-3, 0]], 1.5, 0), HOT, [19.6, 16, 0], [0, 0, -0.7]);
  headGlow.done();
  const eyes = sphereDecal(head, 24.9, 1.4, 0.4, 200, 56, [0, 4, 0]);
  const updEyes = faceUpdater(eyes, (g, W, H, e, m, t) => {
    g.clearRect(0, 0, W, H);
    g.fillStyle = 'rgba(255,42,68,0.22)'; g.fillRect(0, H * 0.22, W, H * 0.6);
    paintEyes(g, W, H, e === 'open' ? 'angry' : e, { glow: '#FF4A60', size: H * 0.46, gap: W * 0.17 }, t);
  });

  // ---------- pauldrons: the silhouette. Arched shell, three overlapping lames, curved spikes ----------
  const deg = Math.PI / 180;
  const pauldron = (z) => {
    const s = Math.sign(z);
    const pd = group(hull, 0, 158, z);
    const side = payneSide(pd, s);
    const gl = payneGlow(pd);
    const sideM = new THREE.Matrix4().makeScale(1, 1, s);
    const along = (g) => g.rotateY(-Math.PI / 2); // outline x -> outward (+z), extruded front to back
    // domed: the plates pull in front-to-back toward the crown and the outer rim, so the
    // pauldron reads as a sculpted bell from every side, not an extruded block
    const F = (y, zz) => (y > 0 ? Math.sqrt(Math.max(0.3, 1 - (y / 42) ** 2)) : 1 - 0.4 * Math.min(1, -y / 44) ** 2) * (1 - 0.2 * (Math.max(0, zz) / 42) ** 2);
    const dome = (g, dy = 0, dz = 0, dx = 0) => {
      g.translate(dx, dy, dz);
      const q = g.getAttribute('position');
      for (let i = 0; i < q.count; i++) q.setX(i, q.getX(i) * F(q.getY(i), q.getZ(i)));
      g.computeVertexNormals();
      return g;
    };
    const at = (x, y, zz) => [x * F(y, zz), y, zz];
    // swept, angular outline: a flared point at the outer edge, a peak at the crown, low inside
    const SHELL = [[-22, 38], [-6, 34], [18, 33.5], [44, 34.5], [68, 36], [92, 33], [118, 29.5], [148, 26], [178, 22]];
    side.add(gun(dome(along(payneFan(SHELL, 0, 1, 56, 2.6))), { ink: 1.4 }));
    for (const x of [-1, 1]) {
      side.add(trim(dome(along(payneFan(SHELL, 0.86, 1.02, 2.6, 0.5)), 0, 0, x * 28.6), { ink: false }));
      side.add(dark(dome(along(payneFan(SHELL.slice(1, -1), 0, 0.62, 3, 0.7)), 0, 0, x * 28.6), { ink: false }));
    }
    // a neon frame around the front inset
    gl.add(dome(along(payneFan(SHELL.slice(1, -1), 0.6, 0.66, 1.2, 0)), 0, 0, 30.3), CYAN, [0, 0, 0], [0, 0, 0], [1, 1, 1], sideM);
    for (let i = 0; i < 3; i++) {
      const r0 = 30 + i * 2.5, r1 = r0 + 6.5, a0 = (-18 - i * 22) * deg, a1 = (36 - i * 20) * deg, d = 56 - i * 4;
      const dy = -5 - i * 6, dz = 2 + i * 2.5;
      side.add((i % 2 ? dark : gun)(dome(along(payneArc(r0, r1, a0, a1, d, 1.3, 6)), dy, dz), { ink: 1.2 }));
      side.add(trim(dome(along(payneArc(r0 - 0.2, r1 + 0.9, a0 - 0.5 * deg, a0 + 6 * deg, d + 1, 0.4, 2)), dy, dz), { ink: false }));
      for (const x of [-d / 2 + 6, d / 2 - 6]) {
        const a = (a0 + a1) / 2;
        side.add(trim(rivet, { pos: at(x, dy + Math.sin(a) * (r1 + 0.6), dz + Math.cos(a) * (r1 + 0.6)), scale: [1.7, 1.7, 1.7], ink: false }));
      }
    }
    // hunter's star on the outer lame: trim badge with a glowing core
    const bz = 4.5 + 39.6 * Math.cos(6 * deg), by = -11 + 39.6 * Math.sin(6 * deg);
    side.add(trim(starBadge(11, 4.2, 2.6, 4).rotateY(-Math.PI / 2), { pos: at(0, by, bz), rot: [-0.1, 0, 0], ink: 1 }));
    gl.add(new THREE.OctahedronGeometry(3), CYAN, at(0, by, bz + 1.6), [-0.1, 0, 0], [1, 1, 0.6], sideM);
    gl.add(new THREE.OctahedronGeometry(1.5), HOT, at(0, by, bz + 2.4), [-0.1, 0, 0], [1, 1, 0.6], sideM);
    // neon seam under the shell's lip
    gl.add(dome(along(payneArc(33.2, 34.6, 22 * deg, 40 * deg, 54, 0, 3))), CYAN, [0, 0, 0], [0, 0, 0], [1, 1, 1], sideM);
    gl.add(dome(along(payneArc(34.4, 35.1, 26 * deg, 36 * deg, 52, 0, 3))), HOT, [0, 0, 0], [0, 0, 0], [1, 1, 1], sideM);
    // curved spikes along the ridge, flaring out and back, on trim sockets
    for (const [dx, len, r] of [[-13, 30, 5.6], [0, 44, 6.8], [13, 26, 5.2]]) {
      const k = len / 42;
      side.add(dark(payneSpike([[dx, 30, 11], [dx - 3 * k, 30 + 18 * k, 16 * k + 11], [dx - 8 * k, 30 + 34 * k, 25 * k + 11], [dx - 14 * k, 30 + 46 * k, 37 * k + 11]], r, 6, 8), { ink: 1.3 }));
      side.add(trim(payneFacet(r + 1.6, r + 2.6, 4, 8), { pos: at(dx, 32.5, 11.5), rot: [0.4, 0, 0] }));
    }
    // a spur off the outer lame, pointing out and down
    side.add(dark(payneSpike([[0, -10, 32], [0, -15, 42], [-3, -24, 53]], 4.5, 6, 6), { ink: 1.2 }));
    gl.done();
    return pd;
  };
  const pdB = pauldron(-52), pdF = pauldron(52);

  // ---------- arms under the pauldrons: segmented, huge gauntlets, armoured fists ----------
  const arm = (z, back) => {
    const s = Math.sign(z);
    const pv = group(hull, 0, 144, z);
    const shell = back ? dark : gun;
    const gl = payneGlow(pv);
    const side = payneSide(pv, s);
    pv.add(dark(ico(1), { scale: [11, 11, 11], pos: [0, -2, 0] }));
    pv.add(dark(payneFacet(11.5, 10, 22, 8), { pos: [0, -14, 0] }));
    side.add(shell(payneSlab([[-8, 0], [8, 0], [9, -14], [-9, -14]], 4, 1), { pos: [0, -6, 11], rot: [-0.12, 0, 0] }));
    // elbow: trim joint and a pointed cop
    pv.add(trim(ico(0), { scale: [9.5, 9.5, 9.5], pos: [0, -27, 0], ink: 1.2 }));
    pv.add(shell(payneSlab([[0, -8], [-11, 0], [0, 8], [6, 0]], 9, 1.2), { pos: [-9, -27, 0] }));
    // gauntlet: faceted, flaring to the wrist, layered vambrace lames on the outside
    pv.add(shell(payneFacet(13, 16, 32, 8), { pos: [0, -47, 0] }));
    pv.add(trim(payneFacet(14.2, 14.2, 3.5, 8), { pos: [0, -32.5, 0] }));
    for (let i = 0; i < 3; i++) side.add((i % 2 ? gun : dark)(payneSlab([[-12, 0], [12, 0], [13, -11], [-13, -11]], 4.5, 1), { pos: [0, -34 - i * 8.5, 14.6 + i * 0.8], rot: [-0.1, 0, 0], ink: 1.1 }));
    side.add(trim(rivet, { pos: [8, -38, 18.4], scale: [1.4, 1.4, 1.4], ink: false }));
    side.add(trim(rivet, { pos: [-8, -38, 18.4], scale: [1.4, 1.4, 1.4], ink: false }));
    neon(gl, 20, 2.4, [14, -48, 0], [0, 0, 0.087]);
    pv.add(trim(payneFacet(17.6, 17, 5, 8), { pos: [0, -64, 0] }));
    // fist: block with a trim knuckle guard and a thumb plate
    pv.add(dark(box(22, 17, 22, 3), { pos: [3, -74, 0] }));
    pv.add(trim(payneFront([[-11, -3], [11, -3], [11, 3], [-11, 3]], 5, 1.2), { pos: [13.6, -70, 0] }));
    for (const kz of [-7.5, -2.5, 2.5, 7.5]) pv.add(dark(box(4, 4, 4.4, 1), { pos: [16.6, -70, kz], ink: 0.8 }));
    side.add(shell(payneSlab([[-6, 4], [8, 4], [9, -6], [-5, -8]], 5, 1), { pos: [5, -72, 11] }));
    gl.done();
    return pv;
  };
  const armB = arm(-60, true), armF = arm(60, false);
  // plasma halberd: taller than he is, held upright
  const hal = group(armF, 4, -71, 0);
  const shaft = cyl(3.2, 3.2, 240, 6); shaft.translate(0, 60, 0);
  hal.add(dark(shaft, { ink: 1.2 }));
  for (const y of [-56, -10, 10, 130]) hal.add(trim(payneFacet(4.6, 4.6, 4, 8), { pos: [0, y, 0], ink: 0.8 }));
  for (const y of [-6, -2, 2, 6]) hal.add(gun(payneFacet(3.8, 3.8, 2.4, 8), { pos: [0, y, 0], ink: 0.6 }));
  hal.add(trim(payneFacet(3, 0.2, 10, 6), { pos: [0, -65, 0] }));
  hal.add(trim(payneFacet(0.3, 5.2, 30, 6), { pos: [0, 195, 0] }));
  hal.add(gun(payneFront([[-6, -10], [6, -10], [8, 4], [0, 12], [-8, 4]], 12, 1.4), { pos: [0, 172, 0] }));
  hal.add(trim(payneFacet(6.4, 6.4, 3, 8), { pos: [0, 161, 0] }));
  for (const s of [-1, 1]) hal.add(dark(payneSpike([[-3, 172, s * 4], [-10, 176, s * 6], [-18, 184, s * 6]], 3, 5, 5), { ink: 1 }));
  const blade = new THREE.Group(); hal.add(blade);
  const arcG = new THREE.TorusGeometry(26, 7, 6, 28, Math.PI); arcG.rotateZ(-Math.PI / 2);
  blade.add(new THREE.Mesh(arcG, glowMat(CYAN, { transparent: true, opacity: 0.9 })));
  const coreG = new THREE.TorusGeometry(26, 2.8, 6, 28, Math.PI); coreG.rotateZ(-Math.PI / 2);
  blade.add(new THREE.Mesh(coreG, glowMat(0xeaffff)));
  blade.position.set(3, 172, 0);
  blade.scale.set(0.8, 1, 1);
  hullGlow.done();

  const rig = { root, head, headY: HEADY, armF, armB, armFRest: -0.12, armBRest: 0.05 };
  rig.anchors = {
    head: anchorAt(root, head, 6, 4, 0), top: anchorAt(root, head, -10, 60, 0),
    center: anchorAt(root, hull, 0, 122, 0), muzzle: anchorAt(root, reactor, 2, 0, 0),
  };
  rig.headR = 56;
  rig.apply = (p) => {
    baseApply(rig, p);
    updEyes(p);
    const t = p.t || 0;
    // a machine: motion in steps, the helmet snaps between scan angles
    const step = Math.floor(t / 450);
    const bob = [0, 0.8, 1.2, 0.8, 0, -0.4][step % 6];
    hull.position.y = bob;
    head.position.y = HEADY + bob * 0.3 + (p.headBob || 0) * 0.3;
    head.rotation.y = [0, 0, 0.22, 0.22, 0, -0.18, -0.18, 0][Math.floor(t / 700) % 8];
    pdF.rotation.x = pdB.rotation.x = 0;
    pdF.position.y = pdB.position.y = 158 + bob * 0.6;
    hal.rotation.z = -0.1 + ((p.armF ?? -0.2) + 0.2) * 0.4; // stays near upright at rest, still swings on attacks
    const f = 1 + Math.sin(t / 60) * 0.12 + (p.fly ? 0.8 : 0);
    flameG.scale.set(1, f, 1);
    blade.children[0].material.opacity = 0.75 + Math.sin(t / 90) * 0.15;
    reactor.scale.setScalar(1 + (step % 2 ? 0.1 : 0) + (p.charge || 0) * 0.3);
    reactor.rotation.x = t / 260; // the turbine spins face-on
    cape.rotation.z = Math.sin(t / 520) * 0.03 + (p.fly ? 0.35 : 0);
  };
  return rig;
}

const batched = (build) => (flash) => { const rig = build(flash); batchRig(rig); return rig; };
export const VILLAIN_BUILDERS = {
  crookhook: batched(buildCrookhook), jackknife: batched(buildJackKnife),
  wolfgang: batched(buildWolfgang), payne: batched(buildPayne),
};
