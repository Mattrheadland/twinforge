# Midnight Pumpkin Patch: a friendly Halloween night under a big harvest moon.
# Art pass (Nov 29, review fixes): raised soil furrows with a moonlit sheen
# replace the striped floor; curly vines with big leaves run along the lane;
# jack-o'-lanterns have carved faces with pale cut walls and a candle flicker;
# a burlap scarecrow in patched overalls with a crow; a red barn with white X
# doors, a lit hayloft and a weathervane; strawy hay bales with twine; a
# foreground pumpkin cluster and a broken wheelbarrow; warm rim light on the
# fighters against a darker, bluer background.
extends ArenaKit

const GLOW_SH := preload("res://shaders/arenas/pumpkin_patch_glow.gdshader")
const PROP := preload("res://shaders/arenas/pumpkin_patch_prop.gdshader")
const CAM := Vector3(0, 1.95, 8.3)

func theme() -> Dictionary:
	return {
		"fog_amt": 0.6, "fog_begin": 16.0, "fog_end": 66.0,
		"grime_col": Color(0.25, 0.2, 0.15),
		"grime": 0.62,
		"stage": {"c": Vector3(0, 0, 0.0), "r": Vector2(7.0, 18.0), "dark": 0.5, "tint": Color(0.62, 0.62, 0.95)},
		"contrast": 1.14,
		"sky": {"zenith": Color("#0C1238"), "horizon": Color("#323478"), "below": Color("#20204A"), "sun_dir": Vector3(0.34, 0.075, -0.94),
			"sun_col": Color(1.0, 0.9, 0.7), "sun_size": 0.9986, "halo": 1.1, "clouds": 0.28, "cloud_col": Color("#5A5AA0"), "cloud_shade": Color("#22225A"), "stars": 1.0},
		"amb": Color("#7068B0"), "amb_e": 0.25,
		"sun": Color(0.78, 0.82, 1.0), "sun_e": 1.6, "sun_rot": Vector3(-38, 128, 0),
		"fill": Color(1.0, 0.62, 0.32), "fill_e": 0.42, "fill_rot": Vector3(-22, -20, 0),
		"rim": Color(1.0, 0.58, 0.22), "rim_e": 4.0, "rim_rot": Vector3(-18, 150, 0),
		"exposure": 1.05, "glow_th": 0.85, "glow": 0.6, "sat": 1.12,
		"fog": Color("#2A2E6A"), "fog_h": 0.3, "fog_hd": 0.2,
		"ground": {"dust": Color("#4A3A30"), "puddles": 0.2, "wear": 0.35, "pattern": 5, "hill": 1.4,
			"c1": Color("#33221A"), "c2": Color("#7E5A40"), "c3": Color("#2A4426"), "c4": Color("#A88A4A"), "glow_col": Color(1.0, 0.5, 0.15),
			"furrow_h": 0.13, "breakup": 0.55, "lane_col": Color("#8A6446"), "lane_amt": 0.8},
		"motes": [{"amount": 50, "col": Color(1.0, 0.7, 0.3), "energy": 4.5, "size": 0.05, "box": Vector3(12, 2.0, 7), "pos": Vector3(0, 1.6, -3)}],
		"mist": {"col": Color(0.55, 0.58, 0.95), "alpha": 0.07, "amount": 40, "y": 0.1},
	}

var faces := SurfaceTool.new()
var _pa := {}   # hay bales and the burlap head: one vertex-coloured mesh (pumpkin_patch_prop)
static var _fn: FastNoiseLite

func dress() -> void:
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pa = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "u2": PackedVector2Array(), "i": PackedInt32Array()}
	if _fn == null:
		_fn = FastNoiseLite.new()
		_fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_fn.frequency = 1.0
		_fn.fractal_octaves = 2
	# corn row behind, a dark blue-green wall the fighters read against
	for i in 64:
		var x := -24.0 + i * 0.75 + rng.randf_range(-0.2, 0.2)
		_corn(Vector3(x, 0, -11.0 + rng.randf_range(-0.8, 0.8)), rng.randf_range(2.6, 3.4))
	fence(Vector3(-14, 0, -7.5), Vector3(-4, 0, -7.8), Color("#4A3A36"), 7)
	fence(Vector3(4, 0, -7.8), Vector3(14, 0, -7.5), Color("#4A3A36"), 7)
	_scarecrow(Vector3(-3.0, 0, -8.8))
	_bales(Vector3(8.8, 0, -5.2))
	# jack-o'-lanterns lighting the ring edge
	for p in [Vector3(-6.4, 0, -3.6), Vector3(6.0, 0, -3.4), Vector3(-8.4, 0, 0.6), Vector3(8.4, 0, 0.9), Vector3(0.6, 0, -6.2)]:
		_pumpkin(p, rng.randf_range(0.75, 0.95), true)
	# pumpkins and vines along both lane edges
	for side in [-1.0, 1.0]:
		var zl: float = -2.0 if side < 0 else 2.15
		_vine_row(zl, side)
	for i in 18:
		var p := Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-9.5, -2.6))
		if absf(p.x) < 4.0 and p.z > -5.0:
			continue
		_pumpkin(p, rng.randf_range(0.35, 0.7), false)
	# foreground: a pumpkin cluster bottom-left, a broken wheelbarrow bottom-right
	_pumpkin(Vector3(-4.3, 0, 3.15), 0.95, true)
	_pumpkin(Vector3(-3.35, 0, 3.55), 0.6, false)
	_pumpkin(Vector3(-4.9, 0, 2.5), 0.55, false)
	_wheelbarrow(Vector3(4.1, 0, 3.0))
	_front_vine()
	_tree(Vector3(-13.5, 0, -6.5))
	_tree(Vector3(13.0, 0, -8.0))
	_barn(Vector3(-12.5, 0, -23.0))
	var fm := MeshInstance3D.new()
	fm.mesh = faces.commit()
	var gm := ShaderMaterial.new()
	gm.shader = GLOW_SH
	_stage(gm)
	fm.material_override = gm
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fm.set_meta("keep", true)
	add_child(fm)
	_prop_commit()
	grass({"count": 1400, "rect": Rect2(-16, -10.5, 32, 15), "root": Color("#2A3A22"), "tip": Color("#8A8A50"), "smin": 0.8, "smax": 1.5,
		"skip": func(x, z): return absf(x) < 9.0 and z > -9.0})
	# soil clods and straw along the furrows, never in the lane
	litter({"count": 46, "rect": Rect2(-11, -6, 22, 10), "kinds": ["pebble"], "scale": 1.0, "cols": [Color("#5A4434"), Color("#6A5040"), Color("#4A3A2E")], "skip": func(x, z): return absf(z - 0.1) < 1.5 and absf(x) < 6.0})
	litter({"count": 16, "rect": Rect2(-12, -8, 24, 11.5), "kinds": ["straw", "leaf"], "cols": [Color("#C8A04A"), Color("#B8702E"), Color("#8A4A2A")], "skip": func(x, z): return absf(z - 0.1) < 1.6 and absf(x) < 5.0})
	skyline(-40.0, 0.5, 7.0, Color("#141838"), "trees", 21)
	skyline(-58.0, 0.5, 11.0, Color("#20245A"), "hills", 22)

# ---- vertex-coloured mesh helper -------------------------------------------------
func _vc(st: SurfaceTool, mesh: Mesh, xf: Transform3D, col: Color, uv := Vector2.ZERO) -> void:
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
		st.set_uv2(Vector2.ZERO)
		st.set_normal((nb * n[i]).normalized())
		st.add_vertex(xf * v[i])

# ---- pumpkins --------------------------------------------------------------------
func _pumpkin(at: Vector3, s: float, lit: bool) -> void:
	var col := Color("#F07A1E") if rng.randf() > 0.25 else Color("#E89A30")
	if not lit and rng.randf() < 0.15:
		col = Color("#C8C0A0")  # a pale ghost pumpkin now and then
	var m := mat(col.darkened(0.45), col.lightened(0.05), at.y, at.y + 1.1 * s, 0.5)
	var ry := atan2(CAM.x - at.x, CAM.z - at.z) if lit else rng.randf() * TAU
	# ribbed lobes round a core, with deep grooves between them
	var nl := 10 if s > 0.6 else 8
	var seg := 10 if s > 0.6 else 8
	for k in nl:
		var a := TAU * k / nl + ry + 0.31
		ball(at + Vector3(cos(a) * 0.33 * s, 0.48 * s, sin(a) * 0.33 * s), 0.46 * s, m, Vector3(0.52 * 10.0 / nl, 0.98, 0.62), seg, Vector3(0, -a, 0), lit or s > 0.7)
	ball(at + Vector3(0, 0.48 * s, 0), 0.6 * s, mat(col.darkened(0.6), col.darkened(0.25), at.y, at.y + 1.0 * s, 0.6), Vector3(1, 0.8, 1), 10, Vector3.ZERO, false)
	# curly stem and a little tendril
	var sm := mat(Color("#4A5A26"), Color("#8A9A4A"), at.y + 0.8 * s, at.y + 1.3 * s, 0.85)
	tube(at + Vector3(0, 0.86 * s, 0), [Vector3.ZERO, Vector3(0.03, 0.14, 0.01) * s, Vector3(0.12, 0.26, 0.05) * s, Vector3(0.22, 0.27, 0.1) * s], [0.085 * s, 0.065 * s, 0.05 * s, 0.035 * s], sm, 6, false)
	var pts := []
	var rad := []
	for k in 9:
		var a := k * 0.9
		pts.append(Vector3(0.05 + cos(a) * 0.08 + k * 0.03, 0.18 + k * 0.012, sin(a) * 0.08) * s)
		rad.append(0.012 * s)
	tube(at + Vector3(0, 0.86 * s, 0), pts, rad, sm, 4, false)
	if lit:
		_face(at + Vector3(0, 0.48 * s, 0), s, ry)
		lamp(at + Vector3(0, 0.6 * s, 0) + Basis(Vector3.UP, ry) * Vector3(0, 0, 0.9 * s), Color(1.0, 0.55, 0.2), 1.6, 3.5)

## A carved face that follows the pumpkin's curve: glowing cut-outs, each in
## a slightly bigger pale "cut wall" so the carving reads as real depth.
func _face(c: Vector3, s: float, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	var ph := rng.randf()
	var fire := Color(1.0, 0.62, 0.16, ph)
	var flesh := Color(0.85, 0.5, 0.18, ph)
	var r := 0.63 * s
	var put := func(mesh: Mesh, ang: float, pit: float, rot_z: float, scl: Vector3):
		var d := b * Vector3(sin(ang) * cos(pit), sin(pit) * 0.8, cos(ang) * cos(pit))
		var basis := Basis.looking_at(-d, Vector3.UP).rotated(d.normalized(), rot_z)
		_vc(faces, mesh, Transform3D(basis * Basis.from_scale(scl * Vector3(1.3, 1.3, 1.0)), c + d * (r - 0.012 * s)), flesh, Vector2(0.5, 0))
		_vc(faces, mesh, Transform3D(basis * Basis.from_scale(scl), c + d * (r + 0.006 * s)), fire, Vector2(3.0, 0))
	var tri := PrismMesh.new()
	tri.size = Vector3(1, 1, 0.04)
	var bx := BoxMesh.new()
	bx.size = Vector3(1, 1, 0.04)
	for sx in [-1.0, 1.0]:
		put.call(tri, sx * 0.36, 0.22, 0.0, Vector3(0.24, 0.2, 1) * s)
	put.call(tri, 0.0, 0.02, 0.0, Vector3(0.1, 0.09, 1) * s)
	# jagged grin: segments along a smile, two teeth left standing
	for k in 7:
		var t := (k - 3.0) / 3.0
		var tall := 0.07 if k == 2 or k == 4 else 0.13
		put.call(bx, t * 0.5, -0.24 + t * t * 0.1 + (0.03 if tall < 0.1 else 0.0), -t * 0.35, Vector3(0.075, tall, 1) * s)

func _corn(at: Vector3, h: float) -> void:
	var stalk := mat(Color("#4A4232"), Color("#9A8A5A"), 0, h, 0.85)
	cyl(at + Vector3(0, h * 0.5, 0), 0.035, 0.06, h, stalk, 5, Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06)), false)
	var leaf := CylinderMesh.new()
	leaf.top_radius = 0.0
	leaf.bottom_radius = 0.09
	leaf.height = 1.1
	leaf.radial_segments = 4
	leaf.rings = 1
	for k in 5:
		var y := h * (0.25 + k * 0.14)
		var a := rng.randf() * TAU
		var droop := rng.randf_range(0.9, 1.5)
		var b := Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), -droop)
		_place(leaf, stalk, at + Vector3(0, y, 0) + b * Vector3(0, 0.5, 0), (Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), -droop)).get_euler(), Vector3(1, 1, 0.22), false)
	for k in 3:
		cyl(at + Vector3(0, h + 0.15, 0), 0.0, 0.015, 0.4, mat(Color("#B8A060"), Color("#E0C880"), 0, 9, 0.8), 3, Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)), false)
	if rng.randf() > 0.5:
		ball(at + Vector3(0.1, h * 0.6, 0.05), 0.08, mat(Color("#8A7A3A"), Color("#C8B060"), 0, 9, 0.7), Vector3(1, 2.4, 1), 6, Vector3(0.3, 0, 0.3), false)

# ---- vines -----------------------------------------------------------------------
## A low vine curling across the very front, below the fighters' feet.
func _front_vine() -> void:
	var stem := mat(Color("#2E4A22"), Color("#5A7A32"), 0, 0.3, 0.8)
	var leaf := mat(Color("#3A6A2E"), Color("#6AA04A"), 0, 0.3, 0.6)
	var pts := []
	var rad := []
	var x := -3.6
	while x < 3.4:
		pts.append(Vector3(x, ground_y(x, 3.35 + 0.2 * sin(x * 1.7)) + 0.04, 3.35 + 0.2 * sin(x * 1.7)))
		rad.append(0.035)
		x += 0.3
	tube(Vector3.ZERO, pts, rad, stem, 5, false)
	for i in range(2, pts.size() - 1, 3):
		var p: Vector3 = pts[i]
		_leaf(p + Vector3(0, 0, rng.randf_range(-0.2, 0.25)), rng.randf_range(1.1, 1.5), leaf)
		if rng.randf() < 0.6:
			_tendril(p, 1.0)
	_pumpkin(Vector3(-1.2, ground_y(-1.2, 3.7), 3.7), 0.42, false)
	_pumpkin(Vector3(1.9, ground_y(1.9, 3.6), 3.6), 0.36, false)


func _vine_row(zl: float, side: float) -> void:
	var stem := mat(Color("#2E4A22"), Color("#5A7A32"), 0, 0.3, 0.8)
	var leaf := mat(Color("#3A6A2E"), Color("#6AA04A"), 0, 0.3, 0.6)
	var leaf2 := mat(Color("#4A7A32"), Color("#80B058"), 0, 0.3, 0.6)
	for seg in [[-11.0, -5.2], [5.2, 11.0]]:
		var x: float = seg[0]
		var pts := []
		var rad := []
		var wob := rng.randf() * TAU
		while x < seg[1]:
			var z := zl + side * (0.35 * sin(x * 1.3 + wob) + 0.15 * sin(x * 3.1))
			pts.append(Vector3(x, 0.05 + 0.03 * sin(x * 4.0), z))
			rad.append(0.035)
			x += 0.35
		tube(Vector3.ZERO, pts, rad, stem, 5, false)
		for i in range(1, pts.size() - 1, 2):
			var p: Vector3 = pts[i]
			var lm := leaf if i % 4 == 1 else leaf2
			_leaf(p + Vector3(rng.randf_range(-0.1, 0.1), 0.0, side * rng.randf_range(0.15, 0.4)), rng.randf_range(1.2, 1.7), lm)
			if rng.randf() < 0.45:
				_tendril(p, side)
		# pumpkins growing on the vine, kept low and off the fighters' feet
		for k in 2:
			var px := lerpf(seg[0], seg[1], 0.25 + k * 0.5) + rng.randf_range(-0.6, 0.6)
			var ps := rng.randf_range(0.45, 0.62) if side < 0 else rng.randf_range(0.38, 0.5)
			_pumpkin(Vector3(px, 0, zl + side * 0.55), ps, false)

## A big pumpkin leaf: five lobes with toothed edges round a notch at the
## stalk, cupped and curling up at the rim, wavy, creased along the veins,
## some older ones yellowing at the edges. Built into the faces mesh (no
## shadow casting, so it costs no draw); veins are drawn by its shader.
func _leaf(at: Vector3, s: float, _m: ShaderMaterial = null) -> void:
	var ry := rng.randf() * TAU
	var b := Basis(Vector3.UP, ry) * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.12))
	var L := 0.42 * s
	var lift := 0.1 * s
	var A := 20
	var FR := [0.0, 0.38, 0.72, 1.0]
	var dark: Color = [Color("#24481E"), Color("#2C5424"), Color("#33602A")][rng.randi() % 3]
	var lite_c := Color("#6E9E46")
	var old := rng.randf() < 0.3
	var curl := rng.randf_range(0.05, 0.22)
	var sd := rng.randf() * 30.0
	var P := PackedVector3Array(); var C := PackedColorArray(); var U2 := PackedVector2Array()
	var cols := A + 1
	for k in FR.size():
		var f: float = FR[k]
		for j in cols:
			var u := float(j) / A
			var th := lerpf(-PI + 0.28, PI - 0.28, u) + PI * 0.5
			var lf := absf(fmod(u * 5.0, 1.0) - 0.5) * 2.0   # 0 at a lobe's centre line, 1 in the sinus
			var R := L * (1.0 - 0.38 * pow(lf, 1.3)) * (1.0 + 0.045 * sin(u * 5.0 * TAU * 3.0) * f)
			var r := R * f
			var y := lift * (1.0 - f) * 0.6 + 0.15 * L * f * f + curl * L * pow(f, 3.0)
			y += 0.05 * L * f * sin(u * 5.0 * TAU + sd)
			y -= 0.03 * L * f * (1.0 - smoothstep(0.0, 0.3, 1.0 - lf)) * 0.0
			y -= 0.028 * L * f * (1.0 - smoothstep(0.0, 0.35, lf))   # crease along the main vein
			P.append(at + b * Vector3(cos(th) * r, y, sin(th) * r))
			var col := dark.lerp(lite_c, clampf(0.15 + 0.45 * f + 0.25 * _nz(Vector3(u * 6.0, f * 3.0, sd)), 0.0, 1.0))
			if old:
				col = col.lerp(Color("#A8963E"), smoothstep(0.7, 1.0, f) * (0.5 + 0.5 * _nz(Vector3(u * 9.0, sd, 0))))
				col = col.lerp(Color("#5A4426"), smoothstep(0.72, 0.8, _nz(Vector3(u * 14.0, f * 6.0, sd))) * 0.7)
			C.append(_lin(col, lerpf(0.6, 1.0, f) * lerpf(1.0, 0.75, lf * f)))
			U2.append(Vector2(u, f))
	var ix := PackedInt32Array()
	for r in FR.size() - 1:
		for j in A:
			var a0 := r * cols + j
			ix.append_array(PackedInt32Array([a0, a0 + 1, a0 + cols, a0 + 1, a0 + 1 + cols, a0 + cols]))
	_face_mesh(P, C, U2, ix, Vector3.UP)
	# stalk down to the vine
	P = PackedVector3Array(); C = PackedColorArray(); U2 = PackedVector2Array()
	var c0 := at + b * Vector3(0, lift * 0.6, 0)
	var c1 := at + Vector3(0, 0.02, 0) - b * Vector3(0, 0, -L * 0.25)
	for k in 3:
		var t := float(k) / 2.0
		var c := c0.lerp(c1, t) + Vector3(0, 0.03 * sin(t * PI), 0)
		for j in 4:
			var a := TAU * j / 4.0
			P.append(c + Vector3(cos(a), 0, sin(a)) * 0.014 * s)
			C.append(_lin(Color("#5A8A3A"), 0.9))
			U2.append(Vector2(0.1, 0.5))
	ix = PackedInt32Array()
	for r in 2:
		for j in 4:
			var a0 := r * 4 + j
			var b0 := r * 4 + (j + 1) % 4
			ix.append_array(PackedInt32Array([a0, b0, a0 + 4, b0, b0 + 4, a0 + 4]))
	_face_mesh(P, C, U2, ix, Vector3.ZERO)

## Triangles into the faces mesh as leaf material, with smooth normals that
## agree with the winding (hint: the side the normals face, ZERO = outward).
func _face_mesh(P: PackedVector3Array, C: PackedColorArray, U2: PackedVector2Array, ix: PackedInt32Array, hint: Vector3) -> void:
	var N := _normals(P, ix, hint)
	for k in ix:
		faces.set_color(C[k])
		faces.set_uv(Vector2(0.0, 1.0))
		faces.set_uv2(U2[k])
		faces.set_normal(N[k])
		faces.add_vertex(P[k])

## Smooth normals consistent with Godot's winding; flips the winding in ix
## (in place) when the normals came out facing away from hint.
func _normals(P: PackedVector3Array, ix: PackedInt32Array, hint: Vector3) -> PackedVector3Array:
	var N := PackedVector3Array()
	N.resize(P.size())
	for t in range(0, ix.size(), 3):
		var a := P[ix[t]]
		var fn := (P[ix[t + 2]] - a).cross(P[ix[t + 1]] - a)
		N[ix[t]] += fn
		N[ix[t + 1]] += fn
		N[ix[t + 2]] += fn
	var ctr := Vector3.ZERO
	for p in P:
		ctr += p
	ctr /= maxf(1.0, P.size())
	var score := 0.0
	for i in P.size():
		N[i] = N[i].normalized() if N[i].length_squared() > 1e-12 else Vector3.UP
		score += N[i].dot(hint if hint != Vector3.ZERO else P[i] - ctr)
	if score < 0.0:
		for t in range(0, ix.size(), 3):
			var k := ix[t + 1]
			ix[t + 1] = ix[t + 2]
			ix[t + 2] = k
		for i in N.size():
			N[i] = -N[i]
	return N

func _nz(p: Vector3) -> float:
	return _fn.get_noise_3dv(p) * 0.5 + 0.5

static func _lin(c: Color, a := 1.0) -> Color:
	var l := c.srgb_to_linear()
	l.a = a
	return l

# ---- prop mesh (hay bales, burlap head) -------------------------------------------
func _padd(P: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, U2: PackedVector2Array, ix: PackedInt32Array) -> void:
	var off: int = _pa.v.size()
	_pa.v.append_array(P)
	_pa.n.append_array(N)
	_pa.c.append_array(C)
	_pa.u.append_array(U)
	_pa.u2.append_array(U2)
	for k in ix:
		_pa.i.append(k + off)

## Any kit mesh into the prop mesh, coloured lo..hi by height.
func _pkit(mesh: Mesh, xf: Transform3D, lo: Color, hi: Color, y0: float, y1: float, mid: float) -> void:
	var arr := mesh.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var NN: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx = arr[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for i in V.size():
		var w := xf * V[i]
		P.append(w)
		N.append((nb * NN[i]).normalized())
		var t := clampf((w.y - y0) / maxf(0.001, y1 - y0), 0.0, 1.0)
		C.append(_lin(lo.lerp(hi, t * (0.8 + 0.4 * _nz(w * 4.0))), lerpf(0.6, 1.0, clampf(NN[i].y * 0.5 + 0.5, 0.0, 1.0))))
		U.append(Vector2(mid, 0))
		U2.append(Vector2.ZERO)
	var ix := PackedInt32Array()
	if idx == null or (idx as PackedInt32Array).is_empty():
		for i in V.size():
			ix.append(i)
	else:
		ix = idx
	_padd(P, N, C, U, U2, ix)

func _prop_commit() -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _pa.v
	arr[Mesh.ARRAY_NORMAL] = _pa.n
	arr[Mesh.ARRAY_COLOR] = _pa.c
	arr[Mesh.ARRAY_TEX_UV] = _pa.u
	arr[Mesh.ARRAY_TEX_UV2] = _pa.u2
	arr[Mesh.ARRAY_INDEX] = _pa.i
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = PROP
	_stage(m, true)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.set_meta("keep", true)
	add_child(mi)

func _tendril(at: Vector3, side: float) -> void:
	var pts := []
	var rad := []
	var a0 := rng.randf() * TAU
	for k in 12:
		var a := a0 + k * 0.75
		var rr := 0.12 - k * 0.007
		pts.append(Vector3(cos(a) * rr + k * 0.02, 0.04 + k * 0.012, sin(a) * rr + side * k * 0.015))
		rad.append(0.009)
	tube(at, pts, rad, mat(Color("#4A6A2A"), Color("#7A9A3A"), 0, 0.3, 0.8), 4, false)

# ---- farm ------------------------------------------------------------------------
func _bales(at: Vector3) -> void:
	_bale(at + Vector3(-0.2, 0, 0), 0.3)
	_bale(at + Vector3(0.9, 0, 1.0), -0.2)
	_bale(at + Vector3(0.35, 0.9, 0.5), 0.1)
	_pumpkin(at + Vector3(0.35, 1.8, 0.5), 0.55, true)
	hay_clump(at + Vector3(-1.4, 0, 1.2), 0.8)

## A hay bale: pale straw (not orange), soft rounded edges, the straw
## bulging between two twine bands that bite into it, a slight sag on top,
## bristly cut ends, loose wisps sticking out, dirt soaked up at the foot.
func _bale(at: Vector3, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	var size := Vector3(1.8, 0.9, 1.0)
	var rr := 0.17
	var bm := BoxMesh.new()
	bm.size = size
	bm.subdivide_width = 10
	bm.subdivide_height = 5
	bm.subdivide_depth = 6
	var arr := bm.get_mesh_arrays()
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var NN: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var h := size * 0.5 - Vector3(rr, rr, rr)
	var sd := rng.randf() * 20.0
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var base := at + Vector3(0, 0.45, 0)
	for i in V.size():
		var v := V[i]
		var c := Vector3(clampf(v.x, -h.x, h.x), clampf(v.y, -h.y, h.y), clampf(v.z, -h.z, h.z))
		var d := v - c
		if d.length() < 0.0001:
			d = NN[i]
		var n0 := d.normalized()
		v = c + n0 * rr
		var side := 1.0 - absf(n0.x)
		var g := 0.0
		for x0 in [-0.45, 0.45]:
			g = maxf(g, 1.0 - smoothstep(0.03, 0.09, absf(v.x - x0)))
		g *= side
		v -= n0 * 0.035 * g
		v += n0 * side * 0.025 * (1.0 - g) * sin(clampf((absf(v.x) - 0.45) / 0.45, -1.0, 1.0) * PI * 0.5 + PI * 0.5)
		v += n0 * 0.014 * (_nz(v * 5.0 + Vector3(sd, 0, 0)) - 0.5) * 2.0
		if v.y > 0.0:
			v.y -= 0.025 * (1.0 - pow(v.x / 0.9, 2.0)) * (v.y / 0.45)
		P.append(base + b * v)
		N.append(b * n0)
		var t := clampf(v.y / 0.9 + 0.5, 0.0, 1.0)
		var col := Color("#C9C690").lerp(Color("#FBF8DA"), t * 0.65 + _nz(v * 2.5 + Vector3(0, sd, 0)) * 0.35)
		col = col.lerp(Color("#B4BA84"), smoothstep(0.62, 0.8, _nz(v * 1.7 + Vector3(sd, sd, 0))) * 0.35)
		C.append(_lin(col, clampf(1.0 - g * 0.55, 0.0, 1.0)))
		U.append(Vector2(0.0, v.x))
		U2.append(Vector2(v.y, v.z))
	_padd(P, N, C, U, U2, ix)
	# loose wisps poking out of the faces
	P = PackedVector3Array(); N = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	var wi := PackedInt32Array()
	for k in 26:
		var face := rng.randi() % 3
		var o: Vector3
		var nd: Vector3
		match face:
			0:
				o = Vector3(rng.randf_range(-0.85, 0.85), 0.43, rng.randf_range(-0.45, 0.45)); nd = Vector3.UP
			1:
				o = Vector3(rng.randf_range(-0.85, 0.85), rng.randf_range(-0.35, 0.4), 0.5); nd = Vector3.BACK
			_:
				o = Vector3(0.9 * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-0.35, 0.4), rng.randf_range(-0.45, 0.45)); nd = Vector3(signf(o.x), 0, 0)
		if absf(absf(o.x) - 0.45) < 0.08:
			continue
		var dir := (nd * 0.6 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.6), rng.randf_range(-1, 1)) * 0.6).normalized()
		var ln := rng.randf_range(0.12, 0.26)
		var wv := dir.cross(nd if absf(dir.dot(nd)) < 0.95 else Vector3.RIGHT).normalized() * 0.012
		var p0 := base + b * (o - dir * 0.03)
		var p1 := base + b * (o + dir * ln)
		var i0 := P.size()
		for q in [p0 - b * wv, p0 + b * wv, p1 + b * wv * 0.3, p1 - b * wv * 0.3]:
			P.append(q)
			N.append(b * nd)
			C.append(_lin(Color("#F4E8B4").lerp(Color("#D2C48A"), rng.randf()), 1.0))
			U.append(Vector2(1.0, 0))
			U2.append(Vector2.ZERO)
		wi.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
	_padd(P, N, C, U, U2, wi)

func _scarecrow(at: Vector3) -> void:
	var wood := mat(Color("#4E3A2A"), Color("#6A5038"), 0, 4, 0.85)
	box(at + Vector3(0, 1.6, 0), Vector3(0.16, 3.2, 0.16), wood, Vector3.ZERO, 0.04)
	box(at + Vector3(0, 2.5, 0), Vector3(2.4, 0.14, 0.14), wood, Vector3.ZERO, 0.04)
	# patched denim overalls over a red plaid shirt
	var denim := mat(Color("#2E4A7A"), Color("#4A6AA0"), 1.4, 2.8, 0.95)
	box(at + Vector3(0, 2.15, 0), Vector3(0.95, 1.05, 0.5), mat(Color("#8A2A26"), Color("#B8443A"), 1.6, 2.8, 0.9), Vector3(0, 0, 0.04), 0.15)
	box(at + Vector3(0, 1.85, 0.03), Vector3(0.98, 0.7, 0.52), denim, Vector3(0, 0, 0.04), 0.12)
	box(at + Vector3(0, 2.3, 0.25), Vector3(0.6, 0.45, 0.06), denim, Vector3(0, 0, 0.04), 0.03)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * 0.22, 2.55, 0.25), Vector3(0.09, 0.4, 0.04), denim, Vector3(0, 0, sx * -0.08), 0.01)
		box(at + Vector3(sx * 0.18, 1.3, 0.0), Vector3(0.34, 0.5, 0.38), denim, Vector3(0, 0, sx * 0.08), 0.1)
		cyl(at + Vector3(sx * 0.2, 1.0, 0.0), 0.06, 0.16, 0.3, mat(Color("#C8A040"), Color("#F0D070"), 0.8, 1.2, 0.9), 6, Vector3(0, 0, 0))
	box(at + Vector3(0.22, 1.95, 0.3), Vector3(0.22, 0.2, 0.02), mat(Color("#C8A040"), Color("#E0C060")), Vector3(0, 0, 0.2), 0.01)
	box(at + Vector3(-0.25, 1.68, 0.3), Vector3(0.18, 0.18, 0.02), mat(Color("#A84A3A"), Color("#C8604A")), Vector3(0, 0, -0.15), 0.01)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * 0.85, 2.45, 0), Vector3(0.7, 0.32, 0.32), mat(Color("#8A2A26"), Color("#B8443A"), 2, 3, 0.9), Vector3(0, 0, sx * 0.1), 0.12)
		# straw tufts poking out of the cuffs
		for k in 5:
			cyl(at + Vector3(sx * (1.28 + rng.randf() * 0.06), 2.43 + rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1)), 0.006, 0.02, rng.randf_range(0.2, 0.32), mat(Color("#C8A040"), Color("#F0D070"), 2.2, 2.7, 0.9), 3, Vector3(rng.randf_range(-0.4, 0.4), 0, sx * (PI * 0.5 + rng.randf_range(-0.4, 0.4))), false)
	# collar straw
	for k in 9:
		var a := TAU * k / 9.0
		cyl(at + Vector3(cos(a) * 0.18, 2.72, sin(a) * 0.14), 0.006, 0.02, 0.24, mat(Color("#C8A040"), Color("#F0D070"), 2.5, 3.0, 0.9), 3, Vector3(sin(a) * 0.6, 0, -cos(a) * 0.6), false)
	# burlap sack head with stitched eyes and mouth, cinched with twine
	_pkit(lumpy(_sphere(0.42, 14), 0.04, 5.0, 2), Transform3D(Basis.from_scale(Vector3(1, 1.05, 0.95)), at + Vector3(0, 3.18, 0)), Color("#7A6040"), Color("#C8A878"), at.y + 2.8, at.y + 3.6, 2.0)
	torus(at + Vector3(0, 2.86, 0), 0.16, 0.2, mat(Color("#5A3A22")), Vector3.ZERO, 12)
	var thread := mat(Color("#1E1A22"))
	for sx in [-1.0, 1.0]:
		var e := at + Vector3(sx * 0.15, 3.28, 0.38)
		box(e, Vector3(0.12, 0.025, 0.02), thread, Vector3(0, 0, 0.78), 0.005, false)
		box(e, Vector3(0.12, 0.025, 0.02), thread, Vector3(0, 0, -0.78), 0.005, false)
	tube(at + Vector3(0, 3.06, 0.37), [Vector3(-0.17, 0.04, -0.02), Vector3(0, -0.03, 0.02), Vector3(0.17, 0.04, -0.02)], [0.015, 0.015, 0.015], thread, 4, false)
	for k in 5:
		var x := -0.12 + k * 0.06
		box(at + Vector3(x, 3.05 + 0.05 * pow(x / 0.17, 2.0), 0.39), Vector3(0.012, 0.07, 0.015), thread, Vector3.ZERO, 0.004, false)
	var hat := mat(Color("#3E2E22"), Color("#5A4632"), 3.4, 4.2, 0.9)
	cyl(at + Vector3(0, 3.52, 0), 0.75, 0.75, 0.05, hat, 16, Vector3(0.08, 0, 0))
	cyl(at + Vector3(0, 3.85, 0), 0.08, 0.36, 0.7, hat, 14, Vector3(0.08, 0, 0.1))
	torus(at + Vector3(0, 3.6, 0.02), 0.32, 0.37, mat(Color("#7A2A6A")), Vector3(0.08, 0, 0), 14)
	var crow := mat(Color("#14121C"), Color("#2E2A3A"), 0, 9, 0.5)
	ball(at + Vector3(1.0, 2.68, 0), 0.16, crow, Vector3(1.4, 1, 0.9), 8)
	ball(at + Vector3(1.18, 2.82, 0), 0.1, crow, Vector3.ONE, 8)
	box(at + Vector3(0.82, 2.66, 0), Vector3(0.25, 0.04, 0.12), crow, Vector3(0, 0, 0.3), 0.01)
	cyl(at + Vector3(1.32, 2.81, 0), 0.0, 0.035, 0.12, mat(Color("#E8A030")), 5, Vector3(0, 0, -PI * 0.5))
	ball(at + Vector3(1.24, 2.85, 0.07), 0.018, glowmat(Color(1.0, 0.85, 0.3), 2.0), Vector3.ONE, 4, Vector3.ZERO, false)

func _wheelbarrow(at: Vector3) -> void:
	# tipped on its side with a cracked tray, a loose wheel and spilled pumpkins
	var tray := mat(Color("#5A3E30"), Color("#8A3A2E"), at.y, at.y + 0.7, 0.6)
	var rust := mat(Color("#4A2E22"), Color("#7A4A2E"), at.y, at.y + 0.7, 0.9)
	box(at + Vector3(0, 0.36, 0), Vector3(1.1, 0.08, 0.72), tray, Vector3(0.1, 0.4, 1.15), 0.03)
	box(at + Vector3(-0.32, 0.22, -0.05), Vector3(0.08, 0.42, 0.72), tray, Vector3(0.1, 0.4, 0.25), 0.03)
	box(at + Vector3(0.36, 0.5, 0.1), Vector3(0.08, 0.3, 0.6), rust, Vector3(0.2, 0.4, 0.9), 0.02)
	var wood := mat(Color("#4E3A2A"), Color("#7A5E42"), at.y, at.y + 0.5, 0.85)
	for sz in [-1.0, 1.0]:
		box(at + Vector3(0.75, 0.08, sz * 0.28), Vector3(1.3, 0.07, 0.07), wood, Vector3(0, 0.35 + sz * 0.08, 0.05), 0.02)
	torus(at + Vector3(-0.85, 0.24, 0.55), 0.14, 0.24, mat(Color("#1E1E22"), Color("#3A3A40")), Vector3(PI * 0.5, 0.6, 0.2), 16)
	cyl(at + Vector3(-0.85, 0.24, 0.55), 0.05, 0.05, 0.1, rust, 8, Vector3(PI * 0.5, 0.6, 0.2))
	_pumpkin(at + Vector3(-0.05, 0, 0.45), 0.42, false)
	_pumpkin(at + Vector3(0.55, 0, -0.35), 0.36, false)

func _barn(at: Vector3) -> void:
	var ry := 0.4
	var b := Basis(Vector3.UP, ry)
	var red := mat(Color("#B8302A"), Color("#E04A3A"), at.y, at.y + 6, 0.85)
	var white := mat(Color("#E8E4EE"), Color("#FFFFFF"), at.y, at.y + 7, 0.7)
	box(at + Vector3(0, 2.5, 0), Vector3(7, 5, 5), red, Vector3(0, ry, 0), 0.1, false)
	for k in 14:
		box(at + b * Vector3(-3.25 + k * 0.5, 2.5, 2.52), Vector3(0.05, 4.9, 0.04), mat(Color("#7A1E1E")), Vector3(0, ry, 0), 0.01, false)
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(7.8, 2.6, 5.6)
	roof.mesh = pr
	roof.material_override = mat(Color("#22202E"), Color("#3A3848"), 5.0, 7.6, 0.8)
	roof.position = at + Vector3(0, 6.3, 0)
	roof.rotation.y = ry
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(roof)
	# white trim, big doors with a white X, a lit hayloft door
	var front := at + b * Vector3(0, 0, 2.56)
	for sx in [-1.0, 1.0]:
		box(front + b * Vector3(sx * 3.45, 2.5, 0), Vector3(0.18, 5.0, 0.08), white, Vector3(0, ry, 0), 0.02, false)
	box(front + b * Vector3(0, 4.95, 0), Vector3(7.0, 0.16, 0.08), white, Vector3(0, ry, 0), 0.02, false)
	box(front + b * Vector3(0, 1.4, 0.02), Vector3(2.8, 2.8, 0.06), mat(Color("#A02A26"), Color("#C83C34"), at.y, at.y + 3, 0.85), Vector3(0, ry, 0), 0.02, false)
	for k in 2:
		var dc := front + b * Vector3(-0.7 + k * 1.4, 1.4, 0.06)
		box(dc, Vector3(1.4, 2.8, 0.05), white, Vector3(0, ry, 0), 0.01, false)
		box(dc + b * Vector3(0, 0, 0.03), Vector3(1.22, 2.62, 0.05), mat(Color("#A02A26"), Color("#C83C34"), at.y, at.y + 3, 0.85), Vector3(0, ry, 0), 0.01, false)
		for sg in [-1.0, 1.0]:
			box(dc + b * Vector3(0, 0, 0.06), Vector3(0.14, 2.85, 0.05), white, Vector3(0, ry, 0), 0.01, false).rotate_object_local(Vector3(0, 0, 1), sg * 0.46)
	box(front + b * Vector3(0, 3.9, 0.03), Vector3(1.3, 1.1, 0.05), glowmat(Color(1.0, 0.72, 0.32), 3.0), Vector3(0, ry, 0), 0.02, false)
	box(front + b * Vector3(0, 3.9, 0.06), Vector3(1.5, 0.12, 0.05), white, Vector3(0, ry, 0), 0.01, false)
	box(front + b * Vector3(0, 4.45, 0.06), Vector3(1.5, 0.12, 0.05), white, Vector3(0, ry, 0), 0.01, false)
	box(front + b * Vector3(0, 4.75, 0.5), Vector3(0.12, 0.12, 1.0), white, Vector3(0, ry, 0), 0.01, false)
	# weathervane: a rooster over an arrow on the ridge
	var iron := mat(Color("#14141C"), Color("#2A2A34"), 0, 12, 0.5)
	var top := at + Vector3(0, 7.6, 0)
	cyl(top + Vector3(0, 0.6, 0), 0.03, 0.04, 1.2, iron, 5, Vector3.ZERO, false)
	box(top + Vector3(0, 1.0, 0), Vector3(1.0, 0.04, 0.04), iron, Vector3(0, ry + 0.6, 0), 0.01, false)
	cyl(top + Vector3(0, 1.0, 0) + Basis(Vector3.UP, ry + 0.6) * Vector3(0.55, 0, 0), 0.0, 0.08, 0.16, iron, 4, Vector3(0, ry + 0.6, -PI * 0.5), false)
	ball(top + Vector3(0, 1.35, 0), 0.16, iron, Vector3(1.4, 1.0, 0.3), 8, Vector3(0, ry + 0.6, 0), false)
	ball(top + Vector3(0, 1.55, 0) + Basis(Vector3.UP, ry + 0.6) * Vector3(0.16, 0, 0), 0.08, iron, Vector3(1, 1, 0.4), 6, Vector3(0, ry + 0.6, 0), false)
	box(top + Vector3(0, 1.48, 0) + Basis(Vector3.UP, ry + 0.6) * Vector3(-0.22, 0, 0), Vector3(0.16, 0.26, 0.03), iron, Vector3(0, ry + 0.6, 0.4), 0.01, false)

func _tree(at: Vector3) -> void:
	var bark := mat(Color("#1E1A28"), Color("#3A3048"), 0, 7, 0.9)
	tube(at, [Vector3.ZERO, Vector3(0.3, 2.5, 0), Vector3(-0.2, 5.0, 0.1), Vector3(0.4, 6.5, 0)], [0.55, 0.32, 0.22, 0.1], bark, 8)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		var s := Vector3(0.0, rng.randf_range(3.0, 5.5), 0)
		tube(at + s, [Vector3.ZERO, Vector3(cos(a) * 1.0, 0.7, sin(a) * 0.6), Vector3(cos(a) * 2.0, 0.9 + rng.randf(), sin(a) * 1.0)], [0.14, 0.08, 0.03], bark, 5)
