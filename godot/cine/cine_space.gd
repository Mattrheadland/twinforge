## Deep space for the opening film (v5 shots 10 to 16), built in code (own work, no art files):
##   SpaceSet    the deep-space stage: a nebula sky (the world-window shader on an inward
##               sphere, so it reads infinitely far away), the far end of the Star Bridge (a
##               starglass road in a gold frame, lamp posts with star lamps, a landing pad),
##               the toy box's tiny gold glow far down the bridge, and a cold starlight key.
##   HunterShip  the Galactic Hunter's battered steel ship: one merged hull mesh (fuselage,
##               swept wings, nacelles, fins, intakes, guns, vents) under one procedural plating
##               shader, a glass canopy, glowing nozzles with plumes, nav lights, a blinking
##               beacon and three landing legs that fold out.
##   Cockpit     the inside of his cockpit: a curved console of gauges, radar and buttons with
##               the radio's purple lamp, the canopy frame against the stars, his seat.
##   Cape        a cloth cape for the Hunter that snaps in a gust (vertex-animated, one draw).
##   DoorFrost   frost that creeps over the toy box door from the handles, glowing cold.
##
## Rough cost on the iPhone (Compatibility): the ship is 9 draws (hull, canopy, glow parts, 2
## plumes, 3 legs, halos 1 multimesh... see build), the sky 1, the bridge 5 (deck, two rails,
## lamp posts as one multimesh, lamp glows as one multimesh), the pad 3, the cockpit 7 plus
## one short-range omni light that only exists in its shots. Nothing here casts shadows except
## the ship's hull and legs (on the pad). The space shots hide the bedroom's lights and turn
## on one directional key without shadows.
extends RefCounted

const Props := preload("res://cine/cine_props.gd")
const Worlds := preload("res://cine/cine_worlds.gd")
const HULL := preload("res://cine/shaders/ship_hull.gdshader")
const PLUME := preload("res://cine/shaders/plume.gdshader")
const LAMP := preload("res://cine/shaders/lamp_halo.gdshader")
const DECK := preload("res://cine/shaders/bridge_deck.gdshader")
const DASH := preload("res://cine/shaders/dash.gdshader")

# ================================================================== mesh builders

## A surface of revolution round the Z axis. `prof`: Vector2(z, radius) from front to back
## (start and end at radius 0 for closed ends). `sy` squashes it vertically.
static func lathe(prof: Array, seg := 24, sy := 1.0, a0 := 0.0, a1 := TAU) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lathe_into(st, prof, seg, sy, a0, a1, Transform3D.IDENTITY)
	st.generate_normals()
	return st.commit()

static func _lathe_into(st: SurfaceTool, prof: Array, seg: int, sy: float, a0: float, a1: float, xf: Transform3D) -> void:
	var n := prof.size()
	var verts: Array = []
	for i in n:
		for j in seg + 1:
			var a := a0 + (a1 - a0) * float(j) / seg - PI * 0.5
			var r: float = prof[i].y
			verts.append([xf * Vector3(cos(a) * r, sin(a) * r * sy, prof[i].x), Vector2(float(j) / seg, float(i) / maxf(1.0, n - 1))])
	for i in n - 1:
		for j in seg:
			var q := [verts[i * (seg + 1) + j], verts[(i + 1) * (seg + 1) + j], verts[(i + 1) * (seg + 1) + j + 1], verts[i * (seg + 1) + j + 1]]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])

## A flat outline (Vector2 points in X-Z, counter-clockwise seen from above) extruded `thick`
## high in Y, with a bevelled edge `bev` wide: wings, fins, feet, plates.
static func slab(poly: PackedVector2Array, thick: float, bev: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_slab_into(st, poly, thick, bev, Transform3D.IDENTITY)
	st.generate_normals()
	return st.commit()

static func _inset(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var a: Vector2 = poly[(i - 1 + n) % n]
		var b: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % n]
		var e1 := (b - a).normalized()
		var e2 := (c - b).normalized()
		var n1 := Vector2(-e1.y, e1.x)   # inward for a counter-clockwise outline
		var n2 := Vector2(-e2.y, e2.x)
		var m := (n1 + n2).normalized()
		var cs := maxf(0.35, m.dot(n1))
		out.append(b + m * d / cs)
	return out

static func _slab_into(st: SurfaceTool, poly: PackedVector2Array, thick: float, bev: float, xf: Transform3D) -> void:
	var cw := _area(poly) < 0.0
	var P := poly
	if cw:
		P = PackedVector2Array()
		for i in range(poly.size() - 1, -1, -1):
			P.append(poly[i])
	var inner := _inset(P, bev)
	var h := thick * 0.5
	var tri := Geometry2D.triangulate_polygon(inner)
	var up := func(p: Vector2, y: float) -> Vector3: return xf * Vector3(p.x, y, p.y)
	# top and bottom caps
	for t in range(0, tri.size(), 3):
		for k in [0, 1, 2]:
			var v: Vector2 = inner[tri[t + k]]
			st.set_uv(v)
			st.add_vertex(up.call(v, h))
		for k in [0, 2, 1]:
			var v: Vector2 = inner[tri[t + k]]
			st.set_uv(v)
			st.add_vertex(up.call(v, -h))
	# bevel bands: top inset -> outer middle -> bottom inset
	var n := P.size()
	for i in n:
		var j := (i + 1) % n
		var rings := [[inner[i], h], [P[i], h * 0.3], [P[i], -h * 0.3], [inner[i], -h]]
		var rings2 := [[inner[j], h], [P[j], h * 0.3], [P[j], -h * 0.3], [inner[j], -h]]
		for r in 3:
			var a: Vector3 = up.call(rings[r][0], rings[r][1])
			var b: Vector3 = up.call(rings2[r][0], rings2[r][1])
			var c: Vector3 = up.call(rings2[r + 1][0], rings2[r + 1][1])
			var d: Vector3 = up.call(rings[r + 1][0], rings[r + 1][1])
			var uv := Vector2(float(i) / n, float(r) / 3.0)
			for v in [a, c, b, a, d, c]:
				st.set_uv(uv)
				st.add_vertex(v)

static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5

## A round tube along a polyline (rails, canopy arches, cables).
static func tube(pts: Array, r: float, seg := 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube_into(st, pts, r, seg)
	st.generate_normals()
	return st.commit()

static func _tube_into(st: SurfaceTool, pts: Array, r: float, seg: int) -> void:
	var rings: Array = []
	var n := pts.size()
	var prev_side := Vector3.ZERO
	for i in n:
		var a: Vector3 = pts[maxi(0, i - 1)]
		var b: Vector3 = pts[mini(n - 1, i + 1)]
		var t := (b - a).normalized()
		var side := t.cross(Vector3.UP)
		if side.length() < 0.01:
			side = t.cross(Vector3.RIGHT)
		side = side.normalized()
		if prev_side != Vector3.ZERO and side.dot(prev_side) < 0.0:
			side = -side
		prev_side = side
		var upv := side.cross(t).normalized()
		var ring: Array = []
		for j in seg + 1:
			var ang := TAU * float(j) / seg
			ring.append(pts[i] + (side * cos(ang) + upv * sin(ang)) * r)
		rings.append(ring)
	for i in n - 1:
		for j in seg:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(float(j) / seg, float(i) / (n - 1)))
				st.add_vertex(q[k])

## A curved strip of a cylinder's inside, facing its axis (the cockpit console).
static func arc_panel(r: float, a0: float, a1: float, h: float, seg := 20, tilt := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in seg:
		var u0 := float(j) / seg
		var u1 := float(j + 1) / seg
		var p := func(u: float, v: float) -> Vector3:
			var a := lerpf(a0, a1, u)
			var rr := r - v * h * sin(tilt)
			return Vector3(sin(a) * rr, v * h * cos(tilt), -cos(a) * rr)
		var q := [[p.call(u0, 0.0), Vector2(u0, 1.0)], [p.call(u1, 0.0), Vector2(u1, 1.0)], [p.call(u1, 1.0), Vector2(u1, 0.0)], [p.call(u0, 1.0), Vector2(u0, 0.0)]]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_uv(Vector2(q[k][1].x, 1.0 - q[k][1].y))
			st.add_vertex(q[k][0])
	st.generate_normals()
	return st.commit()

static func _mi(parent: Node3D, mesh: Mesh, m: Material, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func hull_mat(dark := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HULL
	m.set_shader_parameter("noise", Props.noise())
	m.set_shader_parameter("dark", dark)
	return m

## A string of glows in one draw call (lamp_halo.gdshader): returns the MultiMeshInstance3D;
## set each one's brightness with glows_set(mmi, i, v).
static func glows(parent: Node3D, pts: Array, size: float, col: Color, energy := 1.0) -> MultiMeshInstance3D:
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
	var m := ShaderMaterial.new()
	m.shader = LAMP
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("energy", energy)
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the quads sit far apart, so the default bounds would cull them wrongly
	mmi.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	parent.add_child(mmi)
	return mmi

static func glows_set(mmi: MultiMeshInstance3D, i: int, v: float) -> void:
	mmi.multimesh.set_instance_custom_data(i, Color(v, 0, 0, 0))

# ================================================================== the Hunter's ship

class HunterShip extends Node3D:
	var hull: MeshInstance3D
	var hull_m: ShaderMaterial
	var glass: MeshInstance3D
	var glow: MeshInstance3D
	var plumes: Array = []
	var legs: Array = []
	var beacon: MeshInstance3D       # the one light that blinks
	var navs: MultiMeshInstance3D
	var thrust := 1.0:               # 0 engines cold .. 1 cruise .. 2.5 full burn
		set(v):
			thrust = v
			for pl in plumes:
				pl.visible = v > 0.02
				(pl.material_override as ShaderMaterial).set_shader_parameter("power", v)
				pl.scale = Vector3(1.0, 1.0, 0.6 + 0.4 * v)
	var gear := 0.0:                 # 0 legs folded .. 1 down
		set(v):
			gear = v
			for i in legs.size():
				var lg: Node3D = legs[i]
				lg.rotation.x = lerpf(-1.45 if i == 0 else 1.45, 0.0, v)
	var dark := 0.0:                 # the Shadow Hunter's glossy-dark ship
		set(v):
			dark = v
			if hull_m:
				hull_m.set_shader_parameter("dark", v)
	var _t := 0.0

	func build() -> void:
		var S = load("res://cine/cine_space.gd")
		hull_m = S.hull_mat()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# fuselage: nose at -Z, a little flattened
		var fus := [Vector2(-3.0, 0.0), Vector2(-2.96, 0.1), Vector2(-2.82, 0.26), Vector2(-2.55, 0.42),
			Vector2(-2.1, 0.57), Vector2(-1.4, 0.7), Vector2(-0.5, 0.79), Vector2(0.5, 0.8), Vector2(1.4, 0.75),
			Vector2(2.1, 0.64), Vector2(2.5, 0.53), Vector2(2.62, 0.46), Vector2(2.66, 0.3), Vector2(2.68, 0.0)]
		S._lathe_into(st, fus, 28, 0.76, 0.0, TAU, Transform3D.IDENTITY)
		# a raised spine behind the canopy
		var spine := [Vector2(-0.3, 0.0), Vector2(-0.2, 0.16), Vector2(0.4, 0.22), Vector2(1.8, 0.2), Vector2(2.4, 0.12), Vector2(2.5, 0.0)]
		S._lathe_into(st, spine, 12, 0.8, 0.0, TAU, Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)))
		# twin nacelles under the wing roots, open at the back for the nozzles
		var nac := [Vector2(0.15, 0.0), Vector2(0.2, 0.17), Vector2(0.45, 0.29), Vector2(1.0, 0.34), Vector2(2.3, 0.33),
			Vector2(2.75, 0.3), Vector2(2.82, 0.27), Vector2(2.82, 0.21), Vector2(2.6, 0.19)]
		for sx in [-1.0, 1.0]:
			S._lathe_into(st, nac, 20, 1.0, 0.0, TAU, Transform3D(Basis.IDENTITY, Vector3(sx * 1.28, -0.22, 0.0)))
			# an intake scoop at the nacelle's front, and a nacelle pylon to the hull
			var scoop := [Vector2(0.0, 0.0), Vector2(0.02, 0.2), Vector2(0.35, 0.22), Vector2(0.6, 0.12), Vector2(0.62, 0.0)]
			S._lathe_into(st, scoop, 14, 1.0, 0.0, TAU, Transform3D(Basis.IDENTITY, Vector3(sx * 0.82, 0.12, -0.9)))
			# guns under the nose
			var gun := [Vector2(-0.95, 0.0), Vector2(-0.95, 0.05), Vector2(-0.5, 0.05), Vector2(-0.45, 0.08), Vector2(0.4, 0.08), Vector2(0.45, 0.0)]
			S._lathe_into(st, gun, 10, 1.0, 0.0, TAU, Transform3D(Basis.IDENTITY, Vector3(sx * 0.42, -0.42, -1.6)))
			# swept wings with a little droop (anhedral), and ventral fins
			var wing := PackedVector2Array()
			for v in [Vector2(0.45, -0.7), Vector2(0.45, 1.95), Vector2(3.3, 2.05), Vector2(3.05, 1.2)]:
				wing.append(Vector2(v.x * sx, v.y))
			S._slab_into(st, wing, 0.13, 0.045, Transform3D(Basis(Vector3(0, 0, 1), -0.13 * sx), Vector3(0, -0.12, 0)))
			# wingtip pods
			var pod := [Vector2(0.9, 0.0), Vector2(0.95, 0.09), Vector2(1.3, 0.11), Vector2(2.1, 0.1), Vector2(2.2, 0.0)]
			S._lathe_into(st, pod, 10, 1.0, 0.0, TAU, Transform3D(Basis.IDENTITY, Vector3(sx * 3.18, -0.12 - 0.13 * 2.8, 0.0)))
			var vfin := PackedVector2Array([Vector2(0.0, 1.2), Vector2(0.0, 2.4), Vector2(0.75, 2.6), Vector2(0.62, 1.9)])
			var vxf := Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5 - 0.5 * sx), Vector3(sx * 0.36, -0.42, 0))
			S._slab_into(st, vfin, 0.07, 0.025, vxf)
		# the tail fin, tall and swept
		var fin := PackedVector2Array([Vector2(0.0, 0.7), Vector2(0.0, 2.6), Vector2(1.55, 2.85), Vector2(1.5, 2.25)])
		S._slab_into(st, fin, 0.1, 0.035, Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0, 0.62, 0)))
		# vents and plates on the back: little bevelled boxes
		for g in [[Vector3(0.0, 0.66, 1.05), Vector2(0.5, 0.42)], [Vector3(0.36, 0.5, 1.6), Vector2(0.22, 0.6)],
				[Vector3(-0.36, 0.5, 1.6), Vector2(0.22, 0.6)], [Vector3(0.0, -0.58, 0.6), Vector2(0.6, 0.9)],
				[Vector3(0.55, 0.32, -0.15), Vector2(0.18, 0.34)], [Vector3(-0.55, 0.32, -0.15), Vector2(0.18, 0.34)]]:
			var c: Vector3 = g[0]
			var sz: Vector2 = g[1]
			var box := PackedVector2Array([Vector2(-sz.x, -sz.y) * 0.5, Vector2(sz.x, -sz.y) * 0.5, Vector2(sz.x, sz.y) * 0.5, Vector2(-sz.x, sz.y) * 0.5])
			var tilt := 0.0 if c.y > 0.0 else PI
			S._slab_into(st, box, 0.07, 0.025, Transform3D(Basis(Vector3(0, 0, 1), tilt), c))
		st.generate_normals()
		hull = S._mi(self, st.commit(), hull_m, true)
		# the Hunter's gold star badge on both sides of the fin
		var badge_m := Props.shiny(Color("#F2C230"), 0.8, 0.3, Color(1.0, 0.7, 0.2), 0.25)
		for sx in [-1.0, 1.0]:
			var badge := MeshInstance3D.new()
			badge.mesh = Props.star_mesh(0.26, 0.11, 0.03)
			badge.material_override = badge_m
			badge.position = Vector3(sx * 0.065, 0.62 + 0.75, 1.75)
			badge.rotation = Vector3(0, sx * PI * 0.5, 0)
			add_child(badge)
		# the canopy: dark glass with a hard highlight and a faint glow from the dash inside
		var gm := ShaderMaterial.new()
		var gsh := Shader.new()
		gsh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// a smeared reflection of the nebula and a hard window-light streak across the glass
	vec3 refl = reflect(-VIEW, NORMAL);
	float n = texture(noise, refl.xy * 0.4 + 0.3).r;
	vec3 neb = mix(vec3(0.1, 0.35, 0.55), vec3(0.55, 0.15, 0.55), n);
	float streak = smoothstep(0.06, 0.0, abs(op.x * 0.7 + op.z * 0.35 - 0.18)) * smoothstep(-0.2, 0.6, op.y);
	// the dash glowing faintly inside, low in the glass
	float dash = smoothstep(0.1, -0.5, op.y) * 0.5;
	ALBEDO = vec3(0.015, 0.025, 0.045);
	METALLIC = 0.2;
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	EMISSION = neb * (0.15 + fres * 0.9) + vec3(0.8, 0.95, 1.0) * streak * 0.9 + vec3(0.2, 0.7, 0.9) * dash * 0.25;
}
"""
		gm.shader = gsh
		gm.set_shader_parameter("noise", Props.noise())
		var cs := SphereMesh.new()
		cs.radius = 1.0
		cs.height = 2.0
		cs.radial_segments = 24
		cs.rings = 12
		glass = S._mi(self, cs, gm)
		glass.position = Vector3(0, 0.42, -1.25)
		glass.scale = Vector3(0.46, 0.38, 1.0)
		# the canopy's frame: a bow round its base and a strut down the middle
		var fr: Array = []
		for i in 25:
			var a := PI * float(i) / 24.0
			fr.append(Vector3(cos(a) * 0.47, 0.42 + sin(a) * 0.39 * 0.98, -1.25 - 0.62))
		var arch: Array = []
		for i in 17:
			var a := PI * float(i) / 16.0
			arch.append(Vector3(0, 0.42 + sin(a) * 0.395, -1.25 - cos(a) * 1.01))
		var fst := SurfaceTool.new()
		fst.begin(Mesh.PRIMITIVE_TRIANGLES)
		S._tube_into(fst, fr, 0.035, 8)
		S._tube_into(fst, arch, 0.03, 8)
		fst.generate_normals()
		S._mi(self, fst.commit(), hull_m)
		# glowing parts in one mesh: the nozzles' hot insides and the nav lights
		var gst := SurfaceTool.new()
		gst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nozzle := [Vector2(2.5, 0.0), Vector2(2.55, 0.19), Vector2(2.78, 0.2)]
		for sx in [-1.0, 1.0]:
			S._lathe_into(gst, nozzle, 16, 1.0, 0.0, TAU, Transform3D(Basis.IDENTITY, Vector3(sx * 1.28, -0.22, 0.0)))
		gst.generate_normals()
		var gmat := StandardMaterial3D.new()
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gmat.albedo_color = Color(1.2, 2.2, 3.2)
		gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow = S._mi(self, gst.commit(), gmat)
		# plumes out of the nozzles
		for sx in [-1.0, 1.0]:
			var cm := CylinderMesh.new()
			cm.top_radius = 0.2
			cm.bottom_radius = 0.03
			cm.height = 2.6
			cm.cap_top = false
			cm.cap_bottom = false
			cm.radial_segments = 16
			cm.rings = 6
			var pm := ShaderMaterial.new()
			pm.shader = S.PLUME
			pm.set_shader_parameter("noise", Props.noise())
			var pl = S._mi(self, cm, pm)
			pl.rotation.x = -PI * 0.5
			pl.position = Vector3(sx * 1.28, -0.22, 2.7 + 1.3)
			plumes.append(pl)
		# nav lights (red port, green starboard, white tail) and the blinking beacon on the fin
		navs = S.glows(self, [Vector3(-3.3, -0.47, 1.0), Vector3(3.3, -0.47, 1.0), Vector3(0, 0.66, 2.75)], 0.55, Color(1, 1, 1), 1.6)
		var nm := navs.material_override as ShaderMaterial
		nm.set_shader_parameter("color", Color(1.0, 0.9, 0.85))
		var lamp := StandardMaterial3D.new()
		lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lamp.albedo_color = Color(3.0, 0.5, 0.35)
		var bs := SphereMesh.new()
		bs.radius = 0.05
		bs.height = 0.1
		beacon = S._mi(self, bs, lamp)
		beacon.position = Vector3(0, 0.62 + 1.56, 2.57)
		var bh := Props.halo(beacon, Vector3.ZERO, 0.9, Color(1.0, 0.3, 0.2), 0.0, 1.0)
		bh.name = "glow"
		# three landing legs (folded up until the landing)
		for at in [Vector3(0, -0.5, -1.7), Vector3(-0.85, -0.48, 1.0), Vector3(0.85, -0.48, 1.0)]:
			var lg := Node3D.new()
			lg.position = at
			add_child(lg)
			var lst := SurfaceTool.new()
			lst.begin(Mesh.PRIMITIVE_TRIANGLES)
			var strut := [Vector2(0.0, 0.0), Vector2(0.0, 0.09), Vector2(0.35, 0.08), Vector2(0.4, 0.055), Vector2(0.78, 0.05), Vector2(0.8, 0.0)]
			S._lathe_into(lst, strut, 10, 1.0, 0.0, TAU, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO))
			var foot := PackedVector2Array()
			for k in 8:
				var a := TAU * float(k) / 8.0
				foot.append(Vector2(cos(a), sin(a)) * 0.2)
			S._slab_into(lst, foot, 0.06, 0.02, Transform3D(Basis.IDENTITY, Vector3(0, -0.82, 0)))
			lst.generate_normals()
			S._mi(lg, lst.commit(), hull_m, true)
			legs.append(lg)
		gear = 0.0
		thrust = 1.0

	func _process(dt: float) -> void:
		_t += dt
		# the beacon: a slow heartbeat blink (one light blinking, as in the script)
		var b := pow(maxf(0.0, sin(_t * 2.6)), 18.0)
		var h := beacon.get_node_or_null("glow") as MeshInstance3D
		if h:
			(h.material_override as ShaderMaterial).set_shader_parameter("energy", b * 2.2)
		(beacon.material_override as StandardMaterial3D).albedo_color = Color(0.4 + 2.6 * b, 0.12 + 0.4 * b, 0.1 + 0.3 * b)
		# nav lights steady, the tail strobe a quick double flash
		var s := 1.0 if fmod(_t, 1.6) < 0.06 or (fmod(_t, 1.6) > 0.16 and fmod(_t, 1.6) < 0.22) else 0.15
		var S = load("res://cine/cine_space.gd")
		S.glows_set(navs, 0, 0.9)
		S.glows_set(navs, 1, 0.9)
		S.glows_set(navs, 2, s)

# ================================================================== the deep-space stage

class SpaceSet extends Node3D:
	var sky: MeshInstance3D
	var sky_m: ShaderMaterial
	var key: DirectionalLight3D
	var rim: DirectionalLight3D
	var ship: Node3D                 # HunterShip
	var deck_m: ShaderMaterial
	var lamps: MultiMeshInstance3D   # the bridge's lamp glows
	var pad_lamps: MultiMeshInstance3D
	var home: MeshInstance3D         # the toy box's tiny gold glow far down the bridge
	var path: Array = []             # the bridge's centre line, from the pad down to the toy box
	var lamp_pts: Array = []
	var lamp_lit := 1.0              # all the lamps' brightness (flicker multiplies it)
	var _flick := 0.0                # seconds of flicker left
	var _t := 0.0
	const PAD_R := 2.7

	## The stage sits round its own origin: the landing pad at (0, 0, 0), the bridge running
	## from it down and away along +Z toward the toy box, far below.
	func build() -> void:
		var S = load("res://cine/cine_space.gd")
		# the sky: the deep-space world window on an inward sphere (bridge and ship light off;
		# the real bridge and ship are in the set)
		sky = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 240.0
		sm.height = 480.0
		sm.radial_segments = 32
		sm.rings = 16
		sm.flip_faces = true
		sky.mesh = sm
		sky_m = Worlds.world_mat(0)
		sky_m.set_shader_parameter("bridge", 0.0)
		sky_m.set_shader_parameter("ship", 0.0)
		sky.material_override = sky_m
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sky)
		# cold hard starlight from up front-left, and a blue rim from behind
		key = DirectionalLight3D.new()
		key.light_color = Color(0.82, 0.9, 1.0)
		key.light_energy = 1.25
		key.shadow_enabled = false
		add_child(key)
		key.look_at_from_position(Vector3.ZERO, Vector3(0.55, -0.45, 0.7), Vector3.UP)
		rim = DirectionalLight3D.new()
		rim.light_color = Color(0.45, 0.6, 1.0)
		rim.light_energy = 0.9
		rim.shadow_enabled = false
		add_child(rim)
		rim.look_at_from_position(Vector3.ZERO, Vector3(-0.3, -0.2, -1.0), Vector3.UP)
		# the bridge's line: from the pad edge, down and away, curving a little
		for i in 81:
			var s := float(i) * 1.0
			path.append(Vector3(-0.004 * s * s, -0.16 * s - 0.0016 * s * s, PAD_R - 0.3 + s))
		_bridge()
		_pad()
		# the toy box: a tiny gold glow far down the bridge
		var end: Vector3 = path[path.size() - 1]
		var far: Vector3 = end + (end - path[path.size() - 10]).normalized() * 90.0
		home = Props.halo(self, far, 9.0, Color(1.0, 0.78, 0.35), 2.4, 1.0)
		Props.halo(self, far, 2.2, Color(1.0, 0.95, 0.75), 3.0, 0.0)
		ship = S.HunterShip.new()
		add_child(ship)
		ship.build()

	func home_point() -> Vector3:
		return home.global_position

	func _bridge() -> void:
		var S = load("res://cine/cine_space.gd")
		var w := 0.75
		# the deck: a ribbon with a little thickness, UV.x across, UV.y in metres along
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var L := 0.0
		var prev: Vector3 = path[0]
		var rows: Array = []
		var rails := [[], []]
		var posts: Array = []
		for i in path.size():
			var a: Vector3 = path[maxi(0, i - 1)]
			var b: Vector3 = path[mini(path.size() - 1, i + 1)]
			var t := (b - a).normalized()
			var side := t.cross(Vector3.UP).normalized()
			var p: Vector3 = path[i]
			L += p.distance_to(prev)
			prev = p
			rows.append([p - side * w, p + side * w, L, side])
			rails[0].append(p - side * (w + 0.02) + Vector3(0, 0.42, 0))
			rails[1].append(p + side * (w + 0.02) + Vector3(0, 0.42, 0))
			if i % 4 == 2:
				var sd := -1.0 if (i / 4) % 2 == 0 else 1.0
				posts.append([p + side * sd * (w + 0.02), side * sd])
		for i in rows.size() - 1:
			var r0: Array = rows[i]
			var r1: Array = rows[i + 1]
			var q := [[r0[0], Vector2(0, r0[2])], [r0[1], Vector2(1, r0[2])], [r1[1], Vector2(1, r1[2])], [r1[0], Vector2(0, r1[2])]]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])
			# the deck's underside, a little below, dark
			var dn := Vector3(0, -0.12, 0)
			var u := [[r0[0] + dn, Vector2(0, r0[2])], [r0[1] + dn, Vector2(1, r0[2])], [r1[1] + dn, Vector2(1, r1[2])], [r1[0] + dn, Vector2(0, r1[2])]]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_uv(u[k][1])
				st.add_vertex(u[k][0])
		st.generate_normals()
		deck_m = ShaderMaterial.new()
		deck_m.shader = S.DECK
		deck_m.set_shader_parameter("noise", Props.noise())
		S._mi(self, st.commit(), deck_m)
		# gold rails on little balusters
		var gold := Props.shiny(Color("#E8B04A"), 0.85, 0.28)
		var rst := SurfaceTool.new()
		rst.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r in rails:
			S._tube_into(rst, r, 0.035, 6)
			var lower: Array = []
			for v in r:
				lower.append(v + Vector3(0, -0.22, 0))
			S._tube_into(rst, lower, 0.02, 6)
		rst.generate_normals()
		S._mi(self, rst.commit(), gold)
		# lamp posts with a star on top, one multimesh, and their glows (one more)
		var post := SurfaceTool.new()
		post.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := [Vector2(0.0, 0.0), Vector2(0.0, 0.07), Vector2(0.08, 0.06), Vector2(0.1, 0.035), Vector2(0.95, 0.03),
			Vector2(1.0, 0.05), Vector2(1.06, 0.05), Vector2(1.1, 0.0)]
		S._lathe_into(post, prof, 8, 1.0, 0.0, TAU, Transform3D(Basis(Vector3(1, 0, 0), -PI * 0.5), Vector3.ZERO))
		post.generate_normals()
		var pm := post.commit()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pm
		mm.instance_count = posts.size()
		var heads := MultiMesh.new()
		heads.transform_format = MultiMesh.TRANSFORM_3D
		heads.mesh = Props.star_mesh(0.13, 0.06, 0.05)
		heads.instance_count = posts.size()
		for i in posts.size():
			var at: Vector3 = posts[i][0]
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
			heads.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(posts[i][1].x, posts[i][1].z)), at + Vector3(0, 1.2, 0)))
			lamp_pts.append(at + Vector3(0, 1.2, 0))
		for pair in [[mm, gold], [heads, Props.shiny(Color("#FFE8A0"), 0.2, 0.3, Color(1.0, 0.82, 0.4), 2.2)]]:
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = pair[0]
			mmi.material_override = pair[1]
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)
		lamps = S.glows(self, lamp_pts, 1.3, Color(1.0, 0.8, 0.42), 1.5)

	func _pad() -> void:
		var S = load("res://cine/cine_space.gd")
		# a round landing pad of starglass in a gold ring, hanging in space, with a keel below
		var gold := Props.shiny(Color("#D9A23E"), 0.85, 0.3)
		var ring := [Vector2(-0.2, PAD_R - 0.35), Vector2(-0.2, PAD_R), Vector2(-0.12, PAD_R + 0.12), Vector2(0.02, PAD_R + 0.12), Vector2(0.06, PAD_R), Vector2(0.06, PAD_R - 0.3), Vector2(0.0, PAD_R - 0.35)]
		var rm = S.lathe(ring, 48, 1.0)
		var ri = S._mi(self, rm, gold)
		ri.rotation.x = -PI * 0.5
		var keel := [Vector2(-0.2, 0.0), Vector2(-0.2, PAD_R - 0.35), Vector2(-0.6, PAD_R - 0.8), Vector2(-1.6, 1.0), Vector2(-2.6, 0.25), Vector2(-2.8, 0.0)]
		var km = S.lathe(keel, 32, 1.0)
		var ki = S._mi(self, km, S.hull_mat())
		ki.rotation.x = -PI * 0.5
		var top := CylinderMesh.new()
		top.top_radius = PAD_R - 0.3
		top.bottom_radius = PAD_R - 0.3
		top.height = 0.04
		top.radial_segments = 48
		var pm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float lit = 1.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec2 p = op.xz / 2.4;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rings = 1.0 - smoothstep(0.0, 0.012, abs(fract(r * 4.0) - 0.5) - 0.47);
	float k = cos(5.0 * (a + 1.5708)) * 0.5 + 0.5;
	float star = 1.0 - smoothstep(0.0, 0.02, r - mix(0.22, 0.5, pow(k, 3.0)));
	float n = texture(noise, p * 1.3).r;
	vec3 glass = vec3(0.25, 0.5, 0.85) * (0.4 + 0.4 * n);
	ALBEDO = mix(glass, vec3(0.95, 0.75, 0.35), star * 0.8);
	METALLIC = 0.3;
	ROUGHNESS = 0.15;
	EMISSION = (vec3(0.25, 0.6, 1.0) * (0.25 + rings * 0.8) * (1.0 - star) + vec3(1.0, 0.75, 0.35) * star * 0.9) * lit;
}
"""
		pm.shader = sh
		pm.set_shader_parameter("noise", Props.noise())
		var ti = S._mi(self, top, pm)
		ti.position.y = 0.0
		ti.set_meta("pad", pm)
		var pts: Array = []
		for i in 12:
			var a := TAU * float(i) / 12.0
			pts.append(Vector3(cos(a), 0.12, sin(a)) * (PAD_R + 0.02) + Vector3(0, 0.12, 0))
		pad_lamps = S.glows(self, pts, 0.7, Color(0.55, 0.85, 1.0), 1.4)

	## the bridge lamps stutter for `dur` seconds (the Hunter's cold arrival), then settle
	func flicker(dur := 1.6) -> void:
		_flick = dur

	func _process(dt: float) -> void:
		_t += dt
		var S = load("res://cine/cine_space.gd")
		var k := lamp_lit
		if _flick > 0.0:
			_flick -= dt
		for i in lamp_pts.size():
			var v := k
			if _flick > 0.0:
				var x := _t * (17.0 + float(i % 5) * 3.0) + float(i) * 1.7
				v *= clampf(0.5 + 0.9 * sin(x) * sin(x * 0.61 + 2.0), 0.05, 1.0)
			S.glows_set(lamps, i, v)
		var dk := 1.0
		if _flick > 0.0:
			dk = clampf(0.55 + 0.45 * sin(_t * 23.0) * sin(_t * 9.0), 0.2, 1.0)
		deck_m.set_shader_parameter("lit", k * dk)
		for i in 12:
			S.glows_set(pad_lamps, i, (0.55 + 0.45 * pow(maxf(0.0, sin(_t * 3.0 - float(i) * 0.52)), 6.0)) * dk)

# ================================================================== the cockpit

class Cockpit extends Node3D:
	var dash_m: ShaderMaterial
	var radio_light: OmniLight3D
	var radio := 0.0:
		set(v):
			radio = v
			if dash_m:
				dash_m.set_shader_parameter("radio", v)
			if radio_light:
				radio_light.light_energy = 2.2 * v
				radio_light.visible = v > 0.01
	var _t := 0.0
	var flicker := false             # the radio lamp flickers while the voice comes through

	## The pilot sits at the origin facing -Z; the console curves round in front of him.
	func build() -> void:
		var S = load("res://cine/cine_space.gd")
		dash_m = ShaderMaterial.new()
		dash_m.shader = S.DASH
		dash_m.set_shader_parameter("noise", Props.noise())
		var dm = S.arc_panel(0.95, -0.85, 0.85, 0.42, 24, 0.5)
		var d = S._mi(self, dm, dash_m)
		d.position = Vector3(0, 0.95, 0)
		# the console's body under the screens, and its lip
		var hm = S.hull_mat()
		hm.set_shader_parameter("steel", Color(0.2, 0.22, 0.26))
		var body = S.arc_panel(0.98, -0.88, 0.88, 0.95, 24, -0.15)
		S._mi(self, body, hm).position = Vector3(0, 0.0, 0)
		var lip: Array = []
		for i in 25:
			var a := lerpf(-0.88, 0.88, float(i) / 24.0)
			lip.append(Vector3(sin(a) * 0.98, 0.95, -cos(a) * 0.98))
		S._mi(self, S.tube(lip, 0.035, 8), hm)
		# the seat back behind him
		var seat := PackedVector2Array([Vector2(-0.42, -0.9), Vector2(0.42, -0.9), Vector2(0.38, 0.55), Vector2(0.2, 0.75), Vector2(-0.2, 0.75), Vector2(-0.38, 0.55)])
		var sm = S.slab(seat, 0.16, 0.06)
		var seat_m := StandardMaterial3D.new()
		seat_m.albedo_color = Color(0.16, 0.1, 0.08)
		seat_m.roughness = 0.75
		var si = S._mi(self, sm, seat_m)
		si.rotation = Vector3(PI * 0.5 - 0.15, 0, 0)
		si.position = Vector3(0, 1.05, 0.42)
		# the canopy frame: arches over his head against the stars, and a bow in front
		var fst := SurfaceTool.new()
		fst.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x in [-0.55, 0.55]:
			var arch: Array = []
			for i in 21:
				var a := PI * float(i) / 20.0
				arch.append(Vector3(x * (0.6 + 0.4 * sin(a)), 1.0 + sin(a) * 1.05, -cos(a) * 1.5 + 0.1))
			S._tube_into(fst, arch, 0.04, 8)
		var bow: Array = []
		for i in 21:
			var a := PI * float(i) / 20.0
			bow.append(Vector3(cos(a) * 1.05, 1.0 + sin(a) * 0.62, -1.25))
		S._tube_into(fst, bow, 0.05, 8)
		fst.generate_normals()
		S._mi(self, fst.commit(), hm)
		# the radio's purple light on his face (only in its shots)
		radio_light = OmniLight3D.new()
		radio_light.light_color = Color(0.7, 0.3, 1.0)
		radio_light.omni_range = 1.6
		radio_light.omni_attenuation = 1.4
		radio_light.shadow_enabled = false
		radio_light.position = Vector3(0.62, 1.15, -0.62)
		add_child(radio_light)
		radio = 0.0

	func _process(dt: float) -> void:
		_t += dt
		if flicker:
			var v := clampf(0.55 + 0.45 * sin(_t * 31.0) * sin(_t * 13.0 + 0.7) + 0.2 * sin(_t * 71.0), 0.15, 1.0)
			radio = v

# ================================================================== the Hunter's cape

## A cloth cape on the Hunter's back: a strip of quads hung from his shoulders, waved by its
## shader (a gust makes it snap). One draw call.
class Cape extends MeshInstance3D:
	var mat: ShaderMaterial
	var gust := 0.2:
		set(v):
			gust = v
			if mat:
				mat.set_shader_parameter("gust", v)

	func build(w := 0.62, h := 0.95, col := Color(0.16, 0.2, 0.42)) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 8
		var ny := 12
		for j in ny:
			for i in nx:
				var q := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
				for k in [0, 1, 2, 0, 2, 3]:
					var u: float = q[k].x / nx
					var v: float = q[k].y / ny
					st.set_uv(Vector2(u, v))
					var flare := 1.0 + v * 0.45
					st.add_vertex(Vector3((u - 0.5) * w * flare, -v * h, -0.02 * sin(u * PI)))
		st.generate_normals()
		mesh = st.commit()
		mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 col : source_color = vec3(0.16, 0.2, 0.42);
uniform vec3 lining : source_color = vec3(0.7, 0.12, 0.1);
uniform float gust = 0.2;
uniform float shade = 0.0;       // backlit with the Hunter (his silhouette)
void vertex() {
	float v = UV.y;
	float w = sin(UV.x * 7.0 - TIME * (3.0 + gust * 9.0)) * 0.5 + sin(UV.x * 3.0 + v * 4.0 - TIME * (2.0 + gust * 6.0));
	VERTEX.z += (v * v) * (0.06 + gust * 0.55);                  // blown back
	VERTEX.y += (v * v) * gust * 0.32;                           // lifted
	VERTEX.z += w * v * (0.03 + gust * 0.12);                    // rippling
	VERTEX.x += sin(v * 5.0 - TIME * (4.0 + gust * 8.0)) * v * gust * 0.05;
}
void fragment() {
	float edge = smoothstep(0.92, 1.0, UV.y) + smoothstep(0.06, 0.0, UV.x) + smoothstep(0.94, 1.0, UV.x);
	vec3 c = FRONT_FACING ? col : lining;
	float folds = 0.82 + 0.18 * sin(UV.x * 22.0 + UV.y * 3.0);
	ALBEDO = mix(c * folds, vec3(0.85, 0.65, 0.3), clamp(edge, 0.0, 1.0) * 0.8) * (1.0 - shade * 0.92);
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}
"""
		mat.shader = sh
		mat.set_shader_parameter("col", col)
		material_override = mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gust = 0.2

	var head: Node3D        # the toy's head part it hangs under
	var body_h := 2.0       # the toy's height (the cape is built for a 2 m figure)
	var fwd_from: Node3D    # if set, the toy whose +X is its facing (a rig's head bone has its own axes)
	var drop := 0.32        # how far below the head node the cape's top hangs (x body_h / 2)
	var back_off := 0.17    # how far behind it (x body_h / 2)

	## hang it on a toy's back, under its head part (the proc fighters face +X in head space);
	## it is placed in the world each frame, so it needs no parent on the toy
	func follow(head_part: Node3D, toy_h: float) -> void:
		head = head_part
		body_h = toy_h

	func _process(_dt: float) -> void:
		if head == null or not is_instance_valid(head):
			return
		var k := body_h / 2.0
		var fwd := (fwd_from.global_basis.x if fwd_from and is_instance_valid(fwd_from) else head.global_basis.x).normalized()
		fwd.y = 0.0
		if fwd.length() < 0.01:
			return
		fwd = fwd.normalized()
		var back := -fwd
		global_position = head.global_position + Vector3(0, -drop * k, 0) + back * back_off * k
		global_basis = Basis.looking_at(-back, Vector3.UP).scaled(Vector3.ONE * k)

# ================================================================== frost on the door

## Frost creeping over a door from its handles: a quad on the door's face with a shader that
## grows ice crystals outward and glows cold. `amount` 0 .. 1.
class DoorFrost extends MeshInstance3D:
	var mat: ShaderMaterial
	var amount := 0.0:
		set(v):
			amount = v
			visible = v > 0.002
			if mat:
				mat.set_shader_parameter("amount", v)

	func build(w: float, h: float, from_uv: Vector2, col := Color(0.6, 0.85, 1.0)) -> void:
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		mesh = q
		mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 col : source_color = vec3(0.6, 0.85, 1.0);
uniform vec2 from_uv = vec2(0.5, 0.55);
uniform float aspect = 0.5;
uniform float amount = 0.0;
void fragment() {
	vec2 d = (UV - from_uv) * vec2(aspect, 1.0);
	float r = length(d);
	// matte rime creeping out from the handle: soft white-blue frost with feathered crystal
	// arms, a faint cold glow only right at the handle (frost, not electricity)
	vec2 fu = UV * vec2(aspect, 1.0);   // the door leaf is tall: keep the rime's grain round
	float n = texture(noise, fu * 1.3).r;
	float n2 = texture(noise, fu * 3.0 + 0.3).r;
	float n3 = texture(noise, fu * 9.0 + 0.7).r;
	float reach = amount * (0.3 + 0.16 * n);
	float front = smoothstep(reach, reach - 0.12, r);
	// crystal plates: flat facets of rime, each its own shade
	float facet = smoothstep(0.42, 0.5, n2 + 0.25 * n3);
	// fine dendrites only in the growing band at the edge of the frost
	float band = smoothstep(reach + 0.05, reach - 0.02, r) * (1.0 - smoothstep(reach - 0.02, reach - 0.14, r));
	float dend = smoothstep(0.58, 0.72, n3) * band;
	float rime = front * (0.45 + 0.4 * facet) * (0.8 + 0.2 * n3);
	float glow_core = exp(-r * 30.0) * amount * 0.5;
	float v = clamp(rime * 0.6 + dend * 0.45, 0.0, 1.0);
	vec3 frost_c = mix(col, vec3(0.93, 0.96, 1.0), 0.7) * (0.8 + 0.12 * facet + 0.08 * n3);
	ALBEDO = frost_c * (0.88 + 0.3 * glow_core);
	ALPHA = clamp(v * 0.85 + glow_core * 0.3, 0.0, 0.9);
}
"""
		mat.shader = sh
		mat.set_shader_parameter("noise", Props.noise())
		mat.set_shader_parameter("col", col)
		mat.set_shader_parameter("from_uv", from_uv)
		mat.set_shader_parameter("aspect", w / h)
		material_override = mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		amount = 0.0
