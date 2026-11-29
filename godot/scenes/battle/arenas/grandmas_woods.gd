# Grandma's Woods (art-review pass): a sunny clearing in a friendly wood at golden
# afternoon. Low warm sun from back-right with dappled shade, grandma's cottage
# brought into frame (fish-scale clay shingles with mossy lower rows, stone
# chimney with smoke, flower boxes, a porch with a rocking chair), a stepping
# stone path to her door, a picket fence along the back of the meadow, a laundry
# line of patchwork quilts, leafy trees built from alpha leaf cards with ridged
# bark and roots, a darker clover and wildflower band in front, a mossy log and a
# fern clump framing the bottom corners.
extends ArenaKit

const LEAF := preload("res://shaders/arenas/grandmas_woods_leaf.gdshader")
static var _leaf_tex: ImageTexture

var _cards: Array = []    # [Transform3D, Color]
var _bark: ShaderMaterial

func theme() -> Dictionary:
	return {
		"shafts": {"count": 3, "col": Color(1.0, 0.85, 0.55), "alpha": 0.085, "x": Vector2(-10.0, 10.0), "z": Vector2(-11.0, -5.0), "w": Vector2(0.9, 2.0), "len": 17.0},
		"exposure": 0.96,
		"fog_amt": 0.42, "fog_begin": 24.0, "fog_end": 72.0, "fog_sky": 0.15,
		"grime_col": Color(0.28, 0.25, 0.18),
		"grime": 0.4,
		"stage": {"c": Vector3(0, 0, -1.0), "r": Vector2(6.0, 18.0), "dark": 0.35, "tint": Color(0.75, 0.82, 0.9)},
		"contrast": 1.1, "sat": 1.1,
		"sky": {"halo": 0.9, "zenith": Color("#3E86DC"), "horizon": Color("#FFE2B0"), "below": Color("#A8C890"), "sun_dir": Vector3(0.8, 0.53, -0.29),
			"sun_col": Color(1.0, 0.82, 0.55), "clouds": 0.45, "cloud_col": Color("#FFF4E4"), "cloud_shade": Color("#D8C8C0")},
		"amb": Color("#9ABCB4"), "amb_e": 0.3,
		"sun": Color(1.0, 0.8, 0.54), "sun_e": 2.5, "sun_rot": Vector3(-32, 110, 0),
		"fill": Color(0.6, 0.85, 0.88), "fill_e": 0.38, "fill_rot": Vector3(-25, -30, 0),
		"rim": Color(1.0, 0.86, 0.62), "rim_e": 2.0,
		"fog": Color("#E8DCB8"),
		"ground": {"dust": Color("#9A8A60"), "wear": 0.35, "pattern": 0, "hill": 1.6, "c1": Color("#3A6E26"), "c2": Color("#5A8E30"), "c3": Color("#9A7E50"), "c4": Color("#F4F0D8"),
			"lane_col": Color("#8E7E58"), "lane_amt": 0.45, "dapple": 0.75, "breakup": 0.6, "glow_col": Color(1.0, 0.8, 0.5)},
		"motes": [
			{"amount": 14, "col": Color(1.0, 0.55, 0.8), "energy": 1.0, "add": false, "size": 0.16, "box": Vector3(10, 1.5, 5), "pos": Vector3(0, 1.6, -2), "turb": 2.0, "turb_max": 0.4, "twinkle": 1.0, "spin": true},
			{"amount": 22, "col": Color(0.95, 0.75, 0.3), "energy": 1.0, "add": false, "size": 0.14, "box": Vector3(12, 0.5, 6), "pos": Vector3(0, 6.0, -3), "gravity": Vector3(0.2, -0.4, 0), "life": 9.0, "turb_max": 0.2, "twinkle": 1.0, "spin": true},
			{"amount": 30, "col": Color(1.0, 0.9, 0.6), "energy": 1.6, "size": 0.03, "box": Vector3(10, 2.5, 5), "pos": Vector3(0, 2.6, -3), "turb_max": 0.05},
		],
	}

func dress() -> void:
	_bark = hero_mat(Color("#3E2E22"), Color("#7A6048"), 0, 6, 0.97, {"crack": 0.55, "crack_scale": 2.6, "moss": 0.35, "moss_col": Color("#4E7A2E"), "wet_y": 0.15, "grain": 0.45})
	var cot := Vector3(-5.6, 0, -14.4)
	cot.y = ground_y(cot.x, cot.z) - 0.15
	_cottage(cot, 0.72, 0.92)
	# leafy trees: card crowns, ridged trunks, roots
	_tree(Vector3(-11.5, 0, -4.6), 5.2, 1.35)
	_tree(Vector3(10.8, 0, -5.6), 5.6, 1.45)
	_tree(Vector3(7.0, 0, -22.0), 5.8, 1.4)
	_tree(Vector3(9.5, 0, -18.5), 6.0, 1.4)
	_tree(Vector3(15.0, 0, -11.0), 5.4, 1.4)
	_tree(Vector3(-14.5, 0, -12.5), 5.8, 1.45)
	_tree(Vector3(-1.5, 0, -19.5), 6.4, 1.5)
	_tree(Vector3(-10.5, 0, -19.0), 6.0, 1.5)
	for i in 10:
		var x := -38.0 + i * 8.0 + rng.randf_range(-2, 2)
		if absf(x + 5.0) < 5.0:
			continue
		_far_tree(Vector3(x, 0, -27.0 - rng.randf() * 5.0), rng.randf_range(5.0, 7.0), 1.8)
	skyline(-40.0, 0.5, 9.0, Color("#4E7A4E"), "trees", 11)
	skyline(-58.0, 0.5, 13.0, Color("#86A48A"), "trees", 12)
	_leaf_cards()
	# picket fence along the back of the meadow, with a gate gap for the path
	_picket(Vector3(-13.5, 0, -8.6), Vector3(-5.0, 0, -9.0))
	_picket(Vector3(-2.6, 0, -9.0), Vector3(6.5, 0, -8.6))
	_picket(Vector3(9.0, 0, -8.4), Vector3(14.0, 0, -8.0))
	var white := mat(Color("#E8E4DC"), Color("#FFFFFF"), 0, 1.2, 0.7)
	for gx in [-5.0, -2.6]:
		box(Vector3(gx, ground_y(gx, -9.0) + 0.55, -9.0), Vector3(0.18, 1.1, 0.18), white, Vector3.ZERO, 0.03)
		ball(Vector3(gx, ground_y(gx, -9.0) + 1.16, -9.0), 0.1, white, Vector3.ONE, 8)
	# laundry line between the cottage and the tree, three patchwork quilts
	_laundry(Vector3(-1.9, 0, -11.2), Vector3(3.7, 0, -10.6))
	# stepping stones from the lane edge to grandma's door
	var door := cot + Basis(Vector3.UP, 0.72) * Vector3(0, 0, 4.1)
	var path := [Vector3(-3.0, 0, -2.2), Vector3(-3.3, 0, -3.4), Vector3(-3.4, 0, -4.7), Vector3(-3.7, 0, -6.0), Vector3(-3.8, 0, -7.4), Vector3(-3.8, 0, -8.8), Vector3(-4.2, 0, -10.2), door.lerp(Vector3(-4.2, 0, -10.2), 0.5), door]
	var sm := mat(Color("#A8A090"), Color("#D8D0C0"), 0, 4, 0.85)
	for i in path.size():
		var p: Vector3 = path[i]
		p.y = ground_y(p.x, p.z) + 0.01
		_place(lumpy(_sphere(0.5, 10), 0.07, 3.0, i % 6), sm, p + Vector3(0, 0.03, 0), Vector3(0, rng.randf() * TAU, 0), Vector3(1.0 + rng.randf() * 0.25, 0.2, 0.85))
	# red spotted mushrooms, picnic, rocks
	for p in [Vector3(-6.3, 0, -2.4), Vector3(6.0, 0, -3.2), Vector3(7.4, 0, 0.9), Vector3(-8.2, 0, 0.6), Vector3(3.6, 0, -6.6), Vector3(-9.8, 0, -3.6)]:
		_shroom(Vector3(p.x, ground_y(p.x, p.z), p.z), rng.randf_range(0.6, 1.0))
	_picnic(Vector3(6.8, ground_y(6.8, -4.6), -4.6))
	for i in 7:
		var x := rng.randf_range(-11, 11)
		var z := rng.randf_range(-8, -3)
		if absf(x) < 5.0 and z > -5.0:
			continue
		rock(Vector3(x, ground_y(x, z), z), rng.randf_range(0.3, 0.6), Color("#8A8A80"), Color("#B8B4A0"))
	# meadow grass, shorter and darker at the front so it never shouts over the fighters
	grass({"count": 2200, "rect": Rect2(-16, -14, 32, 15.5), "root": Color("#2A5418"), "tip": Color("#8ABE50"), "smin": 0.7, "smax": 1.3,
		"tints": [Color(1, 1, 1), Color(0.85, 1.0, 0.8), Color(1.1, 1.05, 0.8)],
		"skip": func(x, z): return pow(x / 6.5, 2) + pow((z + 0.2) / 2.6, 2) < 1.0 or (absf(x + 3.6) < 0.9 and z < -1.5 and z > -11.0)})
	grass({"count": 1300, "rect": Rect2(-8, 1.6, 16, 3.4), "root": Color("#1E3E12"), "tip": Color("#4E7E2E"), "smin": 0.35, "smax": 0.6,
		"tints": [Color(1, 1, 1), Color(0.8, 0.95, 0.75)],
		"skip": func(x, z): return pow(x / 6.0, 2) + pow((z + 0.2) / 2.4, 2) < 1.0})
	_flower_band()
	litter({"count": 18, "rect": Rect2(-12, -7, 24, 10.5), "kinds": ["leaf"], "cols": [Color("#C8902E"), Color("#A85A2E"), Color("#E8C040")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	# framing: mossy log bottom-left, fern clump bottom-right
	_log(Vector3(-3.0, 0, 4.0))
	_fern(Vector3(3.0, 0, 3.9), 1.25)
	_fern(Vector3(-9.0, 0, -1.0), 0.9)
	_fern(Vector3(9.2, 0, -1.8), 0.9)

# ---- lofted meshes ---------------------------------------------------------------
func _loft(rings: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var segs: int = (rings[0] as PackedVector3Array).size()
	for ring in rings:
		v.append_array(ring)
	for r in rings.size() - 1:
		for j in segs:
			var a := r * segs + j
			var b := r * segs + (j + 1) % segs
			ix.append_array(PackedInt32Array([a, b, a + segs, b, b + segs, a + segs]))
	var last: PackedVector3Array = rings[rings.size() - 1]
	var ctr := Vector3.ZERO
	for p in last:
		ctr += p
	v.append(ctr / last.size())
	var lo := (rings.size() - 1) * segs
	for j in segs:
		ix.append_array(PackedInt32Array([lo + j, lo + (j + 1) % segs, v.size() - 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	return st.commit()

func _limb(pts: PackedVector3Array, r0: float, r1: float, sides := 7) -> ArrayMesh:
	var rings := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var tg := (pts[min(i + 1, pts.size() - 1)] - pts[max(i - 1, 0)]).normalized()
		var ref := Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT
		var nx := tg.cross(ref).normalized()
		var ny := tg.cross(nx).normalized()
		var ring := PackedVector3Array()
		for j in sides:
			var a := TAU * j / sides
			ring.append(pts[i] + (nx * cos(a) + ny * sin(a)) * lerpf(r0, r1, t) * (1.0 + 0.1 * sin(a * 4.0 + t * 7.0)))
		rings.append(ring)
	return _loft(rings)

# ---- trees -----------------------------------------------------------------------
func _tree(at: Vector3, h: float, s: float) -> void:
	at.y = ground_y(at.x, at.z) - 0.05
	var rings := []
	var spine := PackedVector3Array()
	for i in 10:
		var t := float(i) / 9.0
		var y := t * h
		var c := at + Vector3(sin(t * 2.0 + at.x) * 0.25 * t, y, sin(t * 1.6 + at.z) * 0.2 * t)
		spine.append(c)
		var R: float = lerpf(0.4, 0.22, t) * s + 0.35 * s * exp(-y * 2.2)
		var ring := PackedVector3Array()
		for j in 14:
			var a := TAU * j / 14.0
			var rr := R * (1.0 + 0.12 * sin(a * 7.0 + y * 1.5 + at.x)) + 0.3 * s * pow(maxf(0.0, cos(a * 4.0 + at.z)), 3.0) * exp(-y * 1.8)
			ring.append(c + Vector3(cos(a), 0, sin(a)) * rr)
		rings.append(ring)
	_place(_loft(rings), _bark, Vector3.ZERO)
	# exposed roots
	for k in 5:
		var a := TAU * k / 5.0 + at.x
		var d := Vector3(cos(a), 0, sin(a))
		var pts := PackedVector3Array()
		for q in 5:
			var t := q / 4.0
			var p := at + d * (0.3 + t * 1.4) * s
			p.y = ground_y(p.x, p.z) + 0.22 * s * (1.0 - t) - 0.02
			pts.append(p)
		_place(_limb(pts, 0.17 * s, 0.03, 6), _bark, Vector3.ZERO)
	# limbs into the crown
	var crown := spine[9] + Vector3(0, 1.0 * s, 0)
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf()
		var p0 := spine[rng.randi_range(5, 7)]
		var pts := PackedVector3Array([p0, p0.lerp(crown, 0.4) + Vector3(cos(a), 0.2, sin(a)) * 0.9 * s, crown + Vector3(cos(a), 0.3, sin(a)) * 1.4 * s])
		_place(_limb(pts, 0.13 * s, 0.04, 6), _bark, Vector3.ZERO)
	# dark core puffs so the card crown never reads see-through
	var core := mat(Color("#2A4A1E"), Color("#4E7A2E"), crown.y - 1.5 * s, crown.y + 1.5 * s, 0.85)
	for k in 4:
		var a := TAU * k / 4.0
		_place(lumpy(_sphere(1.0 * s, 10), 0.2 * s, 1.6 / s, k), core, crown + Vector3(cos(a) * 0.7, rng.randf_range(-0.3, 0.3), sin(a) * 0.5) * s, Vector3(0, rng.randf() * TAU, 0), Vector3(1, 0.8, 1), false)
	# leaf cards on a lumpy shell
	var greens := [Color("#6EA83A"), Color("#82B844"), Color("#5A9432"), Color("#9AC850"), Color("#7AA83E"), Color("#C8B048")]
	for k in 46:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.55, 1), rng.randf_range(-1, 1)).normalized()
		var r := rng.randf_range(1.2, 2.0) * s
		var p := crown + Vector3(dir.x * 1.25, dir.y * 0.85, dir.z * 1.05) * r
		var sc := rng.randf_range(1.1, 1.7) * s
		var look := -dir + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.5, 0.5))
		var b := Basis.looking_at(look.normalized(), Vector3.UP if absf(look.normalized().y) < 0.95 else Vector3.RIGHT)
		b = Basis(look.normalized(), rng.randf() * TAU) * b
		var g: Color = greens[rng.randi() % greens.size()]
		g.a = clampf(0.4 + dir.y * 0.4 + dir.x * 0.2, 0.0, 1.0)
		_cards.append([Transform3D(b.scaled(Vector3(sc, sc, sc)), p), g])

func _far_tree(at: Vector3, h: float, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	cyl(at + Vector3(0, h * 0.5, 0), 0.18 * s, 0.3 * s, h, mat(Color("#4A3A2E"), Color("#6A5440"), at.y, at.y + h, 0.9), 8, Vector3.ZERO, false)
	var crown := at + Vector3(0, h + 0.6 * s, 0)
	_place(lumpy(_sphere(1.05 * s, 10), 0.25 * s, 1.4 / s, int(absf(at.x)) % 6), mat(Color("#2E5A2E"), Color("#4E7A3E"), crown.y - 1.5 * s, crown.y + 1.5 * s, 0.9), crown, Vector3.ZERO, Vector3(1.1, 0.85, 1.0), false)
	var greens := [Color("#5E9A44"), Color("#6EAA4E"), Color("#86B85A")]
	for k in 40:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 1), rng.randf_range(-1, 1)).normalized()
		var p := crown + Vector3(dir.x * 1.3, dir.y * 0.9, dir.z * 1.0) * rng.randf_range(1.0, 1.6) * s
		var sc := rng.randf_range(1.2, 1.8) * s
		var b := Basis.from_euler(Vector3(rng.randf_range(-1.2, 1.2), rng.randf() * TAU, rng.randf() * TAU))
		var g: Color = greens[rng.randi() % greens.size()]
		g.a = clampf(0.4 + dir.y * 0.4 + dir.x * 0.2, 0.0, 1.0)
		_cards.append([Transform3D(b.scaled(Vector3(sc, sc, sc)), p), g])

static func _make_leaf_tex() -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 41
	for k in 16:
		var c := Vector2(r.randf_range(26, 102), r.randf_range(26, 102))
		var a := r.randf() * TAU
		var L := r.randf_range(18.0, 26.0)
		var W := L * 0.42
		var dir := Vector2(cos(a), sin(a))
		var tone := r.randf_range(0.8, 1.0)
		for y in range(int(c.y - L), int(c.y + L) + 1):
			for x in range(int(c.x - L), int(c.x + L) + 1):
				if x < 0 or y < 0 or x >= n or y >= n:
					continue
				var d := Vector2(x, y) - c
				var u := d.dot(dir) / L
				var v := d.dot(Vector2(-dir.y, dir.x)) / W
				var w := 1.0 - u * u
				if w <= 0.0 or absf(v) > w * (1.0 - 0.35 * u):
					continue
				var vein := 1.0 - 0.25 * exp(-v * v * 60.0)
				var edge := 0.85 + 0.15 * (1.0 - absf(v) / maxf(0.01, w))
				var sh := tone * vein * edge * (0.85 + 0.15 * u)
				img.set_pixel(x, y, Color(sh, sh, sh, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _leaf_cards() -> void:
	if _leaf_tex == null:
		_leaf_tex = _make_leaf_tex()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = _cards.size()
	for i in _cards.size():
		mm.set_instance_transform(i, _cards[i][0])
		mm.set_instance_color(i, _cards[i][1])
	var m := ShaderMaterial.new()
	m.shader = LEAF
	m.set_shader_parameter("leaf_tex", _leaf_tex)
	_stage(m)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	add_child(mi)

# ---- cottage ----------------------------------------------------------------------
func _cottage(at: Vector3, yaw: float, k: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var P := func(v: Vector3) -> Vector3: return at + b * (v * k)
	var R := Vector3(0, yaw, 0)
	var wall := hero_mat(Color("#DCCFB4"), Color("#FFF4DE"), at.y, at.y + 3.6 * k, 0.9, {"crack": 0.25, "crack_scale": 1.6, "wet_y": at.y + 0.25, "grain": 0.25})
	var beam := mat(Color("#5A3E2A"), Color("#7A5A3E"), 0, 9, 0.8)
	var body := box(P.call(Vector3(0, 1.7, 0)), Vector3(6.0, 3.4, 4.0) * k, wall, R, 0.08)
	body.set_meta("keep", true)
	# fieldstone footing with moss
	var stone := hero_mat(Color("#7A7268"), Color("#A89E90"), at.y, at.y + 0.8, 0.9, {"crack": 0.4, "moss": 0.8, "moss_col": Color("#4E7A34"), "wet_y": at.y + 0.1})
	for side in 4:
		var ln := 6.2 if side % 2 == 0 else 4.2
		var n := int(ln / 0.55)
		for q in n:
			var u := -ln * 0.5 + (q + 0.5) * ln / n
			var lp := Vector3(u, 0.25, 2.08) if side == 0 else (Vector3(u, 0.25, -2.08) if side == 2 else Vector3(3.08 if side == 1 else -3.08, 0.25, u))
			var st := _place(lumpy(_sphere(0.3 * k, 8), 0.07 * k, 3.0 / k, q % 6), stone, P.call(lp), Vector3(0, rng.randf() * TAU, 0), Vector3(1.0, 0.8, 0.8) * rng.randf_range(0.9, 1.15))
			st.set_meta("keep", true)
	for x in [-2.9, -1.0, 1.0, 2.9]:
		box(P.call(Vector3(x, 1.7, 2.02)), Vector3(0.2, 3.4, 0.08) * k, beam, R, 0.03)
	box(P.call(Vector3(0, 3.35, 2.03)), Vector3(6.0, 0.2, 0.08) * k, beam, R, 0.03)
	box(P.call(Vector3(0, 1.6, 2.03)), Vector3(6.0, 0.16, 0.08) * k, beam, R, 0.03)
	# roof: dark underlay, then fish-scale clay shingles, mossy in the lower rows
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(7.0, 2.5, 4.8) * k
	roof.mesh = pr
	roof.material_override = mat(Color("#4A1E1A"), Color("#6A2E26"), at.y + 3.4 * k, at.y + 6.2 * k, 0.9)
	roof.position = P.call(Vector3(0, 4.65, 0))
	roof.rotation = R
	add_child(roof)
	var slope := atan2(2.5, 2.4)
	var tiles := [mat(Color("#A8342A"), Color("#D85A44"), at.y + 3.4 * k, at.y + 6.2 * k, 0.6), mat(Color("#983026"), Color("#C24E3C"), at.y + 3.4 * k, at.y + 6.2 * k, 0.65), mat(Color("#B8462E"), Color("#E0704E"), at.y + 3.4 * k, at.y + 6.2 * k, 0.55)]
	var mossy := [mat(Color("#5A6A34"), Color("#86984A"), 0, 9, 0.95), mat(Color("#6E5A34"), Color("#8E8048"), 0, 9, 0.95)]
	var rows := 11
	for sd in [-1.0, 1.0]:
		for row in rows:
			var t := (row + 0.5) / rows
			var z: float = sd * 2.45 * (1.0 - t) + sd * 0.06
			var y := 3.42 + 2.5 * t + 0.08
			var off := 0.24 if row % 2 == 1 else 0.0
			for q in 15:
				var x := -3.5 + off + q * 0.48
				if x > 3.55:
					continue
				var m: Material = tiles[rng.randi() % 3]
				if row < 3 and rng.randf() < 0.45 - row * 0.12:
					m = mossy[rng.randi() % 2]
				ball(P.call(Vector3(x, y, z)), 0.3 * k, m, Vector3(1.0, 0.18, 0.95), 8, Vector3(-sd * slope + rng.randf_range(-0.05, 0.05), yaw + rng.randf_range(-0.04, 0.04), 0), false)
	box(P.call(Vector3(0, 6.06, 0)), Vector3(7.3, 0.24, 0.36) * k, tiles[1], R, 0.1)
	for x in [-3.6, 3.6]:
		box(P.call(Vector3(x, 4.7, 0)), Vector3(0.14, 0.2, 5.0) * k, beam, R, 0.03)
	# stone chimney on the right gable, smoke curling up
	var cs := stone
	for row in 22:
		var y := 0.3 + row * 0.3
		var o := 0.12 if row % 2 == 0 else -0.12
		for lp in [Vector3(3.4, y, -0.22 + o), Vector3(3.4, y, 0.22 + o), Vector3(3.2 + o, y, 0.36), Vector3(3.2 - o, y, -0.36)]:
			var cm := _place(lumpy(_sphere(0.26 * k, 7), 0.05 * k, 3.5 / k, (row + int(lp.z * 10.0)) % 6), cs, P.call(lp), Vector3(0, rng.randf() * TAU, 0), Vector3(1.0, 0.62, 0.9) * rng.randf_range(0.9, 1.1))
			cm.set_meta("keep", true)
	box(P.call(Vector3(3.3, 6.95, 0)), Vector3(0.95, 0.16, 0.95) * k, mat(Color("#5A524C"), Color("#7A7068"), 0, 9, 0.9), R, 0.04)
	cyl(P.call(Vector3(3.3, 7.15, 0)), 0.16 * k, 0.18 * k, 0.3 * k, mat(Color("#8A4A34"), Color("#A85E44"), 0, 9, 0.85), 10)
	motes({"amount": 16, "col": Color(0.94, 0.94, 0.96), "energy": 1.0, "add": false, "size": 0.9, "box": Vector3(0.15, 0.1, 0.15), "pos": P.call(Vector3(3.3, 7.4, 0)), "dir": Vector3(-0.4, 1, 0), "spread": 14.0, "vel": 0.6, "life": 5.5, "twinkle": 0.7, "tex": soft_dot(64)})
	# door with a little arched top
	var green := mat(Color("#3E7A5A"), Color("#5E9A7A"), 0, 9, 0.7)
	box(P.call(Vector3(0, 1.05, 2.05)), Vector3(1.1, 2.1, 0.1) * k, green, R, 0.05)
	cyl(P.call(Vector3(0, 2.1, 2.05)), 0.55 * k, 0.55 * k, 0.1 * k, green, 16, Vector3(PI * 0.5, yaw, 0))
	ball(P.call(Vector3(0.35, 1.05, 2.14)), 0.06 * k, mat(Color("#E8C24E")), Vector3.ONE, 6)
	# windows: warm glow, frames, shutters, flower boxes with red and yellow blooms
	var red := mat(Color("#D8282E"), Color("#FF5A4A"), 0, 9, 0.5)
	var yel := mat(Color("#F0B020"), Color("#FFE04A"), 0, 9, 0.5)
	var leafm := mat(Color("#2E6A26"), Color("#5A9A3A"), 0, 9, 0.75)
	for x in [-1.9, 1.9]:
		box(P.call(Vector3(x, 2.2, 2.05)), Vector3(1.0, 0.9, 0.06) * k, mat(Color(1.0, 0.85, 0.55), Color(1.0, 0.92, 0.7), 0, 9, 0.4, Color(1.0, 0.75, 0.4), 0.9), R, 0.02)
		for fr in [[0.0, 2.68, 1.2, 0.1], [0.0, 1.73, 1.2, 0.1], [-0.55, 2.2, 0.1, 1.05], [0.55, 2.2, 0.1, 1.05], [0.0, 2.2, 0.06, 0.9], [0.0, 2.2, 1.0, 0.06]]:
			box(P.call(Vector3(x + fr[0], fr[1], 2.1)), Vector3(fr[2], fr[3], 0.08) * k, beam, R, 0.01)
		for sh in [-1.0, 1.0]:
			box(P.call(Vector3(x + sh * 0.85, 2.2, 2.08)), Vector3(0.45, 1.05, 0.06) * k, green, Vector3(0, yaw + sh * 0.12, 0), 0.02)
		box(P.call(Vector3(x, 1.62, 2.28)), Vector3(1.25, 0.26, 0.34) * k, mat(Color("#7A4A2E"), Color("#9A6A44"), 0, 9, 0.85), R, 0.03)
		for q in 9:
			var fx: float = x - 0.52 + q * 0.13
			ball(P.call(Vector3(fx, 1.8 + rng.randf() * 0.06, 2.3 + rng.randf_range(-0.08, 0.08))), 0.09 * k, leafm, Vector3(1.2, 0.8, 1.0), 6, Vector3.ZERO, false)
			ball(P.call(Vector3(fx + 0.03, 1.9 + rng.randf() * 0.08, 2.32 + rng.randf_range(-0.08, 0.1))), 0.075 * k, red if q % 2 == 0 else yel, Vector3(1, 0.7, 1), 6, Vector3.ZERO, false)
	# front porch: plank deck, two posts, a little roof, a rocking chair
	var wood := mat(Color("#8A6A48"), Color("#A88660"), 0, 9, 0.8)
	for q in 6:
		box(P.call(Vector3(0, 0.22, 2.35 + q * 0.27)), Vector3(3.0, 0.08, 0.25) * k, wood, Vector3(0, yaw, rng.randf_range(-0.01, 0.01)), 0.02)
	box(P.call(Vector3(0, 0.08, 4.0)), Vector3(1.4, 0.16, 0.4) * k, wood, R, 0.03)
	for x in [-1.4, 1.4]:
		box(P.call(Vector3(x, 1.35, 3.85)), Vector3(0.14, 2.3, 0.14) * k, beam, R, 0.03)
	box(P.call(Vector3(0, 2.55, 3.1)), Vector3(3.2, 0.1, 1.9) * k, mat(Color("#983026"), Color("#C24E3C"), 0, 9, 0.7), Vector3(0.22, yaw, 0), 0.03)
	_rocker(P.call(Vector3(1.0, 0.26, 3.1)), yaw - 0.5, k)

func _rocker(at: Vector3, yaw: float, k: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var wm := mat(Color("#6A4A30"), Color("#8E6A48"), 0, 9, 0.75)
	for sx in [-0.26, 0.26]:
		var pts := []
		var rad := []
		for q in 7:
			var a := lerpf(-0.6, 0.6, q / 6.0)
			pts.append(at + b * (Vector3(sx, 0.75 - cos(a) * 0.75 + 0.02, sin(a) * 0.75) * k))
			rad.append(0.03 * k)
		tube(Vector3.ZERO, pts, rad, wm, 5)
		box(at + b * (Vector3(sx, 0.25, 0.0) * k), Vector3(0.05, 0.42, 0.05) * k, wm, Vector3(0, yaw, 0), 0.01)
		box(at + b * (Vector3(sx, 0.62, -0.24) * k), Vector3(0.05, 1.0, 0.05) * k, wm, Vector3(-0.25, yaw, 0), 0.01)
		box(at + b * (Vector3(sx, 0.62, 0.05) * k), Vector3(0.05, 0.05, 0.5) * k, wm, Vector3(0, yaw, 0), 0.01)
	box(at + b * (Vector3(0, 0.45, 0.0) * k), Vector3(0.58, 0.05, 0.5) * k, wm, Vector3(0, yaw, 0), 0.015)
	for q in 4:
		box(at + b * (Vector3(-0.18 + q * 0.12, 0.72, -0.26) * k), Vector3(0.06, 0.55, 0.03) * k, wm, Vector3(-0.25, yaw, 0), 0.01)
	box(at + b * (Vector3(0, 0.5, -0.02) * k), Vector3(0.5, 0.06, 0.44) * k, mat(Color("#C83A3A"), Color("#E86A5A"), 0, 9, 0.9), Vector3(0, yaw, 0), 0.025)

func _picket(from: Vector3, to: Vector3) -> void:
	var m := mat(Color("#E8E4DC"), Color("#FFFFFF"), 0, 1.2, 0.7)
	var d := to - from
	var ang := atan2(-d.z, d.x)
	var n := int(d.length() / 0.38)
	var pk := BoxMesh.new()
	pk.size = Vector3(0.13, 0.9, 0.05)
	for i in n + 1:
		var p := from + d * (float(i) / n)
		p.y = ground_y(p.x, p.z) - 0.05
		_place(pk, m, p + Vector3(0, 0.45, 0), Vector3(rng.randf_range(-0.03, 0.03), ang, rng.randf_range(-0.04, 0.04)))
		cyl(p + Vector3(0, 0.96, 0), 0.0, 0.092, 0.14, m, 4, Vector3(0, ang + PI * 0.25, 0))
	var a := from + Vector3(0, ground_y(from.x, from.z), 0)
	var c := to + Vector3(0, ground_y(to.x, to.z), 0)
	for y in [0.3, 0.7]:
		var mid := (a + c) * 0.5 + Vector3(0, y, -0.04)
		box(mid, Vector3((c - a).length(), 0.08, 0.04), m, Vector3(0, ang, atan2(c.y - a.y, Vector2(c.x - a.x, c.z - a.z).length())), 0.02)

func _laundry(a: Vector3, e: Vector3) -> void:
	a.y = ground_y(a.x, a.z)
	e.y = ground_y(e.x, e.z)
	var wood := mat(Color("#7A5A3E"), Color("#9A7A56"), 0, 9, 0.85)
	for p in [a, e]:
		cyl(p + Vector3(0, 1.45, 0), 0.06, 0.08, 2.9, wood, 8)
		box(p + Vector3(0, 2.8, 0), Vector3(0.08, 0.08, 0.7), wood, Vector3(0, 0.1, 0), 0.02)
		ball(p + Vector3(0, 2.95, 0), 0.08, wood, Vector3.ONE, 6)
	var p0 := a + Vector3(0, 2.78, 0)
	var p1 := e + Vector3(0, 2.78, 0)
	var line := mat(Color("#D8D0C0"), Color("#F0E8DC"), 0, 9, 0.8)
	var pts := []
	var rad := []
	for q in 9:
		var t := q / 8.0
		pts.append(p0.lerp(p1, t) - Vector3(0, sin(t * PI) * 0.3, 0))
		rad.append(0.016)
	tube(Vector3.ZERO, pts, rad, line, 4, false)
	var quilts := [[Color("#E06A5E"), Color("#F4DC8A"), Color("#7AA0D8"), Color("#F6F0E2"), Color("#E8A0B0")],
		[Color("#7ABA6A"), Color("#F6F0E2"), Color("#F0A050"), Color("#B88AC8"), Color("#F4DC8A")],
		[Color("#6A9AD8"), Color("#F4E4B0"), Color("#E07A7A"), Color("#7AC8BE"), Color("#F6F0E2")]]
	var d := p1 - p0
	var ang := atan2(-d.z, d.x)
	var bb := Basis(Vector3.UP, ang)
	var trim := mat(Color("#F6F0E2"), Color("#FFFFFF"), 0, 9, 0.9)
	var pm := mat(Color("#C8A878"), Color("#E0C498"), 0, 9, 0.8)
	for qi in 3:
		var t := 0.2 + qi * 0.3
		var top := p0.lerp(p1, t) - Vector3(0, sin(t * PI) * 0.3, 0)
		var cols: Array = quilts[qi]
		var w := 1.55
		var hq := 1.5
		var sw := rng.randf_range(-0.06, 0.06)
		for gy in 4:
			for gx in 4:
				var c: Color = cols[(gx * 3 + gy * 2 + qi) % cols.size()]
				var u := (gx + 0.5) / 4.0
				var v := (gy + 0.5) / 4.0
				# cloth sag: bellies out between the pegs and toward the hem
				var bulge := sin(u * PI) * 0.06 + v * v * 0.08 * sin(u * TAU + qi)
				var lp := Vector3(-w * 0.5 + u * w, -v * hq, bulge)
				box(top + bb * lp, Vector3(w / 4.0 - 0.012, hq / 4.0 - 0.012, 0.03), mat(c.darkened(0.15), c, top.y - hq, top.y, 0.95), Vector3(sw + v * 0.05, ang + (u - 0.5) * 0.12, 0), 0.01, false)
		box(top + bb * Vector3(0, -hq - 0.02, 0.05), Vector3(w + 0.05, 0.07, 0.035), trim, Vector3(sw, ang, 0), 0.015, false)
		box(top + bb * Vector3(0, 0.0, 0.0), Vector3(w + 0.05, 0.06, 0.035), trim, Vector3(0, ang, 0), 0.015, false)
		for px in [-0.42, 0.0, 0.42]:
			box(top + bb * Vector3(px * w, 0.05, 0.03), Vector3(0.04, 0.14, 0.05), pm, Vector3(0, ang, 0), 0.01, false)

func _shroom(at: Vector3, s: float) -> void:
	cyl(at + Vector3(0, 0.3 * s, 0), 0.1 * s, 0.14 * s, 0.6 * s, mat(Color("#F4EEE0"), Color("#FFFFFF"), 0, 1, 0.7), 10)
	ball(at + Vector3(0, 0.62 * s, 0), 0.42 * s, mat(Color("#D8322A"), Color("#FF5A4A"), at.y + 0.5 * s, at.y + 0.9 * s, 0.45), Vector3(1, 0.6, 1), 14)
	cyl(at + Vector3(0, 0.55 * s, 0), 0.4 * s, 0.1 * s, 0.06 * s, mat(Color("#E8D8C0"), Color("#F4ECDC"), 0, 1, 0.8), 14, Vector3.ZERO, false)
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf()
		var e := rng.randf_range(0.3, 0.9)
		ball(at + Vector3(cos(a) * 0.3 * s * e, 0.62 * s + 0.24 * s * (1.0 - e * 0.6), sin(a) * 0.3 * s * e), 0.07 * s, mat(Color("#FFFFFF")), Vector3(1, 0.5, 1), 6, Vector3.ZERO, false)

## Front band: white and purple clover and wildflower heads as one MultiMesh.
func _flower_band() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in 6:
		var a0 := TAU * p / 6.0
		var a1 := a0 + 0.42
		var a2 := a0 - 0.42
		for v in [Vector3(0, 0.03, 0), Vector3(cos(a2), 0.0, sin(a2)) * 0.9 + Vector3(0, 0.02, 0), Vector3(cos(a1), 0.0, sin(a1)) * 0.9 + Vector3(0, 0.02, 0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var head := st.commit()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = head
	var xf := []
	var cols := [Color("#F8F8F0"), Color("#F8F8F0"), Color("#B48AE8"), Color("#9A6AD8"), Color("#F8E070"), Color("#FF9AB8")]
	var tries := 0
	while xf.size() < 1100 and tries < 6000:
		tries += 1
		var x := rng.randf_range(-11.0, 11.0)
		var z := rng.randf_range(-8.0, 4.8)
		if pow(x / 6.0, 2) + pow((z + 0.2) / 2.5, 2) < 1.0:
			continue
		if z < 1.6 and rng.randf() < 0.65:
			continue
		var s := rng.randf_range(0.04, 0.065)
		var y := ground_y(x, z) + rng.randf_range(0.06, 0.2)
		xf.append([Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3(s, s, s)), Vector3(x, y, z)), cols[rng.randi() % cols.size()]])
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i][0])
		mm.set_instance_color(i, xf[i][1])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _log(at: Vector3) -> void:
	at.y = ground_y(at.x, at.z)
	var dir := Vector3(1.0, 0.0, -0.35).normalized()
	var nx := dir.cross(Vector3.UP).normalized()
	var rings := []
	for i in 13:
		var t := i / 12.0
		var c := at + dir * (t * 2.8 - 1.4) + Vector3(0, 0.26, 0)
		var ring := PackedVector3Array()
		for j in 18:
			var a := TAU * j / 18.0
			ring.append(c + (nx * cos(a) + Vector3.UP * sin(a)) * 0.32 * (1.0 + 0.1 * sin(a * 9.0 + t * 3.0) + 0.06 * sin(t * 17.0 + a * 2.0)))
		rings.append(ring)
	_place(_loft(rings), _bark, Vector3.ZERO)
	var endc := at + dir * -1.4 + Vector3(0, 0.26, 0)
	cyl(endc - dir * 0.01, 0.29, 0.29, 0.03, mat(Color("#C8A878"), Color("#D8BC90"), 0, 9, 0.85), 12, Vector3(0, -atan2(dir.z, dir.x), PI * 0.5))
	var mm := mat(Color("#2E5A1E"), Color("#5E8A30"), at.y + 0.35, at.y + 0.7, 0.95)
	for k in 14:
		var p := at + dir * rng.randf_range(-1.3, 1.3) + Vector3(0, 0.53, 0) + nx * rng.randf_range(-0.18, 0.18)
		_place(lumpy(_sphere(rng.randf_range(0.1, 0.17), 8), 0.05, 12.0, k % 6), mm, p, Vector3(0, rng.randf() * TAU, 0), Vector3(1.6, 0.4, 1.2))
	_shroom(at + dir * 0.4 + nx * 0.5, 0.45)
	_shroom(at + dir * 0.75 + nx * 0.42, 0.3)

## Fern clump: double-sided fronds with leaflets, flat-shaded per triangle.
func _fern(at: Vector3, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in 16:
		var a := TAU * f / 13.0 + rng.randf() * 0.3
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var ln := rng.randf_range(0.9, 1.3) * s
		var lift := rng.randf_range(1.3, 1.9)
		var prev := Vector3.ZERO
		for q in 14:
			var t := (q + 1) / 14.0
			var p := dir * ln * t * 0.8 + Vector3(0, ln * lift * (t * 0.9 - t * t * 0.75), 0)
			var w := 0.2 * s * (1.0 - t * 0.85)
			var mid := (prev + p) * 0.5
			_tri2(st, prev, p, mid + side * w + Vector3(0, -0.02, 0))
			_tri2(st, prev, mid - side * w + Vector3(0, -0.02, 0), p)
			prev = p
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat(Color("#3E7A26"), Color("#A8D860"), at.y, at.y + 0.8 * s, 0.7)
	mi.position = at
	add_child(mi)

func _tri2(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)
	for v in [a, c, b]:
		st.set_normal(-n)
		st.add_vertex(v)

func _picnic(at: Vector3) -> void:
	var red := mat(Color("#D8423A"))
	var white := mat(Color("#F4EEE0"))
	for i in 4:
		for j in 4:
			box(at + Vector3(-0.75 + i * 0.5, 0.02, -0.75 + j * 0.5), Vector3(0.5, 0.03, 0.5), red if (i + j) % 2 == 0 else white, Vector3.ZERO, 0.01, false)
	var wick := mat(Color("#B8864E"), Color("#D8A86A"), 0, 1, 0.9)
	box(at + Vector3(0.2, 0.3, 0.1), Vector3(0.9, 0.55, 0.6), wick, Vector3(0, 0.3, 0), 0.08)
	torus(at + Vector3(0.2, 0.62, 0.1), 0.34, 0.4, wick, Vector3(PI * 0.5, 0.3, 0), 14)
	ball(at + Vector3(-0.5, 0.12, 0.4), 0.12, mat(Color("#E8443A"), Color("#FF7A6A"), 0, 0.3, 0.3), Vector3.ONE, 10)
	cyl(at + Vector3(-0.3, 0.2, -0.4), 0.12, 0.12, 0.4, mat(Color("#8AD0FF"), Color("#C8ECFF"), 0, 0.5, 0.1), 10)
