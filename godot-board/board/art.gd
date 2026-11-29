## Shared look for the board: one carved, vertex-coloured material family and small
## mesh builders. Everything here is made in code (no outside art).
## Look: sculpted toy diorama, faceted surfaces, warm key light, soft rim, saturated
## but not candy (about 40% of the way to Fortnite, per Matt).
class_name Art
extends RefCounted

static var _mats := {}

## Vertex-coloured matte "painted wood / plastic" material, cached by key.
static func vmat(rough: float = 0.78, rim: float = 0.25, emissive: float = 0.0) -> StandardMaterial3D:
	var key := "v%.2f_%.2f_%.2f" % [rough, rim, emissive]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = rough
	m.metallic_specular = 0.35
	if rim > 0.0:
		m.rim_enabled = true
		m.rim = rim
		m.rim_tint = 0.4
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color(1, 1, 1)
		m.emission_energy_multiplier = emissive
	_mats[key] = m
	return m

## Solid colour material (cached).
static func cmat(c: Color, rough: float = 0.7, emit: float = 0.0, metal: float = 0.0) -> StandardMaterial3D:
	var key := "c%s_%.2f_%.2f_%.2f" % [c.to_html(), rough, emit, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = rough
	m.metallic = metal
	m.rim_enabled = true
	m.rim = 0.2
	m.rim_tint = 0.5
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m

static func glow_mat(c: Color, energy: float = 2.5) -> StandardMaterial3D:
	var key := "g%s_%.2f" % [c.to_html(), energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mats[key] = m
	return m

# ------------------------------------------------------------------ mesh builders

## A faceted mesh from a SurfaceTool that already holds triangles with colours.
static func commit_flat(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()

## Add a coloured triangle (flat).
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	# Godot's front faces wind clockwise, so the outward normal is (c-a) x (b-a).
	# Materials here are double-sided, so either winding lights correctly.
	var n := (c - a).cross(b - a).normalized()
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)

static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	tri(st, a, b, c, col)
	tri(st, a, c, d, col)

## A chunky beveled box (carved block) as a coloured mesh, faceted.
static func bevel_box(size: Vector3, bevel: float, col: Color, top_col: Color = Color(0, 0, 0, 0)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_bevel_box(st, Vector3.ZERO, size, bevel, col, top_col)
	return st.commit()

static func add_bevel_box(st: SurfaceTool, c: Vector3, size: Vector3, bevel: float, col: Color, top_col: Color = Color(0, 0, 0, 0), basis: Basis = Basis()) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.9)
	var tc := top_col if top_col.a > 0.0 else col.lightened(0.08)
	# 6 faces inset, plus bevel strips: build as an octagonal-ish prism via a rounded profile.
	var xs := [-h.x, -h.x + b, h.x - b, h.x]
	var ys := [-h.y, -h.y + b, h.y - b, h.y]
	var zs := [-h.z, -h.z + b, h.z - b, h.z]
	var P := func(x: float, y: float, z: float) -> Vector3:
		return c + basis * Vector3(x, y, z)
	# top & bottom
	quad(st, P.call(xs[1], ys[3], zs[1]), P.call(xs[2], ys[3], zs[1]), P.call(xs[2], ys[3], zs[2]), P.call(xs[1], ys[3], zs[2]), tc)
	quad(st, P.call(xs[1], ys[0], zs[2]), P.call(xs[2], ys[0], zs[2]), P.call(xs[2], ys[0], zs[1]), P.call(xs[1], ys[0], zs[1]), col.darkened(0.25))
	# sides
	quad(st, P.call(xs[1], ys[1], zs[3]), P.call(xs[2], ys[1], zs[3]), P.call(xs[2], ys[2], zs[3]), P.call(xs[1], ys[2], zs[3]), col)
	quad(st, P.call(xs[2], ys[1], zs[0]), P.call(xs[1], ys[1], zs[0]), P.call(xs[1], ys[2], zs[0]), P.call(xs[2], ys[2], zs[0]), col.darkened(0.06))
	quad(st, P.call(xs[3], ys[1], zs[2]), P.call(xs[3], ys[1], zs[1]), P.call(xs[3], ys[2], zs[1]), P.call(xs[3], ys[2], zs[2]), col.darkened(0.03))
	quad(st, P.call(xs[0], ys[1], zs[1]), P.call(xs[0], ys[1], zs[2]), P.call(xs[0], ys[2], zs[2]), P.call(xs[0], ys[2], zs[1]), col.darkened(0.03))
	# top bevels
	var bc := col.lerp(tc, 0.5)
	quad(st, P.call(xs[1], ys[2], zs[3]), P.call(xs[2], ys[2], zs[3]), P.call(xs[2], ys[3], zs[2]), P.call(xs[1], ys[3], zs[2]), bc)
	quad(st, P.call(xs[2], ys[2], zs[0]), P.call(xs[1], ys[2], zs[0]), P.call(xs[1], ys[3], zs[1]), P.call(xs[2], ys[3], zs[1]), bc)
	quad(st, P.call(xs[3], ys[2], zs[2]), P.call(xs[3], ys[2], zs[1]), P.call(xs[2], ys[3], zs[1]), P.call(xs[2], ys[3], zs[2]), bc)
	quad(st, P.call(xs[0], ys[2], zs[1]), P.call(xs[0], ys[2], zs[2]), P.call(xs[1], ys[3], zs[2]), P.call(xs[1], ys[3], zs[1]), bc)
	# bottom bevels
	var dc := col.darkened(0.15)
	quad(st, P.call(xs[1], ys[0], zs[2]), P.call(xs[2], ys[0], zs[2]), P.call(xs[2], ys[1], zs[3]), P.call(xs[1], ys[1], zs[3]), dc)
	quad(st, P.call(xs[2], ys[0], zs[1]), P.call(xs[1], ys[0], zs[1]), P.call(xs[1], ys[1], zs[0]), P.call(xs[2], ys[1], zs[0]), dc)
	quad(st, P.call(xs[2], ys[0], zs[2]), P.call(xs[2], ys[0], zs[1]), P.call(xs[3], ys[1], zs[1]), P.call(xs[3], ys[1], zs[2]), dc)
	quad(st, P.call(xs[1], ys[0], zs[1]), P.call(xs[1], ys[0], zs[2]), P.call(xs[0], ys[1], zs[2]), P.call(xs[0], ys[1], zs[1]), dc)
	# vertical bevels (corners)
	quad(st, P.call(xs[2], ys[1], zs[3]), P.call(xs[3], ys[1], zs[2]), P.call(xs[3], ys[2], zs[2]), P.call(xs[2], ys[2], zs[3]), col.darkened(0.02))
	quad(st, P.call(xs[3], ys[1], zs[1]), P.call(xs[2], ys[1], zs[0]), P.call(xs[2], ys[2], zs[0]), P.call(xs[3], ys[2], zs[1]), col.darkened(0.05))
	quad(st, P.call(xs[1], ys[1], zs[0]), P.call(xs[0], ys[1], zs[1]), P.call(xs[0], ys[2], zs[1]), P.call(xs[1], ys[2], zs[0]), col.darkened(0.05))
	quad(st, P.call(xs[0], ys[1], zs[2]), P.call(xs[1], ys[1], zs[3]), P.call(xs[1], ys[2], zs[3]), P.call(xs[0], ys[2], zs[2]), col.darkened(0.02))
	# corner triangles top
	tri(st, P.call(xs[2], ys[2], zs[3]), P.call(xs[3], ys[2], zs[2]), P.call(xs[2], ys[3], zs[2]), bc)
	tri(st, P.call(xs[3], ys[2], zs[1]), P.call(xs[2], ys[2], zs[0]), P.call(xs[2], ys[3], zs[1]), bc)
	tri(st, P.call(xs[1], ys[2], zs[0]), P.call(xs[0], ys[2], zs[1]), P.call(xs[1], ys[3], zs[1]), bc)
	tri(st, P.call(xs[0], ys[2], zs[2]), P.call(xs[1], ys[2], zs[3]), P.call(xs[1], ys[3], zs[2]), bc)

## Faceted prism (cylinder-ish) with n sides, optional taper; coloured, capped.
static func add_prism(st: SurfaceTool, base: Vector3, r0: float, r1: float, h: float, n: int, col: Color, top_col: Color = Color(0, 0, 0, 0), rot: float = 0.0, basis: Basis = Basis()) -> void:
	var tc := top_col if top_col.a > 0.0 else col.lightened(0.1)
	for i in n:
		var a0 := rot + TAU * i / n
		var a1 := rot + TAU * (i + 1) / n
		var b0 := base + basis * Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var b1 := base + basis * Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var t0 := base + basis * Vector3(cos(a0) * r1, h, sin(a0) * r1)
		var t1 := base + basis * Vector3(cos(a1) * r1, h, sin(a1) * r1)
		var shade := 0.92 + 0.08 * cos(a0 - 0.8)
		quad(st, b0, t0, t1, b1, Color(col.r * shade, col.g * shade, col.b * shade))
		if r1 > 0.001:
			tri(st, base + basis * Vector3(0, h, 0), t1, t0, tc)
		tri(st, base, b0, b1, col.darkened(0.3))

## Faceted ball (icosphere-like via UV sphere with few segments).
static func add_ball(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, seg: int = 8, rings: int = 5) -> void:
	for j in rings:
		var v0 := PI * j / rings
		var v1 := PI * (j + 1) / rings
		for i in seg:
			var u0 := TAU * i / seg
			var u1 := TAU * (i + 1) / seg
			var p00 := c + Vector3(sin(v0) * cos(u0) * r.x, cos(v0) * r.y, sin(v0) * sin(u0) * r.z)
			var p10 := c + Vector3(sin(v0) * cos(u1) * r.x, cos(v0) * r.y, sin(v0) * sin(u1) * r.z)
			var p01 := c + Vector3(sin(v1) * cos(u0) * r.x, cos(v1) * r.y, sin(v1) * sin(u0) * r.z)
			var p11 := c + Vector3(sin(v1) * cos(u1) * r.x, cos(v1) * r.y, sin(v1) * sin(u1) * r.z)
			var shade := 0.88 + 0.12 * cos(v0 * 0.9)
			var cc := Color(col.r * shade, col.g * shade, col.b * shade)
			if j > 0:
				tri(st, p00, p10, p11, cc)
			if j < rings - 1:
				tri(st, p00, p11, p01, cc)

## A five-point star, extruded, lying in XZ (facing up), centred on c.
static func add_star(st: SurfaceTool, c: Vector3, r_out: float, r_in: float, depth: float, col: Color, basis: Basis = Basis()) -> void:
	var pts: Array = []
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		var r := r_out if i % 2 == 0 else r_in
		pts.append(Vector3(cos(a) * r, 0, sin(a) * r))
	var top := c + basis * Vector3(0, depth, 0)
	var top_col := col.lightened(0.15)
	for i in 10:
		var p0: Vector3 = c + basis * (pts[i] + Vector3(0, depth * 0.45, 0))
		var p1: Vector3 = c + basis * (pts[(i + 1) % 10] + Vector3(0, depth * 0.45, 0))
		var q0: Vector3 = c + basis * pts[i]
		var q1: Vector3 = c + basis * pts[(i + 1) % 10]
		tri(st, top, p1, p0, top_col if i % 2 == 0 else col)
		quad(st, q0, p0, p1, q1, col.darkened(0.15))
		tri(st, c, q0, q1, col.darkened(0.3))

static func mesh_instance(mesh: Mesh, mat: Material, parent: Node3D, pos: Vector3 = Vector3.ZERO, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## Value noise for terrain and scatter (deterministic).
static func hash2(x: float, z: float) -> float:
	var h := sin(x * 127.1 + z * 311.7) * 43758.5453
	return h - floor(h)
