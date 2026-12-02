## The toy box world, dressed for the final opening (v5 shots 4-9 and the storm shots).
##
## Props.ToyBox and Props.BoardNight are built from plain boxes and cylinders. This keeps their
## nodes (every shot moves them: the lid, the door, the star) and upgrades them in place:
##   - every box part gets bevelled edges (a chamfered box of the same size),
##   - the carved flat colours become painted wood (chipped at the edges), gilt trim, a plank
##     floor and a felt lining with a printed dot,
##   - new dressing inside: felt hills, felt trees, letter-block towers, bunting with fairy
##     lights, a dado rail and panels on the back wall, rope mouldings and finials, corner
##     brackets, lanterns by the Star Bridge door, a gold-studded forge plinth,
##   - the board mat gets a printed card face, and a music box sits on the rug by the box.
## All the new static dressing is merged into one mesh per material (a handful of draws), and
## the warm lights follow the Forge Star's brightness, so the storm and the flickers dim them.
extends RefCounted

const Props := preload("res://cine/cine_props.gd")
const PAINT := preload("res://cine/shaders/toy_paint.gdshader")
const FELT := preload("res://cine/shaders/toy_felt.gdshader")
const GILT := preload("res://cine/shaders/toy_gilt.gdshader")
const PLANKS := preload("res://cine/shaders/toy_planks.gdshader")
const BOARD := preload("res://cine/shaders/board_print.gdshader")
const LAMP := preload("res://cine/shaders/lamp_halo.gdshader")

# ------------------------------------------------------------------ materials

static func paint_mat(c: Color, hi: Color, y0 := 0.0, y1 := 3.0, wear := 0.6, gloss := 0.55) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PAINT
	m.set_shader_parameter("paint", c)
	m.set_shader_parameter("paint_hi", hi)
	m.set_shader_parameter("y0", y0)
	m.set_shader_parameter("y1", y1)
	m.set_shader_parameter("wear", wear)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("noise", Props.noise())
	return m

static func felt_mat(c: Color, hi := Color(-1, 0, 0), dots := 0.0, dot_col := Color(0.95, 0.8, 0.4), dot_scale := 3.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FELT
	m.set_shader_parameter("felt", c)
	m.set_shader_parameter("felt_hi", c.lightened(0.45) if hi.r < 0.0 else hi)
	m.set_shader_parameter("dots", dots)
	m.set_shader_parameter("dot_col", dot_col)
	m.set_shader_parameter("dot_scale", dot_scale)
	m.set_shader_parameter("noise", Props.noise())
	return m

static func gilt_mat(sheen := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GILT
	m.set_shader_parameter("sheen", sheen)
	m.set_shader_parameter("noise", Props.noise())
	return m

static func plank_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PLANKS
	m.set_shader_parameter("noise", Props.noise())
	return m

# ------------------------------------------------------------------ mesh builders
# Godot's front faces wind clockwise seen from outside: for outward normal N, the triangle
# (a, b, c) must have (b - a) x (c - a) pointing along -N. The helpers below fix the order
# from the normal they're given, and write that normal (flat shading where it matters).

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO, e := 0.0) -> void:
	var smooth := na != Vector3.ZERO
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
		if smooth:
			var tn := nb
			nb = nc
			nc = tn
	st.set_color(col)
	st.set_uv2(Vector2(e, 0.0))
	st.set_normal(na if smooth else n)
	st.set_uv(Vector2(a.x + a.z, a.y))
	st.add_vertex(a)
	st.set_normal(nb if smooth else n)
	st.set_uv(Vector2(b.x + b.z, b.y))
	st.add_vertex(b)
	st.set_normal(nc if smooth else n)
	st.set_uv(Vector2(c.x + c.z, c.y))
	st.add_vertex(c)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, e := 0.0) -> void:
	_tri(st, a, b, c, n, col, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, e)
	_tri(st, a, c, d, n, col, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, e)

## A box `size` with every edge chamfered `b` wide, centred on xf's origin.
static func cbox_into(st: SurfaceTool, xf: Transform3D, size: Vector3, b: float, col := Color.WHITE) -> void:
	var h := size * 0.5
	b = minf(b, minf(h.x, minf(h.y, h.z)) * 0.9)
	var i_ := h - Vector3(b, b, b)
	var bs := xf.basis
	var P := func(v: Vector3) -> Vector3: return xf * v
	var N := func(v: Vector3) -> Vector3: return (bs * v).normalized()
	# faces
	for ax in 3:
		for s: float in [-1.0, 1.0]:
			var pts: Array = []
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var v := Vector3.ZERO
				v[ax] = s * h[ax]
				v[(ax + 1) % 3] = q.x * i_[(ax + 1) % 3]
				v[(ax + 2) % 3] = q.y * i_[(ax + 2) % 3]
				pts.append(P.call(v))
			var nv := Vector3.ZERO
			nv[ax] = s
			_quad(st, pts[0], pts[1], pts[2], pts[3], N.call(nv), col)
	# edges
	for ax in 3:
		var a2 := (ax + 1) % 3
		var k := (ax + 2) % 3
		for s1: float in [-1.0, 1.0]:
			for s2: float in [-1.0, 1.0]:
				var e: Array = []
				for kk: float in [-1.0, 1.0]:
					var p1 := Vector3.ZERO
					p1[ax] = s1 * h[ax]
					p1[a2] = s2 * i_[a2]
					p1[k] = kk * i_[k]
					var p2 := Vector3.ZERO
					p2[ax] = s1 * i_[ax]
					p2[a2] = s2 * h[a2]
					p2[k] = kk * i_[k]
					e.append(p1)
					e.append(p2)
				var nv := Vector3.ZERO
				nv[ax] = s1
				nv[a2] = s2
				_quad(st, P.call(e[0]), P.call(e[2]), P.call(e[3]), P.call(e[1]), N.call(nv), col, 1.0)
	# corners
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var a := Vector3(sx * h.x, sy * i_.y, sz * i_.z)
				var bb := Vector3(sx * i_.x, sy * h.y, sz * i_.z)
				var c := Vector3(sx * i_.x, sy * i_.y, sz * h.z)
				_tri(st, P.call(a), P.call(bb), P.call(c), N.call(Vector3(sx, sy, sz)), col, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, 1.0)

static func cbox(size: Vector3, b: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	cbox_into(st, Transform3D.IDENTITY, size, b)
	return st.commit()

## A turned shape round the Y axis: prof is [Vector2(radius, y), ...] bottom to top. Smooth
## normals along the profile, except where a point is repeated (a crisp edge).
static func lathe_into(st: SurfaceTool, xf: Transform3D, prof: Array, seg := 20, col := Color.WHITE) -> void:
	var n := prof.size()
	var pn: Array = []   # the 2D normal at each profile point (r, y)
	for i in n:
		var a: Vector2 = prof[maxi(0, i - 1)]
		var c: Vector2 = prof[mini(n - 1, i + 1)]
		var tg := (c - a)
		if i > 0 and (prof[i] as Vector2).is_equal_approx(prof[i - 1]):
			tg = c - prof[i]
		elif i < n - 1 and (prof[i] as Vector2).is_equal_approx(prof[i + 1]):
			tg = prof[i] - a
		if tg.length() < 0.00001:
			tg = Vector2(0, 1)
		pn.append(Vector2(tg.y, -tg.x).normalized())
	for i in n - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		if p0.is_equal_approx(p1):
			continue
		for j in seg:
			var a0 := TAU * float(j) / seg
			var a1 := TAU * float(j + 1) / seg
			var v00 := xf * Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v01 := xf * Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v10 := xf * Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := xf * Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			var n0: Vector2 = pn[i]
			var n1: Vector2 = pn[i + 1]
			var m00 := (xf.basis * Vector3(cos(a0) * n0.x, n0.y, sin(a0) * n0.x)).normalized()
			var m01 := (xf.basis * Vector3(cos(a1) * n0.x, n0.y, sin(a1) * n0.x)).normalized()
			var m10 := (xf.basis * Vector3(cos(a0) * n1.x, n1.y, sin(a0) * n1.x)).normalized()
			var m11 := (xf.basis * Vector3(cos(a1) * n1.x, n1.y, sin(a1) * n1.x)).normalized()
			var fn := (m00 + m11).normalized()
			if fn == Vector3.ZERO:
				fn = (xf.basis * Vector3(0, signf(n0.y), 0)).normalized()
			_tri(st, v00, v10, v11, fn, col, m00, m10, m11)
			_tri(st, v00, v11, v01, fn, col, m00, m11, m01)

## A round tube through pts (radius r), normals pointing out from the centre line.
static func tube_into(st: SurfaceTool, pts: Array, r: float, seg := 8, col := Color.WHITE, caps := false) -> void:
	var n := pts.size()
	var rings: Array = []
	var prev := Vector3.ZERO
	for i in n:
		var a: Vector3 = pts[maxi(0, i - 1)]
		var c: Vector3 = pts[mini(n - 1, i + 1)]
		var t := (c - a).normalized()
		var side := t.cross(Vector3.UP)
		if side.length() < 0.05:
			side = t.cross(Vector3.RIGHT)
		side = side.normalized()
		if prev != Vector3.ZERO and side.dot(prev) < 0.0:
			side = -side
		prev = side
		var up := side.cross(t).normalized()
		var ring: Array = []
		for j in seg + 1:
			var ang := TAU * float(j) / seg
			ring.append(side * cos(ang) + up * sin(ang))
		rings.append(ring)
	for i in n - 1:
		for j in seg:
			var d00: Vector3 = rings[i][j]
			var d01: Vector3 = rings[i][j + 1]
			var d10: Vector3 = rings[i + 1][j]
			var d11: Vector3 = rings[i + 1][j + 1]
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[i + 1]
			var fn := (d00 + d11).normalized()
			_tri(st, p0 + d00 * r, p1 + d10 * r, p1 + d11 * r, fn, col, d00, d10, d11)
			_tri(st, p0 + d00 * r, p1 + d11 * r, p0 + d01 * r, fn, col, d00, d11, d01)
	if caps:
		for e in [0, n - 1]:
			var c: Vector3 = pts[e]
			var dirn: Vector3 = ((pts[e] as Vector3) - (pts[1] as Vector3) if e == 0 else (pts[e] as Vector3) - (pts[e - 1] as Vector3)).normalized()
			for j in seg:
				_tri(st, c, c + (rings[e][j] as Vector3) * r, c + (rings[e][j + 1] as Vector3) * r, dirn, col)

## A twisted two-strand rope along pts.
static func rope_into(st: SurfaceTool, pts: Array, r: float, twist := 9.0, col := Color.WHITE) -> void:
	var dense: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var steps := maxi(2, int(a.distance_to(b) / (r * 0.9)))
		for k in steps:
			dense.append(a.lerp(b, float(k) / steps))
	dense.append(pts[pts.size() - 1])
	for strand in 2:
		var sp: Array = []
		var acc := 0.0
		for i in dense.size():
			var a: Vector3 = dense[maxi(0, i - 1)]
			var c: Vector3 = dense[mini(dense.size() - 1, i + 1)]
			if i > 0:
				acc += (dense[i] as Vector3).distance_to(dense[i - 1])
			var t := (c - a).normalized()
			var side := t.cross(Vector3.UP)
			if side.length() < 0.05:
				side = t.cross(Vector3.RIGHT)
			side = side.normalized()
			var up := side.cross(t).normalized()
			var ang := acc * twist / r * 0.12 + PI * strand
			sp.append((dense[i] as Vector3) + (side * cos(ang) + up * sin(ang)) * r * 0.48)
		tube_into(st, sp, r * 0.56, 6, col)

## A soft felt hill: an elliptical dome with lumps, its rim tucked just under the floor.
static func hill_into(st: SurfaceTool, c: Vector3, rx: float, rz: float, h: float, seed_v: float, col := Color.WHITE) -> void:
	var rings := 9
	var seg := 28
	var H := func(u: float, a: float) -> float:
		var base := pow(maxf(0.0, 1.0 - u * u), 1.35)
		var lump := 0.09 * sin(a * 3.0 + seed_v) * sin(u * 5.0 + seed_v * 1.7) + 0.05 * sin(a * 5.0 + seed_v * 2.3)
		return h * base * (1.0 + lump) - 0.04 * (1.0 - base)
	var Pp := func(u: float, a: float) -> Vector3:
		return c + Vector3(cos(a) * rx * u, H.call(u, a), sin(a) * rz * u)
	var Nn := func(u: float, a: float) -> Vector3:
		var e := 0.01
		var pu: Vector3 = Pp.call(minf(u + e, 1.0), a) - Pp.call(maxf(u - e, 0.0), a)
		var pa: Vector3 = Pp.call(maxf(u, 0.02), a + e) - Pp.call(maxf(u, 0.02), a - e)
		var nv := pa.cross(pu).normalized()
		if nv.y < 0.0:
			nv = -nv
		return nv
	for i in rings:
		var u0 := float(i) / rings
		var u1 := float(i + 1) / rings
		for j in seg:
			var a0 := TAU * float(j) / seg
			var a1 := TAU * float(j + 1) / seg
			var v00: Vector3 = Pp.call(u0, a0)
			var v01: Vector3 = Pp.call(u0, a1)
			var v10: Vector3 = Pp.call(u1, a0)
			var v11: Vector3 = Pp.call(u1, a1)
			var n00: Vector3 = Nn.call(maxf(u0, 0.001), a0)
			var n01: Vector3 = Nn.call(maxf(u0, 0.001), a1)
			var n10: Vector3 = Nn.call(u1, a0)
			var n11: Vector3 = Nn.call(u1, a1)
			if i == 0:
				_tri(st, v00, v10, v11, Vector3.UP, col, n00, n10, n11)
			else:
				_tri(st, v00, v10, v11, (n00 + n11).normalized(), col, n00, n10, n11)
				_tri(st, v00, v11, v01, (n00 + n11).normalized(), col, n00, n11, n01)

## A flat triangle pennant (both faces), hanging from a and b, its tip at c.
static func flag_into(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var nv := (b - a).cross(c - a).normalized()
	_tri(st, a, b, c, nv, col)
	_tri(st, a, b, c, -nv, col)

# ------------------------------------------------------------------ a merge-by-material batch

class Batch:
	var sts := {}
	var mats := {}
	func st(key: String, m: Material) -> SurfaceTool:
		if not sts.has(key):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			sts[key] = s
			mats[key] = m
		return sts[key]
	func commit(parent: Node3D, shadow := true) -> Array:
		var out: Array = []
		for key in sts:
			var s: SurfaceTool = sts[key]
			var mi := MeshInstance3D.new()
			mi.mesh = s.commit()
			mi.material_override = mats[key]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.name = "dress_" + key
			parent.add_child(mi)
			out.append(mi)
		return out

# ------------------------------------------------------------------ the dressing itself

class ToyDress extends Node3D:
	var box: Node3D
	var game: Node3D
	var lights: Array = []        # [OmniLight3D, base energy]
	var bulbs: MultiMeshInstance3D
	var bulb_m: ShaderMaterial
	var music_box: Node3D
	var mb_drum: Node3D
	var mb_star: Node3D
	var mb_lid: Node3D
	var mb_play := 1.0             # how fast the music box turns (0 stopped)
	var felt_hills: Array = []    # their centres (box space), for the wind in the storm
	var wind := 0.0:              # 0..1: the storm tugs the felt trees and the bunting
		set(v):
			wind = v
	var _t := 0.0
	var _sway: Array = []         # [node, base rotation, phase]
	var M := {}

	func build(box_: Node3D, game_: Node3D, rug_parent: Node3D) -> void:
		box = box_
		game = game_
		var P = load("res://cine/sets/toybox_dress.gd")
		M = {
			"red": P.paint_mat(Color("#8A2626"), Color("#B23E34"), 0.0, 3.3, 0.7, 0.6),
			"purple": P.paint_mat(Color("#3E3458"), Color("#5A4C7E"), 0.0, 2.8, 0.5, 0.5),
			"blocks": P.paint_mat(Color(1, 1, 1), Color(1.08, 1.08, 1.08), 0.0, 3.0, 0.85, 0.6),
			"stone": P.paint_mat(Color("#4E4860"), Color("#6C6680"), 0.0, 0.8, 0.45, 0.35),
			"cream": P.paint_mat(Color("#E8D8B4"), Color("#F6E8C8"), 0.0, 3.3, 0.5, 0.5),
			"navy": P.paint_mat(Color("#1E2850"), Color("#2E3C70"), 0.0, 3.3, 0.6, 0.5),
			"gilt": P.gilt_mat(),
			"planks": P.plank_mat(),
			"lining": P.felt_mat(Color("#3A2A52"), Color("#7A64A8"), 0.55, Color("#E8C060"), 2.6),
			"felt": P.felt_mat(Color(1, 1, 1), Color(1.0, 1.0, 0.9)),
			"glow": Props.glow_mat(Color(1.0, 0.78, 0.42), 2.2),
		}
		_upgrade(box)
		var B = P.Batch.new()
		_box_trims(B, P)
		_door_wall(B, P)
		_world(B, P)
		B.commit(box)
		_board(P)
		_music_box(P, rug_parent)
		_lights(P)

	# ---- swap the plain parts for bevelled, painted ones (keeps every node the shots move)
	func _upgrade(n: Node) -> void:
		if n is Props.ForgeStar or n.get_class() == "GPUParticles3D":
			return
		if "pocket" in box and box.pocket != null and n == box.pocket:
			return
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var m := mi.material_override
			var unlit := m is StandardMaterial3D and (m as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
			if mi.mesh is BoxMesh and not unlit:
				var sz: Vector3 = (mi.mesh as BoxMesh).size
				var b := clampf(minf(sz.x, minf(sz.y, sz.z)) * 0.2, 0.004, 0.045)
				var P = load("res://cine/sets/toybox_dress.gd")
				mi.mesh = P.cbox(sz, b)
			if m is ShaderMaterial and (m as ShaderMaterial).shader == Props.CARVED:
				var base: Color = (m as ShaderMaterial).get_shader_parameter("base")
				var swap := _swap_for(base)
				if swap:
					mi.material_override = swap
		for c in n.get_children():
			_upgrade(c)

	func _swap_for(c: Color) -> Material:
		var table := {"8e2a2a": "red", "c8963a": "gilt", "7a5232": "planks", "3a2a4e": "lining", "3e3458": "purple", "4a4458": "stone"}
		var k := c.to_html(false).to_lower()
		if table.has(k):
			return M[table[k]]
		return null

	# ---- the outside of the box: rope mouldings, finials, corner brackets, pinstripe panels
	func _box_trims(B, P) -> void:
		var W: float = Props.ToyBox.W
		var D: float = Props.ToyBox.D
		var FH: float = Props.ToyBox.FRONT_H
		var BH: float = Props.ToyBox.BACK_H
		var hz := D * 0.5
		var g: SurfaceTool = B.st("gilt", M.gilt)
		var navy: SurfaceTool = B.st("navy", M.navy)
		# twisted rope under the top trims (front, back, both slopes)
		P.rope_into(g, [Vector3(-W * 0.5 + 0.15, FH - 0.04, hz + 0.02), Vector3(W * 0.5 - 0.15, FH - 0.04, hz + 0.02)], 0.045, 9.0)
		P.rope_into(g, [Vector3(-W * 0.5 + 0.15, 0.24, hz + 0.03), Vector3(W * 0.5 - 0.15, 0.24, hz + 0.03)], 0.035, 9.0)
		for sx: float in [-1.0, 1.0]:
			var x := sx * (W * 0.5 + 0.02)
			P.rope_into(g, [Vector3(x, FH - 0.06, hz - 0.15), Vector3(x, BH - 0.06, -hz + 0.15)], 0.04, 9.0)
			# finials on the four corner posts
			for sz: float in [-1.0, 1.0]:
				var hh := FH if sz > 0 else BH
				var xf := Transform3D(Basis.IDENTITY, Vector3(sx * W * 0.5, hh + 0.1, sz * hz))
				P.lathe_into(g, xf, [Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.17, 0.05), Vector2(0.11, 0.08), Vector2(0.1, 0.13), Vector2(0.15, 0.2), Vector2(0.15, 0.27), Vector2(0.09, 0.33), Vector2(0.05, 0.36), Vector2(0.075, 0.42), Vector2(0.06, 0.48), Vector2(0.0, 0.5)], 16)
				# a riveted gold bracket wrapping each corner low down
				for ax: float in [0.0, 1.0]:
					var pos := Vector3(sx * (W * 0.5 + 0.155), 0.55, sz * (hz - 0.35)) if ax == 0.0 else Vector3(sx * (W * 0.5 - 0.35), 0.55, sz * (hz + 0.155))
					var size := Vector3(0.025, 0.42, 0.42) if ax == 0.0 else Vector3(0.42, 0.42, 0.025)
					P.cbox_into(g, Transform3D(Basis.IDENTITY, pos), size, 0.008)
					for rv in [Vector2(-0.13, -0.13), Vector2(0.13, -0.13), Vector2(-0.13, 0.13), Vector2(0.13, 0.13)]:
						var rp := pos + (Vector3(sx * 0.016, rv.y, rv.x) if ax == 0.0 else Vector3(rv.x, rv.y, sz * 0.016))
						P.lathe_into(g, Transform3D(Basis.IDENTITY if ax == 1.0 else Basis(Vector3.FORWARD, PI * 0.5 * sx), rp) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * sz) if ax == 1.0 else Basis.IDENTITY, Vector3.ZERO), [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.026, 0.012), Vector2(0.0, 0.02)], 8)
		# pinstriped panels on the front between the painted stars
		for i in 4:
			var cx := -2.55 + i * 1.7
			var w := 1.18
			var hgt := 0.78
			var y := FH * 0.52
			var z := hz + 0.012
			for e in [[Vector3(cx, y + hgt * 0.5, z), Vector3(w, 0.03, 0.02)], [Vector3(cx, y - hgt * 0.5, z), Vector3(w, 0.03, 0.02)],
					[Vector3(cx - w * 0.5, y, z), Vector3(0.03, hgt + 0.03, 0.02)], [Vector3(cx + w * 0.5, y, z), Vector3(0.03, hgt + 0.03, 0.02)]]:
				P.cbox_into(g, Transform3D(Basis.IDENTITY, e[0]), e[1], 0.006)
			# a little gold diamond in each panel
			P.cbox_into(g, Transform3D(Basis(Vector3.FORWARD, PI * 0.25), Vector3(cx, y, z)), Vector3(0.12, 0.12, 0.02), 0.005)
		# a navy plinth band along the front's foot
		P.cbox_into(navy, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, hz + 0.01)), Vector3(W - 0.25, 0.1, 0.05), 0.012)
		# lid hinges on the back top edge
		for hx: float in [-3.0, 0.0, 3.0]:
			P.cbox_into(g, Transform3D(Basis.IDENTITY, Vector3(hx, BH - 0.1, -hz - 0.025)), Vector3(0.5, 0.3, 0.03), 0.01)
			var hp: Array = [Vector3(hx - 0.26, BH + 0.08, -hz - 0.03), Vector3(hx + 0.26, BH + 0.08, -hz - 0.03)]
			P.tube_into(g, hp, 0.045, 10, Color.WHITE, true)

	# ---- the Star Bridge door wall (inside): dado rail, panels, pilasters, lanterns, bunting
	func _door_wall(B, P) -> void:
		var W: float = Props.ToyBox.W
		var D: float = Props.ToyBox.D
		var BH: float = Props.ToyBox.BACK_H
		var hz := D * 0.5
		var zi := -hz + 0.22 + 0.02       # just proud of the inside face
		var dx: float = box.door_x
		var g: SurfaceTool = B.st("gilt", M.gilt)
		var cream: SurfaceTool = B.st("cream", M.cream)
		var red: SurfaceTool = B.st("red", M.red)
		var felt: SurfaceTool = B.st("felt", M.felt)
		var glow: SurfaceTool = B.st("glow", M.glow)
		var spans := [[-W * 0.5 + 0.18, dx - 0.95], [dx + 0.95, W * 0.5 - 0.18]]
		for s in spans:
			var x0: float = s[0]
			var x1: float = s[1]
			var len := x1 - x0
			var cx := (x0 + x1) * 0.5
			# dado rail and a skirting board
			P.cbox_into(cream, Transform3D(Basis.IDENTITY, Vector3(cx, 1.12, zi + 0.03)), Vector3(len, 0.09, 0.07), 0.02)
			P.cbox_into(g, Transform3D(Basis.IDENTITY, Vector3(cx, 1.06, zi + 0.045)), Vector3(len, 0.025, 0.05), 0.008)
			P.cbox_into(cream, Transform3D(Basis.IDENTITY, Vector3(cx, 0.32, zi + 0.03)), Vector3(len, 0.16, 0.06), 0.02)
			# raised red panels between them
			var n := maxi(1, int(round(len / 1.05)))
			var pw := len / n
			for i in n:
				var px := x0 + pw * (i + 0.5)
				P.cbox_into(red, Transform3D(Basis.IDENTITY, Vector3(px, 0.71, zi + 0.02)), Vector3(pw - 0.16, 0.6, 0.05), 0.022)
				P.cbox_into(g, Transform3D(Basis.IDENTITY, Vector3(px, 0.71, zi + 0.048)), Vector3(pw - 0.34, 0.025, 0.012), 0.004)
			# a gold picture rail up high
			P.cbox_into(g, Transform3D(Basis.IDENTITY, Vector3(cx, BH - 0.32, zi + 0.025)), Vector3(len, 0.04, 0.05), 0.01)
		# pilasters each side of the door, with a turned capital and a lantern on a bracket
		for sx: float in [-1.0, 1.0]:
			var px := dx + sx * 1.02
			P.cbox_into(cream, Transform3D(Basis.IDENTITY, Vector3(px, 1.65, zi + 0.06)), Vector3(0.2, 2.8, 0.1), 0.025)
			for k in 3:
				P.cbox_into(g, Transform3D(Basis.IDENTITY, Vector3(px - 0.05 + 0.05 * k, 1.65, zi + 0.115)), Vector3(0.018, 2.4, 0.012), 0.004)
			P.cbox_into(g, Transform3D(Basis.IDENTITY, Vector3(px, 3.08, zi + 0.08)), Vector3(0.3, 0.1, 0.16), 0.02)
			P.cbox_into(g, Transform3D(Basis.IDENTITY, Vector3(px, 0.3, zi + 0.08)), Vector3(0.28, 0.14, 0.15), 0.02)
			# the lantern: a bracket arm, a gold cage, a warm glowing core
			var lp := Vector3(dx + sx * 1.42, 2.25, zi + 0.26)
			P.tube_into(g, [Vector3(lp.x - sx * 0.05, lp.y + 0.28, zi), Vector3(lp.x - sx * 0.05, lp.y + 0.28, lp.z - 0.05), Vector3(lp.x, lp.y + 0.22, lp.z)], 0.018, 6)
			P.lathe_into(g, Transform3D(Basis.IDENTITY, lp + Vector3(0, -0.16, 0)), [Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.11, 0.03), Vector2(0.06, 0.05), Vector2(0.0, 0.05)], 12)
			P.lathe_into(g, Transform3D(Basis.IDENTITY, lp + Vector3(0, 0.1, 0)), [Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.06, 0.08), Vector2(0.02, 0.12), Vector2(0.03, 0.15), Vector2(0.0, 0.17)], 12)
			for k in 4:
				var a := TAU * k / 4.0 + PI * 0.25
				P.tube_into(g, [lp + Vector3(cos(a) * 0.09, -0.12, sin(a) * 0.09), lp + Vector3(cos(a) * 0.1, 0.1, sin(a) * 0.1)], 0.01, 5)
			P.lathe_into(glow, Transform3D(Basis.IDENTITY, lp + Vector3(0, -0.11, 0)), [Vector2(0.0, 0.0), Vector2(0.05, 0.03), Vector2(0.065, 0.1), Vector2(0.045, 0.18), Vector2(0.0, 0.21)], 10)
		# bunting: two sagging strings of felt pennants either side of the door, fairy lights along them
		var bulb_pts: Array = []
		var cols := [Color("#E8443A"), Color("#F5C431"), Color("#3CB25A"), Color("#2F7DE1"), Color("#FF8A3A"), Color("#C07AFF")]
		var ci := 0
		for s in [[-W * 0.5 + 0.25, dx - 1.25], [dx + 1.25, W * 0.5 - 0.25]]:
			var x0: float = s[0]
			var x1: float = s[1]
			var pts: Array = []
			var steps := 24
			for i in steps + 1:
				var u := float(i) / steps
				var sag := 0.32 * (x1 - x0) / 5.0 * sin(u * PI)
				pts.append(Vector3(lerpf(x0, x1, u), BH - 0.42 - sag, zi + 0.18 + 0.12 * sin(u * PI)))
			P.tube_into(cream, pts, 0.009, 4)
			var nflags := int((x1 - x0) / 0.36)
			for i in nflags:
				var u0 := (float(i) + 0.15) / nflags
				var u1 := (float(i) + 0.85) / nflags
				var a: Vector3 = _along(pts, u0)
				var b: Vector3 = _along(pts, u1)
				var c := (a + b) * 0.5 + Vector3(0, -0.3, 0.02)
				P.flag_into(felt, a, b, c, cols[ci % cols.size()])
				ci += 1
				bulb_pts.append(_along(pts, float(i) / nflags) + Vector3(0, -0.035, 0.01))
		for bp in bulb_pts:
			P.lathe_into(glow, Transform3D(Basis.IDENTITY, bp + Vector3(0, -0.03, 0)), [Vector2(0.0, 0.0), Vector2(0.022, 0.012), Vector2(0.024, 0.035), Vector2(0.012, 0.055), Vector2(0.0, 0.06)], 6)
		bulbs = _glows(bulb_pts, 0.2, Color(1.0, 0.75, 0.42), 0.9)

	func _along(pts: Array, u: float) -> Vector3:
		var f := clampf(u, 0.0, 1.0) * (pts.size() - 1)
		var i := mini(int(f), pts.size() - 2)
		return (pts[i] as Vector3).lerp(pts[i + 1], f - i)

	func _glows(pts: Array, size: float, col: Color, energy: float) -> MultiMeshInstance3D:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var q := QuadMesh.new()
		q.size = Vector2(size, size)
		mm.mesh = q
		mm.instance_count = pts.size()
		for i in pts.size():
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pts[i]))
			mm.set_instance_custom_data(i, Color(1, 0, 0, 0))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		bulb_m = ShaderMaterial.new()
		bulb_m.shader = LAMP
		bulb_m.set_shader_parameter("color", col)
		bulb_m.set_shader_parameter("energy", energy)
		mmi.material_override = bulb_m
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(-6, -1, -4), Vector3(12, 6, 8))
		box.add_child(mmi)
		return mmi

	# ---- inside: felt hills and trees, letter-block towers, the forge plinth's studs
	func _world(B, P) -> void:
		var felt: SurfaceTool = B.st("felt", M.felt)
		var blocks: SurfaceTool = B.st("blocks", M.blocks)
		var g: SurfaceTool = B.st("gilt", M.gilt)
		var stone: SurfaceTool = B.st("stone", M.stone)
		var fy := 0.24
		var greens := [Color("#5FA54A"), Color("#7AB85A"), Color("#4C9044"), Color("#8CC46A")]
		# felt hills (box space: x -4.3..4.3, z -2.1..2.1). Clear of the forge (x -3.1..-0.3),
		# the Star Bridge door (x 1.65..3.15 at the back) and the Hunter's path down from it.
		var hills := [
			[Vector3(-3.72, fy, -1.45), 0.62, 0.62, 0.95, 0.3],
			[Vector3(-3.9, fy, 0.95), 0.45, 0.85, 0.5, 1.7],
			[Vector3(0.55, fy, -1.62), 0.78, 0.44, 0.62, 2.9],
			[Vector3(3.82, fy, -1.5), 0.5, 0.58, 0.82, 4.1],
			[Vector3(3.78, fy, 0.85), 0.58, 1.0, 0.55, 5.3],
			[Vector3(-0.15, fy, 1.55), 0.5, 0.42, 0.26, 6.2],
		]
		for i in hills.size():
			var hl: Array = hills[i]
			P.hill_into(felt, hl[0], hl[1], hl[2], hl[3], hl[4], greens[i % greens.size()])
			felt_hills.append(hl[0])
		# felt trees: stacked cones on little trunks, some on the hills
		var trees := [Vector3(-3.55, fy + 0.62, -1.25), Vector3(-4.05, fy + 0.3, 1.25), Vector3(3.95, fy + 0.5, -1.45),
			Vector3(3.6, fy + 0.35, 1.2), Vector3(0.95, fy + 0.3, -1.7), Vector3(-0.35, fy, 1.8), Vector3(4.05, fy, 0.05)]
		var tree_node := Node3D.new()
		tree_node.name = "felt_trees"
		box.add_child(tree_node)
		for i in trees.size():
			var tp: Vector3 = trees[i]
			var s := 0.75 + 0.18 * float(i % 3)
			var tb := SurfaceTool.new()
			tb.begin(Mesh.PRIMITIVE_TRIANGLES)
			var gc: Color = greens[(i + 1) % greens.size()].darkened(0.08)
			P.lathe_into(tb, Transform3D.IDENTITY, [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.045, 0.22), Vector2(0.0, 0.22)], 8, Color("#7A5232"))
			for k in 3:
				var y := 0.15 + k * 0.2
				var r := 0.3 - k * 0.07
				P.lathe_into(tb, Transform3D.IDENTITY, [Vector2(0.0, y), Vector2(r, y + 0.02), Vector2(r * 0.92, y + 0.06), Vector2(r * 0.3, y + 0.3), Vector2(0.0, y + 0.34)], 12, gc)
			var tmi := MeshInstance3D.new()
			tmi.mesh = tb.commit()
			tmi.material_override = M.felt
			tmi.position = tp
			tmi.scale = Vector3.ONE * s
			tree_node.add_child(tmi)
			_sway.append([tmi, tmi.rotation, float(i) * 1.37])
		# letter-block towers, each a few bevelled cubes stacked a little crooked
		var bcols := [Color("#E8443A"), Color("#2F7DE1"), Color("#F5C431"), Color("#3CB25A"), Color("#FF8A3A"), Color("#B868E8")]
		# each stack spells one curated word, read top to bottom (never a cycled run of letters:
		# random runs could spell anything, and this is a kids' game)
		var towers := [[Vector3(-2.95, fy, -1.78), "STAR", 0.36], [Vector3(-4.0, fy, -0.22), "ABC", 0.4], [Vector3(1.32, fy, -1.78), "PIP", 0.34],
			[Vector3(4.02, fy, -0.62), "TOY", 0.38], [Vector3(-3.55, fy, 1.72), "FUN", 0.32]]
		for ti in towers.size():
			var tw_: Array = towers[ti]
			var base: Vector3 = tw_[0]
			var word: String = tw_[1]
			var n: int = word.length()
			var s: float = tw_[2]
			var y := base.y
			for k in n:
				var yaw := sin(float(ti * 7 + k * 3)) * 0.22
				var off := Vector3(sin(float(ti + k * 5)) * 0.03, 0, cos(float(ti * 3 + k)) * 0.03)
				var c: Vector3 = base + off + Vector3(0, y - base.y + s * 0.5, 0)
				var bas := Basis(Vector3.UP, yaw)
				P.cbox_into(blocks, Transform3D(bas, c), Vector3(s, s, s), s * 0.09, bcols[(ti * 2 + k) % bcols.size()])
				# a raised letter on the face toward the room, and a border inset
				var face := bas * Vector3(0, 0, 1)
				var lb := Label3D.new()
				lb.text = word[n - 1 - k]   # stacked from the bottom, so the word reads downward
				lb.font_size = 96
				lb.pixel_size = s * 0.0068
				lb.outline_size = 14
				lb.modulate = Color(1.0, 0.97, 0.9)
				lb.outline_modulate = (bcols[(ti * 2 + k) % bcols.size()] as Color).darkened(0.45)
				lb.shaded = true
				lb.double_sided = false
				lb.alpha_cut = Label3D.ALPHA_CUT_DISCARD
				lb.position = c + face * (s * 0.5 + 0.004)
				lb.rotation = Vector3(0, yaw, 0)
				box.add_child(lb)
				y += s
			# a little pointed roof on the tallest towers
			if n >= 4:
				var top := base + Vector3(0, y - base.y, 0)
				P.lathe_into(blocks, Transform3D(Basis(Vector3.UP, PI * 0.25), top), [Vector2(0.0, 0.0), Vector2(s * 0.7, 0.0), Vector2(s * 0.7, 0.04), Vector2(0.0, s * 0.85)], 4, Color("#2F7DE1") if ti == 0 else Color("#E8443A"))
				P.lathe_into(g, Transform3D.IDENTITY, [Vector2(0.0, top.y + s * 0.82), Vector2(0.03, top.y + s * 0.85), Vector2(0.0, top.y + s * 1.0)], 8)
				# gold ball on the spire
				var bt := Transform3D(Basis.IDENTITY, Vector3(top.x, top.y + s * 0.92, top.z))
				P.lathe_into(g, bt, [Vector2(0.0, -0.035), Vector2(0.03, -0.02), Vector2(0.035, 0.0), Vector2(0.03, 0.02), Vector2(0.0, 0.035)], 8)
		# button flowers and a yarn ball in the felt
		var fl := [Vector3(-3.3, fy + 0.02, 0.4), Vector3(-3.1, fy + 0.02, 0.75), Vector3(3.2, fy + 0.02, 0.2), Vector3(3.35, fy + 0.02, -0.25), Vector3(0.2, fy + 0.3, -1.45), Vector3(0.9, fy + 0.02, 1.7)]
		for i in fl.size():
			var fp: Vector3 = fl[i]
			P.lathe_into(blocks, Transform3D(Basis.IDENTITY, fp), [Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.1, 0.02), Vector2(0.08, 0.035), Vector2(0.0, 0.03)], 12, bcols[(i + 2) % bcols.size()])
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				P.cbox_into(stone, Transform3D(Basis.IDENTITY, fp + Vector3(cos(a) * 0.03, 0.034, sin(a) * 0.03)), Vector3(0.016, 0.006, 0.016), 0.002)
		var yarn := Vector3(-0.55, fy + 0.13, 0.9)
		for k in 9:
			var a := float(k) * 0.7
			var pts: Array = []
			for j in 17:
				var u := TAU * j / 16.0
				var v := Vector3(cos(u), sin(u), 0) * 0.13
				pts.append(yarn + Basis(Vector3(sin(a), 0.3, cos(a)).normalized(), a * 1.3) * v)
			P.tube_into(felt, pts, 0.018, 5, Color("#D95A8A"))
		# the forge plinth: a gold stud ring and a stone step round it
		var fc: Vector3 = box.forge.position
		for k in 24:
			var a := TAU * k / 24.0
			P.lathe_into(g, Transform3D(Basis(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP).normalized(), -PI * 0.5), fc + Vector3(cos(a) * 1.335, 0.24, sin(a) * 1.335)), [Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.034, 0.02), Vector2(0.0, 0.03)], 8)
		P.lathe_into(stone, Transform3D(Basis.IDENTITY, fc), [Vector2(1.4, 0.0), Vector2(1.55, 0.0), Vector2(1.56, 0.05), Vector2(1.5, 0.09), Vector2(1.38, 0.09)], 36)

	# ---- the board night mat: a printed card face
	func _board(P) -> void:
		if game == null:
			return
		for c in game.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh and ((c as MeshInstance3D).mesh as CylinderMesh).top_radius > 2.0:
				var bm := ShaderMaterial.new()
				bm.shader = BOARD
				bm.set_shader_parameter("noise", Props.noise())
				(c as MeshInstance3D).material_override = bm
				((c as MeshInstance3D).mesh as CylinderMesh).radial_segments = 64
		# a gold rim round the mat
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring: Array = []
		for i in 65:
			var a := TAU * i / 64.0
			ring.append(Vector3(cos(a) * 3.03, 0.075, sin(a) * 3.03))
		P.tube_into(st, ring, 0.022, 6)
		var rim := MeshInstance3D.new()
		rim.mesh = st.commit()
		rim.material_override = M.gilt
		game.add_child(rim)

	# ---- a music box on the rug: open lid, turning drum, a little gold star twirling on top
	func _music_box(P, parent: Node3D) -> void:
		music_box = Node3D.new()
		music_box.name = "music_box"
		parent.add_child(music_box)
		var wood: ShaderMaterial = P.paint_mat(Color("#5A2E5E"), Color("#7A4680"), 0.0, 0.8, 0.55, 0.65)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bw := 0.9
		var bd := 0.62
		var bh := 0.42
		P.cbox_into(st, Transform3D(Basis.IDENTITY, Vector3(0, bh * 0.5, 0)), Vector3(bw, bh, bd), 0.03)
		var body := MeshInstance3D.new()
		body.mesh = st.commit()
		body.material_override = wood
		music_box.add_child(body)
		var gs := SurfaceTool.new()
		gs.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y in [0.03, bh - 0.02]:
			P.cbox_into(gs, Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), Vector3(bw + 0.03, 0.035, bd + 0.03), 0.01)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				P.lathe_into(gs, Transform3D(Basis.IDENTITY, Vector3(sx * (bw * 0.5 - 0.05), -0.05, sz * (bd * 0.5 - 0.05))), [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.06, 0.03), Vector2(0.04, 0.06), Vector2(0.0, 0.06)], 10)
		# the comb (a row of tines) and the crank key on the side
		for k in 13:
			P.cbox_into(gs, Transform3D(Basis.IDENTITY, Vector3(-0.27 + k * 0.045, bh + 0.01, 0.13)), Vector3(0.028, 0.012, 0.17 - absf(k - 6) * 0.006), 0.003)
		P.tube_into(gs, [Vector3(bw * 0.5, 0.22, 0), Vector3(bw * 0.5 + 0.1, 0.22, 0)], 0.018, 8, Color.WHITE, true)
		P.cbox_into(gs, Transform3D(Basis.IDENTITY, Vector3(bw * 0.5 + 0.11, 0.22, 0)), Vector3(0.025, 0.16, 0.1), 0.01)
		var gm := MeshInstance3D.new()
		gm.mesh = gs.commit()
		gm.material_override = M.gilt
		music_box.add_child(gm)
		# velvet floor inside the open top
		var vel: ShaderMaterial = P.felt_mat(Color("#8A1E3A"))
		var vs := SurfaceTool.new()
		vs.begin(Mesh.PRIMITIVE_TRIANGLES)
		P.cbox_into(vs, Transform3D(Basis.IDENTITY, Vector3(0, bh - 0.005, 0)), Vector3(bw - 0.1, 0.01, bd - 0.1), 0.003)
		var vm := MeshInstance3D.new()
		vm.mesh = vs.commit()
		vm.material_override = vel
		music_box.add_child(vm)
		# the brass drum with pins, turning
		mb_drum = Node3D.new()
		mb_drum.position = Vector3(0, bh + 0.06, -0.02)
		music_box.add_child(mb_drum)
		var ds := SurfaceTool.new()
		ds.begin(Mesh.PRIMITIVE_TRIANGLES)
		var xf := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)
		P.lathe_into(ds, xf, [Vector2(0.0, -0.32), Vector2(0.065, -0.32), Vector2(0.065, 0.32), Vector2(0.0, 0.32)], 18)
		for k in 40:
			var a := float(k) * 2.39
			var x := -0.28 + fmod(float(k) * 0.137, 0.56)
			P.cbox_into(ds, Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, 0, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.072, 0)), Vector3(0.008, 0.016, 0.008), 0.002)
		var dm := MeshInstance3D.new()
		dm.mesh = ds.commit()
		dm.material_override = M.gilt
		mb_drum.add_child(dm)
		# the lid, open, a mirror inside
		mb_lid = Node3D.new()
		mb_lid.position = Vector3(0, bh, -bd * 0.5)
		mb_lid.rotation.x = -1.95
		music_box.add_child(mb_lid)
		var ls := SurfaceTool.new()
		ls.begin(Mesh.PRIMITIVE_TRIANGLES)
		P.cbox_into(ls, Transform3D(Basis.IDENTITY, Vector3(0, 0.03, bd * 0.5)), Vector3(bw, 0.06, bd), 0.02)
		var lm := MeshInstance3D.new()
		lm.mesh = ls.commit()
		lm.material_override = wood
		mb_lid.add_child(lm)
		var lv := SurfaceTool.new()
		lv.begin(Mesh.PRIMITIVE_TRIANGLES)
		P.cbox_into(lv, Transform3D(Basis.IDENTITY, Vector3(0, -0.004, bd * 0.5)), Vector3(bw - 0.12, 0.012, bd - 0.12), 0.004)
		P.cbox_into(lv, Transform3D(Basis.IDENTITY, Vector3(0, -0.012, bd * 0.5)), Vector3(bw - 0.36, 0.008, bd - 0.36), 0.003, Color(1.25, 1.25, 1.25))
		var lining := MeshInstance3D.new()
		lining.mesh = lv.commit()
		lining.material_override = vel
		mb_lid.add_child(lining)
		# a little gold star on a stem, twirling
		mb_star = Node3D.new()
		mb_star.position = Vector3(0.28, bh + 0.02, -0.12)
		music_box.add_child(mb_star)
		var ss := SurfaceTool.new()
		ss.begin(Mesh.PRIMITIVE_TRIANGLES)
		P.tube_into(ss, [Vector3(0, 0, 0), Vector3(0, 0.22, 0)], 0.008, 6)
		P.lathe_into(ss, Transform3D.IDENTITY, [Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.03, 0.02), Vector2(0.0, 0.02)], 10)
		var sm := MeshInstance3D.new()
		sm.mesh = ss.commit()
		sm.material_override = M.gilt
		mb_star.add_child(sm)
		var star := MeshInstance3D.new()
		star.mesh = Props.star_mesh(0.1, 0.045, 0.03)
		star.material_override = Props.shiny(Color("#FFC640"), 0.3, 0.3, Color("#FFB020"), 0.6)
		star.position = Vector3(0, 0.3, 0)
		mb_star.add_child(star)
		Props.halo(mb_star, Vector3(0, 0.3, 0), 0.35, Color(1.0, 0.8, 0.45), 0.5, 0.0)

	# ---- warm music-box light inside the box (follows the Forge Star's brightness)
	func _lights(_P) -> void:
		for spec in [[Vector3(-3.4, 2.3, 0.7), 0.9, 3.6], [Vector3(3.3, 2.2, 0.5), 0.8, 3.6], [Vector3(0.4, 2.5, -1.2), 0.55, 3.0]]:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.72, 0.42)
			l.light_energy = spec[1]
			l.omni_range = spec[2]
			l.omni_attenuation = 1.4
			l.shadow_enabled = false
			l.position = spec[0]
			box.add_child(l)
			lights.append([l, spec[1]])

	func _process(dt: float) -> void:
		_t += dt
		var k := 1.0
		if box and box.star:
			k = clampf(float(box.star.bright), 0.0, 1.4)
			if box.star.cracked:
				k *= 0.35
		for e in lights:
			(e[0] as OmniLight3D).light_energy = float(e[1]) * k
		if bulb_m:
			bulb_m.set_shader_parameter("energy", 0.9 * k)
		if mb_drum and mb_play > 0.0:
			mb_drum.rotation.x += dt * 0.9 * mb_play
			mb_star.rotation.y += dt * 1.6 * mb_play
		var w := wind
		for s in _sway:
			var n: Node3D = s[0]
			var r0: Vector3 = s[1]
			var ph: float = s[2]
			n.rotation = r0 + Vector3(sin(_t * 1.3 + ph) * 0.025 + w * (0.22 + 0.12 * sin(_t * 9.0 + ph)), 0, sin(_t * 1.1 + ph * 1.3) * 0.02 + w * 0.1 * sin(_t * 7.0 + ph))
