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
# Round 5: the rim lights swing to the sides so each fighter gets a visible
# gold edge; seam light is cut to under half and a darker band runs behind the
# lane (dimmer haze curtain); every crystal is a flat-shaded cut gem with a
# glowing core, the rim clusters rebuilt as sharp faceted shards.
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
		# round 6: at 128 deg the rim lights still pointed at the camera and lit
		# only faces turned away from it (a sliver at the silhouette, washed out
		# by the toy's own mint fresnel and the ink line). At 98 deg they are
		# true side kickers: each lights the whole outer flank of both fighters
		# in a deeper, saturated gold, and the lift goes cool lavender so the
		# gold flanks stand against a cool front instead of a warm one.
		# round 7: that gold was overdone (Spooky Tree washed to cream, Battle
		# Rex's red edges blown to orange). The kickers swing a little further
		# behind (an edge, not a whole flank), drop to about 40% of the energy
		# and lose most of the saturation: a clear, tasteful gold line.
		"rim": Color(1.0, 0.79, 0.44), "rim_e": 3.6, "rim_mul": 1.45, "rim_rot": Vector3(-10, 116, 0),
		# the toys' own fresnel rim takes on the gold too (arena_kit _rim_fighters), so Spooky Tree's
		# mint edge no longer washes the gold rim out
		"rim_take": 0.7,
		"lift": Color(0.62, 0.68, 1.0), "lift_e": 0.5,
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
	# round 8: per-crystal core line and per-facet barycentrics for the fx shader
	fx.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	fx.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	fx.set_custom_format(2, SurfaceTool.CUSTOM_RGBA_FLOAT)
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
	_crown_rim()

## Round 6: a third fighter-only gold light from high behind, so the tops of
## heads, shoulders and branches catch a gold crown edge as well as the flanks.
## Directional lights cost no extra draws on the web renderer (one uniform
## block), unlike omni or spot lights, which re-draw every mesh they touch.
func _crown_rim() -> void:
	var l := DirectionalLight3D.new()
	# round 7: dimmed from 7.0 to a soft crown (it stacked on the side rims and
	# blew out the tops of both fighters)
	l.light_color = Color(1.0, 0.86, 0.6)
	l.light_energy = 1.6
	l.light_specular = 0.3
	l.rotation_degrees = Vector3(-52, 180, 0)
	l.light_cull_mask = RIM_LAYER
	add_child(l)

## A haze curtain behind the back rail (round 6: a dark, cool band behind the
## fighters, fading out above so the castle stays clear).
func _haze() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(34.0, 4.6)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = Vector3(0, 1.9, -7.5)
	var m := ShaderMaterial.new()
	m.shader = HAZE_SH
	m.set_shader_parameter("noise_tex", noise_tex)
	# round 6: the curtain now darkens instead of lifting: a deep cool navy
	# band right behind the fighters, so their gold flanks cut out cleanly
	m.set_shader_parameter("strength", 0.62)
	m.set_shader_parameter("col", Color(0.04, 0.04, 0.16))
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
	var cust := st == fx
	for i in list:
		if cust:
			st.set_custom(0, Color(0, 0, 0, 0))
			st.set_custom(1, Color(0, 0, 0, 0))
			st.set_custom(2, Color(1, 1, 1, 0))
		st.set_color(col)
		st.set_uv(muv[i] if keep_uv else uv)
		st.set_uv2(uv2)
		st.set_normal((nb * n[i]).normalized())
		st.add_vertex(xf * v[i])

## A plain 12-triangle box for thin trim strips, where a rounded box's 192
## triangles buy nothing at this size (merged into the static mesh).
func _bx(pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO, shadow := false) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _place(bm, m, pos, rot, Vector3.ONE, shadow)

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
	for i in 48:
		var a0 := TAU * i / 48.0
		var a1 := TAU * (i + 1) / 48.0
		var p0 := Vector3(cos(a0) * 10.45, -0.16, sin(a0) * 4.5 + cz)
		var p1 := Vector3(cos(a1) * 10.45, -0.16, sin(a1) * 4.5 + cz)
		var d := p1 - p0
		var ry := atan2(-d.z, d.x)
		var mid := (p0 + p1) * 0.5
		# round 8: the neon rim was the brightest line on screen. The cyan seam,
		# gold lip and orange underglow now fade down toward the camera (front
		# of the rim, nearest the lane) and keep a little more light at the back
		# and sides. Every step is its own merged material, so no extra draws.
		var fk := smoothstep(-0.2, 0.8, sin((a0 + a1) * 0.5))
		var cyan := glowmat(Color(0.28, 0.62, 0.95), snappedf(lerpf(1.2, 0.26, fk), 0.02))
		var under := glowmat(Color(1.0, 0.55, 0.22), snappedf(lerpf(0.75, 0.18, fk), 0.02))
		var lip := mat(Color("#8E6A2E"), Color("#D8A85A"), 0, 2, 0.3, Color(1.0, 0.7, 0.3), snappedf(lerpf(0.3, 0.06, fk), 0.02))
		box(mid, Vector3(d.length() + 0.06, 0.4, 0.42), metal, Vector3(0, ry, 0), 0.08)
		_bx(mid + Vector3(0, 0.07, 0), Vector3(d.length() + 0.06, 0.05, 0.46), lip, Vector3(0, ry, 0))
		_bx(mid + Vector3(0, -0.12, 0), Vector3(d.length() + 0.06, 0.04, 0.47), cyan, Vector3(0, ry, 0))
		_bx(mid + Vector3(0, -0.4, 0) - Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)) * 0.15, Vector3(d.length(), 0.04, 0.12), under, Vector3(0, ry, 0))
	# Round 4: the front of the rim is panelled: a dark clamp plate with two
	# gold rivets at every joint, so the long glossy band reads as built metal
	var clamp_m := mat(Color("#1A1A30"), Color("#3E4068"), -0.4, 0.1, 0.4)
	for i in 48:
		var a0 := TAU * i / 48.0
		if sin(a0) < 0.05:
			continue
		var p0 := Vector3(cos(a0) * 10.45, -0.16, sin(a0) * 4.5 + cz)
		var nrm := Vector3(cos(a0) / 10.45, 0, sin(a0) / 4.5).normalized()
		var ry := atan2(nrm.x, nrm.z)
		_bx(p0 + nrm * 0.22, Vector3(0.16, 0.36, 0.05), clamp_m, Vector3(0, ry, 0))
		for yy in [-0.1, 0.1]:
			ball(p0 + nrm * 0.25 + Vector3(0, yy - 0.02, 0), 0.03, gold, Vector3.ONE, 6, Vector3.ZERO, false)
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
	# round 8: the back rails were neon bars right behind the fighters. Each is
	# now eight short pieces whose glow ramps from a faint line behind the lane
	# up to a soft cyan at the far ends (merged, so still no extra draws).
	for sx in [-1.0, 1.0]:
		var ang: float = sx * 0.14
		var axv := Vector3(cos(ang), 0, -sin(ang))
		for k in 8:
			var t := -3.6 + 0.45 + 0.9 * k
			var c := Vector3(sx * 6.0, 1.05, -4.55) + axv * t
			var ge := lerpf(0.22, 1.0, smoothstep(3.0, 9.4, absf(c.x)))
			box(c, Vector3(0.92, 0.05, 0.05), glowmat(Color(0.3, 0.72, 1.0), snappedf(ge, 0.02)), Vector3(0, ang, 0), 0.02, false)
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
	# round 8: the centre strip down the bridge sat between the fighters on
	# screen; it is now a soft guide line instead of a neon bar
	var cyan := glowmat(Color(0.3, 0.72, 1.0), 1.1)
	for i in 22:
		var z := -5.6 - i * 1.5
		box(Vector3(0, -0.1, z), Vector3(3.2, 0.25, 1.4), metal, Vector3.ZERO, 0.06)
		_bx(Vector3(0, 0.04, z), Vector3(0.1, 0.04, 1.3), cyan)
		for sx in [-1.0, 1.0]:
			_bx(Vector3(sx * 1.62, 0.0, z), Vector3(0.06, 0.06, 1.42), gold)
			if i % 2 == 0:
				cyl(Vector3(sx * 1.6, 0.5, z), 0.05, 0.07, 1.0, metal, 8, Vector3.ZERO, false)
				ball(Vector3(sx * 1.6, 1.08, z), 0.1, glowmat(Color(1.0, 0.78, 0.38), 4.0), Vector3(1, 1.3, 1), 8, Vector3.ZERO, false)

# ---- castle ------------------------------------------------------------------------
func _st(mesh: Mesh, xf: Transform3D, col: Color, blocks := true) -> void:
	_vc(stone, mesh, xf, Color(col.r, col.g, col.b, 1.0 if blocks else 0.0))

func _box_mesh(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm

## A stone tower shaft as a lathe of real courses: every 0.7 m course is a
## drum with chamfered top and bottom edges, so the light catches a groove
## between courses and the shaft stops reading as a smooth blue cylinder.
## A slight batter (wider at the foot) and a little per-course wobble.
func _course_lathe(c: Vector3, rb: float, rt: float, h: float, col: Color, sides := 20) -> void:
	# courses line up with the shader's 0.7 m mortar rows (the castle sits at y 0)
	var n := ceili(h / 0.7 - 0.05)
	var ch := 0.06
	var prof: Array = []     # [radius, y]
	for i in n:
		var y0 := 0.7 * i
		var y1 := minf(h, 0.7 * (i + 1))
		var r := lerpf(rb, rt, (y0 + y1) * 0.5 / h) * (1.0 + 0.012 * sin(i * 2.7 + c.x))
		prof.append([r - ch * 0.8, y0])
		prof.append([r, y0 + ch])
		prof.append([r, y1 - ch])
		prof.append([r - ch * 0.8, y1])
	var cc := Color(col.r, col.g, col.b, 1.0)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var dm := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		for j in prof.size() - 1:
			var p0: Array = prof[j]
			var p1: Array = prof[j + 1]
			var dr: float = p1[0] - p0[0]
			var dy: float = p1[1] - p0[1]
			if absf(dy) < 0.0001:
				continue
			var nn := (dm * dy - Vector3(0, dr, 0)).normalized()
			var v00: Vector3 = c + d0 * p0[0] + Vector3(0, p0[1], 0)
			var v10: Vector3 = c + d1 * p0[0] + Vector3(0, p0[1], 0)
			var v01: Vector3 = c + d0 * p1[0] + Vector3(0, p1[1], 0)
			var v11: Vector3 = c + d1 * p1[0] + Vector3(0, p1[1], 0)
			for v in [v00, v01, v10, v10, v01, v11]:
				stone.set_color(cc)
				stone.set_uv(Vector2.ZERO)
				stone.set_uv2(Vector2.ZERO)
				stone.set_normal(nn)
				stone.add_vertex(v)

func _fortress(at: Vector3) -> void:
	var rockm := mat(Color("#1E1838"), Color("#4A3E70"), at.y - 9, at.y, 0.9)
	_place(lumpy(_cy(10.0, 2.0, 9.0, 16), 0.9, 0.35, 3), rockm, at + Vector3(0, -4.5, 0), Vector3(0, 0.3, 0), Vector3.ONE, false)
	for k in 5:
		rock(at + Vector3(rng.randf_range(-9, 9), -1.2, rng.randf_range(-3, 4)), rng.randf_range(1.0, 2.2), Color("#2A2248"), Color("#5A4C88"))
	var body := Color("#34428C")
	var trimc := Color("#46559E")   # paler dressed stone for plinths, corbels and quoins
	var roofc := Color("#6A3AC8")
	var win := glowmat(Color(1.0, 0.82, 0.45), 3.2)
	var dark := mat(Color("#14122A"))
	# keep with battlements
	_st(rbox_mesh(Vector3(13, 5, 6), 0.2), _xf(at + Vector3(0, 2.5, 0)), body)
	for k in 13:
		_st(_box_mesh(Vector3(0.6, 0.6, 0.6)), _xf(at + Vector3(-6.0 + k * 1.0, 5.3, 2.75)), body)
	# Round 4: the keep's flat wall gets structure: a battered plinth, a corbel
	# table under the battlements, a string course, and buttresses between bays
	_st(_box_mesh(Vector3(13.4, 0.7, 6.4)), _xf(at + Vector3(0, 0.35, 0)), trimc)
	_st(_box_mesh(Vector3(13.25, 0.12, 0.2)), _xf(at + Vector3(0, 3.65, 3.05)), trimc)
	for k in 26:
		_st(_box_mesh(Vector3(0.22, 0.26, 0.3)), _xf(at + Vector3(-6.25 + k * 0.5, 4.78, 3.08)), trimc)
	_st(_box_mesh(Vector3(13.3, 0.14, 0.4)), _xf(at + Vector3(0, 4.97, 3.0)), trimc)
	for x in [-6.0, -4.0, 4.0, 6.0]:
		_st(_box_mesh(Vector3(0.55, 4.0, 0.5)), _xf(at + Vector3(x, 2.0, 3.15)), body)
		_st(_box_mesh(Vector3(0.55, 0.7, 0.5)), _xf(at + Vector3(x, 4.15, 2.98), Vector3(-0.55, 0, 0)), trimc)
	box(at + Vector3(0, 5.02, 3.22), Vector3(13.1, 0.14, 0.08), gold, Vector3.ZERO, 0.02, false)
	_bx(at + Vector3(0, 0.75, 3.25), Vector3(13.4, 0.12, 0.1), gold)
	for k in 6:
		if k == 2 or k == 3:
			continue
		_arch(at + Vector3(-5.0 + k * 2.0, 2.6, 3.02), 0.42, 0.75, win)
	# the great door: arched, cyan, in a gold frame, flanked by two round turrets
	_arch(at + Vector3(0, 1.3, 3.03), 1.15, 1.3, glowmat(Color(0.35, 0.85, 1.0), 2.4))
	for sx in [-1.0, 1.0]:
		var tc := at + Vector3(sx * 1.95, 0, 3.45)
		_course_lathe(tc, 0.6, 0.52, 5.6, body, 14)
		_st(_cy(0.68, 0.56, 0.35, 14), _xf(tc + Vector3(0, 5.75, 0)), trimc)
		_st(_cy(0.0, 0.76, 1.5, 14), _xf(tc + Vector3(0, 6.65, 0)), roofc, false)
		torus(tc + Vector3(0, 5.92, 0), 0.66, 0.74, gold, Vector3.ZERO, 14)
		_bx(tc + Vector3(0, 3.6, 0.6), Vector3(0.1, 0.55, 0.06), dark)
	# towers: [x, height, radius, z]
	var towers := [[-6.2, 9.0, 1.45, 0.6], [6.2, 9.0, 1.45, 0.6], [-2.6, 11.0, 1.25, -1.2], [2.6, 11.0, 1.25, -1.2], [0.0, 12.5, 1.5, -2.2]]
	for ti in towers.size():
		var t: Array = towers[ti]
		var x: float = t[0]
		var h: float = t[1]
		var r: float = t[2]
		var z: float = t[3]
		var c := at + Vector3(x, 0, z)
		_course_lathe(c, r * 1.1, r, h, body)
		# a battered plinth at the foot
		_st(_cy(r * 1.14, r * 1.32, 1.1, 20), _xf(c + Vector3(0, 0.55, 0)), trimc)
		# corbels carrying the parapet, then the parapet itself
		var nc := 16
		for k in nc:
			var a := TAU * (k + 0.5) / nc
			var dirv := Vector3(cos(a), 0, sin(a))
			_st(_box_mesh(Vector3(0.22, 0.42, 0.22)), Transform3D(Basis(Vector3.UP, -a), c + dirv * (r * 1.08) + Vector3(0, h - 0.3, 0)), trimc)
		_st(_cy(r * 1.22, r * 1.12, 0.7, 20), _xf(c + Vector3(0, h + 0.1, 0)), body)
		_st(_cy(0.0, r * 1.35, 3.0, 20), _xf(c + Vector3(0, h + 1.95, 0)), roofc, false)
		# gold rings on the tower and at the roof edge
		for yy in [h * 0.33, h * 0.66]:
			torus(c + Vector3(0, yy, 0), r * 1.04, r * 1.12, gold, Vector3.ZERO, 22)
		torus(c + Vector3(0, h + 0.47, 0), r * 1.22, r * 1.36, gold, Vector3.ZERO, 22)
		for k in 3:
			_arch(c + Vector3(0, h * (0.42 + k * 0.17), r * 1.02 + 0.02), 0.22, 0.42, win)
		# arrow slits round the sides
		for sx in [-1.0, 1.0]:
			var a: float = PI * 0.5 + sx * 0.75
			var sp := c + Vector3(cos(a) * r * 1.03, h * 0.5, sin(a) * r * 1.03)
			_bx(sp, Vector3(0.09, 0.6, 0.06), dark, Vector3(0, -a + PI * 0.5, 0))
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
	_bx(at + Vector3(0, 0, 0.01), Vector3(w * 2.0, h * 2.0, 0.05), glow)
	cyl(at + Vector3(0, h, 0.01), w, w, 0.05, glow, 14, Vector3(PI * 0.5, 0, 0), false)
	_bx(at + Vector3(0, -0.04, -0.01), Vector3(w * 2.0 + 0.16, h * 2.0 + 0.08, 0.05), gold)
	cyl(at + Vector3(0, h, -0.01), w + 0.08, w + 0.08, 0.05, gold, 14, Vector3(PI * 0.5, 0, 0), false)
	_bx(at + Vector3(0, 0.1, 0.04), Vector3(0.04, h * 2.0 + w * 0.6, 0.03), gold)
	_bx(at + Vector3(0, -h + 0.03, 0.05), Vector3(w * 2.0 + 0.24, 0.07, 0.12), gold)
	# a deep stone reveal round the opening, so the window sits in a thick wall
	_st(_box_mesh(Vector3(w * 2.0 + 0.4, 0.16, 0.22)), _xf(at + Vector3(0, -h - 0.06, 0.02)), Color("#3E4C96"))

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

## Round 5: every crystal is a cut gem: a slightly irregular prism with a
## pointed, off-centre tip, flat-shaded so each facet catches its own light.
## Floating ones are bipyramids that spin and bob; the fx shader gives them a
## glowing core seen through the facing facets and a bright fresnel edge.
func _crystal(at: Vector3, s: float, col: Color, spin_speed: float) -> void:
	var ph := rng.randf()
	var c := Color(col.r, col.g, col.b, spin_speed * 0.5 * rng.randf_range(0.7, 1.3))
	_shard(at + Vector3(0, -0.1 * s, 0), Basis.IDENTITY, 0.33 * s, 0.25 * s, 0.75 * s, c, Vector2(at.x, at.z), Vector2(at.y, ph), 6, 0.55 * s)

## One faceted shard into the fx mesh. base = foot of the prism, b = its tilt,
## r = radius, h = prism height, tip = point height above the prism; bottom > 0
## adds a lower point (floating bipyramid). For static shards (uv2.y < 0) the
## colour's alpha carries the height fraction, 0 at the foot to 1 at the tip.
func _shard(base: Vector3, b: Basis, r: float, h: float, tip: float, col: Color, uv: Vector2, uv2: Vector2, sides := 6, bottom := 0.0) -> void:
	var stat := uv2.y < 0.0
	var tot := h + tip
	var r0: Array = []
	var r1: Array = []
	var a0 := rng.randf() * TAU
	for k in sides:
		var a := a0 + TAU * (k + rng.randf_range(-0.12, 0.12)) / sides
		var j := rng.randf_range(0.82, 1.15)
		r0.append(Vector3(cos(a) * r * j, 0.0, sin(a) * r * j))
		r1.append(Vector3(cos(a) * r * j * 0.9, h, sin(a) * r * j * 0.9))
	var apex := Vector3(rng.randf_range(-0.25, 0.25) * r, tot, rng.randf_range(-0.25, 0.25) * r)
	var low := Vector3(-apex.x * 0.6, -bottom, -apex.z * 0.6)
	# round 8: the glowing core runs up the middle of the gem, foot to tip
	var foot := base + b * Vector3(0, -bottom * 0.7, 0)
	var ax := b * Vector3(0, tot * 0.92 + bottom * 0.7, 0)
	_core0 = Color(foot.x, foot.y, foot.z, r)
	_core1 = Color(ax.x, ax.y, ax.z, 0.0)
	for k in sides:
		var k2 := (k + 1) % sides
		var a: Vector3 = r0[k]
		var bb: Vector3 = r0[k2]
		var cc: Vector3 = r1[k2]
		var dd: Vector3 = r1[k]
		# the a-cc diagonal of each side quad is not a facet edge: hide it
		_ftri(base, b, a, bb, cc, col, uv, uv2, tot, stat, 1)
		_ftri(base, b, a, cc, dd, col, uv, uv2, tot, stat, 2)
		# the tip is two facets per side, broken at a mid ridge for a sharper cut
		_ftri(base, b, dd, cc, apex, col, uv, uv2, tot, stat)
		if bottom > 0.0:
			_ftri(base, b, bb, a, low, col, uv, uv2, tot, stat)

var _core0 := Color()
var _core1 := Color()

## hide: index of the vertex whose opposite edge is not drawn as a facet edge.
func _ftri(base: Vector3, b: Basis, p0: Vector3, p1: Vector3, p2: Vector3, col: Color, uv: Vector2, uv2: Vector2, tot: float, stat: bool, hide := -1) -> void:
	var bc: Array = [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1)]
	if hide >= 0:
		for i in 3:
			var c: Color = bc[i]
			c[hide] = 1.0
			bc[i] = c
	var n := (p2 - p0).cross(p1 - p0)
	var mid := (p0 + p1 + p2) / 3.0
	if n.dot(Vector3(mid.x, 0.0, mid.z)) < 0.0:
		var t := p1
		p1 = p2
		p2 = t
		var tb: Color = bc[1]
		bc[1] = bc[2]
		bc[2] = tb
		n = -n
	var wn := (b * n).normalized()
	var pts := [p0, p1, p2]
	for vi in 3:
		var p: Vector3 = pts[vi]
		var cc := col
		if stat:
			cc.a = clampf(p.y / tot, 0.0, 1.0)
		fx.set_custom(0, _core0)
		fx.set_custom(1, _core1)
		fx.set_custom(2, bc[vi])
		fx.set_color(cc)
		fx.set_uv(uv)
		fx.set_uv2(uv2)
		fx.set_normal(wn)
		fx.add_vertex(base + b * p)

## A cluster of big crystals on the deck rim (round 5: cut, faceted shards
## with a glowing core instead of smooth dark cylinders).
func _cluster(at: Vector3, sx: float) -> void:
	var cols := [Color(0.42, 0.32, 1.0), Color(0.3, 0.55, 1.0), Color(0.55, 0.3, 0.95), Color(0.35, 0.8, 1.0)]
	for k in 9:
		var big := k < 5
		var h := rng.randf_range(0.55, 1.05) if big else rng.randf_range(0.18, 0.4)
		var r := rng.randf_range(0.13, 0.2) if big else rng.randf_range(0.06, 0.1)
		var tilt := Vector3(rng.randf_range(-0.35, 0.3), rng.randf_range(0, TAU), rng.randf_range(-0.35, 0.35) + sx * 0.2)
		var o := Vector3(rng.randf_range(-0.65, 0.65), 0, rng.randf_range(-0.4, 0.4))
		_shard(at + o, Basis.from_euler(tilt), r, h, h * rng.randf_range(0.3, 0.45), cols[k % cols.size()], Vector2(at.x, at.z), Vector2(at.y, -1.0 - rng.randf()), 6)
	_crystal(at + Vector3(-sx * 0.3, 1.0, -0.2), 0.3, Color(0.5, 0.85, 1.0), 0.0)
