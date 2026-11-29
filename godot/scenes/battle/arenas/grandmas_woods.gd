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
const MEADOW := preload("res://shaders/arenas/grandmas_woods_meadow.gdshader")
const HILLS := preload("res://shaders/arenas/grandmas_woods_hills.gdshader")
const SMOKE := preload("res://shaders/arenas/grandmas_woods_smoke.gdshader")
static var _leaf_tex: ImageTexture

var _cards: Array = []    # [Transform3D, Color]
var _pa := {}     # hand-built props that cast shadows: one vertex-coloured mesh (see _prop_*)
var _pb := {}     # the same for far or thin pieces that don't cast shadows
var _ns := false  # while true, pieces go to _pb

func theme() -> Dictionary:
	return {
		"shafts": {"count": 3, "col": Color(1.0, 0.85, 0.55), "alpha": 0.085, "x": Vector2(-10.0, 10.0), "z": Vector2(-11.0, -5.0), "w": Vector2(0.9, 2.0), "len": 17.0},
		"exposure": 0.96,
		"fog_amt": 0.42, "fog_begin": 24.0, "fog_end": 72.0, "fog_sky": 0.04,
		"grime_col": Color(0.28, 0.25, 0.18),
		"grime": 0.55,
		"stage": {"c": Vector3(0, 0, -1.0), "r": Vector2(6.0, 18.0), "dark": 0.35, "tint": Color(0.75, 0.82, 0.9)},
		"contrast": 1.1, "sat": 1.1,
		"sky": {"halo": 1.2, "zenith": Color("#3F8AE4"), "horizon": Color("#FFC47E"), "below": Color("#E8D8A8"), "sun_dir": Vector3(0.8, 0.53, -0.29),
			"sun_col": Color(1.0, 0.8, 0.5), "clouds": 0.42, "cloud_col": Color("#FFF2DC"), "cloud_shade": Color("#C8B4B8")},
		"amb": Color("#9ABCB4"), "amb_e": 0.3,
		"sun": Color(1.0, 0.8, 0.54), "sun_e": 2.5, "sun_rot": Vector3(-32, 110, 0),
		"fill": Color(0.6, 0.85, 0.88), "fill_e": 0.38, "fill_rot": Vector3(-25, -30, 0),
		"rim": Color(1.0, 0.86, 0.62), "rim_e": 2.0,
		"fog": Color("#D2D8C4"),
		"ground": {"hill": 1.6, "sun_g": Color("#A2C452"), "shade_g": Color("#30582A"), "olive": Color("#6E7834"),
			"path_col": Color("#B8A274"), "clover_col": Color("#3E7A2E"), "dapple": 0.35, "glow_col": Color(1.0, 0.8, 0.5)},
		"motes": [
			{"amount": 14, "col": Color(1.0, 0.55, 0.8), "energy": 1.0, "add": false, "size": 0.16, "box": Vector3(10, 1.5, 5), "pos": Vector3(0, 1.6, -2), "turb": 2.0, "turb_max": 0.4, "twinkle": 1.0, "spin": true},
			{"amount": 22, "col": Color(0.95, 0.75, 0.3), "energy": 1.0, "add": false, "size": 0.14, "box": Vector3(12, 0.5, 6), "pos": Vector3(0, 6.0, -3), "gravity": Vector3(0.2, -0.4, 0), "life": 9.0, "turb_max": 0.2, "twinkle": 1.0, "spin": true},
			{"amount": 30, "col": Color(1.0, 0.9, 0.6), "energy": 1.6, "size": 0.03, "box": Vector3(10, 2.5, 5), "pos": Vector3(0, 2.6, -3), "turb_max": 0.05},
		],
	}

## The kit floor, with the meadow surface swapped in (same lift, so ground_y
## still matches). The floor casts no shadow: its gentle hills never shade
## anything, and the shadow passes were drawing all 22k of its triangles twice.
func _ground() -> void:
	super._ground()
	ground_mat.shader = MEADOW
	ground_mat.set_shader_parameter("noise_tex", noise_tex)
	for k in T.ground:
		ground_mat.set_shader_parameter(k, T.ground[k])
	_stage(ground_mat)
	for c in get_children():
		if c is MeshInstance3D and c.material_override == ground_mat:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func dress() -> void:
	_prop_begin()
	# grandma's cottage: the focal point, brought down and right so the whole
	# roof sits below the health bars
	var cot := Vector3(-3.3, 0, -16.4)
	cot.y = ground_y(cot.x, cot.z) - 0.42
	var cyaw := 0.42
	var ck := 0.82
	_cottage(cot, cyaw, ck)
	# leafy trees: card crowns, ridged trunks, roots
	_tree(Vector3(-11.5, 0, -4.6), 5.2, 1.35)
	_tree(Vector3(10.8, 0, -5.6), 5.6, 1.45)
	_tree(Vector3(15.0, 0, -11.0), 5.4, 1.4)
	_tree(Vector3(-14.5, 0, -12.5), 5.8, 1.45)
	# the back row sits deep in the fog: no shadow casting
	_ns = true
	_tree(Vector3(7.0, 0, -22.0), 5.8, 1.4)
	_tree(Vector3(9.5, 0, -18.5), 6.0, 1.4)
	_tree(Vector3(2.6, 0, -21.0), 6.4, 1.5)
	_tree(Vector3(-10.5, 0, -19.0), 6.0, 1.5)
	for i in 10:
		var x := -38.0 + i * 8.0 + rng.randf_range(-2, 2)
		if absf(x + 3.3) < 5.5:
			continue
		_far_tree(Vector3(x, 0, -27.0 - rng.randf() * 5.0), rng.randf_range(5.0, 7.0), 1.8)
	_ns = false
	_hills()
	_leaf_cards()
	# picket fence along the back of the meadow, with a gate gap for the path
	_picket(Vector3(-13.5, 0, -8.6), Vector3(-5.0, 0, -9.0))
	_picket(Vector3(-2.6, 0, -9.0), Vector3(6.5, 0, -8.6))
	_picket(Vector3(9.0, 0, -8.4), Vector3(14.0, 0, -8.0))
	var white := mat(Color("#E8E4DC"), Color("#FFFFFF"), 0, 1.2, 0.7)
	for gx in [-5.0, -2.6]:
		box(Vector3(gx, ground_y(gx, -9.0) + 0.55, -9.0), Vector3(0.18, 1.1, 0.18), white, Vector3.ZERO, 0.03)
		ball(Vector3(gx, ground_y(gx, -9.0) + 1.16, -9.0), 0.1, white, Vector3.ONE, 8)
	# laundry line to the right of the cottage, three patchwork quilts
	_laundry(Vector3(0.9, 0, -11.4), Vector3(6.3, 0, -10.6))
	# stepping stones from the lane edge to grandma's door
	var door := cot + Basis(Vector3.UP, cyaw) * (Vector3(0.6, 0, 3.7) * ck)
	var path := [Vector3(-3.0, 0, -2.2), Vector3(-3.3, 0, -3.4), Vector3(-3.4, 0, -4.7), Vector3(-3.7, 0, -6.0), Vector3(-3.8, 0, -7.4), Vector3(-3.8, 0, -8.8), Vector3(-4.0, 0, -10.2), door.lerp(Vector3(-4.0, 0, -10.2), 0.5), door]
	var sm := mat(Color("#A8A090"), Color("#D8D0C0"), 0, 4, 0.85)
	for i in path.size():
		var p: Vector3 = path[i]
		p.y = ground_y(p.x, p.z) + 0.01
		_place(lumpy(_sphere(0.5, 10), 0.07, 3.0, i % 6), sm, p + Vector3(0, 0.03, 0), Vector3(0, rng.randf() * TAU, 0), Vector3(1.0 + rng.randf() * 0.25, 0.2, 0.85))
	# her window throws a warm pool of light on the grass in front of the door
	var wp := cot + Basis(Vector3.UP, cyaw) * (Vector3(-0.2, 0, 5.4) * ck)
	ground_mat.set_shader_parameter("win_pool", Vector4(wp.x, wp.z, 3.0, 0.9))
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
		"skip": func(x, z): return pow(x / 6.5, 2) + pow((z + 0.2) / 2.6, 2) < 1.0 or (absf(x + 3.6) < 0.9 and z < -1.5 and z > -11.0) or not _grassy(x, z)})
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

## Grass on the hills only along their crests, so the slopes read as smooth
## gradients; the flat meadow keeps its tufts.
func _grassy(x: float, z: float) -> bool:
	var d := Vector2(x * 0.55, z * 0.42 if z > 0.0 else z).length()
	var ring := smoothstep(4.5, 9.0, d)
	if ring < 0.3:
		return true
	var y := ground_y(x, z)
	var lap := y - 0.25 * (ground_y(x + 1.2, z) + ground_y(x - 1.2, z) + ground_y(x, z + 1.2) + ground_y(x, z - 1.2))
	return lap > 0.035 or rng.randf() < 0.08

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
	for i in 14:
		var t := float(i) / 13.0
		var y := t * h
		var c := at + Vector3(sin(t * 2.0 + at.x) * 0.25 * t, y, sin(t * 1.6 + at.z) * 0.2 * t)
		spine.append(c)
		var R: float = lerpf(0.4, 0.22, t) * s + 0.35 * s * exp(-y * 2.2)
		var ring := PackedVector3Array()
		var cv := PackedFloat32Array()
		for j in 20:
			var a := TAU * j / 20.0
			# broad bark plates split by narrow deep fissures that wander up the trunk
			var rd0 := sin(a * 9.0 + y * 0.9 + sin(y * 2.3 + a * 3.0) * 0.6 + at.x)
			var rd := 2.0 * pow(0.5 + 0.5 * rd0, 0.55) - 1.0
			var rr := R * (1.0 + 0.14 * rd) + 0.34 * s * pow(maxf(0.0, cos(a * 5.0 + at.z)), 3.0) * exp(-y * 1.6)
			ring.append(c + Vector3(cos(a), 0, sin(a)) * rr)
			cv.append(0.5 + 0.5 * rd)
		rings.append(ring)
		cavs.append(cv)
	_bark_rings(rings, cavs, spine)
	# exposed roots snaking out from the buttresses, diving back into the soil
	for k in 5:
		var a := TAU * k / 5.0 + at.z + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var sd := Vector3(-d.z, 0, d.x)
		var ln := rng.randf_range(1.3, 2.0)
		var pts := PackedVector3Array()
		for q in 6:
			var t := q / 5.0
			var p := at + d * (0.25 + t * ln) * s + sd * sin(t * 4.0 + k) * 0.15 * s
			p.y = ground_y(p.x, p.z) + 0.26 * s * pow(1.0 - t, 1.5) + 0.04 * s * sin(t * PI) - 0.03
			pts.append(p)
		_limb(pts, 0.2 * s, 0.025, 7)
	# limbs into the crown
	var crown := spine[13] + Vector3(0, 1.0 * s, 0)
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf()
		var p0 := spine[rng.randi_range(7, 11)]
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
	var tp := PackedVector3Array()
	for q in 5:
		var t := q / 4.0
		tp.append(at + Vector3(sin(t * 2.0 + at.x) * 0.15, t * h, 0))
	_limb(tp, 0.34 * s, 0.17 * s, 9)
	for q in 3:
		var a := TAU * q / 3.0 + at.x
		var d := Vector3(cos(a), 0, sin(a))
		var rp := PackedVector3Array()
		for k in 4:
			var t := k / 3.0
			var p := at + d * (0.2 + t * 0.9) * s
			p.y = ground_y(p.x, p.z) + 0.2 * s * (1.0 - t)
			rp.append(p)
		_limb(rp, 0.16 * s, 0.03, 6)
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

# ---- backdrop (round 5) -----------------------------------------------------------
## Four ranges of hills behind the wood, each lighter and bluer than the one in
## front, wooded crowns on the near two, soft peaks on the last, valley mist
## pooling at the foot of every range and a warm edge where the low sun from
## the right catches the ridges. One vertex-coloured mesh, one draw.
func _hills() -> void:
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.fractal_octaves = 3
	var haze_b := Color("#B9CDD2")
	var mist := Color("#EDE3C6")
	var sunc := Color("#FFD9A0")
	# z, low, high, colour, wooded, haze, crown size, peakiness
	var L := [
		[-38.0, 0.6, 5.0, Color("#456E50"), 1.0, 0.22, 0.75, 0.0],
		[-50.0, 2.6, 8.4, Color("#5A8270"), 0.8, 0.38, 0.9, 0.1],
		[-64.0, 3.8, 11.0, Color("#7898A0"), 0.4, 0.54, 0.0, 0.35],
		[-84.0, 5.0, 15.5, Color("#9AB2C4"), 0.0, 0.68, 0.0, 0.8],
	]
	var V := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array()
	for li in L.size():
		var l: Array = L[li]
		var z: float = l[0]
		var D := 8.5 - z
		var half := D * 0.72 + 6.0
		var seg := 0.22 + li * 0.12
		var n := int(half * 2.0 / seg)
		fn.seed = 91 + li * 7
		fn.frequency = 0.022 - li * 0.003
		var tops := PackedFloat32Array()
		for i in n + 1:
			var x := -half + half * 2.0 * i / n
			var u := fn.get_noise_1d(x) * 0.5 + 0.5
			var t: float = lerpf(l[1], l[2], u)
			# soft peaks on the far ranges
			var pk: float = l[7]
			if pk > 0.0:
				t += pk * 3.2 * pow(1.0 - absf(fn.get_noise_1d(x * 1.7 + 40.0)), 3.0)
			# rounded tree crowns along the near ridges
			var cs: float = l[6]
			if cs > 0.0:
				var cell := floorf(x / cs)
				var f := (x / cs - cell) * 2.0 - 1.0
				var rnd := fposmod(sin(cell * 12.9898 + li * 3.1) * 43758.5453, 1.0)
				t += sqrt(maxf(0.0, 1.0 - f * f)) * cs * (0.12 + 0.34 * rnd * rnd)
			tops.append(t)
		var base: Color = (l[3] as Color).lerp(haze_b, l[5])
		var off := V.size()
		for i in n + 1:
			var x := -half + half * 2.0 * i / n
			var t := tops[i]
			var slope := (tops[mini(i + 1, n)] - tops[maxi(i - 1, 0)]) / (seg * 2.0)
			var lit := clampf(-slope * 1.6, 0.0, 1.0)
			var warm := (0.1 + 0.22 * lit) * (1.0 - float(l[5]) * 0.6)
			var ridge := base.lerp(sunc, warm).lightened(0.06)
			var body := base.lerp(sunc, warm * 0.35)
			var foot := base.lerp(mist, 0.55 + float(l[5]) * 0.25)
			var rows := [[t, ridge], [t - 0.45, body], [lerpf(t, -2.0, 0.45), body.lerp(foot, 0.35)], [-3.0, foot]]
			for r in rows:
				V.append(Vector3(x, r[0], z - (3.0 - r[0]) * 0.02))
				var cc: Color = (r[1] as Color).srgb_to_linear()
				cc.a = l[4]
				C.append(cc)
		for i in n:
			for r in 3:
				var a := off + i * 4 + r
				I.append_array(PackedInt32Array([a, a + 4, a + 1, a + 1, a + 4, a + 5]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = I
	var N := PackedVector3Array()
	N.resize(V.size())
	N.fill(Vector3(0, 0, 1))
	arr[Mesh.ARRAY_NORMAL] = N
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = HILLS
	m.set_shader_parameter("noise_tex", noise_tex)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	mi.set_meta("no_contact", true)
	add_child(mi)

## Chimney smoke: soft puffs that swell, drift off to the right on the breeze
## and fade, so the plume reads against the dark canopy. One particle draw.
func _smoke(at: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	for i in n:
		var sd := rng.randf()
		var ph := (float(i) + rng.randf_range(-0.2, 0.2)) / n
		for k in [0, 1, 2, 0, 2, 3]:
			var q: Vector2 = [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)][k]
			st.set_uv(q)
			st.set_uv2(Vector2(ph, sd))
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3.ZERO)
	var m := ShaderMaterial.new()
	m.shader = SMOKE
	m.set_shader_parameter("noise_tex", noise_tex)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(7, 5, 4))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	mi.set_meta("no_contact", true)
	mi.position = at
	add_child(mi)

# ---- cottage ----------------------------------------------------------------------
## Grandma's cottage (round 4): cream plaster walls in a dark timber frame
## (beveled beams, diagonal braces) on a grey fieldstone plinth, fish-scale
## clay roof, stone chimney with a smoke plume, glowing windows with shutters
## and flower boxes, a little canopy over the green door, a climbing-rose
## trellis beside it and a porch deck with grandma's rocking chair. Walls,
## frame, plinth, roof deck, door and trellis are baked into the prop mesh.
func _cottage(at: Vector3, yaw: float, k: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var P := func(v: Vector3) -> Vector3: return at + b * (v * k)
	var R := Vector3(0, yaw, 0)
	var WT := 3.05     # wall top
	var RH := 1.95     # roof rise
	var timber := Color("#4A3426")
	# grey stone plinth, with fieldstones set into the two sides the camera sees
	_pbeam(P.call(Vector3(0, -0.2, 0)), P.call(Vector3(0, 0.62, 0)), 6.25 * k, 4.25 * k, b.z, Color("#7E7A74"), 6.0, 0.05 * k)
	for side in [0, 3]:
		var ln := 6.2 if side == 0 else 4.2
		var n := int(ln / 0.5)
		for row in 2:
			for q in n:
				var u := -ln * 0.5 + (q + 0.5 + row * 0.5) * ln / n
				if absf(u) > ln * 0.5 - 0.1:
					continue
				var y := 0.18 + row * 0.3
				var lp := Vector3(u, y, 2.13) if side == 0 else Vector3(-3.13, y, u)
				var sb := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(1.0, 0.62, 0.75) * rng.randf_range(0.85, 1.1))
				_pstone(lumpy(_sphere(0.26 * k, 8), 0.06 * k, 3.0 / k, (q + row) % 6), Transform3D(sb, P.call(lp)), Color("#8A8680").lerp(Color("#B2ACA2"), rng.randf()))
	# cream plaster walls
	_pbeam(P.call(Vector3(0, 0.55, 0)), P.call(Vector3(0, WT, 0)), 6.0 * k, 4.0 * k, b.z, Color("#F6E4BC"), 7.0, 0.03 * k)
	# timber frame on the front (z = +2) and the left side (x = -3)
	var fz := 2.04
	var beam := func(p0: Vector3, p1: Vector3, w := 0.15) -> void:
		var front := absf(p0.z - p1.z) < 0.01 and absf(p0.z) > 1.9
		var c := timber.lerp(Color("#6A4A34"), rng.randf() * 0.5)
		_pbeam(P.call(p0), P.call(p1), w * k, 0.09 * k, b.z if front else b.x, c, 8.0, 0.025 * k)
	var DX := 0.6     # door
	var WL := -1.6    # left window
	var WR := 2.2     # right window
	beam.call(Vector3(-3.0, 0.62, fz), Vector3(3.0, 0.62, fz), 0.18)
	beam.call(Vector3(-3.0, WT - 0.06, fz), Vector3(3.0, WT - 0.06, fz), 0.18)
	for x in [-2.92, 2.92, WL + 0.72, WL - 0.72, DX - 0.66, DX + 0.66, WR - 0.72, WR + 0.72]:
		beam.call(Vector3(x, 0.62, fz), Vector3(x, WT - 0.06, fz))
	for seg in [[-2.92, WL - 0.72], [WR + 0.72, 2.92]]:
		beam.call(Vector3(seg[0], 1.5, fz), Vector3(seg[1], 1.5, fz), 0.12)
	beam.call(Vector3(-2.92, 0.7, fz), Vector3(WL - 0.72, 1.45, fz), 0.12)
	beam.call(Vector3(2.92, 0.7, fz), Vector3(WR + 0.72, 1.45, fz), 0.12)
	beam.call(Vector3(DX - 0.66, 2.66, fz), Vector3(DX + 0.66, 2.66, fz), 0.16)
	var sx := -3.04
	beam.call(Vector3(sx, 0.62, -2.0), Vector3(sx, 0.62, 2.0), 0.18)
	beam.call(Vector3(sx, WT - 0.06, -2.0), Vector3(sx, WT - 0.06, 2.0), 0.18)
	for z in [-1.92, 0.0, 1.92]:
		beam.call(Vector3(sx, 0.62, z), Vector3(sx, WT - 0.06, z))
	beam.call(Vector3(sx, 1.95, -1.92), Vector3(sx, 1.95, 1.92), 0.12)
	beam.call(Vector3(sx, 0.7, -1.85), Vector3(sx, 1.9, -0.08), 0.12)
	beam.call(Vector3(sx, 0.7, 1.85), Vector3(sx, 1.9, 0.08), 0.12)
	beam.call(Vector3(sx, 2.0, -1.85), Vector3(sx, WT - 0.12, -0.6), 0.12)
	beam.call(Vector3(sx, 2.0, 1.85), Vector3(sx, WT - 0.12, 0.6), 0.12)
	# roof deck (ridge along x), gables in plaster with a king post, fascia boards
	var deck := Color("#5A2A20")
	for sd in [-1.0, 1.0]:
		var Pq := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
		for row in 2:
			for col in 2:
				var x := -3.55 + col * 7.1
				var zz: float = sd * (2.5 if row == 0 else 0.0)
				var yy: float = WT - 0.05 if row == 0 else WT + RH
				Pq.append(P.call(Vector3(x, yy, zz)))
				C.append(_lin(deck, 0.6 if row == 0 else 1.0))
				U.append(Vector2(5.0, 0))
				U2.append(Vector2(x, zz))
		_pgrid(Pq, C, U, U2, 2, 2, false, b * Vector3(0, 1, sd))
	for gx in [-3.0, 3.0]:
		var Pq := PackedVector3Array([P.call(Vector3(gx, WT - 0.02, -2.0)), P.call(Vector3(gx, WT - 0.02, 2.0)), P.call(Vector3(gx, WT + RH * 0.92, 0.0))])
		var C := PackedColorArray([_lin(Color("#E6DABE"), 0.8), _lin(Color("#E6DABE"), 0.8), _lin(Color("#D8CCB0"), 0.5)])
		_pmesh(Pq, C, PackedVector2Array([Vector2(7, 0), Vector2(7, 0), Vector2(7, 0)]), PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), PackedInt32Array([0, 1, 2]), b * Vector3(signf(gx), 0, 0))
		var gxx: float = gx + signf(gx) * 0.05
		beam.call(Vector3(gxx, WT, 0.0), Vector3(gxx, WT + RH * 0.9, 0.0), 0.12)
		beam.call(Vector3(gxx, WT + 0.05, -1.95), Vector3(gxx, WT + 0.05, 1.95), 0.14)
		for sd in [-1.0, 1.0]:
			var e0 := Vector3(gx + signf(gx) * 0.55, WT - 0.1, sd * 2.55)
			var e1 := Vector3(gx + signf(gx) * 0.55, WT + RH + 0.08, 0.0)
			_pbeam(P.call(e0), P.call(e1), 0.22 * k, 0.06 * k, b.x, Color("#6A3A2A"), 8.0, 0.02 * k)
	# fish-scale clay shingles, mossy in the lower rows
	var slope := atan2(RH, 2.45)
	var tiles := [mat(Color("#A8342A"), Color("#D85A44"), at.y + WT * k, at.y + (WT + RH) * k, 0.6), mat(Color("#983026"), Color("#C24E3C"), at.y + WT * k, at.y + (WT + RH) * k, 0.65), mat(Color("#B8462E"), Color("#E0704E"), at.y + WT * k, at.y + (WT + RH) * k, 0.55)]
	var mossy := [mat(Color("#5A6A34"), Color("#86984A"), 0, 9, 0.95), mat(Color("#6E5A34"), Color("#8E8048"), 0, 9, 0.95)]
	var rows := 10
	for sd in [-1.0, 1.0]:
		for row in rows:
			var t := (row + 0.5) / rows
			var z: float = sd * 2.45 * (1.0 - t) + sd * 0.06
			var y := WT + RH * t + 0.08
			var off := 0.24 if row % 2 == 1 else 0.0
			for q in 15:
				var x := -3.4 + off + q * 0.48
				if x > 3.5:
					continue
				var m: Material = tiles[rng.randi() % 3]
				if row < 3 and rng.randf() < 0.45 - row * 0.12:
					m = mossy[rng.randi() % 2]
				ball(P.call(Vector3(x, y, z)), 0.3 * k, m, Vector3(1.0, 0.18, 0.95), 8, Vector3(-sd * slope + rng.randf_range(-0.05, 0.05), yaw + rng.randf_range(-0.04, 0.04), 0), false)
	box(P.call(Vector3(0, WT + RH + 0.08, 0)), Vector3(7.3, 0.22, 0.34) * k, tiles[1], R, 0.1)
	# stone chimney rising through the back slope, a soft smoke plume curling away
	var cx := -1.9
	var cz := -0.75
	_pbeam(P.call(Vector3(cx, WT, cz)), P.call(Vector3(cx, WT + 0.1 + 8 * 0.28, cz)), 0.66 * k, 0.56 * k, b.z, Color("#8A847A"), 6.0, 0.03 * k)
	for row in 8:
		var y := WT + 0.1 + row * 0.28
		var o := 0.1 if row % 2 == 0 else -0.1
		for lp in [Vector3(cx - 0.17 + o, y, cz + 0.27), Vector3(cx + 0.17 + o, y, cz + 0.27), Vector3(cx - 0.33, y, cz + o)]:
			var cb := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(1.0, 0.62, 0.9) * rng.randf_range(0.9, 1.1))
			_pstone(lumpy(_sphere(0.24 * k, 6), 0.05 * k, 3.5 / k, (row + int(lp.x * 10.0)) % 6), Transform3D(cb, P.call(lp)), Color("#8A8276").lerp(Color("#B0A496"), rng.randf()))
	var ctop := WT + 0.1 + 8 * 0.28
	box(P.call(Vector3(cx, ctop, cz)), Vector3(0.9, 0.14, 0.82) * k, mat(Color("#5A524C"), Color("#7A7068"), 0, 9, 0.9), R, 0.04)
	cyl(P.call(Vector3(cx, ctop + 0.2, cz)), 0.15 * k, 0.17 * k, 0.28 * k, mat(Color("#8A4A34"), Color("#A85E44"), 0, 9, 0.85), 10)
	_smoke(P.call(Vector3(cx, ctop + 0.42, cz)))
	# green plank door with an arched top
	var green := Color("#3E7A5A")
	var gm := mat(Color("#3E7A5A"), Color("#5E9A7A"), 0, 9, 0.7)
	_pbeam(P.call(Vector3(DX, 0.62, 2.05)), P.call(Vector3(DX, 2.6, 2.05)), 1.1 * k, 0.1 * k, b.z, green, 8.0, 0.02 * k)
	for q in 3:
		_pbeam(P.call(Vector3(DX - 0.36 + q * 0.36, 0.64, 2.1)), P.call(Vector3(DX - 0.36 + q * 0.36, 2.58, 2.1)), 0.04 * k, 0.03 * k, b.z, green.darkened(0.35), 8.0, 0.01 * k)
	cyl(P.call(Vector3(DX, 2.6, 2.05)), 0.55 * k, 0.55 * k, 0.1 * k, gm, 16, Vector3(PI * 0.5, yaw, 0))
	ball(P.call(Vector3(DX + 0.36, 1.6, 2.15)), 0.06 * k, mat(Color("#E8C24E"), Color("#FFE89A"), 0, 9, 0.3), Vector3.ONE, 6)
	# a little tiled canopy over the door on two brackets
	for sd in [-1.0, 1.0]:
		box(P.call(Vector3(DX + sd * 0.4, 2.98, 2.45)), Vector3(0.9, 0.07, 0.95) * k, tiles[1], (Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), -sd * 0.5)).get_euler(), 0.02)
		_pbeam(P.call(Vector3(DX + sd * 0.6, 2.7, 2.08)), P.call(Vector3(DX + sd * 0.6, 2.9, 2.75)), 0.07 * k, 0.07 * k, b.x, timber, 8.0, 0.015 * k)
	# windows: warm glow, mullions, shutters, flower boxes with red and yellow blooms
	var red := mat(Color("#D8282E"), Color("#FF5A4A"), 0, 9, 0.5)
	var yel := mat(Color("#F0B020"), Color("#FFE04A"), 0, 9, 0.5)
	var leafm := mat(Color("#2E6A26"), Color("#5A9A3A"), 0, 9, 0.75)
	for x in [WL, WR]:
		box(P.call(Vector3(x, 2.05, 2.05)), Vector3(1.0, 0.9, 0.06) * k, mat(Color(1.0, 0.85, 0.55), Color(1.0, 0.92, 0.7), 0, 9, 0.4, Color(1.0, 0.75, 0.4), 1.1), R, 0.02)
		beam.call(Vector3(x, 1.6, fz + 0.03), Vector3(x, 2.5, fz + 0.03), 0.05)
		beam.call(Vector3(x - 0.5, 2.05, fz + 0.03), Vector3(x + 0.5, 2.05, fz + 0.03), 0.05)
		beam.call(Vector3(x - 0.58, 2.52, fz + 0.02), Vector3(x + 0.58, 2.52, fz + 0.02), 0.1)
		for sh in [-1.0, 1.0]:
			var sc: Vector3 = P.call(Vector3(x + sh * 0.83, 2.05, 2.12))
			_pbeam(sc - b.y * 0.5 * k, sc + b.y * 0.5 * k, 0.42 * k, 0.05 * k, b * Basis(Vector3.UP, sh * 0.12) * Vector3(0, 0, 1), green.lightened(0.05), 8.0, 0.015 * k)
		box(P.call(Vector3(x, 1.5, 2.26)), Vector3(1.25, 0.24, 0.32) * k, mat(Color("#7A4A2E"), Color("#9A6A44"), 0, 9, 0.85), R, 0.03)
		for q in 9:
			var fx: float = x - 0.52 + q * 0.13
			ball(P.call(Vector3(fx, 1.68 + rng.randf() * 0.06, 2.28 + rng.randf_range(-0.08, 0.08))), 0.09 * k, leafm, Vector3(1.2, 0.8, 1.0), 6, Vector3.ZERO, false)
			ball(P.call(Vector3(fx + 0.03, 1.78 + rng.randf() * 0.08, 2.3 + rng.randf_range(-0.08, 0.1))), 0.075 * k, red if q % 2 == 0 else yel, Vector3(1, 0.7, 1), 6, Vector3.ZERO, false)
	# climbing-rose trellis between the left window and the door
	_trellis(P, b, k, Vector3(-0.32, 0.62, 2.12))
	# porch deck at plinth height, a step down to the path, grandma's rocker
	var wood := mat(Color("#8A6A48"), Color("#A88660"), 0, 9, 0.8)
	for q in 5:
		box(P.call(Vector3(-0.2, 0.6, 2.4 + q * 0.27)), Vector3(4.6, 0.08, 0.25) * k, wood, Vector3(0, yaw, rng.randf_range(-0.008, 0.008)), 0.02)
	box(P.call(Vector3(DX, 0.3, 3.8)), Vector3(1.5, 0.12, 0.42) * k, wood, R, 0.03)
	_rocker(P.call(Vector3(-1.75, 0.64, 2.95)), yaw - 0.45, k)

## Lattice of white slats on the wall, a climbing rose of dark leaf clusters
## and red blooms (each a ring of petals round a darker heart) scrambling up
## it and onto the canopy, all in the prop mesh.
func _trellis(P: Callable, b: Basis, k: float, base: Vector3) -> void:
	var paint := Color("#EEE8DA")
	for q in 3:
		var x := base.x - 0.22 + q * 0.22
		_pbeam(P.call(Vector3(x, base.y, base.z)), P.call(Vector3(x, 2.85, base.z)), 0.045 * k, 0.04 * k, b.z, paint, 8.0, 0.01 * k)
	for q in 8:
		var y := base.y + 0.18 + q * 0.28
		_pbeam(P.call(Vector3(base.x - 0.3, y, base.z + 0.03)), P.call(Vector3(base.x + 0.3, y, base.z + 0.03)), 0.04 * k, 0.035 * k, b.z, paint, 8.0, 0.01 * k)
	var leaf_a := Color("#1E4A1A")
	var leaf_b := Color("#4E8A30")
	var pts := []
	for q in 34:
		var t := float(q) / 33.0
		var y := lerpf(base.y + 0.1, 3.05, t) + rng.randf_range(-0.1, 0.1)
		var x := base.x + sin(t * 9.0) * 0.22 + rng.randf_range(-0.12, 0.12) + (0.55 * smoothstep(0.82, 1.0, t))
		var z := base.z + 0.08 + rng.randf_range(0.0, 0.08) + 0.4 * smoothstep(0.85, 1.0, t)
		pts.append(Vector3(x, y, z))
	for p in pts:
		var w := rng.randf_range(0.09, 0.14) * k
		_pblob(P.call(p), Vector3(w * 1.3, w, w * 0.8), b * Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, 0)), leaf_a, leaf_b, 2.0, 0.45, 8)
	# a bushy foot where the rose comes out of the ground
	for q in 5:
		var w := rng.randf_range(0.16, 0.24) * k
		_pblob(P.call(base + Vector3(rng.randf_range(-0.35, 0.35), 0.12, rng.randf_range(0.1, 0.35))), Vector3(w * 1.2, w, w), b, leaf_a, leaf_b, 2.0, 0.4, 8)
	for q in 26:
		var p: Vector3 = pts[rng.randi() % pts.size()] + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.08, 0.08), 0.1)
		if q < 5:
			p = base + Vector3(rng.randf_range(-0.4, 0.4), 0.3 + rng.randf() * 0.2, 0.35)
		_rose(P.call(p), b * Vector3(0, 0, 1), rng.randf_range(0.055, 0.08) * k)

func _rose(c: Vector3, n: Vector3, r: float) -> void:
	var t := n.cross(Vector3.UP).normalized()
	var u := t.cross(n).normalized()
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var deep := Color("#B01828")
	var lite := Color("#FF4A58") if rng.randf() < 0.75 else Color("#FF8AA0")
	P.append(c + n * r * 0.55)
	C.append(_lin(deep, 0.5))
	U.append(Vector2(5.0, 0))
	U2.append(Vector2.ZERO)
	var S := 10
	for ring in 2:
		var rr := r * (0.55 if ring == 0 else 1.0)
		var hh := r * (0.45 if ring == 0 else 0.12)
		for j in S:
			var a := TAU * j / S + ring * 0.3
			var wob := 1.0 + 0.18 * sin(a * 5.0 + ring)
			P.append(c + (t * cos(a) + u * sin(a)) * rr * wob + n * hh)
			C.append(_lin(deep.lerp(lite, 0.55 + ring * 0.45), 0.75 + ring * 0.25))
			U.append(Vector2(5.0, 0))
			U2.append(Vector2.ZERO)
	for j in S:
		ix.append_array(PackedInt32Array([0, 1 + j, 1 + (j + 1) % S]))
		var a0 := 1 + j
		var b0 := 1 + (j + 1) % S
		ix.append_array(PackedInt32Array([a0, b0, a0 + S, b0, b0 + S, a0 + S]))
	_pmesh(P, C, U, U2, ix, n)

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
	var lp := func(t: float) -> Vector3: return p0.lerp(p1, t) - Vector3(0, sin(t * PI) * 0.3, 0)
	var line := mat(Color("#CFC6B4"), Color("#E8E0D0"), 0, 9, 0.8)
	var pts := []
	var rad := []
	for q in 17:
		pts.append(lp.call(q / 16.0))
		rad.append(0.017)
	tube(Vector3.ZERO, pts, rad, line, 4, false)
	var d := p1 - p0
	var ln := d.length()
	var bb := Basis(Vector3.UP, atan2(-d.z, d.x))
	# round 6: soft cottage-fabric palettes (faded, never candy), one per quilt,
	# with its binding colour
	var pals := [
		[[Color("#C46A5C"), Color("#E3A3A0"), Color("#D8B060"), Color("#F3E9D2"), Color("#93AE80"), Color("#6F8DB0")], Color("#F1E6CC")],
		[[Color("#8FB07D"), Color("#9DBBD4"), Color("#EFD9A0"), Color("#A996C4"), Color("#F2E7D0"), Color("#D98E8E")], Color("#B9564A")],
		[[Color("#6688B0"), Color("#ECD49A"), Color("#DE9A80"), Color("#9CC9B8"), Color("#F3E9D2"), Color("#D2AE62")], Color("#5A7AA2")],
	]
	var dims := [Vector2(1.46, 1.42), Vector2(1.38, 1.56), Vector2(1.46, 1.36)]
	var centres := [0.2, 0.5, 0.8]
	for qi in 3:
		_quilt(lp, centres[qi], ln, bb, qi, pals[qi][0], pals[qi][1], dims[qi].x, dims[qi].y)
	# spare pegs clipped on the bare line between the quilts
	for t in [0.065, 0.35, 0.65, 0.935]:
		var at: Vector3 = lp.call(t)
		_peg(at, bb, 0.0, 7 + int(t * 10.0))

## A wooden (or the odd pastel plastic) clothes peg gripping the line at
## `at`: two prongs either side of the cloth, a wire spring, the head above.
func _peg(at: Vector3, bb: Basis, cz: float, k: int) -> void:
	var cols := [Color("#D8B888"), Color("#CBA676"), Color("#DEC296"), Color("#E07A70"), Color("#D8B888"), Color("#7FAAD0"), Color("#CBA676"), Color("#8CC08A")]
	var col: Color = cols[k % cols.size()]
	var plastic := k % cols.size() in [3, 5, 7]
	var id := 5.0 if plastic else 8.0
	var tilt := 0.012 * sin(k * 2.3)
	for side: float in [-1.0, 1.0]:
		var z0: float = cz + side * 0.014
		_pbeam(at + bb * Vector3(tilt, 0.055, z0 + side * 0.004), at + bb * Vector3(-tilt, -0.13, z0 + side * 0.008), 0.034, 0.013, bb.z * side, col, id, 0.005)
	_pbeam(at + bb * Vector3(-0.02, -0.022, cz), at + bb * Vector3(0.02, -0.022, cz), 0.018, 0.05, bb.z, Color("#9A9A96"), 5.0, 0.006)

## Round 6 quilt: real cloth hanging from four pegs. The top edge follows the
## line and sags in a swag between each pair of pegs, the cloth gathers in narrow
## folds under every peg and falls in deeper vertical folds toward the hem,
## bellying a little in the breeze (and swaying: see the prop shader's vertex
## pass, UV.y = hang depth). Patches come in varied sizes (a seeded guillotine
## split; one quilt has a border of small squares) in solids, gingham, dots,
## ditsy florals, ticking stripes and rose prints, each puffed with the seams
## pulled in, inside a rolled binding. COLOR.a carries the fold shadow.
func _quilt(lp: Callable, tc: float, ln: float, bb: Basis, qi: int, cols: Array, bind_col: Color, w: float, hq: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7700 + qi * 31
	var top0: Vector3 = lp.call(tc)
	var pegs := [0.03, 0.355, 0.645, 0.97]
	var sags := [r.randf_range(0.06, 0.09), r.randf_range(0.07, 0.1), r.randf_range(0.06, 0.09)]
	var ph := qi * 1.9 + 0.4
	var line_dy := func(u: float) -> float: return (lp.call(tc + (u - 0.5) * w / ln) as Vector3).y - top0.y
	var sag := func(u: float) -> Vector2:
		# x = sag below the line, y = position across the span (0..1)
		if u <= pegs[0]:
			return Vector2(0.03 * (pegs[0] - u) / pegs[0], 0.0)
		if u >= pegs[3]:
			return Vector2(0.03 * (u - pegs[3]) / (1.0 - pegs[3]), 0.0)
		for k in 3:
			if u <= pegs[k + 1]:
				var s: float = (u - pegs[k]) / (pegs[k + 1] - pegs[k])
				return Vector2(sags[k] * sin(PI * s), s)
		return Vector2.ZERO
	var surf := func(u: float, v: float) -> Array:
		var sg: Vector2 = sag.call(u)
		var x := (u - 0.5) * w
		var y: float = line_dy.call(u) - 0.012 - sg.x + sg.x * 0.55 * smoothstep(0.0, 0.6, v) - v * hq
		y -= 0.03 * pow(v, 3.0) * sin(u * TAU * 1.7 + ph)
		var f := 0.55 * sin(u * TAU * 3.0 + ph) + 0.3 * sin(u * TAU * 5.3 + ph * 1.7) + 0.15 * sin(u * TAU * 8.7 + ph * 0.3)
		var pf := 0.0
		var crease := 0.0
		for pk in pegs:
			var du: float = absf(u - pk) * w
			var wd := 0.02 + 0.13 * v
			pf += exp(-pow(du / wd, 2.0))
			crease += exp(-pow((du - wd * 1.3) / (wd * 0.6), 2.0))
		var top := pow(1.0 - v, 2.0)
		var z := (0.03 + 0.09 * v) * f + 0.09 * sin(u * PI) * pow(v, 1.2) + 0.032 * pf * top + 0.022 * sin(PI * sg.y) * top
		var cav := 1.0 - 0.6 * smoothstep(0.2, -0.9, f) * (0.3 + 0.7 * v) - 0.28 * crease * top - 0.16 * (1.0 - smoothstep(0.0, 0.08, v * hq))
		return [top0 + bb * Vector3(x, y, z), clampf(cav, 0.25, 1.0)]
	# patch layout in metres (x across, y down from the top edge)
	var bw := 0.045
	var rects := []
	var inner := Rect2(bw, bw, w - bw * 2.0, hq - bw * 2.0)
	if qi == 1:
		var nx := roundi(inner.size.x / 0.17)
		var ny := roundi(inner.size.y / 0.17)
		var cx := inner.size.x / nx
		var cy := inner.size.y / ny
		for i in nx:
			rects.append(Rect2(inner.position + Vector2(i * cx, 0), Vector2(cx, cy)))
			rects.append(Rect2(inner.position + Vector2(i * cx, inner.size.y - cy), Vector2(cx, cy)))
		for j in range(1, ny - 1):
			rects.append(Rect2(inner.position + Vector2(0, j * cy), Vector2(cx, cy)))
			rects.append(Rect2(inner.position + Vector2(inner.size.x - cx, j * cy), Vector2(cx, cy)))
		inner = inner.grow_individual(-cx, -cy, -cx, -cy)
	_qsplit(inner, 0, rects, r)
	var lastc := -1
	for ri in rects.size():
		var rc: Rect2 = rects[ri]
		var ci := r.randi() % cols.size()
		if ci == lastc:
			ci = (ci + 1 + r.randi() % (cols.size() - 1)) % cols.size()
		lastc = ci
		var col: Color = cols[ci]
		var light := col.get_luminance() > 0.72
		var small := maxf(rc.size.x, rc.size.y) < 0.22
		var roll := r.randf()
		var pat := 0
		if light:
			pat = 5 if roll < 0.45 else (2 if roll < 0.7 else (1 if roll < 0.88 else 0))
		elif small:
			pat = 0 if roll < 0.5 else (1 if roll < 0.8 else 2)
		else:
			pat = 0 if roll < 0.28 else (1 if roll < 0.48 else (3 if roll < 0.73 else (2 if roll < 0.88 else 4)))
		_qpatch(surf, rc, w, hq, bb, col, pat, 0.016)
	for rc in [Rect2(0, 0, w, bw), Rect2(0, hq - bw, w, bw), Rect2(0, bw, bw, hq - bw * 2.0), Rect2(w - bw, bw, bw, hq - bw * 2.0)]:
		_qpatch(surf, rc, w, hq, bb, bind_col, 9, 0.008)
	for k in 4:
		var u: float = pegs[k]
		var top: Array = surf.call(u, 0.0)
		var cz: float = (top[0] - top0).dot(bb.z)
		_peg(top0 + bb * Vector3((u - 0.5) * w, line_dy.call(u), 0.0), bb, cz, qi * 4 + k)

## Recursive guillotine split of a quilt area into patches of varied size.
func _qsplit(rc: Rect2, depth: int, out: Array, r: RandomNumberGenerator) -> void:
	var mx := maxf(rc.size.x, rc.size.y)
	if mx < 0.3 or depth > 6 or (mx < 0.5 and depth >= 2 and r.randf() < 0.45):
		out.append(rc)
		return
	var along_x := rc.size.x >= rc.size.y
	if rc.size.x / rc.size.y < 1.3 and rc.size.y / rc.size.x < 1.3 and r.randf() < 0.35:
		along_x = not along_x
	var L := rc.size.x if along_x else rc.size.y
	var f := clampf(r.randf_range(0.34, 0.66), 0.14 / L, 1.0 - 0.14 / L)
	if along_x:
		_qsplit(Rect2(rc.position, Vector2(L * f, rc.size.y)), depth + 1, out, r)
		_qsplit(Rect2(rc.position + Vector2(L * f, 0), Vector2(L * (1.0 - f), rc.size.y)), depth + 1, out, r)
	else:
		_qsplit(Rect2(rc.position, Vector2(rc.size.x, L * f)), depth + 1, out, r)
		_qsplit(Rect2(rc.position + Vector2(0, L * f), Vector2(rc.size.x, L * (1.0 - f))), depth + 1, out, r)

## Sample positions across one patch side: the edges, the stitch line inset,
## the middle (so the folded edge distances interpolate exactly) and steps of
## at most 7.5 cm between.
func _qcuts(L: float) -> PackedFloat32Array:
	var c := [0.0, L, L * 0.5]
	if L > 0.08:
		c.append_array([0.028, L - 0.028])
	var n := ceili(L / 0.075)
	for i in range(1, n):
		c.append(L * i / n)
	c.sort()
	var out := PackedFloat32Array()
	for x in c:
		if out.is_empty() or x - out[out.size() - 1] > 0.01:
			out.append(x)
	return out

## One quilt patch (or binding strip) as its own grid on the cloth surface.
## UV.x = 3 + pattern / 10, UV.y = hang depth 0..1, UV2 = distance to the
## nearest vertical and horizontal patch edge in metres.
func _qpatch(surf: Callable, rc: Rect2, w: float, hq: float, bb: Basis, col: Color, pat: int, puff: float) -> void:
	var xs := _qcuts(rc.size.x)
	var ys := _qcuts(rc.size.y)
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for yy in ys:
		for xx in xs:
			var u := (rc.position.x + xx) / w
			var v := (rc.position.y + yy) / hq
			var s: Array = surf.call(u, v)
			var pz := puff * sin(PI * xx / rc.size.x) * sin(PI * yy / rc.size.y)
			P.append(s[0] + bb.z * pz)
			C.append(_lin(col.darkened(0.08 * v), s[1]))
			U.append(Vector2(3.0 + pat * 0.1 + 0.002, v))
			U2.append(Vector2(minf(xx, rc.size.x - xx), minf(yy, rc.size.y - yy)))
	_pgrid(P, C, U, U2, ys.size(), xs.size(), false, bb.z)

## Red toadstool (round 4): a lathed stem with a bulbous foot and a drooping
## skirt, a domed cap with a wavy rim, raised white spot domes, and a pale
## gill ring underneath, all in the prop mesh instead of plastic spheres.
func _shroom(at: Vector3, s: float) -> void:
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 1.0, rng.randf_range(-0.12, 0.12)).normalized()
	var ax := Vector3.UP.cross(lean)
	var bb := Basis(ax.normalized(), Vector3.UP.angle_to(lean)) if ax.length() > 0.001 else Basis()
	bb = bb * Basis(Vector3.UP, rng.randf() * TAU)
	var S := 18 if s > 0.55 else 14
	var cream := Color("#F2EADA")
	var foot := Color("#B8A486")
	# stem
	var prof := [Vector2(0.02, -0.03), Vector2(0.13, -0.02), Vector2(0.17, 0.04), Vector2(0.15, 0.11), Vector2(0.11, 0.19), Vector2(0.092, 0.3), Vector2(0.083, 0.42), Vector2(0.077, 0.54), Vector2(0.074, 0.6)]
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for r in prof.size():
		var pr: Vector2 = prof[r]
		for j in S:
			var a := TAU * j / S
			var wob := 1.0 + 0.04 * sin(a * 3.0 + r)
			P.append(at + bb * (Vector3(cos(a) * pr.x * wob, pr.y, sin(a) * pr.x * wob) * s))
			C.append(_lin(foot.lerp(cream, smoothstep(0.0, 0.2, pr.y)), lerpf(0.6, 1.0, smoothstep(0.0, 0.25, pr.y))))
			U.append(Vector2(5.0, 0))
			U2.append(Vector2.ZERO)
	_pgrid(P, C, U, U2, prof.size(), S, true)
	# skirt: a thin drooping frill round the stem
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	for r in 3:
		var rr: float = [0.08, 0.125, 0.15][r]
		var yy: float = [0.47, 0.445, 0.395][r]
		for j in S:
			var a := TAU * j / S
			var w := 1.0 + 0.1 * sin(a * 7.0) * r * 0.5
			P.append(at + bb * (Vector3(cos(a) * rr * w, yy - 0.012 * sin(a * 7.0) * r, sin(a) * rr * w) * s))
			C.append(_lin(cream.darkened(0.06 * r), 0.7 + 0.15 * r))
			U.append(Vector2(5.0, 0))
			U2.append(Vector2.ZERO)
	_pgrid(P, C, U, U2, 3, S, true, bb * Vector3.UP)
	# cap: dome with a wavy, slightly curled rim
	var R := 0.42
	var H := 0.3
	var y0 := 0.52
	var ph := rng.randf() * TAU
	var NRc := 8
	var cap := func(t: float, a: float) -> Vector3:
		var an := t * 1.78
		var wv := pow(t, 3.0)
		var rr := R * sin(an) * (1.0 + 0.07 * sin(a * 6.0 + ph) * wv)
		var yy := y0 + H * cos(an) + 0.035 * sin(a * 5.0 + ph * 1.3) * wv
		return Vector3(cos(a) * rr, yy, sin(a) * rr)
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	var red_a := Color("#B81E22")
	var red_b := Color("#F2483A")
	for r in NRc + 1:
		var t := float(r) / NRc
		for j in S:
			var a := TAU * j / S
			P.append(at + bb * (cap.call(t, a) * s))
			var col := red_b.lerp(red_a, smoothstep(0.2, 1.0, t))
			col = col.lerp(Color("#E8A070"), smoothstep(0.9, 1.0, t) * 0.5)
			C.append(_lin(col, lerpf(1.0, 0.7, smoothstep(0.75, 1.0, t))))
			U.append(Vector2(5.0, 0))
			U2.append(Vector2.ZERO)
	_pgrid(P, C, U, U2, NRc + 1, S, true)
	# gill ring underneath, from just inside the rim to the stem
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	for r in 3:
		var f := float(r) / 2.0
		for j in S:
			var a := TAU * j / S
			var rim: Vector3 = cap.call(0.985, a)
			var inner := Vector3(cos(a) * 0.075, y0 + 0.02, sin(a) * 0.075)
			var p: Vector3 = rim.lerp(inner, f) + Vector3(0, 0.03 * sin(f * PI), 0)
			P.append(at + bb * (p * s))
			C.append(_lin(Color("#EADCC0").lerp(Color("#C8B494"), f), lerpf(0.75, 0.4, f)))
			U.append(Vector2(9.0, 0))
			U2.append(Vector2(float(j) / S, f))
	_pgrid(P, C, U, U2, 3, S, true, bb * Vector3.DOWN)
	# raised white spot domes
	for q in (8 if s > 0.55 else 5):
		var t := rng.randf_range(0.1, 0.72)
		var a := rng.randf() * TAU
		var p0: Vector3 = cap.call(t, a)
		var pn: Vector3 = (cap.call(t + 0.02, a) - p0).cross(cap.call(t, a + 0.05) - p0).normalized()
		if pn.y < 0.0:
			pn = -pn
		var w := rng.randf_range(0.06, 0.095) * (1.0 - t * 0.35)
		var nw := bb * pn
		_pblob(at + bb * (p0 * s) - nw * 0.004 * s, Vector3(w, w * 0.4, w) * s, _nbasis(nw), Color("#E8E2D6"), Color("#FFFFFF"), 5.0, 0.18, 8)

func _nbasis(n: Vector3) -> Basis:
	var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, n, x.cross(n).normalized())

## A shelf fungus: a flattened half-disc out of the bark, domed on top with
## pale growth bands toward its rim, a cream underside.
func _bracket(c: Vector3, out: Vector3, w: float) -> void:
	out = Vector3(out.x, 0.0, out.z).normalized()
	var side := Vector3.UP.cross(out).normalized()
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var RW := 5
	var AC := 11
	var rows := []
	for r in RW:
		rows.append([lerpf(0.08, 1.0, float(r) / (RW - 1)), true])
	for r in RW:
		rows.append([lerpf(1.0, 0.08, float(r) / (RW - 1)), false])
	for row in rows:
		var rr: float = row[0]
		var top: bool = row[1]
		for j in AC:
			var a := lerpf(-PI * 0.5, PI * 0.5, float(j) / (AC - 1))
			var wob := 1.0 + 0.06 * sin(a * 5.0 + w * 40.0) * rr
			var p := c + (out * cos(a) * 0.9 + side * sin(a)) * rr * w * wob
			if top:
				p += Vector3.UP * (0.28 * w * (1.0 - rr * rr) + 0.02 * w)
			else:
				p -= Vector3.UP * (0.06 * w * (1.0 - rr) + 0.02 * w)
			P.append(p)
			var col := Color("#5E4026").lerp(Color("#C89A5E"), rr)
			col = col.lerp(Color("#3E2A1A"), (1.0 - smoothstep(0.08, 0.14, absf(rr - 0.62))) * 0.5)
			col = col.lerp(Color("#F2E2B8"), smoothstep(0.86, 1.0, rr))
			if not top:
				col = Color("#EADCB8").lerp(Color("#B89A70"), 1.0 - rr)
			C.append(_lin(col, 1.0 if top else 0.6))
			U.append(Vector2(5.0, 0))
			U2.append(Vector2.ZERO)
	_pgrid(P, C, U, U2, rows.size(), AC, false, Vector3.ZERO)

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
	if mode == 3:
		# fallen log: moss settles in soft patches on the upward-facing bark
		# only, the flanks stay bark, dark damp grime where it meets the grass
		for i in P.size():
			var p := P[i]
			var cv := C[i].a
			var gy := ground_y(p.x, p.z)
			var mz := smoothstep(0.5, 0.92, N[i].y + (_nz(p * 2.4) - 0.5) * 0.6) * smoothstep(0.32, 0.62, _nz(p * 1.6 + Vector3(4, 0, 0)))
			mz = maxf(mz, smoothstep(0.75, 1.0, N[i].y) * 0.6)
			var col := Color(C[i].r, C[i].g, C[i].b).linear_to_srgb()
			col = col.lerp(Color("#4A6A2A").lerp(Color("#8AA448"), _nz(p * 6.0)), clampf(mz, 0.0, 1.0) * (0.6 + 0.4 * (1.0 - cv)))
			col = col.darkened(0.45 * (1.0 - smoothstep(gy - 0.02, gy + 0.18, p.y)))
			C[i] = _lin(col, lerpf(cv, 1.0, mz * 0.4))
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

## Append ready-made geometry (own normals) to the current prop mesh.
func _praw(P: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, U2: PackedVector2Array, ix: PackedInt32Array) -> void:
	var d: Dictionary = _pb if _ns else _pa
	var off: int = d.v.size()
	d.v.append_array(P)
	d.n.append_array(N)
	d.c.append_array(C)
	d.u.append_array(U)
	d.u2.append_array(U2)
	for k in ix:
		d.i.append(k + off)

## A beam from a to b: a w x d rectangle with chamfered edges, flat faces and
## flat chamfer facets so every edge catches a crisp highlight. nrm = the
## direction of the d side (the wall normal for framing). UV2 = (across, along)
## in metres for the wood grain.
func _pbeam(a: Vector3, b: Vector3, w: float, d: float, nrm: Vector3, col: Color, id: float, ch := 0.02, cav := 1.0) -> void:
	var ax := (b - a).normalized()
	var dn := (nrm - ax * nrm.dot(ax)).normalized()
	var wd := ax.cross(dn).normalized()
	ch = minf(ch, minf(w, d) * 0.3)
	var hw := w * 0.5
	var hd := d * 0.5
	var sec := [Vector2(hw - ch, hd), Vector2(-hw + ch, hd), Vector2(-hw, hd - ch), Vector2(-hw, -hd + ch), Vector2(-hw + ch, -hd), Vector2(hw - ch, -hd), Vector2(hw, -hd + ch), Vector2(hw, hd - ch)]
	var L := a.distance_to(b)
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var lc := _lin(col, cav)
	var lce := _lin(col.lightened(0.06), cav)
	var acc := 0.0
	for f in 8:
		var s0: Vector2 = sec[f]
		var s1: Vector2 = sec[(f + 1) % 8]
		var e := s1 - s0
		var fn := Vector2(e.y, -e.x).normalized()
		if fn.dot((s0 + s1) * 0.5) < 0.0:
			fn = -fn
		var n3 := (wd * fn.x + dn * fn.y).normalized()
		var i0 := P.size()
		var bevel := f % 2 == 1
		for q in 4:
			var sp: Vector2 = s0 if q == 0 or q == 3 else s1
			var at := a if q < 2 else b
			P.append(at + wd * sp.x + dn * sp.y)
			N.append(n3)
			C.append(lce if bevel else lc)
			U.append(Vector2(id, 0))
			U2.append(Vector2(acc + (0.0 if q == 0 or q == 3 else e.length()), 0.0 if q < 2 else L))
		acc += e.length()
		ix.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
	for end in 2:
		var at := a if end == 0 else b
		var en := -ax if end == 0 else ax
		var i0 := P.size()
		for f in 8:
			var sp: Vector2 = sec[f]
			P.append(at + wd * sp.x + dn * sp.y)
			N.append(en)
			C.append(lc)
			U.append(Vector2(id, 0))
			U2.append(sp)
		for f in range(1, 7):
			ix.append_array(PackedInt32Array([i0, i0 + f, i0 + f + 1]))
	_praw(P, N, C, U, U2, ix)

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
	var NR := 34
	var S := 30
	var bark_a := Color("#6A5040")
	var bark_b := Color("#C2A684")
	var moss_a := Color("#3A5E22")
	var moss_b := Color("#6E963A")
	var lichen := Color("#B4BA92")
	var ctr_of := func(t: float) -> Vector3:
		return at + dir * (t * 2.6 - 1.3) + Vector3(0, 0.25 + 0.02 * t, 0) + nx * 0.06 * sin(t * 3.0)
	var rad_of := func(t: float, a: float) -> Array:
		var f := sin(a * 12.0 + 1.1 * sin(t * 7.0 + a * 2.0) + 0.5 * sin(t * 19.0))
		var g := sin(t * 34.0 + a * 5.0 + sin(a * 12.0) * 2.0)
		var brk := smoothstep(0.82, 1.0, g)
		var r := 0.29 * (1.0 + 0.06 * t) * (1.0 + 0.04 * sin(t * 9.0 + a * 2.0))
		r += 0.075 * pow(smoothstep(-0.5, 0.9, f), 0.7) * (1.0 - 0.8 * brk)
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
			# bark and lichen here; the moss comes from the real surface normal
			# (mode 1 in _pmesh), so it settles on whatever faces up
			var col := bark_a.lerp(bark_b, cav * (0.6 + 0.5 * _nz(p * 3.0)))
			var top := sin(a)
			var lz := smoothstep(0.66, 0.74, _nz(p * 5.5 + Vector3(9, 9, 9))) * cav * smoothstep(-0.6, 0.3, top)
			col = col.lerp(lichen, lz * 0.8)
			col = col.darkened(0.5 * (1.0 - smoothstep(at.y, at.y + 0.2, p.y)))
			C.append(_lin(col, cav))
			U.append(Vector2(0.0, t * 2.8))
			U2.append(Vector2(cos(a), sin(a)) * 2.8)
	_pgrid(P, C, U, U2, NR, cols, false, Vector3.ZERO, 3)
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
	for k in 5:
		var t := rng.randf_range(0.06, 0.92)
		var a := rng.randf_range(1.0, 2.1) if k < 4 else rng.randf_range(0.3, 0.6)
		var rc: Array = rad_of.call(t, a)
		var dn := nx * cos(a) + Vector3.UP * sin(a)
		var cpos: Vector3 = ctr_of.call(t) + dn * (float(rc[0]) - 0.01)
		var w := rng.randf_range(0.08, 0.15)
		var bx := (dir - dn * dir.dot(dn)).normalized()
		_pblob(cpos, Vector3(w * 1.5, w * 0.3, w), Basis(bx, dn, bx.cross(dn)), moss_a.darkened(0.45), moss_b.darkened(0.35), 2.0, 0.4, 8)
	# shelf fungi stepping up the camera side
	for k in 4:
		var t := 0.42 + k * 0.075
		var a := 0.05 + k * 0.2
		var dn := nx * cos(a) + Vector3.UP * sin(a)
		var cpos: Vector3 = ctr_of.call(t) + dn * 0.33
		_bracket(cpos, dn, 0.17 - k * 0.025)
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
