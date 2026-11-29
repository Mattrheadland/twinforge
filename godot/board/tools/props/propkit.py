"""Modelling kit for tools/props/build_props.py (bpy helpers, colour + AO bake, GLB export).

Run:  python3 tools/props/build_props.py            (all props)
      python3 tools/props/build_props.py tree_oak rock_a   (only some)

Every prop is modelled from code (bevels, subdivision, lathes, sweeps, metaballs),
then ambient occlusion, cavity and colour variation are baked into the vertex
colours (COLOR_0, stored as sRGB values, alpha = tint mask). One GLB per prop goes
to assets/props/<name>.glb with the painted mesh as object <name> and glowing parts
as <name>_glow. Blender +Z up / front -Y  ->  Godot +Y up / front +Z.

Tint mask (vertex alpha), read by board/prop_lib.gd:
  1.0  multiply by the instance tint
  0.5  multiply by the instance tint2
  0.0  keep the painted colour
"""
import math
import os
import random
import sys

import bpy  # noqa: F401  (must load before bmesh)
import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "props")
OUT = os.path.normpath(OUT)

TAU = math.tau
UP = Vector((0, 0, 1))

# ------------------------------------------------------------------ colour helpers

def hexc(h, mask=0.0, k=1.0):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return (min(1, r * k), min(1, g * k), min(1, b * k), mask)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3)) + (a[3],)


def mul(c, k):
    return (c[0] * k, c[1] * k, c[2] * k, c[3])


TINT = 1.0
TINT2 = 0.5

# ------------------------------------------------------------------ scene helpers

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


def bm_new():
    bm = bmesh.new()
    bm.faces.layers.int.new("pal")
    return bm


def pal_layer(bm):
    lay = bm.faces.layers.int.get("pal")
    if lay is None:
        lay = bm.faces.layers.int.new("pal")
    return lay


def track(bm):
    """Returns a function giving the faces created since the call."""
    before = set(bm.faces)
    return lambda: [f for f in bm.faces if f not in before]


def set_pal(bm, faces, idx):
    lay = pal_layer(bm)
    for f in faces:
        f[lay] = idx


def xform(bm, faces_or_verts, mat):
    verts = set()
    for e in faces_or_verts:
        if isinstance(e, bmesh.types.BMFace):
            verts.update(e.verts)
        else:
            verts.add(e)
    bmesh.ops.transform(bm, matrix=mat, verts=list(verts))


def T(x=0.0, y=0.0, z=0.0):
    return Matrix.Translation((x, y, z))


def S(x, y=None, z=None):
    if y is None:
        y = z = x
    m = Matrix.Identity(4)
    m[0][0], m[1][1], m[2][2] = x, y, z
    return m


def R(axis, ang):
    return Matrix.Rotation(ang, 4, axis)


def frame_to(direction):
    """Rotation matrix taking +Z to direction."""
    d = Vector(direction).normalized()
    return d.to_track_quat("Z", "Y").to_matrix().to_4x4()


# ------------------------------------------------------------------ primitives (into an existing bmesh)

def prim_box(bm, size, center=(0, 0, 0), pal=0, mat=None):
    t = track(bm)
    bmesh.ops.create_cube(bm, size=1.0)
    faces = t()
    m = T(*center) @ S(*size)
    if mat is not None:
        m = mat @ m
    xform(bm, faces, m)
    set_pal(bm, faces, pal)
    return faces


def prim_ico(bm, radius=1.0, subdiv=2, center=(0, 0, 0), pal=0, scale=(1, 1, 1), mat=None):
    t = track(bm)
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    faces = t()
    m = T(*center) @ S(radius * scale[0], radius * scale[1], radius * scale[2])
    if mat is not None:
        m = mat @ m
    xform(bm, faces, m)
    set_pal(bm, faces, pal)
    return faces


def prim_uvsphere(bm, radius=1.0, seg=16, rings=8, center=(0, 0, 0), pal=0, scale=(1, 1, 1), mat=None):
    t = track(bm)
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    faces = t()
    m = T(*center) @ S(radius * scale[0], radius * scale[1], radius * scale[2])
    if mat is not None:
        m = mat @ m
    xform(bm, faces, m)
    set_pal(bm, faces, pal)
    return faces


def lathe(bm, prof, seg, pal=0, phase=0.0, rfn=None, zfn=None, mat=None, cap_top=True, cap_bot=True):
    """Revolve a profile [(r, z) or (r, z, pal)] around Z. A zero radius closes to a point.
    rfn(theta, z, r) -> r modulates the radius; zfn(theta, z, r) -> z modulates heights."""
    lay = pal_layer(bm)
    rings = []
    for item in prof:
        r, z = item[0], item[1]
        if r <= 1e-6:
            # pole: single vertex
            zz = zfn(0.0, z, 0.0) if zfn else z
            rings.append([bm.verts.new((0, 0, zz))])
            continue
        ring = []
        for j in range(seg):
            th = phase + TAU * j / seg
            rr = rfn(th, z, r) if rfn else r
            zz = zfn(th, z, r) if zfn else z
            ring.append(bm.verts.new((math.cos(th) * rr, math.sin(th) * rr, zz)))
        rings.append(ring)
    faces = []
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        p = prof[i][2] if len(prof[i]) > 2 else pal
        for j in range(seg):
            j1 = (j + 1) % seg
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                f = bm.faces.new((a[0], b[j1], b[j]))
            elif len(b) == 1:
                f = bm.faces.new((a[j], a[j1], b[0]))
            else:
                f = bm.faces.new((a[j], a[j1], b[j1], b[j]))
            f[lay] = p
            faces.append(f)
    if cap_bot and len(rings[0]) > 1:
        f = bm.faces.new(list(reversed(rings[0])))
        f[lay] = prof[0][2] if len(prof[0]) > 2 else pal
        faces.append(f)
    if cap_top and len(rings[-1]) > 1:
        f = bm.faces.new(rings[-1])
        f[lay] = prof[-1][2] if len(prof[-1]) > 2 else pal
        faces.append(f)
    if mat is not None:
        xform(bm, faces, mat)
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return faces


def sweep(bm, pts, radii, seg, pal=0, rfn=None, cap_start=True, cap_end=True, twist=0.0, flat=None, mat=None):
    """Tube along a polyline. radii: list (one per point) or float. A zero end radius makes a point.
    rfn(theta, t, r) -> r for bark ridges etc. flat=(sx, sy) squashes the section."""
    lay = pal_layer(bm)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * n
    tangents = []
    for i in range(n):
        if i == 0:
            tg = pts[1] - pts[0]
        elif i == n - 1:
            tg = pts[-1] - pts[-2]
        else:
            tg = (pts[i + 1] - pts[i - 1])
        tangents.append(tg.normalized())
    # parallel transport frame
    ref = Vector((1, 0, 0)) if abs(tangents[0].x) < 0.9 else Vector((0, 1, 0))
    nrm = tangents[0].cross(ref).normalized()
    rings = []
    for i in range(n):
        if i > 0:
            axis = tangents[i - 1].cross(tangents[i])
            if axis.length > 1e-6:
                ang = tangents[i - 1].angle(tangents[i])
                nrm = Matrix.Rotation(ang, 3, axis.normalized()) @ nrm
        bin_ = tangents[i].cross(nrm).normalized()
        nn = bin_.cross(tangents[i]).normalized()
        r = radii[i]
        t = i / max(1, n - 1)
        if r <= 1e-6:
            rings.append([bm.verts.new(pts[i])])
            continue
        ring = []
        for j in range(seg):
            th = TAU * j / seg + twist * t
            rr = rfn(th, t, r) if rfn else r
            cx, cy = math.cos(th) * rr, math.sin(th) * rr
            if flat:
                cx *= flat[0]
                cy *= flat[1]
            ring.append(bm.verts.new(pts[i] + nn * cx + bin_ * cy))
        rings.append(ring)
    faces = []
    for i in range(n - 1):
        a, b = rings[i], rings[i + 1]
        for j in range(seg):
            j1 = (j + 1) % seg
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                f = bm.faces.new((a[0], b[j], b[j1]))
            elif len(b) == 1:
                f = bm.faces.new((a[j], b[0], a[j1]))
            else:
                f = bm.faces.new((a[j], b[j], b[j1], a[j1]))
            f[lay] = pal
            faces.append(f)
    if cap_start and len(rings[0]) > 1:
        f = bm.faces.new(list(reversed(rings[0])))
        f[lay] = pal
        faces.append(f)
    if cap_end and len(rings[-1]) > 1:
        f = bm.faces.new(rings[-1])
        f[lay] = pal
        faces.append(f)
    if mat is not None:
        xform(bm, faces, mat)
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return faces


def extrude_poly(bm, poly, depth, pal=0, mat=None, side_pal=None):
    """A flat 2D polygon (list of (x, y), counter-clockwise) extruded along +Z from 0 to depth."""
    lay = pal_layer(bm)
    bot = [bm.verts.new((x, y, 0)) for x, y in poly]
    top = [bm.verts.new((x, y, depth)) for x, y in poly]
    faces = []
    f = bm.faces.new(list(reversed(bot)))
    f[lay] = pal
    faces.append(f)
    f = bm.faces.new(top)
    f[lay] = pal
    faces.append(f)
    m = len(poly)
    for i in range(m):
        i1 = (i + 1) % m
        f = bm.faces.new((bot[i], bot[i1], top[i1], top[i]))
        f[lay] = pal if side_pal is None else side_pal
        faces.append(f)
    if mat is not None:
        xform(bm, faces, mat)
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return faces


def strip(bm, rows, pal=0, mat=None):
    """A grid surface from rows of points (list of lists of equal length)."""
    lay = pal_layer(bm)
    vr = [[bm.verts.new(Vector(p)) for p in row] for row in rows]
    faces = []
    for i in range(len(vr) - 1):
        for j in range(len(vr[i]) - 1):
            a, b, c, d = vr[i][j], vr[i][j + 1], vr[i + 1][j + 1], vr[i + 1][j]
            if a.co == d.co or b.co == c.co:
                f = bm.faces.new((a, b, c) if a.co == d.co else (a, b, d))
            else:
                f = bm.faces.new((a, b, c, d))
            f[lay] = pal
            faces.append(f)
    if mat is not None:
        xform(bm, faces, mat)
    return faces


def star_poly(n, r_out, r_in, phase=math.pi / 2):
    pts = []
    for i in range(n * 2):
        a = phase + math.pi * i / n
        r = r_out if i % 2 == 0 else r_in
        pts.append((math.cos(a) * r, math.sin(a) * r))
    return pts


def heart_poly(size, n=24):
    pts = []
    for i in range(n):
        t = TAU * i / n
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x * size / 17.0, (y + 2) * size / 17.0))
    return pts


def circle_poly(r, n=20, sx=1.0, sy=1.0):
    return [(math.cos(TAU * i / n) * r * sx, math.sin(TAU * i / n) * r * sy) for i in range(n)]


def displace(bm, amp, freq, seed=0.0, faces=None, axis_scale=(1, 1, 1)):
    verts = set()
    for f in (faces if faces is not None else bm.faces):
        verts.update(f.verts)
    bm.normal_update()
    off = Vector((seed * 13.1, seed * 7.7, seed * 3.3))
    for v in verts:
        p = Vector((v.co.x * axis_scale[0], v.co.y * axis_scale[1], v.co.z * axis_scale[2])) * freq + off
        d = noise.noise(p) + 0.5 * noise.noise(p * 2.3)
        v.co += v.normal * d * amp


def meta_bm(balls, resolution=0.08, threshold=0.6):
    """balls: list of (center, radius) or (center, radius, (sx, sy, sz)). Returns a bmesh."""
    mb = bpy.data.metaballs.new("mb")
    mb.resolution = resolution
    mb.render_resolution = resolution
    mb.threshold = threshold
    for b in balls:
        e = mb.elements.new()
        e.co = b[0]
        e.radius = b[1]
        if len(b) > 2:
            e.type = 'ELLIPSOID'
            e.size_x, e.size_y, e.size_z = b[2]
        if len(b) > 3:
            e.stiffness = b[3]
    ob = link(bpy.data.objects.new("mbo", mb))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob)
    bm = bm_new()
    bm.from_mesh(me)
    pal_layer(bm)
    bpy.data.meshes.remove(me)
    return bm


def text_bm(ch, size, depth, bevel=0.0, pal=0):
    cu = bpy.data.curves.new("t", 'FONT')
    cu.body = ch
    cu.size = size
    cu.extrude = depth * 0.5
    cu.bevel_depth = bevel
    cu.bevel_resolution = 0
    cu.resolution_u = 2
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    ob = link(bpy.data.objects.new("to", cu))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob)
    bm = bm_new()
    bm.from_mesh(me)
    lay = pal_layer(bm)
    for f in bm.faces:
        f[lay] = pal
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bpy.data.meshes.remove(me)
    return bm


def merge_bm(dst, src, mat=None):
    """Copies src geometry (with pal) into dst."""
    me = bpy.data.meshes.new("tmp")
    src.to_mesh(me)
    if mat is not None:
        me.transform(mat)
    t = track(dst)
    dst.from_mesh(me)
    bpy.data.meshes.remove(me)
    return t()


def tri_count_bm(bm):
    return sum(len(f.verts) - 2 for f in bm.faces)


# ------------------------------------------------------------------ prop builder

class Prop:
    def __init__(self, name, ao=0.6, ao_dist=0.6, cavity=1.0, ground=True):
        self.name = name
        self.parts = []      # (mesh, glow)
        self.ao = ao
        self.ao_dist = ao_dist
        self.cavity = cavity
        self.ground = ground
        self.base_mat = None   # applied after every part's own mat (e.g. a lean or shear)

    def part(self, bm, pal, mods=(), smooth=180, glow=False, mat=None, grad=None, nz=0.0, nzf=3.0,
             colfn=None, post=None, target=None, seed=0.0, wn=True, ao=1.0, pfn=None):
        """bm: bmesh with 'pal' face ints. pal: list of colours (r, g, b, mask) in sRGB.
        mods: [('BEVEL', {...}), ('SUBSURF', {...}), ...] applied in order.
        smooth: sharp-edge angle in degrees (180 = all smooth, 0 = flat).
        grad: (bottom_k, top_k) brightness over the part's height. nz: colour noise amount.
        colfn(pos, nrm, col, pal_idx) -> col. post(bm) runs after modifiers. target: max tris (decimate)."""
        me = bpy.data.meshes.new("p")
        bm.to_mesh(me)
        bm.free()
        ob = link(bpy.data.objects.new("p", me))
        for kind, kw in mods:
            m = ob.modifiers.new(kind.lower(), kind)
            for k, v in kw.items():
                setattr(m, k, v)
        if mods:
            dg = bpy.context.evaluated_depsgraph_get()
            me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        else:
            me2 = me.copy()
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)
        if post is not None or target is not None:
            b2 = bmesh.new()
            b2.from_mesh(me2)
            if post is not None:
                post(b2)
            b2.to_mesh(me2)
            b2.free()
        if target is not None:
            tris = sum(len(p.vertices) - 2 for p in me2.polygons)
            if tris > target:
                ob = link(bpy.data.objects.new("d", me2))
                d = ob.modifiers.new("dec", 'DECIMATE')
                d.ratio = target / tris
                dg = bpy.context.evaluated_depsgraph_get()
                me3 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
                bpy.data.objects.remove(ob)
                bpy.data.meshes.remove(me2)
                me2 = me3
        # colours (in the part's own space, before mat)
        zs = [v.co.z for v in me2.vertices] or [0, 1]
        z0, z1 = min(zs), max(zs)
        palattr = me2.attributes.get("pal")
        col = me2.color_attributes.new("Color", 'FLOAT_COLOR', 'CORNER')
        me2.calc_loop_triangles()
        cn = me2.corner_normals if hasattr(me2, "corner_normals") else None
        off = Vector((seed * 5.3 + 1.7, seed * 2.9, seed * 8.1))
        for poly in me2.polygons:
            pi = palattr.data[poly.index].value if palattr else 0
            pi = min(max(pi, 0), len(pal) - 1)
            base = pal[pi]
            if pfn is not None:
                base = pfn(poly.center, poly.normal, base, pi)
            for li in poly.loop_indices:
                vi = me2.loops[li].vertex_index
                p = me2.vertices[vi].co
                c = base
                if grad is not None:
                    t = (p.z - z0) / max(1e-6, z1 - z0)
                    c = mul(c, grad[0] + (grad[1] - grad[0]) * t)
                if nz > 0:
                    k = 1.0 + nz * noise.noise(p * nzf + off)
                    c = mul(c, k)
                if colfn is not None:
                    n = cn[li].vector if cn is not None else poly.normal
                    c = colfn(p, n, c, pi)
                col.data[li].color = (c[0], c[1], c[2], c[3])
        if mat is not None:
            me2.transform(mat)
        if self.base_mat is not None:
            me2.transform(self.base_mat)
        # shading
        for poly in me2.polygons:
            poly.use_smooth = True
        if smooth < 180:
            me2.set_sharp_from_angle(angle=math.radians(max(smooth, 0.01)))
        me2["wn"] = 1 if wn else 0
        me2["aok"] = ao
        self.parts.append((me2, glow))

    # -------------------------------------------------------------- finalize

    def build(self):
        results = []
        for glow in (False, True):
            meshes = [m for m, g in self.parts if g == glow]
            if not meshes:
                continue
            objs = []
            for m in meshes:
                # per-corner AO strength multiplier stored as a face attribute
                a = m.attributes.new("aok", 'FLOAT', 'FACE')
                v = float(m.get("aok", 1.0))
                for d in a.data:
                    d.value = v
                objs.append(link(bpy.data.objects.new("o", m)))
            main = objs[0]
            with bpy.context.temp_override(active_object=main, selected_editable_objects=objs, object=main):
                bpy.ops.object.join()
            main.name = self.name + ("_glow" if glow else "")
            if not glow:
                w = main.modifiers.new("wn", 'WEIGHTED_NORMAL')
                w.keep_sharp = True
                w.weight = 50
                dg = bpy.context.evaluated_depsgraph_get()
                me = bpy.data.meshes.new_from_object(main.evaluated_get(dg))
                main.modifiers.clear()
                old = main.data
                main.data = me
                bpy.data.meshes.remove(old)
            results.append((main, glow))
        # AO over everything
        allv, allp = [], []
        for ob, _g in results:
            base = len(allv)
            allv += [v.co.copy() for v in ob.data.vertices]
            allp += [[base + i for i in p.vertices] for p in ob.data.polygons]
        bvh = BVHTree.FromPolygons(allv, allp, epsilon=0.0)
        for ob, glow in results:
            if not glow:
                self._shade(ob.data, bvh)
            for a in ("pal", "aok"):
                if a in ob.data.attributes:
                    ob.data.attributes.remove(ob.data.attributes[a])
        return results

    def _shade(self, me, bvh):
        dirs = _ao_dirs(48)
        cn = me.corner_normals
        col = me.color_attributes["Color"]
        aok = me.attributes.get("aok")
        # cavity per vertex
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.verts.ensure_lookup_table()
        cav = [0.0] * len(bm.verts)
        for v in bm.verts:
            if not v.link_edges:
                continue
            n = v.normal
            s = 0.0
            for e in v.link_edges:
                o = e.other_vert(v)
                d = o.co - v.co
                if d.length > 1e-7:
                    s += n.dot(d.normalized())
            cav[v.index] = s / len(v.link_edges)
        bm.free()
        cache = {}
        dist = self.ao_dist
        for poly in me.polygons:
            k = aok.data[poly.index].value if aok else 1.0
            for li in poly.loop_indices:
                vi = me.loops[li].vertex_index
                n = cn[li].vector
                key = (vi, round(n.x, 2), round(n.y, 2), round(n.z, 2))
                if key not in cache:
                    p = me.vertices[vi].co
                    cache[key] = _ao(bvh, p, n, dirs, dist, self.ground)
                occ = cache[key]
                c = col.data[li].color
                f = 1.0 - self.ao * k * occ
                cv = cav[vi] * self.cavity
                if cv < 0:      # convex: edge highlight
                    f *= 1.0 + min(0.22, -cv * 0.9)
                else:           # concave: crevice
                    f *= 1.0 - min(0.3, cv * 0.9)
                col.data[li].color = (min(1, c[0] * f), min(1, c[1] * f), min(1, c[2] * f), c[3])


_AO_CACHE = {}


def _ao_dirs(n):
    if n in _AO_CACHE:
        return _AO_CACHE[n]
    out = []
    ga = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        u = (i + 0.5) / n
        r = math.sqrt(u)               # cosine weighted
        th = ga * i
        out.append(Vector((math.cos(th) * r, math.sin(th) * r, math.sqrt(max(0.0, 1 - u)))))
    _AO_CACHE[n] = out
    return out


def _ao(bvh, p, n, dirs, dist, ground):
    n = n.normalized()
    ref = Vector((1, 0, 0)) if abs(n.x) < 0.9 else Vector((0, 1, 0))
    tx = n.cross(ref).normalized()
    ty = n.cross(tx)
    org = p + n * 0.002
    occ = 0.0
    for d in dirs:
        w = tx * d.x + ty * d.y + n * d.z
        hit = bvh.ray_cast(org, w, dist)
        h = hit[3] if hit[0] is not None else None
        if ground and w.z < -1e-4 and org.z > -0.02:
            g = max(0.0, org.z + 0.01) / -w.z
            if g < dist and (h is None or g < h):
                h = g
        if h is not None:
            occ += 1.0 - (max(0.0, min(1.0, h / dist))) ** 0.7
    return occ / len(dirs)


def export(prop):
    res = prop.build()
    for ob in bpy.context.scene.objects:
        ob.select_set(False)
    tris = 0
    for ob, glow in res:
        ob.select_set(True)
        me = ob.data
        me.color_attributes.active_color = me.color_attributes["Color"]
        me.color_attributes.render_color_index = me.color_attributes.find("Color")
        tris += sum(len(p.vertices) - 2 for p in me.polygons)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, prop.name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=path, export_format='GLB', use_selection=True, export_apply=True,
        export_materials='NONE', export_vertex_color='ACTIVE', export_all_vertex_colors=False,
        export_normals=True, export_texcoords=False, export_tangents=False, export_yup=True,
        export_animations=False, export_skins=False, export_morph=False, export_extras=False,
        export_attributes=False)
    detail = ", ".join("%s %d" % (ob.name, sum(len(p.vertices) - 2 for p in ob.data.polygons)) for ob, _ in res)
    print("PROP %-16s %6d tris  (%s)" % (prop.name, tris, detail))
    return tris


# ------------------------------------------------------------------ modifier shorthands

def BEV(w, seg=2, angle=40, clamp=True, harden=False, profile=0.5):
    return ('BEVEL', dict(width=w, segments=seg, limit_method='ANGLE', angle_limit=math.radians(angle),
                          use_clamp_overlap=clamp, harden_normals=harden, profile=profile))


def SUB(levels=1):
    return ('SUBSURF', dict(levels=levels, render_levels=levels))


def rnd(seed):
    return random.Random(seed)


