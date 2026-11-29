# Haunted Forest (graphics thread, art-review pass): the first arena, rebuilt on
# the arena kit. Night under a blue moon; a huge dead oak with a carved face that
# glows from inside is the focal point behind the fight lane; wrought-iron lamp
# posts with caged lanterns; clusters of glowing mushrooms; gnarled dark trees
# with roots crawling into a leaf-strewn forest floor with a packed dirt path.
# Warm orange fighter rim light so the dark Spooky Tree reads against the night.
extends ArenaKit

const FLOOR := preload("res://shaders/arenas/haunted_forest_floor.gdshader")
const OAK := preload("res://shaders/arenas/haunted_forest_oak.gdshader")

const WARM := Color(1.0, 0.62, 0.26)
const CYAN := Color(0.25, 0.92, 1.0)

var _stone: ShaderMaterial
var _bark: ShaderMaterial
var _pools: Array = []   # [Vector3, radius, Color]

func theme() -> Dictionary:
	return {
		"shafts": {"count": 4, "col": Color(0.55, 0.68, 1.0), "alpha": 0.07, "x": Vector2(-9.0, 9.0), "z": Vector2(-10.0, -4.0), "w": Vector2(0.8, 1.6), "len": 16.0},
		"fog_amt": 0.72, "fog_begin": 11.0, "fog_end": 42.0,
		"grime_col": Color(0.2, 0.18, 0.2),
		"grime": 0.45,
		"stage": {"c": Vector3(0, 0, -1.0), "r": Vector2(6.0, 17.0), "dark": 0.55, "tint": Color(0.5, 0.58, 1.0)},
		"contrast": 1.12,
		"sky": {"zenith": Color("#05081E"), "horizon": Color("#1C2868"), "below": Color("#0E1438"), "sun_dir": Vector3(0.17, 0.12, -0.98),
			"sun_col": Color(0.85, 0.92, 1.0), "sun_size": 0.9984, "halo": 0.85, "clouds": 0.3, "cloud_col": Color("#3A4A90"), "cloud_shade": Color("#121A46"), "stars": 1.0},
		"amb": Color("#5A68C0"), "amb_e": 0.3,
		"sun": Color(0.62, 0.74, 1.0), "sun_e": 1.5, "sun_rot": Vector3(-38, 158, 0),
		"fill": Color(0.55, 0.6, 1.0), "fill_e": 0.42, "fill_rot": Vector3(-30, -25, 0),
		"rim": Color(1.0, 0.56, 0.24), "rim_e": 6.0, "rim_rot": Vector3(-18, 135, 0),
		"exposure": 1.08, "glow_th": 0.9, "glow": 0.6, "sat": 1.04,
		"fog": Color("#121A4A"), "fog_h": 0.35, "fog_hd": 0.22,
		"ground": {"hill": 1.6, "c1": Color("#1E1620"), "c2": Color("#3A2A2C"), "c3": Color("#1E3628"), "c4": Color("#9A4A1E"),
			"lane_col": Color("#7A6252"), "lane_amt": 0.85, "moss_amt": 0.8, "leaf_amt": 0.75, "dapple": 0.4, "glow_col": WARM},
		"motes": [
			{"amount": 46, "col": Color(1.0, 0.85, 0.4), "energy": 4.0, "size": 0.05, "box": Vector3(12, 2.0, 7), "pos": Vector3(0, 1.8, -3)},
			{"amount": 30, "col": CYAN, "energy": 3.0, "size": 0.035, "box": Vector3(11, 0.6, 5), "pos": Vector3(0, 0.6, -2.5), "turb_max": 0.2},
		],
		"mist": {"col": Color(0.42, 0.52, 0.95), "alpha": 0.08, "amount": 46, "y": 0.15},
	}

## The kit floor, with the forest-floor surface swapped in.
func _ground() -> void:
	super._ground()
	ground_mat.shader = FLOOR
	ground_mat.set_shader_parameter("noise_tex", noise_tex)
	for k in T.ground:
		ground_mat.set_shader_parameter(k, T.ground[k])
	_stage(ground_mat)

func dress() -> void:
	_stone = hero_mat(Color("#3A3C52"), Color("#7A7C96"), -0.2, 1.4, 0.88, {"crack": 0.45, "crack_scale": 1.4, "moss": 0.95, "moss_col": Color("#2A5A40"), "wet_y": 0.12, "grain": 0.22})
	_bark = mat(Color("#160F1C"), Color("#3A2E48"), 0, 8, 0.9)
	_oak(Vector3(0.9, 0, -9.4))
	# gnarled dark trees framing the sides, darker the further back they stand
	_tree(Vector3(-8.0, 0, -2.4), 7.5, 1.25, 0.25, true, 1.0)
	_tree(Vector3(8.6, 0, -3.0), 8.0, 1.3, -0.3, true, -1.0)
	_tree(Vector3(-11.8, 0.4, -7.0), 8.0, 1.15, 0.1, true)
	_tree(Vector3(12.0, 0.4, -7.6), 8.5, 1.2, -0.15, true)
	_tree(Vector3(-5.2, 0.2, -11.5), 6.5, 0.95, 0.2, false)
	_tree(Vector3(6.4, 0.2, -12.5), 7.0, 1.0, -0.2, false)
	_tree(Vector3(-15.5, 0.8, -12.0), 9.0, 1.2, 0.05, false)
	_tree(Vector3(16.0, 0.8, -13.0), 9.0, 1.2, -0.05, false)
	# roots crawling out of the trees into the mid-ground
	_root(Vector3(-8.0, 0, -2.4), Vector3(-5.6, 0, -0.9), 0.24)
	_root(Vector3(-8.0, 0, -2.4), Vector3(-6.8, 0, -4.8), 0.2)
	_root(Vector3(8.6, 0, -3.0), Vector3(6.0, 0, -1.6), 0.26)
	_root(Vector3(8.6, 0, -3.0), Vector3(9.8, 0, -0.4), 0.2)
	_root(Vector3(0.9, 0, -9.4), Vector3(-2.6, 0, -6.6), 0.3)
	_root(Vector3(0.9, 0, -9.4), Vector3(4.2, 0, -6.4), 0.28)
	_root(Vector3(0.9, 0, -9.4), Vector3(1.6, 0, -5.8), 0.22)
	_root(Vector3(-11.8, 0.4, -7.0), Vector3(-8.6, 0, -5.4), 0.22)
	# wrought-iron lamp posts, lanterns hanging toward the lane but outside it
	_lamp_post(Vector3(-6.3, 0, -1.7), 1.0)
	_lamp_post(Vector3(6.5, 0, -2.0), -1.0)
	# glowing mushroom clusters
	_cluster(Vector3(-5.6, 0, 1.0), 1.25)
	_cluster(Vector3(5.8, 0, 0.6), 1.1)
	_cluster(Vector3(-3.0, 0, -5.2), 0.9)
	_cluster(Vector3(3.6, 0, -6.0), 0.85)
	_cluster(Vector3(-1.8, 0, -8.4), 0.7)
	_cluster(Vector3(9.6, 0, -5.0), 0.9)
	_cluster(Vector3(-9.6, 0, -4.2), 0.9)
	# mossy stones: lighter behind the fighters so dark fighters read
	for p in [Vector3(-4.4, 0, -3.0), Vector3(4.8, 0, -3.6), Vector3(-7.4, 0, 0.6), Vector3(7.6, 0, 0.2), Vector3(-1.0, 0, -6.6), Vector3(2.6, 0, -7.6), Vector3(-6.2, 0, -6.4), Vector3(7.2, 0, -6.8)]:
		_rock(p, rng.randf_range(0.9, 1.6))
	for i in 18:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(5.5, 11.0), 0, sin(a) * rng.randf_range(2.5, 6.0) - 2.5)
		if (absf(p.z - 0.1) < 1.8 and absf(p.x) < 5.5) or p.z > 1.6:
			continue
		_rock(p, rng.randf_range(0.25, 0.5))
	_stump(Vector3(-3.4, 0, -3.8), 1.1)
	# foreground framing, bottom corners, low enough never to cross the feet
	_root_arch(Vector3(-3.3, 0, 3.7))
	_rock(Vector3(-2.6, 0, 4.2), 0.7)
	_log(Vector3(2.75, 0, 4.25))
	_cluster(Vector3(2.5, 0, 4.1), 0.5)
	_cluster(Vector3(-2.4, 0, 3.5), 0.4)
	# a row of bare dead trees, then pines, then silhouettes, darker and foggier with depth
	for i in 13:
		var x := -26.0 + i * 4.3 + rng.randf_range(-1.2, 1.2)
		if absf(x - 0.9) < 3.0:
			continue
		_tree(Vector3(x, 0.8, -16.5 + rng.randf_range(-1.5, 1.5)), rng.randf_range(5.0, 7.5), 0.8, rng.randf_range(-0.3, 0.3), false, 0.0, false)
	# distant forest: pines and dead-tree silhouettes dissolving into blue fog
	for layer in 2:
		var z := -17.0 - layer * 6.0
		var col := Color("#060A1E").lerp(Color("#0C1232"), layer)
		for i in 22:
			var x := -36.0 + i * 3.4 + rng.randf_range(-1.0, 1.0)
			pine(Vector3(x, 0.3 + layer * 0.4, z + rng.randf_range(-2, 2)), rng.randf_range(3.2, 5.5) * (1.0 + layer * 0.15), 1.0, col, col.lightened(0.06), false)
	skyline(-30.0, 0.0, 7.0, Color("#0E1440"), "spiky", 21)
	skyline(-44.0, 0.0, 9.0, Color("#18225A"), "trees", 22)
	_leaves()
	_mushroom_pools()

# ---- mesh building: lofted rings with vertex colour (r: face pit, g: crevice) ----
func _acc() -> Dictionary:
	return {"v": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}

func _loft(acc: Dictionary, rings: Array, cols: Array, cap := true) -> void:
	var v: PackedVector3Array = acc.v
	var c: PackedColorArray = acc.c
	var ix: PackedInt32Array = acc.i
	var off := v.size()
	var segs: int = (rings[0] as PackedVector3Array).size()
	for r in rings.size():
		var ring: PackedVector3Array = rings[r]
		var rc: PackedColorArray = cols[r]
		for j in segs:
			v.append(ring[j])
			c.append(rc[j])
	for r in rings.size() - 1:
		for j in segs:
			var a := off + r * segs + j
			var b := off + r * segs + (j + 1) % segs
			var d := a + segs
			var e := b + segs
			ix.append_array(PackedInt32Array([a, b, d, b, e, d]))
	if cap:
		var last: PackedVector3Array = rings[rings.size() - 1]
		var ctr := Vector3.ZERO
		for p in last:
			ctr += p
		ctr /= last.size()
		var ci := v.size()
		v.append(ctr)
		c.append(Color(0, 0, 0))
		var lo := off + (rings.size() - 1) * segs
		for j in segs:
			ix.append_array(PackedInt32Array([lo + j, lo + (j + 1) % segs, ci]))
	acc.v = v
	acc.c = c
	acc.i = ix

func _commit(acc: Dictionary) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = acc.v
	arr[Mesh.ARRAY_COLOR] = acc.c
	arr[Mesh.ARRAY_INDEX] = acc.i
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	return st.commit()

## A bent tapering branch or root as rings along a wandering path.
func _branch(acc: Dictionary, from: Vector3, dir: Vector3, ln: float, r0: float, r1: float, sides := 7, wander := 0.35, steps := 7) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var p := from
	var d := dir.normalized()
	for i in steps + 1:
		pts.append(p)
		d = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)) * wander).normalized()
		p += d * ln / steps
	var rings := []
	var cols := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var tg := (pts[min(i + 1, pts.size() - 1)] - pts[max(i - 1, 0)]).normalized()
		var ref := Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT
		var nx := tg.cross(ref).normalized()
		var ny := tg.cross(nx).normalized()
		var rr: float = lerpf(r0, r1, t)
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		for j in sides:
			var a := TAU * j / sides
			var ridge := 1.0 + 0.12 * sin(a * 3.0 + t * 5.0)
			ring.append(pts[i] + (nx * cos(a) + ny * sin(a)) * rr * ridge)
			rc.append(Color(0, clampf(0.5 - 0.5 * sin(a * 3.0 + t * 5.0), 0.0, 1.0) * 0.6, 0))
		rings.append(ring)
		cols.append(rc)
	_loft(acc, rings, cols, true)
	return pts

## Trunk rings: flared buttress roots, vertical bark ridges, optional face.
func _trunk(acc: Dictionary, at: Vector3, h: float, r0: float, r1: float, lean: float, sd: float, face := false, rings_n := 18, segs := 14) -> PackedVector3Array:
	var spine := PackedVector3Array()
	var rings := []
	var cols := []
	var fy := h * 0.52
	for i in rings_n:
		var t := float(i) / (rings_n - 1)
		var y := t * h
		var ctr := at + Vector3(sin(t * 2.3 + sd) * 0.45 * t + lean * t * t * h * 0.25, y, sin(t * 1.7 + sd * 1.9) * 0.3 * t)
		spine.append(ctr)
		var R: float = lerpf(r0, r1, pow(t, 0.7)) + r0 * 0.65 * exp(-y * 1.8)
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		for j in segs:
			var a := TAU * j / segs
			var ridge := sin(a * 7.0 + sd + sin(y * 1.3 + a) * 1.2)
			var knob := sin(y * 2.1 + a * 2.0 + sd) * sin(y * 0.9 - a * 3.0)
			var rr := R * (1.0 + 0.1 * ridge + 0.08 * knob)
			rr += r0 * 0.6 * pow(maxf(0.0, cos(a * 5.0 + sd)), 3.0) * exp(-y * 1.3)
			var pit := 0.0
			if face:
				var da := wrapf(a - PI * 0.5, -PI, PI)
				var u := da * R
				var v := y - fy
				# eyes, a crooked grin, a frowning brow and a knobbly nose
				for ex in [-0.46, 0.5]:
					var e := Vector2((u - ex) / 0.26, (v - 0.28) / (0.3 if ex < 0.0 else 0.25)).length()
					pit = maxf(pit, 1.0 - smoothstep(0.55, 1.0, e))
				# jack-o'-lantern grin: a crescent with two square teeth
				var ma := Vector2(u / 0.62, (v + 0.52) / 0.3).length()
				var mb := Vector2(u / 0.66, (v + 0.36) / 0.26).length()
				var mouth := (1.0 - smoothstep(0.7, 1.0, ma)) * smoothstep(0.82, 1.08, mb)
				var tooth := exp(-pow((absf(u) - 0.2) / 0.07, 4.0)) * smoothstep(-0.68, -0.6, v)
				pit = maxf(pit, mouth * (1.0 - tooth))
				var brow := 0.0
				for ex in [-0.46, 0.5]:
					brow = maxf(brow, exp(-pow((u - ex) / 0.3, 2.0) - pow((v - 0.62 + absf(u - ex) * 0.35) / 0.09, 2.0)))
				var nose := exp(-pow(u / 0.12, 2.0) - pow((v + 0.08) / 0.2, 2.0))
				rr += brow * 0.13 + nose * 0.16 - pit * 0.34
			ring.append(ctr + Vector3(cos(a), 0, sin(a)) * rr)
			rc.append(Color(pit, clampf(0.5 - ridge * 0.5, 0.0, 1.0) * 0.8, 0))
		rings.append(ring)
		cols.append(rc)
	_loft(acc, rings, cols, true)
	return spine

# ---- hero: the old dead oak with a carved glowing face ------------------------------
func _oak(at: Vector3) -> void:
	var acc := _acc()
	var h := 6.0
	var spine := _trunk(acc, at, h, 1.25, 0.5, 0.0, 1.3, true, 84, 64)
	# five bent limbs reaching up and out, framing the gap between the HUD bars
	var limbs := [[0.74, Vector3(-1.0, 0.7, -0.35), 4.4, 0.36], [0.8, Vector3(1.0, 0.8, -0.3), 4.6, 0.34], [0.9, Vector3(-0.45, 1.0, -0.5), 3.6, 0.28],
		[0.97, Vector3(0.4, 1.0, -0.4), 3.4, 0.25], [0.7, Vector3(1.0, 0.15, -0.8), 3.0, 0.26]]
	var hang := Vector3.ZERO
	for li in limbs.size():
		var L: Array = limbs[li]
		var sp: Vector3 = spine[int(float(L[0]) * (spine.size() - 1))]
		var pts := _branch(acc, sp, L[1], L[2], L[3], 0.06, 7, 0.32, 8)
		if li == 1:
			hang = pts[5]
		for k in 2:
			var bp: Vector3 = pts[rng.randi_range(3, 6)]
			var bd := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.0), rng.randf_range(-0.5, 0.5))
			_branch(acc, bp, bd, rng.randf_range(1.0, 1.8), float(L[3]) * 0.35, 0.03, 5, 0.45, 4)
	# buttress roots digging into the floor
	for k in 6:
		var a := TAU * k / 6.0 + 0.4
		_branch(acc, at + Vector3(cos(a) * 0.9, 0.35, sin(a) * 0.9), Vector3(cos(a), -0.35, sin(a)), rng.randf_range(1.6, 2.6), 0.32, 0.05, 6, 0.2, 5)
	var m := ShaderMaterial.new()
	m.shader = OAK
	m.set_shader_parameter("face_c", at + Vector3(0, h * 0.52, 1.0))
	_stage(m)
	var mi := MeshInstance3D.new()
	mi.mesh = _commit(acc)
	mi.material_override = m
	mi.set_meta("keep", true)
	add_child(mi)
	# glowing cores deep in the eye pits, and the warm pool it casts on the floor
	for ex in [-0.46, 0.5]:
		ball(at + Vector3(ex * 0.95, h * 0.52 + 0.28, 0.55), 0.11, glowmat(Color(1.0, 0.7, 0.2), 6.0), Vector3.ONE, 8, Vector3.ZERO, false)
	_pool(at + Vector3(0, 1.4, 1.8), 3.2)
	# a lantern hanging from the right limb on a short chain
	var chain := mat(Color("#1A1A22"), Color("#3A3A48"), 0, 9, 0.4)
	for k in 5:
		torus(hang + Vector3(0, -0.12 - k * 0.13, 0), 0.025, 0.055, chain, Vector3(0, k * PI * 0.5, PI * 0.5), 8)
	_cage_lantern(hang + Vector3(0, -1.05, 0), 0.8)

# ---- side trees: gnarled dark trunks, a few thin limbs, sparse dark canopy ---------
func _tree(at: Vector3, h: float, s: float, lean: float, canopy: bool, reach := 0.0, shadow := true) -> void:
	var acc := _acc()
	var spine := _trunk(acc, at, h, 0.5 * s, 0.16 * s, lean, at.x, false, 12, 10)
	var tips := []
	for k in 3:
		var sp: Vector3 = spine[rng.randi_range(6, 10)]
		var d := Vector3(rng.randf_range(-1, 1) + lean, rng.randf_range(0.4, 1.0), rng.randf_range(-0.6, 0.4))
		var pts := _branch(acc, sp, d, h * rng.randf_range(0.28, 0.42), 0.16 * s, 0.03, 5, 0.35, 5)
		tips.append(pts[pts.size() - 1])
	tips.append(spine[spine.size() - 1])
	if reach != 0.0:
		# one long limb reaching over the arena: dark leaves framing a top corner
		var sp: Vector3 = spine[7]
		var pts := _branch(acc, sp, Vector3(reach, 0.32, 0.05), 3.4, 0.2 * s, 0.05, 6, 0.12, 6)
		for k in range(2, pts.size()):
			tips.append(pts[k])
	var mi := MeshInstance3D.new()
	mi.mesh = _commit(acc)
	mi.material_override = _bark
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if canopy:
		var lm := mat(Color("#081A2A"), Color("#1A4458"), at.y + h - 1.0, at.y + h + 2.0, 0.8)
		for tp in tips:
			for k in 2:
				var rr := rng.randf_range(0.7, 1.1) * s
				var cm := _place(lumpy(_sphere(rr, 10), 0.28 * rr, 2.0 / rr, rng.randi() % 6), lm, tp + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.1, 0.5), rng.randf_range(-0.5, 0.5)) * s, Vector3(0, rng.randf() * TAU, 0), Vector3(1.2, 0.7, 1.0))
				if reach != 0.0 and tp.y > at.y + h * 0.45 and absf(tp.x - at.x) > 1.5:
					cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _root(from: Vector3, to: Vector3, r: float) -> void:
	var acc := _acc()
	var pts := PackedVector3Array()
	var rings := []
	var cols := []
	var n := 9
	var side := (to - from).cross(Vector3.UP).normalized()
	for i in n:
		var t := float(i) / (n - 1)
		var p := from.lerp(to, t) + side * sin(t * PI * 2.0 + from.x) * 0.35
		p.y = ground_y(p.x, p.z) + r * (0.9 - t * 0.9) * (0.55 + 0.45 * sin(t * PI * 3.0 + 0.5)) - r * 0.3
		pts.append(p)
	for i in n:
		var t := float(i) / (n - 1)
		var tg := (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
		var nx := tg.cross(Vector3.UP).normalized()
		var ny := nx.cross(tg).normalized()
		var rr: float = lerpf(r, r * 0.15, pow(t, 0.8))
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		for j in 7:
			var a := TAU * j / 7.0
			ring.append(pts[i] + (nx * cos(a) * 1.15 + ny * sin(a) * 0.85) * rr)
			rc.append(Color(0, 0, 0))
		rings.append(ring)
		cols.append(rc)
	_loft(acc, rings, cols, true)
	var mi := MeshInstance3D.new()
	mi.mesh = _commit(acc)
	mi.material_override = mat(Color("#1E1622"), Color("#4A3E52"), -0.1, 0.5, 0.9)
	add_child(mi)

## A big gnarled root arching out of the floor: foreground framing, bottom-left.
func _root_arch(at: Vector3) -> void:
	var acc := _acc()
	var rings := []
	var cols := []
	var n := 12
	for i in n:
		var t := float(i) / (n - 1)
		var p := at + Vector3(-1.4 + t * 2.4, sin(t * PI) * 0.42 - 0.12, -0.5 + t * 0.8 + sin(t * 5.0) * 0.12)
		var rr: float = lerpf(0.26, 0.1, t) * (1.0 + 0.15 * sin(t * 9.0))
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		var tg := Vector3(2.4, cos(t * PI) * 1.3, 0.8).normalized()
		var nx := tg.cross(Vector3.UP).normalized()
		var ny := nx.cross(tg).normalized()
		for j in 9:
			var a := TAU * j / 9.0
			ring.append(p + (nx * cos(a) + ny * sin(a)) * rr * (1.0 + 0.1 * sin(a * 3.0 + t * 6.0)))
			rc.append(Color(0, 0, 0))
		rings.append(ring)
		cols.append(rc)
	_loft(acc, rings, cols, true)
	var mi := MeshInstance3D.new()
	mi.mesh = _commit(acc)
	mi.material_override = mat(Color("#3A2E3A"), Color("#8A7A8E"), -0.1, 0.5, 0.9)
	add_child(mi)
	var mm := mat(Color("#1E3A2A"), Color("#3E6A44"), 0, 0.6, 0.95)
	for k in 5:
		ball(at + Vector3(-0.8 + k * 0.4, sin((0.25 + k * 0.17) * PI) * 0.42 + 0.06, -0.3 + k * 0.15), 0.12, mm, Vector3(1.3, 0.45, 1.0), 6)

# ---- lamp posts ------------------------------------------------------------------
func _lamp_post(at: Vector3, flip: float) -> void:
	var iron := mat(Color("#121218"), Color("#34364A"), at.y, at.y + 3.8, 0.4)
	cyl(at + Vector3(0, 0.12, 0), 0.34, 0.4, 0.24, iron, 8)
	cyl(at + Vector3(0, 0.36, 0), 0.22, 0.3, 0.24, iron, 8)
	cyl(at + Vector3(0, 0.6, 0), 0.13, 0.18, 0.26, iron, 8)
	cyl(at + Vector3(0, 2.05, 0), 0.065, 0.095, 2.7, iron, 8)
	for y in [0.78, 1.5, 2.4, 3.38]:
		torus(at + Vector3(0, y, 0), 0.07, 0.14, iron, Vector3.ZERO, 10)
	cyl(at + Vector3(0, 3.5, 0), 0.12, 0.06, 0.2, iron, 8)
	ball(at + Vector3(0, 3.68, 0), 0.1, iron, Vector3.ONE, 8)
	cyl(at + Vector3(0, 3.9, 0), 0.0, 0.05, 0.3, iron, 6)
	# bracket arm with a curled scroll under it
	var tip := at + Vector3(0.95 * flip, 3.3, 0)
	tube(Vector3.ZERO, [at + Vector3(0, 3.3, 0), at + Vector3(0.5 * flip, 3.34, 0), tip], [0.045, 0.04, 0.035], iron, 6)
	var scroll := []
	var rad := []
	for k in 14:
		var t := float(k) / 13.0
		var a := PI * 0.5 + t * TAU * 1.1
		var r: float = lerpf(0.34, 0.06, t)
		scroll.append(at + Vector3((0.36 + cos(a) * r * -1.0) * flip, 2.98 + sin(a) * r * -1.0 + 0.0, 0))
		rad.append(lerpf(0.035, 0.018, t))
	tube(Vector3.ZERO, scroll, rad, iron, 5)
	cyl(tip + Vector3(0, 0.02, 0), 0.05, 0.05, 0.12, iron, 6)
	torus(tip + Vector3(0, -0.1, 0), 0.03, 0.06, iron, Vector3(PI * 0.5, 0, 0), 8)
	_cage_lantern(tip + Vector3(0, -0.52, 0), 1.0)

## A warm light: a real omni light on desktop, a floor pool under it on the web.
func _pool(c: Vector3, r: float) -> void:
	if lite:
		glow_pts.append([Vector3(c.x, ground_y(c.x, c.z) + 0.45 - 0.55, c.z), r])
	else:
		lamp(c, WARM, 3.0, r * 2.0)

## Hexagonal caged lantern with a glowing glass core.
func _cage_lantern(c: Vector3, s: float) -> void:
	var iron := mat(Color("#121218"), Color("#3A3C50"), c.y - 0.5, c.y + 0.5, 0.4)
	cyl(c + Vector3(0, 0.27 * s, 0), 0.03 * s, 0.27 * s, 0.16 * s, iron, 6)
	cyl(c + Vector3(0, 0.38 * s, 0), 0.04 * s, 0.04 * s, 0.08 * s, iron, 6)
	cyl(c + Vector3(0, -0.25 * s, 0), 0.19 * s, 0.1 * s, 0.1 * s, iron, 6)
	ball(c + Vector3(0, -0.33 * s, 0), 0.05 * s, iron, Vector3.ONE, 6)
	for y in [0.18, -0.19]:
		torus(c + Vector3(0, y * s, 0), 0.18 * s, 0.22 * s, iron, Vector3(0, PI / 6.0, 0), 6)
	for k in 6:
		var a := TAU * k / 6.0
		box(c + Vector3(cos(a) * 0.2 * s, 0, sin(a) * 0.2 * s), Vector3(0.03, 0.4, 0.03) * s, iron, Vector3(0, -a, 0), 0.01)
	cyl(c, 0.16 * s, 0.16 * s, 0.36 * s, glowmat(Color(1.0, 0.66, 0.3), 4.5), 6, Vector3.ZERO, false)
	ball(c + Vector3(0, -0.02, 0), 0.08 * s, glowmat(Color(1.0, 0.85, 0.5), 9.0), Vector3(1, 1.5, 1), 8, Vector3.ZERO, false)
	_pool(c, 3.6 * s)

# ---- mushrooms --------------------------------------------------------------------
func _cluster(at: Vector3, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	_shroom(at, s, 0)
	var n := rng.randi_range(3, 5)
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.4, 0.4)
		var d := rng.randf_range(0.45, 0.8) * s
		var p := at + Vector3(cos(a) * d, 0, sin(a) * d * 0.8)
		p.y = ground_y(p.x, p.z)
		_shroom(p, s * rng.randf_range(0.3, 0.55), k + 1)
	_pools.append([at, 2.2 * s, CYAN])

func _shroom(at: Vector3, s: float, v: int) -> void:
	var stem := mat(Color("#8A98B0"), Color("#E0EAF4"), at.y, at.y + 0.8 * s, 0.6, CYAN, 0.25)
	var h := 0.72 * s
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.1, 0.1)) * s
	tube(at, [Vector3.ZERO, Vector3(0, 0.12 * s, 0), Vector3(0, 0.35 * s, 0) + lean * 0.5, Vector3(0, h, 0) + lean], [0.2 * s, 0.24 * s, 0.13 * s, 0.11 * s], stem, 8)
	var top := at + Vector3(0, h, 0) + lean
	var tilt := Vector3(lean.z * 1.5, rng.randf() * TAU, -lean.x * 1.5)
	var violet := v % 4 == 3
	var capc := Color("#3A1A6A") if violet else Color("#08324A")
	var capt := Color("#9A5ADA") if violet else Color("#22A8BC")
	var gl := Color(0.75, 0.45, 1.0) if violet else CYAN
	ball(top + Vector3(0, 0.08 * s, 0), 0.5 * s, mat(capc, capt, top.y - 0.05 * s, top.y + 0.35 * s, 0.45, gl, 0.3), Vector3(1, 0.58, 1), 14, tilt)
	# glowing gills under the cap, and a brighter gill ring at the rim
	cyl(top + Vector3(0, -0.02 * s, 0), 0.47 * s, 0.1 * s, 0.1 * s, glowmat(gl, 3.5), 14, tilt, false)
	torus(top + Vector3(0, 0.0, 0), 0.4 * s, 0.47 * s, glowmat(gl.lightened(0.3), 4.0), tilt, 16)
	# white spots on the dome
	var b := Basis.from_euler(tilt)
	var spot := mat(Color("#D8E8F0"), Color("#FFFFFF"), 0, 1, 0.5, Color(0.8, 0.95, 1.0), 0.5)
	for k in (6 if s > 0.5 else 3):
		var a := TAU * k / 6.0 + rng.randf() * 0.5
		var e := rng.randf_range(0.25, 0.75)
		var lp := Vector3(cos(a) * 0.5 * e, 0.08 + 0.29 * sqrt(1.0 - e * e), sin(a) * 0.5 * e) * s
		ball(top + b * lp, 0.07 * s * (1.2 - e * 0.5), spot, Vector3(1, 0.45, 1), 6, Vector3.ZERO, false)

## A fallen mossy log with a broken end: foreground framing, bottom-right.
func _log(at: Vector3) -> void:
	var acc := _acc()
	var dir := Vector3(1.0, 0.0, -0.3).normalized()
	var nx := dir.cross(Vector3.UP).normalized()
	var rings := []
	var cols := []
	var n := 10
	for i in n:
		var t := float(i) / (n - 1)
		var c := at + dir * (t * 2.6 - 0.4) + Vector3(0, 0.24 - t * 0.04, 0)
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		for j in 12:
			var a := TAU * j / 12.0
			var ridge := sin(a * 6.0 + t * 2.0)
			var rr := 0.3 * (1.0 + 0.08 * ridge) * (1.0 - 0.15 * t)
			if i == 0:
				rr *= 0.8 + 0.25 * sin(a * 5.0)
			ring.append(c + (nx * cos(a) + Vector3.UP * sin(a)) * rr)
			rc.append(Color(0, clampf(0.5 - ridge * 0.5, 0.0, 1.0) * 0.8, 0))
		rings.append(ring)
		cols.append(rc)
	_loft(acc, rings, cols, true)
	var mi := MeshInstance3D.new()
	mi.mesh = _commit(acc)
	mi.material_override = mat(Color("#3A2C36"), Color("#8A7886"), 0.0, 0.55, 0.9)
	var endc := at + dir * -0.4 + Vector3(0, 0.24, 0)
	cyl(endc - dir * 0.01, 0.25, 0.25, 0.03, mat(Color("#6A5650"), Color("#8A7468"), 0, 9, 0.85), 12, Vector3(0, -atan2(dir.z, dir.x), PI * 0.5))
	torus(endc - dir * 0.025, 0.1, 0.13, mat(Color("#3A2E36")), Vector3(0, -atan2(dir.z, dir.x), PI * 0.5), 12)
	add_child(mi)
	var mm := mat(Color("#1E3A2A"), Color("#4A7A4A"), 0.3, 0.6, 0.95)
	for k in 6:
		var p := at + dir * rng.randf_range(-0.2, 1.6) + Vector3(0, 0.5, 0) + nx * rng.randf_range(-0.12, 0.12)
		ball(p, rng.randf_range(0.1, 0.16), mm, Vector3(1.4, 0.4, 1.0), 6)
	_cluster(at + dir * 0.5 + nx * 0.45, 0.42)

## Additive glow pools under the mushroom clusters (the floor's own pools are warm).
func _mushroom_pools() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	mm.mesh = pm
	mm.instance_count = _pools.size()
	for i in _pools.size():
		var p: Vector3 = _pools[i][0]
		var r: float = _pools[i][1]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(r * 2.0, 1, r * 2.0)), p + Vector3(0, 0.04, 0)))
		mm.set_instance_color(i, _pools[i][2])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.5, 0.5, 0.5)
	m.albedo_texture = soft_dot(128)
	m.disable_receive_shadows = true
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---- rocks, stumps ------------------------------------------------------------------
func _rock(at: Vector3, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	var mi := _place(lumpy(_sphere(0.6 * s, 12), 0.18 * s, 1.3 / s, rng.randi() % 6), _stone, at + Vector3(0, 0.1 * s, 0), Vector3(rng.randf() * 0.3, rng.randf() * TAU, rng.randf() * 0.3), Vector3(1.0, rng.randf_range(0.55, 0.8), rng.randf_range(0.8, 1.1)))
	mi.set_meta("keep", true)

func _stump(at: Vector3, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	var acc := _acc()
	_trunk(acc, at + Vector3(0, -0.05, 0), 0.6 * s, 0.42 * s, 0.36 * s, 0.0, at.z, false, 4, 12)
	var mi := MeshInstance3D.new()
	mi.mesh = _commit(acc)
	mi.material_override = mat(Color("#20161E"), Color("#4A3A48"), at.y, at.y + 0.6 * s, 0.9)
	add_child(mi)
	# pale cut top with rings
	cyl(at + Vector3(0, 0.56 * s, 0), 0.34 * s, 0.34 * s, 0.03, mat(Color("#5A4A50"), Color("#7A6870"), 0, 9, 0.85), 12)
	torus(at + Vector3(0, 0.575 * s, 0), 0.16 * s, 0.2 * s, mat(Color("#3A2E36")), Vector3.ZERO, 12)

# ---- leaf litter: two leaf shapes, one MultiMesh each ---------------------------------
func _leaf_mesh(kind: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array
	if kind == 0:
		pts = [Vector3(0, 0, -0.5), Vector3(-0.22, 0.03, -0.1), Vector3(-0.16, 0.04, 0.22), Vector3(0, 0.0, 0.5), Vector3(0.16, 0.04, 0.22), Vector3(0.22, 0.03, -0.1)]
	else:
		pts = [Vector3(0, 0, -0.5), Vector3(-0.3, 0.04, -0.25), Vector3(-0.2, 0.02, 0.0), Vector3(-0.32, 0.05, 0.2), Vector3(0, 0.0, 0.5), Vector3(0.32, 0.05, 0.2), Vector3(0.2, 0.02, 0.0), Vector3(0.3, 0.04, -0.25)]
	var ctr := Vector3(0, 0.05, 0)
	for k in pts.size():
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[(k + 1) % pts.size()]
		for q in [a, ctr, b]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	return st.commit()

func _leaves() -> void:
	var cols := [Color("#7A3A16"), Color("#5E2614"), Color("#4A2E1C"), Color("#8A5A22"), Color("#2E1E16")]
	for kind in 2:
		var xf := []
		var n := 800 if kind == 0 else 520
		var tries := 0
		while xf.size() < n and tries < n * 6:
			tries += 1
			var x := rng.randf_range(-11.0, 11.0)
			var z := rng.randf_range(-7.0, 4.8)
			var dz := absf(z - 0.2)
			var keep := 0.5
			if dz < 1.2 and absf(x) < 6.0:
				keep = 0.08
			elif dz < 3.2:
				keep = 1.0 if z < 2.4 else 0.45
			if rng.randf() > keep:
				continue
			var s := rng.randf_range(0.11, 0.2)
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))).scaled(Vector3(s, s, s))
			xf.append(Transform3D(b, Vector3(x, ground_y(x, z) + 0.015, z)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _leaf_mesh(kind)
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
			var c: Color = cols[rng.randi() % cols.size()]
			mm.set_instance_color(i, c * rng.randf_range(0.75, 1.1))
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
