"""Tileable surface-detail textures for the board minions (free, no downloads).
Each kind writes board/minion_tex/<kind>.png, 256 x 256, RGBA:
  R = body surface height (0..1), G = body colour variation (0.5 = no change),
  B = a fine generic "painted toy" height for the other parts, A = its colour variation.
board/minion_skin.gdshader samples it three ways (triplanar, in the part's own space),
uses R/G on the surfaces painted the minion's main colour and B/A everywhere else,
and turns the height into a bump with screen-space derivatives (no UVs or tangents needed).
Image rows run along the figure's height, so streaks drawn along rows run up and down.
Run from godot/: python3 board/tools/gen_minion_tex.py"""
import os
import numpy as np
from PIL import Image

N = 256
OUT = os.path.join(os.path.dirname(__file__), "..", "minion_tex")
os.makedirs(OUT, exist_ok=True)
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N


def norm(a):
    a = a - a.min()
    return (a / max(a.max(), 1e-6)).astype(np.float32)


def fnoise(scale, aniso=(1.0, 1.0), power=2.0, seed=0):
    """Tileable fractal noise; scale ~ features across, aniso stretches (x, y)."""
    w = np.random.default_rng(seed).standard_normal((N, N)).astype(np.float32)
    fx = np.fft.fftfreq(N)[None, :] * N * aniso[0]
    fy = np.fft.fftfreq(N)[:, None] * N * aniso[1]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    filt = 1.0 / (1.0 + (f / scale) ** power) / np.maximum(f, 1.0) ** 0.5
    return norm(np.real(np.fft.ifft2(np.fft.fft2(w) * filt)))


def voronoi(cells, seed=1, jitter=0.8, sy=1.0):
    """Tileable F1, F2 and a per-cell random value. sy > 1 squashes cells to be tall."""
    r = np.random.default_rng(seed)
    cy_n = max(1, int(round(cells / sy)))
    pts = np.zeros((cy_n, cells, 2), np.float32)
    pts[..., 0] = (np.arange(cells)[None, :] + 0.5 + (r.random((cy_n, cells)) - 0.5) * jitter) / cells
    pts[..., 1] = (np.arange(cy_n)[:, None] + 0.5 + (r.random((cy_n, cells)) - 0.5) * jitter) / cy_n
    # offset every other row by half a cell, like scales or cobbles
    pts[1::2, :, 0] += 0.5 / cells
    ids = r.random((cy_n, cells)).astype(np.float32)
    cx = np.floor(xx * cells).astype(int)
    cy = np.floor(yy * cy_n).astype(int)
    f1 = np.full((N, N), 9.0, np.float32)
    f2 = f1.copy()
    cid = np.zeros((N, N), np.float32)
    for dy in (-1, 0, 1):
        for dx in (-2, -1, 0, 1, 2):
            gx = (cx + dx) % cells
            gy = (cy + dy) % cy_n
            px = pts[gy, gx, 0] + (cx + dx - gx) / cells
            py = pts[gy, gx, 1] + (cy + dy - gy) / cy_n
            d = np.sqrt(((xx - px) * cells) ** 2 + ((yy - py) * cy_n) ** 2)
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            cid = np.where(closer, ids[gy, gx], cid)
            f1 = np.where(closer, d, f1)
    return f1, f2, cid


def paint_layer(seed):
    """Fine orange-peel plastic with faint brush streaks: for helmets, bellies, trims."""
    peel = fnoise(40, seed=seed)
    streak = fnoise(26, aniso=(0.15, 1.0), seed=seed + 1)
    h = norm(peel * 0.7 + streak * 0.3)
    cv = 0.5 + (fnoise(6, seed=seed + 2) - 0.5) * 0.18 + (streak - 0.5) * 0.08
    return h, cv


def tin():
    # painted tin: smooth, with a faint brushed grain, a few broad shallow dents and soft print mottling
    brush = fnoise(90, aniso=(0.04, 1.0), seed=11)
    f1, f2, cid = voronoi(4, seed=12)
    dent = np.where(cid > 0.7, np.clip(1.0 - f1 / 0.6, 0, 1) ** 1.5, 0.0)
    h = norm(0.35 * brush - 0.65 * dent + 0.2 * fnoise(5, seed=14))
    cv = 0.5 + (brush - 0.5) * 0.08 - dent * 0.12 + (fnoise(3, seed=15) - 0.5) * 0.14
    return h, cv


def bark():
    # stump bark: deep vertical furrows broken into tall plates, fine grain on top
    f1, f2, cid = voronoi(5, seed=21, sy=3.2, jitter=0.9)
    plate = np.clip((f2 - f1) / 0.35, 0, 1) ** 0.6
    grain = fnoise(50, aniso=(1.0, 0.07), seed=22)
    h = norm(0.75 * plate + 0.25 * grain + (cid - 0.5) * 0.1)
    cv = 0.5 + (plate - 0.6) * 0.42 + (grain - 0.5) * 0.12 + (cid - 0.5) * 0.12
    return h, cv


def scales():
    # overlapping scales: each cell domes up, seams sink and darken
    f1, f2, cid = voronoi(9, seed=31, jitter=0.35)
    dome = np.clip(1.0 - f1 / 0.62, 0, 1) ** 0.7
    seam = np.clip((f2 - f1) / 0.16, 0, 1)
    h = norm(dome * seam + 0.06 * fnoise(40, seed=32))
    cv = 0.5 + (seam - 0.7) * 0.3 + (cid - 0.5) * 0.1 + (dome - 0.5) * 0.1
    return h, cv


def fur():
    # soft fur: fine strands running down the body in loose clumps
    strand = fnoise(70, aniso=(1.0, 0.08), seed=41)
    clump = fnoise(9, aniso=(1.0, 0.35), seed=42)
    h = norm(0.65 * strand + 0.35 * clump)
    cv = 0.5 + (strand - 0.5) * 0.3 + (clump - 0.5) * 0.18
    return h, cv


def pebble():
    # frog skin: little pebbly bumps and soft darker spots
    f1, f2, cid = voronoi(14, seed=51, jitter=0.9)
    bump = np.clip(1.0 - f1 / 0.55, 0, 1) ** 1.4
    spots = np.clip((fnoise(5, seed=52) - 0.62) / 0.12, 0, 1)
    h = norm(bump + 0.15 * fnoise(30, seed=53))
    cv = 0.5 + (bump - 0.4) * 0.14 - spots * 0.24
    return h, cv


def shell():
    # crab shell: hard and slightly glossy, with small pits and a few ridges
    f1, f2, cid = voronoi(11, seed=61, jitter=0.9)
    pit = np.where(cid > 0.62, np.clip(1.0 - f1 / 0.26, 0, 1) ** 2, 0.0)
    ridge = fnoise(7, aniso=(0.3, 1.0), seed=62)
    h = norm(0.4 * ridge - pit + 0.1 * fnoise(40, seed=63))
    cv = 0.5 - pit * 0.3 + (ridge - 0.5) * 0.14 + (fnoise(4, seed=64) - 0.5) * 0.12
    return h, cv


def velvet():
    # shadow imp: soft velvety nap with smoky mottling
    nap = fnoise(80, seed=71)
    smoke = fnoise(5, aniso=(1.0, 0.6), seed=72)
    h = norm(0.5 * nap + 0.5 * smoke)
    cv = 0.5 + (smoke - 0.5) * 0.36 + (nap - 0.5) * 0.08
    return h, cv


KINDS = {"tin": tin, "bark": bark, "scales": scales, "fur": fur, "pebble": pebble, "shell": shell, "velvet": velvet}

for i, (name, fn) in enumerate(KINDS.items()):
    h, cv = fn()
    ph, pcv = paint_layer(100 + i * 7)
    rgba = np.stack([h, np.clip(cv, 0, 1), ph, np.clip(pcv, 0, 1)], -1)
    Image.fromarray((rgba * 255.0 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"))
    print("wrote", name)
