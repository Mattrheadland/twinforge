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
const PROP := preload("res://shaders/arenas/grandmas_woods_prop.gdshader")
static var _leaf_tex: ImageTexture

var _cards: Array = []    # [Transform3D, Color]
var _pa := {}     # hand-built props that cast shadows: one vertex-coloured mesh (see _prop_*)
var _pb := {}     # the same for far or thin pieces that don't cast shadows
var _ns := false  # while true, pieces go to _pb

func theme() -> Dictionary:
	return {
		"shafts": {"count": 3, "col": Color(1.0, 0.85, 0.55), "alpha": 0.085, "x": Vector2(-10.0, 10.0), "z": Vector2(-11.0, -5.0), "w": Vector2(0.9, 2.0), "len": 17.0},
		"exposure": 0.96,
		"fog_amt": 0.42, "fog_begin": 24.0, "fog_end": 72.0, "fog_sky": 0.15,
		"grime_col": Color(0.28, 0.25, 0.18),
		"grime": 0.55,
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
	_prop_begin()
	var cot := Vector3(-5.6, 0, -14.4)
	cot.y = ground_y(cot.x, cot.z) - 0.15
	_cottage(cot, 0.72, 0.92)
	# leafy trees: card crowns, ridged trunks, roots
	_tree(Vector3(-11.5, 0, -4.6), 5.2, 1.35)
	_tree(Vector3(10.8, 0, -5.6), 5.6, 1.45)
	_tree(Vector3(15.0, 0, -11.0), 5.4, 1.4)
	_tree(Vector3(-14.5, 0, -12.5), 5.8, 1.45)
	# the back row sits deep in the fog: no shadow casting
	_ns = true
	_tree(Vector3(7.0, 0, -22.0), 5.8, 1.4)
	_tree(Vector3(9.5, 0, -18.5), 6.0, 1.4)
	_tree(Vector3(-1.5, 0, -19.5), 6.4, 1.5)
	_tree(Vector3(-10.5, 0, -19.0), 6.0, 1.5)
	_ns = false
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
	_log(Vector3(-3.15, 0, 3.75))
	_fern(Vector3(3.0, 0, 3.9), 1.25)
	_ns = true
	_fern(Vector3(-9.0, 0, -1.0), 0.9)
	_fern(Vector3(9.2, 0, -1.8), 0.9)
	_ns = false
	_prop_commit()

# ---- bark: lofted rings into the prop mesh -------------------------------------
## rings: Array[PackedVector3Array] (open, wrapped round), cavs: Array[PackedFloat32Array]
## (0 crevice .. 1 ridge), axes: ring centres. Bark colour by height, moss on
## top-facing surfaces and round the foot, lichen speckle (see _pmesh bark pass).
func _bark_rings(rings: Array, cavs: Array, axes: PackedVector3Array) -> void:
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var segs: int = (rings[0] as PackedVector3Array).size()
	var along := 0.0
	for r in rings.size():
		if r > 0:
			along += axes[r].distance_to(axes[r - 1])
		var ring: PackedVector3Array = rings[r]
		var cv: PackedFloat32Array = cavs[r]
		for j in segs:
			var d := ring[j] - axes[r]
			P.append(ring[j])
			var t := clampf(ring[j].y / 6.0, 0.0, 1.0)
			C.append(_lin(Color("#4A382A").lerp(Color("#86705A"), t * 0.7 + cv[j] * 0.3), cv[j]))
			U.append(Vector2(0.0, along))
			var a := TAU * j / segs
			var circ := maxf(0.05, d.length()) * 9.0
			U2.append(Vector2(cos(a), sin(a)) * circ)
	_pgrid(P, C, U, U2, rings.size(), segs, true, Vector3.ZERO, 1)

func _limb(pts: PackedVector3Array, r0: float, r1: float, sides := 7) -> void:
	var rings := []
	var cavs := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var tg := (pts[min(i + 1, pts.size() - 1)] - pts[max(i - 1, 0)]).normalized()
		var ref := Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT
		var nx := tg.cross(ref).normalized()
		var ny := tg.cross(nx).normalized()
		var ring := PackedVector3Array()
		var cv := PackedFloat32Array()
		for j in sides:
			var a := TAU * j / sides
			var rd := sin(a * 4.0 + t * 7.0)
			ring.append(pts[i] + (nx * cos(a) + ny * sin(a)) * lerpf(r0, r1, t) * (1.0 + 0.1 * rd))
			cv.append(0.5 + 0.5 * rd)
		rings.append(ring)
		cavs.append(cv)
	_bark_rings(rings, cavs, pts)

# ---- trees -----------------------------------------------------------------------
func _tree(at: Vector3, h: float, s: float) -> void:
	at.y = ground_y(at.x, at.z) - 0.05
	var rings := []
	var cavs := []
	var spine := PackedVector3Array()
	for i in 12:
		var t := float(i) / 11.0
		var y := t * h
		var c := at + Vector3(sin(t * 2.0 + at.x) * 0.25 * t, y, sin(t * 1.6 + at.z) * 0.2 * t)
		spine.append(c)
		var R: float = lerpf(0.4, 0.22, t) * s + 0.35 * s * exp(-y * 2.2)
		var ring := PackedVector3Array()
		var cv := PackedFloat32Array()
		for j in 14:
			var a := TAU * j / 14.0
			var rd := sin(a * 7.0 + y * 1.5 + at.x)
			var rr := R * (1.0 + 0.12 * rd) + 0.3 * s * pow(maxf(0.0, cos(a * 4.0 + at.z)), 3.0) * exp(-y * 1.8)
			ring.append(c + Vector3(cos(a), 0, sin(a)) * rr)
			cv.append(0.5 + 0.5 * rd)
		rings.append(ring)
		cavs.append(cv)
	_bark_rings(rings, cavs, spine)
	# exposed roots
	for k in 4:
		var a := TAU * k / 4.0 + at.x
		var d := Vector3(cos(a), 0, sin(a))
		var pts := PackedVector3Array()
		for q in 5:
			var t := q / 4.0
			var p := at + d * (0.3 + t * 1.4) * s
			p.y = ground_y(p.x, p.z) + 0.22 * s * (1.0 - t) - 0.02
			pts.append(p)
		_limb(pts, 0.17 * s, 0.03, 6)
	# limbs into the crown
	var crown := spine[11] + Vector3(0, 1.0 * s, 0)
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf()
		var p0 := spine[rng.randi_range(6, 9)]
		var pts := PackedVector3Array([p0, p0.lerp(crown, 0.4) + Vector3(cos(a), 0.2, sin(a)) * 0.9 * s, crown + Vector3(cos(a), 0.3, sin(a)) * 1.4 * s])
		_limb(pts, 0.13 * s, 0.04, 6)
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
	# only the two sides the camera sees (front and left) get a footing
	for side in [0, 3]:
		var ln := 6.2 if side % 2 == 0 else 4.2
		var n := int(ln / 0.55)
		for q in n:
			var u := -ln * 0.5 + (q + 0.5) * ln / n
			var lp := Vector3(u, 0.25, 2.08) if side == 0 else (Vector3(u, 0.25, -2.08) if side == 2 else Vector3(3.08 if side == 1 else -3.08, 0.25, u))
			var sb := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(1.0, 0.8, 0.8) * rng.randf_range(0.9, 1.15))
			_pstone(lumpy(_sphere(0.3 * k, 8), 0.07 * k, 3.0 / k, q % 6), Transform3D(sb, P.call(lp)), Color("#8A8276").lerp(Color("#A8988A"), rng.randf()))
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
	for row in 22:
		var y := 0.3 + row * 0.3
		var o := 0.12 if row % 2 == 0 else -0.12
		for lp in [Vector3(3.4, y, -0.22 + o), Vector3(3.4, y, 0.22 + o), Vector3(3.2 + o, y, 0.36), Vector3(3.2 - o, y, -0.36)]:
			var cb := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(1.0, 0.62, 0.9) * rng.randf_range(0.9, 1.1))
			_pstone(lumpy(_sphere(0.26 * k, 6), 0.05 * k, 3.5 / k, (row + int(lp.z * 10.0)) % 6), Transform3D(cb, P.call(lp)), Color("#8A8276").lerp(Color("#B0A496"), rng.randf()))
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
	var pm := mat(Color("#C8A878"), Color("#E0C498"), 0, 9, 0.8)
	for qi in 3:
		var t := 0.2 + qi * 0.3
		var top := p0.lerp(p1, t) - Vector3(0, sin(t * PI) * 0.3, 0)
		_ns = true
		_quilt(top, bb, quilts[qi], qi)
		_ns = false
		for px in [-0.42, 0.0, 0.42]:
			box(top + bb * Vector3(px * 1.55, 0.05, 0.03), Vector3(0.04, 0.14, 0.05), pm, Vector3(0, ang, 0), 0.01, false)

## A patchwork quilt hanging from three pegs: soft cloth that sags between the
## pegs and bellies toward the hem, hanging folds, each patch puffed like real
## quilting with the seams pulled in, stitches and a cream binding (shader).
func _quilt(top: Vector3, bb: Basis, cols: Array, qi: int) -> void:
	var w := 1.55
	var hq := 1.5
	var G := 4
	var R := 6
	var surf := func(u: float, v: float, pu: float, pv: float) -> Vector3:
		var s1 := (u - 0.08) / 0.42 if u < 0.5 else (u - 0.5) / 0.42
		var sag := 0.055 * sin(PI * clampf(s1, 0.0, 1.0)) + (0.03 * (0.08 - u) / 0.08 if u < 0.08 else 0.0) + (0.03 * (u - 0.92) / 0.08 if u > 0.92 else 0.0)
		var x := -w * 0.5 + u * w
		var y := -v * hq - sag * (1.0 - v * 0.55)
		var z := 0.07 * sin(u * PI) * v
		z += 0.045 * sin(u * TAU * 3.0 + qi * 1.3) * (0.2 + 0.8 * v)
		z += 0.018 * sin(u * TAU * 5.3 + v * 2.0 + qi) * v * v
		z += 0.025 * sin(PI * clampf(s1, 0.0, 1.0)) * (1.0 - v) * (1.0 - v)
		z += 0.03 * pow(v, 6.0) * sin(u * 7.0 + qi * 2.0)
		z += 0.014 * sin(pu * PI) * sin(pv * PI)
		return top + bb * Vector3(x, y, z)
	for gy in G:
		for gx in G:
			var c: Color = cols[(gx * 3 + gy * 2 + qi) % cols.size()]
			var pat := (gx * 7 + gy * 3 + qi * 5) % 4
			var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
			for ry in R:
				for rx in R:
					var pu := float(rx) / (R - 1)
					var pv := float(ry) / (R - 1)
					var u := (gx + pu) / G
					var v := (gy + pv) / G
					P.append(surf.call(u, v, pu, pv))
					var cc := c.darkened(0.12 * v)
					C.append(_lin(cc, 1.0))
					U.append(Vector2(3.0 + pat * 0.1 + 0.01, minf(minf(u * w, (1.0 - u) * w), minf(v * hq, (1.0 - v) * hq))))
					U2.append(Vector2(pu, pv))
			_pgrid(P, C, U, U2, R, R, false, bb.z)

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

# ---- hand-built framing props: one vertex-coloured mesh ------------------------
# COLOR.rgb linear albedo, COLOR.a cavity, UV.x material id, UV.y parameter,
# UV2 surface coordinates (see grandmas_woods_prop.gdshader).
static var _fn: FastNoiseLite

func _prop_begin() -> void:
	for k in 2:
		var d := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "u2": PackedVector2Array(), "i": PackedInt32Array()}
		if k == 0:
			_pa = d
		else:
			_pb = d
	if _fn == null:
		_fn = FastNoiseLite.new()
		_fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_fn.frequency = 1.0
		_fn.fractal_octaves = 2

func _nz(p: Vector3) -> float:
	return _fn.get_noise_3dv(p) * 0.5 + 0.5

func _prop_commit() -> void:
	var m := ShaderMaterial.new()
	m.shader = PROP
	_stage(m, true)
	for k in 2:
		var d: Dictionary = _pa if k == 0 else _pb
		if d.i.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = d.v
		arr[Mesh.ARRAY_NORMAL] = d.n
		arr[Mesh.ARRAY_COLOR] = d.c
		arr[Mesh.ARRAY_TEX_UV] = d.u
		arr[Mesh.ARRAY_TEX_UV2] = d.u2
		arr[Mesh.ARRAY_INDEX] = d.i
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = m
		mi.set_meta("keep", true)
		if k == 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## A rows x cols grid of vertices (row-major) appended to the prop mesh with
## smooth normals. wrap closes each row into a ring. hint: the side the normals
## should face (Vector3.ZERO = away from the grid's centre, for tubes and lumps).
func _pgrid(P: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, U2: PackedVector2Array, rows: int, cols: int, wrap := false, hint := Vector3.ZERO, mode := 0) -> void:
	var ix := PackedInt32Array()
	var cn := cols if wrap else cols - 1
	for r in rows - 1:
		for j in cn:
			var a := r * cols + j
			var b := r * cols + (j + 1) % cols
			ix.append_array(PackedInt32Array([a, b, a + cols, b, b + cols, a + cols]))
	_pmesh(P, C, U, U2, ix, hint, mode)

func _pmesh(P: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, U2: PackedVector2Array, ix: PackedInt32Array, hint := Vector3.ZERO, mode := 0) -> void:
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
	if mode == 2:
		# fieldstone: moss over the tops and in the joints, damp dark foot
		for i in P.size():
			var p := P[i]
			var gy := ground_y(p.x, p.z)
			var col := Color(C[i].r, C[i].g, C[i].b).linear_to_srgb()
			col = col.lerp(col.darkened(0.25), _nz(p * 4.0))
			var mz := smoothstep(0.3, 0.75, N[i].y + (_nz(p * 3.0) - 0.5) * 0.8) * (1.0 - smoothstep(gy + 1.2, gy + 3.5, p.y) * 0.6)
			col = col.lerp(Color("#3E6A2C").lerp(Color("#76A044"), _nz(p * 7.0)), mz)
			var lo := 1.0 - smoothstep(-0.6, 0.1, N[i].y)
			col = col.darkened(0.3 * lo + 0.35 * (1.0 - smoothstep(gy, gy + 0.25, p.y)))
			C[i] = _lin(col, lerpf(1.0, 0.5, lo))
	if mode == 1:
		# moss on whatever faces up and round the damp foot, a little lichen
		for i in P.size():
			var p := P[i]
			var cv := C[i].a
			var gy := ground_y(p.x, p.z)
			var mz := smoothstep(0.35, 0.8, N[i].y + (_nz(p * 2.2) - 0.5) * 0.7) * 0.85
			mz = maxf(mz, (1.0 - smoothstep(gy + 0.1, gy + 0.9 + _nz(p * 1.3) * 0.6, p.y)) * smoothstep(0.35, 0.6, _nz(p * 3.1 + Vector3(5, 0, 0))) * (1.0 - cv * 0.4))
			var col := Color(C[i].r, C[i].g, C[i].b).linear_to_srgb()
			col = col.lerp(Color("#3E6A24").lerp(Color("#7EA440"), _nz(p * 6.0)), clampf(mz, 0.0, 1.0))
			col = col.lerp(Color("#A8AE8C"), smoothstep(0.68, 0.74, _nz(p * 5.0 + Vector3(7, 7, 7))) * cv * (1.0 - mz) * 0.7)
			col = col.darkened(0.4 * (1.0 - smoothstep(gy - 0.05, gy + 0.3, p.y)))
			C[i] = _lin(col, lerpf(cv, 1.0, mz * 0.5))
	var d: Dictionary = _pb if _ns else _pa
	var off: int = d.v.size()
	d.v.append_array(P)
	d.n.append_array(N)
	d.c.append_array(C)
	d.u.append_array(U)
	d.u2.append_array(U2)
	for k in ix:
		d.i.append(k + off)

## A sculpted stone (any kit mesh) baked into the shadowed prop mesh.
func _pstone(mesh: Mesh, xf: Transform3D, col: Color) -> void:
	var arr := mesh.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx = arr[Mesh.ARRAY_INDEX]
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for v in V:
		var w := xf * v
		P.append(w)
		C.append(_lin(col))
		U.append(Vector2(6.0, 0))
		U2.append(Vector2.ZERO)
	var ix := PackedInt32Array()
	if idx == null or (idx as PackedInt32Array).is_empty():
		for i in V.size():
			ix.append(i)
	else:
		ix = idx
	_pmesh(P, C, U, U2, ix, Vector3.ZERO, 2)

## A lumpy blob (moss cushion, fungus shelf) as a deformed UV sphere.
func _pblob(c: Vector3, rad: Vector3, b: Basis, col: Color, col2: Color, mid: float, amp := 0.25, seg := 10) -> void:
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var rows := seg / 2 + 1
	var sd := rng.randf() * 50.0
	for r in rows:
		var th := PI * r / (rows - 1)
		for j in seg:
			var ph := TAU * j / seg
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var k := 1.0 + amp * (_nz(d * 2.2 + Vector3(sd, 0, 0)) - 0.5) * 2.0
			P.append(c + b * (d * rad * k))
			var t := clampf(d.y * 0.5 + 0.5, 0.0, 1.0)
			var cc := col.lerp(col2, t * (0.7 + 0.6 * _nz(d * 5.0 + Vector3(0, sd, 0))))
			cc.a = lerpf(0.45, 1.0, t)
			C.append(cc)
			U.append(Vector2(mid, 0))
			U2.append(Vector2(float(j) / seg, t))
	_pgrid(P, C, U, U2, rows, seg, true)

static func _lin(c: Color, a := 1.0) -> Color:
	var l := c.srgb_to_linear()
	l.a = a
	return l

## Fallen log, bottom-left framing: ridged bark with plate cracks, moss in the
## crevices and over the top, a sawn end with growth rings and checks, a
## splintered far end, bracket fungi and moss cushions, darker where it sinks
## into the soil.
func _log(at: Vector3) -> void:
	at.y = ground_y(at.x, at.z)
	# runs back-left to front-right so the sawn end turns toward the camera
	var dir := Vector3(0.88, 0.0, 0.47).normalized()
	var nx := dir.cross(Vector3.UP).normalized()
	var NR := 22
	var S := 24
	var bark_a := Color("#5A4434")
	var bark_b := Color("#B49878")
	var moss_a := Color("#3A5E22")
	var moss_b := Color("#6E963A")
	var lichen := Color("#B4BA92")
	var ctr_of := func(t: float) -> Vector3:
		return at + dir * (t * 2.6 - 1.3) + Vector3(0, 0.25 + 0.02 * t, 0) + nx * 0.06 * sin(t * 3.0)
	var rad_of := func(t: float, a: float) -> Array:
		var f := sin(a * 12.0 + 1.1 * sin(t * 7.0 + a * 2.0) + 0.5 * sin(t * 19.0))
		var g := sin(t * 34.0 + a * 5.0 + sin(a * 12.0) * 2.0)
		var brk := smoothstep(0.82, 1.0, g)
		var r := 0.3 * (1.0 + 0.06 * t) * (1.0 + 0.04 * sin(t * 9.0 + a * 2.0))
		r += 0.05 * smoothstep(-0.3, 0.9, f) * (1.0 - 0.75 * brk)
		var cav := smoothstep(-0.6, 0.85, f) * (1.0 - 0.55 * brk)
		return [r, cav]
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var cols := S + 1
	for i in NR:
		var t := float(i) / (NR - 1)
		var c: Vector3 = ctr_of.call(t)
		for j in cols:
			# seam underneath, where nobody sees it
			var a := -PI * 0.5 + TAU * j / S
			var rc: Array = rad_of.call(t, a)
			var dn := nx * cos(a) + Vector3.UP * sin(a)
			var p: Vector3 = c + dn * float(rc[0])
			P.append(p)
			var cav: float = rc[1]
			var col := bark_a.lerp(bark_b, cav * (0.6 + 0.5 * _nz(p * 3.0)))
			var top := sin(a)
			var patch := smoothstep(0.45, 0.65, _nz(p * 1.8 + Vector3(2, 0, 0)))
			var mz := smoothstep(0.5, 0.9, top + (_nz(p * 2.6) - 0.5) * 0.8) * patch * (0.5 + 0.5 * (1.0 - cav))
			mz = maxf(mz, (1.0 - cav) * 0.85 * smoothstep(-0.3, 0.3, top) * smoothstep(0.42, 0.62, _nz(p * 4.0 + Vector3(3, 0, 0))))
			col = col.lerp(moss_a.lerp(moss_b, _nz(p * 7.0) * 0.8 + top * 0.2), clampf(mz, 0.0, 1.0))
			var lz := smoothstep(0.66, 0.74, _nz(p * 5.5 + Vector3(9, 9, 9))) * cav * (1.0 - mz) * smoothstep(-0.6, 0.3, top)
			col = col.lerp(lichen, lz * 0.8)
			col = col.darkened(0.45 * (1.0 - smoothstep(at.y, at.y + 0.22, p.y)))
			C.append(_lin(col, lerpf(cav, 1.0, mz * 0.6)))
			U.append(Vector2(0.0, t * 2.8))
			U2.append(Vector2(cos(a), sin(a)) * 2.8)
	_pgrid(P, C, U, U2, NR, cols, false)
	# sawn end (front-right, facing the camera): a bark lip, then the end grain recessed just inside
	var c0: Vector3 = ctr_of.call(1.0)
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	var RN := 7
	for k in RN:
		var rr := 1.0 - float(k) / (RN - 1)
		for j in S:
			var a := -PI * 0.5 + TAU * j / S
			var rc: Array = rad_of.call(1.0, a)
			var lip := 1.0 if k == 0 else 0.9
			var r: float = float(rc[0]) * (lip if k == 0 else 0.86 * rr)
			var inset := 0.0 if k == 0 else 0.015 + 0.01 * (1.0 - rr)
			P.append(c0 + dir * (0.002 - inset) + (nx * cos(a) + Vector3.UP * sin(a)) * r)
			var wc := Color("#D2B48A").lerp(Color("#E6CEA2"), 0.5 + 0.5 * sin(a * 3.0) * 0.3)
			if k == 0:
				wc = Color("#6A5240")
			wc = wc.darkened(0.35 * (1.0 - smoothstep(at.y, at.y + 0.2, P[P.size() - 1].y)))
			C.append(_lin(wc, 0.7 if k == 0 else 1.0))
			U.append(Vector2(1.0 if k > 0 else 0.0, 0))
			U2.append(Vector2(rr, a + PI * 0.5) if k > 0 else Vector2(cos(a), sin(a)) * 2.8)
	P.append(c0 - dir * 0.03)
	C.append(_lin(Color("#B0906A")))
	U.append(Vector2(1.0, 0))
	U2.append(Vector2(0.0, 0.0))
	var ix := PackedInt32Array()
	for k in RN - 1:
		for j in S:
			var a0 := k * S + j
			var b0 := k * S + (j + 1) % S
			ix.append_array(PackedInt32Array([a0, b0, a0 + S, b0, b0 + S, a0 + S]))
	var ci := P.size() - 1
	for j in S:
		ix.append_array(PackedInt32Array([(RN - 1) * S + j, (RN - 1) * S + (j + 1) % S, ci]))
	_pmesh(P, C, U, U2, ix, dir)
	# splintered far end: rings shrink and push out as uneven spikes of pale wood
	var c1: Vector3 = ctr_of.call(0.0)
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	var spl := []
	for j in S:
		spl.append(pow(_nz(Vector3(j * 0.9, 3.0, 1.0)), 2.0) * 0.32 + (0.12 if j % 7 == 3 else 0.0))
	for k in 5:
		var f := float(k) / 4.0
		for j in S:
			var a := -PI * 0.5 + TAU * j / S
			var rc: Array = rad_of.call(0.0, a)
			var r: float = float(rc[0]) * (1.0 - f * 0.85) * (1.0 if k == 0 else 0.93)
			P.append(c1 - dir * (float(spl[j]) * f + 0.02 * f) + (nx * cos(a) + Vector3.UP * sin(a)) * r)
			var wc := Color("#6A5240") if k == 0 else Color("#C8A880").lerp(Color("#8A6E50"), f * 0.6 + float(j % 3) * 0.1)
			C.append(_lin(wc, 0.6 if k == 0 else lerpf(0.55, 1.0, f)))
			U.append(Vector2(5.0, 0))
			U2.append(Vector2(float(j) / S, f))
	P.append(c1 - dir * 0.12)
	C.append(_lin(Color("#9A7A58"), 0.6))
	U.append(Vector2(5.0, 0))
	U2.append(Vector2.ZERO)
	ix = PackedInt32Array()
	for k in 4:
		for j in S:
			var a0 := k * S + j
			var b0 := k * S + (j + 1) % S
			ix.append_array(PackedInt32Array([a0, b0, a0 + S, b0, b0 + S, a0 + S]))
	ci = P.size() - 1
	for j in S:
		ix.append_array(PackedInt32Array([4 * S + j, 4 * S + (j + 1) % S, ci]))
	_pmesh(P, C, U, U2, ix, -dir)
	# moss cushions along the top, a couple slumping down the camera side
	for k in 9:
		var t := rng.randf_range(0.06, 0.92)
		var a := rng.randf_range(0.8, 2.3) if k < 7 else rng.randf_range(0.2, 0.6)
		var rc: Array = rad_of.call(t, a)
		var dn := nx * cos(a) + Vector3.UP * sin(a)
		var cpos: Vector3 = ctr_of.call(t) + dn * (float(rc[0]) - 0.01)
		var w := rng.randf_range(0.08, 0.15)
		var bx := (dir - dn * dir.dot(dn)).normalized()
		_pblob(cpos, Vector3(w * 1.5, w * 0.3, w), Basis(bx, dn, bx.cross(dn)), moss_a.darkened(0.45), moss_b.darkened(0.35), 2.0, 0.4, 8)
	# bracket fungi stepping up the camera side
	for k in 3:
		var t := 0.5 + k * 0.07
		var a := 0.15 + k * 0.22
		var dn := nx * cos(a) + Vector3.UP * sin(a)
		var cpos: Vector3 = ctr_of.call(t) + dn * 0.32
		var w := 0.13 - k * 0.025
		var side := dir
		_pblob(cpos, Vector3(w, w * 0.32, w * 0.8), Basis(side, Vector3.UP, side.cross(Vector3.UP)), Color("#8A6A44"), Color("#F0DEB4"), 5.0, 0.12, 8)
	_shroom(at - dir * 0.3 + nx * 0.48, 0.45)
	_shroom(at + dir * 0.05 + nx * 0.42, 0.3)

## Fern clump: arching fronds of swept, serrated leaflets with smooth shading,
## a midrib on each leaflet, older fronds lower and yellower, and a few
## curled fiddleheads in the middle.
func _fern(at: Vector3, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	var big := s > 1.0
	var nf := 12 if big else 8
	var dark := Color("#2A5A1C")
	var lite_c := Color("#9ED05A")
	var old := Color("#B8B04A")
	for f in nf:
		var a := TAU * f / nf + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var ln := rng.randf_range(0.95, 1.35) * s
		var lift := rng.randf_range(0.95, 1.35)
		var age := rng.randf() * rng.randf()
		var twist := rng.randf_range(-0.25, 0.25)
		var K := 9 if big else 6
		var spine := PackedVector3Array()
		for k in K:
			var t := float(k) / (K - 1)
			spine.append(at + dir * ln * t * 0.82 + side * twist * t * t * ln * 0.3 + Vector3(0, ln * lift * (0.95 * t - 0.82 * t * t) * (1.0 - age * 0.45), 0))
		# rachis
		var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
		for k in K:
			var t := float(k) / (K - 1)
			var tg := (spine[min(k + 1, K - 1)] - spine[max(k - 1, 0)]).normalized()
			var e1 := tg.cross(Vector3.UP).normalized()
			var e2 := e1.cross(tg).normalized()
			var r := lerpf(0.016, 0.004, t) * s
			for j in 3:
				var aa := TAU * j / 3.0
				P.append(spine[k] + (e1 * cos(aa) + e2 * sin(aa)) * r)
				C.append(_lin(Color("#4A5E22").lerp(Color("#7A9A3A"), t), 0.8))
				U.append(Vector2(4.0, 0))
				U2.append(Vector2(0.0, t))
		_pgrid(P, C, U, U2, K, 3, true)
		# leaflets
		var NP := 12 if big else 9
		for i in NP:
			var tp := 0.1 + 0.88 * float(i) / (NP - 1)
			var fk := tp * (K - 1)
			var k0 := int(floor(fk))
			var k1 := mini(k0 + 1, K - 1)
			var base := spine[k0].lerp(spine[k1], fk - k0)
			var T := (spine[k1] - spine[max(k0 - 1, 0)]).normalized()
			var NF := side.cross(T).normalized()
			if NF.y < 0.0:
				NF = -NF
			var L := (0.27 * pow(sin(PI * pow(tp, 0.8)), 0.85) * (1.0 - tp * 0.3) + 0.025) * s
			for sg in [-1.0, 1.0]:
				var sideT: Vector3 = (side - T * side.dot(T)).normalized() * sg
				var d0: Vector3 = (sideT * 0.82 + T * 0.57).normalized()
				var G := 4
				P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
				for g in G + 1:
					var u := float(g) / G
					var pc: Vector3 = base + d0 * L * u + NF * (0.07 * L * sin(PI * u)) - Vector3.UP * (0.28 * L * u * u) * (1.0 + age)
					var w := L * 0.19 * pow(sin(PI * (0.1 + 0.9 * u)), 0.8) * (1.0 - 0.3 * u) * (0.78 + 0.22 * absf(sin(u * PI * 4.5)))
					if g == G:
						w = 0.0
					var e := NF.cross(d0).normalized()
					for x in [-1.0, 1.0]:
						P.append(pc + e * w * x - NF * w * 0.12)
						var col := dark.lerp(lite_c, clampf(0.25 + 0.4 * tp + 0.35 * u - 0.15 * absf(x), 0.0, 1.0)).lerp(old, age * 0.8)
						C.append(_lin(col, lerpf(0.65, 1.0, smoothstep(0.0, 0.35, u))))
						U.append(Vector2(4.0, 0))
						U2.append(Vector2(x, u))
				_pgrid(P, C, U, U2, G + 1, 2, false, NF)
	# fiddleheads: young fronds still curled up like a violin scroll
	for k in (3 if s > 1.0 else 1):
		var a := rng.randf() * TAU
		var o := at + Vector3(cos(a), 0, sin(a)) * 0.08 * s
		var d := Vector3(cos(a + 1.3), 0, sin(a + 1.3))
		var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
		var pts := PackedVector3Array()
		var h := rng.randf_range(0.2, 0.3) * s
		for q in 11:
			var t := float(q) / 10.0
			if t < 0.55:
				pts.append(o + Vector3(0, h * t / 0.55, 0) + d * 0.03 * t)
			else:
				var ang := (t - 0.55) / 0.45 * TAU * 0.95
				var rr := 0.07 * s * (1.0 - (t - 0.55) / 0.45 * 0.7)
				pts.append(o + Vector3(0, h, 0) + d * 0.07 * s + (-d * cos(ang) + Vector3.UP * sin(ang)) * rr)
		for q in pts.size():
			var t := float(q) / (pts.size() - 1)
			var tg := (pts[min(q + 1, pts.size() - 1)] - pts[max(q - 1, 0)]).normalized()
			var ref := Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT
			var e1 := tg.cross(ref).normalized()
			var e2 := tg.cross(e1).normalized()
			var r := lerpf(0.018, 0.012, t) * s
			for j in 4:
				var aa := TAU * j / 4.0
				P.append(pts[q] + (e1 * cos(aa) + e2 * sin(aa)) * r)
				C.append(_lin(Color("#4A7A2A").lerp(Color("#86A84A"), t), 0.85))
				U.append(Vector2(4.0, 0))
				U2.append(Vector2(0.0, 0.5))
		_pgrid(P, C, U, U2, pts.size(), 4, true)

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
