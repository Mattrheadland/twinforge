# Turns a TwinForge static GLB (Hunyuan output, no skeleton) into a rigged GLB
# for the Godot sample fight. Same scale, facing and joint pivots as the three.js
# game (src/render3d/models.js autoJoints + src/data/characters.js art.joints),
# but with soft seam weights instead of hard box cuts, and the jaw parented to
# the head. Units: meters (1 rig unit = 1 cm, so a 190-unit toy is 1.9 m).
#
# usage: python3 -I rig_export.py <in.glb> <out.glb> <rig.json> <id>
import json, struct, sys, math
import numpy as np

SRC, OUT, RIG, ID = sys.argv[1:5]
rig = json.load(open(RIG))[ID]
U = 0.01  # rig units -> meters
FALL = rig.get('falloff', 10.0)  # seam blend width, rig units

d = open(SRC, 'rb').read()
jl = struct.unpack('<I', d[12:16])[0]
J = json.loads(d[20:20 + jl])
bin_off = 20 + jl + 8
BIN = d[bin_off:]

def acc(i):
    a = J['accessors'][i]; bv = J['bufferViews'][a['bufferView']]
    n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a['componentType']]
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    item = np.dtype(dt).itemsize * n
    stride = bv.get('byteStride', item)
    if stride == item:
        arr = np.frombuffer(BIN, dt, a['count'] * n, off)
    else:  # interleaved vertex buffer
        raw = np.frombuffer(BIN, np.uint8, stride * (a['count'] - 1) + item, off)
        rows = np.lib.stride_tricks.as_strided(raw, (a['count'], item), (stride, 1))
        arr = np.ascontiguousarray(rows).view(dt).reshape(-1)
    return arr.reshape(-1, n) if n > 1 else arr

prim = J['meshes'][0]['primitives'][0]
P = acc(prim['attributes']['POSITION']).astype(np.float64)
N = acc(prim['attributes']['NORMAL']).astype(np.float64)
UV = acc(prim['attributes']['TEXCOORD_0']).astype(np.float32)
IDX = acc(prim['indices']).astype(np.uint32)
img_bv = J['bufferViews'][J['images'][0]['bufferView']]
IMG = BIN[img_bv.get('byteOffset', 0): img_bv.get('byteOffset', 0) + img_bv['byteLength']]

def quat_m(q):
    x, y, z, w = q
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                     [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                     [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])

node = J['nodes'][0]
R = quat_m(node.get('rotation', [0, 0, 0, 1]))
a = math.pi / 2 + rig.get('yaw', 0.0)  # glTF faces +z; toys face +x
Ry = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
M = Ry @ R
P = P @ M.T
N = N @ M.T
mn, mx = P.min(0), P.max(0)
H = rig.get('height', 190.0)
s = H / (mx[1] - mn[1])
c = (mn + mx) / 2
P = (P - np.array([c[0], mn[1], c[2]])) * s  # rig units, feet y=0, centred x/z
N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12

# ---- bones: body, then joints (jaw under head) ----
joints = rig['joints']
names = ['body']; parents = [-1]; pivots = [np.zeros(3)]
bone_of = {}
for k in ['head', 'jaw', 'armF', 'armB', 'tail']:
    if k not in joints: continue
    bname = {'head': 'head', 'jaw': 'jaw', 'armF': 'arm_front', 'armB': 'arm_back', 'tail': 'tail'}[k]
    par = bone_of['head'] if k == 'jaw' and 'head' in bone_of else 0
    bone_of[k] = len(names)
    names.append(bname); parents.append(par); pivots.append(np.array(joints[k]['pivot'], float))

# ---- soft weights: inside a joint box = 1, fading over FALL units outside ----
nv = len(P)
W = np.zeros((nv, len(names)))
claimed = np.zeros(nv)
for k in ['jaw', 'head', 'armF', 'armB', 'tail']:  # jaw first: it sits inside the head box
    if k not in joints: continue
    lo, hi = np.array(joints[k]['box'][0], float), np.array(joints[k]['box'][1], float)
    dvec = np.maximum(np.maximum(lo - P, P - hi), 0)
    dist = np.linalg.norm(dvec, axis=1)
    w = np.clip(1 - dist / FALL, 0, 1)
    w = w * w * (3 - 2 * w)  # smoothstep
    w = np.minimum(w, 1 - claimed)
    bi = bone_of[k]
    if k == 'jaw':  # whatever the jaw doesn't own of the head box goes to the head, not the body
        pass
    W[:, bi] += w
    claimed += w
W[:, 0] = 1 - claimed
# keep top 4 influences (pad to 4 columns for rigs with fewer bones)
if W.shape[1] < 4:
    W = np.hstack([W, np.zeros((nv, 4 - W.shape[1]))])
order = np.argsort(-W, axis=1)[:, :4]
J4 = np.where(order < len(names), order, 0).astype(np.uint16)
W4 = np.take_along_axis(W, order, 1)
W4 /= W4.sum(1, keepdims=True)

# ---- write GLB ----
Pm = (P * U).astype(np.float32)
Nm = N.astype(np.float32)
world = [p * U for p in pivots]
local = []
for i, p in enumerate(world):
    local.append(p - world[parents[i]] if parents[i] >= 0 else p)
ibm = []
for p in world:
    m = np.eye(4, dtype=np.float32); m[:3, 3] = -p
    ibm.append(m.T.reshape(-1))  # column-major
IBM = np.concatenate(ibm).astype(np.float32)

blobs = []; views = []; accs = []
def add(arr, target=None, ctype=5126, typ='VEC3', mm=False):
    b = arr.tobytes()
    off = sum(len(x) for x in blobs)
    pad = (-len(b)) % 4
    blobs.append(b + b'\0' * pad)
    v = {'buffer': 0, 'byteOffset': off, 'byteLength': len(b)}
    if target: v['target'] = target
    views.append(v)
    cnt = arr.shape[0] if typ != 'MAT4' else arr.size // 16
    a = {'bufferView': len(views) - 1, 'componentType': ctype, 'count': cnt, 'type': typ}
    if mm: a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
    accs.append(a)
    return len(accs) - 1

aP = add(Pm, 34962, mm=True); aN = add(Nm, 34962); aUV = add(UV, 34962, typ='VEC2')
aJ = add(J4, 34962, 5123, 'VEC4'); aW = add(W4.astype(np.float32), 34962, typ='VEC4')
aI = add(IDX, 34963, 5125, 'SCALAR'); aIBM = add(IBM, None, typ='MAT4')
imgoff = sum(len(x) for x in blobs)
blobs.append(IMG + b'\0' * ((-len(IMG)) % 4)); views.append({'buffer': 0, 'byteOffset': imgoff, 'byteLength': len(IMG)})
img_view = len(views) - 1

nodes = []
# node 0: mesh, nodes 1..: bones, last: root
for i, nm in enumerate(names):
    ch = [1 + j for j, p in enumerate(parents) if p == i]
    n = {'name': nm, 'translation': local[i].tolist()}
    if ch: n['children'] = ch
    nodes.append(n)
mesh_node = {'name': ID, 'mesh': 0, 'skin': 0}
nodes = [mesh_node] + nodes
nodes.append({'name': ID + '_rig', 'children': [0, 1]})
gl = {
    'asset': {'version': '2.0', 'generator': 'twinforge rig_export.py'},
    'scene': 0, 'scenes': [{'nodes': [len(nodes) - 1]}], 'nodes': nodes,
    'meshes': [{'name': ID, 'primitives': [{'attributes': {'POSITION': aP, 'NORMAL': aN, 'TEXCOORD_0': aUV, 'JOINTS_0': aJ, 'WEIGHTS_0': aW}, 'indices': aI, 'material': 0}]}],
    'skins': [{'joints': list(range(1, 1 + len(names))), 'inverseBindMatrices': aIBM, 'skeleton': 1}],
    'materials': [{'name': ID + '_paint', 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0.0, 'roughnessFactor': 0.6}}],
    'textures': [{'source': 0, 'sampler': 0}], 'samplers': [{'magFilter': 9729, 'minFilter': 9987}],
    'images': [{'name': ID + '_albedo', 'mimeType': 'image/jpeg', 'bufferView': img_view}],
    'accessors': accs, 'bufferViews': views,
    'buffers': [{'byteLength': sum(len(x) for x in blobs)}],
}
js = json.dumps(gl, separators=(',', ':')).encode()
js += b' ' * ((-len(js)) % 4)
bn = b''.join(blobs)
out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bn))
out += struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(bn), 0x004E4942) + bn
open(OUT, 'wb').write(out)
share = {names[i]: int((W[:, i] > 0.5).sum()) for i in range(len(names))}  # noqa
print(ID, 'verts', nv, 'tris', len(IDX) // 3, 'height_m', round(float(Pm[:, 1].max()), 3), 'bones', names, 'verts per bone', share)
