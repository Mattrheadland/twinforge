// Plaque Attack: William Bassford's signature move, in place of the old
// head-turn-to-sing (that one belongs to the real toy, see docs/decisions/005).
// He unhooks the wooden wall plaque he hung on for years and swings it round
// in front of him like a shield.
//
// A 3D prop next to the toy (a carved walnut shield plaque with a raised oak
// panel, brass screws, an engraved brass nameplate, a sawtooth hanger on the
// back, and the darker, unfaded outline where he used to hang). It is driven
// by the fighter's shield value, so the battle choreography doesn't change:
//   shield goes up    -> he unhooks it from behind him and swings it round
//                        (a gold swing streak), it lands with a wobble and a
//                        sheen runs across the wood
//   a blocked hit     -> the plaque takes it: it jolts back, wood chips fly,
//                        the brass flashes
//   shield goes down  -> it swings back behind him and he hangs it up
// Cheap on phones: about 15 small meshes while it's out, nothing at all when
// it isn't, textures painted once per battle.
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { toonMat, modelMat, inked } from './toon.js';

// Toy-space layout (rig units: the fish is ~150 tall, faces +x, camera side +z).
const PIVOT = new THREE.Vector3(10, 92, 0); // what the plaque swings round
const R = 128; // swing radius: far enough out to clear his nose
const SIZE = 0.88; // a big shield, but his head and tail still show round it
const A_BACK = -2.2; // behind him on the far side, back to the camera
const A_FRONT = 0.42; // in front of him toward the foe, turned a little to the camera
const UNHOOK = 130, SWING = 340, SETTLE = 380, LOWER = 300; // ms

// Classic trophy-shield outline: notched top corners, a crown on top, an ogee
// point at the bottom. 92 wide, 136 tall, centred on 0.
function shieldShape(k = 1) {
  const s = new THREE.Shape();
  const p = (x, y) => [x * k, y * k];
  s.moveTo(...p(-46, 46));
  s.quadraticCurveTo(...p(-37, 47), ...p(-37, 58));
  s.lineTo(...p(-14, 58));
  s.quadraticCurveTo(...p(0, 72), ...p(14, 58));
  s.lineTo(...p(37, 58));
  s.quadraticCurveTo(...p(37, 47), ...p(46, 46));
  s.lineTo(...p(46, -18));
  s.bezierCurveTo(...p(46, -42), ...p(22, -50), ...p(0, -68));
  s.bezierCurveTo(...p(-22, -50), ...p(-46, -42), ...p(-46, -18));
  s.closePath();
  return s;
}
const PW = 92, PH = 140, PY = 2; // texture frame around the shape (y centre at +2)

// ---------- painted wood ----------
// Small deterministic value noise, so every battle paints the same plaque.
function noise2(seed) {
  const hash = (x, y) => {
    let h = (x * 374761393 + y * 668265263 + seed * 2246822519) | 0;
    h = Math.imul(h ^ (h >>> 13), 1274126177);
    return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
  };
  const sm = (t) => t * t * (3 - 2 * t);
  return (x, y) => {
    const xi = Math.floor(x), yi = Math.floor(y), xf = sm(x - xi), yf = sm(y - yi);
    const a = hash(xi, yi), b = hash(xi + 1, yi), c = hash(xi, yi + 1), d = hash(xi + 1, yi + 1);
    return a + (b - a) * xf + (c - a) * yf + (a - b - c + d) * xf * yf;
  };
}

const hex = (c) => [(c >> 16) & 255, (c >> 8) & 255, c & 255];

// Long vertical grain with flowing rings, one knot and fine pores. Returns the
// colour canvas and a normal map built from the same height, so the grain is
// carved into the surface, not just painted on.
// ghost: darker, unfaded wood where the fish hung for years, plus his two old screw holes
function paintWood(w, h, { dark, light, seed, ghost = false, knot = [0.32, 0.7] }) {
  const n = noise2(seed), n2 = noise2(seed + 7);
  const D = hex(dark), L = hex(light);
  const col = new Uint8ClampedArray(w * h * 4), ht = new Float32Array(w * h);
  const [kx, ky] = [knot[0] * w, knot[1] * h];
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      // rings bend round the knot and wander with low noise
      const dx = x - kx, dy = (y - ky) * 0.55, r2 = dx * dx + dy * dy;
      const pull = 900 / (r2 + 900);
      const u = x + n(x * 0.02, y * 0.006) * 26 + Math.sin(y * 0.018 + seed) * 7 + pull * Math.sqrt(r2) * 0.8;
      const ring = 0.5 + 0.5 * Math.sin(u * 0.2 + n2(x * 0.05, y * 0.01) * 2.5);
      let v = 0.3 + Math.pow(ring, 1.6) * 0.5 + n(x * 0.15, y * 0.03) * 0.2; // 0 dark .. 1 light: polished, not bark
      const pore = n2(x * 0.9, y * 0.12);
      if (pore > 0.82) v -= 0.1;
      if (ring < 0.06) v -= 0.22 * (1 - ring / 0.06); // dark late-wood streaks, the grain you see from across a room
      if (r2 < 60) v -= 0.45 * (1 - r2 / 60); // the knot's dark heart
      let k = Math.max(0, Math.min(1, v));
      let shade = 1;
      if (ghost) {
        // fish silhouette (body ellipse + tail) in UV space, nose to the right
        const fx = (x / w - 0.52) / 0.3, fy = (y / h - 0.56) / 0.13;
        const body = fx * fx + fy * fy;
        const tx = (x / w - 0.22) / 0.1, ty = Math.abs(y / h - 0.56) / 0.12;
        const tail = tx > -1 && tx < 1 && ty < 0.35 + (1 + tx) * 0.35 ? 0.6 : 2;
        const inside = Math.min(body, tail);
        if (inside < 1.1) shade = 0.68 + 0.32 * Math.max(0, Math.min(1, (inside - 0.9) / 0.2));
        for (const [hx, hy] of [[0.4, 0.56], [0.64, 0.56]]) {
          const ddx = (x / w - hx) * w, ddy = (y / h - hy) * h;
          if (ddx * ddx + ddy * ddy < 9) { shade = 0.25; k = 0; }
        }
      }
      const i = (y * w + x) * 4;
      for (let c = 0; c < 3; c++) col[i + c] = (D[c] + (L[c] - D[c]) * k) * shade;
      col[i + 3] = 255;
      ht[y * w + x] = k * 0.5 + (pore > 0.82 ? -0.15 : 0);
    }
  }
  const mk = (data) => {
    const c = document.createElement('canvas');
    c.width = w; c.height = h;
    c.getContext('2d').putImageData(new ImageData(data, w, h), 0, 0);
    const t = new THREE.CanvasTexture(c);
    t.anisotropy = 2;
    return t;
  };
  // normal map from the height (central differences)
  const nm = new Uint8ClampedArray(w * h * 4);
  const H = (x, y) => ht[((y + h) % h) * w + ((x + w) % w)];
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const nx = (H(x - 1, y) - H(x + 1, y)) * 2.2, ny = (H(x, y + 1) - H(x, y - 1)) * 2.2;
      const l = Math.hypot(nx, ny, 1);
      const i = (y * w + x) * 4;
      nm[i] = (nx / l * 0.5 + 0.5) * 255;
      nm[i + 1] = (ny / l * 0.5 + 0.5) * 255;
      nm[i + 2] = (1 / l * 0.5 + 0.5) * 255;
      nm[i + 3] = 255;
    }
  }
  return { map: mk(col), normal: mk(nm) };
}

// The toon model shader reads raw UVs (no texture repeat/offset), so map the
// wood straight onto the plaque from the front: u across, v up.
function planarUV(geo) {
  const pos = geo.getAttribute('position'), uv = geo.getAttribute('uv');
  for (let i = 0; i < pos.count; i++) uv.setXY(i, pos.getX(i) / PW + 0.5, (pos.getY(i) - PY) / PH + 0.5);
  uv.needsUpdate = true;
  return geo;
}

// Engraved nameplate text: dark cut letters with a light lower edge.
function paintPlate() {
  const c = document.createElement('canvas');
  c.width = 256; c.height = 64;
  const g = c.getContext('2d');
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  g.font = '900 40px Georgia, "Times New Roman", serif';
  g.fillStyle = 'rgba(255,240,190,0.9)';
  g.fillText('BASSFORD', 129, 35);
  g.fillStyle = '#4A2E0E';
  g.fillText('BASSFORD', 128, 33);
  g.strokeStyle = '#4A2E0E';
  g.lineWidth = 3;
  g.strokeRect(8, 6, 240, 52);
  const t = new THREE.CanvasTexture(c);
  t.anisotropy = 2;
  return t;
}

// ---------- effects materials ----------
// The swing streak: an open ring segment along the swing path, lit behind the
// plaque as it travels; warm gold with hard speed lines.
const TRAIL_VERT = /* glsl */ `
  varying vec2 vUv;
  void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`;
const TRAIL_FRAG = /* glsl */ `
  uniform float uHead, uLen, uAlpha;
  uniform vec3 uColor;
  varying vec2 vUv;
  void main() {
    float behind = uHead - (1.0 - vUv.x);
    if (behind < 0.0 || behind > uLen) discard;
    float a = 1.0 - behind / uLen;
    float v = vUv.y;
    float edge = smoothstep(0.0, 0.1, v) * smoothstep(1.0, 0.9, v);
    float lines = step(0.72, fract(v * 6.0 + behind * 3.0)) * 0.9;
    float core = pow(1.0 - abs(v - 0.5) * 2.0, 4.0);
    vec3 c = mix(uColor, vec3(1.0), core * 0.7 + a * 0.25);
    gl_FragColor = vec4(c * (0.5 + lines * 1.3 + core * 1.1) * a * a * edge * uAlpha, 1.0);
  }`;

// The sheen: a bright diagonal band that runs across the wood after it lands.
const SHEEN_VERT = /* glsl */ `
  varying vec2 vP;
  void main() { vP = position.xy; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`;
const SHEEN_FRAG = /* glsl */ `
  uniform float uSweep, uAlpha;
  varying vec2 vP;
  void main() {
    float d = (vP.x * 0.6 + vP.y * 0.8) / 90.0 - uSweep;
    float band = 1.0 - smoothstep(0.0, 0.11, abs(d));
    float thin = 1.0 - smoothstep(0.0, 0.025, abs(d + 0.2));
    gl_FragColor = vec4(vec3(1.0, 0.93, 0.72) * (band * 0.55 + thin * 0.4) * uAlpha, 1.0);
  }`;
const additive = (vertexShader, fragmentShader, uniforms) => new THREE.ShaderMaterial({
  uniforms, vertexShader, fragmentShader, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
});

const easeInOut = (u) => (u < 0.5 ? 4 * u * u * u : 1 - Math.pow(-2 * u + 2, 3) / 2);
const easeOutBack = (u) => 1 + 2.7 * Math.pow(u - 1, 3) + 1.7 * Math.pow(u - 1, 2);
const clamp01 = (v) => Math.max(0, Math.min(1, v));
const lerp = (a, b, u) => a + (b - a) * u;

export function makePlaque({ flash } = {}) {
  const root = new THREE.Group(); // placed on the swing path each frame
  const holder = new THREE.Group(); // jolts and wobbles on top of that
  root.add(holder);
  root.visible = false;

  const walnut = paintWood(192, 288, { dark: 0x22100a, light: 0x7a4626, seed: 11 });
  const oak = paintWood(192, 288, { dark: 0xa86e38, light: 0xf0c48a, seed: 4, ghost: true, knot: [0.8, 0.22] });
  const plateTex = paintPlate();
  const textures = [walnut.map, walnut.normal, oak.map, oak.normal, plateTex];

  // the board: thick walnut with a rounded, carved edge
  const D = 7, BT = 3;
  const boardGeo = new THREE.ExtrudeGeometry(shieldShape(1), { depth: D, bevelEnabled: true, bevelThickness: BT, bevelSize: 3.2, bevelSegments: 3, curveSegments: 14 });
  boardGeo.translate(0, 0, -D / 2);
  planarUV(boardGeo);
  const board = new THREE.Mesh(boardGeo, modelMat({ map: walnut.map, normalMap: walnut.normal, normalK: 0.7, flash, smooth: true, steps: 14, sat: 1.05 }));
  inked(board, 2.4);
  holder.add(board);
  const front = D / 2 + BT;

  // the raised oak panel (routed groove = its ink line), with the ghost of where he hung
  const panelGeo = new THREE.ExtrudeGeometry(shieldShape(0.76), { depth: 2.5, bevelEnabled: true, bevelThickness: 1.2, bevelSize: 1.6, bevelSegments: 2, curveSegments: 12 });
  panelGeo.translate(0, 0, front + 1.2);
  planarUV(panelGeo);
  const panel = new THREE.Mesh(panelGeo, modelMat({ map: oak.map, normalMap: oak.normal, normalK: 0.6, flash, smooth: true, steps: 14, sat: 1.05 }));
  inked(panel, 1.4);
  holder.add(panel);
  const panelFront = front + 1.2 + 2.5 + 1.2;

  // brass: nameplate, four screws, the sawtooth hanger on the back
  const brass = toonMat(0xe2b04a, { shiny: true, flash: { value: 0 } });
  const brassDark = toonMat(0x6b4a12, {});
  const plateGeo = new THREE.ExtrudeGeometry((() => {
    const s = new THREE.Shape(), w = 21, hh = 6, r = 2.5;
    s.moveTo(-w + r, -hh); s.lineTo(w - r, -hh); s.quadraticCurveTo(w, -hh, w, -hh + r); s.lineTo(w, hh - r); s.quadraticCurveTo(w, hh, w - r, hh);
    s.lineTo(-w + r, hh); s.quadraticCurveTo(-w, hh, -w, hh - r); s.lineTo(-w, -hh + r); s.quadraticCurveTo(-w, -hh, -w + r, -hh);
    return s;
  })(), { depth: 0.8, bevelEnabled: true, bevelThickness: 0.5, bevelSize: 0.6, bevelSegments: 1, curveSegments: 4 });
  plateGeo.translate(0, -34, panelFront + 0.5);
  const plate = new THREE.Mesh(plateGeo, brass);
  inked(plate, 0.9);
  holder.add(plate);
  const words = new THREE.Mesh(new THREE.PlaneGeometry(40, 10), new THREE.MeshBasicMaterial({ map: plateTex, transparent: true, alphaTest: 0.3, depthWrite: false }));
  words.position.set(0, -34, panelFront + 1.9);
  holder.add(words);
  const screwSpots = [[-27, 36], [27, 36], [-27, -16], [27, -16]];
  const domes = mergeGeometries(screwSpots.map(([x, y]) => {
    const g = new THREE.SphereGeometry(2.6, 8, 4, 0, Math.PI * 2, 0, Math.PI / 2);
    g.rotateX(Math.PI / 2); g.scale(1, 1, 0.55); g.translate(x, y, panelFront - 0.4);
    return g;
  }));
  holder.add(new THREE.Mesh(domes, brass));
  const slots = mergeGeometries(screwSpots.map(([x, y], i) => {
    const g = new THREE.BoxGeometry(4.6, 0.8, 0.6);
    g.rotateZ(0.6 + i * 0.9); g.translate(x, y, panelFront + 1.1);
    return g;
  }));
  holder.add(new THREE.Mesh(slots, brassDark));
  const hangerGeo = mergeGeometries([
    new THREE.BoxGeometry(30, 5, 1.4).translate(0, 44, -D / 2 - BT - 0.7),
    ...[-10, -5, 0, 5, 10].map((x) => new THREE.ConeGeometry(1.6, 2.6, 3).rotateZ(Math.PI).translate(x, 40.4, -D / 2 - BT - 0.7)),
  ]);
  const hanger = new THREE.Mesh(hangerGeo, brass);
  inked(hanger, 0.8);
  holder.add(hanger);

  // gold swing streak along the swing path
  const trailMat = additive(TRAIL_VERT, TRAIL_FRAG, { uHead: { value: 0 }, uLen: { value: 0.42 }, uAlpha: { value: 0 }, uColor: { value: new THREE.Color(0xffa828) } });
  const trail = new THREE.Mesh(new THREE.CylinderGeometry(R, R, 116, 36, 1, true, Math.PI / 2 - A_FRONT, A_FRONT - A_BACK), trailMat);
  trail.position.copy(PIVOT).add(new THREE.Vector3(0, 14, 0));
  trail.visible = false;
  trail.renderOrder = 3;

  // sheen across the face after it lands
  const sheenMat = additive(SHEEN_VERT, SHEEN_FRAG, { uSweep: { value: -2 }, uAlpha: { value: 0 } });
  const sheen = new THREE.Mesh(new THREE.ShapeGeometry(shieldShape(1.02), 10), sheenMat);
  sheen.position.z = panelFront + 2.4;
  sheen.visible = false;
  sheen.renderOrder = 3;
  holder.add(sheen);

  // wood chips for blocked hits (a small pool, reused)
  const chipGeo = new THREE.TetrahedronGeometry(1);
  const chipMats = [toonMat(0xe0aa6c, {}), toonMat(0x5a3418, {}), toonMat(0xc58a4c, {})];
  const chips = [];
  const fx = new THREE.Group(); // chips and the streak live in toy space, not on the plaque
  fx.add(trail);
  for (let i = 0; i < 12; i++) {
    const m = new THREE.Mesh(chipGeo, chipMats[i % 3]);
    m.visible = false;
    fx.add(m);
    chips.push({ m, v: new THREE.Vector3(), spin: new THREE.Vector3(), base: new THREE.Vector3(1, 1, 1), life: 0, max: 1 });
  }

  // ---------- motion ----------
  let state = 'off', t0 = 0, prevS = 0, hitT = -1e9, hitK = 1, lastT = 0, chipsLive = false;
  const nrm = new THREE.Vector3();

  function place(a, lift, roll, scale) {
    root.position.set(PIVOT.x + Math.cos(a) * R, PIVOT.y + lift, PIVOT.z + Math.sin(a) * R);
    root.rotation.set(0, Math.PI / 2 - a, roll);
    root.scale.setScalar(scale * SIZE);
  }

  function burst(t, k) {
    hitT = t; hitK = k;
    root.updateMatrix();
    nrm.set(0, 0, 1).applyQuaternion(root.quaternion);
    const n = k > 1.2 ? 12 : 8;
    for (let i = 0; i < n; i++) {
      const c = chips[i];
      c.m.position.set((Math.random() - 0.5) * 50, (Math.random() - 0.3) * 60, panelFront + 2).applyMatrix4(root.matrix);
      c.v.copy(nrm).multiplyScalar(140 + Math.random() * 160 * k);
      c.v.x += (Math.random() - 0.5) * 140;
      c.v.z += (Math.random() - 0.5) * 140;
      c.v.y += 120 + Math.random() * 200;
      c.spin.set(Math.random() * 20 - 10, Math.random() * 20 - 10, Math.random() * 20 - 10);
      const s = 2.2 + Math.random() * 3.6;
      c.base.set(s * 1.8, s * 0.6, s * 0.9);
      c.m.scale.copy(c.base);
      c.life = 0; c.max = 520 + Math.random() * 300;
      c.m.visible = true;
    }
    chipsLive = true;
  }

  function update(t, shield, flip = 1) {
    words.scale.x = flip < 0 ? -1 : 1; // the foe's side is drawn mirrored: keep the nameplate readable
    const dt = Math.min(50, Math.max(0, t - lastT)) / 1000;
    lastT = t;
    const s = shield || 0;
    // state changes from the shield value the choreography animates
    if ((state === 'off' || state === 'lower') && s > 0.02 && s >= prevS) { state = 'raise'; t0 = t; }
    else if ((state === 'raise' || state === 'held') && s < 0.5 && s < prevS) { state = 'lower'; t0 = t; }
    else if ((state === 'held' || (state === 'raise' && t - t0 > UNHOOK + SWING * 0.7)) && s - prevS > 0.12) burst(t, s > 1.3 ? 1.6 : 1);
    prevS = s;

    let streak = 0, head = 0, sheenAt = -2, sheenA = 0;
    const e = t - t0;
    if (state === 'raise') {
      if (e < UNHOOK) {
        // unhook: it pops up off its nail behind him
        const u = e / UNHOOK;
        place(A_BACK, 20 * Math.sin(u * Math.PI * 0.75), -0.12 * u, lerp(0.45, 1, easeOutBack(clamp01(u * 1.3))));
      } else if (e < UNHOOK + SWING) {
        // the swing: round the far side and out in front, rising and rolling as it goes
        const u = easeInOut((e - UNHOOK) / SWING);
        place(lerp(A_BACK, A_FRONT, u), 14 + 34 * Math.sin(u * Math.PI), lerp(-0.12, 0, u) + 0.5 * Math.sin(u * Math.PI), 1);
        streak = Math.sin(clamp01((e - UNHOOK) / SWING) * Math.PI * 0.9 + 0.2);
        head = u;
      } else {
        // lands with a wobble; a sheen runs across the wood
        const k = e - UNHOOK - SWING;
        const wob = Math.sin(k / 34) * Math.exp(-k / 110);
        place(A_FRONT + wob * 0.05, 14 * Math.exp(-k / 90) + wob * 4, wob * 0.14, 1);
        if (k < 160) { streak = 1 - k / 160; head = 1; }
        sheenAt = lerp(-1.4, 1.5, clamp01(k / SETTLE));
        sheenA = Math.sin(clamp01(k / SETTLE) * Math.PI);
        if (k < 120) brass.uniforms.uFlash.value = Math.max(brass.uniforms.uFlash.value, 0.7 * (1 - k / 120));
        if (k > SETTLE) state = 'held';
      }
      root.visible = true;
    } else if (state === 'held') {
      place(A_FRONT + Math.sin(t / 520) * 0.02, Math.sin(t / 300) * 3, Math.sin(t / 470) * 0.035, 1);
      root.visible = true;
    } else if (state === 'lower') {
      // swings back behind him and hangs back up
      const u = clamp01(e / LOWER), w = u * u * (3 - 2 * u);
      place(lerp(A_FRONT, A_BACK, w), 30 * Math.sin(w * Math.PI), 0.35 * Math.sin(w * Math.PI), u > 0.7 ? lerp(1, 0.45, (u - 0.7) / 0.3) : 1);
      if (u >= 1) { state = 'off'; root.visible = false; }
    }

    // a blocked hit: jolts back on a spring, brass flashes
    const he = t - hitT;
    if (he < 600) {
      const j = hitK * Math.exp(-he / 120);
      holder.rotation.set(-0.22 * j * Math.cos(he / 40), 0.3 * j * Math.cos(he / 38), 0.08 * j * Math.sin(he / 30));
      holder.position.z = -16 * hitK * Math.exp(-he / 90);
      brass.uniforms.uFlash.value = Math.max(0, 0.9 * (1 - he / 200));
    } else if (holder.position.z !== 0) {
      holder.rotation.set(0, 0, 0);
      holder.position.z = 0;
    }
    if (he >= 600 && !(state === 'raise' && e > UNHOOK + SWING && e < UNHOOK + SWING + 120)) brass.uniforms.uFlash.value *= 0.85;

    trail.visible = streak > 0.01 && root.visible;
    trailMat.uniforms.uAlpha.value = streak;
    trailMat.uniforms.uHead.value = head;
    sheen.visible = sheenA > 0.01;
    sheenMat.uniforms.uSweep.value = sheenAt;
    sheenMat.uniforms.uAlpha.value = sheenA;

    if (chipsLive) {
      chipsLive = false;
      for (const c of chips) {
        if (!c.m.visible) continue;
        c.life += dt * 1000;
        if (c.life >= c.max) { c.m.visible = false; continue; }
        chipsLive = true;
        c.v.y -= 900 * dt;
        c.m.position.addScaledVector(c.v, dt);
        if (c.m.position.y < 4) { c.m.position.y = 4; c.v.y *= -0.3; c.v.x *= 0.6; c.v.z *= 0.6; }
        c.m.rotation.x += c.spin.x * dt; c.m.rotation.y += c.spin.y * dt; c.m.rotation.z += c.spin.z * dt;
        c.m.scale.copy(c.base).multiplyScalar(1 - Math.max(0, (c.life / c.max - 0.7) / 0.3)); // shrink away at the end
      }
    }
  }

  return {
    root, // add to the toy's facing group (so it turns and mirrors with him)
    fx, // same parent: the streak and chips
    update,
    get out() { return state !== 'off'; },
    dispose() {
      for (const t of textures) t.dispose();
      for (const m of [trailMat, sheenMat, brass, brassDark, ...chipMats]) m.dispose();
    },
  };
}
