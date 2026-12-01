# Re-draws the jaw's skin weights on a rigged toy GLB so only the lower jaw
# swings when the mouth opens. Nothing else changes: same mesh, UVs, textures,
# bones and pivots; only JOINTS_0 / WEIGHTS_0 are rewritten (same sizes, so the
# file layout stays the same).
#
# Why: the old jaw weights came from a box around the mouth. On Battle Rex that
# box took the upper teeth and the bottom half of the snout too, and leaked
# onto the throat and the near hand, so opening the mouth bent the snout and
# dragged the teeth and skin around ("smudges", "distorted").
#
# The new map, in the toy's side view (x forward, y up, metres, rest pose):
# - a gap line runs from behind the hinge forward along the open mouth;
#   above it is head, below it is jaw
# - the hand-off across the gap is soft near the hinge (cheek skin bends) and
#   tight at the front (teeth stay rigid)
# - the jaw fades out behind the hinge and below a throat line, so neck, chest
#   and hands never follow the mouth (toys whose old map had a good lower edge
#   leave out "throat" and only lose the jaw above the gap)
#
# usage: python3 -I jaw_fix.py <in.glb> <out.glb> <model>   (settings in jaw_cfg.json)
import json, struct, sys, os
import numpy as np

SRC, OUT, MODEL = sys.argv[1:4]
cfg = json.load(open(os.environ.get('JAW_CFG') or os.path.join(os.path.dirname(os.path.abspath(__file__)), 'jaw_cfg.json')))[MODEL]

d = bytearray(open(SRC, 'rb').read())
jl = struct.unpack('<I', d[12:16])[0]
J = json.loads(bytes(d[20:20 + jl]))
B0 = 20 + jl + 8  # start of the BIN chunk's data

def view(i, n, dt):
    a = J['accessors'][i]; bv = J['bufferViews'][a['bufferView']]
    item = np.dtype(dt).itemsize * n
    assert bv.get('byteStride', item) == item, 'interleaved buffers not handled'
    off = B0 + bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    return off, np.frombuffer(bytes(d[off:off + a['count'] * item]), dt).reshape(-1, n).copy()

prim = J['meshes'][0]['primitives'][0]['attributes']
_, P = view(prim['POSITION'], 3, np.float32)
assert J['accessors'][prim['JOINTS_0']]['componentType'] == 5123
assert J['accessors'][prim['WEIGHTS_0']]['componentType'] == 5126
offJ, J4 = view(prim['JOINTS_0'], 4, np.uint16)
offW, W4 = view(prim['WEIGHTS_0'], 4, np.float32)
names = [J['nodes'][j]['name'] for j in J['skins'][0]['joints']]
jaw, head = names.index('jaw'), names.index('head')
nb = len(names)

# dense weights
W = np.zeros((len(P), nb))
for k in range(4):
    np.add.at(W, (np.arange(len(P)), J4[:, k]), W4[:, k])
old_jaw = W[:, jaw].copy()

def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)

x, y, z = P[:, 0], P[:, 1], P[:, 2]
gx, gy = np.array(cfg['gap'], float).T
s = y - np.interp(x, gx, gy)                                # + above the gap (head), - below (jaw)
bx, bw = np.array(cfg['blend'], float).T
w = np.interp(x, bx, bw)                                    # half-width of the hand-off
if 'side_z' in cfg:
    # the face's sides (cheeks under the eyes) aren't the mouth seam: there the
    # hand-off sits a little lower and spreads over a tall band, so the cheek
    # bends evenly as the jaw drops instead of one row of skin tearing
    side = ss(cfg['side_z'][0], cfg['side_z'][1], np.abs(z))
    if 'side_x' in cfg:
        # only behind the mouth corner: in front of it the jaw stays rigid
        side = side * ss(cfg['side_x'][1], cfg['side_x'][0], x)
    s = s + cfg.get('side_drop', 0.0) * side
    w = w + (cfg['side_blend'] - w) * side
below_gap = ss(w, -w, s)
if 'throat' in cfg:
    tx, ty = np.array(cfg['throat'], float).T
    t = y - np.interp(x, tx, ty)
    above_throat = ss(-cfg['throat_soft'], cfg['throat_soft'], t)
    fx0, fx1 = cfg['fade_x']
    in_front = ss(fx0, fx1, x)
    in_width = ss(cfg['zmax'] + 0.03, cfg['zmax'], np.abs(z))
    new_jaw = below_gap * above_throat * in_front * in_width
else:
    # the old map's lower and back edges were fine: only take the jaw off
    # whatever sits above the gap (the upper lip)
    new_jaw = old_jaw * below_gap

# give back what the jaw no longer holds: to the vertex's other bones in their
# old proportions, or to the head where the jaw held it all; verts the new map
# gives to the jaw take it from their other bones the same way
rest = W.copy(); rest[:, jaw] = 0
rs = rest.sum(1, keepdims=True)
fallback = np.zeros(nb); fallback[head] = 1
rest = np.where(rs > 1e-6, rest / np.maximum(rs, 1e-6), fallback)
W = rest * (1 - new_jaw)[:, None]
W[:, jaw] = new_jaw

# back to four influences
order = np.argsort(-W, axis=1)[:, :4]
J4n = order.astype(np.uint16)
W4n = np.take_along_axis(W, order, 1)
W4n /= W4n.sum(1, keepdims=True)
J4n[W4n == 0] = 0
d[offJ:offJ + J4n.nbytes] = J4n.tobytes()
d[offW:offW + W4n.astype(np.float32).nbytes] = W4n.astype(np.float32).tobytes()
open(OUT, 'wb').write(d)

moved = np.abs(new_jaw - old_jaw) > 0.02
print(MODEL, 'verts', len(P), 'jaw >0.5 before', int((old_jaw > 0.5).sum()), 'after', int((new_jaw > 0.5).sum()),
      'changed', int(moved.sum()))
