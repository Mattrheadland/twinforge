# Star Fortress Bridge: a glass bridge deck floating in space.
# Art pass (Nov 29, review fixes): the deck is dark glass over the stars with
# bevelled glowing seams and a cyan pulse running toward the castle; the castle
# is cut stone glowing at its base, with gold trim rings, star and crescent
# finials, framed arched windows and two floating banners; a banded ringed gas
# giant; floating crystal shards instead of debris; golden lanterns on the rail
# posts and a gold underglow at the rim; a magenta-gold rim light on fighters.
# Round 3: the deck reads as glass over deep space (parallax star layers,
# fresnel sheen, castle-glow reflection, thin bright seams, scuffs), with a
# calmer, lighter, warmer zone under and behind the fighters; the castle is
# darker, cooler and hazier, and aged (worn edges, cracks, soot, stardust);
# a strong gold rim light so dark fighters like Spooky Tree separate.
extends ArenaKit

const FLOOR_SH := preload("res://shaders/arenas/star_bridge_floor.gdshader")
const CASTLE_SH := preload("res://shaders/arenas/star_bridge_castle.gdshader")
const FX_SH := preload("res://shaders/arenas/star_bridge_fx.gdshader")
const PLANET_SH := preload("res://shaders/arenas/star_bridge_planet.gdshader")
const HAZE_SH := preload("res://shaders/arenas/star_bridge_haze.gdshader")

func theme() -> Dictionary:
	return {
		"fog_amt": 0.45, "fog_begin": 20.0, "fog_end": 90.0, "fog_sky": 0.0,
		"grime_col": Color(0.3, 0.28, 0.42),
		"grime": 0.5,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(8.0, 20.0), "dark": 0.4, "tint": Color(0.7, 0.7, 1.2)},
		"contrast": 1.12,
		"sky": {"zenith": Color("#05041A"), "horizon": Color("#30246A"), "below": Color("#0C0828"), "sun_dir": Vector3(-0.5, 0.35, -0.8),
			"sun_col": Color(0.85, 0.9, 1.0), "sun_size": 0.9992, "halo": 0.35, "clouds": 0.0, "stars": 1.5, "nebula": 0.75,
			"neb_a": Color("#9A30C0"), "neb_b": Color("#2070D0")},
		"amb": Color("#8A88D8"), "amb_e": 0.34,
		"sun": Color(0.9, 0.92, 1.0), "sun_e": 1.3, "sun_rot": Vector3(-40, -35, 0),
		"fill": Color("#E09AD8"), "fill_e": 0.5, "fill_rot": Vector3(-15, 160, 0),
		"rim": Color(1.0, 0.8, 0.42), "rim_e": 6.5, "rim_rot": Vector3(-22, 152, 0),
		"exposure": 1.05, "glow_th": 0.85, "glow": 0.6, "sat": 1.12,
		"fog": Color("#1E1650"),
		"ground": {"pattern": 4, "hill": 0.0, "island": Vector2(0.5, 0.5), "island_c": Vector2(0.0, 0.0), "island_sink": 60.0},
		"motes": [{"amount": 50, "col": Color(0.8, 0.9, 1.0), "energy": 3.0, "size": 0.045, "box": Vector3(16, 6, 10), "pos": Vector3(0, 2.0, -6), "turb_max": 0.04}],
	}

var fx := SurfaceTool.new()
var stone := SurfaceTool.new()
var planets := SurfaceTool.new()
var gold: ShaderMaterial

func dress() -> void:
	for c in get_children():
		if c is MeshInstance3D and c.material_override == ground_mat:
			c.visible = false
	fx.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	planets.begin(Mesh.PRIMITIVE_TRIANGLES)
	gold = mat(Color("#B8822A"), Color("#FFD27A"), 0, 2, 0.3, Color(1.0, 0.7, 0.3), 0.35)
	_deck()
	_rails()
	_bridge()
	_fortress(Vector3(0, 0, -48.0))
	_planet(Vector3(-29.0, 3.2, -62.0), 6.0, Color("#E08A5A"), true)
	_planet(Vector3(36.0, 9.0, -92.0), 6.5, Color("#4A7AD8"), false)
	_planet(Vector3(15.0, 4.5, -44.0), 1.6, Color("#B8B0D8"), false)
	# crystals drifting in the void and shards floating just off the deck
	for i in 9:
		var p := Vector3(rng.randf_range(-17, 17), rng.randf_range(1.5, 6.5), rng.randf_range(-20, -8))
		if absf(p.x) < 4.0:
			p.x += 7.0 * signf(p.x + 0.01)
		_crystal(p, rng.randf_range(0.6, 1.2), [Color(0.6, 0.4, 1.0), Color(0.35, 0.85, 1.0), Color(1.0, 0.5, 0.85)][i % 3], 0.5)
	for p in [Vector3(-7.4, 0.55, -2.4), Vector3(-6.0, 0.8, 2.2), Vector3(6.6, 0.6, -2.6), Vector3(7.8, 0.75, 1.9), Vector3(-9.0, 0.5, -0.4), Vector3(9.2, 0.65, -0.2), Vector3(-2.6, 0.7, -3.2), Vector3(3.0, 0.6, -3.4)]:
		_crystal(p, rng.randf_range(0.22, 0.34), [Color(0.6, 0.4, 1.0), Color(0.35, 0.85, 1.0), Color(1.0, 0.5, 0.85)][rng.randi() % 3], 0.6)
	# big dark crystal clusters framing the front corners on the rim
	for sx in [-1.0, 1.0]:
		_cluster(Vector3(sx * 4.7, -0.1, 3.7), sx)
	_finish(fx, FX_SH, false)
	var sm := _finish(stone, CASTLE_SH, false)
	sm.material_override.set_shader_parameter("noise_tex", noise_tex)
	var pm := _finish(planets, PLANET_SH, false)
	pm.material_override.set_shader_parameter("noise_tex", noise_tex)
	_haze()

## A soft lavender haze curtain behind the back rail: a lighter, calmer value
## behind the fighters, and the castle pushed back into atmosphere.
func _haze() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(34.0, 4.6)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = Vector3(0, 1.9, -7.5)
	var m := ShaderMaterial.new()
	m.shader = HAZE_SH
	m.set_shader_parameter("noise_tex", noise_tex)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	add_child(mi)

func _finish(st: SurfaceTool, sh: Shader, shadow: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	add_child(mi)
	return mi

# ---- vertex-coloured mesh helper -------------------------------------------------
func _vc(st: SurfaceTool, mesh: Mesh, xf: Transform3D, col: Color, uv := Vector2.ZERO, uv2 := Vector2.ZERO, keep_uv := false) -> void:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var muv = arr[Mesh.ARRAY_TEX_UV]
	var idx = arr[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	var list := PackedInt32Array()
	if idx == null or (idx as PackedInt32Array).is_empty():
		list.resize(v.size())
		for i in v.size():
			list[i] = i
	else:
		list = idx
	for i in list:
		st.set_color(col)
		st.set_uv(muv[i] if keep_uv else uv)
		st.set_uv2(uv2)
		st.set_normal((nb * n[i]).normalized())
		st.add_vertex(xf * v[i])

func _xf(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(scl), pos)

func _cy(rt: float, rb: float, h: float, seg := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

# ---- deck ------------------------------------------------------------------------
func _deck() -> void:
	# glass floor: an elliptical disc inside the rim
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rx := 10.25
	var rz := 4.3
	var cz := -0.6
	var segs := 72
	var rings := 10
	for ri in rings:
		var r0 := float(ri) / rings
		var r1 := float(ri + 1) / rings
		for si in segs:
			var a0 := TAU * si / segs
			var a1 := TAU * (si + 1) / segs
			var q := [Vector3(cos(a0) * rx * r0, 0, sin(a0) * rz * r0 + cz), Vector3(cos(a1) * rx * r0, 0, sin(a1) * rz * r0 + cz),
				Vector3(cos(a1) * rx * r1, 0, sin(a1) * rz * r1 + cz), Vector3(cos(a0) * rx * r1, 0, sin(a0) * rz * r1 + cz)]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.add_vertex(q[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = FLOOR_SH
	m.set_shader_parameter("noise_tex", noise_tex)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	add_child(mi)
	ground_mat = m
	# rim: a metal band with a gold lip, a dim cyan seam and gold underglow below
	var metal := mat(Color("#2A2C4A"), Color("#5A5E8A"), -1, 0.3, 0.35)
	var cyan := glowmat(Color(0.35, 0.85, 1.0), 2.2)
	var under := glowmat(Color(1.0, 0.55, 0.22), 1.1)
	for i in 48:
		var a0 := TAU * i / 48.0
		var a1 := TAU * (i + 1) / 48.0
		var p0 := Vector3(cos(a0) * 10.45, -0.16, sin(a0) * 4.5 + cz)
		var p1 := Vector3(cos(a1) * 10.45, -0.16, sin(a1) * 4.5 + cz)
		var d := p1 - p0
		var ry := atan2(-d.z, d.x)
		var mid := (p0 + p1) * 0.5
		box(mid, Vector3(d.length() + 0.06, 0.4, 0.42), metal, Vector3(0, ry, 0), 0.08)
		box(mid + Vector3(0, 0.07, 0), Vector3(d.length() + 0.06, 0.05, 0.46), gold, Vector3(0, ry, 0), 0.02, false)
		box(mid + Vector3(0, -0.12, 0), Vector3(d.length() + 0.06, 0.04, 0.47), cyan, Vector3(0, ry, 0), 0.01, false)
		box(mid + Vector3(0, -0.4, 0) - Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)) * 0.15, Vector3(d.length(), 0.04, 0.12), under, Vector3(0, ry, 0), 0.02, false)
	# hull under the deck with gold ribs and a glowing core
	ball(Vector3(0, -1.2, -1.0), 1.0, metal, Vector3(8.8, 1.0, 3.3), 24)
	for k in 7:
		var x := -7.5 + k * 2.5
		box(Vector3(x, -1.0, -0.8), Vector3(0.12, 0.7, 6.0), gold, Vector3(0, 0, 0), 0.03, false)
	cyl(Vector3(0, -4.0, -0.6), 0.6, 2.5, 4.0, metal, 16)
	ball(Vector3(0, -6.2, -0.6), 0.8, glowmat(Color(0.35, 0.85, 1.0), 4.0), Vector3.ONE, 12, Vector3.ZERO, false)

func _rails() -> void:
	var trim := mat(Color("#3A3A62"), Color("#8A8AC8"), 0, 1.6, 0.3)
	var lant := PackedVector3Array()
	for i in 11:
		var a := PI + PI * (i + 0.5) / 11.0
		var p := Vector3(cos(a) * 9.9, 0, sin(a) * 4.2 - 0.6)
		if absf(p.x) < 2.0:
			continue
		cyl(p + Vector3(0, 0.6, 0), 0.07, 0.11, 1.2, trim, 10)
		torus(p + Vector3(0, 1.2, 0), 0.08, 0.13, gold, Vector3.ZERO, 12)
		_gold_lantern(p + Vector3(0, 1.48, 0), 0.24)
		lant.append(p + Vector3(0, 1.48, 0))
	# the glass deck mirrors the lanterns
	ground_mat.set_shader_parameter("lant", lant)
	ground_mat.set_shader_parameter("lant_n", lant.size())
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * 6.0, 1.05, -4.55), Vector3(7.2, 0.05, 0.05), glowmat(Color(0.35, 0.85, 1.0), 2.5), Vector3(0, sx * 0.14, 0), 0.02, false)
	lamp(Vector3(-6.5, 1.5, -4.2), Color(1.0, 0.75, 0.35), 2.0, 6.0)
	lamp(Vector3(6.5, 1.5, -4.2), Color(1.0, 0.75, 0.35), 2.0, 6.0)
	lamp(Vector3(-9.2, 1.5, -2.2), Color(1.0, 0.75, 0.35), 1.6, 5.0)
	lamp(Vector3(9.2, 1.5, -2.2), Color(1.0, 0.75, 0.35), 1.6, 5.0)

## A golden lantern: a gold cage with a warm glowing core and a little dome.
func _gold_lantern(at: Vector3, s: float) -> void:
	ball(at, 0.36 * s, glowmat(Color(1.0, 0.78, 0.38), 4.5), Vector3(1, 1.3, 1), 10, Vector3.ZERO, false)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		cyl(at + Vector3(cos(a) * 0.42 * s, 0, sin(a) * 0.42 * s), 0.025, 0.025, 1.0 * s, gold, 4, Vector3.ZERO, false)
	cyl(at + Vector3(0, -0.52 * s, 0), 0.5 * s, 0.35 * s, 0.1 * s, gold, 10, Vector3.ZERO, false)
	cyl(at + Vector3(0, 0.6 * s, 0), 0.0, 0.55 * s, 0.3 * s, gold, 10, Vector3.ZERO, false)
	ball(at + Vector3(0, 0.82 * s, 0), 0.08 * s, gold, Vector3.ONE, 6, Vector3.ZERO, false)

func _bridge() -> void:
	var metal := mat(Color("#2E3052"), Color("#5A5E8A"), -0.5, 0.2, 0.35)
	var cyan := glowmat(Color(0.35, 0.85, 1.0), 3.0)
	for i in 22:
		var z := -5.6 - i * 1.5
		box(Vector3(0, -0.1, z), Vector3(3.2, 0.25, 1.4), metal, Vector3.ZERO, 0.06)
		box(Vector3(0, 0.04, z), Vector3(0.1, 0.04, 1.3), cyan, Vector3.ZERO, 0.01, false)
		for sx in [-1.0, 1.0]:
			box(Vector3(sx * 1.62, 0.0, z), Vector3(0.06, 0.06, 1.42), gold, Vector3.ZERO, 0.01, false)
			if i % 2 == 0:
				cyl(Vector3(sx * 1.6, 0.5, z), 0.05, 0.07, 1.0, metal, 8, Vector3.ZERO, false)
				ball(Vector3(sx * 1.6, 1.08, z), 0.1, glowmat(Color(1.0, 0.78, 0.38), 4.0), Vector3(1, 1.3, 1), 8, Vector3.ZERO, false)

# ---- castle ------------------------------------------------------------------------
func _st(mesh: Mesh, xf: Transform3D, col: Color, blocks := true) -> void:
	_vc(stone, mesh, xf, Color(col.r, col.g, col.b, 1.0 if blocks else 0.0))

func _fortress(at: Vector3) -> void:
	var rockm := mat(Color("#1E1838"), Color("#4A3E70"), at.y - 9, at.y, 0.9)
	_place(lumpy(_cy(10.0, 2.0, 9.0, 16), 0.9, 0.35, 3), rockm, at + Vector3(0, -4.5, 0), Vector3(0, 0.3, 0), Vector3.ONE, false)
	for k in 5:
		rock(at + Vector3(rng.randf_range(-9, 9), -1.2, rng.randf_range(-3, 4)), rng.randf_range(1.0, 2.2), Color("#2A2248"), Color("#5A4C88"))
	var body := Color("#34428C")
	var roofc := Color("#6A3AC8")
	var win := glowmat(Color(1.0, 0.82, 0.45), 3.2)
	var dark := mat(Color("#14122A"))
	# keep with battlements
	_st(rbox_mesh(Vector3(13, 5, 6), 0.2), _xf(at + Vector3(0, 2.5, 0)), body)
	for k in 13:
		_st(rbox_mesh(Vector3(0.6, 0.6, 0.6), 0.06), _xf(at + Vector3(-6.0 + k * 1.0, 5.3, 2.75)), body)
	box(at + Vector3(0, 5.02, 3.02), Vector3(13.1, 0.14, 0.08), gold, Vector3.ZERO, 0.02, false)
	box(at + Vector3(0, 0.15, 3.05), Vector3(13.2, 0.3, 0.1), gold, Vector3.ZERO, 0.02, false)
	for k in 6:
		if k == 2 or k == 3:
			continue
		_arch(at + Vector3(-5.0 + k * 2.0, 2.6, 3.02), 0.42, 0.75, win)
	# the great door: arched, cyan, in a gold frame
	_arch(at + Vector3(0, 1.3, 3.03), 1.15, 1.3, glowmat(Color(0.35, 0.85, 1.0), 2.4))
	# towers: [x, height, radius, z]
	var towers := [[-6.2, 9.0, 1.45, 0.6], [6.2, 9.0, 1.45, 0.6], [-2.6, 11.0, 1.25, -1.2], [2.6, 11.0, 1.25, -1.2], [0.0, 12.5, 1.5, -2.2]]
	for ti in towers.size():
		var t: Array = towers[ti]
		var x: float = t[0]
		var h: float = t[1]
		var r: float = t[2]
		var z: float = t[3]
		var c := at + Vector3(x, 0, z)
		_st(_cy(r, r * 1.1, h, 20), _xf(c + Vector3(0, h * 0.5, 0)), body)
		_st(_cy(r * 1.22, r * 1.12, 0.7, 20), _xf(c + Vector3(0, h + 0.1, 0)), body)
		_st(_cy(0.0, r * 1.35, 3.0, 20), _xf(c + Vector3(0, h + 1.95, 0)), roofc, false)
		# gold rings on the tower and at the roof edge
		for yy in [h * 0.33, h * 0.66, h - 0.25]:
			torus(c + Vector3(0, yy, 0), r * 1.02, r * 1.1, gold, Vector3.ZERO, 22)
		torus(c + Vector3(0, h + 0.47, 0), r * 1.22, r * 1.36, gold, Vector3.ZERO, 22)
		for k in 3:
			_arch(c + Vector3(0, h * (0.42 + k * 0.17), r * 1.02 + 0.02), 0.22, 0.42, win)
		var tip := c + Vector3(0, h + 3.45, 0)
		cyl(tip + Vector3(0, 0.25, 0), 0.04, 0.06, 0.6, gold, 6, Vector3.ZERO, false)
		if ti == 4:
			_crescent(tip + Vector3(0, 1.0, 0), 0.6)
		else:
			_star(tip + Vector3(0, 0.85, 0), 0.42 if ti < 2 else 0.36)
		# long floating banners on the two front towers
		if ti < 2:
			var pole := c + Vector3(signf(x) * (r + 0.3), h - 0.6, r * 0.4 + 0.3)
			box(pole, Vector3(1.6, 0.06, 0.06), gold, Vector3(0, 0, 0), 0.02, false)
			_banner(pole + Vector3(0, -0.05, 0.05), 1.3, 5.2, ti)

## An arched window: a glowing pane with a round head in a gold frame.
func _arch(at: Vector3, w: float, h: float, glow: ShaderMaterial) -> void:
	box(at + Vector3(0, 0, 0.01), Vector3(w * 2.0, h * 2.0, 0.05), glow, Vector3.ZERO, 0.01, false)
	cyl(at + Vector3(0, h, 0.01), w, w, 0.05, glow, 14, Vector3(PI * 0.5, 0, 0), false)
	box(at + Vector3(0, -0.04, -0.01), Vector3(w * 2.0 + 0.16, h * 2.0 + 0.08, 0.05), gold, Vector3.ZERO, 0.01, false)
	cyl(at + Vector3(0, h, -0.01), w + 0.08, w + 0.08, 0.05, gold, 14, Vector3(PI * 0.5, 0, 0), false)
	box(at + Vector3(0, 0.1, 0.04), Vector3(0.04, h * 2.0 + w * 0.6, 0.03), gold, Vector3.ZERO, 0.005, false)
	box(at + Vector3(0, -h + 0.03, 0.05), Vector3(w * 2.0 + 0.24, 0.07, 0.12), gold, Vector3.ZERO, 0.01, false)

## A five-point star finial facing the bridge.
func _star(at: Vector3, s: float) -> void:
	var g := glowmat(Color(1.0, 0.82, 0.35), 2.6)
	for k in 5:
		var a := TAU * k / 5.0
		cyl(at + Vector3(sin(a) * s * 0.42, cos(a) * s * 0.42, 0), 0.0, s * 0.26, s * 0.85, g, 4, Vector3(0, 0, -a), false)
	ball(at, s * 0.28, g, Vector3(1, 1, 0.5), 8, Vector3.ZERO, false)

## A crescent moon finial: a tube along an arc, thick in the middle.
func _crescent(at: Vector3, s: float) -> void:
	var pts := []
	var rad := []
	for k in 13:
		var a := lerpf(-2.3, 2.3, k / 12.0)
		pts.append(Vector3(sin(a) * s * 0.55, cos(a) * s * 0.55, 0))
		rad.append(s * 0.18 * cos(a * 0.62) + 0.01)
	tube(at, pts, rad, glowmat(Color(1.0, 0.85, 0.4), 2.8), 8, false)

func _banner(top: Vector3, w: float, h: float, idx: int) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(w, h)
	q.subdivide_width = 3
	q.subdivide_depth = 14
	q.orientation = PlaneMesh.FACE_Z
	var xf := Transform3D(Basis.IDENTITY, top + Vector3(0, -h * 0.5, 0))
	var col := Color("#C8287A") if idx == 0 else Color("#7A2AD0")
	_vc(fx, q, xf, col, Vector2(top.x, top.z), Vector2(top.y, 2.0 + idx * 1.7))
	# a gold star emblem and hem ride along on the same ripple
	var em := _cy(0.0, w * 0.22, 0.04, 5)
	_vc(fx, em, Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0, 0)), top + Vector3(0, -h * 0.32, 0.03)), Color(1.0, 0.78, 0.3), Vector2(top.x, top.z), Vector2(top.y, 2.0 + idx * 1.7))
	var hem := BoxMesh.new()
	hem.size = Vector3(w, 0.1, 0.03)
	hem.subdivide_width = 3
	for y in [0.15, h - 0.12]:
		_vc(fx, hem, Transform3D(Basis.IDENTITY, top + Vector3(0, -y, 0.02)), Color(1.0, 0.75, 0.28), Vector2(top.x, top.z), Vector2(top.y, 2.0 + idx * 1.7))

# ---- planets, crystals ------------------------------------------------------------
func _planet(at: Vector3, r: float, col: Color, ring: bool) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 40
	s.rings = 20
	_vc(planets, s, Transform3D(Basis.IDENTITY, at), Color(col.r, col.g, col.b, 0.0), Vector2(at.x, at.y), Vector2(at.z, r))
	if ring:
		var n := Vector3(0.32, 0.92, 0.22).normalized()
		var d := PlaneMesh.new()
		d.size = Vector2(r * 4.4, r * 4.4)
		var b := Basis(Quaternion(Vector3.UP, n))
		_vc(planets, d, Transform3D(b, at), Color(col.lightened(0.25).r, col.lightened(0.25).g, col.lightened(0.25).b, 1.0), Vector2(at.x, at.y), Vector2(at.z, r))

func _crystal(at: Vector3, s: float, col: Color, spin_speed: float) -> void:
	var ph := rng.randf()
	var c := Color(col.r, col.g, col.b, spin_speed * 0.5 * rng.randf_range(0.7, 1.3))
	for k in 2:
		var m := _cy(0.0 if k == 0 else 0.35 * s, 0.35 * s if k == 0 else 0.0, (0.9 if k == 0 else 0.55) * s, 6)
		_vc(fx, m, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.45 * s if k == 0 else -0.275 * s, 0)), c, Vector2(at.x, at.z), Vector2(at.y, ph))

## A cluster of big dark crystals with glowing cores on the deck rim.
func _cluster(at: Vector3, sx: float) -> void:
	var dark := mat(Color("#20184A"), Color("#8A6AE0"), at.y, at.y + 1.2, 0.2, Color(0.55, 0.35, 1.0), 0.5)
	for k in 6:
		var h := rng.randf_range(0.45, 1.15)
		var r := rng.randf_range(0.1, 0.18)
		var tilt := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.6, 0.6) + sx * 0.25)
		var o := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.35, 0.35))
		var b := Basis.from_euler(tilt)
		cyl(at + o + b * Vector3(0, h * 0.4, 0), r, r * 1.1, h * 0.8, dark, 6, tilt)
		cyl(at + o + b * Vector3(0, h * 0.9, 0), 0.0, r, h * 0.2, dark, 6, tilt)
	_crystal(at + Vector3(-sx * 0.3, 1.0, -0.2), 0.3, Color(0.5, 0.85, 1.0), 0.0)
