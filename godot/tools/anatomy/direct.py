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
def mask(kb, kh, kx):
    m = cfg[kb] * (1 - head_w) + cfg[kh] * head_w
    for b, v in cfg.get(kx, {}).items():
        if b in names:
            w = np.sqrt(bw(b)); m = m * (1 - w) + v * w
    if cfg['keep_low'] > 0:
        kl = cfg['keep_low']; ymin = Q[:, 1].min()
        m = m * np.clip((Q[:, 1] - ymin - kl * 0.5) / (kl * 0.5), cfg['keep_low_min'], 1)
    return np.clip(m, 0, 1)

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
