"""Procedural prop models for the party board, built headless with Blender's bpy.

Run:  python3 tools/props/build_props.py                 (all props)
      python3 tools/props/build_props.py tree_oak rock_a  (only some)

Writes assets/props/<name>.glb. Each GLB holds object <name> (painted) and, when the
prop has glowing parts, <name>_glow. Colours live only in COLOR_0 as sRGB values with
the tint mask in alpha (1 = tint, 0.5 = tint2, 0 = fixed), AO and cavity baked in.
Sizes match board/dress.gd (1 unit = 1 m, origin at the centre of the base).
Blender +Z up / front -Y  ->  Godot +Y up / front +Z.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402  (must load before bmesh)
import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

from propkit import (TAU, TINT, TINT2, BEV, SUB, Prop, R, S, T, bm_new, circle_poly, displace,  # noqa: E402
                     export, extrude_poly, frame_to, heart_poly, hexc, lathe, link, merge_bm, meta_bm,
                     mix, mul, pal_layer, prim_box, prim_ico, prim_uvsphere, reset, rnd, set_pal, star_poly,
                     strip, sweep, text_bm, track, xform)

MODELS = {}


def model(name):
    def deco(fn):
        MODELS[name] = lambda: fn(name)
        return fn
    return deco


# ------------------------------------------------------------------ shared bits

def fit(bm, center, dims):
    """Scale/translate a bmesh so its bounding box matches center/dims."""
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    c = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2))
    s = (dims[0] / max(1e-6, max(xs) - min(xs)), dims[1] / max(1e-6, max(ys) - min(ys)),
         dims[2] / max(1e-6, max(zs) - min(zs)))
    for v in bm.verts:
        d = v.co - c
        v.co = Vector(center) + Vector((d.x * s[0], d.y * s[1], d.z * s[2]))


def cut_below(bm, z):
    """Removes geometry below z (hidden under the ground)."""
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, z), plane_no=(0, 0, 1), clear_inner=True)


def chip(bm, r, n, extent, spread=1.0, min_z=-0.3, fill=True):
    """Planar chips off a blob (sculpted stone look)."""
    for _ in range(n):
        th = r.uniform(0, TAU)
        ph = r.uniform(min_z, 1.0) * spread
        nrm = Vector((math.cos(th) * math.cos(ph), math.sin(th) * math.cos(ph), math.sin(ph))).normalized()
        d = r.uniform(0.72, 0.9)
        co = Vector((nrm.x * extent[0] * d, nrm.y * extent[1] * d, nrm.z * extent[2] * d))
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=nrm, clear_outer=True)
        if fill:
            edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            if edges:
                bmesh.ops.holes_fill(bm, edges=edges, sides=0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


def leafy(base, top_k=1.18, bot_k=0.62, warm=None, cool=None, seed=0.0):
    """Colour function for foliage: warm light on top, cool dark underneath."""
    def fn(p, n, c, pi):
        if c[3] < 0.75:
            return c
        up = max(-1.0, min(1.0, n.z))
        t = up * 0.5 + 0.5
        k = bot_k + (top_k - bot_k) * t
        cc = mul(c, k)
        if warm is not None and up > 0.2:
            cc = mix(cc, mul(warm, k), (up - 0.2) * 0.45)
        if cool is not None and up < 0:
            cc = mix(cc, mul(cool, k), -up * 0.5)
        v = noise.noise(p * 5.0 + Vector((seed, seed * 0.3, 1.0)))
        return mul(cc, 1.0 + 0.08 * v)
    return fn


def canopy(balls, center, dims, seed, res=0.07, detail=0.04, target=1800):
    bm = meta_bm(balls, resolution=res)
    fit(bm, center, dims)
    displace(bm, detail, 3.2, seed=seed)
    return bm, target


def bark(base, dark):
    def fn(p, n, c, pi):
        v = noise.noise(Vector((p.x * 4, p.y * 4, p.z * 1.2)))
        return mix(c, dark, max(0.0, v) * 0.6) if c[3] < 0.25 else c
    return fn


# ================================================================== BEDROOM

@model("block_a")
def block_a(name):
    return _block(name, "A", 0)


@model("block_b")
def block_b(name):
    return _block(name, "B", 1)


@model("block_c")
def block_c(name):
    return _block(name, "C", 2)


def _block(name, letter, var):
    """Toy alphabet block, 1 m cube. Body = tint, symbols = tint2, plates cream."""
    p = Prop(name, ao=0.55, ao_dist=0.5)
    body = hexc("#F6F6F6", TINT)
    cream = hexc("#FFF4DC")
    sym = hexc("#FAFAFA", TINT2)
    bm = bm_new()
    prim_box(bm, (1, 1, 1), (0, 0, 0.5))
    p.part(bm, [body], mods=[BEV(0.1, 3, 40)], smooth=35, nz=0.02)
    faces = {
        "front": R('X', math.pi / 2),
        "back": R('Z', math.pi) @ R('X', math.pi / 2),
        "right": R('Z', math.pi / 2) @ R('X', math.pi / 2),
        "left": R('Z', -math.pi / 2) @ R('X', math.pi / 2),
        "top": Matrix.Identity(4),
    }
    syms = {"right": "star", "left": "heart", "top": "ring"}
    if var == 1:
        syms = {"right": "heart", "left": "moon", "top": "star"}
    elif var == 2:
        syms = {"right": "moon", "left": "star", "top": "heart"}
    for fname, rot in faces.items():
        place = T(0, 0, 0.5) @ rot @ T(0, 0, 0.5)
        # cream plate with a raised frame (inset + recess), bevelled
        bm = bm_new()
        f0 = prim_box(bm, (0.78, 0.78, 0.05), (0, 0, 0.0))
        top = [f for f in f0 if f.normal.z > 0.9]
        bmesh.ops.inset_region(bm, faces=top, thickness=0.065, depth=-0.018)
        p.part(bm, [cream], mods=[BEV(0.012, 1, 40)], smooth=35, mat=place, nz=0.02)
        if fname in ("front", "back"):
            ch = letter if fname == "front" else "ABC"[(var + 1) % 3]
            bm = text_bm(ch, 0.48, 0.05, bevel=0.0)
            p.part(bm, [body], mods=[BEV(0.01, 1, 30)], mat=place @ T(0, -0.01, 0.03), smooth=40)
        else:
            kind = syms[fname]
            bm = bm_new()
            if kind == "star":
                extrude_poly(bm, star_poly(5, 0.22, 0.1), 0.05)
            elif kind == "heart":
                extrude_poly(bm, heart_poly(0.21), 0.05)
            elif kind == "moon":
                pts = []
                for k in range(16):
                    a = -math.pi / 2 + math.pi * k / 15
                    pts.append((math.cos(a) * 0.2 - 0.02, math.sin(a) * 0.2))
                for k in range(16):
                    a = math.pi / 2 - math.pi * k / 15
                    pts.append((math.cos(a) * 0.13 - 0.1, math.sin(a) * 0.16))
                pts = [(-x, y) for x, y in pts]
                extrude_poly(bm, list(reversed(pts)), 0.05)
            else:
                lathe(bm, [(0.2, 0), (0.2, 0.05), (0.12, 0.05), (0.12, 0.0)], 28)
            p.part(bm, [sym], mods=[BEV(0.012, 1, 30)], smooth=40, mat=place @ T(0, 0, 0.01))
    return p


@model("crayon")
def crayon(name):
    """Crayon lying along Godot +Z (Blender -Y), 1.75 m long, centred on its footprint.
    Body = tint, paper wrapper = tint2 (pass a light version), stripes = dark tint."""
    p = Prop(name, ao=0.5, ao_dist=0.35)
    L, r = 1.4, 0.15
    wax = hexc("#F4F4F4", TINT)
    paper = hexc("#FFFFFF", TINT2)
    stripe = hexc("#3A3A3A", TINT)
    rot = R('X', -math.pi / 2)            # +Z -> -Y (front)
    place = T(0, 0.875, r) @ rot          # butt at Godot z=-0.875
    # wax core: rounded butt, cylinder, sharpened cone with a worn flat tip
    prof = [(0, 0), (r * 0.7, 0.0), (r * 0.94, 0.02), (r, 0.06), (r, L), (r * 0.98, L + 0.02),
            (r * 0.42, L + 0.3), (r * 0.3, L + 0.33), (0, L + 0.345)]
    bm = bm_new()
    lathe(bm, prof, 16)
    p.part(bm, [wax], mat=place, smooth=50, nz=0.03, nzf=8)
    # paper wrapper with fine fluting
    bm = bm_new()
    w0, w1 = 0.22, L - 0.12
    lathe(bm, [(r + 0.012, w0), (r + 0.016, w0 + 0.01), (r + 0.016, w1 - 0.01), (r + 0.012, w1)], 16,
          rfn=lambda th, z, rr: rr + 0.003 * math.cos(th * 8), cap_top=False, cap_bot=False)
    p.part(bm, [paper], mat=place, smooth=60, nz=0.03, nzf=6)
    # printed bands on the wrapper (thin raised rings) + zigzag band made of small diamonds
    for z in (w0 + 0.08, w0 + 0.13, w1 - 0.13, w1 - 0.08):
        bm = bm_new()
        lathe(bm, [(r + 0.017, z - 0.015), (r + 0.02, z - 0.012), (r + 0.02, z + 0.012), (r + 0.017, z + 0.015)],
              16, cap_top=False, cap_bot=False)
        p.part(bm, [stripe], mat=place)
    bm = bm_new()
    zm = (w0 + w1) / 2
    for k in range(8):
        a = TAU * k / 8
        for dz, sc in ((-0.1, 0.75), (0.1, 0.75)):
            pts = [(0, -0.05 * sc), (0.035 * sc, 0), (0, 0.05 * sc), (-0.035 * sc, 0)]
            m = R('Z', a) @ T(r + 0.016, 0, zm + dz) @ R('Y', math.pi / 2)
            extrude_poly(bm, pts, 0.004, mat=m)
    p.part(bm, [hexc("#F4F4F4", TINT)], mat=place, smooth=40)
    return p


@model("book")
def book(name):
    """Giant closed hardback (2.0 x 1.5 x 0.34): rounded spine, cover boards overhanging a ruled
    page block, a gold title band. Cover = tint."""
    p = Prop(name, ao=0.6, ao_dist=0.4)
    W, D, H, t = 2.0, 1.5, 0.34, 0.05
    cover = hexc("#E8E8E8", TINT)
    bm = bm_new()
    for z in (t / 2, H - t / 2):
        prim_box(bm, (W, D, t), (0, 0, z))
    p.part(bm, [cover], mods=[BEV(0.015, 2, 40)], smooth=35, nz=0.04, nzf=10)
    # spine (half cylinder on -X)
    bm = bm_new()
    rows = []
    for i in range(9):
        a = -math.pi / 2 + math.pi * i / 8
        x = -W / 2 - math.cos(a) * 0.06
        z = H / 2 + math.sin(a) * (H / 2)
        rows.append([(x, -D / 2, z), (x, D / 2, z)])
    strip(bm, rows)
    p.part(bm, [mul(cover, 0.85)], smooth=180)
    # page block with ruled edges
    bm = bm_new()
    prim_box(bm, (W - 0.1, D - 0.08, H - 2 * t), (0.02, 0, H / 2))
    p.part(bm, [hexc("#F4ECD8")], smooth=35,
           colfn=lambda pp, n, c, pi: mul(c, 0.82 if (abs(n.z) < 0.5 and int((pp.z) * 140) % 2 == 0) else 1.0))
    # gold bands across the spine and front cover
    bm = bm_new()
    for x in (-0.55, -0.4):
        prim_box(bm, (0.06, D + 0.01, 0.012), (x, 0, H + 0.002))
    prim_box(bm, (0.9, 0.5, 0.008), (0.25, 0, H + 0.002))
    p.part(bm, [hexc("#F3C21E")], smooth=35)
    return p


@model("book_tent")
def book_tent(name):
    """Giant open book laid face down as an arch (a book bridge): 2.6 across the span, 1.6 deep,
    ~1.0 tall at the spine. Cover = tint, pages fan underneath."""
    p = Prop(name, ao=0.6, ao_dist=0.5)
    cover = hexc("#E8E8E8", TINT)
    D = 1.6
    bm = bm_new()
    for sx in (-1, 1):
        rows = []
        for i in range(7):
            u = i / 6
            x = sx * (0.0 + 1.3 * u)
            z = 1.0 - 0.95 * u ** 1.25
            rows.append([(x, -D / 2, z), (x, D / 2, z)])
        if sx > 0:
            rows = rows[::-1]
        strip(bm, rows)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.05)
    p.part(bm, [cover], smooth=50, nz=0.04, nzf=8)
    # page fans under each cover
    bm = bm_new()
    for sx in (-1, 1):
        for j in range(5):
            rows = []
            for i in range(7):
                u = i / 6
                x = sx * (0.05 + (1.2 - 0.02 * j) * u)
                z = 0.96 - 0.035 * j - (0.9 - 0.02 * j) * u ** (1.25 + 0.12 * j)
                rows.append([(x, -D / 2 + 0.05, z), (x, D / 2 - 0.05, z)])
            if sx > 0:
                rows = rows[::-1]
            strip(bm, rows)
    p.part(bm, [hexc("#F4ECD8")], smooth=60, grad=(0.75, 1.05))
    # spine ribbon bookmark
    bm = bm_new()
    rows = [[(0.0, 0.35, 1.05), (0.0, 0.45, 1.05)], [(0.05, 0.35, 0.6), (0.05, 0.45, 0.6)], [(0.12, 0.38, 0.05), (0.14, 0.48, 0.05)]]
    strip(bm, rows)
    p.part(bm, [hexc("#E8473A")], smooth=180)
    return p


@model("crayon_cup")
def crayon_cup(name):
    """Giant pencil cup (r 0.55, 1.1 tall) with a rolled rim and polka dots. Cup = tint."""
    p = Prop(name, ao=0.6, ao_dist=0.4)
    bm = bm_new()
    lathe(bm, [(0.0, 0.0), (0.5, 0.0), (0.53, 0.04), (0.56, 1.0), (0.6, 1.04), (0.6, 1.1), (0.54, 1.1), (0.5, 1.02), (0.47, 0.12), (0.0, 0.12)], 28)

    def dots(pp, n, c, pi):
        a = math.atan2(pp.y, pp.x)
        u, v = a * 0.56 / 0.22, pp.z / 0.22
        du, dv = u - round(u + 0.5 * (round(v) % 2)) + 0.5 * (round(v) % 2), v - round(v)
        return hexc("#FFFFFF", 0) if (math.hypot(pp.x, pp.y) > 0.52 and 0.15 < pp.z < 0.98 and du * du + dv * dv < 0.06) else c
    p.part(bm, [hexc("#E8E8E8", TINT)], smooth=40, colfn=dots)
    return p


@model("pencil")
def pencil(name):
    """Giant yellow pencil lying along Godot +Z, 3.2 long: hex body, wood cone, graphite tip,
    silver ferrule and pink eraser."""
    p = Prop(name, ao=0.5, ao_dist=0.35)
    r = 0.13
    rot = R('X', -math.pi / 2)
    place = T(0, 1.6, r) @ rot
    bm = bm_new()
    lathe(bm, [(0, 0.3), (r, 0.3), (r, 2.6), (0, 2.6)], 6)
    p.part(bm, [hexc("#F3C21E")], mat=place, smooth=20, nz=0.03, nzf=8)
    bm = bm_new()
    lathe(bm, [(r * 0.99, 2.6), (0.04, 3.0), (0, 3.0)], 12)
    p.part(bm, [hexc("#E8C090")], mat=place, smooth=180)
    bm = bm_new()
    lathe(bm, [(0.042, 2.99), (0.0, 3.13)], 10)
    p.part(bm, [hexc("#3A3A44")], mat=place, smooth=180)
    bm = bm_new()
    lathe(bm, [(r + 0.006, 0.12), (r + 0.006, 0.32)], 12, rfn=lambda th, z, rr: rr + 0.006 * (1 if int(z * 60) % 2 else 0))
    p.part(bm, [hexc("#C8CCD8")], mat=place, smooth=40)
    bm = bm_new()
    lathe(bm, [(0, 0.0), (r * 0.9, 0.0), (r, 0.03), (r, 0.13)], 12)
    p.part(bm, [hexc("#FF8FA8")], mat=place, smooth=60)
    return p


@model("ball")
def ball(name):
    """Toy ball, radius 1, centre 1 m up: four-colour gores, white caps, raised seams."""
    p = Prop(name, ao=0.55, ao_dist=0.8)
    cols = [hexc("#E8473A"), hexc("#FFF6E0"), hexc("#3E7FE0"), hexc("#FFF6E0"), hexc("#F3C21E"),
            hexc("#FFF6E0"), hexc("#3DBA5A"), hexc("#FFF6E0")]
    bm = bm_new()
    seg, rings = 32, 18
    prim_uvsphere(bm, 1.0, seg, rings, center=(0, 0, 1))
    lay = pal_layer(bm)
    for f in bm.faces:
        c = f.calc_center_median() - Vector((0, 0, 1))
        a = math.atan2(c.y, c.x) % TAU
        f[lay] = int(a / TAU * 8) % 8
    p.part(bm, cols, smooth=180, nz=0.015)
    for z in (1.0,):
        for sgn in (1, -1):
            bm = bm_new()
            lathe(bm, [(0.27, 0), (0.25, 0.03), (0.0, 0.035)], 32, cap_bot=False)
            p.part(bm, [hexc("#FFFFFF")], mat=T(0, 0, z) @ R('X', 0 if sgn > 0 else math.pi) @ T(0, 0, 0.985),
                   smooth=60)
    # seams between gores
    bm = bm_new()
    for k in range(8):
        a = TAU * k / 8
        pts = []
        for j in range(17):
            ph = -math.pi / 2 + math.pi * j / 16
            if abs(ph) > 1.33:
                continue
            pts.append((math.cos(ph) * math.cos(a) * 1.004, math.sin(a) * math.cos(ph) * 1.004, 1 + math.sin(ph) * 1.004))
        sweep(bm, pts, 0.014, 5)
    p.part(bm, [hexc("#FFFFFF")], smooth=180)
    return p


@model("ring_stack")
def ring_stack(name):
    """Ring-stacking toy: rocking base, wooden peg, five soft rings, knob on top."""
    p = Prop(name, ao=0.6, ao_dist=0.5)
    cols = ["#E8473A", "#3E7FE0", "#F3C21E", "#3DBA5A", "#8E54D8"]
    wood = hexc("#C8A06A")
    bm = bm_new()
    lathe(bm, [(0, 0), (0.6, 0.0), (0.72, 0.03), (0.78, 0.09), (0.74, 0.15), (0.6, 0.17), (0.0, 0.17)], 40)
    p.part(bm, [hexc("#F6E2B8")], smooth=40, nz=0.04, nzf=5)
    bm = bm_new()
    lathe(bm, [(0, 0.1), (0.11, 0.1), (0.11, 1.92), (0.09, 1.98), (0, 2.0)], 18)
    p.part(bm, [wood], smooth=50, nz=0.06, nzf=7)
    for k in range(5):
        outer = 0.75 - 0.11 * k
        inner = 0.13
        R0 = (outer + inner) / 2
        a = (outer - inner) / 2
        h = 0.15
        z = 0.17 + 0.32 * k + 0.15
        prof = []
        for j in range(13):
            t = TAU * j / 12 + math.pi / 2
            ct, sn = math.cos(t), math.sin(t)
            # superellipse section: soft but chunky
            ex = 0.6
            x = a * math.copysign(abs(ct) ** ex, ct)
            y = h * math.copysign(abs(sn) ** ex, sn)
            prof.append((R0 + x, z + y))
        bm = bm_new()
        lathe(bm, prof, 30, cap_top=False, cap_bot=False)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        c = hexc(cols[k])
        p.part(bm, [c], smooth=180, nz=0.02, colfn=lambda pp, n, cc, pi: mul(cc, 0.9 + 0.12 * max(0, n.z)))
    bm = bm_new()
    prim_uvsphere(bm, 0.22, 24, 12, center=(0, 0, 0.17 + 0.32 * 5 + 0.2), scale=(1, 1, 0.92))
    p.part(bm, [hexc("#F3C21E")], smooth=180)
    return p


@model("toy_tree")
def toy_tree(name):
    """Wooden peg tree: turned base, peg trunk, lollipop canopy with a carved band. Canopy = tint."""
    p = Prop(name, ao=0.55, ao_dist=0.5)
    wood = hexc("#C8A06A")
    bm = bm_new()
    lathe(bm, [(0, 0), (0.32, 0), (0.34, 0.04), (0.3, 0.09), (0.16, 0.12), (0.11, 0.16), (0.1, 1.05), (0.0, 1.1)], 24)
    p.part(bm, [wood], smooth=45, nz=0.07, nzf=8)
    bm = bm_new()
    prof = []
    for j in range(15):
        ph = -math.pi / 2 + math.pi * j / 14
        r = 0.6 * math.cos(ph)
        z = 1.5 + 0.6 * math.sin(ph)
        if abs(math.sin(ph)) < 0.12:
            r *= 0.96
        prof.append((max(0, r) if j not in (0, 14) else 0, z))
    lathe(bm, prof, 32)
    p.part(bm, [hexc("#F8F8F8", TINT)], smooth=180, nz=0.02)
    bm = bm_new()
    lathe(bm, [(0.585, -0.025), (0.605, -0.012), (0.605, 0.012), (0.585, 0.025)], 32, cap_top=False, cap_bot=False)
    p.part(bm, [hexc("#FFF6E0")], mat=T(0, 0, 1.5), smooth=60)
    return p


@model("marble")
def marble(name):
    """Glass-look marble (radius 0.1) with a swirl ribbon. Glass = tint, swirl = white."""
    p = Prop(name, ao=0.4, ao_dist=0.15)
    bm = bm_new()
    prim_uvsphere(bm, 0.1, 12, 8, center=(0, 0, 0.1))
    lay = pal_layer(bm)
    for f in bm.faces:
        c = f.calc_center_median() - Vector((0, 0, 0.1))
        a = math.atan2(c.y, c.x) + c.z * 18
        f[lay] = 1 if math.sin(a * 2) > 0.55 else 0
    p.part(bm, [hexc("#FFFFFF", TINT), hexc("#FFFFFF")], smooth=180,
           colfn=lambda pp, n, c, pi: mul(c, 0.75 + 0.35 * max(0, n.z) + 0.15 * max(0, -n.y)))
    return p


@model("house_toy")
def house_toy(name):
    return _house(name, "toy")


# ================================================================== HOUSES

@model("beach_hut")
def beach_hut(name):
    return _house(name, "hut")


@model("cottage")
def cottage(name):
    return _house(name, "cottage")


@model("boathouse")
def boathouse(name):
    return _house(name, "boat")


@model("bog_shack")
def bog_shack(name):
    """Crooked shack on stilts, built at dress.gd's scale 1.2 with the floor 0.5 up."""
    p = _house(name, "bog", scale=1.2, lift=0.5)
    wood = hexc("#5A4632")
    r = rnd(41)
    # stilts with cross braces, down into the water
    for sx in (-0.85, 0.85):
        for sy in (-0.72, 0.72):
            bm = bm_new()
            lean = Vector((r.uniform(-0.05, 0.05), r.uniform(-0.05, 0.05), 0))
            sweep(bm, [Vector((sx, sy, -1.0)) + lean, Vector((sx, sy, 0.0)) + lean * 0.3, Vector((sx, sy, 0.62))],
                  [0.1, 0.095, 0.085], 7, rfn=lambda th, t, rr: rr * (1 + 0.08 * math.sin(4 * th + t * 5)))
            p.part(bm, [wood], smooth=180, colfn=bark(wood, hexc("#3A2A1C")), grad=(0.55, 1.0))
    for sy in (-0.72, 0.72):
        bm = bm_new()
        sweep(bm, [(-0.85, sy, -0.6), (0.85, sy, 0.35)], 0.04, 5)
        p.part(bm, [mul(wood, 1.1)], smooth=180)
    # porch platform at the front with a ladder down
    bm = bm_new()
    for k in range(6):
        prim_box(bm, (0.26, 0.5, 0.06), (-0.75 + 0.3 * k, -0.95, 0.5), pal=k % 2)
    p.part(bm, [hexc("#8A6A48"), hexc("#7A5E40")], mods=[BEV(0.012, 1, 40)], smooth=35, nz=0.08, nzf=9)
    bm = bm_new()
    for sx in (-0.18, 0.18):
        sweep(bm, [(0.35 + sx, -1.25, -0.6), (0.35 + sx, -1.2, 0.5)], 0.03, 5)
    for k in range(4):
        z = -0.4 + 0.25 * k
        sweep(bm, [(0.17, -1.24, z), (0.53, -1.24, z)], 0.022, 5)
    p.part(bm, [hexc("#6E5236")], smooth=180)
    # lantern hanging by the door (glow)
    bm = bm_new()
    sweep(bm, [(-0.9, -0.82, 1.55), (-0.9, -0.98, 1.55), (-0.9, -0.98, 1.42)], 0.012, 4)
    lathe(bm, [(0, 1.18), (0.06, 1.18), (0.07, 1.22), (0.07, 1.34), (0.04, 1.38), (0, 1.42)], 8,
          mat=T(-0.9, -0.98, 0) @ Matrix.Identity(4))
    p.part(bm, [hexc("#2E2A28")], smooth=40)
    bm = bm_new()
    lathe(bm, [(0, 1.22), (0.055, 1.22), (0.055, 1.34), (0, 1.34)], 8, mat=T(-0.9, -0.98, 0))
    p.part(bm, [hexc("#FFC24A")], glow=True, grad=(0.85, 1.0))
    return p


def _house(name, style, scale=1.0, lift=0.0):
    """Shared house family: 1.6 wide (X), 1.3 deep (Y), walls 1.2 high, ridge ~1.73 (dress.gd house()).
    Walls = tint, roof = tint2, trim/wood fixed. Front door on -Y. Glow: window panes.
    style: toy (bedroom), hut (beach hut), cottage, boat (boathouse), bog (crooked shack)."""
    p = Prop(name, ao=0.6, ao_dist=0.6)
    shear = Matrix.Identity(4)
    if style == "bog":
        shear[0][2] = 0.05     # lean
        shear[1][2] = -0.025
    p.base_mat = T(0, 0, lift) @ S(scale) @ shear
    wall = hexc("#F8F4EC", TINT)
    roofc = hexc("#F4F4F4", TINT2)
    trim = hexc("#FFF6E0") if style != "bog" else hexc("#C8B890")
    wood = hexc("#7A4E2C")
    glow = hexc("#FFD27A")
    W, D, H = 1.6, 1.3, 1.2
    pitch = 0.62
    ridge = H + (D / 2 + 0.12) * math.tan(pitch) - 0.02
    hx, hy = W / 2, D / 2
    planks = style in ("hut", "boat", "bog")
    out = 0.04 if planks else 0.005    # how far fittings sit proud of the wall
    r = rnd(len(name) * 7 + 3)
    # walls with gables (one solid)
    bm = bm_new()
    pts = [(-hy, 0), (hy, 0), (hy, H), (0, ridge - 0.05), (-hy, H)]
    extrude_poly(bm, pts, W, mat=T(-hx, 0, 0) @ R('Y', math.pi / 2) @ R('Z', math.pi / 2))
    wcol = wall if not planks else mul(wall, 0.7)
    p.part(bm, [wcol], mods=[BEV(0.05, 2, 40)], smooth=35, nz=0.03, nzf=4, grad=(0.88, 1.05))
    if planks:
        # boards over every wall (horizontal for huts/shack, vertical for the boathouse)
        bm = bm_new()
        lay = pal_layer(bm)
        if style == "boat":
            for side in (-1, 1):
                n = 11
                for k in range(n):
                    x = -hx + (k + 0.5) * W / n
                    top = H + (hy - 0.0) * math.tan(pitch) * (1 - abs(x) / hx) * 0 + (ridge - 0.07 - H) * max(0.0, 1 - abs(x) / hx * 0) * 0
                    hgt = H - 0.12
                    for f in prim_box(bm, (W / n - 0.012, 0.03, hgt), (x, side * (hy + 0.012), 0.12 + hgt / 2)):
                        f[lay] = k % 3
            for side in (-1, 1):
                n = 9
                for k in range(n):
                    y = -hy + (k + 0.5) * D / n
                    hgt = H - 0.12 + (ridge - 0.08 - H) * (1 - abs(y) / hy)
                    for f in prim_box(bm, (0.03, D / n - 0.012, hgt), (side * (hx + 0.012), y, 0.12 + hgt / 2)):
                        f[lay] = k % 3
        else:
            rows = 8
            bh = (H - 0.12) / rows
            for k in range(rows):
                z = 0.12 + (k + 0.5) * bh
                for side in (-1, 1):
                    for f in prim_box(bm, (W + 0.04, 0.035, bh - 0.012), (0, side * (hy + 0.012), z),
                                      mat=T(0, side * (hy + 0.012), z) @ R('X', side * 0.06) @ T(0, -side * (hy + 0.012), -z)):
                        f[lay] = (k + (side > 0)) % 3
                    for f in prim_box(bm, (0.035, D + 0.04, bh - 0.012), (side * (hx + 0.012), 0, z),
                                      mat=T(side * (hx + 0.012), 0, z) @ R('Y', -side * 0.06) @ T(-side * (hx + 0.012), 0, -z)):
                        f[lay] = (k + 1 + (side > 0)) % 3
            # gable boards
            for side in (-1, 1):
                gk = 0
                z = H + bh * 0.5
                while z < ridge - 0.1:
                    wgab = 2 * (hy + 0.0) * (1 - (z - H) / (ridge - H)) * W / D * 0.0 + 2 * hy * (1 - (z - H) / (ridge - 0.05 - H))
                    wgab = max(0.1, (wgab / (2 * hy)) * W)
                    for f in prim_box(bm, (0.035, wgab * D / W, bh - 0.012), (side * (hx + 0.012), 0, z)):
                        f[lay] = gk % 3
                    z += bh
                    gk += 1
        if style == "bog":
            bcols = [hexc("#FFFFFF", TINT), hexc("#E6E2DA", TINT), hexc("#D2CABC", TINT)]
        else:
            bcols = [hexc("#FFFFFF", TINT), hexc("#F2F0EC", TINT), hexc("#E8E6E2", TINT)]
        p.part(bm, bcols, mods=[BEV(0.01, 1, 40)], smooth=35, nz=0.06, nzf=7, seed=2)
    elif style == "cottage":
        # timber frame: beams over the plaster
        bm = bm_new()
        for side in (-1, 1):
            y = side * (hy + 0.012)
            prim_box(bm, (W, 0.04, 0.08), (0, y, 0.62))
            prim_box(bm, (W, 0.04, 0.08), (0, y, H - 0.04))
            for x in (-0.55, 0.05, 0.6):
                prim_box(bm, (0.08, 0.04, H - 0.16), (x, y, 0.12 + (H - 0.16) / 2))
            for x0 in (-0.55,):
                prim_box(bm, (0.06, 0.04, 0.6), (x0 + 0.3, y, 0.92), mat=T(x0 + 0.3, y, 0.92) @ R('Y', 0.75) @ T(-(x0 + 0.3), -y, -0.92))
        for side in (-1, 1):
            x = side * (hx + 0.012)
            prim_box(bm, (0.04, D, 0.08), (x, 0, 0.62))
            prim_box(bm, (0.04, D, 0.08), (x, 0, H - 0.04))
            for y in (-0.6, 0.0, 0.6):
                prim_box(bm, (0.04, 0.08, H - 0.16), (x, y, 0.12 + (H - 0.16) / 2))
            for sgn in (-1, 1):
                prim_box(bm, (0.04, 0.06, 0.62), (x, sgn * 0.3, ridge - 0.33),
                         mat=T(x, sgn * 0.3, ridge - 0.33) @ R('X', sgn * 0.85) @ T(-x, -sgn * 0.3, -(ridge - 0.33)))
        p.part(bm, [hexc("#6A4428")], mods=[BEV(0.01, 1, 40)], smooth=35, nz=0.1, nzf=12)
    # base plinth (stones)
    bm = bm_new()
    lay = pal_layer(bm)
    k = 0
    for side in (-1, 1):
        x = -hx - 0.05
        while x < hx + 0.05:
            w = r.uniform(0.4, 0.6)
            w = min(w, hx + 0.06 - x)
            for f in prim_box(bm, (w - 0.015, 0.1, 0.17), (x + w / 2, side * (hy + 0.03), 0.085)):
                f[lay] = k % 3
            x += w
            k += 1
        y = -hy - 0.05
        while y < hy + 0.05:
            w = min(r.uniform(0.4, 0.6), hy + 0.06 - y)
            for f in prim_box(bm, (0.1, w - 0.015, 0.17), (side * (hx + 0.03), y + w / 2, 0.085)):
                f[lay] = k % 3
            y += w
            k += 1
    stc = [hexc("#B9AFA4"), hexc("#A89E94"), hexc("#C8C0B4")] if style != "bog" else [hexc("#6E6450"), hexc("#7A705A"), hexc("#625844")]
    p.part(bm, stc, mods=[BEV(0.025, 1, 40)], smooth=35, nz=0.06, nzf=6)
    # corner trims
    if not planks:
        for sx in (-1, 1):
            for sy in (-1, 1):
                bm = bm_new()
                prim_box(bm, (0.1, 0.1, H - 0.1), (sx * (hx - 0.02), sy * (hy - 0.02), 0.1 + (H - 0.1) / 2))
                p.part(bm, [trim], mods=[BEV(0.025, 1, 40)], smooth=35)
    else:
        bm = bm_new()
        for sx in (-1, 1):
            for sy in (-1, 1):
                prim_box(bm, (0.09, 0.09, H - 0.1), (sx * (hx + 0.01), sy * (hy + 0.01), 0.1 + (H - 0.1) / 2))
        p.part(bm, [hexc("#FFFFFF", TINT2) if style == "hut" else hexc("#6A4A30")], mods=[BEV(0.02, 1, 40)], smooth=35,
               colfn=lambda pp, n, c, pi: mul(c, 0.9))
    # roof: rows of shingles / slats on two slabs
    rows = 4
    slab_w = (D / 2 + 0.14) / math.cos(pitch)
    for sgn in (-1, 1):
        bm = bm_new()
        lay = pal_layer(bm)
        for k in range(rows):
            t0 = k / rows
            m = (T(0, 0, ridge) @ R('X', -sgn * pitch) @
                 T(0, sgn * (slab_w * (1 - t0) - slab_w / rows / 2), 0.035 + 0.012 * (rows - k)) @ R('X', sgn * 0.08))
            if style == "toy" or style == "cottage":
                # scalloped: a row of rounded tiles
                n = 4
                for j in range(n):
                    x = -(W + 0.3) / 2 + (j + 0.5) * (W + 0.3) / n + (0.12 if k % 2 else -0.12) * (0 < j < n - 1)
                    for f in prim_box(bm, ((W + 0.3) / n - 0.015, slab_w / rows + 0.05, 0.06), (x, 0, 0), mat=m):
                        f[lay] = (j + k) % 2
            elif style == "bog":
                for j in range(4):
                    x = -(W + 0.3) / 2 + (j + 0.5) * (W + 0.3) / 4 + r.uniform(-0.03, 0.03)
                    mm = m @ R('Z', r.uniform(-0.05, 0.05)) @ R('Y', r.uniform(-0.04, 0.04))
                    for f in prim_box(bm, ((W + 0.3) / 4 - 0.01, slab_w / rows + 0.06, 0.05), (x, 0, 0), mat=mm):
                        f[lay] = r.randrange(3)
            else:
                for f in prim_box(bm, (W + 0.3, slab_w / rows + 0.05, 0.065), (0, 0, 0), mat=m):
                    f[lay] = k % 2
        rcols = [roofc, mul(roofc, 0.93), mul(roofc, 0.82)]
        if style == "bog":
            rcols = [roofc, mix(roofc, hexc("#8A9A5A", TINT2), 0.4), mix(roofc, hexc("#6A5A3A", TINT2), 0.35)]
        p.part(bm, rcols, mods=[BEV(0.02, 1, 40)], smooth=35, nz=0.05, nzf=5,
               seed=sgn)
    # ridge cap + gable trim boards
    bm = bm_new()
    sweep(bm, [(-W / 2 - 0.17, 0, ridge + 0.07), (W / 2 + 0.17, 0, ridge + 0.07)], 0.065, 8)
    p.part(bm, [roofc], smooth=180, colfn=lambda pp, n, c, pi: mul(c, 0.86))
    bm = bm_new()
    for side in (-1, 1):
        for sgn in (-1, 1):
            a = T(side * (hx + 0.04), sgn * (hy + 0.12) * 0.5, (H - 0.06 + ridge + 0.02) / 2) @ R('X', -sgn * pitch)
            prim_box(bm, (0.05, (hy + 0.16) / math.cos(pitch), 0.09), (0, 0, 0), mat=a)
    p.part(bm, [trim], mods=[BEV(0.012, 1, 40)], smooth=35)
    # chimney
    if style in ("toy", "cottage"):
        bm = bm_new()
        lay = pal_layer(bm)
        cx, cy = 0.45, 0.2
        for k in range(5):
            for f in prim_box(bm, (0.26, 0.26, 0.12), (cx + r.uniform(-0.008, 0.008), cy, ridge - 0.25 + 0.125 * k)):
                f[lay] = k % 2
        for f in prim_box(bm, (0.32, 0.32, 0.07), (cx, cy, ridge + 0.38)):
            f[lay] = 2
        p.part(bm, [hexc("#C8644A"), hexc("#B4573E"), hexc("#8E8890")], mods=[BEV(0.015, 1, 40)], smooth=35, nz=0.06, nzf=8)
    elif style == "bog":
        bm = bm_new()
        sweep(bm, [(0.5, 0.25, ridge - 0.3), (0.5, 0.25, ridge + 0.25), (0.55, 0.22, ridge + 0.38)], [0.07, 0.07, 0.075], 8)
        p.part(bm, [hexc("#4A4440")], smooth=180, grad=(0.8, 1.1))
    # front: door (or boat doors)
    fy = -hy - out
    if style == "boat":
        bm = bm_new()
        prim_box(bm, (1.04, 0.06, 0.06), (0, fy - 0.02, 1.0))
        for sx in (-0.52, 0.52):
            prim_box(bm, (0.08, 0.07, 0.9), (sx, fy - 0.02, 0.57))
        p.part(bm, [hexc("#F4F1EA")], mods=[BEV(0.012, 1, 40)], smooth=35)
        bm = bm_new()
        lay = pal_layer(bm)
        for sx in (-1, 1):
            for k in range(4):
                for f in prim_box(bm, (0.115, 0.05, 0.82), (sx * (0.06 + 0.12 * k + 0.06), fy - 0.03, 0.55)):
                    f[lay] = k % 2
            for f in prim_box(bm, (0.48, 0.03, 0.07), (sx * 0.25, fy - 0.06, 0.32)):
                f[lay] = 2
            for f in prim_box(bm, (0.48, 0.03, 0.07), (sx * 0.25, fy - 0.06, 0.8)):
                f[lay] = 2
            for f in prim_box(bm, (0.05, 0.03, 0.58), (sx * 0.25, fy - 0.06, 0.56), mat=T(sx * 0.25, fy - 0.06, 0.56) @ R('Y', sx * 0.72) @ T(-sx * 0.25, -(fy - 0.06), -0.56)):
                f[lay] = 2
        p.part(bm, [hexc("#3E62C8", TINT2), mul(hexc("#3E62C8", TINT2), 0.9), hexc("#F4F1EA")], mods=[BEV(0.01, 1, 40)],
               smooth=35, colfn=lambda pp, n, c, pi: c if pi == 2 else (mul(hexc("#FFFFFF", TINT2), 0.85 if pi else 0.95)))
        # lifebuoy on the side wall + rope coil by the door
        bm = bm_new()
        prof = [(0.11 + 0.045 * math.cos(TAU * j / 10), 0.045 * math.sin(TAU * j / 10)) for j in range(11)]
        lathe(bm, prof, 20, cap_top=False, cap_bot=False, mat=T(hx + 0.07, 0.2, 0.75) @ R('Y', math.pi / 2))
        p.part(bm, [hexc("#E8473A"), hexc("#FFFFFF")], smooth=180,
               pfn=lambda c, n, col, pi: hexc("#E8473A") if (math.atan2(c.z - 0.75, c.y - 0.2) % (TAU / 4)) < TAU / 8 else hexc("#FFFFFF"))
        bm = bm_new()
        pts = []
        for j in range(40):
            a = TAU * j / 12
            rr = 0.16 - 0.003 * j
            pts.append((-0.72 + math.cos(a) * rr, -1.0 + math.sin(a) * rr, 0.03 + 0.004 * j))
        sweep(bm, pts, 0.028, 5)
        p.part(bm, [hexc("#D8B880")], smooth=180, nz=0.1, nzf=30)
    else:
        bm = bm_new()
        prim_box(bm, (0.46, 0.06, 0.84), (-0.25, fy, 0.16 + 0.42))
        p.part(bm, [trim], mods=[BEV(0.02, 1, 40)], smooth=35)
        bm = bm_new()
        lay = pal_layer(bm)
        for k in range(3):
            for f in prim_box(bm, (0.11, 0.05, 0.66), (-0.36 + 0.115 * k, fy - 0.03, 0.16 + 0.35)):
                f[lay] = k % 2
        for z in (0.3, 0.68):
            for f in prim_box(bm, (0.33, 0.025, 0.05), (-0.25, fy - 0.06, 0.16 + z)):
                f[lay] = 2
        dcol = wood if style != "toy" else hexc("#E8473A")
        p.part(bm, [dcol, mul(dcol, 0.9), mul(dcol, 0.75)], mods=[BEV(0.01, 1, 40)], smooth=35, nz=0.06, nzf=10)
        bm = bm_new()
        prim_uvsphere(bm, 0.028, 8, 5, center=(-0.15, fy - 0.07, 0.52))
        p.part(bm, [hexc("#F3C21E")], smooth=180)
        bm = bm_new()
        prim_box(bm, (0.56, 0.24, 0.08), (-0.25, fy - 0.09, 0.04))
        p.part(bm, [stc[0]], mods=[BEV(0.02, 1, 40)], smooth=35)
        if style in ("hut", "cottage"):
            # small awning over the door
            bm = bm_new()
            prim_box(bm, (0.62, 0.3, 0.04), (0, 0, 0), mat=T(-0.25, fy - 0.13, 1.06) @ R('X', -0.35))
            p.part(bm, [roofc], mods=[BEV(0.012, 1, 40)], smooth=35)
            bm = bm_new()
            for sx in (-0.5, 0.0):
                sweep(bm, [(sx, fy, 0.95), (sx, fy - 0.2, 1.02)], 0.015, 4)
            p.part(bm, [trim], smooth=180)
    # windows (frame + cross mullion + shutters; glass glows)
    if style == "boat":
        wins = [((hx + out, -0.25, 0.75), math.pi / 2), ((-hx - out, 0.0, 0.75), -math.pi / 2)]
    else:
        wins = [((0.38, fy, 0.72), 0.0), ((hx + out, 0.0, 0.7), math.pi / 2), ((-hx - out, 0.0, 0.7), -math.pi / 2),
                ((0.0, hy + out, 0.72), math.pi)]
    for (x, y, z), a in wins:
        m = T(x, y, z) @ R('Z', a)
        if style == "bog":
            m = m @ R('Y', r.uniform(-0.1, 0.1))
        bm = bm_new()
        prim_box(bm, (0.38, 0.06, 0.05), (0, -0.01, 0.17))
        prim_box(bm, (0.44, 0.09, 0.05), (0, -0.02, -0.18))
        prim_box(bm, (0.05, 0.06, 0.36), (-0.17, -0.01, 0))
        prim_box(bm, (0.05, 0.06, 0.36), (0.17, -0.01, 0))
        p.part(bm, [trim], mods=[BEV(0.01, 1, 40)], smooth=35, mat=m)
        bm = bm_new()
        prim_box(bm, (0.3, 0.035, 0.025), (0, -0.015, 0))
        prim_box(bm, (0.025, 0.035, 0.3), (0, -0.015, 0))
        p.part(bm, [trim], smooth=35, mat=m)
        if style in ("toy", "cottage", "hut"):
            bm = bm_new()
            for sx in (-1, 1):
                prim_box(bm, (0.12, 0.03, 0.36), (sx * 0.27, -0.01, 0))
                for k in range(4):
                    prim_box(bm, (0.1, 0.012, 0.022), (sx * 0.27, -0.028, -0.12 + 0.08 * k))
            p.part(bm, [hexc("#FFFFFF", TINT2)], smooth=35, mat=m, colfn=lambda pp, n, c, pi: mul(c, 0.82))
        bm = bm_new()
        prim_box(bm, (0.3, 0.01, 0.3), (0, 0.0, 0))
        p.part(bm, [glow], glow=True, mat=m, colfn=lambda pp, n, c, pi: mul(c, 1.0 - 0.2 * max(0, -pp.z * 4)))
    # round attic window in the front gable
    if style != "boat":
        m = T(0, fy, H + 0.22) @ R('X', math.pi / 2)
        bm = bm_new()
        lathe(bm, [(0.11, 0), (0.15, 0.0), (0.155, 0.04), (0.11, 0.045)], 20, cap_top=False, cap_bot=False)
        p.part(bm, [trim], smooth=50, mat=m)
        bm = bm_new()
        lathe(bm, [(0, 0.01), (0.115, 0.01)], 20, cap_top=False, cap_bot=False)
        p.part(bm, [glow], glow=True, mat=m)
    # extras
    if style in ("toy", "cottage"):
        bm = bm_new()
        prim_box(bm, (0.42, 0.12, 0.09), (0.38, fy - 0.07, 0.46))
        p.part(bm, [hexc("#8A5A34")], mods=[BEV(0.015, 1, 40)], smooth=35)
        bm = bm_new()
        fc = [hexc("#FF6A8A"), hexc("#FFD23A"), hexc("#FFFFFF"), hexc("#4E9A3E")]
        for k in range(5):
            prim_ico(bm, 0.045, 1, center=(0.22 + 0.08 * k, fy - 0.07, 0.53 + r.uniform(0, 0.02)), pal=k % 3)
        for k in range(6):
            prim_ico(bm, 0.04, 1, center=(0.2 + 0.07 * k, fy - 0.08, 0.51), scale=(1, 0.8, 0.7), pal=3)
        p.part(bm, fc, smooth=180)
    if style == "hut":
        # lifebuoy by the door and a little striped flag of planks below the window
        bm = bm_new()
        prof = [(0.1 + 0.04 * math.cos(TAU * j / 10), 0.04 * math.sin(TAU * j / 10)) for j in range(11)]
        lathe(bm, prof, 20, cap_top=False, cap_bot=False, mat=T(-0.68, fy - 0.03, 0.72) @ R('X', math.pi / 2))
        p.part(bm, [hexc("#E8473A")], smooth=180,
               pfn=lambda c, n, col, pi: hexc("#E8473A") if (math.atan2(c.z - 0.72, c.x + 0.68) % (TAU / 4)) < TAU / 8 else hexc("#FFFFFF"))
    return p


# ================================================================== CASTLE / MEADOW

@model("rock_a")
def rock_a(name):
    return _rock(name, 11)


@model("rock_b")
def rock_b(name):
    return _rock(name, 29)


def _rock(name, seed):
    """Chipped sculpted boulder: 1.4 x 1.2 footprint, top at 0.6. Stone = tint (ref #9A96A0), moss fixed."""
    r = rnd(seed)
    p = Prop(name, ao=0.65, ao_dist=0.5)
    bm = bm_new()
    prim_ico(bm, 1.0, 3, scale=(1.0, 0.85, 0.75))
    displace(bm, 0.09, 1.6, seed=seed)
    chip(bm, r, 9, (1.0, 0.85, 0.75), min_z=-0.2)
    fit(bm, (0, 0, 0.22), (1.4, 1.2, 0.9))
    cut_below(bm, -0.12)
    stone = hexc("#9A96A0", TINT)
    moss = hexc("#6E9A3E")
    sd = float(seed)

    def colfn(pp, n, c, pi):
        v = noise.noise(pp * 2.5 + Vector((sd, 0, 0)))
        c = mul(c, 0.95 + 0.12 * v + 0.06 * n.z)
        if n.z > 0.55 and v > 0.05:
            return mix(c, moss, min(1.0, (n.z - 0.55) * 3) * min(1.0, v * 4))[:3] + (0.0,)
        return c
    p.part(bm, [stone], mods=[BEV(0.035, 3, 28)], smooth=32, colfn=colfn)
    # a couple of pebbles at the foot
    bm = bm_new()
    for k in range(3):
        a = r.uniform(0, TAU)
        prim_ico(bm, r.uniform(0.07, 0.11), 1, center=(math.cos(a) * 0.75, math.sin(a) * 0.62, 0.02),
                 scale=(1.2, 1.0, 0.6))
    p.part(bm, [stone], smooth=180, nz=0.08)
    return p


@model("bush")
def bush(name):
    """Lumpy round bush (1.6 x 1.3 footprint, ~0.75 tall). Leaves = tint (ref #4E9A3E), blossoms fixed."""
    p = Prop(name, ao=0.65, ao_dist=0.45)
    r = rnd(5)
    balls = [((0, 0, 0.3), 0.75, (1, 1, 0.8)), ((0.42, 0.1, 0.25), 0.55, (1, 1, 0.85))]
    for k in range(16):
        a = r.uniform(0, TAU)
        e = r.uniform(0.0, 0.6)
        c = Vector((math.cos(a) * math.cos(e) * 0.45 + 0.15, math.sin(a) * math.cos(e) * 0.38, 0.22 + math.sin(e) * 0.32))
        balls.append((tuple(c), r.uniform(0.28, 0.36)))
    bm = meta_bm(balls, resolution=0.045)
    fit(bm, (0.12, 0.02, 0.36), (1.5, 1.2, 0.8))
    displace(bm, 0.025, 6, seed=2)
    cut_below(bm, -0.03)
    leaf = hexc("#4E9A3E", TINT)
    p.part(bm, [leaf], smooth=180, target=900, colfn=leafy(leaf, warm=hexc("#9CCB4A"), cool=hexc("#2E6A4A"), seed=3))
    # little blossoms
    bm = bm_new()
    fc = [hexc("#FF6A8A"), hexc("#FFFFFF"), hexc("#FFD23A")]
    for k in range(9):
        a = r.uniform(0, TAU)
        e = r.uniform(0.25, 1.0)
        c = (0.12 + math.cos(a) * math.cos(e) * 0.72, 0.02 + math.sin(a) * math.cos(e) * 0.58, 0.36 + math.sin(e) * 0.38)
        prim_ico(bm, 0.045, 1, center=c, pal=k % 3, scale=(1, 1, 0.6))
    p.part(bm, fc, smooth=180)
    return p


@model("flowers")
def flowers(name):
    """A clump of 6 little flowers (stems, leaves, five-petal heads) about 1 m across."""
    p = Prop(name, ao=0.3, ao_dist=0.2, cavity=0.0)
    r = rnd(8)
    cols = [hexc("#FF6A8A"), hexc("#FFD23A"), hexc("#FFFFFF"), hexc("#B48CFF")]
    stem = hexc("#4E8A3A")
    heads = bm_new()
    stems = bm_new()
    centres = bm_new()
    lay = pal_layer(heads)
    for k in range(6):
        a = TAU * k / 6 + r.uniform(-0.4, 0.4)
        d = r.uniform(0.12, 0.45)
        base = Vector((math.cos(a) * d, math.sin(a) * d, 0))
        h = r.uniform(0.24, 0.34)
        top = base + Vector((r.uniform(-0.05, 0.05), r.uniform(-0.05, 0.05), h))
        sweep(stems, [base, base.lerp(top, 0.5) + Vector((0.02, 0, 0)), top], [0.014, 0.012, 0.01], 3, cap_start=False)
        # one leaf
        la = r.uniform(0, TAU)
        ld = Vector((math.cos(la), math.sin(la), 0))
        side = ld.cross(UPV) * 0.03
        lb = base + Vector((0, 0, 0.05))
        strip(stems, [[lb, lb], [lb + ld * 0.07 + side + Vector((0, 0, 0.05)), lb + ld * 0.07 - side + Vector((0, 0, 0.05))],
                      [lb + ld * 0.13 + Vector((0, 0, 0.06)), lb + ld * 0.13 + Vector((0, 0, 0.06))]])
        # head: 5 petals as bent diamonds
        pc = k % 4
        tilt = R('X', r.uniform(-0.3, 0.3)) @ R('Y', r.uniform(-0.3, 0.3))
        for j in range(5):
            pa = TAU * j / 5
            dv = Vector((math.cos(pa), math.sin(pa), 0))
            sv = Vector((-math.sin(pa), math.cos(pa), 0)) * 0.035
            c0 = Vector((0, 0, 0))
            pts = [c0, dv * 0.05 + sv + Vector((0, 0, 0.012)), dv * 0.085 + Vector((0, 0, 0.02)), dv * 0.05 - sv + Vector((0, 0, 0.012))]
            vs = [heads.verts.new(top + (tilt @ q.to_4d()).to_3d()) for q in pts]
            f = heads.faces.new(vs)
            f[lay] = pc
        prim_ico(centres, 0.024, 1, center=tuple(top + Vector((0, 0, 0.012))), scale=(1, 1, 0.7))
    p.part(stems, [stem], smooth=180, grad=(0.7, 1.1))
    p.part(heads, cols, smooth=180, colfn=lambda pp, n, c, pi: c)
    p.part(centres, [hexc("#F3A21E")], smooth=180)
    return p


UPV = Vector((0, 0, 1))


@model("grass")
def grass(name):
    return _grass(name, 14, 0.33, 0.52, 0.16, 0.05, 31)


@model("dune_grass")
def dune_grass(name):
    return _grass(name, 12, 0.5, 0.8, 0.12, 0.035, 47, sandy=True)


def _grass(name, n, h0, h1, spread, w, seed, sandy=False):
    """Tuft of curved tapering blades, root dark -> tip light. Blades = tint (ref #6AAE48)."""
    p = Prop(name, ao=0.0, ao_dist=0.1, cavity=0.0)
    r = rnd(seed)
    bm = bm_new()
    lay = pal_layer(bm)
    for k in range(n):
        a = TAU * k / n + r.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        base = d * r.uniform(0.0, spread) + Vector((0, 0, -0.02))
        h = r.uniform(h0, h1)
        lean = r.uniform(0.25, 0.6) * h
        side = Vector((-d.y, d.x, 0))
        rows = []
        segs = 3
        for j in range(segs + 1):
            t = j / segs
            c = base + d * lean * t * t + Vector((0, 0, h * (t - 0.15 * t * t)))
            ww = w * (1 - t) ** 0.8
            if j == segs:
                rows.append([c, c])
            else:
                rows.append([c - side * ww, c + side * ww])
        for f in strip(bm, rows):
            f[lay] = 0
    leafc = hexc("#6AAE48", TINT)
    tipc = hexc("#B9D86A", TINT) if not sandy else hexc("#D8D48A", TINT)

    def fn(pp, nn, c, pi):
        t = max(0.0, min(1.0, (pp.z + 0.02) / h1))
        return mix(mul(c, 0.55), tipc if not sandy else mix(c, tipc, 0.6), t ** 0.9)
    p.part(bm, [leafc], smooth=180, colfn=fn)
    return p


def _tri_rows(rows):
    return rows


@model("tree_oak")
def tree_oak(name):
    """Oak: flared rooty trunk, branches, lumpy clustered canopy. Canopy = tint (ref #5FA640)."""
    p = Prop(name, ao=0.7, ao_dist=0.9)
    r = rnd(17)
    trunk = hexc("#7A5232")
    dark = hexc("#4E321E")

    def rfn(th, t, rr):
        flare = 1.0 + 1.3 * (1 - t) ** 6 * max(0.0, math.cos(5 * th + 0.4)) ** 1.5
        return rr * flare * (1 + 0.05 * math.sin(7 * th + t * 9))
    zs = [-0.08, 0.0, 0.06, 0.14, 0.26, 0.45, 0.7, 1.0, 1.3, 1.6]
    pts = [(0.04 * math.sin(z * 2.2), 0.03 * math.sin(z * 1.4), z) for z in zs]
    rad = [0.25, 0.25, 0.24, 0.22, 0.2, 0.18, 0.165, 0.15, 0.135, 0.12]
    bm = bm_new()
    sweep(bm, pts, rad, 14, rfn=lambda th, t, rr: rfn(th, t * 1.9, rr), cap_start=False)
    p.part(bm, [trunk], smooth=180, colfn=bark(trunk, dark), grad=(0.75, 1.0))
    # branches into the canopy
    bm = bm_new()
    for a, z, L in ((0.3, 1.15, 0.7), (2.4, 1.3, 0.6), (4.3, 1.25, 0.65), (1.2, 1.5, 0.55)):
        d = Vector((math.cos(a), math.sin(a), 0.9)).normalized()
        b0 = Vector((0, 0, z))
        sweep(bm, [b0, b0 + d * L * 0.5 + Vector((0, 0, 0.05)), b0 + d * L], [0.08, 0.055, 0.03], 7, cap_start=False)
    p.part(bm, [trunk], smooth=180, colfn=bark(trunk, dark))
    # canopy: big masses + surface clumps (metaballs), fitted to the old silhouette
    balls = [((0, 0, 1.6), 1.25, (1.0, 1.0, 0.85)), ((0.35, -0.1, 2.25), 0.95, (1, 1, 0.85)),
             ((-0.45, 0.25, 1.75), 0.8), ((0.55, 0.3, 1.55), 0.75)]
    for k in range(26):
        a = r.uniform(0, TAU)
        e = r.uniform(-0.5, 1.2)
        c = Vector((math.cos(a) * math.cos(e) * 0.85, math.sin(a) * math.cos(e) * 0.8, 1.75 + math.sin(e) * 0.65))
        balls.append((tuple(c), r.uniform(0.42, 0.55)))
    bm = meta_bm(balls, resolution=0.06)
    fit(bm, (0.08, 0.0, 1.95), (2.3, 2.1, 1.75))
    displace(bm, 0.035, 4.0, seed=4)
    leaf = hexc("#5FA640", TINT)
    p.part(bm, [leaf], smooth=180, target=2000, colfn=leafy(leaf, warm=hexc("#A8D44A"), cool=hexc("#2E7A54"), seed=1))
    # a few red apples peeking out
    bm = bm_new()
    for k in range(5):
        a = r.uniform(0, TAU)
        prim_uvsphere(bm, 0.065, 8, 6, center=(math.cos(a) * 1.0 + 0.08, math.sin(a) * 0.95, r.uniform(1.4, 2.0)))
    p.part(bm, [hexc("#E8473A")], smooth=180)
    return p


@model("tree_pine")
def tree_pine(name):
    """Pine: short trunk, three drooping scalloped tiers. Needles = tint (ref #3E7A3E)."""
    p = Prop(name, ao=0.7, ao_dist=0.8)
    bm = bm_new()
    lathe(bm, [(0.2, -0.05), (0.19, 0.0), (0.16, 0.2), (0.12, 0.7), (0.0, 0.8)], 10,
          rfn=lambda th, z, rr: rr * (1 + 0.08 * math.sin(5 * th)))
    p.part(bm, [hexc("#6A4428")], smooth=180, colfn=bark(hexc("#6A4428"), hexc("#3E2614")))
    needle = hexc("#3E7A3E", TINT)
    for k in range(3):
        R0 = 1.0 - 0.25 * k
        z0 = 0.5 + 0.7 * k
        h = 1.2 if k < 2 else 1.35
        lobes = 9 - k
        ph = k * 0.4
        prof = []
        # underside (from inner to rim), then the drooping top surface to the apex
        prof.append((R0 * 0.3, z0 + 0.32))
        prof.append((R0 * 0.75, z0 + 0.12))
        prof.append((R0 * 0.96, z0 + 0.0))
        prof.append((R0 * 1.0, z0 + 0.04))
        prof.append((R0 * 0.94, z0 + 0.12))
        prof.append((R0 * 0.78, z0 + 0.26))
        prof.append((R0 * 0.58, z0 + 0.44))
        prof.append((R0 * 0.38, z0 + h * 0.62))
        prof.append((R0 * 0.18, z0 + h * 0.84))
        prof.append((0.0, z0 + h))

        def rfn(th, z, rr, R0=R0, z0=z0, lobes=lobes, ph=ph, h=h):
            t = max(0.0, min(1.0, (z - z0) / h))
            w = (1 - t) ** 1.5
            return rr * (1 + 0.11 * w * math.cos(lobes * th + ph))

        def zfn(th, z, rr, R0=R0, z0=z0, lobes=lobes, ph=ph, h=h):
            t = max(0.0, min(1.0, (z - z0) / h))
            w = max(0.0, 1 - t * 2.2)
            return z - 0.07 * w * (1 + math.cos(lobes * th + ph)) * 0.5 * 2
        bm = bm_new()
        lathe(bm, prof, lobes * 4, rfn=rfn, zfn=zfn, cap_bot=True)
        p.part(bm, [needle], smooth=180, seed=k,
               colfn=leafy(needle, top_k=1.15, bot_k=0.5, warm=hexc("#6EA040"), cool=hexc("#1E5446"), seed=k))
    return p


@model("tower_keep")
def tower_keep(name):
    return _tower(name, 1.25, 5.6, "#B4AEB8", "#3E62C8", seg=26, merlons=10, door=True, sunk=0.4)


@model("tower_small")
def tower_small(name):
    return _tower(name, 0.9, 3.4, "#A8A2AE", "#C8323A", seg=22, merlons=8, door=False, sunk=0.0)


def _tower(name, r, h, stone_hex, roof_hex, seg, merlons, door, sunk):
    """Round tower: flared plinth, coursed stone body, corbelled parapet with merlons, witch-hat
    tiled roof whose apex stays at h + 1.6 r (+0.05) where board_world.gd plants the flag pole.
    Glow: arched windows."""
    p = Prop(name, ao=0.6, ao_dist=0.9)
    rr = rnd(int(r * 100))
    stone = hexc(stone_hex)
    roofc = hexc(roof_hex)
    light = hexc("#E8E2EA")
    course = 0.42
    prof = [(r * 1.14, -0.05), (r * 1.14, 0.22), (r * 1.08, 0.3), (r * 1.02, 0.36)]
    z = 0.36 + course
    top = h - 0.42
    while z < top - 0.1:
        t = z / h
        rad = r * (1.0 - 0.05 * t)
        prof += [(rad, z - 0.025), (rad - 0.022, z - 0.008), (rad - 0.022, z + 0.008), (rad, z + 0.025)]
        z += course
    rt = r * 0.95
    prof += [(rt, top), (rt * 1.06, top + 0.06), (rt * 1.06, top + 0.16), (rt * 1.12, top + 0.22), (rt * 1.14, h),
             (rt * 1.14, h + 0.24), (rt * 0.96, h + 0.24), (0, h + 0.24)]
    bm = bm_new()
    lathe(bm, prof, seg, cap_bot=False)

    def pfn(c, n, col, pi):
        # each face is a stone: course-and-bond brightness pattern
        ci = int((c.z + 10) / course)
        ang = math.atan2(c.y, c.x)
        cell = int((ang / TAU * seg + 0.5 * (ci % 2)) // 1.5)
        v = math.sin(ci * 12.9898 + cell * 78.233) * 43758.5453
        v = v - math.floor(v)
        k = 0.88 + 0.2 * v
        if c.z > top - 0.02:
            k = 1.04
        return mul(col, k)
    p.part(bm, [stone], smooth=40, pfn=pfn, nz=0.03, nzf=3,
           colfn=lambda pp, n, c, pi: mix(c, hexc("#7A8A5A"), max(0.0, 0.5 - pp.z) * 0.5) if pp.z < 0.5 else c)
    # loose accent stones on the wall
    bm = bm_new()
    lay = pal_layer(bm)
    for k in range(16):
        a = rr.uniform(0, TAU)
        zz = rr.uniform(0.6, h - 0.8)
        rad = r * (1.0 - 0.05 * zz / h)
        sz = (rr.uniform(0.18, 0.3), 0.08, rr.uniform(0.12, 0.18))
        m = R('Z', a) @ T(rad - 0.01, 0, zz) @ R('Z', math.pi / 2) @ R('Y', rr.uniform(-0.1, 0.1))
        for f in prim_box(bm, sz, (0, 0, 0), mat=m):
            f[lay] = k % 3
    p.part(bm, [mul(stone, 1.08), mul(stone, 0.92), mul(stone, 1.0)], mods=[BEV(0.025, 1, 40)], smooth=35, nz=0.05)
    # merlons on the parapet
    bm = bm_new()
    for k in range(merlons):
        a = TAU * (k + 0.5) / merlons
        m = R('Z', a) @ T(rt * 1.05, 0, h + 0.24 + 0.15)
        prim_box(bm, (0.2 * r / 1.0, 0.5 * r / 1.25 * (10 / merlons), 0.3), (0, 0, 0), mat=m)
    p.part(bm, [mul(stone, 1.04)], mods=[BEV(0.03, 2, 40)], smooth=35, nz=0.05)
    # roof: stacked scalloped tile rows (witch hat) + eave lip
    apex = h + 1.6 * r + 0.05
    zb = h + 0.3
    rows = 9 if r > 1 else 7
    r_eave = rt * 1.02
    for k in range(rows):
        t0 = k / rows
        t1 = (k + 1) / rows
        z0 = zb + (apex - zb) * t0 ** 1.0
        z1 = zb + (apex - zb) * t1 ** 1.0 + 0.04
        ra = r_eave * (1 - t0) ** 1.25 + 0.04
        rb = r_eave * (1 - t1) ** 1.25
        lobes = max(6, int(seg * (1 - t0) * 0.75))

        def zfn(th, z, rad, z0=z0, lobes=lobes):
            if abs(z - z0) < 1e-6:
                return z - 0.035 * (1 - abs(math.cos(lobes * th / 2)))
            return z
        bm = bm_new()
        if k == rows - 1:
            lathe(bm, [(ra, z0), (ra * 0.9, z0 + 0.04), (0, apex)], seg, zfn=zfn, cap_bot=False)
        else:
            lathe(bm, [(ra, z0), (ra * 0.96, z0 + 0.03), (rb, z1)], seg, zfn=zfn, cap_bot=False, cap_top=False)
        p.part(bm, [mul(roofc, 1.0 if k % 2 else 0.93)], smooth=60, seed=k,
               colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.25 * max(0.0, n.z)))
    bm = bm_new()
    lathe(bm, [(r_eave + 0.02, zb - 0.02), (r_eave + 0.06, zb + 0.03), (r_eave * 0.7, zb + 0.06)], seg, cap_top=False)
    p.part(bm, [mul(roofc, 0.7)], smooth=60)
    # apex collar (the flag pole stands here)
    bm = bm_new()
    lathe(bm, [(0, apex - 0.1), (0.09, apex - 0.1), (0.1, apex - 0.03), (0.06, apex + 0.02), (0, apex + 0.03)], 12)
    p.part(bm, [hexc("#F3C21E")], smooth=40)
    # arched windows (front + two around), stone frames, glowing panes
    def arch(w, hh, n=8):
        pts = [(w / 2, 0), (w / 2, hh - w / 2)]
        for j in range(1, n):
            a = math.pi * j / n
            pts.append((math.cos(a) * w / 2, hh - w / 2 + math.sin(a) * w / 2))
        pts += [(-w / 2, hh - w / 2), (-w / 2, 0)]
        return pts
    wz = h * 0.62
    for a in (-math.pi / 2, -math.pi / 2 + TAU / 3, -math.pi / 2 - TAU / 3):
        rad = r * (1.0 - 0.05 * wz / h)
        m = R('Z', a + math.pi / 2) @ T(0, -rad + 0.02, wz - 0.2)
        ww, hh = 0.2 * r / 1.0 + 0.05, 0.45 * r / 1.0 + 0.05
        bm = bm_new()
        pts = arch(ww + 0.12, hh + 0.06)
        path = [(x, 0, z) for x, z in reversed(pts)]
        sweep(bm, path, 0.045, 5, cap_start=True, cap_end=True)
        p.part(bm, [light], smooth=180, mat=m @ T(0, -0.03, -0.03))
        bm = bm_new()
        extrude_poly(bm, arch(ww, hh), 0.02, mat=T(0, 0.0, 0) @ R('X', math.pi / 2))
        p.part(bm, [hexc("#FFD27A")], glow=True, mat=m,
               colfn=lambda pp, n, c, pi: mix(c, hexc("#FFF0B8"), max(0.0, 1 - pp.z * 3) * 0.4))
        # sill
        bm = bm_new()
        prim_box(bm, (ww + 0.2, 0.12, 0.06), (0, -0.05, -0.03))
        p.part(bm, [light], mods=[BEV(0.015, 1, 40)], smooth=35, mat=m)
    # arrow slits lower down
    for a in (-math.pi / 2 + 1.0, -math.pi / 2 - 1.0, math.pi / 2):
        zz = h * 0.32
        rad = r * (1.0 - 0.05 * zz / h)
        m = R('Z', a + math.pi / 2) @ T(0, -rad + 0.015, zz)
        bm = bm_new()
        prim_box(bm, (0.14, 0.05, 0.42), (0, -0.01, 0))
        p.part(bm, [light], mods=[BEV(0.015, 1, 40)], smooth=35, mat=m)
        bm = bm_new()
        prim_box(bm, (0.05, 0.03, 0.32), (0, -0.03, 0))
        p.part(bm, [hexc("#2A2630")], smooth=35, mat=m, ao=0.0)
    if door:
        # arched oak door with iron bands at the base (above the sunk part)
        m = R('Z', 0) @ T(0, -r * 1.0 + 0.02, sunk + 0.25)
        bm = bm_new()
        pts = arch(0.7, 1.0)
        sweep(bm, [(x, 0, z) for x, z in reversed(pts)], 0.07, 6)
        p.part(bm, [light], smooth=180, mat=m @ T(0, -0.04, -0.02), nz=0.05)
        bm = bm_new()
        extrude_poly(bm, arch(0.6, 0.94), 0.06, mat=R('X', math.pi / 2))
        p.part(bm, [hexc("#7A4E2C")], mods=[BEV(0.012, 1, 40)], smooth=35, mat=m @ T(0, 0.02, 0), nz=0.08, nzf=12,
               colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.15 * abs(math.sin(pp.x * 26))))
        bm = bm_new()
        for z in (0.22, 0.62):
            prim_box(bm, (0.62, 0.03, 0.06), (0, -0.065, z))
        prim_uvsphere(bm, 0.04, 8, 5, center=(0.18, -0.08, 0.45))
        p.part(bm, [hexc("#3A3640")], smooth=40, mat=m)
        # steps
        bm = bm_new()
        prim_box(bm, (0.9, 0.3, 0.1), (0, -r * 1.12 - 0.1, sunk + 0.05))
        prim_box(bm, (0.8, 0.2, 0.1), (0, -r * 1.08 - 0.06, sunk + 0.15))
        p.part(bm, [mul(stone, 0.95)], mods=[BEV(0.02, 1, 40)], smooth=35, nz=0.05)
    return p


@model("wall_a")
def wall_a(name):
    return _wall(name, True, 3)


@model("wall_b")
def wall_b(name):
    return _wall(name, False, 7)


def _wall(name, merlon, seed):
    """Castle wall segment 1.12 wide (X), 0.7 deep, 1.6 tall, stone bricks over a mortar core.
    wall_a carries a merlon on top (dress.gd puts one on every other segment). Stone = tint (ref #9A94A2)."""
    p = Prop(name, ao=0.65, ao_dist=0.5)
    r = rnd(seed)
    stone = hexc("#9A94A2", TINT)
    bm = bm_new()
    prim_box(bm, (1.1, 0.6, 1.56), (0, 0, 0.78))
    p.part(bm, [mul(hexc("#9A94A2", TINT), 0.62)], smooth=35)
    bm = bm_new()
    lay = pal_layer(bm)
    rows = 4
    rh = 1.52 / rows
    for k in range(rows):
        widths = [0.56, 0.56] if k % 2 == 0 else [0.28, 0.56, 0.28]
        x = -0.56
        for w in widths:
            for side in (-1, 1):
                sz = (w - 0.03, 0.34, rh - 0.03)
                c = (x + w / 2 + r.uniform(-0.006, 0.006), side * 0.18 + r.uniform(-0.01, 0.01), 0.02 + rh * (k + 0.5))
                m = T(*c) @ R('Z', r.uniform(-0.02, 0.02))
                for f in prim_box(bm, sz, (0, 0, 0), mat=m):
                    f[lay] = r.randrange(4)
            x += w
    # cap stones (walkway)
    for j in range(2):
        for f in prim_box(bm, (0.545, 0.76, 0.1), (-0.28 + 0.56 * j, 0, 1.58)):
            f[lay] = 4
    cols = [stone, mul(stone, 0.92), mul(stone, 1.06), mul(stone, 0.97), mul(stone, 1.1)]

    def colfn(pp, n, c, pi):
        if pp.z < 0.45:
            v = noise.noise(pp * 4 + Vector((seed, 0, 0)))
            if v > -0.1:
                return mix(c, hexc("#6E9A3E"), min(0.7, (0.45 - pp.z) * 2.5) * min(1.0, (v + 0.1) * 3))[:3] + (0.0,)
        return c
    p.part(bm, cols, mods=[BEV(0.03, 1, 40)], smooth=35, nz=0.05, nzf=6, colfn=colfn)
    if merlon:
        bm = bm_new()
        lay = pal_layer(bm)
        for f in prim_box(bm, (0.5, 0.66, 0.2), (0, 0, 1.73)):
            f[lay] = 0
        for f in prim_box(bm, (0.48, 0.64, 0.17), (0.01, 0, 1.93)):
            f[lay] = 1
        p.part(bm, [mul(stone, 1.04), mul(stone, 0.96)], mods=[BEV(0.03, 2, 40)], smooth=35, nz=0.05)
    return p


@model("hay_bale")
def hay_bale(name):
    """Round straw bale standing up (r 0.45, h 0.55), twine bands, stray straws, spiral top."""
    p = Prop(name, ao=0.55, ao_dist=0.35)
    straw = hexc("#E2C468")
    top = hexc("#F0D884")
    prof = [(0, 0.0), (0.38, 0.0), (0.43, 0.03), (0.45, 0.09), (0.455, 0.275), (0.45, 0.46), (0.43, 0.52), (0.38, 0.55),
            (0.25, 0.555), (0.12, 0.56), (0, 0.56)]
    bm = bm_new()
    lathe(bm, prof, 28, rfn=lambda th, z, rr: rr * (1 + 0.015 * math.sin(th * 23 + z * 40)))
    displace(bm, 0.012, 14, seed=4)

    def colfn(pp, n, c, pi):
        rad = math.hypot(pp.x, pp.y)
        ang = math.atan2(pp.y, pp.x)
        if n.z > 0.6:
            s = math.sin(rad * 55 - ang)
            return mul(mix(c, top, 0.7), 0.9 + 0.12 * s)
        s = math.sin(pp.z * 70 + ang * 3)
        return mul(c, 0.92 + 0.1 * s)
    p.part(bm, [straw], smooth=180, colfn=colfn)
    bm = bm_new()
    for z in (0.17, 0.39):
        lathe(bm, [(0.458, z - 0.018), (0.468, z), (0.458, z + 0.018)], 28, cap_top=False, cap_bot=False)
    p.part(bm, [hexc("#B05A3A")], smooth=180)
    bm = bm_new()
    r = rnd(9)
    for k in range(10):
        a = r.uniform(0, TAU)
        z = r.uniform(0.05, 0.5)
        b = Vector((math.cos(a) * 0.44, math.sin(a) * 0.44, z))
        d = Vector((math.cos(a + r.uniform(-1, 1)), math.sin(a + r.uniform(-1, 1)), r.uniform(-0.6, 0.6))).normalized()
        side = d.cross(Vector((0, 0, 1))).normalized() * 0.008
        strip(bm, [[b - side, b + side], [b + d * 0.12, b + d * 0.12]])
    p.part(bm, [mul(top, 1.05)], smooth=180)
    return p


@model("target")
def target(name):
    """Archery target: straw boss with painted rings on an A-frame easel, one arrow in it.
    Centre 0.9 m up, face toward the front."""
    p = Prop(name, ao=0.6, ao_dist=0.5)
    cols = [hexc("#F3C21E"), hexc("#3E7FE0"), hexc("#E8473A"), hexc("#FFFFFF"), hexc("#D8B870")]
    radii = [0.18, 0.32, 0.46, 0.6]
    prof = [(0, 0.06, 0)]
    for i, rr in enumerate(radii):
        prof.append((rr - 0.012, 0.06, i))
        prof.append((rr, 0.058, i + 1 if i < 3 else 3))
    prof += [(0.625, 0.04, 4), (0.63, 0.0, 4), (0.625, -0.04, 4), (0.6, -0.06, 4), (0, -0.06, 4)]
    bm = bm_new()
    lathe(bm, prof, 36, rfn=lambda th, z, rr: rr * (1 + 0.006 * math.sin(th * 17)) if rr > 0.59 else rr)
    p.part(bm, cols, mat=T(0, 0, 0.9) @ R('X', math.pi / 2), smooth=50, nz=0.03, nzf=9)
    wood = hexc("#8A5A34")
    bm = bm_new()
    for sx in (-0.42, 0.42):
        sweep(bm, [(sx * 1.25, -0.25, 0.0), (sx, 0.02, 1.5)], [0.045, 0.04], 6)
    sweep(bm, [(0, 0.75, 0.0), (0, 0.1, 1.45)], [0.045, 0.04], 6)
    sweep(bm, [(-0.55, -0.12, 0.45), (0.55, -0.12, 0.45)], 0.035, 6)
    p.part(bm, [wood], smooth=180, colfn=bark(wood, hexc("#5A3A20")))
    # arrow
    bm = bm_new()
    d = Vector((0.15, -0.95, 0.12)).normalized()
    a0 = Vector((0.1, -0.06, 0.98))
    sweep(bm, [a0, a0 + d * 0.65], 0.012, 5)
    p.part(bm, [hexc("#C8A06A")], smooth=180)
    bm = bm_new()
    tail = a0 + d * 0.6
    for k in range(3):
        rot = Matrix.Rotation(TAU * k / 3, 4, d)
        side = (rot @ Vector((0, 0, 1, 0))).to_3d() * 0.05
        strip(bm, [[tail, tail + side], [tail + d * 0.1, tail + d * 0.1 + side * 0.8]])
    p.part(bm, [hexc("#E8473A")], smooth=180)
    return p


# ================================================================== PIER / BEACH

@model("lighthouse")
def lighthouse(name):
    """Striped lighthouse (dress.gd _pier): stone plinth, tapering red/white tower, gallery with
    railing, lamp room (glow, centre 4.8 m where board_world.gd hangs the beam), dark dome."""
    p = Prop(name, ao=0.6, ao_dist=0.8)
    red, white = hexc("#E8473A"), hexc("#F4F1EA")
    dark = hexc("#3A3A48")
    # plinth stones
    bm = bm_new()
    lay = pal_layer(bm)
    for k in range(12):
        a = TAU * k / 12
        for f in prim_box(bm, (0.5, 0.32, 0.32), (0, 0, 0), mat=R('Z', a) @ T(0.9, 0, 0.13) @ R('Z', 0.0)):
            f[lay] = k % 3
    p.part(bm, [hexc("#B9AFA4"), hexc("#A89E94"), hexc("#C8C0B4")], mods=[BEV(0.04, 1, 40)], smooth=35, nz=0.05)
    prof = [(0.98, 0.0, 0), (0.98, 0.32, 0), (0.92, 0.34, 0)]
    z = 0.34
    k = 0
    while z < 4.5 - 1e-6:
        z1 = min(4.5, z + 0.9)
        r0 = 0.9 - 0.3 * (z / 4.5) ** 1.15
        r1 = 0.9 - 0.3 * (z1 / 4.5) ** 1.15
        c = 1 + (k % 2)
        prof += [(r0 - 0.01, z + 0.02, c), (r0, z + 0.04, c), (r1, z1 - 0.04, c), (r1 - 0.012, z1 - 0.01, c)]
        z = z1
        k += 1
    prof += [(0.6, 4.5, 2), (0, 4.5, 2)]
    bm = bm_new()
    lathe(bm, prof, 24, cap_bot=False)
    p.part(bm, [hexc("#B9AFA4"), white, red], smooth=40, nz=0.03, nzf=3)
    # door + two windows (painted glass)
    bm = bm_new()
    extrude_poly(bm, [(-0.18, 0), (0.18, 0), (0.18, 0.5), (0.1, 0.62), (-0.1, 0.62), (-0.18, 0.5)], 0.06,
                 mat=T(0, -0.86, 0.34) @ R('X', math.pi / 2) @ R('Z', 0))
    p.part(bm, [hexc("#3E62C8")], mods=[BEV(0.012, 1, 40)], smooth=35)
    for zz, a in ((1.9, -math.pi / 2), (3.2, -math.pi / 2 + 0.9)):
        rad = 0.9 - 0.3 * (zz / 4.5) ** 1.15
        m = R('Z', a + math.pi / 2) @ T(0, -rad + 0.01, zz)
        bm = bm_new()
        prim_box(bm, (0.24, 0.06, 0.34), (0, -0.01, 0))
        p.part(bm, [white], mods=[BEV(0.02, 1, 40)], smooth=35, mat=m)
        bm = bm_new()
        prim_box(bm, (0.16, 0.04, 0.26), (0, -0.03, 0))
        p.part(bm, [hexc("#2E4A7A")], smooth=35, mat=m, colfn=lambda pp, n, c, pi: mix(c, hexc("#9CC8F4"), max(0.0, pp.z - 1.8) * 0.0 + 0.25))
    # gallery: corbels, deck, railing
    bm = bm_new()
    for k in range(16):
        a = TAU * k / 16
        prim_box(bm, (0.2, 0.08, 0.14), (0, 0, 0), mat=R('Z', a) @ T(0.66, 0, 4.42) @ R('Y', 0.5))
    p.part(bm, [white], mods=[BEV(0.015, 1, 40)], smooth=35)
    bm = bm_new()
    lathe(bm, [(0, 4.5), (0.86, 4.5), (0.88, 4.54), (0.86, 4.6), (0, 4.6)], 28)
    p.part(bm, [dark], smooth=40)
    bm = bm_new()
    for k in range(16):
        a = TAU * k / 16
        sweep(bm, [(math.cos(a) * 0.8, math.sin(a) * 0.8, 4.6), (math.cos(a) * 0.8, math.sin(a) * 0.8, 4.92)], 0.018, 5)
    ring = [(math.cos(TAU * j / 28) * 0.8, math.sin(TAU * j / 28) * 0.8, 4.92) for j in range(29)]
    sweep(bm, ring, 0.028, 6, cap_start=False, cap_end=False)
    ring2 = [(math.cos(TAU * j / 28) * 0.8, math.sin(TAU * j / 28) * 0.8, 4.76) for j in range(29)]
    sweep(bm, ring2, 0.016, 5, cap_start=False, cap_end=False)
    p.part(bm, [dark], smooth=180)
    # lamp room: frame + glass (glow) + lamp core
    bm = bm_new()
    lathe(bm, [(0.56, 4.6), (0.56, 4.66), (0.52, 4.68)], 24, cap_bot=False, cap_top=False)
    lathe(bm, [(0.52, 5.12), (0.58, 5.14), (0.58, 5.2)], 24, cap_bot=False, cap_top=False)
    for k in range(8):
        a = TAU * k / 8
        prim_box(bm, (0.05, 0.05, 0.48), (0, 0, 0), mat=R('Z', a) @ T(0.51, 0, 4.9))
    p.part(bm, [dark], mods=[BEV(0.012, 1, 40)], smooth=40)
    bm = bm_new()
    lathe(bm, [(0.5, 4.66), (0.5, 5.14)], 24, cap_bot=False, cap_top=False)
    p.part(bm, [hexc("#FFF0A8")], glow=True, colfn=lambda pp, n, c, pi: mix(c, hexc("#FFFFFF"), max(0.0, 1 - abs(pp.z - 4.85) * 4) * 0.5))
    bm = bm_new()
    prim_ico(bm, 0.2, 2, center=(0, 0, 4.85), scale=(1, 1, 1.15))
    p.part(bm, [hexc("#FFFFFF")], glow=True)
    # dome roof with vent and spike
    bm = bm_new()
    prof = [(0.7, 5.18), (0.72, 5.22)]
    for j in range(1, 8):
        a = math.pi / 2 * j / 8
        prof.append((0.68 * math.cos(a), 5.22 + 0.55 * math.sin(a)))
    prof += [(0.1, 5.78), (0.12, 5.86), (0.0, 5.92)]
    lathe(bm, prof, 24, cap_bot=True)
    p.part(bm, [dark], smooth=50, colfn=lambda pp, n, c, pi: mul(c, 0.9 + 0.35 * max(0.0, n.z)))
    bm = bm_new()
    prim_uvsphere(bm, 0.07, 10, 6, center=(0, 0, 5.98))
    sweep(bm, [(0, 0, 6.0), (0, 0, 6.25)], [0.02, 0.0], 5)
    p.part(bm, [hexc("#F3C21E")], smooth=60)
    return p


@model("palm_a")
def palm_a(name):
    return _palm(name, 0.42, 5)


@model("palm_b")
def palm_b(name):
    return _palm(name, 0.18, 9)


def _palm(name, lean, seed):
    """Palm: curved ringed trunk (~2.75 m), coconuts, eight drooping serrated fronds, one dry frond."""
    p = Prop(name, ao=0.6, ao_dist=0.6)
    r = rnd(seed)
    H = 2.75
    segs = 6
    pts, rad = [], []
    n = segs * 4

    def pos(t):
        return Vector((lean * H * 0.5 * t ** 1.7, lean * H * 0.12 * t ** 2, H * t * (1 - 0.06 * t)))
    for i in range(n + 1):
        t = i / n
        f = (i % 4) / 4.0
        pts.append(pos(t))
        rad.append(0.17 * (1 - 0.38 * t) * (0.9 + 0.16 * f ** 2) * (1.25 if i == 0 else 1.0))
    bm = bm_new()
    sweep(bm, pts, rad, 12, cap_start=False, rfn=lambda th, t, rr: rr * (1 + 0.04 * math.sin(th * 5 + t * 20)))

    def tcol(pp, nn, c, pi):
        t = pp.z / H
        ring = (t * segs) % 1.0
        k = 0.78 + 0.3 * ring ** 1.5
        return mul(c, k * (1 + 0.06 * noise.noise(pp * 9)))
    p.part(bm, [hexc("#9C7448")], smooth=180, colfn=tcol)
    top = pos(1.0)
    # crown knob and coconuts
    bm = bm_new()
    prim_ico(bm, 0.16, 2, center=tuple(top + Vector((0, 0, 0.02))), scale=(1, 1, 0.8))
    p.part(bm, [hexc("#6B4A2A")], smooth=180, nz=0.1, nzf=12)
    bm = bm_new()
    for k in range(3):
        a = TAU * k / 3 + 0.4
        prim_ico(bm, 0.11, 2, center=tuple(top + Vector((math.cos(a) * 0.13, math.sin(a) * 0.13, -0.1))), scale=(1, 1, 1.1))
    p.part(bm, [hexc("#5A3E22")], smooth=180, nz=0.08, nzf=15)
    # fronds
    greens = [hexc("#4FA34A"), hexc("#3E8E3C")]
    for k in range(8):
        a = TAU * k / 8 + r.uniform(-0.15, 0.15)
        d = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-d.y, d.x, 0))
        L = 1.5 * r.uniform(0.9, 1.1)
        rise = r.uniform(0.25, 0.45)
        rows = []
        m = 14
        for j in range(m + 1):
            t = j / m
            c = top + d * (L * t) + Vector((0, 0, rise * math.sin(math.pi * t * 0.75) - 0.95 * t ** 2.2))
            w = 0.3 * math.sin(math.pi * min(1.0, t * 1.08)) ** 0.7
            if j % 2 == 1:
                w *= 0.62     # serrated leaflet notches
            fold = Vector((0, 0, 0.05 * w / 0.3))
            if j == m:
                rows.append([c, c, c])
            else:
                rows.append([c - side * w - fold, c + Vector((0, 0, 0.01)), c + side * w - fold])
        bm = bm_new()
        strip(bm, rows)
        g = greens[k % 2]

        def fcol(pp, nn, cc, pi, top=top, L=L):
            t = min(1.0, (pp - top).length / L)
            return mix(mul(cc, 0.62), mul(cc, 1.15), t ** 0.6)
        p.part(bm, [g], smooth=180, colfn=fcol, seed=k)
        bm = bm_new()
        sweep(bm, [rr_[1] for rr_ in rows[:-1]], [0.022 * (1 - j / m) + 0.005 for j in range(m)], 4)
        p.part(bm, [hexc("#8AC25A")], smooth=180)
    # one dry hanging frond
    a = r.uniform(0, TAU)
    d = Vector((math.cos(a), math.sin(a), 0))
    side = Vector((-d.y, d.x, 0))
    rows = []
    for j in range(7):
        t = j / 6
        c = top + d * (0.25 + 0.2 * t) + Vector((0, 0, -0.1 - 0.75 * t))
        w = 0.14 * math.sin(math.pi * min(1.0, t * 1.1)) ** 0.7
        rows.append([c - side * w, c, c + side * w] if j < 6 else [c, c, c])
    bm = bm_new()
    strip(bm, rows)
    p.part(bm, [hexc("#B8915A")], smooth=180, grad=(0.75, 1.05))
    return p


@model("crate")
def crate(name):
    """Wooden crate 0.6 m: planked faces, edge battens, diagonal braces, nail heads."""
    p = Prop(name, ao=0.6, ao_dist=0.35)
    s = 0.6
    bm = bm_new()
    prim_box(bm, (s - 0.04, s - 0.04, s - 0.04), (0, 0, s / 2))
    p.part(bm, [hexc("#7A5A36")], smooth=35)
    bm = bm_new()
    lay = pal_layer(bm)
    for face in range(6):
        if face < 4:
            rot = R('Z', face * math.pi / 2)
        elif face == 4:
            rot = R('X', math.pi / 2)
        else:
            rot = R('X', -math.pi / 2)
        for k in range(3):
            m = T(0, 0, s / 2) @ rot @ T(0, -(s / 2 - 0.02), 0)
            off = (-0.18 + 0.18 * k)
            if face < 4:
                b = prim_box(bm, (s - 0.12, 0.03, 0.16), (0, 0, off), mat=m)
            else:
                b = prim_box(bm, (0.16, 0.03, s - 0.12), (off, 0, 0), mat=m)
            for f in b:
                f[lay] = (face + k) % 3
    p.part(bm, [hexc("#C89A62"), hexc("#B88A56"), hexc("#D0A46C")], smooth=35, nz=0.08, nzf=14,
           colfn=lambda pp, n, c, pi: mul(c, 0.92 + 0.08 * math.sin((pp.x + pp.y + pp.z) * 60)))
    bm = bm_new()
    h = s / 2 - 0.03
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim_box(bm, (0.07, 0.07, s), (sx * h, sy * h, s / 2))
            prim_box(bm, (s, 0.07, 0.07), (0, sx * h, s / 2 + sy * h))
            prim_box(bm, (0.07, s - 0.14, 0.07), (sx * h, 0, s / 2 + sy * h))
    for sy in (-1, 1):
        prim_box(bm, (0.7, 0.035, 0.07), (0, 0, 0), mat=T(0, sy * (s / 2 + 0.005), s / 2) @ R('Y', sy * 0.79))
    p.part(bm, [hexc("#9A6E42")], mods=[BEV(0.012, 1, 40)], smooth=35, nz=0.08, nzf=10)
    bm = bm_new()
    for sx in (-1, 1):
        for sz in (-1, 1):
            prim_box(bm, (0.025, 0.012, 0.025), (sx * h, -(s / 2 + 0.006), s / 2 + sz * h))
    p.part(bm, [hexc("#5A5A62")], smooth=35)
    return p


@model("barrel")
def barrel(name):
    """Stave barrel (0.6 m footprint like the crates): bulged staves, three iron hoops, planked lid."""
    p = Prop(name, ao=0.6, ao_dist=0.35)
    H = 0.62
    seg = 18
    prof = [(0, 0.0), (0.24, 0.0)]
    for j in range(9):
        t = j / 8
        prof.append((0.25 + 0.05 * math.sin(math.pi * t), 0.01 + (H - 0.02) * t))
    prof += [(0.245, H), (0.22, H - 0.02), (0, H - 0.02)]
    bm = bm_new()
    lathe(bm, prof, seg, rfn=lambda th, z, rr: rr - 0.006 * (abs(math.cos(th * seg / 2)) ** 8))

    def pfn(c, n, col, pi):
        if n.z > 0.8:
            return mul(col, 0.9 + 0.12 * math.sin(c.x * 60))
        ang = math.atan2(c.y, c.x)
        st = int((ang + math.pi) / TAU * seg)
        v = math.sin(st * 91.7) * 43758.5
        return mul(col, 0.88 + 0.18 * (v - math.floor(v)))
    p.part(bm, [hexc("#B88A56")], smooth=50, pfn=pfn, nz=0.05, nzf=20)
    bm = bm_new()
    for z in (0.08, H / 2, H - 0.08):
        t = (z - 0.01) / (H - 0.02)
        rr = 0.25 + 0.05 * math.sin(math.pi * t) + 0.008
        lathe(bm, [(rr - 0.004, z - 0.03), (rr, z - 0.025), (rr, z + 0.025), (rr - 0.004, z + 0.03)], seg,
              cap_top=False, cap_bot=False)
    p.part(bm, [hexc("#4A4650")], smooth=50, colfn=lambda pp, n, c, pi: mul(c, 1.0 + 0.3 * max(0.0, n.z)))
    return p


@model("umbrella")
def umbrella(name):
    """Beach umbrella: striped pole, scalloped red/white canopy with ribs, finial."""
    p = Prop(name, ao=0.5, ao_dist=0.5)
    bm = bm_new()
    lathe(bm, [(0.05, -0.1), (0.04, 0.0), (0.035, 1.55), (0, 1.56)], 8)
    p.part(bm, [hexc("#F4F1EA"), hexc("#3E7FE0")], smooth=60,
           pfn=lambda c, n, col, pi: hexc("#3E7FE0") if int(c.z / 0.22) % 2 else hexc("#F4F1EA"))
    panels = 8
    prof = []
    for j in range(9):
        t = j / 8
        prof.append((0.92 * t, 1.78 - 0.36 * t ** 1.3))
    prof.append((0.93, 1.38))
    bm = bm_new()
    lathe(bm, prof, panels * 4, cap_bot=False, cap_top=False,
          rfn=lambda th, z, rr: rr * (1 - 0.05 * (1 - abs(math.cos(panels * th / 2))) * (rr / 0.92)),
          zfn=lambda th, z, rr: z + 0.04 * (1 - abs(math.cos(panels * th / 2))) * (rr / 0.92) ** 2)
    p.part(bm, [hexc("#E8473A"), hexc("#FFF6E0")], smooth=180,
           pfn=lambda c, n, col, pi: hexc("#E8473A") if int(((math.atan2(c.y, c.x) + TAU) % TAU) / (TAU / panels)) % 2 == 0 else hexc("#FFF6E0"),
           colfn=lambda pp, n, c, pi: mul(c, 0.9 + 0.12 * max(0.0, n.z)))
    bm = bm_new()
    for k in range(panels):
        a = TAU * k / panels
        sweep(bm, [(0, 0, 1.2), (math.cos(a) * 0.86, math.sin(a) * 0.86, 1.39)], 0.012, 4)
    p.part(bm, [hexc("#D8D4CC")], smooth=180)
    bm = bm_new()
    prim_uvsphere(bm, 0.06, 10, 6, center=(0, 0, 1.82))
    p.part(bm, [hexc("#F3C21E")], smooth=180)
    return p


@model("rowboat")
def rowboat(name):
    """Small rowboat (2.2 m long along Y): planked hull, gunwale, two seats, oars. Hull = tint."""
    p = Prop(name, ao=0.6, ao_dist=0.5)
    rows_o, rows_i = [], []
    m = 12
    for i in range(m + 1):
        y = -1.1 + 2.2 * i / m
        u = y / 1.1
        w = 0.5 * max(0.0, 1 - abs(u) ** 2.2) ** 0.55 + 0.01
        d = 0.32 * max(0.0, 1 - abs(u) ** 3) ** 0.4 + 0.02
        sheer = 0.5 + 0.12 * u ** 2
        sec_o, sec_i = [], []
        for j in range(9):
            a = math.pi * j / 8
            x = -math.cos(a) * w
            z = sheer - math.sin(a) * d
            sec_o.append((x, y, z))
            sec_i.append((x * 0.9, y * 0.97, z + 0.04 * math.sin(a) + 0.01))
        rows_o.append(sec_o)
        rows_i.append(sec_i)
    bm = bm_new()
    strip(bm, rows_o)
    p.part(bm, [hexc("#FFFFFF", TINT)], smooth=180,
           colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.15 * abs(math.sin((pp.z - 0.2) * 38))))
    bm = bm_new()
    strip(bm, rows_i)
    p.part(bm, [hexc("#C89A66")], smooth=180, colfn=lambda pp, n, c, pi: mul(c, 0.9 + 0.1 * math.sin(pp.x * 50)))
    bm = bm_new()
    for side in (0, 8):
        sweep(bm, [rows_o[i][side] for i in range(m + 1)], 0.03, 5)
    p.part(bm, [hexc("#F4F1EA")], smooth=180)
    bm = bm_new()
    for y in (-0.35, 0.4):
        prim_box(bm, (0.82 if abs(y) < 0.38 else 0.8, 0.22, 0.04), (0, y, 0.42))
    p.part(bm, [hexc("#A87A4C")], mods=[BEV(0.012, 1, 40)], smooth=35)
    bm = bm_new()
    for sx in (-1, 1):
        sweep(bm, [(sx * 0.45, -0.3, 0.5), (sx * 0.6, 0.6, 0.42)], 0.02, 5)
        prim_box(bm, (0.04, 0.32, 0.12), (sx * 0.62, 0.7, 0.41))
    p.part(bm, [hexc("#C8A06A")], smooth=60)
    return p


@model("fishing_boat")
def fishing_boat(name):
    """Little fishing boat (3.4 long along Godot +Z): round-bilged hull = tint, white wheelhouse
    with windows, a mast with a boom, a net heap, buoys on the rail and a red waterline."""
    p = Prop(name, ao=0.6, ao_dist=0.6)
    L, B = 3.4, 1.3
    rows = []
    for i in range(13):
        u = i / 12
        y = -L / 2 + L * u
        w = B / 2 * (math.sin(math.pi * min(1.0, u * 1.05)) ** 0.55 if u < 0.95 else 0.25)
        w = max(0.04, w)
        bow = max(0.0, u - 0.7) / 0.3
        row = []
        for j in range(9):
            a = math.pi * j / 8
            row.append((math.cos(a) * w, -y, -0.45 * math.sin(a) ** 1.4 + 0.55 + 0.25 * bow * bow))
        rows.append(row)
    bm = bm_new()
    strip(bm, rows)
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    p.part(bm, [hexc("#E8E8E8", TINT)], smooth=180,
           colfn=lambda pp, n, c, pi: hexc("#C8303A", 0) if pp.z < 0.2 else (mul(c, 0.8) if 0.42 < pp.z < 0.5 else c))
    bm = bm_new()
    drows = []
    for i in range(13):
        u = i / 12
        y = -L / 2 + L * u
        w = B / 2 * (math.sin(math.pi * min(1.0, u * 1.05)) ** 0.55 if u < 0.95 else 0.25)
        w = max(0.04, w) * 0.92
        bow = max(0.0, u - 0.7) / 0.3
        z = 0.5 + 0.25 * bow * bow
        drows.append([(-w, -y, z), (w, -y, z)])
    strip(bm, drows)
    p.part(bm, [hexc("#B88A56")], smooth=35, colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.15 * (int(pp.x * 14) % 2)))
    bm = bm_new()
    prim_box(bm, (0.9, 0.9, 0.8), (0, 0.35, 0.9))
    p.part(bm, [hexc("#F4F1EA")], mods=[BEV(0.04, 2, 40)], smooth=35)
    bm = bm_new()
    prim_box(bm, (1.05, 1.05, 0.08), (0, 0.35, 1.34))
    p.part(bm, [hexc("#3E7FE0")], mods=[BEV(0.02, 1, 40)], smooth=35)
    bm = bm_new()
    for x in (-0.25, 0.25):
        prim_box(bm, (0.3, 0.02, 0.24), (x, -0.105, 1.02))
    for y in (0.15, 0.55):
        prim_box(bm, (0.02, 0.24, 0.24), (0.455, y, 1.02))
        prim_box(bm, (0.02, 0.24, 0.24), (-0.455, y, 1.02))
    p.part(bm, [hexc("#FFD27A")], glow=True)
    bm = bm_new()
    sweep(bm, [Vector((0, 1.1, 0.5)), Vector((0, 1.1, 2.6))], [0.045, 0.03], 6)
    sweep(bm, [Vector((0, 1.1, 1.0)), Vector((0, -0.6, 0.85))], [0.03, 0.025], 5)
    p.part(bm, [hexc("#6A4428")], smooth=180)
    bm = meta_bm([((0.1, -0.85, 0.62), 0.32, (1.3, 1, 0.5)), ((-0.15, -1.05, 0.6), 0.26, (1, 1.2, 0.5))], resolution=0.06)
    displace(bm, 0.03, 9.0, seed=4)
    p.part(bm, [hexc("#4A8A6A")], smooth=180, target=400, nz=0.2, nzf=30)
    bm = bm_new()
    for k, y in enumerate((-0.4, 0.0, 0.4)):
        prim_uvsphere(bm, 0.09, 8, 5, center=(0.6, y, 0.6))
    p.part(bm, [hexc("#F39A2A")], smooth=180)
    return p


@model("gull_perched")
def gull_perched(name):
    """A gull sitting on a post or roof (0.45 long along Godot +Z): white body and head,
    grey folded wings with black tips, yellow beak and legs."""
    p = Prop(name, ao=0.3, ao_dist=0.1)
    bm = bm_new()
    prim_uvsphere(bm, 0.12, 12, 8, center=(0, 0.02, 0.17), scale=(0.85, 1.6, 0.9))
    prim_uvsphere(bm, 0.075, 10, 7, center=(0, -0.15, 0.31))
    p.part(bm, [hexc("#F8F8F4")], smooth=180)
    bm = bm_new()
    for sx in (-1, 1):
        prim_uvsphere(bm, 0.1, 10, 6, center=(sx * 0.085, 0.07, 0.21), scale=(0.35, 1.8, 0.6))
    p.part(bm, [hexc("#9AA0AE")], smooth=180, colfn=lambda pp, n, c, pi: hexc("#2E2E38") if pp.y > 0.2 else c)
    bm = bm_new()
    lathe(bm, [(0.022, 0.0), (0.015, 0.06), (0.0, 0.08)], 6, mat=T(0, -0.22, 0.3) @ R('X', math.pi / 2))
    for sx in (-0.04, 0.04):
        prim_box(bm, (0.015, 0.015, 0.1), (sx, 0.02, 0.05))
    p.part(bm, [hexc("#F3C21E")], smooth=180)
    bm = bm_new()
    for sx in (-0.03, 0.03):
        prim_uvsphere(bm, 0.012, 6, 4, center=(sx, -0.21, 0.33))
    p.part(bm, [hexc("#1A1A20")])
    return p


@model("shell")
def shell(name):
    """Little scallop shell lying on the sand (~0.3 m)."""
    p = Prop(name, ao=0.3, ao_dist=0.1, cavity=0.5)
    rows = []
    for j in range(6):
        rr = 0.16 * j / 5
        row = []
        for i in range(15):
            a = -1.15 + 2.3 * i / 14
            rib = abs(math.sin(a * 7)) ** 0.7
            edge = rr * (1 + 0.04 * rib * (j / 5))
            z = 0.06 * (1 - (j / 5) ** 2) ** 0.8 + 0.008 * rib * (j / 5) + 0.004
            row.append((math.sin(a) * edge, -0.06 + math.cos(a) * edge, z))
        rows.append(row)
    bm = bm_new()
    strip(bm, rows)
    bm2 = bm_new()
    strip(bm2, [[(-0.05, -0.06, 0.03), (0.05, -0.06, 0.03)], [(-0.06, -0.1, 0.0), (0.06, -0.1, 0.0)]])
    p.part(bm, [hexc("#FFD8C8")], smooth=180,
           colfn=lambda pp, n, c, pi: mul(mix(c, hexc("#F2A07A"), 0.4 * max(0.0, math.sin(math.hypot(pp.x, pp.y + 0.06) * 70))), 1.0))
    p.part(bm2, [hexc("#F2B8A0")], smooth=180)
    return p


@model("starfish")
def starfish(name):
    """Puffy five-armed starfish (~0.36 m) with dotted bumps."""
    p = Prop(name, ao=0.3, ao_dist=0.1, cavity=0.6)
    rows = []
    n = 40
    fr = [0.0, 0.3, 0.6, 0.85, 1.0]
    for f in fr:
        row = []
        for i in range(n + 1):
            a = TAU * i / n
            arm = (0.5 + 0.5 * math.cos(5 * a)) ** 1.6
            rmax = 0.06 + 0.12 * arm
            z = (0.05 * (1 - f ** 2.2) * (0.55 + 0.45 * arm) + 0.004)
            row.append((math.cos(a) * rmax * f, math.sin(a) * rmax * f, z))
        rows.append(row)
    bm = bm_new()
    strip(bm, rows)
    p.part(bm, [hexc("#FF8A4A")], smooth=180,
           colfn=lambda pp, n, c, pi: mix(c, hexc("#FFD08A"), 0.6 if noise.noise(pp * 60) > 0.35 else 0.0))
    return p


# ================================================================== BOG

@model("cauldron")
def cauldron(name):
    """Witch's cauldron: round iron pot on stubby feet, rolled rim, ring handles, a small log fire;
    glowing bubbling brew, bubbles and a drip (glow)."""
    p = Prop(name, ao=0.65, ao_dist=0.5)
    iron = hexc("#2E2C36")
    prof = [(0, 0.18), (0.3, 0.18), (0.55, 0.26), (0.7, 0.42), (0.72, 0.52), (0.67, 0.68), (0.58, 0.8), (0.57, 0.85),
            (0.62, 0.87), (0.665, 0.9), (0.66, 0.95), (0.62, 0.975), (0.57, 0.96), (0.55, 0.92), (0.54, 0.8), (0, 0.79)]
    bm = bm_new()
    lathe(bm, prof, 28, cap_top=False, cap_bot=False)
    p.part(bm, [iron], smooth=60, nz=0.1, nzf=6,
           colfn=lambda pp, n, c, pi: mul(mix(c, hexc("#4A4060"), max(0.0, n.z) * 0.6), 1.0 + 0.35 * max(0.0, (pp.z - 0.86) * 8)))
    bm = bm_new()
    for k in range(3):
        a = TAU * k / 3 + 0.5
        d = Vector((math.cos(a), math.sin(a), 0))
        sweep(bm, [d * 0.42 + Vector((0, 0, 0.26)), d * 0.5 + Vector((0, 0, 0.1)), d * 0.56 + Vector((0, 0, 0.0))],
              [0.07, 0.06, 0.075], 7)
    for sx in (-1, 1):
        ring = [(sx * (0.66 + 0.09 + 0.09 * math.cos(TAU * j / 16)), 0.09 * math.sin(TAU * j / 16) * 0.0 + 0.0,
                 0.7 + 0.09 * math.sin(TAU * j / 16)) for j in range(17)]
        sweep(bm, ring, 0.022, 6, cap_start=False, cap_end=False)
    p.part(bm, [mul(iron, 1.2)], smooth=180)
    # logs and embers underneath
    bm = bm_new()
    r = rnd(4)
    for k in range(3):
        a = TAU * k / 3 + 0.2
        d = Vector((math.cos(a), math.sin(a), 0))
        sweep(bm, [d * -0.1 + Vector((0, 0, 0.07)), d * 0.75 + Vector((0, 0, 0.06))], 0.065, 7)
    p.part(bm, [hexc("#6A4428")], smooth=180, colfn=bark(hexc("#6A4428"), hexc("#3A2414")))
    bm = bm_new()
    for k in range(5):
        a = r.uniform(0, TAU)
        prim_ico(bm, r.uniform(0.04, 0.07), 1, center=(math.cos(a) * 0.25, math.sin(a) * 0.25, 0.06), scale=(1.3, 1, 0.6))
    p.part(bm, [hexc("#FF7A2A")], glow=True)
    # brew surface, bubbles, drip
    bm = bm_new()
    lathe(bm, [(0, 0.84), (0.2, 0.84), (0.4, 0.84), (0.555, 0.84)], 24, cap_top=False, cap_bot=False,
          zfn=lambda th, z, rr: z + 0.02 * math.sin(th * 3 + rr * 14) * (rr / 0.55))
    p.part(bm, [hexc("#7CFF6A")], glow=True,
           colfn=lambda pp, n, c, pi: mix(c, hexc("#E8FFB0"), max(0.0, 0.5 - math.hypot(pp.x, pp.y)) * 0.8))
    bm = bm_new()
    for k, (x, y, rr, z) in enumerate(((0.15, 0.1, 0.07, 0.88), (-0.2, -0.05, 0.05, 0.87), (0.05, -0.25, 0.045, 0.86),
                                       (-0.05, 0.12, 0.035, 1.02), (0.1, -0.05, 0.025, 1.12))):
        prim_ico(bm, rr, 1, center=(x, y, z))
    pts = [(0.63 * math.cos(-0.9), 0.63 * math.sin(-0.9), 0.95), (0.69 * math.cos(-0.9), 0.69 * math.sin(-0.9), 0.85),
           (0.7 * math.cos(-0.9), 0.7 * math.sin(-0.9), 0.7)]
    sweep(bm, pts, [0.035, 0.03, 0.0], 6)
    p.part(bm, [hexc("#A8FF8A")], glow=True)
    return p


# NOTE (Nov 29): assets/props/cypress.glb is now built by board/tools/props/build_cypress.gd
# (Godot, no Blender). Rebuilding "cypress" here would bring back the old stacked-pad tree.
@model("cypress_legacy")
def cypress(name):
    """Swamp bald cypress: wide fluted buttress, tall bare trunk, crooked limbs carrying flat
    drooping pads (a broad umbrella, not a cone), curtains of hanging moss, and knees."""
    p = Prop(name, ao=0.75, ao_dist=1.0)
    r = rnd(13)
    bark_c = hexc("#5E4A36")

    def rfn(th, z, rr):
        t = max(0.0, min(1.0, z / 1.1))
        flute = 0.9 * (1 - t) ** 2.4
        return rr * (1 + flute * (0.5 + 0.5 * math.cos(7 * th + 0.4 * math.sin(3 * th))) + 0.05 * math.sin(13 * th + z * 7))
    bm = bm_new()
    lathe(bm, [(0.46, -0.1), (0.44, 0.0), (0.32, 0.18), (0.24, 0.45), (0.19, 0.9), (0.165, 1.6), (0.14, 2.4), (0.11, 3.1), (0.06, 3.6), (0.0, 3.7)], 20,
          rfn=rfn, cap_bot=False)
    p.part(bm, [bark_c], smooth=180, colfn=bark(bark_c, hexc("#3A2C20")), grad=(0.62, 1.05))
    # knees poking out of the mud
    bm = bm_new()
    for k in range(6):
        a = TAU * k / 6 + r.uniform(-0.4, 0.4)
        d = r.uniform(0.75, 1.25)
        h = r.uniform(0.14, 0.32)
        lathe(bm, [(0.1, -0.05), (0.09, 0.0), (0.055, h * 0.7), (0.02, h * 0.95), (0.0, h)], 7, mat=T(math.cos(a) * d, math.sin(a) * d, 0))
    p.part(bm, [mul(bark_c, 1.08)], smooth=180, grad=(0.7, 1.1))
    # crooked limbs, each ending in a flat pad of needles
    limbs = bm_new()
    pads = []
    tips = []
    for k in range(6):
        a = TAU * k / 6 + r.uniform(-0.3, 0.3)
        z0 = 2.0 + 0.28 * k + r.uniform(-0.1, 0.1)
        L = r.uniform(0.95, 1.35) * (1.0 - 0.07 * k)
        d = Vector((math.cos(a), math.sin(a), 0))
        p0 = Vector((0, 0, z0))
        p1 = p0 + d * L * 0.45 + Vector((0, 0, 0.18))
        p2 = p0 + d * L + Vector((0, 0, 0.12 + r.uniform(-0.08, 0.1)))
        sweep(limbs, [p0, p1, p2], [0.075, 0.05, 0.022], 6, cap_start=False)
        tips.append(p2)
        sz = r.uniform(0.85, 1.05)
        pads.append(((p2.x, p2.y, p2.z + 0.08), 0.55 * sz, (1.25, 1.25, 0.55)))
        pads.append(((p1.x, p1.y, p1.z + 0.08), 0.42 * sz, (1.15, 1.15, 0.55)))
        for j in range(3):
            b = r.uniform(0, TAU)
            off = Vector((math.cos(b), math.sin(b), 0)) * r.uniform(0.25, 0.45)
            pads.append(((p2.x + off.x, p2.y + off.y, p2.z + r.uniform(-0.05, 0.12)), 0.36 * sz, (1.2, 1.2, 0.6)))
    pads.append(((0, 0, 3.55), 0.7, (1.3, 1.3, 0.55)))
    pads.append(((0.15, -0.1, 3.9), 0.45, (1.2, 1.2, 0.6)))
    p.part(limbs, [mul(bark_c, 0.92)], smooth=180, colfn=bark(bark_c, hexc("#3A2C20")))
    bm = meta_bm(pads, resolution=0.06)
    displace(bm, 0.05, 3.6, seed=6)
    # sag the pad edges so they droop like real cypress sprays
    for v in bm.verts:
        rr = math.hypot(v.co.x, v.co.y)
        v.co.z -= 0.06 * max(0.0, rr - 0.4) ** 1.5
    leaf = hexc("#3A5A2C")
    p.part(bm, [leaf], smooth=180, target=2400,
           colfn=leafy(leaf, top_k=1.2, bot_k=0.42, warm=hexc("#6E8238"), cool=hexc("#1C382A"), seed=2))
    # hanging moss: ragged curtains under every pad
    bm = bm_new()
    for k in range(26):
        t0 = tips[k % len(tips)]
        a = r.uniform(0, TAU)
        base = Vector((t0.x + math.cos(a) * r.uniform(0.05, 0.5), t0.y + math.sin(a) * r.uniform(0.05, 0.5), t0.z - 0.05))
        L = r.uniform(0.55, 1.35)
        d = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-d.y, d.x, 0))
        rows = []
        for j in range(7):
            t = j / 6
            c = base + d * 0.05 * math.sin(t * 6 + k) + side * 0.04 * math.sin(t * 9 + k * 2) + Vector((0, 0, -L * t))
            w = (0.11 * (1 - t) ** 0.6 + 0.006) * (0.7 + 0.3 * math.sin(t * 17 + k))
            rows.append([c - side * w, c, c + side * w] if j < 6 else [c, c, c])
        strip(bm, rows)
    p.part(bm, [hexc("#9CA87C")], smooth=180, grad=(0.6, 1.05), nz=0.12, nzf=12)
    return p


@model("mangrove")
def mangrove(name):
    """Mangrove: the trunk stands on a cage of arching prop roots, a dense rounded crown,
    and thin aerial roots dangling from the limbs."""
    p = Prop(name, ao=0.75, ao_dist=0.9)
    r = rnd(29)
    bark_c = hexc("#6A5A48")
    roots = bm_new()
    hub = Vector((0, 0, 0.95))
    for k in range(11):
        a = TAU * k / 11 + r.uniform(-0.2, 0.2)
        d = Vector((math.cos(a), math.sin(a), 0))
        reach = r.uniform(0.85, 1.35)
        zs = hub.z + r.uniform(-0.15, 0.35)
        s0 = Vector((0, 0, zs)) + d * 0.08
        pts = [s0]
        for j in range(1, 6):
            t = j / 5
            pts.append(Vector((0, 0, 0)) + d * (0.08 + reach * t) + Vector((0, 0, zs * (1 - t ** 1.6) + 0.35 * math.sin(t * math.pi) - 0.1 * t)))
        sweep(roots, pts, [0.1, 0.09, 0.08, 0.072, 0.066, 0.075], 7, cap_start=False)
    p.part(roots, [bark_c], smooth=180, colfn=bark(bark_c, hexc("#3E3428")), grad=(0.6, 1.0))
    bm = bm_new()
    sweep(bm, [Vector((0, 0, 0.7)), Vector((0.05, 0, 1.4)), Vector((-0.05, 0.03, 2.0)), Vector((0, 0, 2.4))], [0.16, 0.13, 0.11, 0.08], 10, cap_start=True)
    limbs = []
    for k in range(5):
        a = TAU * k / 5 + 0.3
        d = Vector((math.cos(a), math.sin(a), 0))
        z0 = 1.8 + 0.12 * k
        p2 = Vector((0, 0, z0)) + d * r.uniform(0.6, 0.9) + Vector((0, 0, 0.45))
        sweep(bm, [Vector((0, 0, z0)), Vector((0, 0, z0)) + d * 0.3 + Vector((0, 0, 0.25)), p2], [0.07, 0.05, 0.03], 6, cap_start=False)
        limbs.append(p2)
    p.part(bm, [bark_c], smooth=180, colfn=bark(bark_c, hexc("#3E3428")))
    balls = [((0, 0, 2.55), 0.75, (1.4, 1.4, 0.8))]
    for k, lp in enumerate(limbs):
        balls.append(((lp.x * 1.1, lp.y * 1.1, lp.z + 0.1), 0.55, (1.1, 1.1, 0.75)))
    for k in range(6):
        a = TAU * k / 6 + 0.5
        balls.append(((math.cos(a) * 0.5, math.sin(a) * 0.5, 2.95), 0.45, (1, 1, 0.8)))
    bm = meta_bm(balls, resolution=0.065)
    displace(bm, 0.06, 4.0, seed=11)
    leaf = hexc("#3E6A3A")
    p.part(bm, [leaf], smooth=180, target=2400,
           colfn=leafy(leaf, top_k=1.3, bot_k=0.45, warm=hexc("#7A9A48"), cool=hexc("#1E3E30"), seed=5))
    bm = bm_new()
    for k in range(10):
        lp = limbs[k % len(limbs)]
        a = r.uniform(0, TAU)
        b0 = lp + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, -0.2))
        L = r.uniform(0.6, 1.4)
        sweep(bm, [b0, b0 + Vector((0.03, 0, -L * 0.5)), b0 + Vector((0, 0.02, -L))], [0.018, 0.014, 0.008], 4, cap_start=False)
    p.part(bm, [mul(bark_c, 1.15)], smooth=180)
    return p


@model("lily_bloom")
def lily_bloom(name):
    """A raft of three lily pads with an open water lily: two rings of petals and a gold heart."""
    p = Prop(name, ao=0.35, ao_dist=0.15)
    r = rnd(41)
    bm = bm_new()
    for (cx, cy, rad, rot) in ((0.0, 0.0, 0.45, 0.2), (0.62, 0.25, 0.32, 2.1), (-0.3, 0.55, 0.28, 4.0)):
        rows = []
        for f in (0.0, 0.35, 0.7, 0.92, 1.0):
            row = []
            for i in range(21):
                a = rot + 0.25 + (TAU - 0.5) * i / 20
                rr = rad * f
                row.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr, 0.02 + 0.015 * (f ** 6)))
            rows.append(row)
        strip(bm, rows)
    p.part(bm, [hexc("#4E9A3E")], smooth=180,
           colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.25 * abs(math.sin(math.atan2(pp.y, pp.x) * 6)) ** 6 + 0.15 * noise.noise(pp * 6)))
    pet = bm_new()
    for ring, (n, L, tilt, z) in enumerate(((10, 0.3, 0.75, 0.03), (8, 0.22, 0.35, 0.05))):
        for k in range(n):
            a = TAU * k / n + ring * 0.3
            rows = []
            for j in range(4):
                t = j / 3
                w = 0.08 * math.sin(math.pi * min(1.0, t * 0.95 + 0.05)) + 0.002
                c = Vector((math.cos(a) * L * t * math.cos(tilt), math.sin(a) * L * t * math.cos(tilt), z + L * t * math.sin(tilt) + 0.03 * t * t))
                side = Vector((-math.sin(a), math.cos(a), 0)) * w
                rows.append([c - side, c, c + side])
            strip(pet, rows, mat=T(-0.08, -0.05, 0.0))
    p.part(pet, [hexc("#FFF2F6")], smooth=180, colfn=lambda pp, n, c, pi: mix(c, hexc("#FF8FBF"), max(0.0, min(1.0, (math.hypot(pp.x + 0.08, pp.y + 0.05) - 0.08) / 0.2)) * 0.75))
    bm = bm_new()
    lathe(bm, [(0, 0.03), (0.065, 0.06), (0.055, 0.12), (0, 0.13)], 8, mat=T(-0.08, -0.05, 0.0))
    p.part(bm, [hexc("#FFD23A")], smooth=180, nz=0.15, nzf=40)
    return p


@model("cattails")
def cattails(name):
    """Clump of cattails: tall stalks with brown seed heads and long curving leaves."""
    p = Prop(name, ao=0.4, ao_dist=0.3, cavity=0.3)
    r = rnd(19)
    stalks, heads, leaves = bm_new(), bm_new(), bm_new()
    for k in range(6):
        b = Vector((r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), -0.02))
        h = 0.9 + r.uniform(0, 0.4)
        lean = Vector((r.uniform(-0.08, 0.08), r.uniform(-0.08, 0.08), 0))
        top = b + lean + Vector((0, 0, h))
        sweep(stalks, [b, b + lean * 0.3 + Vector((0, 0, h * 0.5)), top], [0.022, 0.018, 0.012], 4, cap_start=False)
        hz = h * 0.72
        hb = b + lean * (hz / h) ** 2 + Vector((0, 0, hz))
        lathe(heads, [(0, -0.01), (0.045, 0.0), (0.06, 0.04), (0.06, 0.18), (0.045, 0.22), (0, 0.23)], 7,
              mat=T(*hb) @ frame_to((lean * 2 + Vector((0, 0, 1)))))
    for k in range(6):
        a = r.uniform(0, TAU)
        d = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-d.y, d.x, 0))
        b = Vector((r.uniform(-0.25, 0.25), r.uniform(-0.25, 0.25), -0.02))
        h = r.uniform(0.6, 1.0)
        rows = []
        for j in range(5):
            t = j / 4
            c = b + d * (0.35 * t * t) + Vector((0, 0, h * t * (1 - 0.3 * t)))
            w = 0.035 * (1 - t) ** 0.6 + 0.002
            rows.append([c - side * w, c + side * w] if j < 4 else [c, c])
        strip(leaves, rows)
    p.part(stalks, [hexc("#7A8A4A")], smooth=180, grad=(0.6, 1.1))
    p.part(heads, [hexc("#6A4A2A")], smooth=180, nz=0.1, nzf=30)
    p.part(leaves, [hexc("#6E8A3E")], smooth=180, grad=(0.55, 1.15))
    return p


@model("lily_pad")
def lily_pad(name):
    """Floating lily pad (r 0.45) with a notch, raised veins colour and a little pink flower."""
    p = Prop(name, ao=0.3, ao_dist=0.15)
    rows = []
    for f in (0.0, 0.35, 0.7, 0.92, 1.0):
        row = []
        for i in range(25):
            a = 0.25 + (TAU - 0.5) * i / 24
            rr = 0.45 * f
            z = 0.02 + 0.015 * (f ** 6)
            row.append((math.cos(a) * rr, math.sin(a) * rr, z))
        rows.append(row)
    bm = bm_new()
    strip(bm, rows)
    p.part(bm, [hexc("#4E9A3E")], smooth=180,
           colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.25 * abs(math.sin(math.atan2(pp.y, pp.x) * 6)) ** 6 + 0.1 * math.hypot(pp.x, pp.y)))
    bm = bm_new()
    for k in range(8):
        a = TAU * k / 8
        lathe(bm, [(0, 0), (0.03, 0.02), (0.02, 0.09), (0, 0.11)], 5,
              mat=T(-0.12, 0.08, 0.03) @ R('Z', a) @ R('X', 0.6))
    p.part(bm, [hexc("#FF9AC8")], smooth=180, grad=(0.85, 1.1))
    return p


@model("mushroom")
def mushroom(name):
    return _mushroom(name, False)


@model("mushroom_glow")
def mushroom_glow(name):
    return _mushroom(name, True)


def _mushroom(name, glow):
    """Toadstool: bulbed stem with a skirt, domed cap with rolled rim and gills, raised spots.
    Glow variant: cap and spots glow (cap = tint), plus a baby mushroom."""
    p = Prop(name, ao=0.5, ao_dist=0.3)
    stem_c = hexc("#F2E8D8")

    def build(scale, at, cap_glow, seg=18, nspots=9):
        m = T(*at) @ S(scale)
        bm = bm_new()
        lathe(bm, [(0.13, -0.02), (0.12, 0.03), (0.09, 0.12), (0.08, 0.3), (0.085, 0.42), (0, 0.44)], 12,
              rfn=lambda th, z, rr: rr * (1 + 0.04 * math.sin(th * 3 + z * 8)), mat=m)
        p.part(bm, [stem_c], smooth=180, grad=(0.8, 1.0))
        bm = bm_new()
        lathe(bm, [(0.08, 0.3), (0.13, 0.27), (0.125, 0.25), (0.08, 0.27)], 12, cap_top=False, cap_bot=False, mat=m)
        p.part(bm, [mul(stem_c, 0.95)], smooth=180)
        prof = [(0.0, 0.37), (0.1, 0.38), (0.22, 0.385), (0.3, 0.39), (0.335, 0.41), (0.34, 0.44)]
        for j in range(1, 6):
            a = math.pi / 2 * j / 6
            prof.append((0.335 * math.cos(a), 0.44 + 0.2 * math.sin(a)))
        prof.append((0, 0.64))
        bm = bm_new()
        lathe(bm, prof, seg, rfn=lambda th, z, rr: rr * (1 + 0.03 * math.sin(th * 4)), mat=m)
        if cap_glow:
            p.part(bm, [hexc("#FFFFFF", TINT)], glow=True,
                   colfn=lambda pp, n, c, pi: mul(c, 0.7 + 0.3 * max(0.0, n.z)) if n.z > -0.3 else mix(mul(c, 0.8), hexc("#FFFFFF"), 0.3))
        else:
            p.part(bm, [hexc("#E8473A"), hexc("#F6E2C8")], smooth=180,
                   colfn=lambda pp, n, c, pi: hexc("#F2DCC0") if n.z < -0.5 else mul(c, 0.85 + 0.25 * max(0.0, n.z)))
        # spots on the dome
        bm = bm_new()
        spots = [(0.0, 0.0), (0.5, 1.1), (0.55, 2.6), (0.6, 4.4), (0.5, 5.6), (0.85, 0.3), (0.85, 2.0), (0.82, 3.6), (0.85, 5.0)]
        for ph, th in spots[:nspots]:
            a = ph * math.pi / 2
            cpos = Vector((0.335 * math.sin(a) * math.cos(th), 0.335 * math.sin(a) * math.sin(th), 0.44 + 0.2 * math.cos(a)))
            nrm = Vector((math.sin(a) * math.cos(th) / 0.335, math.sin(a) * math.sin(th) / 0.335, math.cos(a) / 0.2)).normalized()
            rr = 0.045 if ph > 0.1 else 0.06
            lathe(bm, [(0, 0.012), (rr, 0.004), (rr, -0.01)], 6, mat=m @ T(*cpos) @ frame_to(nrm), cap_bot=False)
        if cap_glow:
            p.part(bm, [hexc("#FFFFFF")], glow=True)
        else:
            p.part(bm, [hexc("#FFF8F0")], smooth=60)
    build(1.0, (0, 0, 0), glow)
    if glow:
        build(0.45, (0.26, -0.12, 0), True, seg=12, nspots=5)
    return p


# ================================================================== HAUNTED FOREST (more)

@model("tree_twisted")
def tree_twisted(name):
    """Spooky twisted tree (~3.2 m): spiral-ridged leaning trunk with root flare, gnarled branches
    with curled tips, sparse purple leaf clumps, a hollow with two glowing eyes."""
    p = Prop(name, ao=0.7, ao_dist=0.8)
    r = rnd(31)
    barkc = hexc("#3A2E3E")
    pts = []
    rad = []
    n = 14
    for i in range(n + 1):
        t = i / n
        pts.append(Vector((0.28 * math.sin(t * 3.4) * t, 0.18 * math.sin(t * 2.2 + 1) * t, 2.85 * t)))
        rad.append(0.3 * (1 - 0.6 * t) * (1.35 if i == 0 else 1.0))

    def rfn(th, t, rr):
        flare = 1 + 1.1 * (1 - t) ** 7 * max(0.0, math.cos(4 * th + 0.3)) ** 1.4
        return rr * flare * (1 + 0.13 * math.sin(5 * th + t * 14))
    bm = bm_new()
    sweep(bm, pts, rad, 14, rfn=rfn, cap_start=False)
    p.part(bm, [barkc], smooth=180, colfn=bark(barkc, hexc("#1E1622")), grad=(0.7, 1.05))
    top = pts[-1]
    # gnarled branches with curls
    leaf_spots = []
    bm = bm_new()
    for k in range(4):
        a = TAU * k / 4 + r.uniform(-0.3, 0.3)
        zb = 2.0 + 0.25 * k
        t0 = zb / 2.85
        b0 = Vector((0.28 * math.sin(t0 * 3.4) * t0, 0.18 * math.sin(t0 * 2.2 + 1) * t0, zb))
        d = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-d.y, d.x, 0))
        L = r.uniform(0.8, 1.1)
        bp = []
        for j in range(9):
            t = j / 8
            c = b0 + d * L * t + Vector((0, 0, 0.55 * math.sin(t * 2.4)))
            if t > 0.6:
                u = (t - 0.6) / 0.4
                c += side * 0.18 * math.sin(u * 4) - d * 0.12 * (1 - math.cos(u * 4)) + Vector((0, 0, 0.1 * u))
            bp.append(c)
        sweep(bm, bp, [0.11 * (1 - j / 8) ** 0.9 + 0.006 for j in range(9)], 6)
        leaf_spots.append(bp[5])
    p.part(bm, [barkc], smooth=180, colfn=bark(barkc, hexc("#1E1622")))
    # sparse purple clumps
    balls = []
    for c in leaf_spots + [top + Vector((0, 0, 0.25))]:
        for k in range(5):
            balls.append((tuple(c + Vector((r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), r.uniform(0.05, 0.3)))), r.uniform(0.34, 0.46)))
    bm = meta_bm(balls, resolution=0.06)
    displace(bm, 0.03, 5, seed=3)
    leaf = hexc("#4A3A5E")
    p.part(bm, [leaf], smooth=180, target=1300, colfn=leafy(leaf, top_k=1.3, bot_k=0.55, warm=hexc("#7A5AA0"), cool=hexc("#2A2040"), seed=5))
    # hollow with glowing eyes on the front (-Y)
    hz = 1.05
    t0 = hz / 2.85
    c0 = Vector((0.28 * math.sin(t0 * 3.4) * t0, 0.18 * math.sin(t0 * 2.2 + 1) * t0, hz))
    rr = 0.3 * (1 - 0.6 * t0)
    m = T(c0.x, c0.y - rr * 0.98, c0.z) @ R('X', math.pi / 2)
    bm = bm_new()
    ring = [(math.cos(TAU * j / 14) * 0.1, math.sin(TAU * j / 14) * 0.16, 0) for j in range(15)]
    sweep(bm, ring, 0.035, 6, cap_start=False, cap_end=False)
    p.part(bm, [mul(barkc, 1.25)], smooth=180, mat=m)
    bm = bm_new()
    extrude_poly(bm, circle_poly(0.1, 14, 1.0, 1.6), 0.02)
    p.part(bm, [hexc("#120C16")], smooth=180, mat=m @ T(0, 0, 0.0), ao=0.0)
    bm = bm_new()
    for sx in (-0.035, 0.035):
        prim_ico(bm, 0.022, 1, center=(sx, 0.03, -0.025), scale=(1, 1.3, 0.5))
    p.part(bm, [hexc("#FFE24A")], glow=True, mat=m)
    return p


@model("lantern_post")
def lantern_post(name):
    """Lantern on a post (1.85 m): stone foot, turned iron post with rings, caged lantern with glass
    and a candle flame (glow), pointed cap with a hanging ring."""
    p = Prop(name, ao=0.55, ao_dist=0.4)
    dark = hexc("#2E2838")
    bm = bm_new()
    prim_box(bm, (0.3, 0.3, 0.16), (0, 0, 0.06))
    p.part(bm, [hexc("#4A4456")], mods=[BEV(0.03, 2, 40)], smooth=35, nz=0.1, nzf=8)
    bm = bm_new()
    lathe(bm, [(0.09, 0.14), (0.085, 0.2), (0.06, 0.24), (0.055, 0.3), (0.05, 1.2), (0.06, 1.24), (0.06, 1.28),
               (0.045, 1.32), (0.045, 1.4), (0.1, 1.42), (0.1, 1.46), (0, 1.46)], 10)
    p.part(bm, [dark], smooth=50, colfn=lambda pp, n, c, pi: mul(c, 1.0 + 0.5 * max(0.0, n.z)))
    # lantern cage
    bm = bm_new()
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim_box(bm, (0.035, 0.035, 0.32), (sx * 0.11, sy * 0.11, 1.62))
    lathe(bm, [(0, 1.45), (0.16, 1.45), (0.17, 1.48), (0.15, 1.5), (0, 1.5)], 4, phase=math.pi / 4)
    lathe(bm, [(0.15, 1.76), (0.2, 1.78), (0.2, 1.8), (0.06, 1.95), (0.03, 1.98), (0, 1.99)], 4, phase=math.pi / 4)
    p.part(bm, [mul(dark, 1.25)], mods=[BEV(0.01, 1, 40)], smooth=40,
           colfn=lambda pp, n, c, pi: mul(c, 1.0 + 0.6 * max(0.0, n.z)))
    bm = bm_new()
    ring = [(0.0, 0.035 * math.cos(TAU * j / 12), 2.03 + 0.035 * math.sin(TAU * j / 12)) for j in range(13)]
    sweep(bm, ring, 0.01, 4, cap_start=False, cap_end=False)
    p.part(bm, [hexc("#C8963A")], smooth=180)
    bm = bm_new()
    prim_box(bm, (0.2, 0.2, 0.28), (0, 0, 1.63))
    p.part(bm, [hexc("#FFB84A")], glow=True,
           colfn=lambda pp, n, c, pi: mix(c, hexc("#FFE8A0"), max(0.0, 1 - abs(pp.z - 1.6) * 6) * 0.5))
    bm = bm_new()
    lathe(bm, [(0, 1.5), (0.03, 1.5), (0.03, 1.58), (0, 1.58)], 6)
    lathe(bm, [(0, 1.58), (0.02, 1.61), (0, 1.67)], 6)
    p.part(bm, [hexc("#FFFFFF")], glow=True)
    return p


# ================================================================== HAUNTED FOREST

@model("crystal")
def crystal(name):
    """Crystal cluster: bevelled hexagonal shards (glow, tint) on a dark chipped rock base."""
    p = Prop(name, ao=0.6, ao_dist=0.4)
    r = rnd(23)
    L1 = Vector((0.4, -0.6, 0.7)).normalized()
    L2 = Vector((-0.7, 0.3, 0.2)).normalized()

    def facet(pp, n, c, pi):
        k = 0.74 + 0.2 * max(0.0, n.dot(L1)) + 0.1 * max(0.0, n.dot(L2))
        return mul(c, k)
    shards = [(0.0, 0.15, 0.9, 0.14), (TAU / 3, 0.15, 1.2, 0.14), (2 * TAU / 3, 0.15, 1.5, 0.14),
              (1.0, 0.27, 0.5, 0.08), (3.3, 0.28, 0.42, 0.07), (5.2, 0.26, 0.6, 0.09)]
    for a, d, h, rr in shards:
        bm = bm_new()
        _shard(bm, rr, h, r.uniform(0, 1), chamfer=rr > 0.1)
        tilt = 0.3 if d < 0.2 else 0.55
        m = T(math.cos(a) * d, math.sin(a) * d, 0) @ R('Z', a) @ R('Y', tilt)
        p.part(bm, [hexc("#FFFFFF", TINT)], glow=True, smooth=0, mat=m, grad=(0.8, 1.0), colfn=facet)
    # inner bright core seams (thin glowing spine inside each big shard, visible at the bevels)
    bm = bm_new()
    rock = hexc("#3A3046")
    prim_ico(bm, 1.0, 2, scale=(1, 0.9, 0.55))
    displace(bm, 0.08, 2.0, seed=3)
    chip(bm, r, 7, (1, 0.9, 0.55))
    fit(bm, (0, 0, 0.05), (0.75, 0.65, 0.3))
    cut_below(bm, -0.06)
    p.part(bm, [rock], mods=[BEV(0.02, 2, 30)], smooth=30, nz=0.12, nzf=5)
    # small loose shards on the ground
    for k in range(3):
        a = r.uniform(0, TAU)
        bm = bm_new()
        _shard(bm, 0.04, 0.16, a, chamfer=False)
        m = T(math.cos(a) * 0.42, math.sin(a) * 0.38, -0.02) @ R('Z', a) @ R('Y', 0.9)
        p.part(bm, [hexc("#FFFFFF", TINT)], glow=True, smooth=0, mat=m, grad=(0.8, 1.0), colfn=facet)
    return p


def _shard(bm, rr, h, phase, chamfer=True):
    """Hexagonal crystal with chamfered long edges (12-vertex rings) and a faceted point."""
    lay = pal_layer(bm)
    angs = []
    for k in range(6):
        c = phase + TAU * k / 6
        angs += [c - 0.16, c + 0.16] if chamfer else [c]
    rings = []
    for k_r, k_z in ((0.8, -0.15), (1.0, 0.0), (1.06, h * 0.68), (0.5, h * 0.88)):
        rad = rr * k_r
        rings.append([bm.verts.new((math.cos(a) * rad / math.cos(0.16 if chamfer else 0), math.sin(a) * rad / math.cos(0.16 if chamfer else 0), k_z)) for a in angs])
    tip = bm.verts.new((0, 0, h))
    n = len(angs)
    for i in range(len(rings) - 1):
        for j in range(n):
            j1 = (j + 1) % n
            bm.faces.new((rings[i][j], rings[i][j1], rings[i + 1][j1], rings[i + 1][j]))[lay] = 0
    for j in range(n):
        bm.faces.new((rings[-1][j], rings[-1][(j + 1) % n], tip))[lay] = 0
    bm.faces.new(list(reversed(rings[0])))[lay] = 0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


@model("pumpkin")
def pumpkin(name):
    return _pumpkin(name, False)


@model("jack")
def jack(name):
    return _pumpkin(name, True)


def _pumpkin(name, face):
    """Ribbed pumpkin (radius ~0.37, 0.54 tall) with curly stem, leaf and tendril.
    Jack variant: carved face pockets with glowing inserts (front -Y)."""
    p = Prop(name, ao=0.6, ao_dist=0.35)
    orange = hexc("#E8781E")
    ribs = 8

    def rfn(th, z, rr):
        lobe = abs(math.cos(ribs / 2 * th)) ** 0.45
        return rr * (0.86 + 0.14 * lobe)
    prof = []
    n = 12
    for j in range(n + 1):
        t = j / n
        ph = -math.pi / 2 + math.pi * t
        rr = 0.37 * math.cos(ph) ** 0.85
        z = 0.27 + 0.255 * math.sin(ph)
        prof.append((rr, z))
    prof[0] = (0.0, 0.05)
    prof[-1] = (0.0, 0.46)
    prof.insert(1, (0.05, 0.035))
    prof.insert(-1, (0.05, 0.49))
    bm = bm_new()
    lathe(bm, prof, 32, rfn=rfn)

    def colfn(pp, nn, c, pi):
        if pi == 1:
            return c
        th = math.atan2(pp.y, pp.x)
        groove = 1 - abs(math.cos(ribs / 2 * th)) ** 0.45
        c = mul(c, 1.0 - 0.28 * groove)
        top = max(0.0, (pp.z - 0.4) * 6)
        c = mix(c, hexc("#C8961E"), min(0.5, top))
        return mul(c, 1.0 + 0.06 * noise.noise(pp * 9))
    mods = []
    cutter = None
    if face:
        cb = bm_new()
        polys = [
            [(-0.2, 0.3), (-0.05, 0.32), (-0.13, 0.44)],               # left eye
            [(0.05, 0.32), (0.2, 0.3), (0.13, 0.44)],                  # right eye
            [(-0.035, 0.24), (0.035, 0.24), (0.0, 0.295)],             # nose
            [(-0.23, 0.21), (-0.13, 0.15), (-0.07, 0.185), (-0.035, 0.14), (0.035, 0.14), (0.07, 0.185),
             (0.13, 0.15), (0.23, 0.21), (0.11, 0.08), (0.0, 0.06), (-0.11, 0.08)],  # grin with two teeth
        ]
        for poly in polys:
            ccw = poly if _area(poly) > 0 else list(reversed(poly))
            extrude_poly(cb, ccw, 0.3, mat=T(0, -0.27, 0) @ R('X', math.pi / 2), pal=1)
        me = bpy.data.meshes.new("cut")
        cb.to_mesh(me)
        cutter = link(bpy.data.objects.new("cut", me))
        cutter.hide_render = True
        mods = [('BOOLEAN', dict(object=cutter, operation='DIFFERENCE', solver='EXACT'))]
    p.part(bm, [orange, hexc("#8A3A0E")], mods=mods, smooth=40 if face else 180, colfn=colfn)
    if cutter is not None:
        bpy.data.objects.remove(cutter)
        gb = bm_new()
        for poly in polys:
            ccw = poly if _area(poly) > 0 else list(reversed(poly))
            sc = 0.97
            cx = sum(x for x, _ in ccw) / len(ccw)
            cz = sum(z for _, z in ccw) / len(ccw)
            q = [(cx + (x - cx) * sc, cz + (z - cz) * sc) for x, z in ccw]
            extrude_poly(gb, q, 0.01, mat=T(0, -0.275, 0) @ R('X', math.pi / 2))
        p.part(gb, [hexc("#FFE070")], glow=True,
               colfn=lambda pp, nn, c, pi: mix(c, hexc("#FFF8D0"), max(0.0, 1 - abs(pp.x) * 4) * 0.6))
    # stem
    bm = bm_new()
    pts = [(0, 0, 0.44), (0.005, 0, 0.52), (0.02, 0.005, 0.6), (0.05, 0.01, 0.66), (0.085, 0.015, 0.69)]
    sweep(bm, pts, [0.065, 0.05, 0.043, 0.038, 0.034], 10, rfn=lambda th, t, rr: rr * (1 + 0.14 * math.cos(5 * th)),
          cap_start=False)
    p.part(bm, [hexc("#5E7A2E")], smooth=180, grad=(0.7, 1.15), nz=0.1, nzf=20)
    # leaf
    bm = bm_new()
    rows = []
    for j in range(6):
        t = j / 5
        w = 0.08 * math.sin(math.pi * min(1.0, t * 1.05)) ** 0.8
        c = Vector((0.04 + 0.2 * t, -0.02 - 0.06 * t, 0.5 - 0.06 * t * t + 0.03 * math.sin(t * 3)))
        side = Vector((0.3, 1, 0)).normalized() * w
        rows.append([c - side + Vector((0, 0, 0.015 * (1 - t))), c, c + side + Vector((0, 0, 0.015 * (1 - t)))])
    strip(bm, rows)
    p.part(bm, [hexc("#5E8A30")], smooth=180, grad=(0.8, 1.1))
    # curly tendril
    bm = bm_new()
    pts = []
    for j in range(16):
        t = j / 15
        a = t * TAU * 1.6
        rr = 0.07 * (1 - 0.5 * t)
        pts.append((-0.08 - 0.08 * t + math.cos(a) * rr * 0.4, 0.05 + math.sin(a) * rr, 0.47 + 0.03 * math.sin(a)))
    sweep(bm, pts, [0.009 * (1 - 0.6 * j / 15) for j in range(16)], 4)
    p.part(bm, [hexc("#6E8A30")], smooth=180)
    return p


# ================================================================== ART REVIEW PROPS (Nov 29)
# Landmarks and dressing called for by notes/art-review-board.md, one island at a time.

# ---------------------------------------------------------------- bog

@model("dead_tree")
def dead_tree(name):
    """Leafless bog snag (~3.4 m): leaning fluted trunk, gnarled forked branches, moss beards."""
    p = Prop(name, ao=0.6, ao_dist=0.8)
    r = rnd(71)
    wood = hexc("#5E5444")
    rfn = lambda th, t, rr: rr * (1 + 0.12 * math.sin(5 * th + t * 7) + 0.3 * (1 - t) ** 3 * (0.5 + 0.5 * math.cos(5 * th)))
    trunk = [Vector((0, 0, -0.1)), Vector((0.05, 0, 0.8)), Vector((0.18, 0.05, 1.6)), Vector((0.12, 0.1, 2.4)), Vector((0.25, 0.05, 3.2))]
    bm = bm_new()
    sweep(bm, trunk, [0.34, 0.24, 0.18, 0.12, 0.0], 12, rfn=rfn, cap_start=False)
    tips = []
    for k, (z, a, L) in enumerate(((1.3, 0.4, 1.3), (1.8, 2.6, 1.1), (2.3, 4.4, 0.9), (2.7, 1.5, 0.8))):
        b = Vector((0.12, 0.06, z))
        d = Vector((math.cos(a), math.sin(a), 0.55 + 0.2 * r.random()))
        m1 = b + d * L * 0.5 + Vector((0, 0, -0.1))
        e = b + d * L + Vector((r.uniform(-0.15, 0.15), r.uniform(-0.15, 0.15), 0.25))
        sweep(bm, [b, m1, e], [0.09, 0.055, 0.0], 6, rfn=rfn)
        f = m1 + Vector((math.cos(a + 0.9), math.sin(a + 0.9), 0.7)) * L * 0.45
        sweep(bm, [m1, f], [0.04, 0.0], 5)
        tips.append((m1, a))
    p.part(bm, [wood], smooth=180, colfn=bark(wood, hexc("#2E2820")), grad=(0.55, 1.15))
    # root flare into the mud
    bm = bm_new()
    for k in range(5):
        a = TAU * k / 5 + r.uniform(-0.3, 0.3)
        e = Vector((math.cos(a) * 0.85, math.sin(a) * 0.85, -0.12))
        sweep(bm, [Vector((math.cos(a) * 0.15, math.sin(a) * 0.15, 0.35)), e * 0.6 + Vector((0, 0, 0.08)), e], [0.12, 0.08, 0.02], 6)
    p.part(bm, [mul(wood, 0.9)], smooth=180, colfn=bark(wood, hexc("#2E2820")))
    # moss beards
    bm = bm_new()
    for m1, a in tips + [(Vector((0.15, 0.05, 1.7)), 3.5), (Vector((0.14, 0.08, 2.2)), 0.2)]:
        for j in range(2):
            d = Vector((math.cos(a + j), math.sin(a + j), 0))
            side = Vector((-d.y, d.x, 0))
            base = m1 + d * 0.06
            L = r.uniform(0.4, 0.75)
            rows = []
            for i in range(5):
                t = i / 4
                c = base + d * 0.05 * math.sin(t * 4) + Vector((0, 0, -L * t))
                w = 0.08 * (1 - t) ** 0.6 + 0.004
                rows.append([c - side * w, c + side * w] if i < 4 else [c, c])
            strip(bm, rows)
    p.part(bm, [hexc("#9AB070")], smooth=180, grad=(0.6, 1.05))
    return p


@model("stump")
def stump(name):
    """Broken stump (r 0.36, ~0.6 tall) with a jagged top, growth rings, roots and a shelf fungus."""
    p = Prop(name, ao=0.6, ao_dist=0.45)
    wood = hexc("#6A5A44")
    r = rnd(73)
    jag = [r.uniform(0.0, 0.22) for _ in range(9)]

    def zfn(th, z, rr):
        if z < 0.4:
            return z
        k = (th / TAU) * 9
        i = int(k) % 9
        f = k - int(k)
        return z + (jag[i] * (1 - f) + jag[(i + 1) % 9] * f)
    bm = bm_new()
    lathe(bm, [(0.46, -0.05), (0.42, 0.0), (0.36, 0.12), (0.34, 0.3), (0.33, 0.45), (0.31, 0.47), (0.0, 0.48)], 18,
          rfn=lambda th, z, rr: rr * (1 + 0.1 * math.sin(7 * th) * max(0.0, 1 - z * 4)), zfn=zfn)

    def colfn(pp, n, c, pi):
        if n.z > 0.7:
            rad = math.hypot(pp.x, pp.y)
            return mix(hexc("#B89A6A"), hexc("#8A6A44"), 0.5 + 0.5 * math.sin(rad * 60))
        return bark(wood, hexc("#3A3024"))(pp, n, c, pi)
    p.part(bm, [wood], smooth=50, colfn=colfn)
    bm = bm_new()
    for k in range(3):
        a = 0.6 + k * 0.5
        lathe(bm, [(0, 0.0), (0.14, 0.0), (0.16, 0.02), (0.12, 0.04), (0, 0.035)], 10,
              mat=T(math.cos(a) * 0.33, math.sin(a) * 0.33, 0.18 + 0.08 * k) @ S(1, 0.7, 1))
    p.part(bm, [hexc("#D8A050")], smooth=180, grad=(0.7, 1.1))
    return p


@model("log")
def log(name):
    """Fallen mossy log (2 m along X, r 0.26) with cut ends showing rings and a broken branch."""
    p = Prop(name, ao=0.6, ao_dist=0.4)
    wood = hexc("#6A5640")
    bm = bm_new()
    pts = [Vector((-1.0, 0, 0.22)), Vector((-0.3, 0.04, 0.25)), Vector((0.4, -0.03, 0.24)), Vector((1.0, 0, 0.2))]
    sweep(bm, pts, [0.26, 0.27, 0.25, 0.22], 14, rfn=lambda th, t, rr: rr * (1 + 0.05 * math.sin(9 * th + t * 11)))

    def colfn(pp, n, c, pi):
        if abs(n.x) > 0.8:
            rad = math.hypot(pp.y, pp.z - 0.22)
            return mix(hexc("#C8A878"), hexc("#8A6A44"), 0.5 + 0.5 * math.sin(rad * 70))
        moss = max(0.0, n.z) ** 1.5 * (0.6 + 0.4 * noise.noise(Vector((pp.x * 3, pp.y * 3, 0))))
        return mix(bark(wood, hexc("#3A2E22"))(pp, n, c, pi), hexc("#6E8A3A"), min(1.0, moss * 1.3))
    p.part(bm, [wood], smooth=60, colfn=colfn)
    bm = bm_new()
    sweep(bm, [Vector((0.2, 0.0, 0.42)), Vector((0.35, -0.15, 0.75)), Vector((0.42, -0.2, 0.9))], [0.07, 0.04, 0.0], 6)
    p.part(bm, [wood], smooth=180, colfn=bark(wood, hexc("#3A2E22")))
    return p


# ---------------------------------------------------------------- bedroom

BALL_COLS = ["#E8473A", "#3E7FE0", "#F3C21E", "#3DBA5A", "#8E54D8", "#FF8A3A"]


@model("ball_pit")
def ball_pit(name):
    """Inflatable ball pit (r 2.3): striped tube wall, padded floor, ~140 balls heaped in a dome."""
    p = Prop(name, ao=0.55, ao_dist=0.6)
    R0, rt = 2.05, 0.3
    prof = [(R0 + rt * math.cos(TAU * j / 12), rt + rt * math.sin(TAU * j / 12)) for j in range(13)]
    bm = bm_new()
    lathe(bm, prof, 40, cap_top=False, cap_bot=False)

    def stripes(pp, n, c, pi):
        a = math.atan2(pp.y, pp.x)
        k = int((a + math.pi) / TAU * 12) % 2
        return hexc("#E8473A") if k == 0 else hexc("#FFF6E0")
    p.part(bm, [hexc("#E8473A")], smooth=180, colfn=stripes)
    bm = bm_new()
    lathe(bm, [(R0 + rt * 0.2, 2 * rt), (R0 + rt * 0.2, 2 * rt + 0.04), (R0, 2 * rt + 0.08), (R0 - rt * 0.2, 2 * rt + 0.04), (R0 - rt * 0.2, 2 * rt)], 40,
          mat=T(0, 0, 0.3), cap_top=False, cap_bot=False)
    lathe(bm, [(0, 0.02), (R0 - 0.1, 0.02), (R0 - 0.1, 0.04), (0, 0.04)], 32)
    p.part(bm, [hexc("#3E7FE0")], smooth=180)
    r = rnd(81)
    bm = bm_new()
    lay = pal_layer(bm)
    br = 0.17
    for k in range(150):
        rad = (R0 - 0.2) * math.sqrt(r.random())
        a = r.uniform(0, TAU)
        h = 0.45 * (1 - (rad / R0) ** 2) + 0.12
        c = (math.cos(a) * rad, math.sin(a) * rad, h + r.uniform(-0.12, 0.05))
        fs = prim_uvsphere(bm, br, 10, 5, center=c)
        pi = r.randrange(6)
        for f in fs:
            f[lay] = pi
    p.part(bm, [hexc(h) for h in BALL_COLS], smooth=180, colfn=lambda pp, n, c, pi: mul(c, 0.9 + 0.25 * max(0.0, n.z)))
    return p


@model("spin_top")
def spin_top(name):
    """Giant wooden spinning top (r 0.8, 1.7 tall), painted bands, turned handle, tipped a little."""
    p = Prop(name, ao=0.5, ao_dist=0.5)
    prof = [(0.0, 0.0), (0.05, 0.02), (0.25, 0.25), (0.55, 0.55), (0.78, 0.78), (0.8, 0.86), (0.76, 0.94),
            (0.5, 1.05), (0.2, 1.12), (0.12, 1.14)]
    bands = [hexc("#E8473A"), hexc("#F3C21E"), hexc("#3E7FE0"), hexc("#FFF6E0"), hexc("#3DBA5A")]

    def colfn(pp, n, c, pi):
        if pp.z < 0.12:
            return hexc("#C8A06A")
        return bands[int(pp.z * 7.5) % 5]
    bm = bm_new()
    lathe(bm, prof, 28, cap_bot=False)
    p.part(bm, [bands[0]], smooth=50, colfn=colfn)
    bm = bm_new()
    lathe(bm, [(0, 1.1), (0.1, 1.12), (0.08, 1.3), (0.09, 1.5), (0.13, 1.55), (0.1, 1.64), (0, 1.66)], 14)
    p.part(bm, [hexc("#D8B07A")], smooth=60, colfn=lambda pp, n, c, pi: mul(c, 0.9 + 0.1 * math.sin(pp.z * 80)))
    p.base_mat = R('Y', 0.12)
    return p


@model("jack_box")
def jack_box(name):
    """Jack-in-the-box (0.9 m box): coloured panels with stars, open lid, coil spring, clown head."""
    p = Prop(name, ao=0.6, ao_dist=0.5)
    s = 0.9
    bm = bm_new()
    lay = pal_layer(bm)
    fs = prim_box(bm, (s, s, s), (0, 0, s / 2))
    for f in fs:
        n = f.normal
        f[lay] = 0 if abs(n.x) > 0.5 else (1 if abs(n.y) > 0.5 else 2)
    p.part(bm, [hexc("#3E7FE0"), hexc("#E8473A"), hexc("#F3C21E")], mods=[BEV(0.04, 3, 40)], smooth=35)
    bm = bm_new()
    for face in range(4):
        rot = R('Z', face * math.pi / 2)
        extrude_poly(bm, star_poly(5, 0.24, 0.1), 0.02, mat=T(0, 0, s / 2) @ rot @ T(0, -s / 2, 0) @ R('X', math.pi / 2))
    p.part(bm, [hexc("#FFF6E0")], smooth=35)
    bm = bm_new()
    prim_box(bm, (s, s, 0.08), (0, s / 2, 0.04), mat=T(0, s / 2, s) @ R('X', -1.9) @ T(0, -s / 2, 0))
    p.part(bm, [hexc("#3DBA5A")], mods=[BEV(0.02, 2, 40)], smooth=35)
    bm = bm_new()
    coil = [(0.17 * math.cos(TAU * i / 10), 0.17 * math.sin(TAU * i / 10), s + 0.02 + 0.5 * i / 60) for i in range(61)]
    sweep(bm, coil, 0.025, 5)
    p.part(bm, [hexc("#C8C8D0")], smooth=180, colfn=lambda pp, n, c, pi: mul(c, 0.8 + 0.4 * max(0.0, n.z)))
    bm = bm_new()
    prim_uvsphere(bm, 0.3, 16, 10, center=(0, 0, s + 0.78))
    p.part(bm, [hexc("#FFE0C8")], smooth=180)
    bm = bm_new()
    prim_uvsphere(bm, 0.07, 10, 6, center=(0, -0.3, s + 0.76))
    p.part(bm, [hexc("#E8473A")], smooth=180)
    bm = bm_new()
    for sx in (-0.1, 0.1):
        prim_uvsphere(bm, 0.035, 8, 4, center=(sx, -0.27, s + 0.86))
    p.part(bm, [hexc("#1E1E28")], smooth=180)
    bm = bm_new()
    lathe(bm, [(0, s + 0.98), (0.24, s + 0.98), (0.0, s + 1.45)], 14, mat=R('Y', 0.2))
    p.part(bm, [hexc("#8E54D8")], smooth=40, colfn=lambda pp, n, c, pi: c if int(pp.z * 14) % 2 else hexc("#F3C21E"))
    bm = bm_new()
    lathe(bm, [(0.12, s + 0.42), (0.36, s + 0.5), (0.12, s + 0.58)], 18, rfn=lambda th, z, rr: rr * (1 + 0.15 * math.cos(8 * th)))
    p.part(bm, [hexc("#FFFFFF")], smooth=180)
    return p


@model("toy_boat")
def toy_boat(name):
    """Toy sailboat (1.4 m long along Y): chunky hull, cabin, mast and a striped sail. Hull = tint."""
    p = Prop(name, ao=0.5, ao_dist=0.4)
    poly = [(-0.38, -0.5), (0.38, -0.5), (0.4, 0.3), (0.0, 0.85), (-0.4, 0.3)]
    bm = bm_new()
    extrude_poly(bm, poly, 0.32, mat=T(0, 0, 0.0))
    p.part(bm, [hexc("#FFFFFF", TINT)], mods=[BEV(0.06, 3, 40)], smooth=35)
    bm = bm_new()
    extrude_poly(bm, [(x * 0.9, y * 0.9) for x, y in poly], 0.03, mat=T(0, 0, 0.32))
    p.part(bm, [hexc("#D8B07A")], smooth=35, colfn=lambda pp, n, c, pi: mul(c, 0.9 + 0.1 * math.sin(pp.x * 60)))
    bm = bm_new()
    prim_box(bm, (0.42, 0.36, 0.26), (0, -0.18, 0.47))
    p.part(bm, [hexc("#FFF6E0")], mods=[BEV(0.04, 2, 40)], smooth=35)
    bm = bm_new()
    sweep(bm, [(0, 0.15, 0.3), (0, 0.15, 1.7)], 0.035, 8)
    p.part(bm, [hexc("#C8A06A")], smooth=180)
    bm = bm_new()
    rows = []
    for i in range(7):
        t = i / 6
        z = 0.5 + 1.15 * t
        w = 0.8 * (1 - t) + 0.02
        rows.append([(0.0, 0.18, z), (0.06 * (1 - t), 0.18 + w * 0.5, z), (0.0, 0.18 + w, z)])
    strip(bm, rows)
    p.part(bm, [hexc("#FFFFFF")], smooth=180, colfn=lambda pp, n, c, pi: hexc("#E8473A") if int(pp.z * 6) % 2 else c)
    bm = bm_new()
    strip(bm, [[(0, 0.15, 1.7), (0, -0.2, 1.62)], [(0, 0.15, 1.52), (0, -0.2, 1.6)]])
    p.part(bm, [hexc("#F3C21E")], smooth=180)
    return p


# ---------------------------------------------------------------- haunted forest

@model("haunted_tower")
def haunted_tower(name):
    """Crooked haunted tower (~5 m): leaning coursed stone, crooked witch-hat roof, glowing windows,
    a broken balcony and ivy."""
    p = Prop(name, ao=0.65, ao_dist=0.9)
    stone = hexc("#5A5266")
    r = rnd(91)
    lean = lambda z: Vector((0.05 * z * z * 0.18, 0.02 * z, 0))

    def rfn(th, z, rr):
        return rr * (1 + 0.025 * math.sin(th * 14 + int(z * 4) * 1.7) + 0.02 * math.sin(z * 23))
    prof = [(1.35, -0.2), (1.3, 0.0), (1.2, 0.3), (1.05, 0.5)]
    for i in range(1, 25):
        z = 0.5 + 2.9 * i / 24
        prof.append((1.05 - 0.1 * (z - 0.5) / 2.9, z))
    prof += [(1.12, 3.55), (1.12, 3.8), (0.0, 3.8)]
    bm = bm_new()
    lathe(bm, prof, 40, rfn=rfn)
    for v in bm.verts:
        v.co += lean(v.co.z)

    def colfn(pp, n, c, pi):
        course = int(pp.z * 4)
        a = math.atan2(pp.y, pp.x)
        brick = int(a / TAU * 20 + (course % 2) * 0.5)
        v = math.sin(course * 12.9 + brick * 78.2) * 43758.5
        mortar = min(abs(pp.z * 4 - round(pp.z * 4)), 1.0) < 0.07
        base = mul(c, 0.82 + 0.3 * (v - math.floor(v)))
        return mul(base, 0.6) if mortar else base
    p.part(bm, [stone], smooth=40, colfn=colfn)
    # merlons
    bm = bm_new()
    for k in range(10):
        if k == 3:
            continue  # a broken gap
        a = TAU * k / 10
        c = Vector((math.cos(a) * 1.05, math.sin(a) * 1.05, 3.9)) + lean(3.9)
        prim_box(bm, (0.3, 0.28, 0.24), (0, 0, 0), mat=T(*c) @ R('Z', a))
    p.part(bm, [mul(stone, 1.08)], mods=[BEV(0.03, 1, 40)], smooth=35, nz=0.1, nzf=6)
    # crooked roof
    bm = bm_new()
    rows = []
    for i in range(9):
        t = i / 8
        rad = 1.3 * (1 - t) ** 1.15 + 0.01
        off = Vector((0.5 * t * t, -0.25 * t * t * t, 0))
        c = Vector((0, 0, 3.85 + 2.3 * t)) + off + lean(3.9)
        rows.append([c + Vector((math.cos(TAU * j / 16) * rad, math.sin(TAU * j / 16) * rad, 0)) for j in range(17)])
    strip(bm, rows)
    p.part(bm, [hexc("#3A2E52")], smooth=180, colfn=lambda pp, n, c, pi: mul(c, 0.8 + 0.25 * (int(pp.z * 7) % 2)))
    # windows (glow) and door
    bm = bm_new()
    for z, a, k in ((1.6, -0.95, 1.3), (2.0, -2.2, 1.3), (2.85, -1.57, 1.8), (3.3, -2.55, 1.1), (3.15, -0.55, 1.1)):
        c = Vector((math.cos(a) * 1.0, math.sin(a) * 1.0, z)) + lean(z)
        extrude_poly(bm, [(-0.14 * k, -0.22 * k), (0.14 * k, -0.22 * k), (0.14 * k, 0.12 * k), (0, 0.25 * k), (-0.14 * k, 0.12 * k)], 0.07,
                     mat=T(*c) @ R('Z', a + math.pi / 2) @ R('X', math.pi / 2))
    # lantern by the door
    lathe(bm, [(0, 0.0), (0.09, 0.02), (0.1, 0.18), (0.07, 0.22), (0, 0.24)], 8, mat=T(0.55, -1.22, 0.85))
    p.part(bm, [hexc("#FFB84A")], glow=True, colfn=lambda pp, n, c, pi: mix(c, hexc("#FFE8A0"), 0.3))
    bm = bm_new()
    a = -math.pi / 2
    extrude_poly(bm, [(-0.32, 0.0), (0.32, 0.0), (0.32, 0.7), (0.0, 1.0), (-0.32, 0.7)], 0.08,
                 mat=T(0, -1.18, 0.05) @ R('X', math.pi / 2))
    p.part(bm, [hexc("#3A2A20")], smooth=35, colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.15 * math.sin(pp.x * 40)))
    # window sills and the lantern's bracket
    bm = bm_new()
    for z, a, k in ((1.6, -0.95, 1.3), (2.0, -2.2, 1.3), (2.85, -1.57, 1.8), (3.3, -2.55, 1.1), (3.15, -0.55, 1.1)):
        c = Vector((math.cos(a) * 1.06, math.sin(a) * 1.06, z - 0.24 * k)) + lean(z)
        prim_box(bm, (0.38 * k, 0.12, 0.06), (0, 0, 0), mat=T(*c) @ R('Z', a + math.pi / 2))
    prim_box(bm, (0.05, 0.2, 0.05), (0.55, -1.12, 1.12))
    prim_box(bm, (0.03, 0.03, 0.12), (0.55, -1.22, 1.13))
    p.part(bm, [hexc("#2E2A34")], smooth=35)
    # ivy
    bm = bm_new()
    for k in range(4):
        a = -2.2 + k * 0.5 + r.uniform(-0.1, 0.1)
        pts = []
        for i in range(8):
            z = 0.1 + i * 0.32
            aa = a + 0.12 * math.sin(i * 1.3 + k)
            pts.append(Vector((math.cos(aa) * 1.04, math.sin(aa) * 1.04, z)) + lean(z))
        sweep(bm, pts, [0.06 + 0.02 * math.sin(i) for i in range(8)], 5)
    p.part(bm, [hexc("#3E5E3A")], smooth=180, nz=0.2, nzf=20)
    return p


@model("gravestone")
def gravestone(name):
    """Weathered round-topped headstone (0.6 wide, 0.85 tall): chipped edges, cracks, grime
    running down from the top, moss only at the foot, on a dark earth mound. Dark enough to
    read against the night grass from the board camera."""
    p = Prop(name, ao=0.7, ao_dist=0.35)
    r = rnd(57)
    poly = [(-0.3, 0.0), (0.3, 0.0), (0.3, 0.55)] + [(0.3 * math.cos(math.pi * i / 12), 0.55 + 0.3 * math.sin(math.pi * i / 12)) for i in range(1, 12)] + [(-0.3, 0.55)]
    bm = bm_new()
    extrude_poly(bm, poly, 0.15, mat=T(0, 0.075, -0.05) @ R('X', math.pi / 2))
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    # broken corner and chipped rim
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0.2, 0, 0.78), plane_no=Vector((0.7, 0.1, 0.7)).normalized(), clear_outer=True)
    edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    if edges:
        bmesh.ops.holes_fill(bm, edges=edges, sides=0)
    for v in bm.verts:
        v.co += Vector((noise.noise(v.co * 7) * 0.012, noise.noise(v.co * 7 + Vector((3, 1, 2))) * 0.01, noise.noise(v.co * 7 + Vector((5, 2, 9))) * 0.012))

    def colfn(pp, n, c, pi):
        v = noise.noise(Vector((pp.x * 9, pp.z * 9, pp.y * 9)))
        base = mul(c, 0.8 + 0.22 * v)
        # grime streaks running down from the top
        streak = max(0.0, noise.noise(Vector((pp.x * 22, 0.0, 0.5))) * 1.6) * min(1.0, max(0.0, pp.z - 0.2) * 1.6)
        base = mul(base, 1.0 - 0.35 * min(1.0, streak))
        # cracks
        cr = abs(noise.noise(Vector((pp.x * 6 + 4.0, pp.z * 3.5, pp.y * 6))))
        if cr < 0.035:
            base = mul(base, 0.35)
        moss = max(0.0, 0.16 - pp.z) * 3.0
        return mix(base, hexc("#3A4A2C"), min(0.75, max(0.0, moss + v * 0.15)))
    p.part(bm, [hexc("#55505E")], mods=[BEV(0.02, 2, 40)], smooth=35, colfn=colfn)
    # carved cross, sunk dark
    bm = bm_new()
    prim_box(bm, (0.06, 0.02, 0.3), (0, -0.078, 0.5))
    prim_box(bm, (0.22, 0.02, 0.06), (0, -0.078, 0.56))
    p.part(bm, [hexc("#2E2A34")], smooth=35)
    # dark earth mound with a few dead leaves
    bm = bm_new()
    prim_uvsphere(bm, 0.5, 14, 7, center=(0, 0.45, 0), scale=(1.0, 1.4, 0.22))
    cut_below(bm, -0.01)
    displace(bm, 0.03, 6.0, seed=3)
    p.part(bm, [hexc("#3A3028")], smooth=180, nz=0.2, nzf=12,
           colfn=lambda pp, n, c, pi: mix(c, hexc("#6A4A2A"), 0.6) if noise.noise(pp * 14) > 0.35 else c)
    p.base_mat = R('X', -0.14) @ R('Y', 0.08)
    return p


@model("fence")
def fence(name):
    """Crooked picket fence section (2 m along X): two posts, two rails, pointed pickets. Wood = tint."""
    p = Prop(name, ao=0.5, ao_dist=0.3)
    r = rnd(95)
    bm = bm_new()
    for x in (-1.0, 1.0):
        prim_box(bm, (0.12, 0.12, 1.05), (x, 0, 0.47))
    for z in (0.3, 0.75):
        prim_box(bm, (2.05, 0.05, 0.08), (0, 0.06, z))
    p.part(bm, [hexc("#FFFFFF", TINT)], mods=[BEV(0.015, 1, 40)], smooth=35, nz=0.08, nzf=8)
    bm = bm_new()
    poly = [(-0.06, 0.0), (0.06, 0.0), (0.06, 0.82), (0.0, 0.94), (-0.06, 0.82)]
    for k in range(11):
        x = -0.85 + k * 0.17
        if k == 6:
            continue  # one missing picket
        tilt = r.uniform(-0.08, 0.08)
        extrude_poly(bm, poly, 0.03, mat=T(x, 0.1, -0.02) @ R('Y', tilt) @ R('X', math.pi / 2))
    p.part(bm, [hexc("#FFFFFF", TINT)], smooth=35, nz=0.1, nzf=6, grad=(0.75, 1.05))
    return p


# ---------------------------------------------------------------- pier

@model("market_stall")
def market_stall(name):
    """Fish market stall (2.2 x 1.3): plank counter, four posts, scalloped striped awning, a crate of fish
    and a basket of fruit. Awning stripe = tint."""
    p = Prop(name, ao=0.6, ao_dist=0.6)
    wood = hexc("#A87A4C")
    bm = bm_new()
    prim_box(bm, (2.1, 0.7, 0.85), (0, -0.25, 0.43))
    p.part(bm, [wood], mods=[BEV(0.02, 1, 40)], smooth=35, colfn=lambda pp, n, c, pi: mul(c, 0.86 + 0.14 * (int(pp.z * 7) % 2)))
    bm = bm_new()
    for sx in (-1.05, 1.05):
        for sy in (-0.6, 0.55):
            prim_box(bm, (0.09, 0.09, 2.1), (sx, sy, 1.05))
    p.part(bm, [mul(wood, 0.8)], mods=[BEV(0.012, 1, 40)], smooth=35)
    bm = bm_new()
    rows = []
    for i in range(3):
        t = i / 2
        y = -0.85 + 1.5 * t
        z = 2.0 + 0.35 * t
        rows.append([(-1.2 + 2.4 * j / 24, y, z) for j in range(25)])
    strip(bm, rows)
    flap = []
    for i in range(2):
        z = 2.0 - 0.28 * i
        flap.append([(-1.2 + 2.4 * j / 24, -0.85 - 0.02 * i, z - (0.08 * abs(math.sin(math.pi * j / 2)) if i else 0)) for j in range(25)])
    strip(bm, flap)

    def stripes(pp, n, c, pi):
        return hexc("#FFFFFF", TINT) if int((pp.x + 1.2) / 2.4 * 8) % 2 == 0 else hexc("#FFF6E0")
    p.part(bm, [hexc("#FFFFFF", TINT)], smooth=180, colfn=stripes)
    # fish on ice
    bm = bm_new()
    prim_box(bm, (0.9, 0.5, 0.12), (-0.5, -0.3, 0.92))
    p.part(bm, [hexc("#E8F4FA")], mods=[BEV(0.02, 1, 40)], smooth=35)
    r = rnd(97)
    bm = bm_new()
    lay = pal_layer(bm)
    for k in range(5):
        fs = prim_uvsphere(bm, 0.07, 10, 5, center=(-0.85 + 0.17 * k, -0.3 + r.uniform(-0.1, 0.1), 1.0), scale=(1, 2.6, 0.7),
                           mat=R('Z', r.uniform(-0.3, 0.3)))
        for f in fs:
            f[lay] = k % 2
    p.part(bm, [hexc("#8AA8C0"), hexc("#E88A6A")], smooth=180, colfn=lambda pp, n, c, pi: mul(c, 0.8 + 0.4 * max(0.0, n.z)))
    bm = bm_new()
    lathe(bm, [(0, 0.86), (0.22, 0.86), (0.28, 1.06), (0.25, 1.08), (0, 1.0)], 14, mat=T(0.55, -0.3, 0))
    p.part(bm, [hexc("#C8A06A")], smooth=60, colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.15 * math.sin(pp.z * 90)))
    bm = bm_new()
    lay = pal_layer(bm)
    for k in range(7):
        a = TAU * k / 7
        fs = prim_uvsphere(bm, 0.08, 8, 4, center=(0.55 + math.cos(a) * 0.13, -0.3 + math.sin(a) * 0.13, 1.06 + 0.04 * (k % 2)))
        for f in fs:
            f[lay] = k % 3
    p.part(bm, [hexc("#FF8A3A"), hexc("#E8473A"), hexc("#F3C21E")], smooth=180)
    return p


@model("buoy")
def buoy(name):
    """Channel buoy (r 0.45, 1.6 tall): banded float, lattice tower, glowing lamp. Float = tint."""
    p = Prop(name, ao=0.5, ao_dist=0.4)
    bm = bm_new()
    lathe(bm, [(0, -0.3), (0.3, -0.3), (0.45, -0.1), (0.48, 0.15), (0.42, 0.35), (0.25, 0.42), (0, 0.42)], 20)
    p.part(bm, [hexc("#FFFFFF", TINT)], smooth=50, colfn=lambda pp, n, c, pi: c if pp.z < 0.18 else hexc("#FFF6E0"))
    bm = bm_new()
    for k in range(4):
        a = TAU * k / 4 + 0.4
        sweep(bm, [(math.cos(a) * 0.25, math.sin(a) * 0.25, 0.4), (math.cos(a) * 0.08, math.sin(a) * 0.08, 1.3)], 0.022, 5)
    for z in (0.75, 1.05):
        rr = 0.25 - (z - 0.4) / 0.9 * 0.17
        ring = [(math.cos(TAU * j / 12) * rr, math.sin(TAU * j / 12) * rr, z) for j in range(13)]
        sweep(bm, ring, 0.015, 4, cap_start=False, cap_end=False)
    p.part(bm, [hexc("#3A3A48")], smooth=180)
    bm = bm_new()
    lathe(bm, [(0, 1.3), (0.09, 1.3), (0.09, 1.45), (0.0, 1.45)], 10)
    p.part(bm, [hexc("#7CFF8A")], glow=True)
    bm = bm_new()
    lathe(bm, [(0.12, 1.44), (0.12, 1.48), (0.02, 1.58), (0, 1.58)], 10)
    p.part(bm, [hexc("#2A2A34")], smooth=40)
    return p


@model("lobster_pot")
def lobster_pot(name):
    """Two stacked lobster pots (0.8 x 0.5): hooped net cages on wooden bases, with a rope coil."""
    p = Prop(name, ao=0.6, ao_dist=0.35)
    wood = hexc("#9A6E42")
    bm = bm_new()
    for z0, rot in ((0.0, 0.0), (0.42, 0.25)):
        prim_box(bm, (0.8, 0.5, 0.05), (0, 0, z0 + 0.025), mat=R('Z', rot))
    p.part(bm, [wood], mods=[BEV(0.01, 1, 40)], smooth=35, nz=0.1, nzf=10)
    bm = bm_new()
    for z0, rot in ((0.0, 0.0), (0.42, 0.25)):
        m = T(0, 0, z0) @ R('Z', rot)
        for k in range(4):
            x = -0.36 + 0.24 * k
            arc = [(x, 0.24 * math.cos(math.pi * j / 10), 0.05 + 0.32 * math.sin(math.pi * j / 10)) for j in range(11)]
            sweep(bm, arc, 0.015, 4, mat=m)
        for j in range(1, 5):
            a = math.pi * j / 5
            sweep(bm, [(-0.38, 0.24 * math.cos(a), 0.05 + 0.32 * math.sin(a)), (0.38, 0.24 * math.cos(a), 0.05 + 0.32 * math.sin(a))], 0.008, 3, mat=m)
    p.part(bm, [hexc("#4E6A5A")], smooth=180)
    bm = bm_new()
    coil = [(0.6 + (0.16 + 0.012 * i) * math.cos(TAU * i / 16), 0.15 + (0.16 + 0.012 * i) * math.sin(TAU * i / 16) * 0.9, 0.03 + 0.006 * i) for i in range(49)]
    sweep(bm, coil, 0.03, 5)
    p.part(bm, [hexc("#D8C08A")], smooth=180, colfn=lambda pp, n, c, pi: mul(c, 0.85 + 0.15 * math.sin((pp.x + pp.y) * 90)))
    return p


# ---------------------------------------------------------------- castle

@model("tent")
def tent(name):
    """Tournament pavilion (r 1.1, ~2.9 tall): striped round wall, scalloped valance, striped cone roof,
    open door flap and a pennant on the pole. Stripes = tint."""
    p = Prop(name, ao=0.55, ao_dist=0.6)

    def stripes(pp, n, c, pi):
        a = math.atan2(pp.y, pp.x)
        return hexc("#FFFFFF", TINT) if int((a + math.pi) / TAU * 12) % 2 == 0 else hexc("#FFF6E0")
    bm = bm_new()
    lathe(bm, [(1.1, 0.0), (1.08, 0.6), (1.02, 1.3)], 24, cap_top=False, cap_bot=False,
          rfn=lambda th, z, rr: rr * (1 + 0.025 * math.cos(24 * th) * (1 - z)))
    # door gap
    gone = [f for f in bm.faces if all(abs(math.atan2(v.co.y, v.co.x) + math.pi / 2) < 0.3 for v in f.verts)]
    bmesh.ops.delete(bm, geom=gone, context='FACES')
    p.part(bm, [hexc("#FFFFFF", TINT)], smooth=180, colfn=stripes)
    bm = bm_new()
    lathe(bm, [(0.0, 0.01), (1.0, 0.01), (1.0, 0.02), (0.0, 0.02)], 16)
    p.part(bm, [hexc("#5A3A2A")], smooth=35)
    bm = bm_new()
    lathe(bm, [(1.2, 1.3), (0.9, 1.75), (0.4, 2.3), (0.05, 2.65), (0, 2.66)], 24, cap_bot=False)
    p.part(bm, [hexc("#FFFFFF", TINT)], smooth=180, colfn=stripes)
    bm = bm_new()
    rows = []
    for i in range(2):
        z = 1.3 - 0.22 * i
        rows.append([(math.cos(TAU * j / 48) * 1.21, math.sin(TAU * j / 48) * 1.21,
                      z + (0.07 * (1 - abs(math.sin(math.pi * j / 2))) if i else 0)) for j in range(49)])
    strip(bm, rows)
    p.part(bm, [hexc("#F3C21E")], smooth=180)
    bm = bm_new()
    sweep(bm, [(0, 0, 2.6), (0, 0, 3.2)], 0.03, 6)
    p.part(bm, [hexc("#8A6A48")], smooth=180)
    bm = bm_new()
    prim_uvsphere(bm, 0.07, 10, 5, center=(0, 0, 3.22))
    p.part(bm, [hexc("#F3C21E")], smooth=180)
    bm = bm_new()
    rows = []
    for i in range(6):
        t = i / 5
        rows.append([(0.03 + 0.7 * t, 0.06 * math.sin(t * 5), 3.15 - 0.14 * t), (0.03 + 0.7 * t, 0.06 * math.sin(t * 5), 2.85 + 0.14 * t)])
    strip(bm, rows)
    p.part(bm, [hexc("#FFFFFF", TINT)], smooth=180)
    return p


@model("dummy")
def dummy(name):
    """Straw training dummy (1.7 m): post, crossbar arms, sacking body with rope bands, sack head
    with stitched face, a dented bucket helmet."""
    p = Prop(name, ao=0.6, ao_dist=0.5)
    wood = hexc("#8A5A34")
    bm = bm_new()
    sweep(bm, [(0, 0, 0.0), (0, 0, 1.7)], 0.06, 8)
    sweep(bm, [(-0.62, 0, 1.15), (0.62, 0, 1.18)], 0.045, 6)
    prim_box(bm, (0.5, 0.5, 0.08), (0, 0, 0.04), mat=R('Z', 0.4))
    p.part(bm, [wood], smooth=180, colfn=bark(wood, hexc("#5A3A20")))
    bm = bm_new()
    lathe(bm, [(0, 0.55), (0.24, 0.58), (0.32, 0.8), (0.33, 1.05), (0.28, 1.25), (0.16, 1.32), (0, 1.33)], 16,
          rfn=lambda th, z, rr: rr * (1 + 0.04 * math.sin(th * 9 + z * 30)))
    p.part(bm, [hexc("#C8A870")], smooth=180, colfn=lambda pp, n, c, pi: mul(c, 0.88 + 0.12 * math.sin(pp.z * 120 + math.atan2(pp.y, pp.x) * 20)))
    bm = bm_new()
    for z in (0.75, 1.1):
        lathe(bm, [(0.335, z - 0.02), (0.35, z), (0.335, z + 0.02)], 16, cap_top=False, cap_bot=False)
    p.part(bm, [hexc("#8A5A3A")], smooth=180)
    bm = bm_new()
    prim_uvsphere(bm, 0.2, 14, 8, center=(0, 0, 1.5), scale=(1, 1, 1.1))
    p.part(bm, [hexc("#D8B880")], smooth=180, nz=0.08, nzf=30)
    bm = bm_new()
    for sx in (-0.07, 0.07):
        prim_box(bm, (0.06, 0.02, 0.015), (sx, -0.19, 1.54), mat=R('Y', 0.7 if sx > 0 else -0.7))
        prim_box(bm, (0.06, 0.02, 0.015), (sx, -0.19, 1.54), mat=R('Y', -0.7 if sx > 0 else 0.7))
    prim_box(bm, (0.14, 0.02, 0.015), (0, -0.19, 1.42))
    p.part(bm, [hexc("#3A2A20")], smooth=35)
    bm = bm_new()
    lathe(bm, [(0.2, 1.6), (0.22, 1.62), (0.19, 1.82), (0.0, 1.84)], 12, mat=R('X', 0.15))
    p.part(bm, [hexc("#8A8A96")], smooth=40, colfn=lambda pp, n, c, pi: mul(c, 0.8 + 0.4 * max(0.0, n.z)))
    return p


@model("weapon_rack")
def weapon_rack(name):
    """Wooden weapon rack (1.6 m wide): A-frame ends, two rails, three wooden swords, two spears and a
    round painted shield leaning on it."""
    p = Prop(name, ao=0.6, ao_dist=0.5)
    wood = hexc("#8A5A34")
    bm = bm_new()
    for x in (-0.8, 0.8):
        sweep(bm, [(x, -0.3, 0.0), (x, 0.0, 1.2)], 0.04, 6)
        sweep(bm, [(x, 0.3, 0.0), (x, 0.0, 1.2)], 0.04, 6)
    sweep(bm, [(-0.82, 0, 1.15), (0.82, 0, 1.15)], 0.04, 6)
    sweep(bm, [(-0.82, -0.16, 0.55), (0.82, -0.16, 0.55)], 0.035, 6)
    p.part(bm, [wood], smooth=180, colfn=bark(wood, hexc("#5A3A20")))
    bm = bm_new()
    for k in range(3):
        x = -0.5 + 0.3 * k
        m = T(x, -0.08, 0.05) @ R('X', 0.12)
        prim_box(bm, (0.08, 0.02, 0.95), (0, 0, 0.6), mat=m)
        prim_box(bm, (0.26, 0.05, 0.05), (0, 0, 0.12), mat=m)
    p.part(bm, [hexc("#C8B8A0")], mods=[BEV(0.01, 1, 40)], smooth=35, colfn=lambda pp, n, c, pi: c if pp.z > 0.2 else hexc("#6A4A30"))
    bm = bm_new()
    for x in (0.25, 0.42):
        sweep(bm, [(x, -0.12, 0.0), (x + 0.04, 0.02, 1.7)], 0.022, 6)
        lathe(bm, [(0, 0), (0.045, 0.04), (0.0, 0.2)], 4, mat=T(x + 0.04, 0.02, 1.7) @ R('X', -0.08))
    p.part(bm, [hexc("#B88A56")], smooth=60, colfn=lambda pp, n, c, pi: hexc("#B8B8C4") if pp.z > 1.69 else c)
    bm = bm_new()
    lathe(bm, [(0, 0.04), (0.38, 0.03), (0.4, 0.0), (0.38, -0.02), (0, -0.03)], 24,
          mat=T(-0.95, -0.35, 0.42) @ R('Z', 0.5) @ R('X', 1.25))

    def shield(pp, n, c, pi):
        rad = math.hypot(*(pp - Vector((-0.95, -0.35, 0.42))).to_tuple()[:2])
        q = math.atan2(pp.z - 0.42, pp.x + 0.95)
        return hexc("#3E62C8") if int((q + math.pi) / TAU * 4) % 2 else hexc("#F3C21E")
    p.part(bm, [hexc("#3E62C8")], smooth=50, colfn=shield)
    return p


@model("banner")
def banner(name):
    """Hanging wall banner (0.7 wide, 1.5 long, swallowtail) on a gilt rod, with a crown emblem.
    Cloth = tint. Hangs from the rod at z 0, down to -1.5 (front -Y)."""
    p = Prop(name, ao=0.4, ao_dist=0.3)
    bm = bm_new()
    rows = []
    for i in range(9):
        t = i / 8
        z = -1.5 * t
        row = []
        for j in range(7):
            u = j / 6
            x = -0.35 + 0.7 * u
            zz = z
            if i == 8:
                zz = z + 0.35 * (1 - abs(u - 0.5) * 2)
            row.append((x, -0.03 * math.sin(t * 3 + u * 2), zz))
        rows.append(row)
    strip(bm, rows)
    strip(bm, [list(reversed(rw)) for rw in rows])
    p.part(bm, [hexc("#FFFFFF", TINT)], smooth=180, grad=(0.75, 1.05),
           colfn=lambda pp, n, c, pi: hexc("#F3C21E") if abs(pp.x) > 0.31 else c)
    bm = bm_new()
    extrude_poly(bm, [(-0.18, -0.12), (0.18, -0.12), (0.2, 0.1), (0.1, 0.0), (0.0, 0.14), (-0.1, 0.0), (-0.2, 0.1)], 0.02,
                 mat=T(0, -0.06, -0.6) @ R('X', math.pi / 2))
    p.part(bm, [hexc("#F3C21E")], smooth=35)
    bm = bm_new()
    sweep(bm, [(-0.45, 0, 0.02), (0.45, 0, 0.02)], 0.03, 6)
    for x in (-0.47, 0.47):
        prim_uvsphere(bm, 0.05, 8, 4, center=(x, 0, 0.02))
    p.part(bm, [hexc("#D8A830")], smooth=180)
    return p


def _area(poly):
    a = 0.0
    for i in range(len(poly)):
        x0, y0 = poly[i]
        x1, y1 = poly[(i + 1) % len(poly)]
        a += x0 * y1 - x1 * y0
    return a / 2


def _build(names):
    built = {}
    for nm in names:
        reset()
        built[nm] = export(MODELS[nm]())
    return built


if __name__ == "__main__":
    import subprocess
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    jobs = 1
    for a in sys.argv[1:]:
        if a.startswith("-j"):
            jobs = int(a[2:] or os.cpu_count() or 1)
    names = [n for n in MODELS if not args or n in args]
    if jobs > 1 and len(names) > 1:
        # one process per prop, a few at a time (AO is pure Python, so this is the speed-up)
        procs, results = [], []
        pending = list(names)
        while pending or procs:
            while pending and len(procs) < jobs:
                nm = pending.pop(0)
                procs.append(subprocess.Popen([sys.executable, os.path.abspath(__file__), nm],
                                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True))
            done = [pr for pr in procs if pr.poll() is not None]
            for pr in done:
                out = pr.stdout.read()
                for line in out.splitlines():
                    if line.startswith("PROP") or "Error" in line or "Traceback" in line or line.startswith("  File"):
                        print(line, flush=True)
                procs.remove(pr)
            if not done:
                import time
                time.sleep(0.2)
    else:
        built = _build(names)
        print("BUILT %d props" % len(built))
