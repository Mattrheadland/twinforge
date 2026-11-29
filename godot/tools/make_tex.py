# Makes the three texture maps the Godot toy shader (shaders/toy.gdshader) reads,
# from the paint texture embedded in a TwinForge GLB (the static Hunyuan GLB or
# the rigged one from rig_export.py; both carry the same JPEG):
#   tex/<id>_albedo.png  the embedded JPEG decoded to RGB, unchanged
#   tex/<id>_normal.png  a detail normal map: greyscale of the albedo, Gaussian
#                        blur 1.5 px, central differences (mirrored at the edges),
#                        n = normalize(-4.4 dx, -4.4 dy, 1), stored as floor((n/2+0.5)*255)
#   tex/<id>_emit.png    greyscale glow mask for emit_tex. 'none' = all black (the
#                        default: a toy only glows where it was designed to);
#                        'ember' = bright warm paint (smoothstep(0.5, 0.85, R) *
#                        smoothstep(0.4, 0.7, R - B)), blurred 1.25 px
# Reproduces the battle-rex and spooky-tree maps: albedo and normal bit-exact,
# emit within a mean of 0.3/255.
#
# usage: python3 -I make_tex.py <in.glb> <tex_dir> <id> [--emit none|ember]
import io, json, os, struct, sys
import numpy as np
from PIL import Image, ImageFilter

EMIT = {'spooky-tree': 'ember'}  # per-toy default; everything else: 'none'
NORMAL_K = 4.4
NORMAL_BLUR = 1.5
EMIT_BLUR = 1.25


def glb_image(path):
    d = open(path, 'rb').read()
    jl = struct.unpack('<I', d[12:16])[0]
    J = json.loads(d[20:20 + jl])
    BIN = d[20 + jl + 8:]
    bv = J['bufferViews'][J['images'][0]['bufferView']]
    off = bv.get('byteOffset', 0)
    return Image.open(io.BytesIO(BIN[off:off + bv['byteLength']])).convert('RGB')


def normal_map(alb):
    h = np.asarray(alb.convert('L').filter(ImageFilter.GaussianBlur(NORMAL_BLUR))).astype(np.float64) / 255
    H = np.pad(h, 1, mode='reflect')
    dx = (H[1:-1, 2:] - H[1:-1, :-2]) / 2
    dy = (H[2:, 1:-1] - H[:-2, 1:-1]) / 2
    n = np.stack([-NORMAL_K * dx, -NORMAL_K * dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return Image.fromarray(np.clip(np.floor((n * 0.5 + 0.5) * 255), 0, 255).astype(np.uint8), 'RGB')


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def emit_map(alb, mode):
    if mode == 'none':
        return Image.new('L', alb.size, 0)
    if mode != 'ember':
        raise SystemExit('unknown --emit mode: %s' % mode)
    A = np.asarray(alb).astype(np.float64) / 255
    r, b = A[..., 0], A[..., 2]
    m = smoothstep(0.5, 0.85, r) * smoothstep(0.4, 0.7, r - b)
    return Image.fromarray(np.round(m * 255).astype(np.uint8), 'L').filter(ImageFilter.GaussianBlur(EMIT_BLUR))


def main(argv):
    if len(argv) < 3:
        raise SystemExit(__doc__ or 'usage: make_tex.py <in.glb> <tex_dir> <id> [--emit none|ember]')
    src, out_dir, tid = argv[:3]
    mode = EMIT.get(tid, 'none')
    if '--emit' in argv:
        mode = argv[argv.index('--emit') + 1]
    alb = glb_image(src)
    os.makedirs(out_dir, exist_ok=True)
    alb.save(os.path.join(out_dir, tid + '_albedo.png'))
    normal_map(alb).save(os.path.join(out_dir, tid + '_normal.png'))
    em = emit_map(alb, mode)
    em.save(os.path.join(out_dir, tid + '_emit.png'))
    print(tid, alb.size, 'emit', mode, 'emit coverage', round(float((np.asarray(em) > 127).mean()), 4))


if __name__ == '__main__':
    main(sys.argv[1:])
