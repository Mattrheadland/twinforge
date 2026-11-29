# Clean, smooth rebuild of a main toy for the TwinForge Godot port.
# usage: python rebuild.py <model> <out_dir> [cfg.json key overrides as k=v ...]
# Keeps the character: same silhouette, proportions, colours, rig (bones, pivots,
# facing, scale) and the same triangle budget and texture size, so frame rate and
# download stay flat. Steps: original -> voxel remesh + smoothing (+ per-toy shape
# tweaks) = high mesh -> decimate to the budget = low mesh -> new UVs -> bake albedo,
# emit and normal from the original/high mesh -> skin weights from the original -> GLB.
import sys, os, json, math, time
sys.path.insert(0, '/home/claude/anim')
import numpy as np
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import glbread, glbwriter

REPO = '/home/claude/ana/repo/godot'
model, out = sys.argv[1], sys.argv[2]
cfg = dict(voxel=0.008, smooth_iter=12, smooth_fac=0.5, smooth_body=1.0, smooth_head=0.35, tris=12000, tex=1024, ss=2,
           extrude=0.03, maxdist=0.08, samples=1, shapes=[], uv_angle=66, defacet_px=1.5, classes=5, class_L=0.08,
           defacet_iter=200, defacet_body=0.7, defacet_head=0.15, sharpen=0.35,
           round_voxel=0.0, round_body=0.8, round_head=0.1)
cfg.update(json.load(open('/home/claude/ana/cfg.json')).get(model, {}))
for a in sys.argv[3:]:
    k, v = a.split('='); cfg[k] = json.loads(v)
os.makedirs(out, exist_ok=True)
T0 = time.time()
def log(*a): print('[%5.1fs]' % (time.time() - T0), *a, flush=True)

g = glbread.read(f'/home/claude/ana/orig/{model}.rigged.glb')
P, UV, W, IDX = g['P'], g['UV'], g['W'], g['IDX']
names, parents, pivots = g['names'], g['parents'], g['pivots']
nb = len(names)
# dense per-bone weights of the original
Wd = np.zeros((len(P), nb))
for k in range(4):
    np.add.at(Wd, (np.arange(len(P)), g['J'][:, k]), g['W'][:, k])
# per-toy shape changes act on the original before anything else, so the colour bake and
# the skin weights follow the new shape (shapes.py: fn(P, Wd, names, args) -> new P)
import importlib.util
spec = importlib.util.spec_from_file_location('shapes', '/home/claude/ana/shapes.py')
shapes = importlib.util.module_from_spec(spec); spec.loader.exec_module(shapes)
for sh in cfg['shapes']:
    P0 = P.copy(); P = getattr(shapes, sh['fn'])(P, Wd, names, sh)
    print('shape', sh['fn'], 'moved cm max %.1f' % (np.abs(P - P0).max() * 100))
log(model, 'verts', len(P), 'tris', len(IDX) // 3, 'bones', names)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

def img(path, name, colour=True):
    im = bpy.data.images.load(path)
    im.name = name
    if not colour: im.colorspace_settings.name = 'Non-Color'
    return im

alb = img(f'/home/claude/ana/orig/{model}_albedo.png', 'alb')
emi = img(f'/home/claude/ana/orig/{model}_emit.png', 'emi', False)

def make_mesh(name, P, F, UV=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in P], [], [tuple(f) for f in F])
    if UV is not None:
        uvl = me.uv_layers.new(name='UVMap')
        lv = np.zeros(len(me.loops), int); me.loops.foreach_get('vertex_index', lv)
        uv = UV[lv].copy(); uv[:, 1] = 1.0 - uv[:, 1]
        uvl.data.foreach_set('uv', uv.reshape(-1))
    ob = bpy.data.objects.new(name, me)
    sc.collection.objects.link(ob)
    return ob

F = IDX.reshape(-1, 3)
orig = make_mesh('orig', P, F, UV)

# emission material on the original: whatever texture is plugged in gets baked as colour
mat = bpy.data.materials.new('src'); mat.use_nodes = True
nt = mat.node_tree; nt.nodes.clear()
tex = nt.nodes.new('ShaderNodeTexImage'); tex.image = alb; tex.interpolation = 'Cubic'
em = nt.nodes.new('ShaderNodeEmission'); outn = nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(tex.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], outn.inputs[0])
orig.data.materials.append(mat)

def select_only(*obs, active=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = active or obs[-1]

def apply_mods(ob):
    select_only(ob)
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)

# ---- high mesh: remesh to a clean even surface, then round it off ----
hi = orig.copy(); hi.data = orig.data.copy(); hi.name = 'hi'; sc.collection.objects.link(hi)
m = hi.modifiers.new('rm', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = cfg['voxel']; m.adaptivity = 0.0
apply_mods(hi)
log('remeshed', len(hi.data.vertices))

# ---- nearest point on the original: per-bone weights and UV, barycentric ----
bvh = BVHTree.FromPolygons([tuple(p) for p in P], [tuple(f) for f in F])
def sample_orig(pts):
    n = len(pts)
    fi = np.zeros(n, int); loc = np.zeros((n, 3))
    for i, p in enumerate(pts):
        l, _, f, _ = bvh.find_nearest(Vector(p))
        fi[i] = f; loc[i] = l
    tri = F[fi]; pa, pb, pc = P[tri[:, 0]], P[tri[:, 1]], P[tri[:, 2]]
    v0, v1, v2 = pb - pa, pc - pa, loc - pa
    d00 = (v0 * v0).sum(1); d01 = (v0 * v1).sum(1); d11 = (v1 * v1).sum(1)
    d20 = (v2 * v0).sum(1); d21 = (v2 * v1).sum(1)
    den = d00 * d11 - d01 * d01; den[np.abs(den) < 1e-14] = 1e-14
    wb = np.clip((d11 * d20 - d01 * d21) / den, 0, 1); wc = np.clip((d00 * d21 - d01 * d20) / den, 0, 1)
    s_ = wb + wc; over = s_ > 1; wb[over] /= s_[over]; wc[over] /= s_[over]
    wa = 1 - wb - wc
    Wn = Wd[tri[:, 0]] * wa[:, None] + Wd[tri[:, 1]] * wb[:, None] + Wd[tri[:, 2]] * wc[:, None]
    UVn = UV[tri[:, 0]] * wa[:, None] + UV[tri[:, 1]] * wb[:, None] + UV[tri[:, 2]] * wc[:, None]
    return Wn, UVn

def mesh_adj(me):
    import scipy.sparse as sp
    e = np.zeros(len(me.edges) * 2, int); me.edges.foreach_get('vertices', e); e = e.reshape(-1, 2)
    n = len(me.vertices)
    return e, n

HP = np.zeros(len(hi.data.vertices) * 3); hi.data.vertices.foreach_get('co', HP); HP = HP.reshape(-1, 3)
HW, HUV = sample_orig(HP)
head_w = sum(HW[:, names.index(b)] for b in ('head', 'jaw') if b in names)
log('sampled original at', len(HP), 'high verts')


def bone_mask(key_body, key_head, extra_key=None):
    m_ = cfg[key_body] * (1 - head_w) + cfg[key_head] * head_w
    for bname, val in cfg.get(extra_key or '-', {}).items():
        if bname in names:
            w_ = HW[:, names.index(bname)]; m_ = m_ * (1 - w_) + val * w_
    return np.clip(m_, 0, 1)

if cfg.get('round_voxel', 0) > 0:
    # big-scale rounding: a coarse, smoothed, subdivided proxy of the toy is the "rounded" form;
    # each high vertex moves toward it by the region mask (body a lot, face hardly, paws a little)
    pr = orig.copy(); pr.data = orig.data.copy(); pr.name = 'proxy'; sc.collection.objects.link(pr)
    m = pr.modifiers.new('rm', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = cfg['round_voxel']; m.adaptivity = 0.0
    m = pr.modifiers.new('sm', 'SMOOTH'); m.factor = 0.5; m.iterations = cfg.get('round_smooth', 6)
    m = pr.modifiers.new('ss', 'SUBSURF'); m.levels = 2; m.render_levels = 2
    apply_mods(pr)
    pbvh = BVHTree.FromObject(pr, bpy.context.evaluated_depsgraph_get())
    T = np.array([tuple(pbvh.find_nearest(Vector(p))[0]) for p in HP])
    rm = bone_mask('round_body', 'round_head', 'round_bones')
    if cfg.get('keep_low', 0) > 0:
        kl = cfg['keep_low']; ymin = HP[:, 1].min()
        rm = rm * np.clip((HP[:, 1] - ymin - kl * 0.5) / (kl * 0.5), cfg.get('keep_low_min', 0.3), 1)
    X0 = HP + (T - HP) * rm[:, None]
    d = np.linalg.norm(X0 - HP, axis=1)
    log('rounded: moved cm mean %.2f p95 %.2f max %.2f' % (d.mean() * 100, np.percentile(d, 95) * 100, d.max() * 100))
    hi.data.vertices.foreach_set('co', X0.reshape(-1)); hi.data.update()
    bpy.data.objects.remove(pr)
    HPs = X0
else:
    HPs = HP
if cfg['smooth_iter'] > 0:
    # Taubin (shrink-free) smoothing over the high mesh, scaled per vertex by the region mask:
    # rounds off the big flat planes and creases while the face keeps its detail.
    import scipy.sparse as sp
    sm = bone_mask('smooth_body', 'smooth_head', 'smooth_bones')
    if cfg.get('keep_low', 0) > 0:  # paws keep their toes
        kl = cfg['keep_low']; ymin = HP[:, 1].min()
        sm = sm * np.clip((HP[:, 1] - ymin - kl * 0.5) / (kl * 0.5), cfg.get('keep_low_min', 0.3), 1)
    e = np.zeros(len(hi.data.edges) * 2, int); hi.data.edges.foreach_get('vertices', e); e = e.reshape(-1, 2)
    n = len(HP)
    A = sp.coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr()
    deg = np.asarray(A.sum(1)).reshape(-1); deg[deg == 0] = 1
    An = (sp.diags(1 / deg) @ A).tocsr()
    X = HPs.copy(); lam, mu = cfg['smooth_fac'], -(cfg['smooth_fac'] + 0.03)
    w = sm[:, None]
    for it in range(cfg['smooth_iter']):
        X = X + lam * w * (An @ X - X)
        X = X + mu * w * (An @ X - X)
    hi.data.vertices.foreach_set('co', X.reshape(-1)); hi.data.update()
    d = np.linalg.norm(X - HP, axis=1)
    log('taubin moved cm mean %.2f p95 %.2f max %.2f' % (d.mean() * 100, np.percentile(d, 95) * 100, d.max() * 100))
log('smoothed')

# ---- painted facets: even out mid-scale light/dark steps inside each colour region ----
import cv2, scipy.sparse as sp
src_alb = np.array(alb.pixels[:], dtype=np.float32).reshape(alb.size[1], alb.size[0], 4)[::-1, :, :3]  # top-down, linear
blur = cv2.GaussianBlur(src_alb, (0, 0), cfg['defacet_px'])
H_, W_ = blur.shape[:2]
px = np.clip((HUV[:, 0] % 1) * W_, 0, W_ - 1).astype(int); py = np.clip((HUV[:, 1] % 1) * H_, 0, H_ - 1).astype(int)
Cv = blur[py, px]
lab = cv2.cvtColor(np.clip(Cv, 0, 1).reshape(-1, 1, 3) ** (1 / 2.2), cv2.COLOR_RGB2Lab).reshape(-1, 3)
feat = np.stack([lab[:, 1], lab[:, 2], lab[:, 0] * cfg['class_L']], 1).astype(np.float32)
cv2.setRNGSeed(7)
_, lab_k, _ = cv2.kmeans(feat, cfg['classes'], None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 30, 0.5), 3, cv2.KMEANS_PP_CENTERS)
lab_k = lab_k.reshape(-1)
Lv = Cv @ np.array([0.2126, 0.7152, 0.0722])
e, n = mesh_adj(hi.data)
same = lab_k[e[:, 0]] == lab_k[e[:, 1]]
ee = e[same]
A = sp.coo_matrix((np.ones(len(ee) * 2), (np.r_[ee[:, 0], ee[:, 1]], np.r_[ee[:, 1], ee[:, 0]])), shape=(n, n)).tocsr()
deg = np.asarray(A.sum(1)).reshape(-1); deg[deg == 0] = 1
An = sp.diags(1 / deg) @ A
Llow = Lv.copy()
for it in range(cfg['defacet_iter']):
    Llow = 0.5 * Llow + 0.5 * (An @ Llow)
f = bone_mask('defacet_body', 'defacet_head', 'defacet_bones')
target = Llow + (Lv - Llow) * (1 - f)
r = np.clip(target / np.maximum(Lv, 1e-4), 0.55, 1.8)
ca = hi.data.color_attributes.new('r', 'FLOAT_COLOR', 'POINT')
ca.data.foreach_set('color', np.stack([r, r, r, np.ones_like(r)], 1).reshape(-1).astype(np.float32))
log('defacet classes', np.bincount(lab_k).tolist(), 'ratio range', float(r.min()), float(r.max()))
rmat = bpy.data.materials.new('rmat'); rmat.use_nodes = True
rnt = rmat.node_tree; rnt.nodes.clear()
an = rnt.nodes.new('ShaderNodeAttribute'); an.attribute_name = 'r'
rem = rnt.nodes.new('ShaderNodeEmission'); ro = rnt.nodes.new('ShaderNodeOutputMaterial')
rnt.links.new(an.outputs['Color'], rem.inputs[0]); rnt.links.new(rem.outputs[0], ro.inputs[0])
hi.data.materials.clear(); hi.data.materials.append(rmat)

# ---- low mesh: decimate to the budget ----
lo = hi.copy(); lo.data = hi.data.copy(); lo.name = 'lo'; sc.collection.objects.link(lo)
lo.modifiers.clear()
ntri = len(lo.data.polygons) * 2  # remesh gives quads
m = lo.modifiers.new('dc', 'DECIMATE'); m.ratio = min(1.0, cfg['tris'] / max(1, ntri)); m.use_collapse_triangulate = True
apply_mods(lo)
select_only(lo)
# more texture room for the face (and anything else named): unwrap with that region scaled up,
# then put the vertices back, so its UV islands come out bigger
uvb = cfg.get('uv_boost', {'head': 1.8})
if uvb:
    LP0 = np.zeros(len(lo.data.vertices) * 3); lo.data.vertices.foreach_get('co', LP0); LP0 = LP0.reshape(-1, 3)
    LW0, _ = sample_orig(LP0)
    LPb = LP0.copy()
    for bname, f in uvb.items():
        if bname not in names: continue
        w_ = LW0[:, names.index(bname)]
        c_ = (LP0 * w_[:, None]).sum(0) / max(w_.sum(), 1e-9)
        LPb += ((c_ + (LP0 - c_) * f) - LP0) * (w_ ** 2)[:, None]
    lo.data.vertices.foreach_set('co', LPb.reshape(-1)); lo.data.update()
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.quads_convert_to_tris()
bpy.ops.uv.smart_project(angle_limit=math.radians(cfg['uv_angle']), island_margin=0.003, area_weight=0.0, scale_to_bounds=True)
bpy.ops.object.mode_set(mode='OBJECT')
if uvb:
    lo.data.vertices.foreach_set('co', LP0.reshape(-1)); lo.data.update()
bpy.ops.object.shade_smooth()
log('low tris', len(lo.data.polygons))

# ---- bakes (at 2x, then filtered down) ----
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = cfg['samples']
sc.render.bake.use_selected_to_active = True
sc.render.bake.cage_extrusion = cfg['extrude']; sc.render.bake.max_ray_distance = cfg['maxdist']
sc.render.bake.margin = 16
S = cfg['tex'] * cfg['ss']
def bake_target(name):
    im = bpy.data.images.new(name, S, S, alpha=False, float_buffer=True)
    im.colorspace_settings.name = 'Non-Color'
    return im
lmat = bpy.data.materials.new('lo'); lmat.use_nodes = True
lnt = lmat.node_tree
tnode = lnt.nodes.new('ShaderNodeTexImage')
lo.data.materials.clear(); lo.data.materials.append(lmat)
def bake(src_obj, name, kind):
    im = bake_target(name)
    tnode.image = im; lnt.nodes.active = tnode
    select_only(src_obj, lo, active=lo)
    bpy.ops.object.bake(type=kind, normal_space='TANGENT' if kind == 'NORMAL' else 'OBJECT')
    log('baked', name)
    return np.array(im.pixels[:], dtype=np.float32).reshape(S, S, 4)[::-1, :, :3]

from PIL import Image
def down(a):
    return cv2.resize(a, (cfg['tex'], cfg['tex']), interpolation=cv2.INTER_AREA)
def to_srgb8(a):
    a = np.clip(a, 0, 1)
    return (np.where(a <= 0.0031308, a * 12.92, 1.055 * np.power(a, 1 / 2.4) - 0.055) * 255 + 0.5).astype(np.uint8)

B_alb = bake(orig, 'o_alb', 'EMIT')          # linear colour
tex.image = emi
B_emi = bake(orig, 'o_emi', 'EMIT')          # non-colour data read as-is
B_r = bake(hi, 'o_r', 'EMIT')
B_nrm = bake(hi, 'o_nrm', 'NORMAL')
alb_lin = down(B_alb * np.clip(B_r[:, :, :1], 0.55, 1.8))
if cfg.get('sharpen', 0) > 0:
    bl_ = cv2.GaussianBlur(alb_lin, (0, 0), 1.0); alb_lin = alb_lin + (alb_lin - bl_) * cfg['sharpen']
Image.fromarray(to_srgb8(alb_lin)).save(f'{out}/{model}_albedo.png')
Image.fromarray((np.clip(down(B_emi), 0, 1) * 255 + 0.5).astype(np.uint8)).convert('L').save(f'{out}/{model}_emit.png')
Image.fromarray((np.clip(down(B_nrm), 0, 1) * 255 + 0.5).astype(np.uint8)).save(f'{out}/{model}_normal.png')

# ---- skin weights from the original ----
LP = np.zeros(len(lo.data.vertices) * 3); lo.data.vertices.foreach_get('co', LP); LP = LP.reshape(-1, 3)
# weights follow each surface point back to where it sat on the original before rounding:
# nearest high vertex (in its final place) -> the weights it was given on the original surface
from scipy.spatial import cKDTree
HF = np.zeros(len(hi.data.vertices) * 3); hi.data.vertices.foreach_get('co', HF); HF = HF.reshape(-1, 3)
dd, ii = cKDTree(HF).query(LP, k=cfg.get('w_k', 1))
dd = dd.reshape(len(LP), -1); ii = ii.reshape(len(LP), -1)
ww = 1.0 / np.maximum(dd, 1e-6); ww /= ww.sum(1, keepdims=True)
LW = (HW[ii] * ww[:, :, None]).sum(1)
e, n = mesh_adj(lo.data)
A = sp.coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr()
deg = np.asarray(A.sum(1)).reshape(-1); deg[deg == 0] = 1
An = sp.diags(1 / deg) @ A
for it in range(cfg.get('w_smooth', 0)):
    LW = 0.5 * LW + 0.5 * (An @ LW)
LW /= np.maximum(LW.sum(1, keepdims=True), 1e-9)
if cfg.get('w_prune', 0.12) > 0:  # drop thin weight tails so a bone never tugs far-off skin
    LW[LW < cfg.get('w_prune', 0.12)] = 0
    LW /= np.maximum(LW.sum(1, keepdims=True), 1e-9)

# ---- per-loop arrays -> GLB ----
me = lo.data
nl = len(me.loops)
loop_v = np.zeros(nl, int); me.loops.foreach_get('vertex_index', loop_v)
ln = np.zeros(nl * 3); me.corner_normals.foreach_get('vector', ln) if hasattr(me, 'corner_normals') else me.loops.foreach_get('normal', ln)
luv = np.zeros(nl * 2); me.uv_layers.active.data.foreach_get('uv', luv)
ln = ln.reshape(-1, 3); luv = luv.reshape(-1, 2); luv[:, 1] = 1.0 - luv[:, 1]
# Blender polygons -> triangles in loop order (all tris)
tri_loops = np.arange(nl).reshape(-1, 3)
oP = LP[loop_v]; oW = LW[loop_v]
# glbwriter dedupes by position/normal/uv; it takes flat triangle soup in order
order = tri_loops.reshape(-1)
alb_path = f'{out}/{model}_albedo.jpg'
Image.open(f'{out}/{model}_albedo.png').convert('RGB').save(alb_path, quality=92)
info = glbwriter.write(f'{out}/{model}.rigged.glb', model, oP[order], ln[order], luv[order], oW[order], names, parents, pivots, alb_path)
log('wrote', info)
json.dump({'model': model, 'cfg': cfg, 'info': info}, open(f'{out}/{model}.json', 'w'), indent=1)
