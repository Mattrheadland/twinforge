# Haunted Forest (graphics thread, art-review pass): the first arena, rebuilt on
# the arena kit. Night under a blue moon; a huge dead oak with a carved face that
# glows from inside is the focal point behind the fight lane; wrought-iron lamp
# posts with caged lanterns; clusters of glowing mushrooms; gnarled dark trees
# with roots crawling into a leaf-strewn forest floor with a packed dirt path.
# Warm orange fighter rim light so the dark Spooky Tree reads against the night.
extends ArenaKit

const FLOOR := preload("res://shaders/arenas/haunted_forest_floor.gdshader")
const OAK := preload("res://shaders/arenas/haunted_forest_oak.gdshader")
const PROP := preload("res://shaders/arenas/haunted_forest_prop.gdshader")
const FAR := preload("res://shaders/arenas/haunted_forest_far.gdshader")

const WARM := Color(1.0, 0.62, 0.26)
const CYAN := Color(0.25, 0.92, 1.0)

var _pa := {}   # sculpted stones and glowing mushrooms: one vertex-coloured mesh
var _bark: ShaderMaterial
var _pools: Array = []   # [Vector3, radius, Color]

func theme() -> Dictionary:
	return {
		"shafts": {"count": 4, "col": Color(0.55, 0.68, 1.0), "alpha": 0.07, "x": Vector2(-9.0, 9.0), "z": Vector2(-10.0, -4.0), "w": Vector2(0.8, 1.6), "len": 16.0},
		"fog_amt": 0.72, "fog_begin": 11.0, "fog_end": 42.0,
		"grime_col": Color(0.2, 0.18, 0.2),
		"grime": 0.55,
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
		"ground": {"hill": 1.6, "c1": Color("#24171E"), "c2": Color("#442B2A"), "c3": Color("#1E3628"), "c4": Color("#9A4A1E"),
			"lane_col": Color("#7A6252"), "lane_amt": 0.85, "moss_amt": 0.8, "leaf_amt": 0.6, "dapple": 0.4, "glow_col": WARM},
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
	# the floor receives shadows but never casts them: the low mounds gain
	# nothing from it, and self-shadowing drew concentric acne rings on the lane
	for c in get_children():
		if c is MeshInstance3D and c.material_override == ground_mat:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.mesh = _floor_grid(c.mesh)

## Round 6: the kit's even 200x150 floor grid spent most of its 60k triangles
## on soil far behind the props. Same 80x60 m plane, but the vertex spacing
## stays tight (0.4 m) only round the fight and the near mounds, and opens to
## about 1 m out at the back and sides, where the mounds are long and smooth.
func _floor_grid(src: Mesh) -> Mesh:
	var tan := Plane(1, 0, 0, 1)
	var sa: Array = src.surface_get_arrays(0)
	if sa[Mesh.ARRAY_TANGENT] != null and sa[Mesh.ARRAY_TANGENT].size() >= 4:
		var t: PackedFloat32Array = sa[Mesh.ARRAY_TANGENT]
		tan = Plane(t[0], t[1], t[2], t[3])
	var dense := 0.55 if lite else 0.4
	var coarse := 1.3 if lite else 1.0
	# local coords: the plane sits at z = -12, so world z -11..9 is local 1..21
	var xs := _grid_line(-40.0, 40.0, -16.0, 16.0, dense, coarse)
	var zs := _grid_line(-30.0, 30.0, 1.0, 21.0, dense, coarse)
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var TG := PackedFloat32Array()
	var UV := PackedVector2Array()
	for z in zs:
		for x in xs:
			V.append(Vector3(x, 0, z))
			N.append(Vector3.UP)
			TG.append_array(PackedFloat32Array([tan.x, tan.y, tan.z, tan.d]))
			UV.append(Vector2((x + 40.0) / 80.0, (z + 30.0) / 60.0))
	var I := PackedInt32Array()
	var nx := xs.size()
	for r in zs.size() - 1:
		for j in nx - 1:
			var a := r * nx + j
			I.append_array(PackedInt32Array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_TANGENT] = TG
	arr[Mesh.ARRAY_TEX_UV] = UV
	arr[Mesh.ARRAY_INDEX] = I
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.custom_aabb = AABB(Vector3(-40, -2, -30), Vector3(80, 8, 60))
	return am

## Break points from a to b: step `fine` inside [f0, f1], easing out to `wide`.
func _grid_line(a: float, b: float, f0: float, f1: float, fine: float, wide: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var x := a
	while x < b - 0.001:
		out.append(x)
		var d := maxf(f0 - x, x - f1)
		x += lerpf(fine, wide, clampf(d / 6.0, 0.0, 1.0))
	out.append(b)
	return out

func dress() -> void:
	_prop_begin()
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
	# the hero oak's roots crawl out across the back mounds, in and out of the soil
	for tg in [Vector3(-5.4, 0, -9.0), Vector3(-4.2, 0, -6.9), Vector3(-2.2, 0, -5.5), Vector3(0.2, 0, -5.4), Vector3(2.9, 0, -5.3), Vector3(4.9, 0, -6.3), Vector3(6.4, 0, -8.6)]:
		_crawl_root(Vector3(0.9, 0, -9.4), tg)
	# mossy stones: lighter behind the fighters so dark fighters read
	for p in [Vector3(-4.4, 0, -3.0), Vector3(4.8, 0, -3.6), Vector3(-7.4, 0, 0.6), Vector3(7.6, 0, 0.2), Vector3(-1.0, 0, -6.6), Vector3(2.6, 0, -7.6), Vector3(-6.2, 0, -6.4)]:
		_rock(p, rng.randf_range(0.9, 1.6))
	# two crooked standing stones back-right, mossy, one with a split face
	_standing_stone(Vector3(5.7, 0, -7.3), 1.0, Vector3(0.06, 0.35, -0.1), true)
	_standing_stone(Vector3(7.1, 0, -7.9), 0.8, Vector3(-0.12, -0.4, 0.14), false)
	for i in 18:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(5.5, 11.0), 0, sin(a) * rng.randf_range(2.5, 6.0) - 2.5)
		if (absf(p.z - 0.1) < 1.8 and absf(p.x) < 5.5) or p.z > 1.6:
			continue
		_rock(p, rng.randf_range(0.25, 0.5))
	_stump(Vector3(-3.4, 0, -3.8), 1.1)
	# foreground framing, bottom corners, low enough never to cross the feet
	# mossy hollow logs, their dark open ends turned in toward the fight
	_hollow_log(Vector3(-5.0, 0, 3.25), Vector3(0.92, 0, 0.38), 2.3, 0.27, 1)
	_hollow_log(Vector3(5.0, 0, 3.45), Vector3(-0.94, 0, 0.33), 2.4, 0.29, 1)
	_cluster(Vector3(-1.9, 0, 3.9), 0.42)
	_cluster(Vector3(2.0, 0, 4.4), 0.36)
	# a row of bare dead trees, then pines, then silhouettes, darker and foggier with depth
	for i in 13:
		var x := -26.0 + i * 4.3 + rng.randf_range(-1.2, 1.2)
		if absf(x - 0.9) < 3.0:
			continue
		_tree(Vector3(x, 0.8, -16.5 + rng.randf_range(-1.5, 1.5)), rng.randf_range(5.0, 7.5), 0.8, rng.randf_range(-0.3, 0.3), false, 0.0, false)
	# distant forest: three pine rows and a far ridge, each lighter and bluer,
	# with drifting fog banks between them and moonlit edges (one mesh, one draw)
	_far_forest()
	_left_edge()
	_spores()
	_leaves()
	_mushroom_pools()
	_prop_commit()
	# blue-green moss pooling round each cluster, painted by the floor shader
	var mp := PackedVector4Array()
	for pl in _pools.slice(0, 10):
		var c: Vector3 = pl[0]
		mp.append(Vector4(c.x, c.z, float(pl[1]) * 0.95, 1.0))
	while mp.size() < 10:
		mp.append(Vector4(0, 0, 0.001, 0))
	ground_mat.set_shader_parameter("moss_pts", mp)
	ground_mat.set_shader_parameter("moss_count", mini(_pools.size(), 10))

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

## One mushroom as lathed rings: a bulbous fibrous stem with a drooping skirt
## ring, a dished underside of glowing gills, a wavy curled rim lip and a
## spotted dome (big caps get raised spot domes, small ones painted spots;
## ribs, glow and the fresnel rim come from haunted_forest_prop.gdshader).
## upd: the direction it grows (mushrooms on a log's bark grow sideways).
func _shroom(at: Vector3, s: float, v: int, upd := Vector3.UP) -> void:
	var h := 0.72 * s
	var b0 := Basis.IDENTITY
	if upd.dot(Vector3.UP) < 0.999:
		var ax := Vector3.UP.cross(upd).normalized()
		b0 = Basis(ax, Vector3.UP.angle_to(upd) * 0.6)
	var lean := b0 * Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.1, 0.1)) * s
	var up0 := b0 * Vector3.UP
	var top := at + up0 * h + lean
	var tilt := Vector3(lean.z * 1.5, rng.randf() * TAU, -lean.x * 1.5)
	var b := b0 * Basis.from_euler(tilt)
	var up := b * Vector3.UP
	var violet := v % 4 == 3
	var capc := Color("#3A1A6A") if violet else Color("#08324A")
	var capt := Color("#9A5ADA") if violet else Color("#22A8BC")
	var seed := rng.randf_range(0.0, 9.0) + (10.0 if violet else 0.0)
	var S := 20 if s > 0.5 else (12 if s > 0.3 else 9)
	var domes := s > 0.3
	# stem: bulbous foot, slim waist, flaring into the cap
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var SR := 7 if s > 0.5 else 5
	for k in SR:
		var t := float(k) / (SR - 1)
		var c := at + up0 * (h * t - 0.05 * s * (1.0 - t)) + lean * t * t
		var r := s * (0.1 + 0.16 * exp(-t * 6.5) + 0.03 * smoothstep(0.75, 1.0, t))
		var bb := b if t > 0.9 else b0.slerp(b, t)
		for j in S:
			var a := TAU * j / S
			var wob := 1.0 + 0.05 * sin(a * 3.0 + seed + t * 4.0)
			P.append(c + bb * (Vector3(cos(a), 0, sin(a)) * r * wob))
			C.append(_lin(Color("#7A88A2").lerp(Color("#E0EAF4"), t), lerpf(0.5, 1.0, t)))
			U.append(Vector2(3.0, seed))
			U2.append(Vector2(float(j) / S, t))
	_pgrid(P, C, U, U2, SR, S, true)
	# skirt: a thin ring hanging off the upper stem, wavy at its hem
	if s > 0.38:
		P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
		var ty := 0.72
		var sc := at + up0 * (h * ty) + lean * ty * ty
		var sb := b0.slerp(b, ty)
		var r0 := s * (0.1 + 0.16 * exp(-ty * 6.5))
		for k in 3:
			var f := float(k) / 2.0
			for j in S:
				var a := TAU * j / S
				var hem := sin(a * 7.0 + seed) * 0.012 * s * f
				var r := lerpf(r0 * 1.02, r0 * 1.85, f)
				P.append(sc + sb * Vector3(cos(a) * r, -0.09 * s * f * f - hem - 0.01 * s * f, sin(a) * r))
				C.append(_lin(Color("#C8D4E4").lerp(Color("#E8F0F8"), f), lerpf(0.8, 1.0, f)))
				U.append(Vector2(3.0, seed))
				U2.append(Vector2(float(j) / S, 0.82))
		_pgrid(P, C, U, U2, 3, S, true, up)
	var R := 0.5 * s
	# round 5: a properly wavy, lobed rim (big slow lobes plus ruffles) that
	# rises and dips as it goes round
	var rimw := func(a: float) -> float: return 1.0 + 0.085 * sin(a * 5.0 + seed * 2.0) + 0.045 * sin(a * 9.0 + seed) + 0.02 * sin(a * 15.0 + seed * 3.0)
	var rimy := func(a: float) -> float: return 0.11 * sin(a * 4.0 + seed * 1.3) + 0.045 * sin(a * 9.0 + seed * 0.7)
	# gills: from the stem out to the inrolled margin, dished up toward the middle
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	for k in 3:
		var f := float(k) / 2.0
		for j in S:
			var a := TAU * j / S
			var r := lerpf(0.12 * s, 0.9 * R * rimw.call(a), f)
			var y := lerpf(0.1 * s, (-0.07 + float(rimy.call(a))) * R, f * f)
			P.append(top + b * Vector3(cos(a) * r, y, sin(a) * r))
			C.append(_lin(capc.lerp(capt, 0.4), 1.0))
			U.append(Vector2(2.0, seed))
			U2.append(Vector2(float(j) / S, f))
	_pgrid(P, C, U, U2, 3, S, true, -up)
	# cap: wavy curled lip, then the dome up to the crown
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	# the margin rolls under (first ring) so a glowing band of gill ribs shows
	# beneath the lip from the camera (shader: q.y below about 0.14)
	var prof := [Vector2(0.9, -0.045), Vector2(1.0, 0.02), Vector2(1.04, 0.1), Vector2(0.99, 0.2), Vector2(0.9, 0.31), Vector2(0.74, 0.42), Vector2(0.52, 0.5), Vector2(0.26, 0.545), Vector2(0.0, 0.555)]
	var capf := func(a: float, t: float) -> Vector3:
		var fk := t * (prof.size() - 1)
		var k0 := mini(int(fk), prof.size() - 2)
		var pr: Vector2 = (prof[k0] as Vector2).lerp(prof[k0 + 1], fk - k0)
		var wv: float = lerpf(rimw.call(a), 1.0, smoothstep(0.0, 0.7, t))
		var wy: float = float(rimy.call(a)) * (1.0 - smoothstep(0.0, 0.6, t))
		return top + b * Vector3(cos(a) * pr.x * R * wv, (pr.y * 1.5 + wy) * R, sin(a) * pr.x * R * wv)
	for k in prof.size():
		var t := float(k) / (prof.size() - 1)
		for j in S:
			var a := TAU * j / S
			P.append(capf.call(a, t))
			C.append(_lin(capc.lerp(capt, smoothstep(0.0, 0.85, t)), lerpf(0.7, 1.0, t)))
			U.append(Vector2(4.0 if domes else 1.0, seed))
			U2.append(Vector2(float(j) / S, t))
	_pgrid(P, C, U, U2, prof.size(), S, true)
	if s > 0.5:
		# burn the main rng exactly as round 4 did, so the rest of the layout stays put
		var nd0 := 6 + rng.randi() % 3
		for k in nd0 * 3:
			rng.randf()
	if not domes:
		return
	# raised spot domes: big wart-like domes, more of them on the big caps (own
	# rng so the rest of the arena's layout stays put)
	var dr := RandomNumberGenerator.new()
	dr.seed = int(seed * 1000.0) + v * 31
	var big := s > 0.5
	var nd := (8 + dr.randi() % 3) if big else (4 + dr.randi() % 2)
	var DS := 7 if big else 5
	var DRI := 4 if big else 3
	for d in nd:
		var a := TAU * (float(d) + dr.randf_range(-0.3, 0.3)) / nd
		var t := dr.randf_range(0.36, 0.7) if d % 2 == 0 else dr.randf_range(0.6, 0.88)
		var p0: Vector3 = capf.call(a, t)
		var pa: Vector3 = capf.call(a + 0.05, t)
		var pt: Vector3 = capf.call(a, minf(t + 0.05, 1.0))
		var t1 := (pa - p0).normalized()
		var nn := t1.cross(pt - p0).normalized()
		if nn.dot(p0 - top) < 0.0:
			nn = -nn
		var t2 := nn.cross(t1).normalized()
		var rd := R * dr.randf_range(0.11, 0.18) * (1.0 - t * 0.35)
		P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
		for rI in DRI:
			var th := float(rI) / (DRI - 1) * 1.55
			for j in DS:
				var ph := TAU * j / DS
				var lump := 1.0 + 0.12 * sin(ph * 3.0 + float(d))
				P.append(p0 + (t1 * cos(ph) + t2 * sin(ph)) * sin(th) * rd * lump + nn * (cos(th) * 0.8 - 0.15) * rd)
				C.append(_lin(Color("#D8E8F0"), 1.0))
				U.append(Vector2(5.0, seed))
				U2.append(Vector2(float(j) / DS, th))
		_pgrid(P, C, U, U2, DRI, DS, true, nn)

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
## Round 4 stones: a subdivided icosphere pushed out by fbm, chiselled by a few
## planes into faces and ledges, softly terraced into strata, split by a
## crack, its base pressed flat into the soil. Smooth normals; the colour bakes
## moss over the tops, a damp foot, cavity from curvature and a cyan glow on
## the side facing the nearest mushroom cluster (prop shader adds strata
## lines, lichen and grain).
static var _ico_cache := {}

func _ico(level: int) -> Array:
	if _ico_cache.has(level):
		return _ico_cache[level]
	var t := (1.0 + sqrt(5.0)) * 0.5
	var V: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
		Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in V.size():
		V[i] = (V[i] as Vector3).normalized()
	var F: Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for l in level:
		var mid := {}
		var F2: Array = []
		for k in range(0, F.size(), 3):
			var tri: Array = [F[k], F[k + 1], F[k + 2]]
			var m: Array = []
			for e in 3:
				var a: int = tri[e]
				var b: int = tri[(e + 1) % 3]
				var key := mini(a, b) * 100000 + maxi(a, b)
				if not mid.has(key):
					mid[key] = V.size()
					V.append(((V[a] as Vector3) + (V[b] as Vector3)).normalized())
				m.append(mid[key])
			F2.append_array([tri[0], m[0], m[2], tri[1], m[1], m[0], tri[2], m[2], m[1], m[0], m[1], m[2]])
		F = F2
	var out := [PackedVector3Array(V), PackedInt32Array(F)]
	_ico_cache[level] = out
	return out

## Signed fbm on the shared simplex noise, about -1..1.
func _fbm(p: Vector3, oct := 3) -> float:
	var s := 0.0
	var a := 0.5
	for o in oct:
		s += (_nz(p) - 0.5) * 2.0 * a
		p = p * 2.03 + Vector3(5.2, 1.3, 7.7)
		a *= 0.5
	return s

## One stone into the prop mesh. scl shapes it (tall and thin for a standing
## stone), lean tilts it, planes chisel it, crack splits it.
func _stone_mesh(at: Vector3, s: float, scl: Vector3, lean: Vector3, planes: int, crack: float, level: int, tint: Color) -> void:
	var ico := _ico(level)
	var D: PackedVector3Array = ico[0]
	var ix: PackedInt32Array = ico[1]
	var sd := rng.randf() * 40.0
	var rb := Basis.from_euler(lean) * Basis(Vector3.UP, rng.randf() * TAU)
	# cut planes: a tilted flat top that catches the moon, then faces round the sides
	var pl: Array = [[Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.3, 0.3)).normalized(), rng.randf_range(0.5, 0.66) + 0.12]]
	for k in planes:
		var a := TAU * (float(k) + rng.randf_range(-0.3, 0.3)) / planes
		var pn := Vector3(cos(a), rng.randf_range(-0.25, 0.75), sin(a)).normalized()
		pl.append([pn, rng.randf_range(0.66, 0.84)])
	var crack_n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.4, 0.4)).normalized()
	var st := 0.2
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var base_y := -0.18
	for d in D:
		# round 5: much stronger multi-scale displacement, big enough to read at
		# camera distance: broad lumps, then knobs, then pitting
		var k := 1.0 + 0.3 * _fbm(d * 1.1 + Vector3(sd, 0, 0)) + 0.12 * _fbm(d * 2.7 + Vector3(0, sd, 3.0))
		var p := d * k
		# chisel: pull the bulge back onto a few cut planes, so it has faces
		for q in pl:
			var pn: Vector3 = q[0]
			var o: float = q[1]
			var h := p.dot(pn) - o
			if h > 0.0:
				p -= pn * h * (0.88 if q != pl[0] else 0.72)
		# knobbly, pitted faces put back over the cuts (ridged noise gives edges)
		var det := _fbm(d * 6.2 + Vector3(0, sd, 0), 2)
		var rdg := 1.0 - absf(_fbm(d * 3.3 + Vector3(sd, 2.0, 0), 2)) * 2.0
		p += d * (0.04 * det + 0.065 * (rdg - 0.4))
		# strata: soften the height into ledges with a groove at each bedding plane
		var u := p.y / st + _nz(d * 0.8 + Vector3(0, 0, sd)) * 0.7
		var fu: float = u - floor(u)
		var ty: float = st * (floor(u) + smoothstep(0.15, 0.85, fu)) - _nz(d * 0.8 + Vector3(0, 0, sd)) * 0.7 * st
		p.y = lerpf(p.y, ty, 0.55)
		var groove := 1.0 - smoothstep(0.0, 0.16, minf(fu, 1.0 - fu))
		var side := 1.0 - absf(d.y)
		p -= Vector3(d.x, 0, d.z) * groove * 0.075 * side
		# the split: a real V-groove cut into the stone, not a painted line
		var cm := 0.0
		if crack > 0.0:
			var dc := absf(p.dot(crack_n))
			cm = (1.0 - smoothstep(0.0, 0.08, dc)) * smoothstep(0.3, 0.5, _nz(d * 1.5 + Vector3(sd, sd, 0))) * crack
			p -= d * cm * 0.16
		# a flat base pressed into the soil
		if p.y < base_y:
			p.y = lerpf(p.y, base_y, 0.9)
		var lp := p * scl * 0.62 * s
		P.append(at + rb * lp + Vector3(0, 0.62 * s * scl.y * 0.12, 0))
		var hy := clampf(p.y * 0.5 + 0.5, 0.0, 1.0)
		# grey stone, a touch warmer or cooler per bedding layer
		var col := tint.lerp(Color("#A6A2AE"), hy * 0.35)
		col = col.lerp(Color("#8C8086") if int(floor(u)) % 2 == 0 else Color("#6E7A86"), 0.3)
		col = col.lightened(0.12 * smoothstep(0.75, 0.97, fu) * side)
		# crevices from the fine displacement: low spots, grooves and the split
		var cvt := clampf(0.62 + det * 2.2 + (rdg - 0.4) * 0.6, 0.0, 1.0)
		C.append(_lin(col, clampf((1.0 - groove * 0.75 * side - cm * 0.7) * lerpf(0.45, 1.0, cvt), 0.0, 1.0)))
		U.append(Vector2(0.0, 0.0))
		U2.append(Vector2(cm * 0.6, 0.0))
	_padd(P, C, U, U2, ix, Vector3.ZERO, 2)

func _rock(at: Vector3, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	var big := s >= 0.75
	var tint := Color("#7E7A86").lerp(Color("#8A808A"), rng.randf())
	# the big stones near the lane get the finest sphere (so the knobs and pits
	# have vertices to live on), the far ones a coarser one
	var lvl := (4 if at.z > -4.0 and absf(at.x) < 6.0 else (3 if at.z > -6.0 else 2)) if big else (2 if at.z > -4.0 else 1)
	_stone_mesh(at, s, Vector3(1.0, rng.randf_range(0.6, 0.85), rng.randf_range(0.75, 1.05)), Vector3(rng.randf() * 0.2, 0, rng.randf() * 0.2),
		5 if big else 3, 1.0 if big and rng.randf() < 0.6 else 0.0, lvl, tint)

func _standing_stone(at: Vector3, s: float, lean: Vector3, cracked: bool) -> void:
	at.y = ground_y(at.x, at.z)
	_stone_mesh(at + Vector3(0, 0.4 * s, 0), s, Vector3(0.78, 1.9, 0.3), lean, 7, 1.4 if cracked else 0.5, 3, Color("#767280"))

## A root crawling from the oak across the mounds: tapered, bent by noise,
## diving into the soil and surfacing again, bark-shaded (prop id 7).
func _crawl_root(from: Vector3, to: Vector3) -> void:
	var n := 20
	var sides := 8
	var r0 := rng.randf_range(0.2, 0.27)
	var side := (to - from).cross(Vector3.UP).normalized()
	var sd := rng.randf() * 30.0
	var ln := from.distance_to(to)
	var pts := PackedVector3Array()
	for i in n:
		var t := float(i) / (n - 1)
		var p := from.lerp(to, t) + side * (_fbm(Vector3(t * 2.2, sd, 0.0)) * 1.1 + sin(t * PI * 2.0 + sd) * 0.25) * minf(1.0, t * 3.0)
		var r := lerpf(r0, r0 * 0.12, pow(t, 0.75))
		var hump := sin(t * PI * (2.0 + float(i % 2) * 0.0) * 1.5 + sd) * 0.5 + 0.5
		p.y = ground_y(p.x, p.z) + r * (lerpf(1.3, 0.2, t) * (0.25 + 0.75 * hump)) - r * 0.55
		pts.append(p)
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for i in n:
		var t := float(i) / (n - 1)
		var tg := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nx := tg.cross(Vector3.UP).normalized()
		var ny := nx.cross(tg).normalized()
		var r := lerpf(r0, r0 * 0.12, pow(t, 0.75))
		for j in sides:
			var a := TAU * j / sides
			var ridge := sin(a * 3.0 + t * 7.0 + sd)
			var q := pts[i] + (nx * cos(a) * 1.18 + ny * sin(a) * 0.82) * r * (1.0 + 0.1 * ridge)
			P.append(q)
			var col := Color("#46364A").lerp(Color("#7E6A78"), clampf(sin(a) * 0.5 + 0.5, 0.0, 1.0) * 0.7)
			C.append(_lin(col, clampf(0.75 + 0.25 * ridge, 0.0, 1.0)))
			U.append(Vector2(7.0, sd))
			U2.append(Vector2(float(j) / sides, t * ln * 0.5))
	_pgrid(P, C, U, U2, n, sides, true, Vector3.ZERO, 3)

## A mossy hollow log: bark ridges and knots, a thick rim round a dark open end
## (end grain and a black hollow, prop id 8), moss over the top, a shelf fungus
## or two and small glowing mushrooms growing out of the bark. open: which end
## is open and turned to the camera (1 = far end along dir, 2 = near end).
func _hollow_log(at: Vector3, dir: Vector3, ln: float, R: float, open: int) -> void:
	dir = dir.normalized()
	var nx := dir.cross(Vector3.UP).normalized()
	var n := 14
	var sides := 22
	var sd := rng.randf() * 20.0
	var gy := ground_y(at.x, at.z)
	var ctr := PackedVector3Array()
	var rad := PackedFloat32Array()
	for i in n:
		var t := float(i) / (n - 1)
		var c := at + dir * (t * ln) + nx * sin(t * 2.4 + sd) * 0.08
		var rr := R * (1.0 - 0.12 * t + 0.05 * sin(t * 9.0 + sd))
		c.y = gy + rr * 0.86
		ctr.append(c)
		rad.append(rr)
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	# outer bark
	for i in n:
		var t := float(i) / (n - 1)
		for j in sides + 1:
			var a := TAU * j / sides
			var ridge := sin(a * 11.0 + _nz(Vector3(a * 2.0, t * 3.0, sd)) * 5.0)
			var knot := maxf(0.0, _nz(Vector3(cos(a) * 2.0, sin(a) * 2.0, t * 6.0 + sd)) - 0.62) * 2.6
			var rr := rad[i] * (1.0 + 0.055 * ridge + 0.16 * knot)
			var nrm := (nx * cos(a) + Vector3.UP * sin(a))
			P.append(ctr[i] + nrm * rr)
			# moss over the top, patchy, thicker toward the shaded end
			var mz := smoothstep(0.25, 0.75, sin(a) + (_nz(Vector3(a * 1.7, t * 4.0, sd + 3.0)) - 0.5) * 1.4)
			var col := Color("#86707C").lerp(Color("#C4AEB8"), clampf(0.5 + 0.5 * ridge, 0.0, 1.0) * 0.55 + 0.3 * maxf(0.0, sin(a)))
			col = col.lerp(Color("#3A7650").lerp(Color("#78B868"), _nz(Vector3(a * 6.0, t * 9.0, sd))), mz * 0.9)
			C.append(_lin(col, clampf(0.62 + 0.38 * ridge, 0.0, 1.0) * (1.0 - 0.4 * (1.0 - mz) * maxf(0.0, -sin(a)))))
			U.append(Vector2(7.0, sd))
			U2.append(Vector2(float(j) / sides, t * ln * 0.5))
	_pgrid(P, C, U, U2, n, sides + 1, false, Vector3.ZERO, 3)
	# hollow inside, and an end ring of pale broken wood at each end
	for e in 2:
		var i0 := 0 if e == 0 else n - 1
		var is_open := (open == 2 and e == 0) or (open == 1 and e == 1)
		var c0 := ctr[i0]
		var ax := (-dir if e == 0 else dir)
		var thick := 0.28 if is_open else 1.0
		P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
		var rows := 4
		for rI in rows:
			var f := float(rI) / (rows - 1)
			for j in sides + 1:
				var a := TAU * j / sides
				var ridge := sin(a * 11.0 + _nz(Vector3(a * 2.0, float(i0) / (n - 1) * 3.0, sd)) * 5.0)
				var jag := (_nz(Vector3(cos(a) * 3.0, sin(a) * 3.0, sd + e * 5.0)) - 0.5) * 0.14
				var nrm := (nx * cos(a) + Vector3.UP * sin(a))
				var ro := rad[i0] * (1.0 + 0.055 * ridge)
				var r := lerpf(ro, ro * (1.0 - thick), f)
				P.append(c0 + nrm * r + ax * jag * (1.0 - f * 0.5))
				var col := Color("#8A7062").lerp(Color("#B09482"), f) if is_open else Color("#7A6258").lerp(Color("#A08470"), f)
				C.append(_lin(col, 1.0 - f * 0.2))
				U.append(Vector2(8.0, 0.0))
				U2.append(Vector2(f, 0.0))
		_pgrid(P, C, U, U2, rows, sides + 1, false, ax, 0)
		if is_open:
			# the hollow: an inner tube running back into the dark
			P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
			var deep := 5
			for k in deep:
				var f := float(k) / (deep - 1)
				var ii := clampi(i0 + (int(f * 5.0) if e == 0 else -int(f * 5.0)), 0, n - 1)
				for j in sides + 1:
					var a := TAU * j / sides
					var nrm := (nx * cos(a) + Vector3.UP * sin(a))
					var ri := rad[ii] * (1.0 - thick) * (1.0 - 0.05 * f)
					P.append(ctr[ii] + nrm * ri)
					C.append(_lin(Color("#2A1E1E").lerp(Color("#050304"), f), 1.0))
					U.append(Vector2(8.0, 0.0))
					U2.append(Vector2(1.0 + f, 0.0))
			_pgrid(P, C, U, U2, deep, sides + 1, false, ctr[clampi(i0 + (3 if e == 0 else -3), 0, n - 1)] - c0, 0)
	# shelf fungi along the shaded side, small glowing mushrooms on the top
	for k in 3:
		var t := rng.randf_range(0.25, 0.8)
		var ii := int(t * (n - 1))
		var a := rng.randf_range(-0.2, 0.9)
		var nrm := (nx * cos(a) * (1.0 if k % 2 == 0 else -1.0) + Vector3.UP * sin(a)).normalized()
		_bracket(ctr[ii] + nrm * rad[ii] * 1.02, nrm, R * rng.randf_range(0.42, 0.6))
	for k in 4:
		var t := rng.randf_range(0.15, 0.85)
		var ii := int(t * (n - 1))
		var a := PI * 0.5 + rng.randf_range(-0.9, 0.9)
		var nrm := (nx * cos(a) + Vector3.UP * sin(a)).normalized()
		_shroom(ctr[ii] + nrm * rad[ii] * 0.96, rng.randf_range(0.16, 0.28), k + 1, nrm)
	_pools.append([at + dir * ln * 0.5, 1.3, CYAN])

## A shelf fungus: a flattened half-disc sticking out of the bark, glowing rim.
func _bracket(at: Vector3, nrm: Vector3, r: float) -> void:
	var up := Vector3.UP
	var out := (nrm - up * nrm.dot(up)).normalized()
	if out.length_squared() < 0.01:
		out = nrm
	var tg := out.cross(up).normalized()
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var rows := 4
	var cols := 9
	var seed := rng.randf_range(0.0, 9.0)
	for rI in rows:
		var f := float(rI) / (rows - 1)
		for j in cols:
			var a := PI * (float(j) / (cols - 1)) - PI * 0.5
			var rr := r * f * (1.0 + 0.08 * sin(a * 5.0 + seed))
			var y := r * 0.22 * (1.0 - f * f) - r * 0.1 * f
			P.append(at + (out * cos(a) * rr * 0.85 + tg * sin(a) * rr) + up * y)
			C.append(_lin(Color("#5A4A62").lerp(Color("#C8B0D8"), f * 0.4), 1.0))
			U.append(Vector2(1.0, seed))
			U2.append(Vector2(float(j) / (cols - 1), 1.0 - f * 0.9))
	_pgrid(P, C, U, U2, rows, cols, false, up, 0)
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	for rI in 2:
		var f := 1.0 - float(rI) * 0.6
		for j in cols:
			var a := PI * (float(j) / (cols - 1)) - PI * 0.5
			var rr := r * f * (1.0 + 0.08 * sin(a * 5.0 + seed))
			P.append(at + (out * cos(a) * rr * 0.85 + tg * sin(a) * rr) - up * r * 0.1 * f)
			C.append(_lin(Color("#1A6A7A"), 1.0))
			U.append(Vector2(2.0, seed))
			U2.append(Vector2(float(j) / (cols - 1), f))
	_pgrid(P, C, U, U2, 2, cols, false, -up, 0)

## Slow glowing spores rising from the biggest clusters: billboard quads in the
## prop mesh, lifted and faded by the prop shader's vertex stage (no extra draw).
func _spores() -> void:
	var big: Array = []
	for pl in _pools:
		if float(pl[1]) >= 1.9:
			big.append(pl)
	var off: int = _pa.v.size()
	for pl in big:
		var c: Vector3 = pl[0]
		for k in 7:
			var p := c + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.2, 0.6), rng.randf_range(-0.5, 0.5))
			var ph := rng.randf()
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_pa.v.append(p)
				_pa.n.append(Vector3.UP)
				_pa.c.append(Color(CYAN.r, CYAN.g, CYAN.b, 1.0))
				_pa.u.append(Vector2(6.0, ph))
				_pa.u2.append(q)
			var b: int = off
			_pa.i.append_array(PackedInt32Array([b, b + 2, b + 1, b, b + 3, b + 2]))
			off += 4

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
	# round 6: proper leaf outlines with curled-up margins round a raised midrib,
	# flat-shaded so each half catches the light differently
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	if kind == 0:
		# pointed beech-like blade
		pts = [Vector3(0, 0.0, -0.5), Vector3(-0.11, 0.025, -0.33), Vector3(-0.19, 0.04, -0.1), Vector3(-0.18, 0.035, 0.14), Vector3(-0.09, 0.015, 0.36), Vector3(0, 0.0, 0.44),
			Vector3(0.09, 0.015, 0.36), Vector3(0.18, 0.035, 0.14), Vector3(0.19, 0.04, -0.1), Vector3(0.11, 0.025, -0.33)]
	else:
		# lobed oak leaf
		var n := 14
		for k in n:
			var t := float(k) / n
			var a := t * TAU
			var lobe := 1.0 if k % 2 == 0 else 0.62
			var y := cos(a) * 0.5
			var x := sin(a) * 0.3 * lobe * (1.0 - 0.35 * absf(cos(a)))
			pts.append(Vector3(x, 0.03 * absf(sin(a)) + 0.01, -y * (0.96 if k % 2 == 0 else 0.9)))
	var ctr := Vector3(0, 0.065, 0)
	for k in pts.size():
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[(k + 1) % pts.size()]
		# Godot's front faces wind clockwise seen from the front: keep them facing up
		var fn := (b - a).cross(ctr - a).normalized()
		var tri := [a, ctr, b]
		if fn.y < 0.0:
			fn = -fn
			tri = [a, b, ctr]
		for q in tri:
			st.set_normal(fn)
			st.add_vertex(q)
	return st.commit()

func _leaves() -> void:
	var cols := [Color("#7A3A16"), Color("#5E2614"), Color("#4A2E1C"), Color("#8A5A22"), Color("#2E1E16"), Color("#94602A"), Color("#3A2A2C")]
	for kind in 2:
		var xf := []
		var n := 900 if kind == 0 else 520
		var tries := 0
		while xf.size() < n and tries < n * 6:
			tries += 1
			var x := rng.randf_range(-11.0, 11.0)
			var z := rng.randf_range(-7.0, 4.8)
			var dz := absf(z - 0.2)
			var keep := 0.42
			if dz < 1.15 and absf(x) < 6.0:
				keep = 0.07
			elif dz < 2.4:
				# drifts piled up along both edges of the path
				keep = 1.0
			elif dz < 3.4:
				keep = 0.8 if z < 2.4 else 0.4
			if rng.randf() > keep:
				continue
			var s := rng.randf_range(0.1, 0.19)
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

# ---- sculpted props: one vertex-coloured mesh (see haunted_forest_prop.gdshader) ----
static var _fn: FastNoiseLite

func _prop_begin() -> void:
	_pa = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "u2": PackedVector2Array(), "i": PackedInt32Array()}
	if _fn == null:
		_fn = FastNoiseLite.new()
		_fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_fn.frequency = 1.0
		_fn.fractal_octaves = 2

func _nz(p: Vector3) -> float:
	return _fn.get_noise_3dv(p) * 0.5 + 0.5

static func _lin(c: Color, a := 1.0) -> Color:
	var l := c.srgb_to_linear()
	l.a = a
	return l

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
	m.set_shader_parameter("glow_a", CYAN)
	m.set_shader_parameter("gill_e", 3.5 if lite else 2.4)
	var cp := PackedVector4Array()
	for pl in _pools.slice(0, 10):
		var c: Vector3 = pl[0]
		cp.append(Vector4(c.x, c.y + 0.35, c.z, float(pl[1]) * 1.4))
	while cp.size() < 10:
		cp.append(Vector4(0, -100, 0, 0.001))
	m.set_shader_parameter("cl_pts", cp)
	m.set_shader_parameter("cl_count", mini(_pools.size(), 10))
	_stage(m, true)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.set_meta("keep", true)
	add_child(mi)

## A rows x cols vertex grid (row-major) into the prop mesh with smooth normals.
## hint: the side normals face (ZERO = away from the grid's centre).
## mode 2: moss over the tops, a damp dark foot, curvature cavity and the cyan
## glow from the nearest cluster (stones). mode 3: damp foot only (bark).
func _pgrid(P: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, U2: PackedVector2Array, rows: int, cols: int, wrap := false, hint := Vector3.ZERO, mode := 0) -> void:
	var ix := PackedInt32Array()
	var cn := cols if wrap else cols - 1
	for r in rows - 1:
		for j in cn:
			var a := r * cols + j
			var b := r * cols + (j + 1) % cols
			ix.append_array(PackedInt32Array([a, b, a + cols, b, b + cols, a + cols]))
	_padd(P, C, U, U2, ix, hint, mode)

## Any indexed triangle list into the prop mesh, with area-weighted smooth normals.
func _padd(P: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, U2: PackedVector2Array, ix: PackedInt32Array, hint := Vector3.ZERO, mode := 0) -> void:
	ix = ix.duplicate()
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
		# curvature: how far each vertex sits above its neighbours' average
		var acc := PackedVector3Array()
		acc.resize(P.size())
		var cnt := PackedFloat32Array()
		cnt.resize(P.size())
		for t in range(0, ix.size(), 3):
			for e in 3:
				var a := ix[t + e]
				var b := ix[t + (e + 1) % 3]
				acc[a] += P[b]
				cnt[a] += 1.0
				acc[b] += P[a]
				cnt[b] += 1.0
		var ext := 0.0
		for p in P:
			ext = maxf(ext, p.distance_to(ctr))
		for i in P.size():
			var p := P[i]
			var lap := (acc[i] / maxf(cnt[i], 1.0) - p).dot(N[i]) / maxf(ext, 0.05)
			var cav := clampf(1.0 - lap * 14.0, 0.4, 1.0)
			var edge := clampf(-lap * 22.0, 0.0, 1.0)
			var gy := ground_y(p.x, p.z)
			var col := Color(C[i].r, C[i].g, C[i].b).linear_to_srgb()
			# round 5: no baked top lightening or moss any more (the shader paints
			# moss per pixel with crisp edges); the convex edge goes to UV.y for
			# the shader's worn edge highlight
			var wet := 1.0 - smoothstep(gy + 0.02, gy + 0.3, p.y)
			col = col.darkened(0.5 * wet)
			C[i] = _lin(col, C[i].a * cav * lerpf(1.0, 0.65, wet))
			U[i] = Vector2(U[i].x, edge * (1.0 - wet))
			# cyan bounce on the side facing the nearest glowing cluster
			var g := 0.0
			for pl in _pools:
				var cp: Vector3 = pl[0] + Vector3(0, 0.4, 0)
				var dv := cp - p
				var dl := dv.length()
				g = maxf(g, clampf(N[i].dot(dv / maxf(dl, 0.01)), 0.0, 1.0) * (1.0 - smoothstep(0.4, float(pl[1]) * 1.7, dl)))
			U2[i] = Vector2(U2[i].x, g)
	elif mode == 3:
		for i in P.size():
			var p := P[i]
			var wet := 1.0 - smoothstep(ground_y(p.x, p.z) + 0.02, ground_y(p.x, p.z) + 0.25, p.y)
			C[i] = Color(C[i].r * (1.0 - 0.45 * wet), C[i].g * (1.0 - 0.45 * wet), C[i].b * (1.0 - 0.45 * wet), C[i].a * lerpf(1.0, 0.7, wet))
	var off: int = _pa.v.size()
	_pa.v.append_array(P)
	_pa.n.append_array(N)
	_pa.c.append_array(C)
	_pa.u.append_array(U)
	_pa.u2.append_array(U2)
	for k in ix:
		_pa.i.append(k + off)

# ---- left lane edge (round 7) -------------------------------------------------------
## The dark band left of the lane gets low dressing: a mossy hollow stump with
## roots flaring into the soil, low ferns and a few small glowing mushrooms.
## All of it goes into the one prop mesh (no new draws), on its own rng so the
## rest of the arena's layout stays put; nothing rises above knee height.
func _left_edge() -> void:
	var keep := rng
	rng = RandomNumberGenerator.new()
	rng.seed = 7071
	var sc := Vector3(-5.15, 0, -2.25)
	_hollow_stump(sc, 0.82)
	_crawl_root(sc + Vector3(0.2, 0, 0.15), Vector3(-4.35, 0, -1.35))
	for f in [[Vector3(-4.65, 0, -0.95), 0.75], [Vector3(-6.95, 0, -0.55), 0.95], [Vector3(-5.95, 0, -3.3), 0.9], [Vector3(-7.55, 0, -2.45), 0.85], [Vector3(-4.45, 0, -3.55), 0.7], [Vector3(-6.3, 0, 0.15), 0.65],
			[Vector3(-5.3, 0, -4.7), 0.95], [Vector3(-7.2, 0, -4.4), 1.0], [Vector3(-4.3, 0, -5.4), 0.8], [Vector3(-6.4, 0, -5.6), 0.85]]:
		_fern(f[0], f[1])
	# small glowing caps at the stump's foot and along the roots
	for m in [[Vector3(-4.72, 0, -2.0), 0.24], [Vector3(-4.9, 0, -1.76), 0.16], [Vector3(-5.66, 0, -1.88), 0.2], [Vector3(-5.85, 0, -4.95), 0.22], [Vector3(-5.6, 0, -5.15), 0.15]]:
		var p: Vector3 = m[0]
		p.y = ground_y(p.x, p.z)
		_shroom(p, m[1], rng.randi_range(1, 6))
	# a faint cyan pool on the soil round those caps (floor glow only: it sits
	# past the tenth pool, so it adds no moss or bark bounce)
	_pools.append([Vector3(-5.0, ground_y(-5.0, -1.75), -1.75), 0.95, CYAN * 0.8])
	_pools.append([Vector3(-5.75, ground_y(-5.75, -5.0), -5.0), 0.8, CYAN * 0.7])
	rng = keep

## A short, broken, hollow stump: flared root buttresses at the foot, bark with
## moss on the shaded side, a jagged pale rim and a dark hollow inside.
func _hollow_stump(at: Vector3, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	var sd := rng.randf() * 20.0
	var sides := 18
	var rows := 6
	var H := 0.62 * s
	var R := 0.34 * s
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var top := PackedFloat32Array()
	for j in sides + 1:
		var a := TAU * j / sides
		top.append(H * (1.0 + 0.32 * (_nz(Vector3(cos(a) * 1.8, sin(a) * 1.8, sd)) - 0.5) * 2.0 + 0.12 * sin(a * 3.0 + sd)))
	for rI in rows:
		var t := float(rI) / (rows - 1)
		for j in sides + 1:
			var a := TAU * j / sides
			var d := Vector3(cos(a), 0, sin(a))
			var flare := (1.0 - smoothstep(0.0, 0.45, t)) * (0.25 + 0.55 * maxf(0.0, sin(a * 5.0 + sd)))
			var ridge := sin(a * 13.0 + _nz(Vector3(a, t * 3.0, sd)) * 4.0)
			var rr := R * (1.0 + flare + 0.05 * ridge)
			var y := lerpf(-0.06, top[j], t)
			P.append(at + d * rr + Vector3(0, y, 0))
			var mz := smoothstep(0.1, 0.7, -sin(a) * 0.8 + (_nz(Vector3(a * 2.0, t * 4.0, sd + 3.0)) - 0.5) * 1.2) * smoothstep(0.1, 0.6, t)
			var col := Color("#86707C").lerp(Color("#BCA6B0"), clampf(0.5 + 0.5 * ridge, 0.0, 1.0) * 0.5)
			col = col.lerp(Color("#3A7650").lerp(Color("#5E9A58"), _nz(Vector3(a * 6.0, t * 8.0, sd))), mz * 0.85)
			C.append(_lin(col, clampf(0.65 + 0.35 * ridge, 0.0, 1.0)))
			U.append(Vector2(7.0, sd))
			U2.append(Vector2(float(j) / sides, y))
	_pgrid(P, C, U, U2, rows, sides + 1, false, Vector3.ZERO, 3)
	# the broken rim (pale end grain) and the hollow running down into the dark
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	for rI in 3:
		var f := float(rI) / 2.0
		for j in sides + 1:
			var a := TAU * j / sides
			var d := Vector3(cos(a), 0, sin(a))
			P.append(at + d * R * lerpf(1.0, 0.68, f) + Vector3(0, top[j] - f * 0.05 * s, 0))
			C.append(_lin(Color("#8A7062").lerp(Color("#B09482"), f), 1.0 - f * 0.2))
			U.append(Vector2(8.0, 0.0))
			U2.append(Vector2(f, 0.0))
	_pgrid(P, C, U, U2, 3, sides + 1, false, Vector3.UP, 0)
	P = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	for k in 4:
		var f := float(k) / 3.0
		for j in sides + 1:
			var a := TAU * j / sides
			var d := Vector3(cos(a), 0, sin(a))
			P.append(at + d * R * 0.68 * (1.0 - 0.15 * f) + Vector3(0, lerpf(top[j] - 0.05 * s, 0.02, f), 0))
			C.append(_lin(Color("#2A1E1E").lerp(Color("#050304"), f), 1.0))
			U.append(Vector2(8.0, 0.0))
			U2.append(Vector2(1.0 + f, 0.0))
	# normals face in, toward the hollow's axis
	_pgrid(P, C, U, U2, 4, sides + 1, false, Vector3.DOWN, 0)
	_fix_inward(P.size())

## Flip the last added grid so its faces look in toward its centre line (the
## stump hollow), whatever _padd guessed from its hint.
func _fix_inward(nv: int) -> void:
	var v0: int = _pa.v.size() - nv
	var ctr := Vector3.ZERO
	for i in range(v0, _pa.v.size()):
		ctr += _pa.v[i]
	ctr /= float(nv)
	var score := 0.0
	for i in range(v0, _pa.v.size()):
		var r: Vector3 = _pa.v[i] - ctr
		r.y = 0.0
		score += (_pa.n[i] as Vector3).dot(r)
	if score <= 0.0:
		return
	for i in range(v0, _pa.v.size()):
		_pa.n[i] = -(_pa.n[i] as Vector3)
	var i0: int = _pa.i.size() - 1
	while i0 >= 2 and _pa.i[i0] >= v0:
		var k: int = _pa.i[i0 - 1]
		_pa.i[i0 - 1] = _pa.i[i0]
		_pa.i[i0] = k
		i0 -= 3

## A low fern: seven arching fronds from one crown, each a tapering strip with
## serrated edges (alternate leaflet tips) and a raised midrib, top side
## only (the camera looks down on them). Prop id 9.
func _fern(at: Vector3, s: float) -> void:
	at.y = ground_y(at.x, at.z)
	var fronds := 7
	var spin := rng.randf() * TAU
	var seed := rng.randf() * 9.0
	var rows := 9
	for fI in fronds:
		var a := spin + TAU * fI / fronds + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var L := s * rng.randf_range(0.45, 0.65)
		var Hh := s * rng.randf_range(0.2, 0.3)
		var W := s * rng.randf_range(0.15, 0.19)
		var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
		var base := Color("#163A30")
		var tip := Color("#4A8A5C").lerp(Color("#5E8A3E"), rng.randf() * 0.5)
		for r in rows:
			var t := float(r) / (rows - 1)
			var sp := at + d * (L * t) + Vector3(0, Hh * sin(t * PI * 0.8) - Hh * 0.35 * t * t, 0)
			var w := W * sin(PI * pow(t, 0.75)) * (1.0 if r % 2 == 0 else 0.72)
			var col := _lin(base.lerp(tip, smoothstep(0.0, 0.8, t)), 1.0)
			var lift := Vector3(0, w * 0.35, 0)
			P.append(sp + side * w + d * w * 0.4 - lift)
			P.append(sp)
			P.append(sp - side * w + d * w * 0.4 - lift)
			for k in 3:
				C.append(col)
				U.append(Vector2(9.0, seed))
				U2.append(Vector2(float(k) - 1.0, t))
		# top side only: the camera always looks down on these low fronds
		_pgrid(P, C, U, U2, rows, 3, false, Vector3.UP, 0)

# ---- distant forest (round 6): pine rows receding into moonlit fog ------------------
# Three rows of jagged pines and a far ridge, back to front, with a fog bank
# between each pair of rows. All one transparent mesh drawn in that order, so
# each bank veils only what stands behind it. Colour and height fog are baked
# per vertex (COLOR.a is the bank's alpha); the shader adds the moonlit rim,
# the moon halo and slow wisps in the banks. UV.x: 0 pine, 1 fog bank; UV.y:
# rim strength.
var _fv: PackedVector3Array
var _fnrm: PackedVector3Array
var _fc: PackedColorArray
var _fu: PackedVector2Array
var _fu2: PackedVector2Array

## u2: the pine's trunk axis (x, z), so the shader shades the cone per pixel
## from the true radial direction (round 7: no facets at all).
func _ftri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color, u: Vector2, u2 := Vector2.ZERO) -> void:
	_fv.append_array(PackedVector3Array([a, b, c]))
	_fnrm.append_array(PackedVector3Array([na, nb, nc]))
	_fc.append_array(PackedColorArray([ca, cb, cc]))
	_fu.append_array(PackedVector2Array([u, u, u]))
	_fu2.append_array(PackedVector2Array([u2, u2, u2]))

## Colour of a pine at height y over its row's ground: darker inside the
## crown, lighter at the needle tips, sinking into the row's fog near the soil.
func _fcol(row: Dictionary, y: float, gy: float, shade: float) -> Color:
	var c: Color = (row.col as Color).lerp(row.tip, clampf(shade, 0.0, 1.0))
	if shade < 0.0:
		# the underside of a tier: shaded, but lit softly by the fog below it
		c = (row.col as Color).lerp(row.fog, 0.16).darkened(0.08)
	var low := 1.0 - smoothstep(gy - 0.2, gy + float(row.fog_h), y)
	var f := clampf(float(row.depth) + low * float(row.fog_low), 0.0, 1.0)
	return _lin(c.lerp(row.fog, f))

## Round 7: a soft layered pine silhouette. Four smooth tiers, each a gently
## scalloped skirt (no spiky alternate notches) with smooth normals, so the
## row reads as one flat-ish fill with a soft moonlit edge instead of a heap
## of lit facets. Colour barely changes over a tier: a touch lighter at the
## tip, sinking into the row's fog toward the soil.
func _fpine(row: Dictionary, at: Vector3, h: float) -> void:
	var gy := at.y
	var u := Vector2(0, row.rim)
	var tiers := 4
	var w := h * rng.randf_range(0.3, 0.37)
	var spin := rng.randf() * TAU
	var lean := Vector3(rng.randf_range(-0.03, 0.03), 0, 0) * h
	# the far rows are coarser (they are small on screen), the nearest finer
	var n := 12 if float(row.rim) > 0.9 else 8
	var ax := Vector2(at.x, at.z)
	for k in tiers:
		var t := float(k) / tiers
		var yb := gy + h * (0.12 + t * 0.66)
		var yt := gy + h * (0.44 + t * 0.56) if k < tiers - 1 else gy + h * 1.03
		var R := w * (1.0 - t * 0.66)
		var apex := at + Vector3(0, yt - gy, 0) + lean * (yt - gy) / h
		var rim := []
		var dirs := []
		var ph := rng.randf() * TAU
		for j in n:
			var a := spin + TAU * j / n
			# soft scallops: a slow lobe round the skirt and a gentle sag between
			# every other point
			var rr := R * (0.94 + 0.06 * sin(a * 3.0 + ph))
			var droop := R * (0.07 if j % 2 == 0 else 0.0)
			var d := Vector3(cos(a), 0, sin(a))
			dirs.append(d)
			rim.append(at + d * rr + Vector3(0, yb - gy - droop, 0) + lean * (yb - gy) / h)
		var slope := R / maxf(yt - yb, 0.1)
		var ca := _fcol(row, apex.y, gy, 0.5)
		for j in n:
			var j1 := (j + 1) % n
			var p0: Vector3 = rim[j]
			var p1: Vector3 = rim[j1]
			var d0: Vector3 = dirs[j]
			var d1: Vector3 = dirs[j1]
			var n0 := (d0 + Vector3(0, slope, 0)).normalized()
			var n1 := (d1 + Vector3(0, slope, 0)).normalized()
			# the skirt (the far material draws both sides, so from below its
			# inside closes the tier: no separate underside); the apex
			# takes the face's own mid normal, so shading rolls smoothly round
			# the cone instead of fanning out from a lit tip
			var na := (n0 + n1).normalized()
			_ftri(apex, p1, p0, na, n1, n0, ca, _fcol(row, p1.y, gy, 0.3), _fcol(row, p0.y, gy, 0.3), u, ax)

## A vertical fog bank: dense at the soil, thinning to nothing at the top.
func _fbank(z: float, top: float, col: Color, alpha: float) -> void:
	var lc := _lin(col)
	var u := Vector2(1, 0)
	var xs := 30
	var ys := [-1.0, 1.2, 2.6, top]
	var al := [alpha, alpha, alpha * 0.55, 0.0]
	for i in xs:
		var x0 := -70.0 + 140.0 * i / xs
		var x1 := -70.0 + 140.0 * (i + 1) / xs
		var g0 := ground_y(x0, z)
		var g1 := ground_y(x1, z)
		for r in ys.size() - 1:
			var a := Vector3(x0, g0 + ys[r], z)
			var b := Vector3(x1, g1 + ys[r], z)
			var c := Vector3(x0, g0 + ys[r + 1], z)
			var d := Vector3(x1, g1 + ys[r + 1], z)
			var ca := Color(lc.r, lc.g, lc.b, al[r])
			var cc := Color(lc.r, lc.g, lc.b, al[r + 1])
			_ftri(a, c, b, Vector3.BACK, Vector3.BACK, Vector3.BACK, ca, cc, ca, u)
			_ftri(b, c, d, Vector3.BACK, Vector3.BACK, Vector3.BACK, ca, cc, cc, u)

func _far_forest() -> void:
	_fv = PackedVector3Array()
	_fnrm = PackedVector3Array()
	_fc = PackedColorArray()
	_fu = PackedVector2Array()
	_fu2 = PackedVector2Array()
	# round 7: each row is a flatter fill, a clearer step lighter and bluer
	# than the one in front, with a taller, gentler fog gradient at its foot
	var rows := [
		{"z": -33.5, "x": 36.0, "dx": 1.75, "h": Vector2(5.6, 8.2), "col": Color("#2E3E80"), "tip": Color("#36488C"), "fog": Color("#4A5EAC"), "depth": 0.26, "fog_low": 0.85, "fog_h": 4.2, "rim": 0.45},
		{"z": -26.5, "x": 29.0, "dx": 1.85, "h": Vector2(5.0, 7.2), "col": Color("#1E2A64"), "tip": Color("#263472"), "fog": Color("#3A4C9C"), "depth": 0.12, "fog_low": 0.8, "fog_h": 3.4, "rim": 0.75},
		{"z": -20.0, "x": 23.0, "dx": 1.95, "h": Vector2(4.5, 6.8), "col": Color("#0F173E"), "tip": Color("#16204C"), "fog": Color("#2C3B86"), "depth": 0.02, "fog_low": 0.72, "fog_h": 2.6, "rim": 1.0},
	]
	var banks := [[-29.8, 5.2, Color("#3C4E96"), 0.62], [-23.2, 4.4, Color("#2C3D86"), 0.52], [-17.8, 2.8, Color("#1E2C6A"), 0.3]]
	# far ridge: a ragged wall of tree tops right at the horizon haze
	var rz := -41.0
	var ridge := {"col": Color("#33458E"), "tip": Color("#3C509C"), "fog": Color("#5064B2"), "depth": 0.0, "fog_low": 0.9, "fog_h": 3.5}
	var segs := 140
	for i in segs:
		var x0 := -75.0 + 150.0 * i / segs
		var x1 := -75.0 + 150.0 * (i + 1) / segs
		var t0 := 5.0 + 1.6 * sin(x0 * 0.06 + 1.3) + 1.1 * absf(sin(x0 * 0.83 + 0.4)) + 0.5 * sin(x0 * 2.1)
		var t1 := 5.0 + 1.6 * sin(x1 * 0.06 + 1.3) + 1.1 * absf(sin(x1 * 0.83 + 0.4)) + 0.5 * sin(x1 * 2.1)
		var g0 := ground_y(x0, rz)
		var g1 := ground_y(x1, rz)
		var a := Vector3(x0, g0 - 2.0, rz)
		var b := Vector3(x1, g1 - 2.0, rz)
		var c := Vector3(x0, g0 + t0, rz)
		var d := Vector3(x1, g1 + t1, rz)
		var u := Vector2(0, 0.25)
		_ftri(a, c, b, Vector3.BACK, Vector3.UP, Vector3.BACK, _fcol(ridge, a.y, g0, 0.0), _fcol(ridge, c.y, g0, 1.0), _fcol(ridge, b.y, g1, 0.0), u)
		_ftri(b, c, d, Vector3.BACK, Vector3.UP, Vector3.UP, _fcol(ridge, b.y, g1, 0.0), _fcol(ridge, c.y, g0, 1.0), _fcol(ridge, d.y, g1, 1.0), u)
	# a fog bank between the ridge and the back row too
	_fbank(-37.5, 5.6, Color("#4658A4"), 0.6)
	for ri in rows.size():
		var row: Dictionary = rows[ri]
		var list := []
		var x := -float(row.x)
		while x < float(row.x):
			var px := x + rng.randf_range(-0.5, 0.5)
			x += float(row.dx) * rng.randf_range(0.7, 1.25)
			# keep a gap behind the hero oak's crown on the nearest row
			if ri == 2 and absf(px - 0.9) < 2.2:
				continue
			var pz: float = row.z + rng.randf_range(-1.6, 1.6)
			list.append(Vector3(px, ground_y(px, pz) - 0.15, pz))
		list.sort_custom(func(p, q): return p.z < q.z)
		for p in list:
			var hv: Vector2 = row.h
			_fpine(row, p, rng.randf_range(hv.x, hv.y))
		# then the bank in front of this row, before the next row is drawn
		var b: Array = banks[ri]
		_fbank(b[0], b[1], b[2], b[3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _fv
	arr[Mesh.ARRAY_NORMAL] = _fnrm
	arr[Mesh.ARRAY_COLOR] = _fc
	arr[Mesh.ARRAY_TEX_UV] = _fu
	arr[Mesh.ARRAY_TEX_UV2] = _fu2
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = FAR
	m.set_shader_parameter("noise_tex", noise_tex)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	mi.set_meta("no_contact", true)
	add_child(mi)
