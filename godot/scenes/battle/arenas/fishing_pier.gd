# Fishing Pier: a weathered plank deck over the sea at a low golden sunset.
# Art pass (Nov 29, review fixes): the deck is real planks over dark water with
# nails, salt and gull mess; thick barnacled pilings frame the front corners;
# the sun sits low on the right with a glint path on the water; a cliff line
# and a lit harbour town sit behind; the bait shack has shiplap, a tin roof, a
# BAIT sign, buoys and a net; the lighthouse has a gallery and a turning beam.
extends ArenaKit

const DECK_SH := preload("res://shaders/arenas/fishing_pier_deck.gdshader")
const WATER_SH := preload("res://shaders/arenas/fishing_pier_water.gdshader")
const FLOAT_SH := preload("res://shaders/arenas/fishing_pier_float.gdshader")
const BEAM_SH := preload("res://shaders/arenas/fishing_pier_beam.gdshader")
const FAR_SH := preload("res://shaders/arenas/fishing_pier_far.gdshader")
const SUN := Vector3(0.52, 0.035, -0.86)
const WY := -0.6   # sea level (round 5: a little lower, so the pilings show their wet line and slime)

func theme() -> Dictionary:
	return {
		"contact": 0.0,  # deck props sit on planks over water; keeps the pier on its 33-draw budget
		"exposure": 0.95,
		"fog_amt": 0.6, "fog_begin": 18.0, "fog_end": 95.0, "fog_sky": 0.08,
		"grime_col": Color(0.24, 0.25, 0.18),
		"grime": 0.75,
		"stage": {"c": Vector3(0, 0, -0.3), "r": Vector2(7.0, 18.0), "dark": 0.35, "tint": Color(0.8, 0.62, 0.78)},
		"contrast": 1.14, "sat": 1.1,
		"sky": {"zenith": Color("#4A3698"), "horizon": Color("#FF9E58"), "below": Color("#D88A6A"), "sun_dir": SUN,
			"sun_col": Color(1.0, 0.72, 0.4), "sun_size": 0.9993, "halo": 1.2, "clouds": 0.42, "cloud_col": Color("#FFA8A0"), "cloud_shade": Color("#6E3E78")},
		"amb": Color("#B8A6D8"), "amb_e": 0.3,
		"sun": Color(1.0, 0.74, 0.46), "sun_e": 2.4, "sun_rot": Vector3(-24, 122, 0),
		"fill": Color("#8FA8FF"), "fill_e": 0.55, "fill_rot": Vector3(-20, -30, 0),
		"rim": Color(1.0, 0.78, 0.5), "rim_e": 2.4, "rim_rot": Vector3(-20, 150, 0),
		"fog": Color("#EE9C84"),
		"ground": {"pattern": 1, "hill": 0.0, "c1": Color("#3A2A20"), "c2": Color("#3A2A20"), "c3": Color("#1A1410"),
			"island": Vector2(0.5, 0.5), "island_c": Vector2(0.0, 0.0), "island_sink": 4.0},
		"water": {"y": WY},
		"motes": [{"amount": 24, "col": Color(1.0, 0.85, 0.6), "energy": 2.2, "size": 0.035, "box": Vector3(14, 1.5, 8), "pos": Vector3(0, 1.2, -6), "turb_max": 0.03}],
	}

var floats := SurfaceTool.new()
var foam_pts := PackedVector4Array()
var dirt_pts := PackedVector4Array()   # grime rings on the deck round prop feet
var deck_mat: ShaderMaterial

func dress() -> void:
	# the kit floor is not used: the deck is real planks over the sea
	for c in get_children():
		if c is MeshInstance3D and c.material_override == ground_mat:
			c.visible = false
	_sea()
	floats.begin(Mesh.PRIMITIVE_TRIANGLES)
	_deck()
	_front_edge()
	_back_rail()
	_hut(Vector3(-1.0, 0, -15.6))
	_deck_props()
	_boat(Vector3(8.9, WY, -11.6), 0.35)
	_rowboat(Vector3(-8.2, WY, -8.4), 0.9)
	for p in [Vector3(-5.6, WY, -11.5), Vector3(4.6, WY, -14.0), Vector3(12.5, WY, -6.2)]:
		_buoy(p)
	var fm := MeshInstance3D.new()
	fm.mesh = floats.commit()
	var fsm := ShaderMaterial.new()
	fsm.shader = FLOAT_SH
	_stage(fsm, true)
	fsm.set_shader_parameter("water_y", WY)
	fm.material_override = fsm
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fm.set_meta("keep", true)
	add_child(fm)
	# round 5: the whole backdrop goes into one hand-lit, hazed mesh
	var n0 := get_child_count()
	_lighthouse(Vector3(-22.0, 0, -55.0))
	_town()
	_absorb(n0)
	_ridges()
	_far_commit()
	deck_mat.set_shader_parameter("dirt_pts", dirt_pts)
	deck_mat.set_shader_parameter("dirt_count", mini(dirt_pts.size(), 24))
	water_mat.set_shader_parameter("foam_pts", foam_pts)
	water_mat.set_shader_parameter("foam_count", mini(foam_pts.size(), 16))

# ---- sea -----------------------------------------------------------------------
func _sea() -> void:
	water_mat.shader = WATER_SH
	water_mat.set_shader_parameter("noise_tex", noise_tex)
	water_mat.set_shader_parameter("deep", Color("#1A2A52"))
	water_mat.set_shader_parameter("shallow", Color("#2A5A72"))
	water_mat.set_shader_parameter("sky", Color("#F0A080"))
	water_mat.set_shader_parameter("sun_dir", SUN)
	water_mat.set_shader_parameter("sun_col", Color(1.0, 0.7, 0.4))
	water_mat.set_shader_parameter("glint", 7.0)

## A ring of trodden grime and damp on the deck round a prop's foot.
func _dirt(x: float, z: float, r: float, amt := 1.0) -> void:
	if dirt_pts.size() < 24:
		dirt_pts.append(Vector4(x, z, r, amt))

func _foam(x: float, z: float, r: float, w := 0.5) -> void:
	if foam_pts.size() < 16:
		foam_pts.append(Vector4(x, z, r, w))

# ---- vertex-coloured mesh helpers ------------------------------------------------
func _vc(st: SurfaceTool, mesh: Mesh, xf: Transform3D, col: Color, uv := Vector2.ZERO, uv2 := Vector2.ZERO) -> void:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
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
		st.set_uv(uv)
		st.set_uv2(uv2)
		st.set_normal((nb * n[i]).normalized())
		st.add_vertex(xf * v[i])

func _sph(r: float, seg := 12, hemi := false) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 if not hemi else r
	s.radial_segments = seg
	s.rings = max(4, seg / 2)
	s.is_hemisphere = hemi
	return s

func _cy(rt: float, rb: float, h: float, seg := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

func _xf(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(scl), pos)

# ---- deck ------------------------------------------------------------------------
## One board: a chamfered profile extruded along its length, cupped and twisted
## a little. Built in a local frame (x along the board from 0, z across it) and
## placed by xf, so boards can run along x or toward the camera along z.
## kind goes to UV2.y: 0 board along x, 0.3 board along z (the shader picks the
## joist axis for the nails from it).
func _plank(st: SurfaceTool, xf: Transform3D, ln: float, w: float, tint: Color, id: float, yo: float, twist: float, bow: float, kind := 0.0) -> void:
	var t := 0.08
	var ch := 0.006   # the bevel and the seam are drawn by the shader (anti-aliased)
	var prof := [Vector2(-w * 0.5, -t), Vector2(-w * 0.5, -ch), Vector2(-w * 0.5 + ch, 0.0), Vector2(w * 0.5 - ch, 0.0), Vector2(w * 0.5, -ch), Vector2(w * 0.5, -t)]
	var pu := [0.0, 0.0, 0.0, 1.0, 1.0, 1.0]
	var fnrm := [Vector3(0, 0, -1), Vector3(0, 0.7, -0.7), Vector3.UP, Vector3(0, 0.7, 0.7), Vector3(0, 0, 1)]
	var segs: int = maxi(2, ceili(ln / 0.7))
	var col := Color(tint.r, tint.g, tint.b, id)
	var rows: Array = []
	for i in segs + 1:
		var u := ln * float(i) / segs
		var a := twist * (u / ln - 0.5)
		var y := yo + bow * sin(PI * u / ln)
		var row: Array = []
		for p: Vector2 in prof:
			var q := Vector2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a))
			row.append(xf * Vector3(u, q.y + y, q.x))
		rows.append(row)
	for i in segs:
		var u0 := ln * float(i) / segs
		var u1 := ln * float(i + 1) / segs
		for k in 5:
			var a0: Vector3 = rows[i][k]
			var a1: Vector3 = rows[i][k + 1]
			var b0: Vector3 = rows[i + 1][k]
			var b1: Vector3 = rows[i + 1][k + 1]
			var nn: Vector3 = xf.basis * fnrm[k]
			for e in [[a0, u0, pu[k]], [b0, u1, pu[k]], [b1, u1, pu[k + 1]], [a0, u0, pu[k]], [b1, u1, pu[k + 1]], [a1, u0, pu[k + 1]]]:
				st.set_color(col)
				st.set_uv(Vector2(e[1], e[2]))
				st.set_uv2(Vector2(ln, kind))
				st.set_normal(nn)
				st.add_vertex(e[0])
	# end caps (end grain shows along the front fascia)
	for side in 2:
		var row: Array = rows[0] if side == 0 else rows[segs]
		var uu := 0.0 if side == 0 else ln
		var nn: Vector3 = xf.basis * (Vector3(-1, 0, 0) if side == 0 else Vector3(1, 0, 0))
		for k in range(1, 5):
			for e in [row[0], row[k], row[k + 1]]:
				st.set_color(col)
				st.set_uv(Vector2(uu, 0.5))
				st.set_uv2(Vector2(ln, kind))
				st.set_normal(nn)
				st.add_vertex(e)

func _board_tint() -> Color:
	var pal := [Color("#8A6A4E"), Color("#957456"), Color("#7C6450"), Color("#9E8064"), Color("#8A7E70"), Color("#928272")]
	var c: Color = pal[rng.randi() % pal.size()]
	if rng.randf() < 0.05:
		c = Color("#A87448")  # a newer replacement board
	return c * rng.randf_range(0.94, 1.05)

const PLANK_W := 0.3
const PLANK_GAP := 0.012

## Boards along x across a rectangle (x0..x1, z0..z1), staggered joints.
func _boards(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, lmin := 1.8, lmax := 4.2) -> void:
	var w := PLANK_W
	var z := z0 + w * 0.5
	while z < z1:
		var x := x0 - rng.randf() * lmin
		while x < x1:
			var ln := rng.randf_range(lmin, lmax)
			var a := maxf(x, x0)
			var b := minf(x + ln, x1)
			if b - a > 0.3:
				var xf := Transform3D(Basis.IDENTITY, Vector3(a + PLANK_GAP * 0.5, 0, z))
				_plank(st, xf, b - a - PLANK_GAP, w, _board_tint(), rng.randf(), rng.randf_range(0.002, 0.006), deg_to_rad(rng.randf_range(-0.6, 0.6)), rng.randf_range(-0.004, 0.008), 0.0)
			x += ln
		z += w + PLANK_GAP

func _deck() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Round 4: every board runs across the screen (along x), on the main deck,
	# the narrow pier and the landing alike, so the deck reads as one surface
	# with no change of direction behind the fighters, and the nearest boards
	# show their grain broadside instead of stretched down their length.
	_boards(st, -13.0, 13.0, -5.75, 3.36, 3.6, 6.4)
	# the narrow pier out to the shack, and the shack's landing
	_boards(st, -2.8, 0.8, -14.0, -5.75, 3.6, 3.6)
	_boards(st, -4.4, 2.4, -17.6, -14.0, 3.4, 3.4)
	# the dark gap under every board
	for r in [[Vector2(-13.0, -5.8), Vector2(13.0, 3.3)], [Vector2(-2.8, -14.1), Vector2(0.8, -5.7)], [Vector2(-4.4, -17.7), Vector2(2.4, -14.0)]]:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var q := [Vector3(a.x, -0.07, a.y), Vector3(b.x, -0.07, a.y), Vector3(b.x, -0.07, b.y), Vector3(a.x, -0.07, b.y)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(0, 0, 0, 0))
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2(1.0, 1.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(q[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = DECK_SH
	m.set_shader_parameter("noise_tex", noise_tex)
	m.set_shader_parameter("plank_w", PLANK_W)
	_stage(m)
	deck_mat = m
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	add_child(mi)
	# stringers and pilings under the narrow pier
	var dark := mat(Color("#2A2620"), Color("#4A3E32"), -0.5, 0.0, 0.9)
	for sx in [-2.75, 0.75]:
		box(Vector3(sx, -0.2, -10.0), Vector3(0.14, 0.26, 8.6), dark, Vector3.ZERO, 0.03)
		for i in 4:
			_piling(Vector3(sx, 0, -6.8 - i * 2.3), 0.2, 0.75 if i % 2 == 0 else -0.04, 0, Vector2(-9, -9), 12)

## Round 5: pilings, cross-beams and the rim board are built into the floats
## mesh (fishing_pier_float.gdshader picks the surface from COLOR.a): one draw
## for every timber under the deck, and none of it casts a shadow.
func _fv(p: Vector3, n: Vector3, c: Color, uv: Vector2) -> void:
	floats.set_color(c)
	floats.set_uv(uv)
	floats.set_uv2(Vector2.ZERO)
	floats.set_normal(n)
	floats.add_vertex(p)

## One triangle, wound so its front faces along nh (Godot fronts are clockwise).
func _ftri(a: Array, b: Array, c: Array, nh: Vector3) -> void:
	if ((b[0] as Vector3) - (a[0] as Vector3)).cross((c[0] as Vector3) - (a[0] as Vector3)).dot(nh) > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		_fv(v[0], v[1], v[2], v[3])

## A rows x cols grid of [pos, normal, colour, uv] (row-major, open) as quads.
func _fgrid(G: Array, rows: int, cols: int) -> void:
	for i in rows - 1:
		for j in cols - 1:
			var a: Array = G[i * cols + j]
			var b: Array = G[i * cols + j + 1]
			var c: Array = G[(i + 1) * cols + j]
			var d: Array = G[(i + 1) * cols + j + 1]
			var nh: Vector3 = (a[1] as Vector3) + (d[1] as Vector3)
			_ftri(a, b, c, nh)
			_ftri(b, d, c, nh)

## A round, slightly out-of-true piling from below the sea up to top_y: grain
## ridges and a couple of deep checks in the geometry, a weathered end-grain
## top, barnacle clusters round the waterline and an optional rope-worn band.
func _piling(at: Vector3, r: float, top_y: float, barn := 8, rope := Vector2(-9.0, -9.0), sides := 16) -> void:
	var ys: Array[float] = [WY - 0.9, WY - 0.1, WY, WY + 0.08, WY + 0.18, WY + 0.3, WY + 0.45]
	var y := WY + 0.68
	while y < top_y - 0.05:
		ys.append(y)
		y += 0.3
	ys.append(top_y - 0.03)
	ys.append(top_y)
	var seed := rng.randf() * 10.0
	var tone := rng.randf()
	var checks := []
	for k in 2:
		checks.append([rng.randf() * TAU, rng.randf_range(WY - 0.2, top_y - 0.5), rng.randf_range(0.4, 1.4)])
	var rows := ys.size()
	var cols := sides + 1
	var P := []
	for i in rows:
		var yy: float = ys[i]
		for j in cols:
			var a := TAU * j / sides
			var ridge := pow(absf(sin(a * 6.0 + 0.4 * sin(yy * 1.3 + seed) + seed)), 0.5) * 0.7 + 0.3 * pow(absf(sin(a * 15.0 + seed * 2.0)), 0.5)
			var rr := r * (1.0 + 0.035 * sin(3.0 * a + seed) + 0.02 * sin(5.0 * a + seed * 1.7)) * (1.0 + 0.035 * (ridge - 0.6))
			var ck := 0.0
			for c in checks:
				var da := absf(wrapf(a - float(c[0]), -PI, PI))
				ck = maxf(ck, exp(-pow(da / 0.05, 2.0)) * smoothstep(0.15, 0.0, absf(yy - float(c[1])) - float(c[2]) * 0.5))
			rr *= 1.0 - 0.09 * ck
			if yy > top_y - 0.05:
				rr *= 0.95
			var rw := smoothstep(rope.x - 0.05, rope.x + 0.04, yy) * (1.0 - smoothstep(rope.y - 0.04, rope.y + 0.05, yy))
			P.append([at + Vector3(cos(a) * rr, yy, sin(a) * rr), Vector3(cos(a), 0, sin(a)), Color(ridge * (1.0 - ck), rw, tone, 0.0), Vector2(a * r, yy)])
	# smooth normals from the grid itself
	for i in rows:
		for j in cols:
			var jl := j - 1 if j > 0 else sides - 1
			var jr := j + 1 if j < sides else 1
			var ta: Vector3 = (P[i * cols + jr][0] as Vector3) - (P[i * cols + jl][0] as Vector3)
			var ty: Vector3 = (P[mini(i + 1, rows - 1) * cols + j][0] as Vector3) - (P[maxi(i - 1, 0) * cols + j][0] as Vector3)
			var n := ta.cross(ty).normalized()
			if n.dot(P[i * cols + j][1]) < 0.0:
				n = -n
			P[i * cols + j][1] = n
	_fgrid(P, rows, cols)
	# end-grain top, gently domed
	if top_y > WY:
		var ctr := [at + Vector3(0, top_y + 0.012, 0), Vector3.UP, Color(0, 0, 0, 0.125), Vector2.ZERO]
		for j in sides:
			var p0: Vector3 = P[(rows - 1) * cols + j][0]
			var p1: Vector3 = P[(rows - 1) * cols + j + 1][0]
			_ftri(ctr, [p0, Vector3.UP, Color(0, 0, 0, 0.125), Vector2(p0.x - at.x, p0.z - at.z)], [p1, Vector3.UP, Color(0, 0, 0, 0.125), Vector2(p1.x - at.x, p1.z - at.z)], Vector3.UP)
	# barnacle clusters round the waterline, mostly on the side the camera sees
	for cl in barn / 3:
		var a0 := PI * 0.5 + rng.randf_range(-1.5, 1.5)
		var y0 := WY + rng.randf_range(-0.02, 0.24)
		for k in rng.randi_range(5, 11):
			var a := a0 + rng.randf_range(-0.35, 0.35)
			var yy := y0 + rng.randf_range(-0.09, 0.09)
			var n := Vector3(cos(a), 0, sin(a))
			_barnacle(at + n * r * 0.98 + Vector3(0, yy, 0), n, rng.randf_range(0.016, 0.034) * (1.0 + r))
	if at.z > 0.0:
		_foam(at.x, at.z, r, 0.12)

## A barnacle: a squat chalky cone with a sunken opening (kind 0.25).
func _barnacle(c: Vector3, n: Vector3, s: float) -> void:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1)
	var sides := 6
	var prof := [[1.0, -0.15, 1.0], [0.5, 0.58, 0.45], [0.0, 0.4, 0.0]]
	var G := []
	for pr in prof:
		for j in sides + 1:
			var a := TAU * j / sides
			var rad: Vector3 = t1 * cos(a) + t2 * sin(a)
			var nn: Vector3 = (rad * (1.0 - float(pr[2]) * 0.0 + 0.6) + n).normalized() if pr[0] > 0.0 else n
			G.append([c + rad * float(pr[0]) * s + n * float(pr[1]) * s, nn, Color(0, 0, 0, 0.25), Vector2(float(pr[2]), 0.0)])
	_fgrid(G, prof.size(), sides + 1)

## A squared timber from a to b: w along up, d across; flat faces, end grain caps.
func _beam(a: Vector3, b: Vector3, w: float, d: float, up: Vector3, tone := 0.5) -> void:
	var ax := (b - a).normalized()
	var v1 := (up - ax * up.dot(ax)).normalized()
	var v2 := ax.cross(v1).normalized()
	var L := a.distance_to(b)
	var hw := v1 * w * 0.5
	var hd := v2 * d * 0.5
	var faces := [[hw, hd, v1, d], [-hw, -hd, -v1, d], [hd, -hw, v2, w], [-hd, hw, -v2, w]]
	for f in faces:
		var o: Vector3 = f[0]
		var e: Vector3 = f[1]
		var nn: Vector3 = f[2]
		var sz: float = f[3]
		var col := Color(0.85, 0.0, tone, 0.0)
		var p00 := [a + o - e, nn, col, Vector2(0, 0)]
		var p01 := [a + o + e, nn, col, Vector2(sz, 0)]
		var p10 := [b + o - e, nn, col, Vector2(0, L)]
		var p11 := [b + o + e, nn, col, Vector2(sz, L)]
		_ftri(p00, p01, p10, nn)
		_ftri(p01, p11, p10, nn)
	for end in [[a, -ax], [b, ax]]:
		var c: Vector3 = end[0]
		var nn: Vector3 = end[1]
		var q := []
		for k in [[1, 1], [1, -1], [-1, -1], [-1, 1]]:
			var off: Vector3 = hw * k[0] + hd * k[1]
			q.append([c + off, nn, Color(0, 0, 0, 0.125), Vector2(off.dot(v1), off.dot(v2))])
		_ftri(q[0], q[1], q[2], nn)
		_ftri(q[0], q[2], q[3], nn)

# ---- front edge, pilings and corner framing --------------------------------------------
## Round 5: the flat fascia and black band are gone. Plank ends sit on a rim
## board, a heavy bearer runs behind the pilings in the shade under the deck,
## X-braces drop from the deck edge into the sea between the pilings, and a
## second row of pilings stands in the dark behind.
func _front_edge() -> void:
	_beam(Vector3(-13.0, -0.175, 3.41), Vector3(13.0, -0.175, 3.41), 0.2, 0.06, Vector3.UP, 0.7)
	_beam(Vector3(-13.0, -0.37, 3.2), Vector3(13.0, -0.37, 3.2), 0.18, 0.14, Vector3.UP, 0.35)
	var xs := [-8.4, -6.2, -3.95, -1.3, 1.3, 3.95, 6.2, 8.4]
	for x in [-8.4, -6.2, -1.3, 1.3, 6.2, 8.4]:
		_piling(Vector3(x, 0, 3.5), 0.26, -0.05, 9, Vector2(-9, -9), 18)
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var zb := 3.79
		_beam(Vector3(x0 + 0.18, -0.26, zb), Vector3(x1 - 0.18, 2.0 * WY + 0.3, zb), 0.12, 0.06, Vector3(0, 0, 1).cross(Vector3(x1 - x0, 2.0 * WY + 0.56, 0).normalized()), 0.3 + 0.1 * i)
		_beam(Vector3(x1 - 0.18, -0.26, zb + 0.07), Vector3(x0 + 0.18, 2.0 * WY + 0.3, zb + 0.06), 0.12, 0.06, Vector3(0, 0, 1).cross(Vector3(x0 - x1, 2.0 * WY + 0.56, 0).normalized()), 0.6 - 0.05 * i)
	# second row in the shade under the deck, and the dark beyond it
	for x in [-9.6, -7.3, -5.0, -2.6, 0.0, 2.6, 5.0, 7.3, 9.6]:
		_piling(Vector3(x, 0, 2.72), 0.22, -0.08, 0, Vector2(-9, -9), 8)
	var vq := [[Vector3(-13, -0.08, 2.35), Vector2(0, 0)], [Vector3(13, -0.08, 2.35), Vector2(0, 0)], [Vector3(13, WY - 0.05, 2.35), Vector2(0, 1)], [Vector3(-13, WY - 0.05, 2.35), Vector2(0, 1)]]
	var vc := Color(0, 0, 0, 0.375)
	_ftri([vq[0][0], Vector3.BACK, vc, vq[0][1]], [vq[1][0], Vector3.BACK, vc, vq[1][1]], [vq[2][0], Vector3.BACK, vc, vq[2][1]], Vector3.BACK)
	_ftri([vq[0][0], Vector3.BACK, vc, vq[0][1]], [vq[2][0], Vector3.BACK, vc, vq[2][1]], [vq[3][0], Vector3.BACK, vc, vq[3][1]], Vector3.BACK)
	# the two framing pilings at the bottom corners, rope-wrapped, weedy
	var kelp := mat(Color("#2E5A1A"), Color("#7A9A36"), WY - 0.05, WY + 0.35, 0.4)
	for sx in [-1.0, 1.0]:
		var p := Vector3(sx * 3.95, 0, 3.6)
		_piling(p, 0.36, 0.5, 21, Vector2(0.06, 0.36) if sx < 0 else Vector2(0.18, 0.3), 24)
		for k in 7:
			var a := PI * 0.5 + rng.randf_range(-1.6, 1.6)
			var o := Vector3(cos(a) * 0.37, WY + rng.randf_range(0.0, 0.22), sin(a) * 0.37)
			_place(lumpy(_sphere(0.1, 8), 0.035, 9.0, k % 4), kelp, p + o, Vector3(0, -a, 0), Vector3(0.3, 1.5, 0.9), false)
		if sx < 0:
			var rope := mat(Color("#8A7050"), Color("#D8C49A"), -0.2, 0.6, 0.95)
			for k in 3:
				torus(p + Vector3(0, 0.12 + k * 0.085, 0), 0.35, 0.42, rope, Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08)), 18)
			tube(p, [Vector3(0.3, 0.2, -0.2), Vector3(0.7, 0.04, -0.5), Vector3(1.1, 0.03, -0.45), Vector3(1.35, 0.04, -0.7)], [0.035, 0.035, 0.032, 0.025], rope, 6)
			for k in 4:
				cyl(p + Vector3(1.35 + rng.randf_range(-0.05, 0.05), 0.03, -0.72 + rng.randf_range(-0.05, 0.05)), 0.004, 0.008, 0.14, rope, 4, Vector3(PI * 0.5, rng.randf() * TAU, 0), false)
		else:
			_gull(p + Vector3(0.0, 0.52, 0.0), -2.2)

# ---- back rail -------------------------------------------------------------------
func _back_rail() -> void:
	var rope := mat(Color("#A88A60"), Color("#E0C8A0"), 0.2, 1.4, 0.95)
	var xs := [-12.4, -9.6, -6.8, -4.0, 2.0, 4.8, 7.6, 10.4, 13.2]
	for x: float in xs:
		_piling(Vector3(x, 0, -5.85), 0.2, 1.1, 0, Vector2(0.55, 1.06), 10)
		_dirt(x, -5.7, 0.35, 0.7)
	for i in xs.size() - 1:
		var a: float = xs[i]
		var b: float = xs[i + 1]
		if b - a > 4.0:
			continue
		for y in [0.62, 1.0]:
			tube(Vector3(a, y, -5.85), [Vector3.ZERO, Vector3((b - a) * 0.5, -0.16, 0.02), Vector3(b - a, 0, 0)], [0.035, 0.035, 0.035], rope, 5)
	_gull(Vector3(7.6, 1.14, -5.85), 0.6)

# ---- props on the deck -----------------------------------------------------------
func _deck_props() -> void:
	_tackle_box(Vector3(-3.0, 0, 2.85), 0.3)
	_fish_bucket(Vector3(-2.15, 0, 3.0))
	for p in [[Vector3(6.3, 0, -3.7), 0.2], [Vector3(7.7, 0, -3.3), -0.15], [Vector3(7.0, 0.62, -3.5), 0.05]]:
		_trap(p[0], p[1])
	_float_ball(Vector3(8.5, 0, -2.4), Color("#F06A2A"))
	_float_ball(Vector3(5.6, 0, -4.4), Color("#F4E040"))
	barrel(Vector3(-6.6, 0, -3.9), 1.0, Color("#6E5034"), Color("#3A3A40"))
	barrel(Vector3(-7.5, 0, -3.2), 0.9, Color("#7E5A3A"), Color("#3A3A40"))
	crate(Vector3(-5.6, 0, -4.6), 0.75, Color("#8E6A46"), 0.3)
	rope_coil(Vector3(4.9, 0, -2.4), 0.9, Color("#C8A878"))
	net_pile(Vector3(-8.6, 0, -2.0), 0.9)
	_rod(Vector3(-4.0, 0, -5.6))
	_rod(Vector3(2.0, 0, -5.6))
	# trodden grime, fish scales and damp round everything that stands on the boards
	for d in [[-3.0, 2.85, 0.6, 0.9], [-2.15, 3.0, 0.45, 1.0], [7.0, -3.5, 1.4, 0.9], [8.5, -2.4, 0.4, 0.7], [5.6, -4.4, 0.4, 0.7],
			[-7.0, -3.6, 1.3, 1.0], [-5.6, -4.6, 0.7, 0.8], [4.9, -2.4, 0.7, 0.8], [-8.6, -2.0, 1.0, 0.9], [-4.0, -5.5, 0.5, 0.6], [2.0, -5.5, 0.5, 0.6]]:
		_dirt(d[0], d[1], d[2], d[3])
	litter({"count": 10, "rect": Rect2(-9.0, -4.8, 18, 7.0), "kinds": ["shell"], "cols": [Color("#E8DCC8"), Color("#D8C0A8")], "skip": func(x, z): return absf(z - 0.1) < 1.6 and absf(x) < 5.0})

func _tackle_box(at: Vector3, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	var green := mat(Color("#2E6A4A"), Color("#4A9A6A"), at.y, at.y + 0.3, 0.45)
	box(at + Vector3(0, 0.12, 0), Vector3(0.62, 0.24, 0.34), green, Vector3(0, ry, 0), 0.03)
	# open lid tipped back, with a tray of bright lures
	box(at + b * Vector3(0, 0.3, -0.2), Vector3(0.62, 0.04, 0.32), green, Vector3(-1.2, ry, 0), 0.02)
	box(at + Vector3(0, 0.235, 0), Vector3(0.56, 0.02, 0.28), mat(Color("#D8D2C0")), Vector3(0, ry, 0), 0.01)
	var lures := [Color("#FF4A3A"), Color("#FFD23A"), Color("#3AB0FF"), Color("#FF7AC8"), Color("#7AFF6A")]
	for k in 7:
		var lc: Color = lures[k % lures.size()]
		var o := b * Vector3(-0.22 + k * 0.075, 0.26, rng.randf_range(-0.08, 0.08))
		ball(at + o, 0.025, mat(lc, lc.lightened(0.3), 0, 1, 0.3), Vector3(1.6, 0.8, 0.8), 6, Vector3(0, ry + rng.randf_range(-0.5, 0.5), 0), false)
	torus(at + Vector3(0, 0.24, 0), 0.07, 0.09, mat(Color("#2A2A2A")), Vector3(PI * 0.5, ry, 0), 10)

func _fish_bucket(at: Vector3) -> void:
	var metal := mat(Color("#7A8088"), Color("#B8C0C8"), at.y, at.y + 0.5, 0.35)
	cyl(at + Vector3(0, 0.22, 0), 0.24, 0.19, 0.44, metal, 16)
	torus(at + Vector3(0, 0.44, 0), 0.22, 0.26, metal, Vector3.ZERO, 16)
	var fish := mat(Color("#5A7088"), Color("#D8E0E8"), at.y + 0.3, at.y + 0.7, 0.25)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var tilt := Vector3(rng.randf_range(-0.4, 0.4), a, 1.0 + rng.randf_range(-0.2, 0.3))
		var o := Vector3(cos(a) * 0.08, 0.5, sin(a) * 0.08)
		ball(at + o, 0.06, fish, Vector3(1.0, 2.6, 0.55), 8, tilt, false)
		var tb := Basis.from_euler(tilt)
		cyl(at + o + tb * Vector3(0, 0.19, 0), 0.07, 0.0, 0.08, fish, 4, tilt, false)

func _trap(at: Vector3, ry: float) -> void:
	var lath := mat(Color("#7A6A54"), Color("#B8A688"), at.y, at.y + 0.6, 0.9)
	var b := Basis(Vector3.UP, ry)
	box(at + Vector3(0, 0.03, 0), Vector3(1.05, 0.05, 0.62), lath, Vector3(0, ry, 0), 0.01)
	for k in 3:
		var o := b * Vector3(-0.48 + k * 0.48, 0.05, 0)
		var t := TorusMesh.new()
		t.inner_radius = 0.28
		t.outer_radius = 0.31
		t.rings = 14
		t.ring_segments = 4
		_place(t, lath, at + o, Vector3(0, ry + PI * 0.5, PI * 0.5))
	for k in 7:
		var a := PI * (k + 0.5) / 7.0
		box(at + b * Vector3(0, 0.05 + sin(a) * 0.3, cos(a) * 0.3), Vector3(1.04, 0.025, 0.05), lath, Vector3(-a + PI * 0.5, ry, 0), 0.008)
	box(at + Vector3(0, 0.03, 0), Vector3(0.9, 0.12, 0.5), mat(Color("#1E2A26"), Color("#2E4038")), Vector3(0, ry, 0), 0.02, false)

func _float_ball(at: Vector3, col: Color) -> void:
	ball(at + Vector3(0, 0.2, 0), 0.2, mat(col.darkened(0.2), col.lightened(0.1), at.y, at.y + 0.4, 0.35), Vector3(1, 0.9, 1), 12)
	torus(at + Vector3(0, 0.2, 0), 0.19, 0.22, mat(Color("#E8E2D0")), Vector3(PI * 0.5, rng.randf(), 0), 12)

func _rod(at: Vector3) -> void:
	cyl(at + Vector3(0.45, 1.25, 0.15), 0.012, 0.035, 2.7, mat(Color("#2A2420"), Color("#C9A877"), 0, 3, 0.35), 6, Vector3(0.12, 0, -0.35))
	cyl(at + Vector3(0.05, 0.25, 0.04), 0.05, 0.05, 0.1, mat(Color("#C8C8D0"), Color("#FFFFFF"), 0, 1, 0.25), 10, Vector3(0, 0, PI * 0.5))

func _gull(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var white := mat(Color("#D8D8D8"), Color("#FFFFFF"), at.y, at.y + 0.35, 0.6)
	var grey := mat(Color("#7A8290"), Color("#9AA2AE"), at.y, at.y + 0.35, 0.6)
	ball(at + b * Vector3(0, 0.15, 0), 0.12, white, Vector3(1.7, 0.95, 1.0), 10, Vector3(0, yaw, -0.15))
	ball(at + b * Vector3(0.17, 0.3, 0), 0.07, white, Vector3.ONE, 10)
	cyl(at + b * Vector3(0.27, 0.29, 0), 0.0, 0.025, 0.1, mat(Color("#F0B030")), 5, Vector3(0, yaw, -PI * 0.5), false)
	for sz in [-1.0, 1.0]:
		ball(at + b * Vector3(-0.04, 0.2, sz * 0.09), 0.1, grey, Vector3(2.0, 0.35, 0.6), 8, Vector3(0, yaw, -0.25))
	cyl(at + b * Vector3(-0.24, 0.2, 0), 0.0, 0.06, 0.14, mat(Color("#2A2A30")), 4, Vector3(0, yaw, PI * 0.5 + 0.2), false)
	for sz in [-1.0, 1.0]:
		cyl(at + b * Vector3(0.0, 0.03, sz * 0.04), 0.01, 0.01, 0.08, mat(Color("#E8A040")), 4, Vector3.ZERO, false)
	for sz in [-1.0, 1.0]:
		ball(at + b * Vector3(0.21, 0.32, sz * 0.045), 0.012, mat(Color("#101010")), Vector3.ONE, 4, Vector3.ZERO, false)

# ---- bait shack ------------------------------------------------------------------
func _hut(at: Vector3) -> void:
	var w := 4.4
	var d := 3.2
	var h := 2.7
	# Round 4: the shack was "a plain dark blue box". It is now bleached
	# sea-green clapboard (darker and damp at the foot, paler where the sun
	# has had it), with a few silvered and rust-red replacement boards, open
	# red shutters, a striped awning over the hatch, a life ring and a gull.
	# The shack faces the camera with the sun behind it and sits out where the
	# stage light falls off, so the paint carries a faint warm bounce (low glow)
	# to keep it reading as pale painted wood instead of a navy silhouette.
	var boards := [mat(Color("#4A7E74"), Color("#A2D6C6"), at.y, at.y + h, 0.8, Color("#7AB8A4"), 0.3), mat(Color("#52887C"), Color("#AEDCCE"), at.y, at.y + h, 0.8, Color("#80BEAA"), 0.3)]
	var odd := [mat(Color("#7A7A72"), Color("#C8C6BA"), at.y, at.y + h, 0.85, Color("#B0ACA0"), 0.26), mat(Color("#8A4232"), Color("#C8684E"), at.y, at.y + h, 0.8, Color("#C86A50"), 0.22)]
	# shiplap: overlapping boards, each tipped out at the bottom
	var rows := 12
	for i in rows:
		var y := 0.12 + i * (h / rows)
		var bm: ShaderMaterial = boards[i % 2] if rng.randf() > 0.15 else boards[(i + 1) % 2]
		box(at + Vector3(0, y, d * 0.5), Vector3(w, h / rows + 0.03, 0.06), bm, Vector3(-0.06, 0, 0), 0.015)
		for sx in [-1.0, 1.0]:
			_hbx(at + Vector3(sx * w * 0.5, y, 0), Vector3(0.06, h / rows + 0.03, d), bm, Vector3(0, 0, sx * 0.06))
	# odd boards patched in over the old paint (short lengths, proud of the wall)
	for pb in [[-0.4, 3, 1.3, 0], [1.5, 8, 0.9, 1], [-1.7, 10, 0.8, 0], [0.6, 1, 1.1, 1]]:
		box(at + Vector3(pb[0], 0.12 + pb[1] * (h / rows), d * 0.5 + 0.035), Vector3(pb[2], h / rows - 0.02, 0.04), odd[pb[3]], Vector3(-0.06, 0, rng.randf_range(-0.03, 0.03)), 0.012)
	_hbx(at + Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, 0.08), boards[0])
	var trim := mat(Color("#D8D0C0"), Color("#FFFAF0"), at.y, at.y + h, 0.7, Color("#FFE8D0"), 0.34)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * w * 0.5, h * 0.5, d * 0.5), Vector3(0.14, h + 0.05, 0.14), trim, Vector3.ZERO, 0.02)
	# a pale fascia board under the eaves and a sill board along the foot
	box(at + Vector3(0, h - 0.02, d * 0.5 + 0.06), Vector3(w + 0.1, 0.14, 0.05), trim, Vector3.ZERO, 0.015)
	box(at + Vector3(0, 0.08, d * 0.5 + 0.05), Vector3(w + 0.06, 0.12, 0.06), mat(Color("#2A3A30"), Color("#3E5246"), at.y, at.y + 0.2, 0.9), Vector3.ZERO, 0.015)
	# gable front
	var gable := MeshInstance3D.new()
	var gp := PrismMesh.new()
	gp.size = Vector3(w, 1.1, d)
	gable.mesh = gp
	gable.material_override = boards[1]
	gable.position = at + Vector3(0, h + 0.55, 0)
	add_child(gable)
	# corrugated tin roof: two slopes of ridged sheet with rust patches
	var tin := mat(Color("#7A8490"), Color("#A8B0B8"), at.y + h, at.y + h + 1.2, 0.4)
	var rust := mat(Color("#7A4A2A"), Color("#A86A3A"), at.y + h, at.y + h + 1.2, 0.8)
	var sl := atan2(1.1, w * 0.5)
	var slen := sqrt(1.21 + w * w * 0.25) + 0.35
	for sx in [-1.0, 1.0]:
		var c := at + Vector3(sx * w * 0.25, h + 0.6, 0)
		box(c, Vector3(slen, 0.04, d + 0.5), tin, Vector3(0, 0, -sx * sl), 0.01)
		var n := int((d + 0.5) / 0.13)
		for k in n:
			var z := -(d + 0.5) * 0.5 + (k + 0.5) * (d + 0.5) / n
			var rm: ShaderMaterial = rust if rng.randf() < 0.22 else tin
			cyl(c + Vector3(0, 0.03, z), 0.03, 0.03, slen, rm, 5, Vector3(0, 0, PI * 0.5 - sx * sl))
	box(at + Vector3(0, h + 1.13, 0), Vector3(0.18, 0.1, d + 0.55), tin, Vector3.ZERO, 0.02)
	# door with planks and a window with a cross frame and warm light inside
	var door := mat(Color("#7A2E26"), Color("#A84A3A"), at.y, at.y + 2.0, 0.75, Color("#A84A3A"), 0.16)
	for k in 4:
		box(at + Vector3(-1.3 + k * 0.2, 1.0, d * 0.5 + 0.05), Vector3(0.19, 2.0, 0.05), door, Vector3.ZERO, 0.01)
	box(at + Vector3(-0.83, 1.0, d * 0.5 + 0.09), Vector3(0.06, 0.06, 0.04), mat(Color("#C8A040")), Vector3.ZERO, 0.01)
	var wc := at + Vector3(1.05, 1.45, d * 0.5 + 0.04)
	box(wc, Vector3(1.1, 0.85, 0.04), glowmat(Color(1.0, 0.72, 0.36), 2.6), Vector3.ZERO, 0.01)
	for y in [-0.47, 0.47]:
		box(wc + Vector3(0, y, 0.04), Vector3(1.3, 0.1, 0.1), trim, Vector3.ZERO, 0.01)
	for x in [-0.6, 0.0, 0.6]:
		box(wc + Vector3(x, 0, 0.05), Vector3(0.08, 0.96, 0.08), trim, Vector3.ZERO, 0.01)
	box(wc + Vector3(0, 0, 0.05), Vector3(1.2, 0.07, 0.07), trim, Vector3.ZERO, 0.01)
	box(wc + Vector3(0, -0.56, 0.12), Vector3(1.4, 0.07, 0.24), trim, Vector3.ZERO, 0.01)
	# open shutters, red with a white diamond cut-out
	var shut := mat(Color("#9A3026"), Color("#D85440"), at.y + 1.0, at.y + 1.9, 0.7, Color("#D85440"), 0.22)
	for sx in [-1.0, 1.0]:
		var sp := wc + Vector3(sx * 0.98, 0, 0.18)
		box(sp, Vector3(0.6, 0.94, 0.05), shut, Vector3(0, sx * 1.15, 0), 0.015)
		box(sp + Vector3(sx * 0.12, 0.18, 0.18), Vector3(0.1, 0.1, 0.02), trim, Vector3(0, sx * 1.15, PI * 0.25), 0.005, false)
	# striped canvas awning over the hatch, with a scalloped valance
	var red := mat(Color("#C8362E"), Color("#F05A48"), at.y + 1.8, at.y + 2.3, 0.85, Color(1.0, 0.5, 0.35), 0.2)
	var cream := mat(Color("#E0D8C4"), Color("#FFF6E2"), at.y + 1.8, at.y + 2.3, 0.85, Color(1.0, 0.85, 0.65), 0.22)
	var aw := 1.7
	var ns := 7
	for k in ns:
		var x := -aw * 0.5 + (k + 0.5) * aw / ns
		var sm: ShaderMaterial = red if k % 2 == 0 else cream
		_hbx(wc + Vector3(x, 0.76, 0.42), Vector3(aw / ns + 0.005, 0.03, 0.82), sm, Vector3(0.5, 0, 0), true)
		var vc := CylinderMesh.new()
		vc.top_radius = aw / ns * 0.5; vc.bottom_radius = aw / ns * 0.5; vc.height = 0.02; vc.radial_segments = 10; vc.rings = 1
		_place(vc, sm, wc + Vector3(x, 0.52, 0.8), Vector3(PI * 0.5 - 0.15, 0, 0), Vector3(1, 1, 0.75))
	_hbx(wc + Vector3(0, 0.95, 0.06), Vector3(aw + 0.1, 0.06, 0.08), trim)
	for sx in [-1.0, 1.0]:
		cyl(wc + Vector3(sx * aw * 0.5, 0.75, 0.42), 0.015, 0.015, 0.95, mat(Color("#3A3A3A")), 4, Vector3(-0.98, 0, 0), false)
	# a counter under the hatch with a bait tub and a tin of worms
	box(wc + Vector3(0, -0.62, 0.32), Vector3(1.5, 0.06, 0.42), mat(Color("#6A5440"), Color("#9A7E60"), 0, 3, 0.85), Vector3.ZERO, 0.015)
	cyl(wc + Vector3(-0.35, -0.47, 0.34), 0.14, 0.12, 0.24, mat(Color("#2A6AA8"), Color("#4A8ACC"), 0, 3, 0.4), 12)
	cyl(wc + Vector3(0.3, -0.53, 0.36), 0.09, 0.09, 0.12, mat(Color("#A8A8A0"), Color("#D8D8D0"), 0, 3, 0.3), 10)
	# hand-painted BAIT sign over the door
	var sc := at + Vector3(0, h + 0.38, d * 0.5 + 0.22)
	box(sc, Vector3(2.1, 0.62, 0.06), mat(Color("#E8DCC0"), Color("#F8F0DC"), sc.y - 0.3, sc.y + 0.3, 0.85, Color("#F0E2C4"), 0.34), Vector3(0, 0, 0.02), 0.03)
	box(sc + Vector3(0, 0, -0.03), Vector3(2.22, 0.74, 0.04), mat(Color("#7A2A22"), Color("#9A3A2E"), 0, 9, 0.7, Color("#9A3A2E"), 0.15), Vector3(0, 0, 0.02), 0.02)
	_letters(sc + Vector3(-0.72, 0, 0.04), mat(Color("#C8302A"), Color("#E04A3A"), 0, 1, 0.6, Color("#E04A3A"), 0.2))
	# buoys hung on the wall, a net draped on the side
	var cols := [Color("#E8443A"), Color("#F4E040")]
	for k in 2:
		var p := at + Vector3(2.0, 0.55 + k * 0.62, d * 0.5 + 0.2)
		var bc: Color = cols[k]
		ball(p, 0.2, mat(bc.darkened(0.2), bc.lightened(0.15), p.y - 0.2, p.y + 0.2, 0.4), Vector3(1, 1.25, 1), 10)
		box(p, Vector3(0.42, 0.06, 0.42), mat(Color("#F0ECE0")), Vector3.ZERO, 0.03)
	# a red-and-white life ring hung beside the door
	var lr := at + Vector3(-1.8, 1.45, d * 0.5 + 0.1)
	torus(lr, 0.17, 0.3, mat(Color("#D8D2C4"), Color("#FFFFFF"), lr.y - 0.3, lr.y + 0.3, 0.5), Vector3(PI * 0.5, 0, 0), 20)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		box(lr + Vector3(cos(a) * 0.235, sin(a) * 0.235, 0.0), Vector3(0.15, 0.15, 0.15), mat(Color("#C8302A"), Color("#E8483A"), lr.y - 0.3, lr.y + 0.3, 0.5), Vector3(0, 0, a), 0.04)
	cyl(lr + Vector3(0, 0.33, -0.04), 0.02, 0.02, 0.1, mat(Color("#3A3A3A")), 4, Vector3(PI * 0.5, 0, 0), false)
	_gull(at + Vector3(0.6, h + 1.13, 0.1), 2.6)
	_place(lumpy(_sphere(0.9, 12), 0.2, 2.4, 4), mat(Color("#2E3A2A"), Color("#5E6A48"), at.y, at.y + 2.0, 0.95), at + Vector3(-w * 0.5 - 0.05, 1.4, 0.3), Vector3.ZERO, Vector3(0.18, 1.3, 1.5))
	for k in 5:
		ball(at + Vector3(-w * 0.5 - 0.18, 0.6 + k * 0.4, -0.6 + k * 0.3), 0.08, mat(Color("#E8582E"), Color("#FF8A4A"), 0, 1, 0.4), Vector3.ONE, 6)
	# a hanging lantern and a stove pipe
	box(at + Vector3(-0.3, 2.35, d * 0.5 + 0.25), Vector3(0.05, 0.05, 0.4), mat(Color("#2A2A2A")), Vector3.ZERO, 0.01)
	cyl(at + Vector3(-0.3, 2.1, d * 0.5 + 0.42), 0.09, 0.11, 0.26, glowmat(Color(1.0, 0.78, 0.4), 4.0), 8)
	cyl(at + Vector3(-1.4, h + 1.4, -0.6), 0.1, 0.1, 1.4, mat(Color("#3A3A40")), 8)
	crate(at + Vector3(2.7, 0, 1.0), 0.7, Color("#8E6A46"), 0.2)
	crate(at + Vector3(2.75, 0.7, 1.0), 0.55, Color("#9A7650"), -0.3)
	barrel(at + Vector3(-2.8, 0, 1.0), 0.95, Color("#5A7A8A"))

## A plain box (12 triangles) for faces that are side-on or far away; it still
## merges into the static mesh and casts a shadow unless told not to.
func _hbx(pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _place(bm, m, pos, rot, Vector3.ONE, shadow)

func _letters(at: Vector3, m: ShaderMaterial) -> void:
	# B A I T in painted strokes, 0.36 tall
	var s := 0.36
	var t := 0.07
	var strokes := {
		0: [[0, 0, t, s], [0, s * 0.5 - t * 0.5, s * 0.5, t], [0, s - t, s * 0.48, t], [0, 0, s * 0.5, t], [s * 0.5 - t * 0.2, t * 0.6, t, s * 0.5 - t * 0.6], [s * 0.45 - t * 0.2, s * 0.5, t, s * 0.5 - t * 0.6]],
		1: [[0, 0, t, s], [s * 0.48, 0, t, s], [0, s - t, s * 0.55, t], [0, s * 0.45, s * 0.55, t]],
		2: [[s * 0.2, 0, t, s]],
		3: [[0, s - t, s * 0.62, t], [s * 0.27, 0, t, s]],
	}
	var xs := [0.0, 0.45, 0.88, 1.12]
	for li in 4:
		for sk: Array in strokes[li]:
			var c: Vector3 = at + Vector3(float(xs[li]) + float(sk[0]) + float(sk[2]) * 0.5, -s * 0.5 + float(sk[1]) + float(sk[3]) * 0.5, 0)
			box(c, Vector3(sk[2], sk[3], 0.03), m, Vector3(0, 0, rng.randf_range(-0.04, 0.04)), 0.008, false)

# ---- floating things (one bobbing mesh) -------------------------------------------------
func _fl(mesh: Mesh, xf: Transform3D, col: Color, piv: Vector3, ph: float, amp: float) -> void:
	_vc(floats, mesh, xf, col, Vector2(piv.x, piv.z), Vector2(ph, amp))

func _buoy(at: Vector3) -> void:
	var ph := rng.randf() * TAU
	var red := Color("#E8443A") if rng.randf() < 0.6 else Color("#F4C030")
	_fl(_sph(0.42, 14), _xf(at + Vector3(0, 0.18, 0), Vector3.ZERO, Vector3(1, 0.9, 1)), red, at, ph, 0.08)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.36
	tm.outer_radius = 0.45
	tm.rings = 16
	tm.ring_segments = 6
	_fl(tm, _xf(at + Vector3(0, 0.22, 0)), Color("#F4F0E8"), at, ph, 0.08)
	_fl(_cy(0.025, 0.03, 1.2, 5), _xf(at + Vector3(0, 0.95, 0)), Color("#3A3A3A"), at, ph, 0.08)
	_fl(rbox_mesh(Vector3(0.36, 0.24, 0.02), 0.01), _xf(at + Vector3(0.19, 1.4, 0)), Color("#E8443A"), at, ph, 0.08)
	_foam(at.x, at.z, 0.45, 0.4)

## Round 6 fishing boat, built into the floats mesh (no extra draw) so it bobs
## with the swell. A lofted hull with sheer (the deck line sweeps up to the
## bow) and flare (the topsides open out toward the bow), a cream sheer stripe
## on blue paint and a boot stripe over red antifouling at the waterline (the
## float shader paints those from the undisplaced height), a varnished cap
## rail, bulwarks and a deck; a wheelhouse with tumblehome, framed windows, a
## door with a porthole, corner posts, a belt rail and an overhanging roof; a
## mast with a spreader and lights, a whip antenna, a boom, a bow rail on
## stanchions, fenders on the side, a life ring and a rope coil. COLOR.a picks
## the boat surfaces in the shader (hull, superstructure, varnish, glass,
## metal), which add rust streaks, chipped paint and grime.
var _bb := Basis()
var _bat := Vector3.ZERO
var _bph := 0.0
const BK_HULL := 0.95
const BK_SUPER := 0.93
const BK_WOOD := 0.91
const BK_GLASS := 0.89
const BK_METAL := 0.87

func _bv(p: Vector3, n: Vector3, c: Color) -> void:
	floats.set_color(c)
	floats.set_uv(Vector2(_bat.x, _bat.z))
	floats.set_uv2(Vector2(_bph, 0.1))
	floats.set_normal((_bb * n).normalized())
	floats.add_vertex(_bat + _bb * p)

## One boat triangle, wound so its front faces along nh (clockwise fronts).
func _btri(p: Array, n: Array, c: Array, nh: Vector3) -> void:
	var o := [0, 1, 2]
	if ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3)).dot(nh) > 0.0:
		o = [0, 2, 1]
	for k in o:
		_bv(p[k], n[k], c[k])

## A rows x cols grid with smooth normals; ref(p) gives a point inside the
## piece, so the whole grid faces away from it.
func _bgrid(P: PackedVector3Array, C: PackedColorArray, rows: int, cols: int, ref: Callable) -> void:
	var N := PackedVector3Array()
	N.resize(P.size())
	var score := 0.0
	for i in rows:
		for j in cols:
			var du := P[i * cols + mini(j + 1, cols - 1)] - P[i * cols + maxi(j - 1, 0)]
			var dv := P[mini(i + 1, rows - 1) * cols + j] - P[maxi(i - 1, 0) * cols + j]
			var n := du.cross(dv)
			var k := i * cols + j
			N[k] = n.normalized() if n.length_squared() > 1e-10 else Vector3.ZERO
			score += N[k].dot(P[k] - (ref.call(P[k]) as Vector3))
	for k in N.size():
		if score < 0.0:
			N[k] = -N[k]
		if N[k] == Vector3.ZERO:
			N[k] = (P[k] - (ref.call(P[k]) as Vector3)).normalized()
	for i in rows - 1:
		for j in cols - 1:
			var a := i * cols + j
			var q := [a, a + 1, a + cols, a + cols + 1]
			var nh := N[a] + N[a + cols + 1]
			_btri([P[q[0]], P[q[1]], P[q[2]]], [N[q[0]], N[q[1]], N[q[2]]], [C[q[0]], C[q[1]], C[q[2]]], nh)
			_btri([P[q[1]], P[q[3]], P[q[2]]], [N[q[1]], N[q[3]], N[q[2]]], [C[q[1]], C[q[3]], C[q[2]]], nh)

## A flat-shaded box in boat space (rotated by rot about y, then tilted by
## tilt about z), skipping the faces listed in skip (0 +x, 1 -x, 2 +y, 3 -y,
## 4 +z, 5 -z).
func _bbox(c: Vector3, s: Vector3, col: Color, skip: Array = [3], rot := 0.0, tilt := 0.0) -> void:
	var r := Basis(Vector3.UP, rot) * Basis(Vector3.BACK, tilt)
	var h := s * 0.5
	var faces := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT],
		[Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f in 6:
		if f in skip:
			continue
		var n: Vector3 = faces[f][0]
		var u: Vector3 = faces[f][1]
		var v: Vector3 = faces[f][2]
		var o := n * h.abs().dot(n.abs())
		var hu := u.abs().dot(h)
		var hv := v.abs().dot(h)
		var q := [o - u * hu - v * hv, o + u * hu - v * hv, o - u * hu + v * hv, o + u * hu + v * hv]
		for k in 4:
			q[k] = c + r * (q[k] as Vector3)
		var nn := r * n
		_btri([q[0], q[1], q[2]], [nn, nn, nn], [col, col, col], nn)
		_btri([q[1], q[3], q[2]], [nn, nn, nn], [col, col, col], nn)

## A thin 4-sided rod from a to b (rails, stanchions, rope), no end caps.
func _brod(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var ax := (b - a).normalized()
	var s1 := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var s2 := ax.cross(s1).normalized()
	for k in 4:
		var a0 := PI * 0.5 * k + PI * 0.25
		var a1 := a0 + PI * 0.5
		var d0 := (s1 * cos(a0) + s2 * sin(a0)) * r
		var d1 := (s1 * cos(a1) + s2 * sin(a1)) * r
		var nn := (d0 + d1).normalized()
		_btri([a + d0, b + d0, a + d1], [nn, nn, nn], [col, col, col], nn)
		_btri([b + d0, b + d1, a + d1], [nn, nn, nn], [col, col, col], nn)

func _boat(at: Vector3, ry: float) -> void:
	var ph := rng.randf() * TAU
	_bb = Basis(Vector3.UP, ry)
	_bat = at
	_bph = ph
	var b := _bb
	var f := func(mesh: Mesh, p: Vector3, col: Color, rot := Vector3.ZERO, scl := Vector3.ONE):
		_fl(mesh, Transform3D(b * Basis.from_euler(rot).scaled(scl), at + b * p), col, at, ph, 0.1)
	var L := 8.4
	var W := 2.9
	var blue := Color("#2B5F8E"); blue.a = BK_HULL
	var stripe := Color("#EADFC4"); stripe.a = BK_HULL
	var cream := Color("#F2DCB4"); cream.a = BK_SUPER
	var trim := Color("#2E6A8E"); trim.a = BK_SUPER
	var roof := Color("#C8463A"); roof.a = BK_SUPER
	var varn := Color("#9A6238"); varn.a = BK_WOOD
	var deckc := Color("#8E7A62"); deckc.a = BK_WOOD
	var glass := Color("#26303C"); glass.a = BK_GLASS
	var steel := Color("#B8B4AC"); steel.a = BK_METAL
	var hb := func(s: float) -> float:
		if s < 0.42:
			return W * 0.5 * lerpf(0.8, 1.0, sin(s / 0.42 * PI * 0.5))
		return W * 0.5 * pow(maxf(cos((s - 0.42) / 0.58 * PI * 0.5), 0.0), 0.75)   # max: at the bow cos dips a hair below 0 and pow gave NaN
	var sheer := func(s: float) -> float: return 1.12 + 0.5 * pow(s, 2.4) + 0.1 * pow(1.0 - s, 3.0)
	var keel := func(s: float) -> float: return -0.8 + 0.62 * smoothstep(0.76, 1.0, s) + 0.12 * smoothstep(0.12, 0.0, s)
	var NS := 16
	var ss := []
	for i in NS:
		ss.append(pow(float(i) / (NS - 1), 0.9))
	# hull: one loop per station from the starboard gunwale (+z, camera side)
	# down round the keel and up to the port gunwale
	var depth := [0.0, 0.035, 0.2, 0.208, 0.33, 0.338]
	var fr := [0.25, 0.5, 0.75, 1.0]
	var P := PackedVector3Array(); var C := PackedColorArray()
	var cols := 0
	for s: float in ss:
		var sh: float = sheer.call(s)
		var kl: float = keel.call(s)
		var hw0: float = hb.call(s)
		var x := (s - 0.5) * L
		var side_pts := []
		for d: float in depth:
			side_pts.append([sh - d, blue if d < 0.204 or d > 0.334 else stripe])
		var y0 := sh - 0.4
		for t: float in fr:
			side_pts.append([lerpf(y0, kl, t), blue])
		var loop := []
		for sd in [1.0, -1.0]:
			var seq := side_pts.duplicate()
			if sd < 0.0:
				seq.reverse()
				seq.remove_at(0)
			for e in seq:
				var y: float = e[0]
				var tt := clampf((y - kl) / maxf(sh - kl, 0.01), 0.0, 1.0)
				var hw := hw0 * pow(tt, 0.42 + 0.75 * pow(s, 3.0)) * (0.94 + 0.06 * tt)
				var xr := x - (0.22 * tt if s == 0.0 else 0.0)
				loop.append([Vector3(xr, y, sd * hw), e[1]])
		cols = loop.size()
		for e in loop:
			P.append(e[0])
			C.append(e[1])
	_bgrid(P, C, NS, cols, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.35, 0.0))
	# transom: a fan over the stern loop
	var tc := Vector3(-0.5 * L - 0.11, 0.3, 0)
	for j in cols - 1:
		var c0 := C[j]
		_btri([tc, P[j], P[j + 1]], [Vector3.LEFT, Vector3.LEFT, Vector3.LEFT], [c0, c0, C[j + 1]], Vector3.LEFT)
	# cap rail, bulwark inside and deck
	for sd in [1.0, -1.0]:
		var PR := PackedVector3Array(); var CR := PackedColorArray()
		var PW := PackedVector3Array(); var CW := PackedColorArray()
		for s: float in ss:
			var sh: float = sheer.call(s)
			var hw0: float = hb.call(s)
			var x := (s - 0.5) * L - (0.22 if s == 0.0 else 0.0)
			var inn := maxf(hw0 - 0.09, 0.0)
			for e in [[sh - 0.01, hw0 + 0.035], [sh + 0.05, hw0 + 0.035], [sh + 0.05, inn - 0.01], [sh, inn - 0.01]]:
				PR.append(Vector3(x, e[0], sd * e[1]))
				CR.append(varn)
			for e in [[sh, inn], [sh - 0.24, inn]]:
				PW.append(Vector3(x, e[0], sd * e[1]))
				CW.append(cream)
		_bgrid(PR, CR, NS, 4, func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - 0.4, 0.0))
		_bgrid(PW, CW, NS, 2, func(p: Vector3) -> Vector3: return Vector3(p.x, p.y, p.z * 3.0))
	var PD := PackedVector3Array(); var CD := PackedColorArray()
	for s: float in ss:
		var sh: float = sheer.call(s)
		var inn := maxf((hb.call(s) as float) - 0.09, 0.0)
		var x := (s - 0.5) * L - (0.22 if s == 0.0 else 0.0)
		for zz in [inn, 0.0, -inn]:
			PD.append(Vector3(x, sh - 0.24 + (0.04 if zz == 0.0 else 0.0), zz))
			CD.append(deckc)
	_bgrid(PD, CD, NS, 3, func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - 1.0, p.z))
	# wheelhouse: tumblehome walls, raked front
	var wx0 := -2.2
	var wx1 := -0.05
	var wz := 0.98
	var dy: float = (sheer.call(0.28) as float) - 0.24
	var wh := 1.5
	var tin := 0.07
	var c00 := [Vector3(wx0, dy, wz), Vector3(wx1, dy, wz), Vector3(wx1, dy, -wz), Vector3(wx0, dy, -wz)]
	var c11 := [Vector3(wx0 + tin * 0.5, dy + wh, wz - tin), Vector3(wx1 - 0.2, dy + wh, wz - tin), Vector3(wx1 - 0.2, dy + wh, -wz + tin), Vector3(wx0 + tin * 0.5, dy + wh, -wz + tin)]
	for k in 4:
		var a0: Vector3 = c00[k]
		var a1: Vector3 = c00[(k + 1) % 4]
		var b0: Vector3 = c11[k]
		var b1: Vector3 = c11[(k + 1) % 4]
		var nn := (a1 - a0).cross(b0 - a0).normalized()
		if nn.dot(a0 - Vector3((wx0 + wx1) * 0.5, a0.y, 0)) < 0.0:
			nn = -nn
		_btri([a0, a1, b0], [nn, nn, nn], [cream, cream, cream], nn)
		_btri([a1, b1, b0], [nn, nn, nn], [cream, cream, cream], nn)
	# starboard windows (camera side): glass set in the tumblehome wall, framed
	var wn := Vector3(0, tin / wh, 1).normalized()
	var wall_z := func(y: float) -> float: return wz - tin * (y - dy) / wh
	for k in 3:
		var cx := wx0 + 0.38 + k * 0.62
		var cy := dy + 1.02
		var z: float = wall_z.call(cy)
		var gw := 0.46
		var gh := 0.4
		var zb: float = (wall_z.call(cy - gh * 0.5) as float) + 0.008
		var zt: float = (wall_z.call(cy + gh * 0.5) as float) + 0.008
		var g := [Vector3(cx - gw * 0.5, cy - gh * 0.5, zb), Vector3(cx + gw * 0.5, cy - gh * 0.5, zb), Vector3(cx - gw * 0.5, cy + gh * 0.5, zt), Vector3(cx + gw * 0.5, cy + gh * 0.5, zt)]
		_btri([g[0], g[1], g[2]], [wn, wn, wn], [glass, glass, glass], wn)
		_btri([g[1], g[3], g[2]], [wn, wn, wn], [glass, glass, glass], wn)
		_bbox(Vector3(cx, cy + gh * 0.5 + 0.03, z + 0.012 - tin * (gh * 0.5 + 0.03) / wh), Vector3(gw + 0.12, 0.06, 0.04), trim, [3, 5], 0.0, 0.0)
		_bbox(Vector3(cx, cy - gh * 0.5 - 0.035, z + 0.018 + tin * (gh * 0.5) / wh), Vector3(gw + 0.14, 0.07, 0.06), trim, [5], 0.0, 0.0)
		for sx in [-1.0, 1.0]:
			_bbox(Vector3(cx + sx * (gw * 0.5 + 0.03), cy, z + 0.012), Vector3(0.06, gh + 0.06, 0.04), trim, [2, 3, 5], 0.0, 0.0)
	# aft wall (faces the camera too): a door with a porthole, a life ring
	var an := Vector3(-1, 0, 0)
	var dx := wx0 - 0.012
	var dz := 0.22
	_bbox(Vector3(dx + 0.004, dy + 0.62, dz), Vector3(0.02, 1.16, 0.62), trim, [0, 3], 0.0, 0.0)
	var pc := Vector3(dx - 0.01, dy + 0.92, dz)
	var pr := 0.13
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		var q0 := pc + Vector3(0, sin(a0), cos(a0)) * pr
		var q1 := pc + Vector3(0, sin(a1), cos(a1)) * pr
		var o0 := pc + Vector3(-0.02, sin(a0) * 1.35, cos(a0) * 1.35) * Vector3(1, pr, pr)
		var o1 := pc + Vector3(-0.02, sin(a1) * 1.35, cos(a1) * 1.35) * Vector3(1, pr, pr)
		_btri([pc, q0, q1], [an, an, an], [glass, glass, glass], an)
		_btri([q0, o0, q1], [an, an, an], [steel, steel, steel], an)
		_btri([o0, o1, q1], [an, an, an], [steel, steel, steel], an)
	_bbox(Vector3(dx - 0.02, dy + 0.62, dz + 0.24), Vector3(0.03, 0.05, 0.05), steel, [0, 3], 0.0, 0.0)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.17
	ring.outer_radius = 0.24
	ring.rings = 12
	ring.ring_segments = 4
	f.call(ring, Vector3(wx0 - 0.03, dy + 0.9, -0.5), Color("#E8562E"), Vector3(0, 0, PI * 0.5))
	# corner posts, belt rail, drip rail
	for cp in [[c00[0], c11[0]], [c00[1], c11[1]], [c00[3], c11[3]]]:
		var a0: Vector3 = cp[0]
		var a1: Vector3 = cp[1]
		_brod(a0 + Vector3(0, 0.0, 0), a1, 0.045, trim)
	_brod(Vector3(wx0 - 0.03, dy + 0.74, wz + 0.02 - tin * 0.74 / wh), Vector3(wx1 - 0.1, dy + 0.74, wz + 0.02 - tin * 0.74 / wh), 0.03, varn)
	_brod(Vector3(wx0 - 0.03, dy + 0.74, wz - tin * 0.74 / wh), Vector3(wx0 - 0.03, dy + 0.74, -wz + tin * 0.74 / wh), 0.03, varn)
	# roof: overhanging slab with a visor, gutter trim
	var ry0 := dy + wh
	_bbox(Vector3((wx0 + wx1) * 0.5 - 0.08, ry0 + 0.06, 0), Vector3(wx1 - wx0 + 0.42, 0.12, wz * 2.0 + 0.3), roof, [3])
	_bbox(Vector3((wx0 + wx1) * 0.5 - 0.08, ry0 - 0.015, 0), Vector3(wx1 - wx0 + 0.38, 0.04, wz * 2.0 + 0.26), trim, [2])
	_bbox(Vector3(wx1 + 0.12, ry0 + 0.04, 0), Vector3(0.3, 0.05, wz * 2.0 + 0.2), roof, [3], 0.0, -0.25)
	# on the roof: a searchlight, a radar bar on a post, the whip antenna
	_bbox(Vector3(wx0 + 0.5, ry0 + 0.22, 0.3), Vector3(0.22, 0.2, 0.22), steel)
	_brod(Vector3(wx0 + 1.2, ry0 + 0.1, -0.2), Vector3(wx0 + 1.2, ry0 + 0.45, -0.2), 0.04, steel)
	_bbox(Vector3(wx0 + 1.2, ry0 + 0.5, -0.2), Vector3(0.12, 0.08, 0.9), Color(0.92, 0.9, 0.86, BK_METAL), [3], 0.4)
	_brod(Vector3(wx0 + 0.3, ry0 + 0.1, -0.6), Vector3(wx0 + 0.36, ry0 + 1.75, -0.62), 0.012, Color(0.2, 0.2, 0.2, BK_METAL))
	# mast on the foredeck: spreader with two lights, a pennant, the boom
	var mx := 1.1
	var my: float = (sheer.call(0.63) as float) - 0.24
	f.call(_cy(0.05, 0.075, 3.6, 6), Vector3(mx, my + 1.8, 0), Color("#7A5530"))
	_brod(Vector3(mx, my + 3.0, -0.45), Vector3(mx, my + 3.0, 0.45), 0.025, Color(0.25, 0.25, 0.25, BK_METAL))
	for sz in [-0.42, 0.42]:
		f.call(_sph(0.06, 6), Vector3(mx, my + 3.04, sz), Color("#FFE8B0"))
	f.call(rbox_mesh(Vector3(0.6, 0.34, 0.02), 0.01), Vector3(mx + 0.34, my + 3.5, 0), Color("#E8443A"))
	_brod(Vector3(mx + 0.05, my + 0.6, 0.0), Vector3(mx - 1.0, my + 2.2, 0.0), 0.03, Color(0.42, 0.3, 0.2, BK_WOOD))
	_brod(Vector3(mx, my + 3.0, 0.0), Vector3(mx - 1.0, my + 2.2, 0.0), 0.008, Color(0.3, 0.3, 0.3, BK_METAL))
	# bow rail on stanchions, both sides meeting at the stem
	for sd in [1.0, -1.0]:
		var prev := Vector3.ZERO
		for k in 5:
			var s := 0.6 + k * 0.095
			var sh: float = sheer.call(s)
			var hw: float = maxf((hb.call(s) as float) - 0.03, 0.02)
			var foot := Vector3((s - 0.5) * L, sh + 0.05, sd * hw)
			var top := foot + Vector3(0, 0.48, -sd * 0.03)
			_brod(foot, top, 0.018, steel)
			if k > 0:
				_brod(prev, top, 0.02, steel)
			prev = top
		_brod(prev, Vector3(0.5 * L - 0.05, (sheer.call(1.0) as float) + 0.5, 0), 0.02, steel)
	# fenders hanging over the camera side on short lines from the cap rail
	var fcols := [Color("#F2EEE6"), Color("#E8743A"), Color("#2E7AB8"), Color("#F2EEE6")]
	for k in 4:
		var s := 0.16 + k * 0.17
		var sh: float = sheer.call(s)
		var hw: float = hb.call(s)
		var top := Vector3((s - 0.5) * L, sh + 0.05, hw + 0.03)
		var fz := hw + 0.16
		var fy := sh - 0.42 - 0.04 * (k % 2)
		_brod(top, Vector3(top.x, fy + 0.26, fz - 0.02), 0.01, Color(0.85, 0.78, 0.6, BK_WOOD))
		f.call(_sph(0.13, 8), Vector3(top.x, fy, fz), fcols[k], Vector3(0, 0, 0.05 * (k - 1.5)), Vector3(1, 2.1, 1))
	# a coil of rope on the stern deck
	var coil := TorusMesh.new()
	coil.inner_radius = 0.14
	coil.outer_radius = 0.26
	coil.rings = 12
	coil.ring_segments = 4
	f.call(coil, Vector3(-3.2, (sheer.call(0.06) as float) - 0.2, 0.45), Color("#C8A878"), Vector3.ZERO, Vector3(1, 0.6, 1))
	_foam(at.x, at.z, 2.6, 0.9)

func _rowboat(at: Vector3, ry: float) -> void:
	var ph := rng.randf() * TAU
	var b := Basis(Vector3.UP, ry)
	var f := func(mesh: Mesh, p: Vector3, col: Color, rot := Vector3.ZERO, scl := Vector3.ONE):
		_fl(mesh, Transform3D(b * Basis.from_euler(rot).scaled(scl), at + b * p), col, at, ph, 0.07)
	f.call(_sph(1.0, 16, true), Vector3(0, 0.38, 0), Color("#C8782E"), Vector3(PI, 0, 0), Vector3(1.9, 0.62, 0.8))
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.04
	tm.rings = 24
	tm.ring_segments = 6
	f.call(tm, Vector3(0, 0.38, 0), Color("#6A3E22"), Vector3.ZERO, Vector3(1.9, 1, 0.8))
	f.call(rbox_mesh(Vector3(0.25, 0.05, 1.4), 0.02), Vector3(0.3, 0.3, 0), Color("#9A7A5A"))
	f.call(_cy(0.025, 0.025, 2.4, 5), Vector3(-0.3, 0.42, 0), Color("#B89060"), Vector3(0.2, 0.3, PI * 0.5))
	_foam(at.x, at.z, 1.6, 0.6)
	# mooring line to the deck
	tube(Vector3.ZERO, [at + Vector3(1.4, 0.3, 0.9), at + Vector3(2.4, -0.1, 1.5), Vector3(-9.6, 0.4, -5.85)], [0.03, 0.03, 0.03], mat(Color("#A88A60"), Color("#E0C8A0"), -0.5, 1, 0.95), 5, false)

# ---- lighthouse ------------------------------------------------------------------
func _lighthouse(at: Vector3) -> void:
	for i in 7:
		var p := at + Vector3(rng.randf_range(-4.5, 4.5), -0.9, rng.randf_range(-2.5, 3.0))
		rock(p, rng.randf_range(2.0, 3.8), Color("#4E4652"), Color("#8A7A88"))
		_foam(p.x, p.z, 2.4, 1.6)
	var h := 10.0
	var base_y := 1.2
	for k in 6:
		var c := Color("#F4ECE0") if k % 2 == 0 else Color("#D8382E")
		var r0 := lerpf(1.6, 1.05, k / 6.0)
		var r1 := lerpf(1.6, 1.05, (k + 1) / 6.0)
		cyl(at + Vector3(0, base_y + h / 6.0 * (k + 0.5), 0), r1, r0, h / 6.0, mat(c.darkened(0.12), c, at.y, at.y + h, 0.6), 18, Vector3.ZERO, false)
	var iron := mat(Color("#1E1E26"), Color("#3A3A44"), 0, 20, 0.5)
	var gy := base_y + h
	cyl(at + Vector3(0, gy + 0.08, 0), 1.65, 1.5, 0.16, iron, 20, Vector3.ZERO, false)
	for k in 16:
		var a := TAU * k / 16.0
		cyl(at + Vector3(cos(a) * 1.55, gy + 0.45, sin(a) * 1.55), 0.03, 0.03, 0.7, iron, 4, Vector3.ZERO, false)
	torus(at + Vector3(0, gy + 0.8, 0), 1.5, 1.6, iron, Vector3.ZERO, 24)
	cyl(at + Vector3(0, gy + 1.0, 0), 0.85, 0.85, 1.4, glowmat(Color(1.0, 0.92, 0.65), 5.0), 14, Vector3.ZERO, false)
	for k in 6:
		var a := TAU * k / 6.0
		cyl(at + Vector3(cos(a) * 0.88, gy + 1.0, sin(a) * 0.88), 0.04, 0.04, 1.4, iron, 4, Vector3.ZERO, false)
	cyl(at + Vector3(0, gy + 2.15, 0), 0.0, 1.15, 0.9, mat(Color("#B8302A"), Color("#D84A3A"), 0, 20, 0.5), 16, Vector3.ZERO, false)
	ball(at + Vector3(0, gy + 2.7, 0), 0.14, iron, Vector3.ONE, 8, Vector3.ZERO, false)
	# turning beam: one additive mesh, two cones
	var pivot := Node3D.new()
	pivot.position = at + Vector3(0, gy + 1.0, 0)
	add_child(pivot)
	var bm := ShaderMaterial.new()
	bm.shader = BEAM_SH
	bm.set_shader_parameter("col", Color(1.0, 0.88, 0.6))
	bm.set_shader_parameter("alpha", 0.22)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sgn in [-1.0, 1.0]:
		var cone := _cy(0.22, 2.2, 34.0, 16)
		cone.cap_top = false
		cone.cap_bottom = false
		var xf := Transform3D(Basis(Vector3(0, 0, 1), sgn * PI * 0.5), Vector3(sgn * 17.0, 0, 0))
		var arr := cone.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in idx:
			st.set_uv(uv[i])
			st.set_uv2(Vector2.ZERO)
			st.set_normal(xf.basis * n[i])
			st.add_vertex(xf * v[i])
	# round 5: a soft glow round the lamp, one camera-facing quad (UV2 = corner)
	for k in [0, 1, 2, 0, 2, 3]:
		var q: Vector2 = [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)][k]
		st.set_uv(Vector2.ZERO)
		st.set_uv2(q)
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3.ZERO)
	var beam := MeshInstance3D.new()
	beam.mesh = st.commit()
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(beam)
	spin(pivot, 1, 0.45)

# ---- background: harbour town and cliffs ------------------------------------------
func _town() -> void:
	var land := mat(Color("#3E2E3A"), Color("#6A4A58"), -0.5, 6.0, 0.95)
	# a low headland the town climbs up
	_place(lumpy(_sphere(1.0, 16), 0.12, 2.0, 2), land, Vector3(26.0, -3.0, -50.0), Vector3.ZERO, Vector3(24.0, 6.0, 7.0), false)
	# two terraces of houses: a back row high on the hill, a front row on the quay
	for row in 2:
		var x := 8.6 + row * 1.3
		while x < 45.0:
			var t := (x - 9.0) / 35.0
			var y := -0.3 + sin(clampf(t, 0.0, 1.0) * PI) * 2.6 + t * 0.6
			var z := -46.3 - sin(clampf(t, 0.0, 1.0) * PI) * 1.0
			if row == 0:
				y += 1.3 + rng.randf_range(0.0, 0.6)
				z -= 2.4 + rng.randf_range(0.0, 0.8)
			else:
				z -= rng.randf_range(0.0, 0.5)
			var w := rng.randf_range(1.6, 2.9)
			var floors := 1 + rng.randi() % 3
			if row == 0 and floors == 1:
				floors = 2
			_house(Vector3(x, y, z), w, floors, row == 1)
			x += w + rng.randf_range(0.15, 0.9)
	# church with a slate spire and a lit belfry, a harbour wall with a red light
	var sw := Color("#F0E8DC")
	var chm := mat(sw.darkened(0.25), sw, 2.0, 9.0, 0.8)
	_bx(Vector3(29.0, 3.6, -51.0), Vector3(3.4, 3.0, 2.4), chm)
	_roof(Vector3(29.0, 5.1, -51.0), Vector3(3.7, 1.4, 2.7), Color("#4A5A6E"), true)
	_bx(Vector3(31.0, 5.2, -50.6), Vector3(1.6, 6.2, 1.6), chm)
	cyl(Vector3(31.0, 9.7, -50.6), 0.0, 1.15, 2.8, mat(Color("#3A4A5E"), Color("#6A7A8E"), 8.3, 11.1, 0.6), 4, Vector3(0, PI * 0.25, 0), false)
	cyl(Vector3(31.0, 11.4, -50.6), 0.02, 0.02, 0.7, mat(Color("#D8C070")), 4, Vector3.ZERO, false)
	var belfry := glowmat(Color(1.0, 0.76, 0.42), 3.0)
	_bx(Vector3(31.0, 7.4, -49.78), Vector3(0.5, 0.8, 0.05), belfry)
	_bx(Vector3(31.0, 5.3, -49.78), Vector3(0.6, 0.6, 0.05), mat(Color("#F4F0E0"), Color("#FFFFFF"), 0, 1, 0.5))
	_bx(Vector3(29.0, 3.5, -49.78), Vector3(0.9, 1.4, 0.05), belfry)
	box(Vector3(14.0, -0.1, -42.5), Vector3(14.0, 0.8, 1.2), mat(Color("#5A4E56"), Color("#8A7A82"), -0.5, 0.4, 0.9), Vector3(0, 0.1, 0), 0.1, false)
	cyl(Vector3(7.4, 0.9, -41.9), 0.25, 0.3, 1.4, mat(Color("#E8E0D8")), 10, Vector3.ZERO, false)
	ball(Vector3(7.4, 1.75, -41.9), 0.22, glowmat(Color(1.0, 0.3, 0.2), 6.0), Vector3.ONE, 8, Vector3.ZERO, false)
	# a few masts of moored boats along the quay
	for k in 5:
		var bx := 11.0 + k * 3.1 + rng.randf_range(-0.6, 0.6)
		_bx(Vector3(bx, -0.15, -43.6), Vector3(1.8, 0.4, 0.7), mat([Color("#E8E2D8"), Color("#3A6AB0"), Color("#C84A3A")][k % 3]))
		cyl(Vector3(bx + 0.2, 1.2, -43.6), 0.03, 0.04, 2.6, mat(Color("#5A4A3A")), 4, Vector3.ZERO, false)

const TOWN_WALLS := ["#F2E6D0", "#E8B898", "#9CBCD8", "#F0D080", "#B8D8A4", "#F4ECE2", "#E89090", "#D0B8E0", "#8CC8BC", "#F4B870", "#E0E4EC", "#C89878"]
const TOWN_ROOFS := ["#A8402E", "#B85A36", "#3E4E68", "#6A4A3E", "#2E5E58", "#8A3A36", "#5A5A62", "#C87848"]

## One far town house facing the sea (round 5: more variety). Storeys of
## windows in a style of its own, each house with its own share of lit and dark
## panes in mixed warm tints (some half-curtained, the odd blue TV glow),
## shutters on some, a door on the quay, and one of six roofs: front gable,
## side gable, hip, flat with a parapet, a tall narrow gable or a gable with a
## dormer. Plain boxes, since it sits 50 m away.
func _house(at: Vector3, w: float, floors: int, quay: bool) -> void:
	var fh := rng.randf_range(1.2, 1.45)
	var h := floors * fh + 0.3
	var d := rng.randf_range(1.8, 2.4)
	var wc := Color(TOWN_WALLS[rng.randi() % TOWN_WALLS.size()])
	wc = Color.from_hsv(wc.h + rng.randf_range(-0.02, 0.02), clampf(wc.s * rng.randf_range(0.9, 1.3), 0.0, 1.0), clampf(wc.v * rng.randf_range(0.9, 1.05), 0.0, 1.0))
	var wall := mat(wc.darkened(0.12), wc, at.y, at.y + h, 0.85)
	_bx(at + Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall)
	# a darker plinth, and a pale string course between storeys on some
	_bx(at + Vector3(0, 0.15, 0.02), Vector3(w + 0.04, 0.3, d + 0.04), mat(wc.darkened(0.45)))
	if floors > 1 and rng.randf() < 0.6:
		_bx(at + Vector3(0, fh + 0.18, d * 0.5 + 0.02), Vector3(w + 0.04, 0.08, 0.06), mat(wc.lightened(0.25)))
	var rc := Color(TOWN_ROOFS[rng.randi() % TOWN_ROOFS.size()])
	var kind := rng.randi() % 6
	var rh := rng.randf_range(0.8, 1.3)
	match kind:
		0, 5:
			_roof(at + Vector3(0, h + rh * 0.5, 0), Vector3(w + 0.3, rh, d + 0.3), rc, false)
		1:
			_roof(at + Vector3(0, h + rh * 0.5, 0), Vector3(w + 0.3, rh, d + 0.3), rc, true)
		2:
			_roof(at + Vector3(0, h + rh * 0.5, 0), Vector3(w + 0.3, rh, d + 0.3), rc, false, true)
		3:
			rh = 0.25
			_bx(at + Vector3(0, h + 0.12, 0), Vector3(w + 0.1, 0.24, d + 0.1), mat(wc.lightened(0.2)))
			_bx(at + Vector3(rng.randf_range(-w, w) * 0.25, h + 0.4, -d * 0.2), Vector3(0.7, 0.5, 0.6), mat(wc.darkened(0.2)))
		4:
			rh *= 1.8
			_roof(at + Vector3(0, h + rh * 0.5, 0), Vector3(w + 0.2, rh, d + 0.3), rc, true)
	if kind == 5:
		# a dormer window poking out of the front slope
		var dz := d * 0.3
		_bx(at + Vector3(0, h + rh * 0.3, dz), Vector3(0.6, 0.55, 0.5), wall)
		_roof(at + Vector3(0, h + rh * 0.3 + 0.42, dz), Vector3(0.8, 0.3, 0.65), rc, true)
		_bx(at + Vector3(0, h + rh * 0.3, dz + 0.26), Vector3(0.3, 0.32, 0.03), glowmat(Color(1.0, 0.8, 0.5), 2.6) if rng.randf() < 0.5 else mat(Color("#2A3448")))
	if kind != 3 and rng.randf() < 0.6:
		var cx := rng.randf_range(-w * 0.3, w * 0.3)
		var cc := Color("#8A5A48") if rng.randf() < 0.5 else wc.darkened(0.2)
		_bx(at + Vector3(cx, h + rh * 0.6, -d * 0.15), Vector3(0.3, rh + 0.5, 0.3), mat(cc))
		_bx(at + Vector3(cx, h + rh * 1.1 + 0.25, -d * 0.15), Vector3(0.4, 0.08, 0.4), mat(Color("#3A3434")))
	# windows: this house's own style, and how many of its rooms are lit tonight
	var ww := rng.randf_range(0.26, 0.42)
	var wh := rng.randf_range(0.36, 0.62)
	var lit_p := rng.randf_range(0.15, 0.85)
	var tints := [Color(1.0, 0.76, 0.4), Color(1.0, 0.62, 0.3), Color(1.0, 0.88, 0.62), Color(1.0, 0.7, 0.45)]
	var dark := mat(Color("#232C3E"))
	var shut := rng.randf() < 0.35
	var sc := Color(["#2E5A7A", "#3E6A3A", "#7A2E2E", "#F2EEE4"][rng.randi() % 4])
	var n := maxi(1, int(w / rng.randf_range(0.6, 0.9)))
	var sp := w / n
	var fz := at.z + d * 0.5
	for f in floors:
		var wy := at.y + f * fh + 0.85
		for k in n:
			var wx := at.x - w * 0.5 + sp * (k + 0.5)
			if f == 0 and quay and k == n / 2:
				# door with a little lit fanlight
				var dc := Color(["#3A5A8A", "#7A3A2E", "#2E5A46", "#5A3E2A"][rng.randi() % 4])
				_bx(Vector3(wx, at.y + 0.55, fz + 0.03), Vector3(0.42, 0.9, 0.04), mat(dc))
				_bx(Vector3(wx, at.y + 1.08, fz + 0.03), Vector3(0.42, 0.12, 0.04), glowmat(Color(1.0, 0.74, 0.4), 2.4))
				continue
			if rng.randf() < lit_p:
				var tc: Color = tints[rng.randi() % tints.size()]
				if rng.randf() < 0.06:
					tc = Color(0.62, 0.78, 1.0)
				var gm := glowmat(tc, snappedf(rng.randf_range(1.8, 3.4), 0.4))
				if rng.randf() < 0.3:
					# a curtain drawn over the top half
					_bx(Vector3(wx, wy - wh * 0.22, fz + 0.02), Vector3(ww, wh * 0.56, 0.04), gm)
					_bx(Vector3(wx, wy + wh * 0.28, fz + 0.02), Vector3(ww, wh * 0.44, 0.04), mat(tc.darkened(0.5)))
				else:
					_bx(Vector3(wx, wy, fz + 0.02), Vector3(ww, wh, 0.04), gm)
			else:
				_bx(Vector3(wx, wy, fz + 0.02), Vector3(ww, wh, 0.04), dark)
			if shut:
				for sd in [-1.0, 1.0]:
					_bx(Vector3(wx + sd * (ww * 0.5 + 0.08), wy, fz + 0.04), Vector3(0.13, wh, 0.03), mat(sc))
	# a striped awning on some quay fronts
	if quay and rng.randf() < 0.35:
		var ac := Color(["#E8443A", "#3A7AC8", "#F0C040"][rng.randi() % 3])
		_bx(at + Vector3(0, fh - 0.05, d * 0.5 + 0.35), Vector3(w * 0.8, 0.06, 0.7), mat(ac), Vector3(0.35, 0, 0))

## A roof block: gable (ridge toward the sea), ridge along the front, or hipped.
func _roof(c: Vector3, size: Vector3, col: Color, gable_front: bool, hip := false) -> void:
	var m := mat(col.darkened(0.2), col.lightened(0.08), c.y - size.y * 0.5, c.y + size.y * 0.5, 0.7)
	var mi := MeshInstance3D.new()
	if hip:
		mi.mesh = _hip_mesh(size)
		mi.position = c
	else:
		var pr := PrismMesh.new()
		pr.size = size if gable_front else Vector3(size.z, size.y, size.x)
		mi.mesh = pr
		mi.position = c
		if not gable_front:
			mi.rotation = Vector3(0, PI * 0.5, 0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Hipped roof centred on its middle: a short ridge along x, flat-shaded faces.
func _hip_mesh(size: Vector3) -> ArrayMesh:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var hy := size.y * 0.5
	var r := maxf(hx - hz, 0.08)
	var a0 := Vector3(-hx, -hy, -hz); var a1 := Vector3(hx, -hy, -hz)
	var a2 := Vector3(hx, -hy, hz); var a3 := Vector3(-hx, -hy, hz)
	var t0 := Vector3(-r, hy, 0); var t1 := Vector3(r, hy, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in [[a3, a2, t1], [a3, t1, t0], [a1, a0, t0], [a1, t0, t1], [a2, a1, t1], [a0, a3, t0]]:
		var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		if n.y < 0.0:
			n = -n
		for v in [tri[0], tri[2], tri[1]]:     # clockwise from outside (Godot's front)
			st.set_normal(n)
			st.add_vertex(v)
	return st.commit()

## A plain 12-triangle box for far detail (merged into the static mesh).
func _bx(pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _place(bm, m, pos, rot, Vector3.ONE, false)

# ---- backdrop mesh (round 5) --------------------------------------------------------
var _fv_v := PackedVector3Array()
var _fv_n := PackedVector3Array()
var _fv_c := PackedColorArray()
var _fv_u2 := PackedVector2Array()
var _fv_i := PackedInt32Array()

## Move every kit-material mesh added since child index `from` into the
## backdrop mesh: colour from the material's height gradient (as the kit bake
## does), glow from its emission. The lighthouse beam keeps its own material.
func _absorb(from: int) -> void:
	var take := []
	for i in range(from, get_child_count()):
		var c := get_child(i)
		if c is MeshInstance3D and c.mesh and c.material_override is ShaderMaterial and c.material_override.shader == KIT:
			take.append(c)
	for c: MeshInstance3D in take:
		var m: ShaderMaterial = c.material_override
		var base: Color = (m.get_shader_parameter("base") as Color).srgb_to_linear()
		var top: Color = (m.get_shader_parameter("top") as Color).srgb_to_linear()
		var y0: float = m.get_shader_parameter("y0")
		var y1: float = m.get_shader_parameter("y1")
		var ge: float = m.get_shader_parameter("glow_energy")
		var g := clampf(ge / 8.0, 0.0, 1.0) if ge >= 1.0 else 0.0
		var xf: Transform3D = c.transform
		var nb: Basis = xf.basis.inverse().transposed()
		for si in c.mesh.get_surface_count():
			var arr: Array = c.mesh.surface_get_arrays(si)
			var sv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var sn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var off := _fv_v.size()
			for k in sv.size():
				var w := xf * sv[k]
				var t := clampf((w.y - y0) / maxf(0.001, y1 - y0), 0.0, 1.0)
				var col := base.lerp(top, t)
				col.a = g
				_fv_v.append(w)
				_fv_n.append((nb * (sn[k] if k < sn.size() else Vector3.UP)).normalized())
				_fv_c.append(col)
				_fv_u2.append(Vector2.ZERO)
			var ix = arr[Mesh.ARRAY_INDEX]
			if ix == null or (ix as PackedInt32Array).is_empty():
				for k in sv.size():
					_fv_i.append(off + k)
			else:
				for k in (ix as PackedInt32Array):
					_fv_i.append(off + k)
		remove_child(c)
		c.queue_free()

## Four ranges of headlands behind the harbour, each paler and pinker than the
## one in front; low where the sea opens out in the middle and where the sun
## sets on the right; a warm rim where the sun catches the slopes facing it.
func _ridges() -> void:
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.fractal_octaves = 3
	fn.frequency = 0.02
	var sunc := Color("#FFC890")
	var mist := Color("#F4B090")
	# z, height, colour, seed, crag, sea-gap centre x, gap half-width
	var L := [[-64.0, 6.0, Color("#5E3E58"), 3, 1.0, 8.0, 16.0], [-80.0, 9.0, Color("#7A4E6C"), 5, 0.8, 6.0, 20.0],
		[-98.0, 13.0, Color("#946482"), 7, 0.6, 2.0, 18.0], [-122.0, 17.0, Color("#B07E96"), 11, 0.4, 0.0, 12.0]]
	for li in L.size():
		var l: Array = L[li]
		var z: float = l[0]
		var D := 8.5 - z
		var half := D * 0.72 + 8.0
		var segs := 110
		fn.seed = l[3]
		var tops := PackedFloat32Array()
		var sx := 0.6 * D
		for i in segs + 1:
			var x := -half + half * 2.0 * i / segs
			var u := fn.get_noise_1d(x) * 0.5 + 0.5
			var hh: float = float(l[1]) * (0.35 + 0.65 * u)
			hh += float(l[4]) * 1.2 * pow(1.0 - absf(fn.get_noise_1d(x * 2.3 + 30.0)), 4.0)
			hh *= lerpf(0.12, 1.0, smoothstep(0.0, 1.0, absf(x - float(l[5])) / float(l[6])))
			hh *= lerpf(0.3, 1.0, smoothstep(6.0, 26.0, absf(x - sx)))
			tops.append(hh - 0.6)
		var off := _fv_v.size()
		var hz := float(li) / 3.0
		for i in segs + 1:
			var x := -half + half * 2.0 * i / segs
			var t := tops[i]
			var slope := (tops[mini(i + 1, segs)] - tops[maxi(i - 1, 0)]) * segs / (half * 4.0)
			var lit := clampf(slope * 1.4, 0.0, 1.0) * (0.4 + 0.6 * smoothstep(-40.0, 60.0, x))
			var body: Color = l[2]
			var ridge := body.lerp(sunc, 0.12 + 0.4 * lit)
			var foot := body.lerp(mist, 0.45 + hz * 0.2)
			for r in [[t, ridge], [t - 0.4, body.lerp(sunc, 0.12 * lit)], [lerpf(t, -1.5, 0.5), body.lerp(foot, 0.4)], [-1.5, foot]]:
				_fv_v.append(Vector3(x, r[0], z))
				_fv_n.append(Vector3(0, 0, 1))
				var cc: Color = (r[1] as Color).srgb_to_linear()
				cc.a = 0.0
				_fv_c.append(cc)
				_fv_u2.append(Vector2(1, 0))
		for i in segs:
			for r in 3:
				var a := off + i * 4 + r
				_fv_i.append_array(PackedInt32Array([a, a + 4, a + 1, a + 1, a + 4, a + 5]))

func _far_commit() -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _fv_v
	arr[Mesh.ARRAY_NORMAL] = _fv_n
	arr[Mesh.ARRAY_COLOR] = _fv_c
	arr[Mesh.ARRAY_TEX_UV2] = _fv_u2
	arr[Mesh.ARRAY_INDEX] = _fv_i
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = FAR_SH
	m.set_shader_parameter("noise_tex", noise_tex)
	m.set_shader_parameter("sun_dir", SUN)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	mi.set_meta("no_contact", true)
	add_child(mi)
