// Wild creatures (campaign minions): cheap, chunky toys made of a handful of
// boxes, cones and low spheres each, about 120–150 units tall (smaller than the
// main toys). Same pose interface as roster-rigs.js; faces are a painted-eye
// decal. One builder per creature, all sharing the helpers below.
import * as THREE from 'three';
import { group, decal, faceCanvas, faceUpdater, paintEyes } from './roster-rigs.js';
// v7: smooth paint, rounder primitives and static-part batching (rig-polish.js)
import { polishMaker as maker, box, ico, cone, cyl, torus, capsule, batchRig } from './rig-polish.js';
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

// Shared rig shell: arms swing, head bobs, tired slump, eye decal.
function rig({ root, head, headY, armF, armB, eyes, eyeStyle, anchors, headR, armK = 0.8, extra }) {
  const upd = eyes ? faceUpdater(eyes, (g, W, H, e, m, t) => paintEyes(g, W, H, e, eyeStyle, t)) : () => {};
  const r = { root, head, armF, armB, anchors, headR };
  r.apply = (p) => {
    if (armF) armF.rotation.z = clamp(-(p.armF ?? -0.2) * armK, -1.6, 1.6);
    if (armB) armB.rotation.z = clamp(-(p.armB ?? 0.25) * armK, -1.6, 1.6);
    if (head) head.position.y = headY + (p.headBob || 0);
    const tired = p.pose === 'tired';
    root.rotation.z = tired ? 0.14 : 0;
    if (head) head.rotation.z = tired ? -0.25 : 0;
    upd(p);
    extra && extra(p);
  };
  return r;
}
const A = (x, y, z = 0) => new THREE.Vector3(x, y, z);

// Rexlet helpers: an eye decal that hugs the head's curve (a sphere cap, scaled to the
// skull ellipsoid; `lift` raises the cap's centre in radians) and a tapered limb segment.
function rexletDecal(parent, arcW, arcH, lift, cw, ch, pos, scale) {
  const fc = faceCanvas(cw, ch);
  const geo = new THREE.SphereGeometry(1, 24, 10, Math.PI - arcW / 2, arcW, Math.PI / 2 - arcH / 2 - lift, arcH);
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
function rexletSeg(P, parent, a, b, r0, r1, color, s = 7, ink = 3) {
  const p0 = new THREE.Vector3(...a), d = new THREE.Vector3(...b).sub(p0);
  const m = P(cyl(r1, r0, d.length(), s), color, { ink });
  m.position.copy(p0).addScaledVector(d, 0.5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  parent.add(m);
  return m;
}

// Rexlet: Battle Rex's baby, a chubby little dino in a hand-me-down helmet that's a size
// too big (tipped back, patched and riveted), with Rex's cream belly plates, back ridges,
// a toy "pebble popper" cannon on a little armour plate, and a jaw that opens to NOM.
function rexlet(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const RED = 0xe0453a, DRED = 0xa3262a, CREAM = 0xf3dcae, IVORY = 0xfff3d6, GREY = 0xbac3d3, STEEL = 0x6e7a90;
  const BRASS = 0xe8ad3c, MOUTH = 0x4a1420, PINK = 0xf07a8a;
  const lo = () => new THREE.IcosahedronGeometry(1, 2), riv = () => new THREE.IcosahedronGeometry(1, 1);
  const spike = (parent, x, y, z, h, rz, color = DRED, w = 1) => parent.add(P(cone(h * 0.55 * w, h, 4), color, { pos: [x, y, z], rot: [0, Math.PI / 4, rz], scale: [1, 1, 0.45], ink: 1.6 }));

  // legs: drumstick thighs, short shins, wide feet with three ivory toe claws
  for (const z of [-14, 14]) {
    root.add(P(ico(0), RED, { scale: [15, 19, 13], pos: [-4, 35, z], rot: [0, 0, -0.2] }));
    rexletSeg(P, root, [-1, 26, z], [3, 8, z], 8, 6.5, RED);
    root.add(P(ico(0), RED, { scale: [15, 7, 10.5], pos: [7, 6.5, z] }));
    for (const dz of [-6, 0, 6]) {
      const k = dz ? 0.85 : 1;
      root.add(P(riv(), RED, { scale: [5 * k, 4.6 * k, 4 * k], pos: [18 - Math.abs(dz) * 0.4, 5, z + dz], ink: 1.6 }));
      root.add(P(cone(2.5 * k, 8 * k, 5), IVORY, { pos: [23.5 - Math.abs(dz) * 0.5, 4, z + dz], rot: [0, 0, -Math.PI / 2 - 0.25], ink: 1.4 }));
    }
  }
  // body: pear-shaped, leaning forward a touch, cream belly plates stacked like a real dino's
  root.add(P(ico(0), RED, { scale: [25, 29, 23], pos: [0, 58, 0], rot: [0, 0, -0.22] }));
  root.add(P(ico(0), RED, { scale: [24, 22, 22.5], pos: [2, 45, 0] }));
  root.add(P(ico(0), RED, { scale: [15, 15, 14], pos: [11, 76, 0] }));
  [[20, 36, 13, 6.5], [23, 45, 16, 7], [22.5, 54.5, 15.5, 7], [19.5, 63.5, 13, 6.5], [15, 71.5, 10, 5.5]].forEach(([x, y, w, h], i) =>
    root.add(P(lo(), CREAM, { scale: [8, h, w], pos: [x, y, 0], rot: [0, 0, -0.15 - i * 0.08], ink: 1.6 })));
  // back armour: a hand-me-down plate with brass rivets and a little pebble-popper cannon
  root.add(P(box(12, 28, 30, 4), GREY, { pos: [-20, 61, 0], rot: [0, 0, 0.32], shiny: true }));
  root.add(P(box(13, 4, 31, 1.5), STEEL, { pos: [-16.6, 72, 0], rot: [0, 0, 0.32], shiny: true, ink: 1.4 }));
  root.add(P(box(13, 4, 31, 1.5), STEEL, { pos: [-22.8, 51.5, 0], rot: [0, 0, 0.32], shiny: true, ink: 1.4 }));
  for (const [y, z] of [[66, -11], [66, 11], [57, -11], [57, 11]]) root.add(P(riv(), BRASS, { scale: [1.8, 1.8, 1.8], pos: [-25.5 + (y - 57) * 0.33, y, z], shiny: true, ink: false }));
  const can = group(root, -24, 70, -13);
  can.rotation.z = -0.75;
  can.add(P(cyl(5.5, 6.5, 22, 7), STEEL, { pos: [0, 9, 0], shiny: true }));
  can.add(P(torus(6.2, 1.6, 4, 10), GREY, { pos: [0, 19.5, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: 1.4 }));
  can.add(P(cyl(3.6, 3.6, 2, 7), MOUTH, { pos: [0, 20.2, 0], ink: false }));
  can.add(P(torus(6.6, 1.2, 4, 10), BRASS, { pos: [0, 3, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: 1.2 }));
  // spine ridges from the neck to the tail
  [[-6, 84, 7, 0.2], [-14, 80, 8, 0.45], [-22, 74, 7, 0.7], [-28, 56, 7, 1.1], [-27, 46, 6, 1.4]].forEach(([x, y, h, rz]) => spike(root, x, y, 0, h, rz));

  // tail: three tapering segments curling up at the tip, with ridges
  const tail = group(root, -20, 42, 0);
  const tp = [[0, 0, 0], [-22, -4, 0], [-40, -1, 0], [-54, 8, 0]], tr = [13, 10, 6.5, 3.4];
  for (let i = 0; i < 3; i++) {
    rexletSeg(P, tail, tp[i], tp[i + 1], tr[i], tr[i + 1], RED);
    if (i) tail.add(P(lo(), RED, { scale: [tr[i], tr[i], tr[i]], pos: tp[i], ink: 1.6 }));
  }
  tail.add(P(cone(3.4, 10, 7), DRED, { pos: [-57, 12.5, 0], rot: [0, 0, 0.75] }));
  [[-12, 10, 6, 1.45], [-26, 6, 5, 1.55], [-38, 6, 4.5, 1.3], [-48, 11, 3.5, 0.9]].forEach(([x, y, h, rz]) => spike(tail, x, y, 0, h, rz));
  // darker tiger stripes across the tail and haunches, like Battle Rex's
  for (const [x, y, sx, rz] of [[-14, 9.6, 3, 0.25], [-24, 6.4, 2.6, 0.1], [-34, 5.6, 2.2, -0.1], [-43, 6.6, 1.8, -0.3]]) tail.add(P(riv(), DRED, { scale: [sx, 1.4, 6 - Math.abs(x) * 0.07], pos: [x, y, 0], rot: [0, 0, rz], ink: false }));
  for (const z of [-1, 1]) for (const [x, y, rz] of [[-12, 42, 0.5], [-14, 34, 0.9]]) root.add(P(riv(), DRED, { scale: [1.4, 5, 2.4], pos: [x, y, z * 14.5 + z * (y > 40 ? -1 : 0.5)], rot: [z * -0.2, 0, rz], ink: false }));
  tail.rotation.z = 0.12;

  // stubby T-rex arms with two ivory claws
  const arm = (z) => {
    const pv = group(root, 16, 68, z);
    pv.add(P(lo(), RED, { scale: [6.2, 6.2, 6.2] }));
    rexletSeg(P, pv, [0, 0, 0], [5, -10, z > 0 ? 1.5 : -1.5], 5.6, 4.8, RED);
    rexletSeg(P, pv, [5, -10, z > 0 ? 1.5 : -1.5], [12, -12, z > 0 ? 2 : -2], 4.8, 4, RED);
    pv.add(P(lo(), RED, { scale: [4.8, 4.5, 5], pos: [13, -12, z > 0 ? 2 : -2], ink: 1.6 }));
    for (const dz of [-2, 2]) pv.add(P(cone(1.5, 5.5, 5), IVORY, { pos: [17.5, -14.5, (z > 0 ? 2 : -2) + dz], rot: [0, 0, -2.1], ink: 1.2 }));
    return pv;
  };
  const armB = arm(-17), armF = arm(17);

  // head: big baby skull, chubby cheeks, short rounded snout with nostrils and little teeth
  const head = group(root, 14, 80, 0);
  head.add(P(ico(1), RED, { scale: [24, 22, 22], pos: [2, 22, 0] }));
  for (const z of [-12, 12]) head.add(P(lo(), RED, { scale: [12, 10.5, 9], pos: [12, 11, z], ink: 1.8 }));
  head.add(P(ico(0), RED, { scale: [20, 8.5, 14], pos: [24, 12, 0], rot: [0, 0, -0.08] }));
  for (const z of [-5, 5]) head.add(P(riv(), DRED, { scale: [2.2, 1, 1.5], pos: [40, 16.6, z], rot: [0, 0, -0.5], ink: false }));
  head.add(P(ico(0), MOUTH, { scale: [15, 6, 12], pos: [21, 5, 0], ink: false }));
  for (const s of [-1, 1]) for (const a of [0.3, 0.68, 1.06]) head.add(P(cone(1.5, 4.6, 4), IVORY, { pos: [24 + 18.4 * Math.cos(a), 4.2, s * 12.8 * Math.sin(a)], rot: [Math.PI, 0, 0], ink: 0.9 }));
  [[-17, 26, 6, 0.9], [-21, 15, 6, 1.25], [-19, 5, 5, 1.6]].forEach(([x, y, h, rz]) => spike(head, x, y, 0, h, rz));
  // the helmet: a size too big, tipped back and a little crooked, patched with a brass plate
  const helm = group(head, -1, 41, 0);
  helm.rotation.set(0.1, 0, -0.16);
  helm.add(P(new THREE.SphereGeometry(1, 26, 9, 0, Math.PI * 2, 0, Math.PI * 0.54), GREY, { scale: [26, 21, 25], shiny: true }));
  helm.add(P(new THREE.TorusGeometry(1, 0.085, 5, 30), STEEL, { scale: [26.6, 25.6, 25], rot: [Math.PI / 2, 0, 0], pos: [0, -0.6, 0], shiny: true, ink: 1.6 }));
  helm.add(P(box(18, 5, 4, 1.2), STEEL, { pos: [-2, 20.5, 0], shiny: true, ink: 1.6 }));
  helm.add(P(cone(2.6, 7, 4), STEEL, { pos: [7.5, 23.5, 0], rot: [0, Math.PI / 4, -0.5], scale: [1, 1, 0.6], shiny: true, ink: 1.4 }));
  helm.add(P(cyl(6.5, 6.5, 1.8, 8), IVORY, { pos: [19.2, 13.6, 0], rot: [0, 0, -0.85], ink: 1.6 }));
  for (const [w, h] of [[8, 2.6], [2.6, 8]]) helm.add(P(box(w, 1.2, h, 0.4), STEEL, { pos: [19.8, 14.1, 0], rot: [0, 0, -0.85], ink: false }));
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2 + 0.3;
    helm.add(P(riv(), BRASS, { scale: [1.5, 1.5, 1.5], pos: [Math.cos(a) * 26.8, 1.2, Math.sin(a) * 25.8], shiny: true, ink: false }));
  }
  const patch = group(helm, -4, 10, 22.2);
  patch.rotation.set(-0.5, -0.15, 0.12);
  patch.add(P(box(9, 8, 1.6, 0.6), BRASS, { shiny: true, ink: 1.2 }));
  for (const [x, y] of [[-3, -2.8], [3, -2.8], [-3, 2.8], [3, 2.8]]) patch.add(P(riv(), STEEL, { scale: [0.9, 0.9, 0.9], pos: [x, y, 0.9], ink: false }));

  // jaw: hinged under the cheeks, cream chin, little teeth and a pink tongue
  const jaw = group(head, 8, 7, 0);
  jaw.add(P(ico(0), RED, { scale: [18, 6, 12.5], pos: [13, -1.5, 0] }));
  jaw.add(P(lo(), CREAM, { scale: [13, 3.6, 9.5], pos: [14, -4.6, 0], ink: 1.4 }));
  jaw.add(P(lo(), PINK, { scale: [9, 2.6, 7.5], pos: [12, 3, 0], ink: false }));
  for (const s of [-1, 1]) for (const a of [0.55, 1.0]) jaw.add(P(cone(1.4, 4, 4), IVORY, { pos: [13 + 14.5 * Math.cos(a), 4.6, s * 11 * Math.sin(a)], ink: 0.9 }));
  const JAW = { smile: -0.24, open: -0.5, o: -0.34, grit: 0, flat: -0.04 };

  const eyes = rexletDecal(head, 1.5, 1.05, 0.34, 256, 128, [2, 22, 0], [24.4, 22.4, 22.4]);
  tail.rotation.y = 0;
  return rig({ root, head, headY: 80, armF, armB, eyes, eyeStyle: { iris: '#C8781E', lid: '#E0453A', brow: '#14111A', size: 45, gap: 62 },
    anchors: { head: A(30, 106), top: A(14, 136), center: A(6, 60), muzzle: A(56, 92) }, headR: 40,
    extra: (p) => {
      const t = p.t || 0;
      tail.rotation.y = Math.sin(t / 300) * 0.2;
      tail.rotation.z = 0.12 + Math.sin(t / 420) * 0.06;
      jaw.rotation.z = (JAW[p.mouth] ?? -0.24) + (p.mouth === 'open' ? Math.sin(t / 90) * 0.06 : 0);
    } });
}

// Spooky Sprout helpers. sproutWrap bends a flat extruded shape (x across, y up, z out)
// around the trunk at radius R, centred on azimuth az (0 = facing +x, positive toward +z),
// so carved features hug the bark. sproutGlow packs several wrapped shapes, each with its
// own colour, into ONE unlit mesh (one draw call for the grin, the eye sockets' glow and
// the cracks). sproutDecal is a curved eye decal on the trunk's eye band.
function sproutWrap(shape, R, az = 0, depth = 1, y0 = 0) {
  const g = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: false, curveSegments: 10 });
  const p = g.getAttribute('position');
  const rad = typeof R === 'function' ? R : () => R; // R may follow the trunk's profile: R(y)
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i) + y0, z = p.getZ(i), r0 = rad(y), a = x / r0 - az, rr = r0 + z;
    p.setXYZ(i, rr * Math.cos(a), y, -rr * Math.sin(a));
  }
  g.deleteAttribute('uv');
  g.computeVertexNormals();
  return g;
}
function sproutGlow(parts) {
  const pos = [], col = [], c = new THREE.Color();
  for (const [geo, color] of parts) {
    const p = geo.getAttribute('position');
    c.set(color);
    for (let i = 0; i < p.count; i++) { pos.push(p.getX(i), p.getY(i), p.getZ(i)); col.push(c.r, c.g, c.b); }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  return new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }));
}
function sproutDecal(parent, rTop, rBot, h, arc, cw, ch, y) {
  const fc = faceCanvas(cw, ch);
  const m = new THREE.Mesh(new THREE.CylinderGeometry(rTop, rBot, h, 24, 1, true, Math.PI / 2 - arc / 2, arc), new THREE.MeshBasicMaterial({
    map: fc.tex, transparent: true, alphaTest: 0.4, depthWrite: false,
    polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
  }));
  m.position.y = y;
  m.renderOrder = 2;
  parent.add(m);
  return fc;
}
function sproutSeg(P, parent, a, b, r0, r1, color, s = 6, ink = 3) {
  const p0 = new THREE.Vector3(...a), d = new THREE.Vector3(...b).sub(p0);
  const m = P(cyl(r1, r0, d.length(), s), color, { ink });
  m.position.copy(p0).addScaledVector(d, 0.5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  parent.add(m);
  return m;
}

// Spooky Sprout: a chubby walking stump from Spooky Tree's woods. Carved bark ridges, a cut
// top with growth rings and a jagged broken rim, root feet, twiggy hands held up like the big
// tree's, glowing carved eyes and a jack-o-lantern grin lit from inside, a cluster of
// toadstools, and a little green sprout on top that bobs as it walks.
function sprout(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const BARK = 0x3a3346, BARK2 = 0x2b2735, BARKHI = 0x6c5d94, WOOD = 0xc99262, RING = 0x8a5a3c, DARK = 0x150f1b;
  const LEAF = 0x93d84e, LEAF2 = 0x5aa83a, CAP = 0xff7a1a, CREAM = 0xf6e6c6;
  const lo = () => new THREE.IcosahedronGeometry(1, 2), riv = () => new THREE.IcosahedronGeometry(1, 1);

  // root feet (they stay planted while the trunk bobs)
  for (const s of [-1, 1]) {
    for (const [a, b, r0, r1] of [[[14, 26, s * 14], [34, 3.5, s * 24], 10, 4.8], [[-12, 26, s * 14], [-31, 3.5, s * 27], 9.5, 4.2], [[0, 26, s * 20], [2, 3, s * 38], 8.5, 3.8]]) {
      sproutSeg(P, root, a, b, r0, r1, BARK2);
      const tip = new THREE.Vector3(...b), d = tip.clone().sub(new THREE.Vector3(...a)).setY(0).normalize();
      const c = P(cone(r1 * 1.05, 9, 5), BARK2, { ink: 2 });
      c.position.copy(tip).addScaledVector(d, 3.5).setY(2.6);
      c.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.clone().setY(-0.25).normalize());
      root.add(c);
    }
  }

  // the trunk: a turned, chubby stump profile, wide at the base, bulging at the belly
  const head = group(root, 0, 0, 0);
  const prof = [[0, 8], [37, 9], [34, 15], [30, 24], [29.5, 34], [30.5, 48], [30.2, 62], [28.8, 76], [27, 90], [25.6, 100], [26.4, 104], [27, 107], [25.4, 108]];
  const rOf = (y) => { for (let i = 1; i < prof.length; i++) if (y <= prof[i][1]) { const [r0, y0] = prof[i - 1], [r1, y1] = prof[i]; return r0 + ((r1 - r0) * (y - y0)) / (y1 - y0); } return 28; };
  head.add(P(new THREE.LatheGeometry(prof.map(([r, y]) => new THREE.Vector2(r, y)), 24), BARK));
  // bark ridges on the sides and back (the face stays smooth), alternating dark and light
  // (each ridge is a tapering, slightly wavy sliver bent onto the profile so it hugs the bark)
  const ridge = (y0, y1, w, wob) => {
    const s = new THREE.Shape(), n = 8, L = [], Rr = [];
    for (let k = 0; k <= n; k++) {
      const f = k / n, y = y0 + (y1 - y0) * f, ww = w * Math.sin(Math.PI * (0.08 + 0.84 * f)), c = Math.sin(f * 5 + wob) * 1.4;
      L.push([c - ww, y]); Rr.push([c + ww, y]);
    }
    L.forEach(([x, y], k) => (k ? s.lineTo(x, y) : s.moveTo(x, y)));
    Rr.reverse().forEach(([x, y]) => s.lineTo(x, y));
    return s;
  };
  for (let i = 0; i < 14; i++) {
    const az = 0.85 + i * 0.33 + (i % 2) * 0.05;
    const y0 = 10 + (i % 3) * 5, y1 = 100 - (i % 4) * 9;
    head.add(P(sproutWrap(ridge(0, y1 - y0, 2.2 + (i % 3) * 0.5, i), (y) => rOf(y) - 0.5, az, 2, y0), i % 2 ? BARKHI : BARK2, { ink: 1.4 }));
  }
  // cut top: pale wood with growth rings, ringed by a jagged broken rim of bark
  head.add(P(cyl(25.6, 25.6, 2, 12), WOOD, { pos: [0, 107.2, 0], ink: 1.6 }));
  for (const r of [5.5, 11, 16.5, 22]) head.add(P(new THREE.TorusGeometry(r, 0.7, 4, 36), RING, { pos: [0.5, 108.2, 0.5], rot: [Math.PI / 2, 0, 0], ink: false }));
  head.add(P(riv(), RING, { scale: [2, 0.6, 2], pos: [0.5, 108.3, 0.5], ink: false }));
  [[2.3, 14, 6, 0.2], [2.85, 8, 5, -0.15], [3.45, 18, 7, 0.1], [4.05, 9, 5, -0.25], [4.75, 12, 6, 0.15], [5.4, 6, 4.5, 0.3]].forEach(([az, h, w, lean]) => {
    const g = group(head, 25.2 * Math.cos(az), 105, 25.2 * Math.sin(az));
    g.rotation.y = -az;
    g.add(P(cone(w, h, 4), BARK, { pos: [0, h / 2, 0], rot: [lean, Math.PI / 4, -0.12], scale: [0.5, 1, 1], ink: 2 }));
  });

  // carved face: dark cut rims (painted) under glowing insides (one unlit mesh)
  const grin = (k, d = 0) => {
    // jack-o-lantern grin with two square top teeth; d insets the outline (for the rim's hole)
    const s = new THREE.Shape(), v = (x, y) => [x * k, y * k];
    s.moveTo(...v(-18 + d, 6 - d * 0.6));
    s.quadraticCurveTo(...v(-12, 2 - d), ...v(-7 + d, 1.2 - d)); s.lineTo(...v(-7 + d, -2.6 - d)); s.lineTo(...v(-3 - d, -2.6 - d)); s.lineTo(...v(-3 - d, 0.6 - d));
    s.lineTo(...v(3 + d, 0.6 - d)); s.lineTo(...v(3 + d, -2.6 - d)); s.lineTo(...v(7 - d, -2.6 - d)); s.lineTo(...v(7 - d, 1.2 - d));
    s.quadraticCurveTo(...v(12, 2 - d), ...v(18 - d, 6 - d * 0.6));
    s.quadraticCurveTo(...v(14 - d, -9 + d), ...v(0, -10 + d));
    s.quadraticCurveTo(...v(-14 + d, -9 + d), ...v(-18 + d, 6 - d * 0.6));
    return s;
  };
  const grinRim = () => { const s = grin(1.12); s.holes.push(grin(1, 0.4)); return s; };
  const core = new THREE.Shape();
  core.moveTo(-11, -4); core.quadraticCurveTo(0, -6.5, 11, -4); core.quadraticCurveTo(0, -14, -11, -4);
  const crack = (pts) => { const s = new THREE.Shape(); pts.forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y))); s.closePath(); return s; };
  const crackA = [[0, 0], [2.2, 5], [0.6, 9], [3.2, 15], [1.6, 21], [-0.4, 15], [-2, 9], [-0.6, 5]];
  const crackB = [[0, 0], [1.6, 4], [0, 8], [1.8, 12], [-0.6, 12.5], [-1.6, 8], [-0.4, 4]];
  const RG = rOf(54);
  head.add(P(sproutWrap(grinRim(), RG + 0.15, 0, 1), DARK, { pos: [0, 54, 0], ink: false }));
  const glowParts = [
    [sproutWrap(grin(1), RG + 0.45, 0, 0.5).translate(0, 54, 0), 0xff8a1f],
    [sproutWrap(core, RG + 0.75, 0, 0.3).translate(0, 54, 0), 0xffd24a],
    [sproutWrap(crack(crackA), rOf(40) + 0.3, 1.5, 0.4).translate(0, 30, 0), 0xff8a1f],
    [sproutWrap(crack(crackB), rOf(76) + 0.3, -1.6, 0.4).translate(0, 70, 0), 0xff8a1f],
    [sproutWrap(crack(crackB), rOf(60) + 0.3, 2.9, 0.4).translate(0, 56, 0), 0xff8a1f],
  ];
  head.add(sproutGlow(glowParts));
  for (const [pts, az, y] of [[crackA, 1.5, 30], [crackB, -1.6, 70], [crackB, 2.9, 56]]) {
    const wide = crack(pts.map(([x, yy]) => [x * 1.8, yy * 1.08 - 0.8]));
    head.add(P(sproutWrap(wide, rOf(y + 6) + 0.1, az, 0.3), DARK, { pos: [0, y, 0], ink: false }));
  }
  // carved brow ridges: a little mischievous, never mean
  for (const s of [-1, 1]) {
    const b = new THREE.Shape();
    b.moveTo(-6.5, -0.6); b.quadraticCurveTo(0, 3.6, 6.5, -0.6); b.lineTo(6, 1.8); b.quadraticCurveTo(0, 6.2, -6, 1.8); b.closePath();
    const bg = sproutWrap(b, rOf(95) - 0.2, 0, 2.4);
        head.add(P(bg, BARKHI, { pos: [0, 95, 0], rot: [0, s * 0.42, 0], ink: 1.6 }));
  }
  const eyes = sproutDecal(head, rOf(97) + 0.45, rOf(71) + 0.45, 26, 1.8, 256, 96, 84);

  // a broken branch stub on the back with one stubborn leaf
  sproutSeg(P, head, [-22, 84, -8], [-38, 96, -12], 6.5, 4, BARK);
  head.add(P(cyl(4.2, 4.2, 1, 8), WOOD, { pos: [-38.4, 96.3, -12.1], rot: [0.25, 0, 0.93], ink: 1.2 }));
  head.add(P(lo(), LEAF2, { scale: [5, 1, 2.8], pos: [-33, 95, -15], rot: [0.5, 0.8, 0.9], ink: 1.4 }));

  // toadstools sprouting from the bark (camera side)
  for (const [y, az, s] of [[26, 0.95, 1], [34, 1.22, 0.75], [22, 1.35, 0.55]]) {
    const rr = rOf(y), g = group(head, rr * Math.cos(az), y, rr * Math.sin(az));
    g.rotation.y = -az;
    g.add(P(cyl(2.4 * s, 3 * s, 9 * s, 6), CREAM, { pos: [3 * s, 2 * s, 0], rot: [0, 0, -0.5], ink: 1.4 }));
    g.add(P(new THREE.SphereGeometry(1, 16, 6, 0, Math.PI * 2, 0, Math.PI * 0.5), CAP, { scale: [8 * s, 5.5 * s, 8 * s], pos: [6 * s, 6.5 * s, 0], rot: [0, 0, -0.45], ink: 1.6 }));
    for (const [dx, dz] of [[0, 0], [-3, 3.5], [2, -4], [-2, -3.6]]) g.add(P(riv(), CREAM, { scale: [1.3 * s, 0.8 * s, 1.3 * s], pos: [6 * s + dx * s * 0.9 + 2.2 * s, 6.5 * s + 5.4 * s - Math.abs(dx) * 0.35 * s - 0.6 * s, dz * s], rot: [0, 0, -0.45], ink: false }));
  }

  // twiggy arms held up like the big tree's, each with three finger twigs and a leaf
  const branch = (z) => {
    const s = Math.sign(z), pv = group(root, 0, 76, z);
    sproutSeg(P, pv, [-2, -6, -s * 8], [2, 6, s * 10], 8.5, 6.2, BARK);
    sproutSeg(P, pv, [2, 6, s * 10], [6, 20, s * 17], 6.2, 4.6, BARK);
    pv.add(P(lo(), BARK, { scale: [6, 5.6, 6], pos: [2, 6, s * 10], ink: 1.6 }));
    pv.add(P(lo(), BARK, { scale: [5.2, 5.2, 5.2], pos: [6, 20, s * 17], ink: 1.6 }));
    pv.add(P(lo(), BARKHI, { scale: [2.6, 1.8, 2], pos: [3.4, 12, s * 14.6], rot: [s * 0.6, 0, 0], ink: 1.2 }));
    for (const [dx, dy, dz] of [[2, 11, -1], [6, 9, 4], [-2, 8, 5]]) sproutSeg(P, pv, [6, 20, s * 17], [6 + dx, 20 + dy, s * (17 + dz)], 3.4, 1.7, BARK, 5, 1.6);
    sproutSeg(P, pv, [3, 10, s * 12], [8, 13, s * 6], 2.4, 1.2, BARK, 5, 1.4);
    pv.add(P(lo(), LEAF, { scale: [4.5, 1, 2.6], pos: [10.5, 14.5, s * 4.5], rot: [0.4 * s, 0.5, 0.6], ink: 1.4 }));
    return pv;
  };
  const armB = branch(-28), armF = branch(28);

  // the sprout on top: a curly stem with two leaves, bobbing
  const sp = group(head, -4, 108, 6);
  sproutSeg(P, sp, [0, 0, 0], [1, 8, 0], 1.8, 1.5, LEAF2, 6, 1.4);
  sproutSeg(P, sp, [1, 8, 0], [3.5, 14, 0], 1.5, 1.2, LEAF2, 6, 1.4);
  sp.add(P(lo(), LEAF, { scale: [8, 1.4, 4.2], pos: [9, 15.5, 1.5], rot: [0.2, -0.3, 0.45], ink: 1.6 }));
  sp.add(P(lo(), LEAF2, { scale: [6.5, 1.3, 3.6], pos: [-2.5, 15, -1], rot: [-0.2, 0.4, -0.6], ink: 1.6 }));
  sp.add(P(lo(), LEAF, { scale: [1.6, 1.6, 1.6], pos: [3.5, 14.3, 0], ink: 1.2 }));

  // eyes: glowing carved almonds with pupils, in dark carved sockets
  const eyeSt = { glow: '#FFB22E', pupil: true, size: 34, gap: 58 };
  const updEyes = faceUpdater(eyes, (g, W, H, e, m, t) => {
    paintEyes(g, W, H, e, eyeSt, t);
    g.save();
    g.globalCompositeOperation = 'destination-over';
    g.fillStyle = '#1A1220';
    for (const side of [-1, 1]) { g.beginPath(); g.ellipse(W / 2 + side * eyeSt.gap, H * 0.55, eyeSt.size * 1.3, eyeSt.size * 1.18, 0, 0, Math.PI * 2); g.fill(); }
    g.restore();
  });
  return rig({ root, head, headY: 0, armF, armB, eyes: null, anchors: { head: A(24, 82), top: A(0, 132), center: A(4, 60) }, headR: 46,
    extra: (p) => {
      const t = p.t || 0;
      updEyes(p);
      sp.rotation.z = Math.sin(t / 260) * 0.22;
      sp.rotation.x = Math.sin(t / 340) * 0.12;
    } });
}

// Rock Minnow helpers: an eye decal that hugs the body's curve (a sphere cap scaled to the
// body ellipsoid; `lift` raises the cap's centre), a scalloped fin fan (flat, in its local
// XY plane, rays from the origin between angles a0 and a1), and a stamp that sets a part
// onto the body ellipsoid's surface facing outward.
function minnowDecal(parent, arcW, arcH, lift, cw, ch, pos, scale) {
  const fc = faceCanvas(cw, ch);
  const geo = new THREE.SphereGeometry(1, 24, 10, Math.PI - arcW / 2, arcW, Math.PI / 2 - arcH / 2 - lift, arcH);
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
function minnowFan(r, a0, a1, rays, depth = 1.6) {
  const s = new THREE.Shape();
  s.moveTo(0, 0);
  for (let i = 0; i <= rays * 2; i++) {
    const a = a0 + ((a1 - a0) * i) / (rays * 2), rr = i % 2 ? r * 0.8 : r * (1 - 0.12 * Math.abs(i / rays - 1));
    s.lineTo(Math.cos(a) * rr, Math.sin(a) * rr);
  }
  s.closePath();
  const g = new THREE.ExtrudeGeometry(s, { depth, bevelEnabled: false });
  g.translate(0, 0, -depth / 2);
  return g;
}
function minnowOnBody(mesh, C, R, u, az, out = 0) {
  const d = new THREE.Vector3(Math.cos(u) * Math.cos(az), Math.sin(u), Math.cos(u) * Math.sin(az));
  const n = new THREE.Vector3(d.x / R[0], d.y / R[1], d.z / R[2]).normalize();
  mesh.position.set(C[0] + R[0] * d.x, C[1] + R[1] * d.y, C[2] + R[2] * d.z).addScaledVector(n, out);
  mesh.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), n);
  return mesh;
}

// Rock Minnow: a little fish from Rockfish's reef that stands and bounces on its tail. Silver
// with a blue back, pebble scales, and Rockfish-style blue armour trimmed in orange: a
// helmet cap with a steel crest spike, shoulder plates and a buckled belt. Gold fins with
// dark rays, big eyes, pouty lips ready to blow a bubble.
function minnow(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const SILVER = 0xd8e2f4, BELLY = 0xfffaf0, BLUE = 0x4e7be0, ARMOR = 0x2c5fd0, ORANGE = 0xff8a1f, STEEL = 0xbcc5d6;
  const FIN = 0xf2b844, FINDARK = 0xc77a24, MOUTH = 0x5a1a2a, LIP = 0xff9a7a, PEB = 0x93a6cc, PEB2 = 0x6d80ab;
  const lo = () => new THREE.IcosahedronGeometry(1, 2), riv = () => new THREE.IcosahedronGeometry(1, 1);
  const C = [0, 74, 0], R = [26, 35, 26], CB = [-5, 75, 0], RB = [25.2, 34.6, 26.4];

  // tail fin: two lobes splayed on the ground like feet, with dark rays (stays planted)
  root.add(P(lo(), SILVER, { scale: [8, 9, 7.5], pos: [-4, 13, 0] }));
  for (const s of [-1, 1]) {
    const lobe = group(root, -3, 7, s * 4);
    lobe.rotation.set(s * -1.12, 0, 0);
    lobe.add(P(minnowFan(30, -0.62, 0.62, 4, 2.4), FIN, { rot: [0, Math.PI / 2, Math.PI / 2], ink: 1.6 }));
    for (const a of [-0.38, 0, 0.38]) lobe.add(P(capsule(0.8, 20, 2, 5), FINDARK, { pos: [Math.sin(a) * 13, 13 * Math.cos(a), 1.4], rot: [0, 0, -a], ink: false }));
    for (const a of [-0.38, 0, 0.38]) lobe.add(P(capsule(0.8, 20, 2, 5), FINDARK, { pos: [Math.sin(a) * 13, 13 * Math.cos(a), -1.4], rot: [0, 0, -a], ink: false }));
  }

  // body: silver teardrop with a blue back and a cream belly
  const body = group(root, 0, 0, 0);
  body.add(P(ico(1), SILVER, { scale: R, pos: C }));
  body.add(P(ico(1), BLUE, { scale: RB, pos: CB }));
  body.add(P(ico(0), SILVER, { scale: [18, 22, 17], pos: [-2, 44, 0] }));
  body.add(P(ico(0), BELLY, { scale: [12, 19, 16], pos: [14, 57, 0], ink: 1.8 }));
  body.add(P(cyl(11, 6, 26, 7), SILVER, { pos: [-3.5, 29, 0] }));
  // gills
  for (const s of [-1, 1]) for (const k of [0, 1]) body.add(minnowOnBody(P(new THREE.TorusGeometry(7 - k * 2, 0.8, 4, 14, Math.PI * 0.9), PEB2, { ink: false }), C, R, 0.08, s * (1.05 + k * 0.2), 0.2));
  // pebble scales on the back and flanks
  for (let row = 0; row < 5; row++) for (let col = 0; col < 6; col++) {
    const u = -0.42 + row * 0.2, az = 1.75 + col * 0.55 + (row % 2) * 0.27, sz = 3.6 - ((row + col) % 3) * 0.45;
    body.add(minnowOnBody(P(riv(), (row + col) % 3 ? PEB : PEB2, { scale: [sz * 1.25, sz, 1.3], ink: 1.1 }), CB, RB, u, az, 0.2));
  }
  // pouty lips around a little round mouth
  body.add(P(lo(), MOUTH, { scale: [2.4, 3.4, 7.4], pos: [26.6, 61.5, 0], ink: false }));
  body.add(P(new THREE.TorusGeometry(1, 0.42, 8, 24), LIP, { scale: [8.4, 4.4, 5], pos: [27.2, 61.5, 0], rot: [0, Math.PI / 2, 0], ink: 1.6 }));
  body.add(P(lo(), LIP, { scale: [4.4, 2.6, 7.6], pos: [27, 57.6, 0], rot: [0, 0, -0.2], ink: 1.6 }));
  // dorsal fin fanning up and back, Rockfish-spiky
  body.add(P(minnowFan(27, 1.25, 3.15, 6), FIN, { pos: [-12, 94, 0], ink: 1.8 }));
  for (let k = 0; k < 6; k++) { const a = 1.25 + (1.9 * (k + 0.5)) / 6; body.add(P(cone(1.4, 29, 4), FINDARK, { pos: [-12 + Math.cos(a) * 13.5, 94 + Math.sin(a) * 13.5, 0], rot: [0, 0, a - Math.PI / 2], ink: 1 })); }

  // armour: helmet cap tipped back with orange trim, crest spike and rivets
  const helm = group(body, ...C);
  helm.rotation.z = 0.3;
  const HT = Math.PI * 0.27, ha = R[0] + 1.3, hb = R[1] + 1.3, hc = R[2] + 1.3;
  helm.add(P(new THREE.SphereGeometry(1, 26, 7, 0, Math.PI * 2, 0, HT), ARMOR, { scale: [ha, hb, hc], shiny: true }));
  helm.add(P(new THREE.TorusGeometry(1, 0.075, 5, 30), ORANGE, { scale: [ha * Math.sin(HT), hc * Math.sin(HT), 22], pos: [0, hb * Math.cos(HT), 0], rot: [Math.PI / 2, 0, 0], ink: 1.4 }));
  helm.add(P(cone(3.2, 13, 4), STEEL, { pos: [-2, hb + 4.5, 0], rot: [0, Math.PI / 4, 0.15], scale: [1, 1, 0.6], shiny: true, ink: 1.4 }));
  helm.add(P(box(16, 3, 5, 1), ORANGE, { pos: [4, hb - 1.2, 0], rot: [0, 0, -0.32], ink: 1.2 }));
  for (let i = 0; i < 8; i++) { const a = (i / 8) * Math.PI * 2 + 0.4; helm.add(P(riv(), STEEL, { scale: [1.2, 1.2, 1.2], pos: [Math.cos(a) * ha * Math.sin(HT) * 0.97, hb * Math.cos(HT) + 2.4, Math.sin(a) * hc * Math.sin(HT) * 0.97], shiny: true, ink: false })); }
  // belt with an orange buckle
  body.add(P(new THREE.TorusGeometry(1, 0.13, 5, 30), ARMOR, { scale: [18.2, 17.4, 17.6], pos: [-1.5, 37, 0], rot: [Math.PI / 2, 0, 0], shiny: true }));
  body.add(P(box(4, 8, 10, 1.4), ORANGE, { pos: [17.4, 37, 0], ink: 1.4 }));
  body.add(P(box(1.4, 3.6, 5, 0.5), STEEL, { pos: [19.4, 37, 0], shiny: true, ink: false }));
  // shoulder plates over the fins
  for (const s of [-1, 1]) {
    body.add(P(lo(), ARMOR, { scale: [8.5, 6.5, 5], pos: [4, 66, s * 23.5], rot: [s * 0.35, 0, 0], shiny: true }));
    body.add(P(new THREE.TorusGeometry(1, 0.14, 4, 16, Math.PI), ORANGE, { scale: [8.6, 6.6, 5], pos: [4, 66, s * 23.5], rot: [s * 0.35, 0, 0], ink: false }));
    body.add(P(riv(), STEEL, { scale: [1.3, 1.3, 1.3], pos: [5, 70.5, s * 26.6], shiny: true, ink: false }));
  }

  // pectoral fins (they flap)
  const fin = (z) => {
    const s = Math.sign(z), pv = group(body, 4, 62, z);
    const f = group(pv, 0, 0, 0);
    f.rotation.set(-s * 1.05, 0, 0);
    f.add(P(minnowFan(22, -2.15, -0.95, 4, 2), FIN, { rot: [0, -Math.PI / 2, 0], scale: [1, 1, 1], ink: 1.6 }));
    for (const a of [-1.95, -1.7, -1.45, -1.2]) {
      const ray = P(capsule(0.65, 13, 2, 5), FINDARK, { ink: false });
      ray.position.set(1.2, Math.sin(a) * 9, Math.cos(a) * 9);
      ray.rotation.x = Math.PI / 2 - a;
      f.add(ray);
    }
    return pv;
  };
  const armB = fin(-26), armF = fin(26);

  const eyes = minnowDecal(body, 1.3, 0.7, 0.42, 256, 128, C, [R[0] + 0.4, R[1] + 0.4, R[2] + 0.4]);
  return rig({ root, head: body, headY: 0, armF, armB, eyes, eyeStyle: { iris: '#FFB000', lid: '#C9D2E4', size: 46, gap: 62 },
    anchors: { head: A(30, 84), top: A(4, 126), center: A(6, 66), muzzle: A(56, 62) }, headR: 40,
    extra: (p) => { body.position.y = Math.abs(Math.sin((p.t || 0) / 260)) * 6 + (p.headBob || 0); } });
}

// Tin Squire eyes: a painted-eye canvas wrapped on a cap of the head sphere, so the
// eyes sit on the face and read head-on and in three-quarter view. thetaC is the
// cap centre measured down from the top of the sphere (PI / 2 = the equator).
function squireEyes(parent, r, arcW, arcH, thetaC, cw, ch, pos) {
  const fc = faceCanvas(cw, ch);
  const geo = new THREE.SphereGeometry(r, 20, 10, Math.PI - arcW / 2, arcW, thetaC - arcH / 2, arcH);
  const m = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({
    map: fc.tex, transparent: true, alphaTest: 0.4, depthWrite: false,
    polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
  }));
  m.position.set(...pos);
  m.renderOrder = 2;
  parent.add(m);
  return fc;
}
// A turned profile ([radius, y] pairs, listed top to bottom) spun round the y axis:
// helmet brims, skirts, pot lids. Reversed so the faces point outward.
const squireLathe = (pts, s = 24) => new THREE.LatheGeometry(pts.map(([r, y]) => new THREE.Vector2(r, y)).reverse(), s);

// Tin Squire: Young Arthur's wind-up tin soldier. A little knight-in-training in a
// polished kettle helmet with a red crest, red tunic under a tin breastplate stamped
// with Arthur's gold crown, a wooden practice sword and a pot-lid shield. The brass
// wind-up key on his back never stops turning.
function squire(flash) {
  const P = maker(flash);
  const S = (d) => new THREE.IcosahedronGeometry(1, d); // detail by size: keeps the tri count down
  const T = (r, tube, ts = 28) => new THREE.TorusGeometry(r, tube, 6, ts);
  const root = new THREE.Group();
  const TIN = 0x9aa6bc, TIN2 = 0xc9d2e2, DTIN = 0x5f6a82, RED = 0xd7263d, GOLD = 0xf2c14e, WOOD = 0xd2a660, WOOD2 = 0x8a5a2e;
  const SKIN = 0xf5c7a9, CHEEK = 0xf28c96, BELT = 0x6b3f1f, GEM = 0x3a6fd8, LIP = 0x8a2232;
  // tin boots and legs
  for (const z of [-8.5, 8.5]) {
    root.add(P(box(21, 4, 12, 1.6), DTIN, { pos: [3.5, 2, z], shiny: true })); // sole
    root.add(P(S(3), DTIN, { scale: [11, 7, 6.8], pos: [3, 6.5, z], shiny: true })); // boot
    root.add(P(cyl(6.2, 6.6, 4, 8), TIN2, { pos: [0, 12, z], shiny: true, ink: 1.4 })); // boot cuff
    root.add(P(cyl(5.4, 4.6, 22, 8), TIN, { pos: [0, 23, z], shiny: true })); // greave
    root.add(P(S(2), TIN2, { scale: [4.4, 4, 4.6], pos: [3.6, 25, z], shiny: true, ink: 1.2 })); // knee cop
  }
  // red tunic skirt with a gold hem, leather belt and buckle
  root.add(P(squireLathe([[13, 47], [14.2, 40], [16.2, 32.5], [16.4, 30.6], [14, 30.4]]), RED, { ink: 2 }));
  root.add(P(T(16.3, 1.4, 24), GOLD, { pos: [0, 31.2, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: 1.2 }));
  root.add(P(cyl(14, 14.4, 5, 8), BELT, { pos: [0, 46, 0], ink: 1.6 }));
  root.add(P(box(2.6, 7, 8, 1), GOLD, { pos: [14.3, 46, 0], shiny: true, ink: 1.2 }));
  root.add(P(new THREE.BoxGeometry(1, 3.4, 3.6), BELT, { pos: [15.5, 46, 0], ink: false }));
  // chest: red tunic, tin breastplate with rivets and Arthur's gold crown
  root.add(P(S(4), RED, { scale: [14, 17, 14.5], pos: [0, 61, 0] }));
  root.add(P(S(3), TIN, { scale: [9.6, 13.6, 12.8], pos: [6.6, 62, 0], shiny: true }));
  for (const y of [54, 70]) for (const z of [-8, 8]) root.add(P(S(1), GOLD, { scale: [1.3, 1.3, 1.3], pos: [11.4, y, z], shiny: true, ink: false }));
  root.add(P(new THREE.BoxGeometry(1.4, 2.6, 8.4), GOLD, { pos: [15.7, 60.5, 0], shiny: true, ink: 1 }));
  for (const z of [-3.2, 0, 3.2]) root.add(P(cone(1.5, 4.2, 4), GOLD, { pos: [15.5, 63.6, z], shiny: true, ink: 1 }));
  root.add(P(S(1), GEM, { scale: [0.9, 1.3, 1.3], pos: [16.5, 60.5, 0], shiny: true, ink: false }));
  // neck and gold gorget
  root.add(P(cyl(5.6, 6.6, 7, 8), SKIN, { pos: [1, 80, 0], ink: 1.4 }));
  root.add(P(T(9.4, 2.6, 24), GOLD, { pos: [0.5, 77.5, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: 1.4 }));

  // wind-up key on his back: a brass figure-eight bow on a shaft
  const key = group(root, -13.2, 63, 0);
  key.add(P(cyl(1.5, 1.5, 8, 8), GOLD, { pos: [-4, 0, 0], rot: [0, 0, Math.PI / 2], shiny: true, ink: 1 }));
  key.add(P(S(1), GOLD, { scale: [2.6, 2.6, 2.6], pos: [-8.4, 0, 0], shiny: true, ink: 1 }));
  for (const z of [-4.8, 4.8]) key.add(P(T(4, 1.5, 14), GOLD, { pos: [-8.4, 0, z], rot: [0, Math.PI / 2, 0], shiny: true, ink: 1 }));

  // head: round face, rosy cheeks, button nose
  const head = group(root, 1, 84, 0);
  head.add(P(S(4), SKIN, { scale: [17, 17, 17], pos: [0, 16, 0] }));
  head.add(P(S(2), SKIN, { scale: [2.5, 2.3, 2.8], pos: [16.5, 8.2, 0], ink: 1 }));
  for (const z of [-9, 9]) {
    head.add(P(S(1), CHEEK, { scale: [1.4, 2.6, 3.6], pos: [14.4, 7.5, z], rot: [0, z > 0 ? -0.6 : 0.6, 0], ink: false }));
    head.add(P(S(1), SKIN, { scale: [2.6, 4, 2.4], pos: [-0.5, 13, z > 0 ? 16.8 : -16.8], ink: 1 })); // ears
  }
  const smile = new THREE.TorusGeometry(4.2, 0.85, 5, 12, Math.PI * 0.75);
  smile.rotateZ(-Math.PI / 2 - Math.PI * 0.375); smile.rotateY(Math.PI / 2);
  head.add(P(smile, LIP, { pos: [14.4, 7.4, 0], ink: false }));
  // kettle helmet: polished dome, wide turned brim, gold band with a blue gem, red crest
  head.add(P(new THREE.SphereGeometry(16.6, 28, 8, 0, Math.PI * 2, 0, Math.PI / 2), TIN, { pos: [0, 21.6, 0], shiny: true }));
  head.add(P(squireLathe([[16.3, 21], [20.5, 19.6], [23, 17.6], [23.2, 16.6], [22.4, 16.4], [19.5, 18.2], [16.4, 19.6]]), 0x7f8aa2, { shiny: true, ink: 1.8 }));
  head.add(P(T(23, 0.9, 28), GOLD, { pos: [0, 17.1, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: false }));
  head.add(P(T(16.7, 1.5, 24), GOLD, { pos: [0, 22.8, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: 1.2 }));
  head.add(P(S(2), GEM, { scale: [1.4, 2.4, 2.4], pos: [17.6, 23.6, 0], shiny: true, ink: false }));
  head.add(P(S(2), GOLD, { scale: [2.8, 2.2, 2.8], pos: [0, 38, 0], shiny: true, ink: 1 }));
  [[0.45, 6.6, 4.4], [0.1, 8, 5.4], [-0.3, 8.4, 5.6], [-0.7, 7.6, 5.2], [-1.05, 6.4, 4.4], [-1.35, 4.8, 3.6]].forEach(([a, h, l]) => {
    head.add(P(S(2), RED, { scale: [l, h, 3.6], pos: [Math.sin(a) * 20, 22 + Math.cos(a) * 20, 0], rot: [0, 0, -a], ink: 1.6 }));
  });
  const eyes = squireEyes(head, 17.35, 1.45, 0.72, Math.PI / 2 + 0.2, 160, 80, [0, 16, 0]);

  // arms: tin pauldrons, red sleeves, gold cuffs, tin gauntlets
  const arm = (z) => {
    const pv = group(root, 0, 72, z);
    pv.rotation.x = z > 0 ? -0.14 : 0.14;
    pv.add(P(new THREE.SphereGeometry(7.6, 18, 6, 0, Math.PI * 2, 0, Math.PI / 2), TIN, { pos: [0, 0.2, 0], scale: [1, 0.9, 1.05], shiny: true }));
    pv.add(P(T(7.4, 1.1, 20), GOLD, { pos: [0, 0.4, 0], rot: [Math.PI / 2, 0, 0], shiny: true, ink: 1 }));
    pv.add(P(cyl(4.4, 4, 14, 8), RED, { pos: [0, -7, 0] }));
    pv.add(P(S(1), RED, { scale: [4.2, 4.2, 4.2], pos: [0, -14, 0], ink: 1.4 }));
    pv.add(P(cyl(4, 3.6, 12, 8), RED, { pos: [0.6, -20, 0] }));
    pv.add(P(cyl(4.6, 4.2, 4.4, 8), TIN2, { pos: [0.8, -25.6, 0], shiny: true, ink: 1.2 }));
    pv.add(P(S(3), TIN, { scale: [4.8, 4.6, 4.6], pos: [1, -30, 0], shiny: true, ink: 1.4 }));
    return pv;
  };
  const armB = arm(-14), armF = arm(14);
  // wooden practice sword, held up at the shoulder
  const sw = group(armF, 1.5, -30, 2);
  sw.rotation.set(0, -0.45, -0.3);
  sw.add(P(cyl(1.6, 1.7, 9, 8), WOOD2, { ink: 1 }));
  for (const y of [-2, 2]) sw.add(P(new THREE.TorusGeometry(1.75, 0.5, 4, 10), WOOD, { pos: [0, y, 0], rot: [Math.PI / 2, 0, 0], ink: false }));
  sw.add(P(S(2), GOLD, { scale: [2.6, 2.6, 2.6], pos: [0, -5.8, 0], shiny: true, ink: 1 }));
  sw.add(P(box(15, 3, 4, 1.2), WOOD2, { pos: [0, 5.6, 0], ink: 1.2 }));
  for (const x of [-7.6, 7.6]) sw.add(P(S(1), GOLD, { scale: [1.8, 1.8, 1.8], pos: [x, 5.6, 0], shiny: true, ink: false }));
  const bs = new THREE.Shape();
  bs.moveTo(-2.7, 0); bs.lineTo(2.7, 0); bs.lineTo(2.5, 27); bs.lineTo(0, 33); bs.lineTo(-2.5, 27); bs.closePath();
  const blade = new THREE.ExtrudeGeometry(bs, { depth: 1.6, bevelEnabled: true, bevelThickness: 0.6, bevelSize: 0.6, bevelSegments: 1, curveSegments: 1 });
  blade.translate(0, 7, -0.8);
  sw.add(P(blade, WOOD, { ink: 1.4 }));
  // pot-lid shield: domed tin lid, rolled rim, brass knob, turned outward
  const lg = group(armB, 1, -29, -5);
  lg.rotation.y = -0.5;
  const li = group(lg, 0, 0, 0);
  li.rotation.x = -Math.PI / 2;
  li.add(P(squireLathe([[0, 3.4], [5, 3.1], [9.6, 2.1], [12.6, 0.6], [13, -0.5], [12.4, -0.9], [0, -0.9]]), TIN, { shiny: true, ink: 1.8 }));
  li.add(P(T(12.9, 1.1, 24), TIN2, { rot: [Math.PI / 2, 0, 0], shiny: true, ink: 1 }));
  li.add(P(cyl(1.1, 1.3, 2, 8), GOLD, { pos: [0, 4, 0], shiny: true, ink: false }));
  li.add(P(S(2), GOLD, { scale: [2.6, 1.9, 2.6], pos: [0, 5.4, 0], shiny: true, ink: 1 }));

  return rig({ root, head, headY: 84, armF, armB, eyes, eyeStyle: { iris: '#3A6FD8', lid: '#F5C7A9', brow: '#6A4424', size: 28, gap: 42 },
    anchors: { head: A(16, 100), top: A(0, 124), center: A(0, 60), muzzle: A(20, 92) }, headR: 30,
    extra: (p) => {
      key.rotation.x = (p.t || 0) / 300;
      if (p.action === 'guard') armB.rotation.z = 1.25; // pot lid up
    } });
}

// Bog Frog eyes: one painted canvas (two eyes) shared by two caps, one on each eye
// bulb. Each cap shows its own half of the canvas, so the rig's eye expressions
// (blink, angry, happy, squint, swirl) play on both bulbs.
function frogEyes(parent, r, arc, cw, ch, posL, posR) {
  const fc = faceCanvas(cw, ch);
  const mat = new THREE.MeshBasicMaterial({
    map: fc.tex, transparent: true, alphaTest: 0.4, depthWrite: false,
    polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
  });
  [[posL, 0], [posR, 1]].forEach(([pos, half]) => {
    const geo = new THREE.SphereGeometry(r, 16, 12, Math.PI - arc / 2, arc, Math.PI / 2 - arc / 2, arc);
    const uv = geo.getAttribute('uv');
    for (let i = 0; i < uv.count; i++) uv.setX(i, half * 0.5 + uv.getX(i) * 0.5);
    const m = new THREE.Mesh(geo, mat);
    m.position.set(...pos);
    m.renderOrder = 2;
    parent.add(m);
  });
  return fc;
}

// Bog Frog: Wicked Wanda's hoppy helper from the pond. A round, squishy pond frog
// wearing a hand-me-down mini witch's hat (crooked tip, pink band, gold buckle),
// big bulging eyes, a wide grin with a pink tongue peeking out, spotty back and
// big webbed feet. The whole frog hops; its tongue shoots out when it attacks.
function frog(flash) {
  const P = maker(flash);
  const S = (d) => new THREE.IcosahedronGeometry(1, d); // detail by size: keeps the tri count down
  const root = new THREE.Group();
  const GREEN = 0x34a84a, DARK = 0x1f7a36, BELLY = 0xd2ec5a, PAD = 0x9be06a, PINK = 0xe07ab0, MOUTH = 0x3a1030, HAT = 0x56287c, GOLD = 0xf2c14e;
  const body = group(root, 0, 0, 0); // the whole frog hops
  // hind legs: chunky folded thighs and big webbed feet with round toe pads
  for (const s of [-1, 1]) {
    body.add(P(S(3), GREEN, { shiny: true, scale: [17, 12, 10.5], pos: [-3, 15, s * 25], rot: [s * -0.15, 0, 0.32] }));
    body.add(P(S(2), GREEN, { shiny: true, scale: [8, 7, 7], pos: [10, 10, s * 26], ink: 1.6 })); // ankle
    body.add(P(S(3), GREEN, { shiny: true, scale: [12, 3.6, 9.5], pos: [17, 3.6, s * 23] })); // foot
    for (const a of [-0.55, 0, 0.55]) {
      const b = a + s * 0.3, d = [Math.cos(b), 0, Math.sin(b)];
      body.add(P(new THREE.CapsuleGeometry(1.9, 6, 2, 6), GREEN, { shiny: true, pos: [17 + d[0] * 10, 2.6, s * 23 + d[2] * 10], rot: [0, -b, -Math.PI / 2], ink: 1 }));
      body.add(P(S(1), PAD, { scale: [3.2, 2.3, 3.2], pos: [17 + d[0] * 15, 2.4, s * 23 + d[2] * 15], ink: 1 }));
    }
  }
  // round body and wide head, pale belly and chin
  body.add(P(S(4), GREEN, { shiny: true, scale: [29, 32, 31], pos: [0, 42, 0] }));
  body.add(P(S(4), GREEN, { shiny: true, scale: [31, 21, 35], pos: [7, 68, 0] }));
  body.add(P(S(3), BELLY, { scale: [20, 24, 24], pos: [12, 37, 0], ink: 1.6 }));
  body.add(P(S(3), BELLY, { scale: [16, 8.5, 25], pos: [17, 55, 0], ink: false }));
  // spots and warts on the back and crown
  [[150, 10, 4.6], [185, 25, 5.2], [215, 5, 4.2], [130, 32, 3.6], [235, 30, 3.8], [170, -15, 3.8], [200, -25, 4.2], [115, -5, 3.2], [245, -8, 3.4]].forEach(([az, el, r]) => {
    const a = (az * Math.PI) / 180, e = (el * Math.PI) / 180;
    body.add(P(S(1), DARK, { scale: [r, r * 0.8, r], pos: [Math.cos(e) * Math.cos(a) * 28.6, 42 + Math.sin(e) * 31.6, Math.cos(e) * Math.sin(a) * 30.6], ink: false }));
  });
  for (const [x, z, r] of [[-12, 12, 3.4], [-14, -10, 3.8], [-4, -22, 3], [-2, 22, 3.2]]) body.add(P(S(1), DARK, { scale: [r, r * 0.7, r], pos: [x, 84 - Math.abs(z) * 0.28 + x * 0.12, z], ink: false }));
  // wide grin with curled corners, a tongue tip peeking out, blush, nostrils
  const mouthPts = [];
  for (let i = 0; i <= 24; i++) {
    const a = -1.15 + (2.3 * i) / 24, k = (a / 1.15) ** 2;
    mouthPts.push(new THREE.Vector3(7 + 30.6 * Math.cos(a) - k * 1.5, 62.6 + k * 5.2 + k * k * 2, 34.6 * Math.sin(a)));
  }
  body.add(P(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(mouthPts), 48, 1.6, 8), MOUTH, { ink: false }));
  body.add(P(S(2), PINK, { scale: [3.4, 2.4, 4.6], pos: [36.4, 60.6, 2], ink: 1 }));
  for (const s of [-1, 1]) {
    body.add(P(S(2), PINK, { scale: [1.4, 3, 4.6], pos: [32, 67.5, s * 20.5], rot: [0, s * -0.62, 0], ink: false }));
    body.add(P(S(1), MOUTH, { scale: [0.9, 1.1, 1.6], pos: [35.2, 75.6, s * 5], ink: false }));
  }
  // bulging eye bulbs with a heavy lid ridge
  for (const s of [-1, 1]) {
    body.add(P(S(3), GREEN, { shiny: true, scale: [12, 12, 12], pos: [16, 88, s * 15] }));
    body.add(P(S(1), DARK, { scale: [3, 1.6, 4], pos: [5.4, 97.5, s * 15], ink: false })); // eye bump spot
  }
  const eyes = frogEyes(body, 12.25, 1.75, 192, 96, [16, 88, 15], [16, 88, -15]);
  // Wanda's hand-me-down witch hat, cocked back on its head
  const hat = group(body, -5, 88, -1);
  hat.rotation.set(-0.16, 0, 0.26);
  hat.scale.setScalar(1.35);
  hat.add(P(cyl(14.2, 14.6, 1.6, 8), HAT, { ink: 1.6 }));
  hat.add(P(cyl(7, 9, 10, 8), HAT, { pos: [0, 5.8, 0] }));
  hat.add(P(cyl(9.15, 9.35, 2.6, 8), PINK, { pos: [0, 2.2, 0], ink: 1 }));
  hat.add(P(box(1.4, 3.6, 3.6, 0.6), GOLD, { pos: [9.2, 2.2, 0], shiny: true, ink: 1 }));
  const h2 = group(hat, 0, 10.6, 0); h2.rotation.z = -0.45;
  h2.add(P(cyl(4.6, 7.1, 9, 8), HAT, { pos: [0, 4.2, 0], ink: 1.4 }));
  const h3 = group(h2, 0, 8.6, 0); h3.rotation.z = -0.65;
  h3.add(P(cone(4.7, 10, 8), HAT, { pos: [0, 4.6, 0], ink: 1.2 }));
  h3.add(P(S(1), PINK, { scale: [2, 2, 2], pos: [0, 9.8, 0], ink: 1 }));
  // little arms with webbed three-finger hands
  const arm = (s) => {
    const pv = group(body, 13, 52, s * 28.5);
    pv.rotation.x = s * -0.22;
    pv.add(P(S(2), GREEN, { shiny: true, scale: [5, 5, 5], ink: 1.6 }));
    pv.add(P(new THREE.CapsuleGeometry(4, 9, 3, 10), GREEN, { shiny: true, pos: [0, -6, 0] }));
    pv.add(P(new THREE.CapsuleGeometry(3.5, 8, 3, 10), GREEN, { shiny: true, pos: [3, -14.5, 0], rot: [0, 0, 0.5] }));
    pv.add(P(S(2), GREEN, { shiny: true, scale: [4.6, 3, 4.6], pos: [6.4, -20, 0], ink: 1.2 }));
    for (const a of [-0.6, 0, 0.6]) {
      const d = [Math.cos(a), Math.sin(a)];
      pv.add(P(new THREE.CapsuleGeometry(1.3, 3.4, 2, 6), GREEN, { shiny: true, pos: [6.4 + 4.2 * 0.6, -22.4, d[1] * 3.6], rot: [a * -0.8, 0, 0.6], ink: 0.8 }));
      pv.add(P(S(1), PAD, { scale: [1.9, 1.9, 1.9], pos: [6.4 + 5.6, -25, d[1] * 5.2], ink: 0.8 }));
    }
    return pv;
  };
  const armB = arm(-1), armF = arm(1);
  // tongue flick: a long pink tongue that shoots out on attack
  const tongue = group(body, 36, 62, 2);
  const tg = new THREE.CapsuleGeometry(2.3, 22, 3, 8); tg.rotateZ(-Math.PI / 2); tg.translate(13, 0, 0);
  tongue.add(P(tg, PINK, { ink: 1 }), P(S(2), PINK, { scale: [4.6, 3.4, 4.6], pos: [26, 0, 0], ink: 1 }));
  tongue.visible = false;
  return rig({ root, head: body, headY: 0, armF, armB, eyes, eyeStyle: { iris: '#FFC914', lid: '#34A84A', brow: '#1A6A2C', size: 30, gap: 48 },
    anchors: { head: A(24, 80), top: A(0, 116), center: A(6, 44), muzzle: A(40, 62) }, headR: 40,
    extra: (p) => {
      body.position.y = Math.abs(Math.sin((p.t || 0) / 340)) * 5 + (p.headBob || 0);
      const lick = p.action === 'attack';
      tongue.visible = lick;
      tongue.scale.x = lick ? 0.7 + 0.5 * Math.abs(Math.sin((p.t || 0) / 90)) : 1;
    } });
}

// Czernobog's night crew dance on his mountaintop like ink spilled in the
// moonlight: lanky silhouettes, crooked knees, long claw fingers, arms flung
// about. Spooky-cute, never scary: glowing eyes, grins, a bow tie.

// A crooked two-part limb: upper bone from the pivot, then a bent lower bone
// on a joint group (elbow or knee) so the dance can flex it.
function limb(P, parent, x, y, z, color, { upper = 24, lower = 22, r = 2.2, bend = 0.8, ink = 1 } = {}) {
  const pv = group(parent, x, y, z);
  const g1 = cyl(r * 0.85, r, upper, 5); g1.translate(0, -upper / 2, 0);
  pv.add(P(g1, color, { ink }));
  const joint = group(pv, 0, -upper, 0);
  joint.rotation.z = bend;
  const g2 = cyl(r * 0.7, r * 0.85, lower, 5); g2.translate(0, -lower / 2, 0);
  joint.add(P(g2, color, { ink }));
  const end = group(joint, 0, -lower, 0);
  return { pv, joint, end, bend };
}
// Three spread claw fingers at the end of an arm.
function claws(P, end, color, { len = 12, r = 1.4, round = false } = {}) {
  for (const [a, tilt] of [[-0.55, 0.35], [0, 0], [0.55, -0.35]]) {
    const g = round ? cyl(r * 0.8, r, len, 4) : cone(r, len, 3);
    g.translate(0, len / 2, 0);
    end.add(P(g, color, { rot: [tilt, 0, Math.PI + a], ink: 0.8 }));
    if (round) end.add(P(ico(0), color, { scale: [r * 1.2, r * 1.2, r * 1.2], pos: [Math.sin(a) * len, -Math.cos(a) * len, -tilt * len * 0.6], ink: 0.8 }));
  }
}
// The dance: arms flung up and down out of step, knees kicking, a sway.
// Calmer while the toy is attacking or hit, so its moves still read.
function nightDance(p, { body, armF, armB, legs, speed = 170, fling = 0.95, lift = 0.6 }) {
  const t = (p.t || 0) / speed;
  const k = !p.action || p.action === 'idle' || p.action === 'win' ? 1 : 0.3;
  armF.pv.rotation.z += (lift + Math.sin(t) * fling) * k;
  armB.pv.rotation.z += (lift + Math.sin(t + Math.PI) * fling) * k;
  armF.joint.rotation.z = armF.bend + Math.sin(t * 2) * 0.5 * k;
  armB.joint.rotation.z = armB.bend - Math.sin(t * 2) * 0.5 * k;
  legs.forEach((L, i) => {
    const s = Math.sin(t + i * Math.PI);
    L.pv.rotation.z = 0.45 + Math.max(0, s) * 0.7 * k; // kick forward
    L.joint.rotation.z = L.bend - Math.max(0, s) * 0.6 * k;
  });
  body.position.y = Math.abs(Math.sin(t)) * 7 * k;
  body.rotation.y = Math.sin(t / 2) * 0.35 * k;
  body.rotation.x = Math.sin(t) * 0.12 * k;
}

// Shadow Imp helpers.
// Glowing eyes painted on a cap of the (squashed) head sphere: r 1, scaled to the head.
function impEyes(parent, arcW, arcH, thetaC, cw, ch, pos, scale) {
  const fc = faceCanvas(cw, ch);
  const geo = new THREE.SphereGeometry(1, 20, 10, Math.PI - arcW / 2, arcW, thetaC - arcH / 2, arcH);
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
// A tube along a smooth curve that tapers from r0 to r1: horns, tail, curly toes, claws.
function impTube(pts, r0, r1, seg = 16, rs = 10) {
  const curve = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)));
  const g = new THREE.TubeGeometry(curve, seg, 1, rs, false);
  const pos = g.getAttribute('position'), v = new THREE.Vector3(), c = new THREE.Vector3();
  for (let i = 0; i <= seg; i++) {
    const t = i / seg, r = r0 + (r1 - r0) * t;
    curve.getPointAt(t, c);
    for (let j = 0; j <= rs; j++) {
      const k = i * (rs + 1) + j;
      v.fromBufferAttribute(pos, k).sub(c).multiplyScalar(r).add(c);
      pos.setXYZ(k, v.x, v.y, v.z);
    }
  }
  return g;
}
// A fanged D-shaped grin: a crescent extruded toward +x, bent round the face.
function impMouth(w, depth, bendK) {
  const s = new THREE.Shape();
  s.moveTo(-w, 2); s.quadraticCurveTo(0, -1, w, 2); s.quadraticCurveTo(0, -14, -w, 2);
  const g = new THREE.ExtrudeGeometry(s, { depth, bevelEnabled: true, bevelThickness: 0.4, bevelSize: 0.4, bevelSegments: 1, curveSegments: 10 });
  g.rotateY(Math.PI / 2);
  const p = g.getAttribute('position');
  for (let i = 0; i < p.count; i++) p.setX(i, p.getX(i) - p.getZ(i) * p.getZ(i) * bendK);
  g.computeVertexNormals();
  return g;
}
// The night crew's crooked limb (same joints as limb(), so nightDance drives it),
// sculpted: a muscled upper part, a knobbly joint and a shaped lower part.
function impLimb(P, parent, x, y, z, color, { upper = 24, lower = 22, r = 3, bend = 0.8 } = {}) {
  const pv = group(parent, x, y, z);
  pv.add(P(new THREE.IcosahedronGeometry(1, 2), color, { scale: [r * 1.2, r * 1.2, r * 1.2], ink: 1.2 }));
  const g1 = cyl(r * 0.78, r, upper, 8); g1.translate(0, -upper / 2, 0);
  pv.add(P(g1, color, { ink: 1.2 }));
  pv.add(P(new THREE.IcosahedronGeometry(1, 2), color, { scale: [r * 1.18, upper * 0.3, r * 1.12], pos: [r * 0.12, -upper * 0.34, 0], ink: 1.2 }));
  const joint = group(pv, 0, -upper, 0);
  joint.rotation.z = bend;
  joint.add(P(new THREE.IcosahedronGeometry(1, 2), color, { scale: [r * 0.98, r * 0.98, r * 0.98], ink: 1.2 }));
  const g2 = cyl(r * 0.6, r * 0.84, lower, 8); g2.translate(0, -lower / 2, 0);
  joint.add(P(g2, color, { ink: 1.2 }));
  joint.add(P(new THREE.IcosahedronGeometry(1, 2), color, { scale: [r * 0.92, lower * 0.26, r * 0.88], pos: [-r * 0.1, -lower * 0.3, 0], ink: 1.2 }));
  for (let k = 0; k < 4; k++) { // ragged shadow cuff
    const a = (k / 4) * Math.PI * 2 + 0.4;
    joint.add(P(cone(r * 0.55, r * 1.9, 4), color, { pos: [Math.cos(a) * r * 0.62, -lower + r * 1.4, Math.sin(a) * r * 0.62], rot: [Math.PI + Math.sin(a) * 0.5, 0, -Math.cos(a) * 0.5], ink: 0.8 }));
  }
  const end = group(joint, 0, -lower, 0);
  return { pv, joint, end, bend };
}

// Shadow Imp: a scrap of shadow off Czernobog's mountain. A pot-bellied little imp
// with its master's look in miniature: swept-back horns, bat wings, a glowing pink
// heart-gem with cracks of light, a tattered shadow hem. Big glowing eyes, a fanged
// grin, curly pointed toes and a spade tail, and it never stops dancing.
function imp(flash) {
  const P = maker(flash);
  const S = (d) => new THREE.IcosahedronGeometry(1, d); // detail by size: keeps the tri count down
  const root = new THREE.Group();
  const SKIN = 0x46347e, DEEP = 0x3a2c6a, BELLY = 0x6a52a8, HORN = 0x8a6ad0, GLOW = 0xff5a8a, MOUTH = 0x160c26, FANG = 0xf4eefc;
  const body = group(root, 0, 0, 0);
  const legs = [-8.5, 8.5].map((z) => {
    const L = impLimb(P, body, 0, 44, z, DEEP, { upper: 22, lower: 22, r: 4.6, bend: -1.0 });
    L.pv.rotation.z = 0.45;
    const fg = group(L.end, 0, 0, 0);
    fg.rotation.z = 0.55; // foot level with the ground
    fg.add(P(S(2), DEEP, { scale: [5, 3.6, 4.4], pos: [1, -0.6, 0], ink: 1.2 }));
    fg.add(P(impTube([[0, -1, 0], [7, -1.8, 0], [13, 0, 0], [16, 4, 0], [14.2, 7, 0]], 4.2, 0.5, 14, 8), DEEP, { ink: 1 }));
    fg.add(P(S(1), DEEP, { scale: [1.3, 1.3, 1.3], pos: [14, 7.2, 0], ink: 0.8 }));
    return L;
  });
  // pot-bellied, hunched torso; pale belly; glowing heart-gem with cracks of light
  body.add(P(S(4), SKIN, { scale: [16, 25, 14], pos: [3, 67, 0], rot: [0, 0, -0.2] }));
  body.add(P(S(3), BELLY, { scale: [11, 15, 10.5], pos: [9.5, 60, 0], rot: [0, 0, -0.2], ink: 1.6 }));
  body.add(P(new THREE.OctahedronGeometry(1, 0), GLOW, { scale: [3.4, 6, 4.6], pos: [18.8, 76, 0], rot: [0, 0, -0.25], ink: 1 }));
  for (const [a, l, y0] of [[0.8, 9, 79], [-0.75, 8, 79], [2.5, 7, 71]]) {
    body.add(P(box(0.9, l, 1.4, 0.3), GLOW, { pos: [18.1 - Math.abs(Math.sin(a)) * 1.6, y0 + Math.cos(a) * l * 0.6, Math.sin(a) * l * 0.6], rot: [-a, 0, -0.25], ink: false }));
  }
  // tattered shadow hem round the hips
  for (let k = 0; k < 9; k++) {
    const a = (k / 9) * Math.PI * 2 + 0.2, len = 12 + (k % 3) * 3;
    body.add(P(cone(4.6, len, 4), DEEP, { pos: [3 + Math.cos(a) * 13.5, 48 - len * 0.3, Math.sin(a) * 12], rot: [Math.sin(a) * 0.35 + Math.PI, 0, Math.cos(a) * 0.35], ink: 1.2 }));
  }
  // little bat wings on its back
  const ws = new THREE.Shape();
  ws.moveTo(0, -3); ws.lineTo(5, 9); ws.lineTo(17, 20); ws.lineTo(21, 11);
  ws.quadraticCurveTo(17, 10, 16, 5); ws.quadraticCurveTo(13, 4.5, 11, 0);
  ws.quadraticCurveTo(7, 0.5, 5, -4); ws.closePath();
  for (const s of [-1, 1]) {
    const wg = new THREE.ExtrudeGeometry(ws, { depth: 1.2, bevelEnabled: true, bevelThickness: 0.5, bevelSize: 0.5, bevelSegments: 1, curveSegments: 6 });
    wg.translate(0, 0, -0.6);
    wg.scale(1.2, 1.2, 1); wg.rotateY(s > 0 ? -Math.PI / 2 - 0.4 : Math.PI / 2 + 0.4);
    body.add(P(wg, HORN, { pos: [-7, 82, s * 6], ink: 1.4 }));
    body.add(P(impTube([[0, -3, 0], [5, 9, 0], [17, 20, 0]], 1.4, 0.5, 8, 6).scale(1.2, 1.2, 1).rotateY(s > 0 ? -Math.PI / 2 - 0.4 : Math.PI / 2 + 0.4), DEEP, { pos: [-7, 82, s * 6], ink: false }));
  }
  // spade tail
  const tail = group(body, -11, 50, 0);
  tail.add(P(impTube([[0, 0, 0], [-8, -4, 0], [-18, -2, 0], [-24, 6, 0], [-25, 14, 0]], 3, 1.2, 14, 8), DEEP, { ink: 1 }));
  tail.add(P(cone(4.8, 9, 4), DEEP, { pos: [-25.2, 18, 0], scale: [1, 1, 0.45], ink: 1 }));
  tail.add(P(cone(4.8, 3, 4), DEEP, { pos: [-25, 12.5, 0], rot: [Math.PI, 0, 0], scale: [1, 1, 0.45], ink: 1 }));
  // head: big and round, pointed ears, swept-back horns, fanged grin
  const head = group(body, 11, 99, 0);
  head.add(P(S(4), SKIN, { scale: [20, 19, 19] }));
  head.add(P(S(3), SKIN, { scale: [8, 6, 11], pos: [13.6, -7.5, 0], ink: false })); // little muzzle
  for (const s of [-1, 1]) {
    const ear = group(head, -1, 3, s * 16.5);
    ear.rotation.set(s * 1.1, 0, 0.3);
    ear.add(P(cone(6.6, 19, 8), SKIN, { pos: [0, 8, 0], scale: [0.45, 1, 1], ink: 1.4 }));
    ear.add(P(cone(4.4, 13, 8), GLOW, { pos: [1.6, 6.6, 0], scale: [0.25, 1, 1], ink: false }));
    head.add(P(impTube([[1, 12, s * 7.5], [-1, 19.5, s * 10.5], [-7, 25, s * 12], [-14, 26.5, s * 11.5], [-18.5, 24, s * 10]], 4.8, 0.12, 16, 10), HORN, { shiny: true, ink: 1.2 }));
    head.add(P(new THREE.TorusGeometry(3.9, 0.7, 4, 14), DEEP, { pos: [0.6, 15.6, s * 9], rot: [Math.PI / 2 - 0.3, s * 0.35, 0], ink: false }));
  }
  head.add(P(impMouth(10, 2.4, 0.065), MOUTH, { pos: [19.8, -8, 0], ink: 1.2 }));
  head.add(P(S(2), GLOW, { scale: [1.2, 2.2, 4.4], pos: [22.4, -12.4, 1.2], ink: false })); // tongue
  for (const z of [-4.2, 4.2]) head.add(P(cone(1.6, 4.2, 6), FANG, { pos: [22, -9.2, z], rot: [Math.PI, 0, 0.2], ink: 0.8 }));
  const eyes = impEyes(head, 1.55, 0.86, Math.PI / 2 - 0.14, 160, 88, [0, 0, 0], [20.4, 19.4, 19.4]);
  // arms with three curved claw fingers
  const arm = (z) => {
    const A1 = impLimb(P, body, 6, 83, z, DEEP, { upper: 24, lower: 22, r: 3.7, bend: 0.9 });
    A1.pv.rotation.x = z > 0 ? -0.75 : 0.75; // arms splayed wide
    A1.end.add(P(S(2), DEEP, { scale: [3.6, 4.4, 3.2], pos: [0, -1.5, 0], ink: 1 }));
    for (const [a, tz] of [[-0.45, -2], [0, 0], [0.45, 2]]) {
      A1.end.add(P(impTube([[0, -3, tz * 0.6], [Math.sin(a) * 4, -9, tz * 1.4], [Math.sin(a) * 7 + 3, -14, tz * 1.8]], 1.9, 0.12, 8, 6), DEEP, { ink: 0.8 }));
    }
    return A1;
  };
  const armB = arm(-15), armF = arm(15);
  return rig({ root, head, headY: 99, armF: armF.pv, armB: armB.pv, eyes, eyeStyle: { sclera: '#24123E', iris: '#FF5A8A', lid: '#46347E', size: 30, gap: 40 },
    anchors: { head: A(24, 100), top: A(4, 134), center: A(4, 64), muzzle: A(34, 90) }, headR: 34, armK: 1,
    extra: (p) => {
      nightDance(p, { body, armF, armB, legs, speed: 160, fling: 1.0, lift: 0.9 });
      tail.rotation.z = Math.sin((p.t || 0) / 140) * 0.35;
    } });
}

// Jitterbones helpers. A cartoon bone: a lathe-turned shaft, slim in the middle and
// flared at both ends, standing on y from 0 to len.
function bonesShaft(r, len) {
  const pts = [];
  const prof = [[0, 0], [0.7, 0.02], [1.2, 0.08], [1.28, 0.14], [0.95, 0.24], [0.74, 0.5], [0.95, 0.76], [1.28, 0.86], [1.2, 0.92], [0.7, 0.98], [0, 1]];
  for (const [k, t] of prof) pts.push(new THREE.Vector2(k * r, t * len));
  return new THREE.LatheGeometry(pts, 12);
}
// Copy of the shared limb() with sculpted bones: the same { pv, joint, end, bend }
// shape, so the shared nightDance() drives it, plus knobbly joints.
function bonesLimb(P, parent, x, y, z, color, { upper = 24, lower = 22, r = 2.2, bend = 0.8, ink = 1 } = {}) {
  const pv = group(parent, x, y, z);
  const g1 = bonesShaft(r, upper); g1.rotateX(Math.PI); // hangs down from the pivot
  pv.add(P(g1, color, { ink }));
  const joint = group(pv, 0, -upper, 0);
  joint.rotation.z = bend;
  for (const dz of [-1, 1]) joint.add(P(new THREE.IcosahedronGeometry(1, 2), color, { scale: [r * 1.15, r * 1.15, r * 1.15], pos: [0, 0, dz * r * 0.6], ink })); // knobbly joint
  const g2 = bonesShaft(r * 0.9, lower); g2.rotateX(Math.PI);
  joint.add(P(g2, color, { ink }));
  const end = group(joint, 0, -lower, 0);
  return { pv, joint, end, bend };
}
// Copy of the shared claws(..., round) with lighter knuckle tips: three bony fingers.
function bonesFingers(P, end, color, { len = 12, r = 1.4 } = {}) {
  for (const [a, tilt] of [[-0.55, 0.35], [0, 0], [0.55, -0.35]]) {
    const g = cyl(r * 0.8, r, len, 4);
    g.translate(0, len / 2, 0);
    end.add(P(g, color, { rot: [tilt, 0, Math.PI + a], ink: 0.8 }));
    end.add(P(new THREE.IcosahedronGeometry(1, 1), color, { scale: [r * 1.2, r * 1.2, r * 1.2], pos: [Math.sin(a) * len, -Math.cos(a) * len, -tilt * len * 0.6], ink: 0.8 }));
  }
}
// Eyes painted on a cap of the skull's own ellipsoid, lifted above its equator.
function bonesEyes(parent, rad, arcW, arcH, cw, ch, pos, up = 0) {
  const fc = faceCanvas(cw, ch);
  const geo = new THREE.SphereGeometry(1, 26, 14, Math.PI - arcW / 2, arcW, Math.PI / 2 - arcH / 2 - up, arcH);
  const m = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({
    map: fc.tex, transparent: true, alphaTest: 0.4, depthWrite: false,
    polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
  }));
  m.position.set(...pos);
  m.scale.set(...rad);
  m.renderOrder = 2;
  parent.add(m);
  return fc;
}

// Jitterbones: a wobbly little skeleton who can't stop dancing, arms flung over
// its head. A big round skull with a chattering jaw, a proper little ribcage,
// knobbly cartoon bones, a purple bow tie and a tiny tilted top hat: the
// mountain's dapper dancer.
function bones(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const BONE = 0xe8e4f0, SHADE = 0xb8b0cc, BOW = 0xb98cff, HOLE = 0x2a1f44, TOOTH = 0xfffcf4, HAT = 0x2a2048, GOLD = 0xffc94a;
  const lo = (d) => new THREE.IcosahedronGeometry(1, d); // light spheres for the small parts
  const body = group(root, 0, 0, 0);
  const legs = [-9, 9].map((z) => {
    const L = bonesLimb(P, body, 0, 44, z, BONE, { upper: 22, lower: 22, r: 3.2, bend: -0.8 });
    L.pv.rotation.z = 0.45;
    L.end.add(P(lo(2), BONE, { scale: [4, 3.4, 4], ink: 1 })); // ankle
    L.end.add(P(capsule(4, 8, 3, 10), BONE, { pos: [5, -2, 0], rot: [0, 0, Math.PI / 2], scale: [0.65, 1, 1.15], ink: 1.2 })); // foot
    for (const dz of [-3, 0, 3]) L.end.add(P(lo(1), BONE, { scale: [2.2, 2, 2], pos: [12.4, -2.4, dz], ink: 0.8 })); // toes
    return L;
  });
  // pelvis: two flared wings and a sacrum
  for (const z of [-1, 1]) body.add(P(lo(3), BONE, { scale: [7.5, 7, 3], pos: [0, 50, z * 8.5], rot: [z * 0.75, 0, 0], ink: 1.1 }));
  body.add(P(lo(2), SHADE, { scale: [4.2, 6.5, 4.6], pos: [-1.5, 47, 0], ink: 1 }));
  const arch = new THREE.TorusGeometry(5.5, 1.6, 6, 12, Math.PI); arch.rotateY(Math.PI / 2); arch.rotateX(Math.PI);
  body.add(P(arch, BONE, { pos: [4, 47, 0], ink: 1 })); // pubic arch
  // spine: a stack of little vertebrae up to the neck
  for (let i = 0; i < 10; i++) body.add(P(lo(1), i % 2 ? SHADE : BONE, { scale: [3.4, 2.4, 3.4], pos: [-1.5, 53 + i * 4.6, 0], ink: 0.8 }));
  // ribcage: three pairs of curved ribs from the spine to the breastbone
  for (const [y, k] of [[84, 1], [77, 0.94], [70, 0.82]]) {
    const g = new THREE.TorusGeometry(1, 0.17, 7, 24, Math.PI * 2 - 0.7); g.rotateZ(0.35); g.rotateX(-Math.PI / 2);
    body.add(P(g, BONE, { scale: [12 * k, 12 * k, 15 * k], pos: [3.5, y, 0], rot: [0, 0, -0.18], ink: 1 }));
  }
  body.add(P(capsule(2.2, 8, 4, 12), BONE, { pos: [15, 77.5, 0], rot: [0, 0, -0.18], scale: [1, 1, 1.4], ink: 1 })); // breastbone
  // collarbones and shoulder knobs
  for (const z of [-1, 1]) {
    const c = bonesShaft(2.2, 16); c.rotateX(z * Math.PI / 2);
    body.add(P(c, BONE, { pos: [4, 89, z * 3], ink: 1 }));
    body.add(P(lo(2), BONE, { scale: [4.2, 4.2, 4.2], pos: [3, 87, z * 19], ink: 1 }));
  }
  // purple bow tie: two flared wings and a knot
  for (const z of [-1, 1]) body.add(P(cone(5.4, 9.5, 5), BOW, { pos: [15.5, 87.5, z * 4.8], rot: [z * -Math.PI / 2, 0, 0], scale: [0.55, 1, 1], shiny: true, ink: 1 }));
  body.add(P(lo(2), BOW, { scale: [2.6, 2.8, 2.8], pos: [16.5, 87.5, 0], shiny: true, ink: 1 }));
  // the skull: big round cranium, cheekbones, upper teeth, a chattering jaw
  const head = group(body, 3, 111, 0);
  const SK = [20, 18.5, 19];
  head.add(P(ico(1), BONE, { scale: SK, pos: [0, 3, 0] }));
  head.add(P(lo(3), BONE, { scale: [14, 9.5, 15], pos: [7, -8, 0], ink: 1.2 })); // muzzle
  for (const z of [-1, 1]) head.add(P(lo(2), BONE, { scale: [6, 5, 5], pos: [11, -5, z * 10], ink: 1 })); // cheekbones
  for (const z of [-1, 1]) head.add(P(lo(1), HOLE, { scale: [1.5, 2.8, 1.5], pos: [19.6, -4.5, z * 1.15], rot: [z * 0.55, 0, 0], ink: false })); // nose holes
  for (let i = 0; i < 6; i++) {
    const a = (i - 2.5) * 0.24;
    head.add(P(box(2.6, 3.6, 3, 0), TOOTH, { pos: [7 + Math.cos(a) * 12.4, -13, Math.sin(a) * 12.4], rot: [0, -a, 0], ink: 0.6 }));
  }
  // a little crack on the crown, for character
  head.add(P(box(0.8, 7, 1.2, 0), HOLE, { pos: [6, 18, -9.6], rot: [0.5, 0, -0.4], ink: false }));
  head.add(P(box(0.8, 5, 1.2, 0), HOLE, { pos: [7.6, 13.6, -11.6], rot: [0.5, 0, 0.5], ink: false }));
  const jaw = group(head, 2, -13, 0);
  const jg = box(14, 5, 18, 2.4);
  jaw.add(P(jg, BONE, { pos: [6, -2.4, 0], ink: 1.2 }));
  for (let i = 0; i < 5; i++) {
    const a = (i - 2) * 0.26;
    jaw.add(P(box(2.4, 3, 2.8, 0), TOOTH, { pos: [4 + Math.cos(a) * 8.2, 0.6, Math.sin(a) * 8.2], rot: [0, -a, 0], ink: 0.6 }));
  }
  // tiny top hat, tipped jauntily
  const hat = new THREE.Group();
  hat.position.set(-3, 19, -6);
  hat.rotation.set(-0.35, 0, 0.25);
  head.add(hat);
  hat.add(P(cyl(12, 12, 1.8, 7), HAT, { ink: 1.2 }));
  hat.add(P(cyl(7, 7.6, 13, 7), HAT, { pos: [0, 7, 0], ink: 1.2 }));
  hat.add(P(cyl(7.75, 7.75, 3, 7), BOW, { pos: [0, 2.6, 0], shiny: true, ink: false }));
  hat.add(P(box(1.2, 3.6, 3.6, 0.5), GOLD, { pos: [7.6, 2.6, 0], shiny: true, ink: 0.6 }));
  const arm = (z) => {
    const A1 = bonesLimb(P, body, 3, 87, z, BONE, { upper: 24, lower: 22, r: 2.6, bend: 0.7 });
    A1.pv.rotation.x = z > 0 ? -0.35 : 0.35;
    A1.pv.rotation.y = z > 0 ? -0.75 : 0.75; // arms fling out to the sides, clear of the face
    A1.end.add(P(lo(2), BONE, { scale: [3.4, 3, 3.4], ink: 0.8 })); // palm
    bonesFingers(P, A1.end, BONE, { len: 10, r: 1.7 });
    return A1;
  };
  const armB = arm(-20), armF = arm(20);
  const eyes = bonesEyes(head, [SK[0] * 1.01, SK[1] * 1.01, SK[2] * 1.01], 1.6, 0.8, 128, 64, [0, 3, 0], 0.2);
  return rig({ root, head, headY: 111, armF: armF.pv, armB: armB.pv, eyes, eyeStyle: { iris: '#B98CFF', sclera: '#2A1F44', lid: '#E8E4F0', size: 25, gap: 31 },
    anchors: { head: A(24, 113), top: A(0, 146), center: A(4, 66), muzzle: A(28, 92) }, headR: 32, armK: 1,
    extra: (p) => {
      const t = p.t || 0;
      nightDance(p, { body, armF, armB, legs, speed: 150, fling: 1.2, lift: 1.4 }); // arms flung over its head
      head.rotation.y = Math.sin(t / 110) * 0.25; // the rattle
      head.rotation.x = Math.sin(t / 150) * 0.15;
      const talk = p.mouth === 'open' || p.mouth === 'o' ? 0.35 : 0;
      jaw.rotation.z = -(talk || Math.max(0, Math.sin(t / 75)) * 0.18); // chattering teeth
    } });
}

// Sneaky Squirrel helpers. A swept tube along a curve whose radius follows rad(t)
// and whose cross-section is lobed (twisting grooves read as carved fur locks).
function squirrelSweep(rad, { curve, t0 = 0, t1 = 1, off = null, segs = 44, radial = 20, lobes = 0, depth = 0, twist = 0 }) {
  const n = Math.round(segs / (t1 - t0)), fr = curve.computeFrenetFrames(n, false);
  const i0 = Math.round(t0 * n), i1 = Math.round(t1 * n); segs = i1 - i0;
  const pos = [], idx = [];
  const c = new THREE.Vector3();
  for (let i = 0; i <= segs; i++) {
    const k = i0 + i, t = k / n, r = rad(t), N = fr.normals[k], B = fr.binormals[k];
    curve.getPointAt(t, c);
    if (off) c.sub(off);
    for (let j = 0; j < radial; j++) {
      const a = (j / radial) * Math.PI * 2;
      const rr = r * (1 + depth * Math.cos(lobes * a + twist * t * Math.PI * 2));
      const ca = Math.cos(a) * rr, sa = Math.sin(a) * rr;
      pos.push(c.x + ca * N.x + sa * B.x, c.y + ca * N.y + sa * B.y, c.z + ca * N.z + sa * B.z);
    }
  }
  for (let i = 0; i < segs; i++) {
    for (let j = 0; j < radial; j++) {
      const a = i * radial + j, b = i * radial + ((j + 1) % radial), d = a + radial, e = b + radial;
      idx.push(a, b, d, b, e, d);
    }
  }
  // close both ends with a fan to their centre point
  for (const [i, t, flip] of [[0, i0 / n, true], [segs, i1 / n, false]]) {
    curve.getPointAt(t, c);
    if (off) c.sub(off);
    const ci = pos.length / 3;
    pos.push(c.x, c.y, c.z);
    for (let j = 0; j < radial; j++) {
      const a = i * radial + j, b = i * radial + ((j + 1) % radial);
      flip ? idx.push(ci, b, a) : idx.push(ci, a, b);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  return g;
}
// Eyes painted on a cap of the head's own ellipsoid (radii rad), so they sit on the
// surface head-on and in three-quarter view. up lifts the cap above the equator.
function squirrelEyes(parent, rad, arcW, arcH, cw, ch, pos, up = 0) {
  const fc = faceCanvas(cw, ch);
  const geo = new THREE.SphereGeometry(1, 26, 14, Math.PI - arcW / 2, arcW, Math.PI / 2 - arcH / 2 - up, arcH);
  const m = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({
    map: fc.tex, transparent: true, alphaTest: 0.4, depthWrite: false,
    polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
  }));
  m.position.set(...pos);
  m.scale.set(...rad);
  m.renderOrder = 2;
  parent.add(m);
  return fc;
}

// Sneaky Squirrel: the backyard squirrel Remy always chases. Sits up on big
// haunches with an acorn clutched to its chest, cheeks stuffed, ear tufts up,
// and a huge carved S-curl of a tail that never stops twitching.
function squirrel(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const FUR = 0xa8692e, FUR2 = 0x7e4a22, RUST = 0xd0843a, LIGHT = 0xf2ede4, PINK = 0xf0a0a0, NOSE = 0x3a1c14;
  const NUT = 0xc98a4a, CAP = 0x6b4423, TAIL = 0x8f5226, FROST = 0xe8a050;
  const lo = (d) => new THREE.IcosahedronGeometry(1, d); // light spheres for the small parts
  // haunches and long hind feet with toes
  for (const z of [-11, 11]) {
    root.add(P(ico(1), FUR, { scale: [17, 15, 11], pos: [-2, 17, z], rot: [z > 0 ? -0.15 : 0.15, 0, 0.35] }));
    root.add(P(capsule(4.6, 14, 3, 10), FUR2, { pos: [9, 4, z * 1.05], rot: [0, 0, Math.PI / 2], scale: [1, 1, 1.25] }));
    for (const dz of [-3.2, 0, 3.2]) root.add(P(lo(1), FUR2, { scale: [2.6, 2.3, 2.1], pos: [19.5, 2.6, z * 1.05 + dz], ink: 1 }));
  }
  // pear-shaped body, cream belly, fluffy chest ruff
  root.add(P(ico(1), FUR, { scale: [17, 25, 16], pos: [1, 44, 0], rot: [0, 0, -0.12] }));
  root.add(P(ico(1), LIGHT, { scale: [9.5, 18, 12], pos: [9.5, 41, 0], rot: [0, 0, -0.1], ink: 1.4 }));
  for (const [y, z, a] of [[63, 0, 0], [61, -6, 0.5], [61, 6, -0.5], [57, -3, 0.25], [57, 3, -0.25]]) {
    root.add(P(cone(4, 10, 5), LIGHT, { pos: [13.5, y - 3, z], rot: [a, 0, Math.PI - 0.35], ink: 1 }));
  }
  // carved fur tufts on the shoulders and hips
  for (const z of [-1, 1]) {
    root.add(P(cone(3.6, 10, 5), FUR, { pos: [-11, 57, z * 8], rot: [z * 0.45, 0, 2.2], ink: 1 }));
    root.add(P(cone(3.6, 10, 5), FUR, { pos: [-15, 24, z * 11], rot: [z * 0.4, 0, 2.0], ink: 1 }));
  }
  // the tail: a fat S-curve rising behind the back, its tip flicking back out.
  // Two parts (base and tip) so it can whip; carved fur locks all around it.
  const tail = group(root, -14, 26, 0);
  const curve = new THREE.CatmullRomCurve3([[0, 0, 0], [-12, 1, 0], [-25, 14, 0], [-31, 36, 0], [-28, 60, 0], [-23, 80, 0], [-25, 96, 0], [-33, 108, 0], [-46, 111, 0], [-55, 103, 0]].map((p) => new THREE.Vector3(...p)));
  const tailR = (t) => 4 + 16 * Math.pow(Math.sin(Math.PI * Math.min(1, t * 1.06)), 0.65);
  const TJ = 0.56, J = curve.getPointAt(TJ);
  const tailTip = group(tail, J.x, J.y, 0);
  const sweep = { curve, segs: 26, radial: 22, lobes: 6, depth: 0.2, twist: 1.6 };
  // the two parts overlap, each end tucked inside the other part so no seam shows
  tail.add(P(squirrelSweep((t) => tailR(t) * (t > TJ + 0.005 ? 0.84 : 1), { ...sweep, t0: 0, t1: TJ + 0.03 }), TAIL, { ink: 1.6 }));
  tailTip.add(P(squirrelSweep((t) => tailR(t) * (t < TJ - 0.005 ? 0.84 : 1), { ...sweep, t0: TJ - 0.03, t1: 1, off: J }), TAIL, { ink: 1.6 }));
  const Y = new THREE.Vector3(0, 1, 0), Z = new THREE.Vector3(0, 0, 1), q = new THREE.Quaternion(), eu = new THREE.Euler();
  for (let i = 0; i < 13; i++) {
    const t = 0.12 + i * 0.064, p = curve.getPointAt(t), tg = curve.getTangentAt(t), r = tailR(t);
    const host = t > TJ ? tailTip : tail, o = t > TJ ? J : new THREE.Vector3();
    const n = new THREE.Vector3(-tg.y, tg.x, 0).normalize(); // in-plane side of the tail
    // flame-shaped locks leaning toward the tip, all round the tail, frosted ones in the mix
    for (const [side, len, c] of [[n, 1.0, FROST], [n.clone().negate(), 0.85, TAIL], [Z, 0.9, i % 2 ? FROST : TAIL], [Z.clone().negate(), 0.9, i % 2 ? TAIL : FROST]]) {
      const dir = tg.clone().multiplyScalar(0.8).addScaledVector(side, 0.6).normalize();
      const L = r * len, pp = p.clone().addScaledVector(side, r * 0.72).addScaledVector(dir, L * 0.3).sub(o);
      eu.setFromQuaternion(q.setFromUnitVectors(Y, dir));
      host.add(P(new THREE.ConeGeometry(r * 0.36, L, 7), c, { pos: [pp.x, pp.y, pp.z], rot: [eu.x, eu.y, eu.z], ink: 1 }));
    }
  }
  // flicked tip: a fan of frosted locks
  const tip = curve.getPointAt(0.97).sub(J), ttg = curve.getTangentAt(0.97);
  const ta = Math.atan2(ttg.y, ttg.x) - Math.PI / 2;
  for (const [da, z, c] of [[0, 0, LIGHT], [0.55, -2.5, FROST], [-0.55, 2.5, FROST]]) {
    tailTip.add(P(cone(4.4, 13, 5), c, { pos: [tip.x + ttg.x * 3, tip.y + ttg.y * 3, z], rot: [z * 0.15, 0, ta + da], ink: 1 }));
  }
  // arms bent forward at the elbow, little paws
  const arm = (z) => {
    const pv = group(root, 10, 58, z);
    pv.add(P(capsule(3.8, 9, 3, 12), FUR, { pos: [0, -5, 0] }));
    pv.add(P(capsule(3.2, 9, 3, 12), FUR, { pos: [5, -10, 0], rot: [0, 0, 1.3] }));
    pv.add(P(lo(2), FUR2, { scale: [3.6, 3.2, 3.4], pos: [11.5, -8.5, 0], ink: 1 }));
    for (const dz of [-1.8, 0, 1.8]) pv.add(P(capsule(0.9, 2.4, 2, 6), FUR2, { pos: [14, -7.5, dz], rot: [0, 0, -0.6], ink: 0.6 }));
    return pv;
  };
  const armB = arm(-10), armF = arm(10);
  // the acorn it's guarding, clutched in the front paw
  armF.add(P(lo(2), NUT, { scale: [5, 6, 5], pos: [15, -3, -3], shiny: true, ink: 1.2 }));
  armF.add(P(lo(2), CAP, { scale: [5.8, 3.2, 5.8], pos: [15, 1.6, -3], ink: 1.2 }));
  armF.add(P(cyl(0.8, 1, 3, 5), CAP, { pos: [15.4, 4.8, -3], rot: [0, 0, -0.3], ink: 0.8 }));
  armF.add(P(cone(1.1, 2, 5), CAP, { pos: [15, -9.4, -3], rot: [Math.PI, 0, 0], ink: 0.6 }));
  // head: round cranium, stuffed cheeks, cream muzzle, buck teeth, tufted ears
  const head = group(root, 10, 80, 0);
  const HR = [16.5, 15.5, 16];
  head.add(P(ico(1), FUR, { scale: HR, pos: [0, 2, 0] }));
  for (const z of [-1, 1]) head.add(P(lo(3), FUR, { scale: [9, 8, 8], pos: [7, -5, z * 9.5], ink: 1.2 }));
  head.add(P(lo(3), LIGHT, { scale: [9, 7, 11], pos: [11, -6, 0], ink: 1.2 }));
  for (const z of [-1, 1]) head.add(P(lo(2), LIGHT, { scale: [6, 5.5, 6], pos: [11, -6.5, z * 6.5], ink: 1 }));
  head.add(P(lo(2), NOSE, { scale: [3.2, 2.6, 4], pos: [19.6, -2.6, 0], shiny: true, ink: 1 }));
  for (const z of [-1.4, 1.4]) head.add(P(box(1.6, 4.6, 2.5, 0.6), 0xffffff, { pos: [18.4, -11.6, z], ink: 0.7 }));
  head.add(P(new THREE.TorusGeometry(2.6, 0.55, 5, 10, Math.PI), NOSE, { pos: [19.2, -7.5, -2.5], rot: [0, Math.PI / 2, Math.PI], ink: false }));
  head.add(P(new THREE.TorusGeometry(2.6, 0.55, 5, 10, Math.PI), NOSE, { pos: [19.2, -7.5, 2.5], rot: [0, Math.PI / 2, Math.PI], ink: false }));
  for (const z of [-1, 1]) {
    head.add(P(cone(6.2, 17, 5), FUR, { pos: [-3, 18, z * 8], rot: [z * -0.3, 0, -0.12] }));
    head.add(P(cone(3.6, 11.5, 5), PINK, { pos: [-1.2, 17, z * 8.7], rot: [z * -0.3, 0, -0.12], ink: false }));
    head.add(P(cone(2.2, 9, 4), FUR2, { pos: [-3.8, 27, z * 10.4], rot: [z * -0.4, 0, 0.3], ink: 1 })); // ear tuft
    for (const k of [-1, 0, 1]) head.add(P(cyl(0.3, 0.45, 11, 4), NOSE, { pos: [16.5, -5 + k * 1.6, z * 11.5], rot: [z * (1.25 + k * 0.12), 0, -k * 0.12], ink: false })); // whiskers
  }
  // cowlick on the crown
  for (const [x, z, a] of [[2, 0, -0.9], [-2, -3, -0.6], [-2, 3, -0.6]]) head.add(P(cone(2.6, 9, 4), FUR, { pos: [x, 18, z], rot: [z * 0.1, 0, a], ink: 1 }));
  const eyes = squirrelEyes(head, [HR[0] * 1.01, HR[1] * 1.01, HR[2] * 1.01], 1.55, 0.78, 128, 64, [0, 2, 0], 0.24);
  return rig({ root, head, headY: 80, armF, armB, eyes, eyeStyle: { iris: '#6B3A1A', lid: '#A8692E', brow: '#4A2810', size: 24, gap: 31 },
    anchors: { head: A(24, 84), top: A(8, 108), center: A(4, 46), muzzle: A(28, 74) }, headR: 28,
    extra: (p) => {
      const t = p.t || 0;
      tail.rotation.z = Math.sin(t / 220) * 0.08; // tail sways, tip whips a beat later, with a twitch
      tail.rotation.x = Math.sin(t / 260) * 0.06;
      tailTip.rotation.z = Math.sin(t / 220 - 1.1) * 0.16 + Math.max(0, Math.sin(t / 95)) ** 4 * 0.12;
    } });
}

// Bubble Crab helpers. A tapered segment from point a to point b (a leg or claw
// bone), returned as a part with its own position and rotation.
function crabSeg(P, a, b, r0, r1, color, o = {}) {
  const A0 = new THREE.Vector3(...a), B0 = new THREE.Vector3(...b), d = B0.clone().sub(A0);
  const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.clone().normalize());
  const e = new THREE.Euler().setFromQuaternion(q), m = A0.clone().add(B0).multiplyScalar(0.5);
  const geo = r1 <= 0.01 ? cone(r0, d.length(), o.s ?? 5) : cyl(r1, r0, d.length(), o.s ?? 5);
  return P(geo, color, { pos: [m.x, m.y, m.z], rot: [e.x, e.y, e.z], ink: o.ink ?? 1, shiny: o.shiny ?? true }); // a glossy crab
}
// One painted eye on the front cap of an eyeball. Both eyes share one canvas
// (paintEyes draws the pair); half picks which half of it this ball shows.
function crabEye(parent, fc, r, half) {
  const geo = new THREE.SphereGeometry(r, 16, 12, Math.PI - 0.85, 1.7, Math.PI / 2 - 0.85, 1.7);
  const uv = geo.getAttribute('uv');
  for (let i = 0; i < uv.count; i++) uv.setX(i, uv.getX(i) * 0.5 + half * 0.5);
  const m = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({
    map: fc.tex, transparent: true, alphaTest: 0.4, depthWrite: false,
    polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
  }));
  m.renderOrder = 2;
  parent.add(m);
}

// Bubble Crab: a sideways-scuttling pier crab who sings along with Bassford.
// Wide carved shell with a toothed rim, big googly eyes up on stalks that wobble,
// one oversized show-off claw that snaps, and a little stream of bubbles.
function crab(flash) {
  const P = maker(flash);
  const root = new THREE.Group();
  const RED = 0xe8503a, DARK = 0xb83a2a, DEEP = 0x5a1a14, CREAM = 0xffe7a0, PEACH = 0xffb08a, WHITE = 0xffffff;
  const lo = (d) => new THREE.IcosahedronGeometry(1, d); // light spheres for the small parts
  // walking legs: three a side, splayed wide, knees up, dark pointed feet
  for (const s of [-1, 1]) {
    for (const [x, k, fx] of [[9, 0, 16], [-1, 1, 0], [-11, 2, -16]]) {
      const hip = [x, 25, s * 24], knee = [x + fx * 0.45, 39 - k * 1.5, s * (39 + k)], foot = [x + fx, 0.5, s * (47 + k * 2)];
      root.add(crabSeg(P, hip, knee, 5, 4.4, RED));
      root.add(P(lo(2), DARK, { scale: [4.3, 4.3, 4.3], pos: knee, ink: 1 }));
      const mid = knee.map((v, i) => v + (foot[i] - v) * 0.66);
      root.add(crabSeg(P, knee, mid, 4.4, 3.2, RED));
      root.add(P(new THREE.TorusGeometry(3.2, 0.9, 5, 10), CREAM, { pos: mid, rot: [Math.PI / 2 - s * 0.25, 0, 0], ink: false }));
      root.add(crabSeg(P, mid, foot, 3.2, 0, DEEP));
    }
  }
  const head = group(root, 0, 0, 0); // the whole body bobs
  // carapace: wide oval shell, raised crown, toothed side rims, cream belly plate
  head.add(P(ico(1), CREAM, { scale: [21, 9, 28], pos: [0, 23, 0], ink: 1.4 }));
  head.add(P(ico(2), RED, { scale: [25, 14, 35], pos: [0, 32, 0], shiny: true }));
  head.add(P(ico(1), RED, { scale: [18, 7, 24], pos: [-2, 41, 0], shiny: true, ink: 1.2 }));
  const rim = new THREE.TorusGeometry(1, 0.05, 6, 44, Math.PI * 2 - 1.2); rim.rotateZ(0.6); rim.rotateX(Math.PI / 2); // open at the face
  head.add(P(rim, CREAM, { scale: [24.6, 24, 34.4], pos: [0, 29.5, 0], ink: 0.8 })); // cream piping round the shell's edge
  for (const z of [-1, 1]) head.add(P(lo(2), DARK, { scale: [7, 3, 9], pos: [-6, 44, z * 10], rot: [z * 0.25, 0, 0], ink: 1 })); // shell grooves
  for (const [x, z] of [[2, 0], [-10, -15], [-10, 15], [6, -22], [6, 22]]) head.add(P(lo(1), DARK, { scale: [3.4, 1.4, 3.4], pos: [x, 44 - Math.abs(z) * 0.32, z], ink: false })); // spots
  for (const s of [-1, 1]) {
    for (let i = 0; i < 4; i++) {
      const a = 0.45 + i * 0.3, x = Math.cos(a) * 24.5, z = s * Math.sin(a) * 34;
      head.add(P(cone(4.4, 11, 4), DARK, { pos: [x, 34, z], rot: [s * (Math.PI / 2 - a * 0.6), 0, -Math.cos(a) * 1.2], ink: 1 }));
    }
  }
  // face on the shell front: rosy cheeks and a big singing smile
  for (const z of [-1, 1]) head.add(P(lo(2), PEACH, { scale: [2, 3.2, 4.4], pos: [22.4, 31, z * 12.5], ink: false }));
  const mouth = cyl(6.5, 6.5, 2, 7, 1, false, Math.PI, Math.PI); mouth.rotateZ(Math.PI / 2);
  head.add(P(mouth, DEEP, { pos: [24, 31, 0], rot: [0, 0, 0.2], shiny: true, ink: 1 }));
  head.add(P(lo(1), PEACH, { scale: [1.4, 2.2, 3.6], pos: [24.6, 27.4, 0], rot: [0, 0, 0.2], ink: false })); // tongue
  // eyes up on wobbly stalks
  const fc = faceCanvas(128, 64);
  const stalks = [1, -1].map((s) => {
    const st = group(head, 14, 42, s * 8);
    st.add(crabSeg(P, [0, -2, 0], [1, 11, s * 1.4], 3.4, 2.6, RED));
    st.add(P(lo(2), RED, { scale: [3.1, 2.4, 3.1], pos: [1, 11, s * 1.4], shiny: true, ink: 1 })); // stalk joint
    st.add(crabSeg(P, [1, 11, s * 1.4], [2, 22, s * 3], 2.6, 2.2, RED));
    const ball = group(st, 3, 30, s * 4);
    ball.add(P(ico(1), WHITE, { scale: [8.6, 9.2, 8.6], ink: 1.6 }));
    crabEye(ball, fc, 8.75, s > 0 ? 0 : 1);
    ball.scale.set(1, 1.07, 1);
    return st;
  });
  // claws held up at the sides, pincers up; the front one is the big show-off
  // claw. The top pincer of each snaps on its own hinge.
  const claw = (z, big) => {
    const s = Math.sign(z);
    const pv = group(head, 12, 30, z);
    pv.add(crabSeg(P, [0, 0, 0], [7, 4, s * 9], 4.6, 4.2, RED));
    pv.add(P(lo(2), DARK, { scale: [4.6, 4.6, 4.6], pos: [7, 4, s * 9], ink: 1 }));
    pv.add(crabSeg(P, [7, 4, s * 9], [10, 16, s * 11], 4.2, 4.8, RED));
    const hand = group(pv, 10, 17, s * 11);
    hand.scale.setScalar(big ? 1.3 : 1);
    hand.rotation.set(-s * 0.25, s * 0.7, -0.3);
    hand.add(P(ico(1), RED, { scale: [8.5, 11, 7], pos: [0, 7, 0], shiny: true }));
    for (let i = 0; i < 3; i++) hand.add(P(cone(1.4, 3.6, 4), DARK, { pos: [-7.4, 3 + i * 4, 0], rot: [0, 0, Math.PI / 2], ink: 0.8 })); // knuckle ridge
    // fixed finger (back) with cream teeth and a dark tip
    hand.add(crabSeg(P, [-3.4, 15, 0], [-4, 25, 0], 3.6, 2.4, RED));
    hand.add(crabSeg(P, [-4, 25, 0], [-1.4, 30, 0], 2.4, 0, DEEP));
    // the front pincer: the big claw's snaps on its own hinge and both have cream teeth
    const pinch = big ? group(hand, 3.4, 14, 0) : new THREE.Group();
    if (!big) { pinch.position.set(3.4, 14, 0); pinch.rotation.z = -0.12; hand.add(pinch); }
    pinch.add(crabSeg(P, [0, 0, 0], [1.4, 11, 0], 3.3, 2.2, RED));
    pinch.add(crabSeg(P, [1.4, 11, 0], [-1.2, 16, 0], 2.2, 0, DEEP));
    if (big) {
      for (let i = 0; i < 3; i++) hand.add(P(cone(1.1, 2.6, 4), CREAM, { pos: [-1.2, 18 + i * 3.2, 0], rot: [0, 0, -Math.PI / 2], ink: false }));
      for (let i = 0; i < 3; i++) pinch.add(P(cone(1, 2.4, 4), CREAM, { pos: [-1.6, 3.5 + i * 3, 0], rot: [0, 0, Math.PI / 2], ink: false }));
    }
    pv.userData.pinch = pinch;
    return pv;
  };
  const armB = claw(-30, false), armF = claw(30, true);
  // bubbles it blows while it sings
  const bubbles = group(head, 22, 84, 2);
  for (const [x, y, z, r] of [[0, 0, -16, 3], [4, 8, -22, 4.4], [1, 18, -17, 3.2]]) {
    bubbles.add(P(lo(2), 0xbfe8ff, { scale: [r, r, r], pos: [x, y, z], shiny: true, ink: 0.8 }));
    bubbles.add(P(lo(1), WHITE, { scale: [r * 0.3, r * 0.3, r * 0.3], pos: [x + r * 0.5, y + r * 0.45, z + r * 0.45], ink: false }));
  }
  return rig({ root, head, headY: 0, armF, armB, eyes: fc, eyeStyle: { iris: '#1E2A4A', sclera: '#FFFFFF', lid: '#E8503A', size: 25, gap: 32 },
    anchors: { head: A(26, 50), top: A(14, 90), center: A(4, 32), muzzle: A(30, 28) }, headR: 34,
    extra: (p) => {
      const t = p.t || 0;
      root.position.z = Math.sin(t / 180) * 4; // sideways scuttle
      stalks.forEach((st, i) => { st.rotation.z = Math.sin(t / 240 + i * 1.7) * 0.12; st.rotation.x = (i ? 1 : -1) * (0.1 + Math.sin(t / 310 + i) * 0.08); });
      const snap = p.action === 'attack' ? Math.abs(Math.sin(t / 60)) : Math.max(0, Math.sin(t / 260)) ** 6;
      armF.userData.pinch.rotation.z = -0.05 - snap * 0.55;
      bubbles.position.y = 84 + Math.sin(t / 380) * 4; // bubbles bob and wobble
      bubbles.position.x = 22 + Math.sin(t / 200) * 1.5;
      bubbles.rotation.y = Math.sin(t / 500) * 0.4;
    } });
}

const batched = (build) => (flash) => { const r = build(flash); batchRig(r); return r; };
export const MINION_BUILDERS = Object.fromEntries(Object.entries({
  'minion-rexlet': rexlet, 'minion-sprout': sprout, 'minion-minnow': minnow, 'minion-squire': squire,
  'minion-frog': frog, 'minion-imp': imp, 'minion-bones': bones, 'minion-squirrel': squirrel, 'minion-crab': crab,
}).map(([k, b]) => [k, batched(b)]));
