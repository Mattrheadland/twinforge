"""Procedural, tileable PBR textures for the party board (free, no downloads).
Each material writes <name>_a.png (RGB detail colour around mid-grey, A = roughness)
and <name>_n.png (tangent-space normal, RGB). The board shader multiplies the detail
colour by the world palette tint, so one texture serves several worlds.
Run: python3 tools/gen_tex.py assets/tex [size]"""
import sys, os
import numpy as np
from PIL import Image

N = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/tex"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N   # 0..1, tileable domain

def fnoise(scale, aniso=(1.0, 1.0), power=2.0, seed=None):
    """Tileable fractal noise from filtered white noise. scale ~ feature count across."""
    r = np.random.default_rng(seed) if seed is not None else rng
    w = r.standard_normal((N, N)).astype(np.float32)
    fx = np.fft.fftfreq(N)[None, :] * N / aniso[0]
    fy = np.fft.fftfreq(N)[:, None] * N / aniso[1]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    filt = 1.0 / (1.0 + (f / scale) ** power) / np.maximum(f, 1.0) ** 0.6
    out = np.real(np.fft.ifft2(np.fft.fft2(w) * filt))
    out -= out.min(); out /= out.max()
    return out.astype(np.float32)

def voronoi(cells, seed=1, jitter=0.85):
    """Tileable F1, F2 distances and cell id for `cells` x `cells` jittered points."""
    r = np.random.default_rng(seed)
    pts = (np.stack(np.mgrid[0:cells, 0:cells][::-1], -1) + 0.5 + (r.random((cells, cells, 2)) - 0.5) * jitter) / cells
    ids = r.random((cells, cells)).astype(np.float32)
    cx = np.floor(xx * cells).astype(int); cy = np.floor(yy * cells).astype(int)
    f1 = np.full((N, N), 9.0, np.float32); f2 = f1.copy(); cid = np.zeros((N, N), np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            gx = (cx + dx) % cells; gy = (cy + dy) % cells
            p = pts[gy, gx]
            ox = (cx + dx - gx) / cells; oy = (cy + dy - gy) / cells
            ddx = xx - (p[..., 0] + ox); ddy = yy - (p[..., 1] + oy)
            d = np.sqrt(ddx * ddx + ddy * ddy) * cells
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            cid = np.where(closer, ids[gy, gx], cid)
            f1 = np.where(closer, d, f1)
    return f1, f2, cid

def normal_from_height(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * N
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * N
    nx = -gx * strength / N * 64; ny = gy * strength / N * 64  # +Y up in GL convention
    nz = np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([nx / l, ny / l, nz / l], -1)

def save(name, col, rough, h, strength):
    col = np.clip(col, 0, 1)
    a = np.concatenate([col, np.clip(rough, 0, 1)[..., None]], -1)
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{OUT}/{name}_a.png", optimize=True)
    n = normal_from_height(h, strength)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), "RGB").save(f"{OUT}/{name}_n.png", optimize=True)
    print(name, "mean", float(col.mean()))

def grey(v, tint=(1, 1, 1)):
    return np.stack([v * tint[0], v * tint[1], v * tint[2]], -1)

def mid(v, lo=0.38, hi=0.62):
    return lo + (hi - lo) * v

# 1. Floor planks: 4 boards across a tile (tile = 3.6 m, boards 0.9 m), grain along X.
def planks():
    board = np.floor(yy * 4).astype(int)
    tone = np.random.default_rng(3).random(8)[board]
    shift = np.random.default_rng(4).random(8)[board]
    grain = fnoise(90, aniso=(10.0, 0.6), seed=11)
    soft = fnoise(30, aniso=(6.0, 0.8), seed=12)
    rings = np.sin((yy * 4 % 1.0) * 13 + grain * 4 + soft * 6 + shift * 30) * 0.5 + 0.5
    knots_f1, _, kid = voronoi(5, seed=5, jitter=1.0)
    knot = np.exp(-(knots_f1 * 7) ** 2) * (kid > 0.72)
    v = 0.5 + 0.14 * (tone - 0.5) + 0.07 * (rings - 0.5) + 0.05 * (grain - 0.5) + 0.06 * (soft - 0.5) - 0.12 * knot
    # end joints: each board row has one butt joint at a random x
    joint_x = (np.random.default_rng(8).random(8)[board] + 0.0)
    jd = np.abs(((xx - joint_x + 0.5) % 1.0) - 0.5)
    gap = np.minimum(np.abs((yy * 4) % 1.0 - 0.0), np.abs((yy * 4) % 1.0 - 1.0)) / 4
    seam = np.clip(1 - gap * N / 3.0, 0, 1)
    jseam = np.clip(1 - jd * N / 2.5, 0, 1)
    s = np.maximum(seam, jseam)
    v = v * (1 - 0.55 * s)
    h = 0.6 + 0.05 * rings + 0.04 * grain - 0.6 * s - 0.1 * knot
    rough = 0.42 + 0.15 * grain + 0.3 * s
    save("planks", grey(v, (1.0, 0.98, 0.95)), rough, h, 2.5)

# 2. Rug fabric: tight weave plus soft fuzz (tile 0.6 m).
def fabric():
    k = 96
    wx = np.sin(xx * np.pi * 2 * k) * 0.5 + 0.5
    wy = np.sin(yy * np.pi * 2 * k) * 0.5 + 0.5
    over = (np.floor(xx * k) + np.floor(yy * k)) % 2
    weave = np.where(over > 0, wx ** 0.7, wy ** 0.7)
    fuzz = fnoise(160, seed=21)
    blot = fnoise(5, seed=22)
    v = 0.5 + 0.12 * (weave - 0.5) + 0.1 * (fuzz - 0.5) + 0.07 * (blot - 0.5)
    h = 0.5 * weave + 0.3 * fuzz
    save("fabric", grey(v), 0.88 + 0.08 * fuzz, h, 1.6)

# 3. Grass: clumpy blades with a hint of yellow-green variation (tile 2 m).
def grass():
    blades = fnoise(260, aniso=(1.0, 3.0), seed=31)
    clump = fnoise(12, seed=32)
    clump2 = fnoise(40, seed=33)
    v = 0.5 + 0.22 * (blades - 0.5) + 0.12 * (clump - 0.5) + 0.06 * (clump2 - 0.5)
    hue = fnoise(6, seed=34)
    col = np.stack([v * (0.95 + 0.12 * hue), v * (1.03 - 0.03 * hue), v * (0.95 - 0.06 * hue)], -1)
    h = blades * 0.7 + clump * 0.3
    save("grass", col, 0.8 + 0.1 * blades, h, 2.2)

# 4. Sand: fine grains and wind ripples (tile 3 m).
def sand():
    grains = fnoise(400, seed=41)
    warp = fnoise(5, seed=42)
    ripple = np.sin((yy + 0.08 * np.sin(xx * np.pi * 2 * 2) + warp * 0.15) * np.pi * 2 * 14) * 0.5 + 0.5
    patch = fnoise(6, seed=43)
    v = 0.5 + 0.1 * (grains - 0.5) + 0.06 * (ripple - 0.5) + 0.08 * (patch - 0.5)
    h = 0.35 * ripple + 0.4 * grains + 0.2 * patch
    save("sand", grey(v, (1.0, 0.99, 0.96)), 0.9 - 0.05 * grains, h, 1.2)

# 5. Rock: layered strata, cracks and chips (tile 3 m, used triplanar on cliffs).
def rock():
    f1, f2, cid = voronoi(6, seed=51, jitter=1.0)
    crack = np.clip((f2 - f1) * 4, 0, 1) ** 0.7
    big = fnoise(8, seed=52)
    mid = fnoise(24, seed=54)
    fine = fnoise(120, seed=53)
    strata = np.sin((yy + big * 0.12 + mid * 0.04) * np.pi * 2 * 6) * 0.5 + 0.5
    ledge = np.clip((strata - 0.5) * 3.0, 0, 1)
    v = 0.5 + 0.13 * (big - 0.5) + 0.08 * (mid - 0.5) + 0.06 * (fine - 0.5) + 0.1 * (strata - 0.5) + 0.06 * (cid - 0.5)
    v = v * (0.72 + 0.28 * crack)
    h = 0.4 * big + 0.2 * mid + 0.12 * fine + 0.25 * ledge + 0.25 * crack
    save("rock", grey(v), 0.75 + 0.15 * fine, h, 3.0)

# 6. Cobbles: rounded stones with mortar (tile 2 m).
def cobble():
    f1, f2, cid = voronoi(9, seed=61, jitter=0.7)
    edge = np.clip((f2 - f1) * 3.2, 0, 1)
    dome = np.sqrt(np.clip(edge, 0, 1))
    fine = fnoise(140, seed=62)
    v = (0.5 + 0.18 * (cid - 0.5) + 0.07 * (fine - 0.5)) * (0.45 + 0.55 * np.clip(edge * 3, 0, 1))
    h = dome * 0.85 + 0.1 * fine
    save("cobble", grey(v), 0.62 + 0.25 * (1 - edge) + 0.1 * fine, h, 3.4)

# 7. Mud / dirt with pebbles (tile 2.5 m).
def mud():
    base = fnoise(10, seed=71)
    fine = fnoise(200, seed=72)
    f1, f2, cid = voronoi(22, seed=73, jitter=1.0)
    peb = np.clip(1 - f1 * 3.0, 0, 1) * (cid > 0.6)
    wet = fnoise(4, seed=74)
    v = 0.5 + 0.12 * (base - 0.5) + 0.08 * (fine - 0.5) + 0.15 * peb - 0.08 * (wet > 0.6)
    h = 0.5 * base + 0.2 * fine + 0.5 * peb
    rough = 0.85 - 0.45 * np.clip((wet - 0.55) * 6, 0, 1)
    save("mud", grey(v), rough, h, 2.0)

# 8. Moss / forest floor: soft clumps with tiny leaves (tile 2 m).
def moss():
    a = fnoise(30, seed=81); b = fnoise(220, seed=82)
    f1, _, cid = voronoi(16, seed=83, jitter=1.0)
    leaf = np.clip(1 - f1 * 2.2, 0, 1) * (cid > 0.7)
    v = 0.5 + 0.14 * (a - 0.5) + 0.12 * (b - 0.5) + 0.1 * leaf
    h = 0.55 * a + 0.3 * b + 0.3 * leaf
    save("moss", grey(v), 0.9 + 0.0 * a, h, 2.0)

# 9. Water: tileable ripple normals (two scrolling copies in the shader) and a foam
#    mask (R = foam clumps, G = fine bubbles, B = caustic web) at 512 px.
def water():
    h = 0.6 * fnoise(10, aniso=(1.0, 0.7), seed=91) + 0.3 * fnoise(28, seed=92) + 0.12 * fnoise(80, seed=93)
    n = normal_from_height(h, 0.9)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), "RGB").save(f"{OUT}/water_n.png", optimize=True)
    clump = np.clip((fnoise(12, seed=94) - 0.45) * 3.0, 0, 1)
    f1, f2, _ = voronoi(18, seed=95, jitter=1.0)
    bub = np.clip(1 - f1 * 3.0, 0, 1) ** 2
    c1, c2, _ = voronoi(7, seed=96, jitter=1.0)
    web = np.clip(1 - (c2 - c1) * 6.0, 0, 1) ** 2.5
    m = np.stack([clump, bub, web], -1)
    Image.fromarray((m * 255 + 0.5).astype(np.uint8), "RGB").save(f"{OUT}/water_m.png", optimize=True)

if len(sys.argv) > 3 and sys.argv[3] == "water":
    water()
else:
    for fn in (planks, fabric, grass, sand, rock, cobble, mud, moss, water):
        fn()
