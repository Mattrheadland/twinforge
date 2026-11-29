# Gentle rebuild of a main toy that keeps its own mesh, UVs and textures (so faces and fine
# painted detail stay exactly as they are). Moves the existing vertices only:
#   per-toy shape changes (shapes.py) -> big-scale rounding toward a smoothed proxy (by region)
#   -> light shrink-free smoothing -> new smooth normals. Weights, bones, pivots, textures kept.
# usage: python direct.py <model> <out_dir> [k=v ...]   (cfg from cfg.json key "<model>")
import sys, os, json, time, shutil
sys.path.insert(0, '/home/claude/anim')
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import scipy.sparse as sp
import glbread, glbwriter
import importlib.util

REPO = '/home/claude/ana/repo/godot'
ORIG = '/home/claude/ana/orig'
model, out = sys.argv[1], sys.argv[2]
cfg = dict(shapes=[], round_voxel=0.0, round_body=0.8, round_head=0.05, round_bones={}, round_smooth=6,
           smooth_iter=30, smooth_fac=0.5, smooth_body=1.0, smooth_head=0.15, smooth_bones={},
           keep_low=0.0, keep_low_min=0.3)
cfg.update(json.load(open('/home/claude/ana/cfg.json')).get(model + ':direct', {}))
for a in sys.argv[3:]:
    k, v = a.split('=', 1); cfg[k] = json.loads(v)
os.makedirs(out, exist_ok=True)
T0 = time.time()
def log(*a): print('[%5.1fs]' % (time.time() - T0), *a, flush=True)

g = glbread.read(f'{ORIG}/{model}.rigged.glb')
P, UV, IDX = g['P'].copy(), g['UV'], g['IDX']
F = IDX.reshape(-1, 3)
names, parents, pivots = g['names'], g['parents'], g['pivots']
nb = len(names)
Wd = np.zeros((len(P), nb))
for k in range(4):
    np.add.at(Wd, (np.arange(len(P)), g['J'][:, k]), g['W'][:, k])

spec = importlib.util.spec_from_file_location('shapes', '/home/claude/ana/shapes.py')
shapes = importlib.util.module_from_spec(spec); spec.loader.exec_module(shapes)
for sh in cfg['shapes']:
    P0 = P.copy(); P = getattr(shapes, sh['fn'])(P, Wd, names, sh)
    log('shape', sh['fn'], 'moved cm max %.1f' % (np.abs(P - P0).max() * 100))

# optional 1->4 split of big triangles in a region (red-green, no cracks), so rounding has
# enough vertices to make a curve; UVs and weights interpolate exactly, texture unchanged
if cfg.get('subdiv'):
    sd = cfg['subdiv']
    _, wid = np.unique(np.round(P, 5), axis=0, return_inverse=True); wid = wid.reshape(-1)
    reg = sum(Wd[:, names.index(b)] for b in sd['bones'] if b in names)
    cen = P[F].mean(1)
    elen = np.max([np.linalg.norm(P[F[:, i]] - P[F[:, (i + 1) % 3]], axis=1) for i in range(3)], 0)
    sel = (reg[F].min(1) > sd.get('w_min', 0.6)) & (cen[:, 1] > sd['y'][0]) & (cen[:, 1] < sd['y'][1]) & (elen > sd['min_edge'])
    from PIL import Image as _I0
    _im0 = np.asarray(_I0.open(f'{ORIG}/{model}_albedo.png').convert('RGB'), float) / 255
    def _hsv(uv):
        hh, ww = _im0.shape[:2]
        rgb = _im0[np.clip((uv[:, 1] % 1) * hh, 0, hh - 1).astype(int), np.clip((uv[:, 0] % 1) * ww, 0, ww - 1).astype(int)]
        mx, mn = rgb.max(1), rgb.min(1); dl = mx - mn + 1e-9; r_, g_, b_ = rgb.T
        hue = np.where(mx == r_, ((g_ - b_) / dl) % 6, np.where(mx == g_, (b_ - r_) / dl + 2, (r_ - g_) / dl + 4)) * 60
        return hue, (mx - mn) / np.maximum(mx, 1e-9), mx
    def _cm(spec, hue, sat, val):
        hr = spec.get('h', [0, 360]); hr = hr if isinstance(hr[0], (list, tuple)) else [hr]
        hit = np.zeros(len(hue), bool)
        for lo, hi in hr: hit |= (hue >= lo) & (hue <= hi)
        return hit & (sat >= spec.get('s_min', 0)) & (sat <= spec.get('s_max', 1)) & (val >= spec.get('v_min', 0)) & (val <= spec.get('v_max', 1))
    hue, sat, val = _hsv(UV[F].mean(1))
    kcs0 = cfg.get('keep_color', []); kcs0 = kcs0 if isinstance(kcs0, list) else [kcs0]
    for kc in kcs0:
        sel &= ~_cm(kc, hue, sat, val)
    if 'color' in sd:
        sel &= _cm(sd['color'], hue, sat, val)
    split = set()
    for f in F[sel]:
        for i in range(3):
            a_, b_ = wid[f[i]], wid[f[(i + 1) % 3]]; split.add((min(a_, b_), max(a_, b_)))
    P = list(P); UVl = list(UV); Wl = list(Wd); mid = {}
    def mp(i, j):
        k = (min(i, j), max(i, j))
        if k not in mid:
            mid[k] = len(P); P.append((P[i] + P[j]) / 2); UVl.append((UVl[i] + UVl[j]) / 2); Wl.append((Wl[i] + Wl[j]) / 2)
        return mid[k]
    NF = []
    for f in F:
        e = [((min(wid[f[i]], wid[f[(i + 1) % 3]]), max(wid[f[i]], wid[f[(i + 1) % 3]])) in split) for i in range(3)]
        n = sum(e)
        if n == 0:
            NF.append(f); continue
        a_, b_, c_ = f
        if n == 3:
            ab, bc, ca = mp(a_, b_), mp(b_, c_), mp(c_, a_)
            NF += [[a_, ab, ca], [ab, b_, bc], [ca, bc, c_], [ab, bc, ca]]
        else:
            r = e.index(True) if n == 1 else e.index(False)  # rotate so the special edge is first
            v = [f[r], f[(r + 1) % 3], f[(r + 2) % 3]]
            if n == 1:
                m = mp(v[0], v[1]); NF += [[v[0], m, v[2]], [m, v[1], v[2]]]
            else:  # edges 1 and 2 split, edge 0 (v0-v1) not
                m1, m2 = mp(v[1], v[2]), mp(v[2], v[0])
                NF += [[v[0], v[1], m1], [v[0], m1, m2], [m2, m1, v[2]]]
    P = np.array(P); UV = np.array(UVl); Wd = np.array(Wl); F = np.array(NF); IDX = F.reshape(-1)
    log('subdiv: split', int(sel.sum()), 'tris; now', len(F), 'tris', len(P), 'verts')

# weld UV-seam duplicates so smoothing never tears a seam
key = np.round(P, 5)
_, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
inv = inv.reshape(-1)
Q = P[first]; QW = Wd[first]; nq = len(Q)
QF = inv[F]
log(model, 'verts', len(P), 'welded', nq, 'tris', len(F))

def bw(b):
    return QW[:, names.index(b)] if b in names else np.zeros(nq)
head_w = bw('head') + bw('jaw')
def _ss(x):
    x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
# keep: regions that must not round or smooth (faces carved into a body, armour, gear)
keep = np.zeros(nq)
for b in cfg.get('keep_boxes', []):
    lo, hi, f = np.array(b['lo']), np.array(b['hi']), b.get('fall', 0.03)
    din = np.minimum(Q - lo, hi - Q).min(1)          # >0 inside the box
    keep = np.maximum(keep, _ss(din / f + 1))          # 1 inside, fades to 0 over f outside
# per-vertex colour (HSV) from the albedo, for colour-based keep and boost masks
from PIL import Image as _I
_im = np.asarray(_I.open(f'{ORIG}/{model}_albedo.png').convert('RGB'), float) / 255
_H, _Wi = _im.shape[:2]
_uvq = UV[first]
_rgb = _im[np.clip((_uvq[:, 1] % 1) * _H, 0, _H - 1).astype(int), np.clip((_uvq[:, 0] % 1) * _Wi, 0, _Wi - 1).astype(int)]
_mx, _mn = _rgb.max(1), _rgb.min(1); _dl = _mx - _mn + 1e-9
_r, _g, _b = _rgb.T
HUE = np.where(_mx == _r, ((_g - _b) / _dl) % 6, np.where(_mx == _g, (_b - _r) / _dl + 2, (_r - _g) / _dl + 4)) * 60
SAT = (_mx - _mn) / np.maximum(_mx, 1e-9); VAL = _mx
E0 = np.concatenate([QF[:, [0, 1]], QF[:, [1, 2]], QF[:, [2, 0]]])
A0 = sp.coo_matrix((np.ones(len(E0) * 2), (np.r_[E0[:, 0], E0[:, 1]], np.r_[E0[:, 1], E0[:, 0]])), shape=(nq, nq)).tocsr()
A0deg = np.maximum(np.asarray(A0.sum(1)).reshape(-1), 1)
def color_mask(kc):
    hr = kc.get('h', [0, 360]); hr = hr if isinstance(hr[0], (list, tuple)) else [hr]
    hit = np.zeros(nq, bool)
    for lo, hi in hr:
        hit |= (HUE >= lo) & (HUE <= hi)
    hit &= (SAT >= kc.get('s_min', 0)) & (SAT <= kc.get('s_max', 1)) & (VAL >= kc.get('v_min', 0)) & (VAL <= kc.get('v_max', 1))
    if 'bones' in kc:
        hit &= sum(bw(bb) for bb in kc['bones']) > 0.5
    for ax_i, ax in enumerate('xyz'):
        if ax + '_max' in kc: hit &= Q[:, ax_i] <= kc[ax + '_max']
        if ax + '_min' in kc: hit &= Q[:, ax_i] >= kc[ax + '_min']
    k2 = hit.astype(float)
    for _ in range(kc.get('grow', 3)):
        k2 = np.maximum(k2, (A0 @ k2 > 0).astype(float))
    for _ in range(kc.get('soft', 3)):
        k2 = np.maximum(hit, (A0 @ k2) / A0deg)
    return hit, k2
kcs = cfg.get('keep_color', [])
for kc in (kcs if isinstance(kcs, list) else [kcs]):
    hit, k2 = color_mask(kc); keep = np.maximum(keep, k2)
    log('keep_color verts', int(hit.sum()), 'of', nq)
boost = []
for bc in cfg.get('boost_color', []):
    hit, k2 = color_mask(bc); boost.append((bc.get('val', 0.8), k2))
    log('boost_color verts', int(hit.sum()), 'of', nq)
log('keep mean %.2f' % keep.mean())
def mask(kb, kh, kx):
    m = cfg[kb] * (1 - head_w) + cfg[kh] * head_w
    for b, v in cfg.get(kx, {}).items():
        if b in names:
            w = np.sqrt(bw(b)); m = m * (1 - w) + v * w
    if cfg['keep_low'] > 0:
        kl = cfg['keep_low']; ymin = Q[:, 1].min()
        m = m * np.clip((Q[:, 1] - ymin - kl * 0.5) / (kl * 0.5), cfg['keep_low_min'], 1)
    for v, k2 in boost:
        m = np.maximum(m, v * k2 * cfg.get(kb.replace('body', 'boost'), 1.0))
    return np.clip(m * (1 - keep), 0, 1)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
if cfg['round_voxel'] > 0:
    me = bpy.data.meshes.new('px'); me.from_pydata([tuple(p) for p in Q], [], [tuple(f) for f in QF])
    ob = bpy.data.objects.new('px', me); sc.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    m = ob.modifiers.new('rm', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = cfg['round_voxel']; m.adaptivity = 0.0
    m = ob.modifiers.new('sm', 'SMOOTH'); m.factor = 0.5; m.iterations = cfg['round_smooth']
    m = ob.modifiers.new('ss', 'SUBSURF'); m.levels = 2
    for mm in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=mm.name)
    bvh = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
    T = np.array([tuple(bvh.find_nearest(Vector(p))[0]) for p in Q])
    rm = mask('round_body', 'round_head', 'round_bones')
    Q1 = Q + (T - Q) * rm[:, None]
    d = np.linalg.norm(Q1 - Q, axis=1)
    log('rounded: moved cm mean %.2f p95 %.2f max %.2f' % (d.mean() * 100, np.percentile(d, 95) * 100, d.max() * 100))
else:
    Q1 = Q.copy()

E = np.concatenate([QF[:, [0, 1]], QF[:, [1, 2]], QF[:, [2, 0]]])
A = sp.coo_matrix((np.ones(len(E) * 2), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), shape=(nq, nq)).tocsr()
A.data[:] = 1
deg = np.asarray(A.sum(1)).reshape(-1); deg[deg == 0] = 1
An = (sp.diags(1 / deg) @ A).tocsr()
if cfg['smooth_iter'] > 0:
    w = mask('smooth_body', 'smooth_head', 'smooth_bones')[:, None]
    lam = cfg['smooth_fac']; mu = -(lam + 0.03)
    X = Q1.copy()
    for it in range(cfg['smooth_iter']):
        X = X + lam * w * (An @ X - X)
        X = X + mu * w * (An @ X - X)
    d = np.linalg.norm(X - Q1, axis=1)
    log('smoothed: moved cm mean %.2f max %.2f' % (d.mean() * 100, d.max() * 100))
    Q1 = X

# smooth area-weighted normals on the welded mesh
fn = np.cross(Q1[QF[:, 1]] - Q1[QF[:, 0]], Q1[QF[:, 2]] - Q1[QF[:, 0]])
VN = np.zeros((nq, 3))
for k in range(3):
    np.add.at(VN, QF[:, k], fn)
VN /= np.maximum(np.linalg.norm(VN, axis=1, keepdims=True), 1e-12)

Pn = Q1[inv]; Nn = VN[inv]
# where nothing moved (kept faces, armour, gear), keep the original normals exactly, so shading and
# hard edges there are unchanged; blend over the ring next to moved verts
mv = np.linalg.norm(Q1 - Q, axis=1)
ring = mv.copy()
for _ in range(cfg.get('normal_ring', 1)):
    ring = np.maximum(ring, (A0.multiply(ring[None, :])).max(1).toarray().reshape(-1))
tn = np.clip((ring - 0.0003) / 0.003, 0, 1)[inv][:, None]
if 'N' in g and g['N'] is not None and len(g['N']) == len(Pn):
    N0 = g['N'] if not cfg.get('subdiv') else None
    if N0 is not None:
        Nn = N0 * (1 - tn) + Nn * tn
        Nn /= np.maximum(np.linalg.norm(Nn, axis=1, keepdims=True), 1e-12)
        log('original normals kept on %.0f%% of verts' % (100 * (tn[:, 0] == 0).mean()))
# drop stray arm weight on verts that are almost all body (the dress/cape no longer tugs with an arm)
Wo = Wd.copy()
if 'body' in names:
    bi = names.index('body')
    for b in ('arm_front', 'arm_back'):
        if b in names:
            j = names.index(b)
            stray = (Wo[:, bi] > cfg.get('stray_body', 0.85)) & (Wo[:, j] < cfg.get('stray_w', 0.1))
            Wo[stray, bi] += Wo[stray, j]; Wo[stray, j] = 0
    log('stray arm weights cleared on', int(((Wd != Wo).any(1)).sum()), 'verts')
Wd = Wo
order = IDX
for kind in ('albedo', 'normal', 'emit'):
    shutil.copy(f'{ORIG}/{model}_{kind}.png', f'{out}/{model}_{kind}.png')
alb = f'{out}/{model}_albedo.jpg'
from PIL import Image
Image.open(f'{out}/{model}_albedo.png').convert('RGB').save(alb, quality=92)
info = glbwriter.write(f'{out}/{model}.rigged.glb', model, Pn[order], Nn[order], UV[order], Wd[order], names, parents, pivots, alb)
log('wrote', info)
json.dump({'model': model, 'mode': 'direct', 'cfg': cfg, 'info': info}, open(f'{out}/{model}.json', 'w'), indent=1)
