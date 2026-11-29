// Swappable eyes for imported models: a painted-eye decal pinned to the head
// bone, redrawn when the expression changes (open, angry, happy, squint,
// closed, dizzy swirl). Uses the same eye painter as the code-built toys, so
// expressions match across the roster. The mouth is the jaw bone (models.js).
//
// v7 (character overhaul, Nov 2026): the decal is projected onto the model's own
// surface (DecalGeometry) instead of being a flat card, so the eyes hug a curved
// head and never stick out as cards when the toy is seen head-on. A pair's canvas
// is now square per eye (it was squashed 4:1, which drew the eyes as thin slivers).
//
// Config (characters.js → art.face), all in rig units (toy ~190 tall, faces +x):
//   pos   [x, y, z]  where the eyes go; the decal is shot forward from here onto
//                    the model's surface, so x only needs to be roughly right
//   size  [w, h]     decal size
//   yaw   turn around y (0 = facing +x); use ±0.6 for eyes on the sides of a snout
//   lift  gap off the surface (default 1.2)
//   pair  true for eyes on the two sides of the head (a snout between them):
//         the camera-side eye at pos, facing yaw (radians from +x toward +z), and its
//         mirror across the toy's own middle (art.yaw turns that middle with the model)
//   depth how deep the projection reaches (default: the decal's larger side)
//   dome  true: a shallow painted eye dome that bulges out of the head instead of a
//         decal on it (eyes on a corner of the head, which a decal would fold over)
//   style paintEyes style: { iris, lid, brow, sclera, glow, size, gap }  (sizes as fractions of the canvas)
import * as THREE from 'three';
import { DecalGeometry } from 'three/examples/jsm/geometries/DecalGeometry.js';
import { faceCanvas, paintEyes, faceUpdater } from './roster-rigs.js';

// Finds the model's surface in front of `from` (rig space), looking back along
// the facing direction. Returns { point, normal } in rig space, or null.
function surfaceAt(root, model, from, dir) {
  const rc = new THREE.Raycaster();
  const o = from.clone().addScaledVector(dir, 400).applyMatrix4(root.matrixWorld);
  const d = dir.clone().negate().transformDirection(root.matrixWorld);
  rc.set(o, d);
  const hits = rc.intersectObject(model, true).filter((h) => h.object.isMesh && h.object.name !== 'ink' && h.object.name !== 'face');
  if (!hits.length) return null;
  const inv = new THREE.Matrix4().copy(root.matrixWorld).invert();
  const n = hits[0].face ? hits[0].face.normal.clone().transformDirection(hits[0].object.matrixWorld).transformDirection(inv) : dir.clone();
  return { point: hits[0].point.clone().applyMatrix4(inv), normal: n, mesh: hits[0].object };
}

// Projects the decal onto the model at `pos` (rig space), looking back along `dir`,
// and pins the result to `parent` (the head bone) so it moves with the head.
function place(mesh, parent, root, model, cfg, pos, dir) {
  root.updateMatrixWorld(true);
  const at = new THREE.Vector3(...pos);
  const hit = surfaceAt(root, model, at, dir);
  if (hit) at.copy(hit.point);
  const [w, h] = cfg.size || [34, 16];
  // decal frame: z out of the face (dir), x across, y up
  const zAxis = dir.clone().normalize();
  const xAxis = new THREE.Vector3(0, 1, 0).cross(zAxis).normalize();
  const yAxis = zAxis.clone().cross(xAxis);
  const rot = new THREE.Matrix4().makeBasis(xAxis, yAxis, zAxis);
  const toWorld = root.matrixWorld;
  const target = hit ? hit.mesh : null;
  let geo = null;
  if (cfg.dome && hit) {
    // a cap of a sphere around +z, painted by a flat projection from the front so the
    // eye keeps its shape; rim sunk just under the surface, apex out by ~0.23 of its radius
    const A = 0.7, R = Math.max(w, h) / (2 * Math.sin(A));
    geo = new THREE.SphereGeometry(R, 20, 14, Math.PI / 2 - A, 2 * A, Math.PI / 2 - A, 2 * A);
    const gp = geo.getAttribute('position'), uv = geo.getAttribute('uv');
    for (let i = 0; i < gp.count; i++) uv.setXY(i, 0.5 + gp.getX(i) / w, 0.5 + gp.getY(i) / h);
    const c = at.clone().addScaledVector(zAxis, -(R * Math.cos(A) + (cfg.sink ?? 0.6)));
    geo.applyMatrix4(new THREE.Matrix4().compose(c, new THREE.Quaternion().setFromRotationMatrix(rot), new THREE.Vector3(1, 1, 1)));
    geo.applyMatrix4(toWorld);
    parent.updateMatrixWorld(true);
    geo.applyMatrix4(new THREE.Matrix4().copy(parent.matrixWorld).invert());
    mesh.geometry.dispose();
    mesh.geometry = geo;
    mesh.position.set(0, 0, 0); mesh.quaternion.identity(); mesh.scale.set(1, 1, 1);
    mesh.material.depthWrite = true;
    parent.add(mesh);
    return;
  }
  if (target) {
    const worldAt = at.clone().applyMatrix4(toWorld);
    const q = new THREE.Quaternion().setFromRotationMatrix(rot).premultiply(new THREE.Quaternion().setFromRotationMatrix(new THREE.Matrix4().extractRotation(toWorld)));
    const sc = new THREE.Vector3().setFromMatrixScale(toWorld);
    const depth = cfg.depth ?? Math.max(w, h);
    geo = new DecalGeometry(target, worldAt, new THREE.Euler().setFromQuaternion(q), new THREE.Vector3(w * sc.x, h * sc.y, depth * sc.z));
    if (!geo.getAttribute('position') || geo.getAttribute('position').count === 0) { geo.dispose(); geo = null; }
  }
  if (geo) {
    // lift off the surface a hair along each vertex normal, then into the head's space
    const lift = (cfg.lift ?? 0.35) * new THREE.Vector3().setFromMatrixScale(toWorld).x;
    const p = geo.getAttribute('position'), n = geo.getAttribute('normal');
    for (let i = 0; i < p.count; i++) p.setXYZ(i, p.getX(i) + n.getX(i) * lift, p.getY(i) + n.getY(i) * lift, p.getZ(i) + n.getZ(i) * lift);
    parent.updateMatrixWorld(true);
    geo.applyMatrix4(new THREE.Matrix4().copy(parent.matrixWorld).invert());
    mesh.geometry.dispose();
    mesh.geometry = geo;
    mesh.position.set(0, 0, 0); mesh.quaternion.identity(); mesh.scale.set(1, 1, 1);
    parent.add(mesh);
    return;
  }
  // no surface found: the old flat card, a little in front of where the surface should be
  at.addScaledVector(zAxis, cfg.lift ?? 1.2);
  const want = new THREE.Matrix4().compose(at, new THREE.Quaternion().setFromRotationMatrix(rot), new THREE.Vector3(1, 1, 1));
  want.premultiply(toWorld);
  const local = new THREE.Matrix4().copy(parent.matrixWorld).invert().multiply(want);
  local.decompose(mesh.position, mesh.quaternion, mesh.scale);
  parent.add(mesh);
}

// Points a decal at one half of a side-by-side pair canvas: u' = u / 2 + offset. The same mapping
// the texture's repeat (0.5, 1) and offset (offset, 0) used to apply in the shader, baked into the UVs.
function halfUV(geo, offset) {
  const uv = geo.getAttribute('uv');
  if (!uv) return;
  for (let i = 0; i < uv.count; i++) uv.setX(i, uv.getX(i) * 0.5 + offset);
  uv.needsUpdate = true;
}

function decalMesh(w, h, map) {
  const mesh = new THREE.Mesh(
    new THREE.PlaneGeometry(w, h),
    new THREE.MeshBasicMaterial({
      map, transparent: true, alphaTest: 0.4, depthWrite: false,
      polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4,
    })
  );
  mesh.name = 'face';
  mesh.renderOrder = 2;
  return mesh;
}

export function addFace(parent, root, cfg, model = parent, frameYaw = 0) {
  const [w, h] = cfg.size || [34, 16];
  const pair = !!cfg.pair;
  // a pair draws both eyes on one canvas, side by side, each half square to its decal
  const CW = pair ? 256 : 192, CH = Math.max(48, Math.round(((pair ? CW / 2 : CW) * h) / w));
  const fc = faceCanvas(CW, CH);
  fc.tex.magFilter = THREE.LinearFilter;
  const meshes = [];
  const pos = cfg.pos || [90, 160, 0];
  const yaw = cfg.yaw || 0;
  if (pair) {
    // Both eyes share the one canvas texture; each decal's UVs pick its half (halfUV below). Two
    // textures on one canvas (the earlier way) uploaded the same canvas twice per expression change.
    meshes.push(decalMesh(w, h, fc.tex), decalMesh(w, h, fc.tex));
    // camera-side eye faces toward +z; the other is its mirror across the toy's middle
    const a = Math.abs(yaw || 1.1);
    const near = [...pos];
    const nearDir = new THREE.Vector3(Math.cos(a), 0, Math.sin(a));
    const lat = new THREE.Vector3(Math.sin(frameYaw), 0, Math.cos(frameYaw)); // the toy's own left-right axis
    const mirror = (v) => v.clone().addScaledVector(lat, -2 * v.dot(lat));
    const farPos = mirror(new THREE.Vector3(...near));
    place(meshes[0], parent, root, model, cfg, near, nearDir);
    place(meshes[1], parent, root, model, cfg, farPos.toArray(), mirror(nearDir));
    halfUV(meshes[0].geometry, 0);
    halfUV(meshes[1].geometry, 0.5);
  } else {
    meshes.push(decalMesh(w, h, fc.tex));
    place(meshes[0], parent, root, model, cfg, pos, new THREE.Vector3(Math.cos(yaw), 0, -Math.sin(yaw)));
  }
  const st = cfg.style || {};
  const style = { ...st, size: (st.size ?? 0.32) * CH, gap: (st.gap ?? (pair ? 0.25 : 0.27)) * CW };
  const paint = faceUpdater(fc, (g, W, H, eyes, mouth, t) => paintEyes(g, W, H, eyes, style, t));
  const update = (p) => { paint(p); }; // faceUpdater flags the texture for upload when it repaints
  return { mesh: meshes[0], meshes, update };
}
