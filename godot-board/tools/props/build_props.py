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
        p.part(bm, [cream], mods=[BEV(0.012, 2, 40)], smooth=35, mat=place, nz=0.02)
        if fname in ("front", "back"):
            ch = letter if fname == "front" else "ABC"[(var + 1) % 3]
            bm = text_bm(ch, 0.48, 0.05, bevel=0.008)
            p.part(bm, [body], mat=place @ T(0, -0.01, 0.03), smooth=40)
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
    lathe(bm, prof, 24)
    p.part(bm, [wax], mat=place, smooth=50, nz=0.03, nzf=8)
    # paper wrapper with fine fluting
    bm = bm_new()
    w0, w1 = 0.22, L - 0.12
    lathe(bm, [(r + 0.012, w0), (r + 0.016, w0 + 0.01), (r + 0.016, w1 - 0.01), (r + 0.012, w1)], 24,
          rfn=lambda th, z, rr: rr + 0.003 * math.cos(th * 12), cap_top=False, cap_bot=False)
    p.part(bm, [paper], mat=place, smooth=60, nz=0.03, nzf=6)
    # printed bands on the wrapper (thin raised rings) + zigzag band made of small diamonds
    for z in (w0 + 0.08, w0 + 0.13, w1 - 0.13, w1 - 0.08):
        bm = bm_new()
        lathe(bm, [(r + 0.017, z - 0.015), (r + 0.02, z - 0.012), (r + 0.02, z + 0.012), (r + 0.017, z + 0.015)],
              24, cap_top=False, cap_bot=False)
        p.part(bm, [stripe], mat=place)
    bm = bm_new()
    zm = (w0 + w1) / 2
    for k in range(12):
        a = TAU * k / 12
        for dz, sc in ((-0.11, 0.7), (0.0, 1.0), (0.11, 0.7)):
            pts = [(0, -0.05 * sc), (0.035 * sc, 0), (0, 0.05 * sc), (-0.035 * sc, 0)]
            m = R('Z', a) @ T(r + 0.016, 0, zm + dz) @ R('Y', math.pi / 2)
            extrude_poly(bm, pts, 0.004, mat=m)
    p.part(bm, [hexc("#F4F4F4", TINT)], mat=place, smooth=40)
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
            w = r.uniform(0.22, 0.34)
            w = min(w, hx + 0.06 - x)
            for f in prim_box(bm, (w - 0.015, 0.1, 0.17), (x + w / 2, side * (hy + 0.03), 0.085)):
                f[lay] = k % 3
            x += w
            k += 1
        y = -hy - 0.05
        while y < hy + 0.05:
            w = min(r.uniform(0.22, 0.34), hy + 0.06 - y)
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
    rows = 5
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
                n = 9
                for j in range(n):
                    x = -(W + 0.3) / 2 + (j + 0.5) * (W + 0.3) / n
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
        p.part(bm, rcols, mods=[BEV(0.02, 2 if style in ("toy", "cottage") else 1, 40)], smooth=35, nz=0.05, nzf=5,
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
    fy = -hy - 0.005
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
        wins = [((hx + 0.005, -0.25, 0.75), math.pi / 2), ((-hx - 0.005, 0.0, 0.75), -math.pi / 2)]
    else:
        wins = [((0.38, fy, 0.72), 0.0), ((hx + 0.005, 0.0, 0.7), math.pi / 2), ((-hx - 0.005, 0.0, 0.7), -math.pi / 2),
                ((0.0, hy + 0.005, 0.72), math.pi)]
    for (x, y, z), a in wins:
        m = T(x, y, z) @ R('Z', a)
        if style == "bog":
            m = m @ R('Y', r.uniform(-0.1, 0.1))
        bm = bm_new()
        prim_box(bm, (0.38, 0.06, 0.05), (0, -0.01, 0.17))
        prim_box(bm, (0.44, 0.09, 0.05), (0, -0.02, -0.18))
        prim_box(bm, (0.05, 0.06, 0.36), (-0.17, -0.01, 0))
        prim_box(bm, (0.05, 0.06, 0.36), (0.17, -0.01, 0))
        prim_box(bm, (0.3, 0.035, 0.025), (0, -0.015, 0))
        prim_box(bm, (0.025, 0.035, 0.3), (0, -0.015, 0))
        p.part(bm, [trim], mods=[BEV(0.01, 1, 40)], smooth=35, mat=m)
        if style in ("toy", "cottage", "hut"):
            bm = bm_new()
            for sx in (-1, 1):
                prim_box(bm, (0.12, 0.03, 0.36), (sx * 0.27, -0.01, 0))
                for k in range(4):
                    prim_box(bm, (0.1, 0.012, 0.022), (sx * 0.27, -0.028, -0.12 + 0.08 * k))
            p.part(bm, [hexc("#FFFFFF", TINT2)], smooth=35, mat=m, colfn=lambda pp, n, c, pi: mul(c, 0.82))
        bm = bm_new()
        prim_box(bm, (0.3, 0.01, 0.3), (0, 0.012, 0))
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
        prof = [(rr * 0.8, -0.15), (rr, 0.0), (rr * 1.06, h * 0.68), (rr * 0.5, h * 0.88), (0.0, h)]
        lathe(bm, prof, 6, phase=r.uniform(0, 1))
        tilt = 0.3 if d < 0.2 else 0.55
        m = T(math.cos(a) * d, math.sin(a) * d, 0) @ R('Z', a) @ R('Y', tilt)
        p.part(bm, [hexc("#FFFFFF", TINT)], glow=True, mods=[BEV(0.018, 1, 20)], smooth=0, mat=m,
               grad=(0.8, 1.0), colfn=facet)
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
        lathe(bm, [(0.04, 0), (0.045, 0.08), (0, 0.15)], 6)
        m = T(math.cos(a) * 0.42, math.sin(a) * 0.38, -0.02) @ R('Z', a) @ R('Y', 0.9)
        p.part(bm, [hexc("#FFFFFF", TINT)], glow=True, smooth=0, mat=m, grad=(0.8, 1.0), colfn=facet)
    return p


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
            [(-0.17, 0.31), (-0.05, 0.33), (-0.12, 0.42)],             # left eye
            [(0.05, 0.33), (0.17, 0.31), (0.12, 0.42)],                # right eye
            [(-0.03, 0.25), (0.03, 0.25), (0.0, 0.3)],                 # nose
            [(-0.2, 0.2), (-0.12, 0.15), (-0.06, 0.18), (-0.03, 0.13), (0.03, 0.13), (0.06, 0.18),
             (0.12, 0.15), (0.2, 0.2), (0.1, 0.09), (0.0, 0.07), (-0.1, 0.09)],  # grin with two teeth
        ]
        for poly in polys:
            ccw = poly if _area(poly) > 0 else list(reversed(poly))
            extrude_poly(cb, ccw, 0.3, mat=T(0, -0.27, 0) @ R('X', math.pi / 2), pal=1)
        me = bpy.data.meshes.new("cut")
        cb.to_mesh(me)
        cutter = link(bpy.data.objects.new("cut", me))
        cutter.hide_render = True
        mods = [('BOOLEAN', dict(object=cutter, operation='DIFFERENCE', solver='EXACT'))]
    p.part(bm, [orange, hexc("#F2B24A")], mods=mods, smooth=40 if face else 180, colfn=colfn)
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
        p.part(gb, [hexc("#FFD24A")], glow=True,
               colfn=lambda pp, nn, c, pi: mix(c, hexc("#FFF2B0"), max(0.0, 1 - abs(pp.x) * 5) * 0.5))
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
