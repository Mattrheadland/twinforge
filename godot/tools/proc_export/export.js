// Builds each code toy with the live game's own rig code, then bakes it for Godot:
// outline hulls become plain black meshes, paint becomes vertex colour (rgb = sRGB paint,
// a = shiny) on one shared material, static paint under each moving part is one mesh,
// and every face canvas is saved in each expression the fight shows.
import * as THREE from 'three';
import { GLTFExporter } from 'three/examples/jsm/exporters/GLTFExporter.js';
import { mergeGeometries, mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { RAW_BUILDERS } from './render3d/villain-rigs.js';
import { batchRig } from './render3d/rig-polish.js';

const INK_K = Number(new URLSearchParams(location.search).get('ink') || 0.5);
const STATES = {
  idle: { eyes: 'open', mouth: 'smile' }, attack: { eyes: 'angry', mouth: 'grit' },
  hurt: { eyes: 'squint', mouth: 'o' }, ko: { eyes: 'swirl', mouth: 'flat' }, win: { eyes: 'happy', mouth: 'open' },
};
const NEUTRAL = { t: 0, action: 'idle', eyes: 'open', mouth: 'smile' };
const scaled = new WeakSet();

function inkMat() { return new THREE.MeshBasicMaterial({ color: 0x14111a, name: 'INK' }); }

window.exportRig = async (id) => {
  const flash = { value: 0 };
  const rig = RAW_BUILDERS[id](flash);
  // thinner outline, to match the Godot toys' ink line
  rig.root.traverse((o) => {
    const u = o.material?.uniforms?.uThick;
    if (o.name === 'ink' && u && !scaled.has(o.material)) { u.value *= INK_K; scaled.add(o.material); }
  });
  const counts = batchRig(rig);
  rig.apply(NEUTRAL);
  rig.root.updateMatrixWorld(true);

  // faces: every mesh painted from a canvas
  const faces = [];
  rig.root.traverse((o) => { if (o.isMesh && o.material?.map?.image instanceof HTMLCanvasElement) faces.push(o); });
  const faceImgs = {};
  faces.forEach((m, i) => { m.name = 'face' + i; });
  for (const [k, st] of Object.entries(STATES)) {
    rig.apply({ ...NEUTRAL, ...st });
    faces.forEach((m, i) => { faceImgs[`face${i}_${k}`] = m.material.map.image.toDataURL('image/png'); });
  }
  rig.apply(NEUTRAL);
  rig.root.updateMatrixWorld(true);

  const PAINT = new THREE.MeshStandardMaterial({ vertexColors: true, name: 'PAINT', roughness: 0.5 });
  const INK = inkMat();
  const kinds = {};
  const list = [];
  rig.root.traverse((o) => { if (o.isMesh) list.push(o); });
  for (const o of list) {
    const mt = o.material;
    if (o.name === 'ink' && mt.uniforms?.uThick) {
      const g = o.geometry, th = mt.uniforms.uThick.value;
      const p = g.getAttribute('position'), n = g.getAttribute('normal');
      const out = new Float32Array(p.count * 3);
      for (let i = 0; i < p.count; i++) {
        out[i * 3] = p.getX(i) + n.getX(i) * th; out[i * 3 + 1] = p.getY(i) + n.getY(i) * th; out[i * 3 + 2] = p.getZ(i) + n.getZ(i) * th;
      }
      const ng = new THREE.BufferGeometry();
      ng.setAttribute('position', new THREE.BufferAttribute(out, 3));
      if (g.index) ng.setIndex(g.index.clone());
      o.geometry = ng; o.material = INK; kinds.inkHull = (kinds.inkHull || 0) + 1;
    } else if (o.name === 'ink-batch') {
      o.material = INK; kinds.inkBatch = (kinds.inkBatch || 0) + 1;
    } else if (mt.uniforms?.uColor) {
      const c = new THREE.Color(); mt.uniforms.uColor.value.getRGB(c, THREE.SRGBColorSpace);
      const shiny = mt.uniforms.uShiny?.value ? 1 : 0;
      const g = o.geometry.clone();
      for (const k of Object.keys(g.attributes)) if (!['position', 'normal'].includes(k)) g.deleteAttribute(k);
      const n = g.getAttribute('position').count, col = new Float32Array(n * 4);
      for (let i = 0; i < n; i++) col.set([c.r, c.g, c.b, shiny], i * 4);
      g.setAttribute('color', new THREE.BufferAttribute(col, 4));
      o.geometry = g; o.material = PAINT; kinds.paint = (kinds.paint || 0) + 1;
    } else {
      const t = mt.type + (mt.map ? '+map' : '') + (mt.vertexColors ? '+vc' : '');
      kinds[t] = (kinds[t] || 0) + 1;
    }
  }
  // one paint mesh per moving part: merge sibling childless paint meshes
  const hosts = new Set();
  rig.root.traverse((o) => { if (o.isMesh && o.material === PAINT && o.children.length === 0) hosts.add(o.parent); });
  let merged = 0;
  for (const h of hosts) {
    const kids = h.children.filter((c) => c.isMesh && c.material === PAINT && c.children.length === 0);
    if (kids.length < 2) continue;
    const geos = kids.map((c) => { c.updateMatrix(); const g = c.geometry.index ? c.geometry.toNonIndexed() : c.geometry.clone(); g.applyMatrix4(c.matrix); return g; });
    const mg = mergeGeometries(geos);
    if (!mg) continue;
    const m = new THREE.Mesh(mergeVertices(mg, 1e-4), PAINT); m.name = 'paint';
    for (const c of kids) h.remove(c);
    h.add(m); merged += kids.length - 1;
  }
  let meshes = 0, tris = 0;
  rig.root.traverse((o) => { if (o.isMesh && o.visible) { meshes++; const g = o.geometry; tris += (g.index ? g.index.count : g.getAttribute('position').count) / 3; } });
  const names = [];
  rig.root.traverse((o) => { if (o.name && !o.isMesh || /^face|^anchor/.test(o.name)) names.push(o.name); });

  const top = new THREE.Group(); top.name = id; top.scale.setScalar(0.01); top.add(rig.root);
  const glb = await new GLTFExporter().parseAsync(top, { binary: true, onlyVisible: true });
  const bytes = new Uint8Array(glb);
  let bin = ''; for (let i = 0; i < bytes.length; i += 0x8000) bin += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000));
  return { id, counts, kinds, merged, meshes, tris, names, faces: faceImgs, glb: btoa(bin) };
};
window.ready = true;
