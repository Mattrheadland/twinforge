# Bog Shack: a mossy island in a misty swamp at golden dusk. Black bog pools
# with lily pads and duckweed, wet mud along a trampled lane, buttressed
# cypress trees dripping Spanish moss, a tin-roofed shack on stilts with a
# porch, a half-sunk rowboat and cypress knees up front, fireflies and mist.
# Art pass (Nov 29): real bog water, sculpted cypress, dressed shack, warm/cool light.
# Round 3: glossy pools that mirror the dusk sky and treeline, ripple rings and
# reflected fireflies, soft wet-mud banks; moss kept out of the HUD band at the
# top of the frame (it hangs from low side branches instead); a weathered,
# cluttered shack with algae lines, moss clumps, patches and porch junk.
# Round 7: the lane is wet bog mud (sky-glow puddles, moss cushions, damp
# hollows, a dark wet bank at the edges, patchy marsh grass, half-buried
# roots, stepping stones and old boards), calmer in the middle; the sunken
# rowboat reads: cream gunwale with a wet sheen, teal top strakes over an
# algae waterline, ribs standing out of the bilge.
extends ArenaKit

const POOL_SHADER := preload("res://shaders/arenas/bog_shack_pool.gdshader")
const MOSS_SHADER := preload("res://shaders/arenas/bog_shack_moss.gdshader")
const BARK_SHADER := preload("res://shaders/arenas/bog_shack_bark.gdshader")
const GROUND_SHADER := preload("res://shaders/arenas/bog_shack_ground.gdshader")

# pools: centre x, z, radius x, radius z (off the lane, never under the fighters)
const POOLS := [[-6.6, -3.1, 2.7, 1.4], [5.6, -4.3, 2.5, 1.3], [-1.2, -4.9, 1.9, 0.85], [-2.4, 3.65, 1.55, 0.85], [2.55, 3.75, 1.7, 0.9], [-10.0, 0.6, 1.6, 1.4]]

var _moss_st: SurfaceTool
var _lrng := RandomNumberGenerator.new()   # round 7: lane dressing (keeps the main rng sequence)

func theme() -> Dictionary:
	return {
		"shafts": {"count": 5, "col": Color(1.0, 0.8, 0.5), "alpha": 0.13, "x": Vector2(-10.0, 8.0), "z": Vector2(-10.0, -3.5), "w": Vector2(0.7, 1.8), "len": 18.0},
		"fog_amt": 0.8, "fog_begin": 12.0, "fog_end": 44.0,
		"grime_col": Color(0.14, 0.17, 0.1),
		"grime": 0.95,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(5.5, 15.0), "dark": 0.55, "tint": Color(0.62, 0.8, 0.78)},
		"contrast": 1.12, "sat": 1.1,
		"sky": {"zenith": Color("#25465A"), "horizon": Color("#F2B070"), "below": Color("#4A5A52"), "sun_dir": Vector3(-0.35, 0.1, -0.93),
			"sun_col": Color(1.0, 0.72, 0.38), "halo": 0.9, "clouds": 0.45, "cloud_col": Color("#F0B888"), "cloud_shade": Color("#4E6A70")},
		"amb": Color("#5E8E86"), "amb_e": 0.34,
		"sun": Color(1.0, 0.74, 0.42), "sun_e": 1.6, "sun_rot": Vector3(-16, -48, 0),
		"fill": Color("#5FB0A8"), "fill_e": 0.34,
		"rim": Color(1.0, 0.7, 0.38), "rim_e": 2.4,
		"exposure": 1.0, "glow_th": 0.95, "glow": 0.5,
		"fog": Color("#8AA296"), "fog_d": 0.028, "fog_h": 0.3, "fog_hd": 0.4,
		"ground": {"dust": Color("#3A3424"), "shore_wet": 1.0, "puddles": 0.7, "wear": 0.55, "pattern": 0, "hill": 0.6,
			"c1": Color("#38522A"), "c2": Color("#52692C"), "c3": Color("#3A2C1E"), "c4": Color("#6E7034"),
			"lane_col": Color("#4A3826"), "lane_amt": 0.72, "breakup": 0.65,
			"island": Vector2(10.5, 5.6), "island_c": Vector2(0.0, -0.8), "island_sink": 1.6, "glow_col": Color(1.0, 0.75, 0.35)},
		"water": {"deep": Color("#142A24"), "shallow": Color("#2A4432"), "sky": Color("#D8A878"), "y": -0.3, "foam": 0.2, "murk": 0.55, "ripple": 0.45, "speed": 0.5},
		"motes": [{"amount": 70, "col": Color(0.85, 1.0, 0.4), "energy": 5.0, "size": 0.06, "box": Vector3(12, 2.0, 7), "pos": Vector3(0, 1.8, -3)}],
		"mist": {"col": Color(0.8, 0.88, 0.84), "alpha": 0.1, "amount": 50, "y": 0.0},
	}

## Round 7: the kit floor with the bog ground swapped in (same lift and island
## sink, so ground_y still matches).
## Round 8: the floor has real form. A firm fight path (y = 0 where the
## fighters stand) with ragged edges, lower boggy margins either side that
## dip toward the pools, and each pool sunk into a hollow below soft earth
## banks (water table at POOL_WY). The same shape is in the ground shader's
## vertex lift and in ground_y() below. The kit plane is swapped for a graded
## grid: fine cells over the lane and pools (so the banks hold their shape),
## coarse ones far off, for about the same triangle count.
func _ground() -> void:
	super._ground()
	ground_mat.shader = GROUND_SHADER
	ground_mat.set_shader_parameter("noise_tex", noise_tex)
	for k in T.ground:
		ground_mat.set_shader_parameter(k, T.ground[k])
	var sk: Dictionary = T.get("sky", {})
	ground_mat.set_shader_parameter("sky_zen", sk.get("zenith", Color("#25465A")))
	ground_mat.set_shader_parameter("sky_hor", sk.get("horizon", Color("#F2B070")))
	ground_mat.set_shader_parameter("mist", T.get("fog", Color("#8AA296")))
	ground_mat.set_shader_parameter("sun_dir", sk.get("sun_dir", Vector3(-0.35, 0.1, -0.93)))
	var pv := PackedVector4Array()
	for pl in POOLS:
		pv.append(Vector4(pl[0], pl[1], pl[2], pl[3]))
	ground_mat.set_shader_parameter("pools", pv)
	ground_mat.set_shader_parameter("pool_n", POOLS.size())
	ground_mat.set_shader_parameter("pool_wy", POOL_WY)
	_stage(ground_mat)
	for c in get_children():
		if c is MeshInstance3D and c.material_override == ground_mat:
			c.mesh = _graded_floor(c.position)
			break

## Cell edges along one axis: [from, to, cell size] spans, in order.
func _axis(spans: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for sp in spans:
		var a: float = sp[0]
		var b: float = sp[1]
		var n := maxi(1, int(round((b - a) / float(sp[2]))))
		for k in n:
			out.append(a + (b - a) * k / n)
	out.append(spans[spans.size() - 1][1])
	return out

func _graded_floor(origin: Vector3) -> ArrayMesh:
	var xs := _axis([[-40.0, -12.5, 2.4], [-12.5, -7.0, 0.36], [-7.0, 7.0, 0.2], [7.0, 12.5, 0.36], [12.5, 40.0, 2.4]])
	var zs := _axis([[-42.0, -12.0, 2.0], [-12.0, -6.4, 0.45], [-6.4, 4.7, 0.2], [4.7, 8.0, 0.5], [8.0, 18.0, 2.5]])
	var V := PackedVector3Array(); var N := PackedVector3Array(); var I := PackedInt32Array()
	for z in zs:
		for x in xs:
			V.append(Vector3(x, 0.0, z) - origin)
			N.append(Vector3.UP)
	var w := xs.size()
	for j in zs.size() - 1:
		for i in w - 1:
			var a := j * w + i
			I.append_array(PackedInt32Array([a, a + 1, a + w, a + 1, a + w + 1, a + w]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_INDEX] = I
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.custom_aabb = AABB(Vector3(-40, -3, -42) - origin, Vector3(80, 6, 60))
	return am

## Water table of the bog pools (just above the open water plane at -0.3, so
## that never shows through the island).
const POOL_WY := -0.27

## Pool radial coordinate at x,z: 0 centre, 1 waterline (same wobble as the
## pool meshes), the nearest pool wins. Mirrored in bog_shack_ground.
func _pool_e(x: float, z: float) -> float:
	var pe := 9.0
	for i in POOLS.size():
		var pl: Array = POOLS[i]
		var dx: float = (x - pl[0]) / pl[2]
		var dz: float = (z - pl[1]) / pl[3]
		var l := sqrt(dx * dx + dz * dz)
		if l > 3.0:
			continue
		var a := atan2(dz, dx)
		var r := 1.0 + 0.12 * sin(3.0 * a + i * 1.7) + 0.07 * sin(5.0 * a + i * 2.9 + 1.0) + 0.04 * sin(9.0 * a + i * 0.6 + 2.0)
		pe = minf(pe, l / r)
	return pe

## 0 on the firm fight path, 1 down in the boggy margins. The path edges are
## ragged and differ front and back; it is always at least 0.94 m wide either
## side of the fighters' line.
func _bog_m(x: float, z: float) -> float:
	var lz := z - 0.2
	var w := 1.25 + 0.2 * sin(x * 0.47 + 0.6) + 0.09 * sin(x * 1.31 + 2.1) if lz < 0.0 else 1.2 + 0.18 * sin(x * 0.53 + 2.4) + 0.08 * sin(x * 1.17 + 0.3)
	return smoothstep(w, w + 0.85, absf(lz))

func _bog_lift(x: float, z: float, y: float) -> float:
	var m := _bog_m(x, z)
	y += m * (-0.11 + 0.03 * sin(x * 0.9 + z * 1.3) * sin(z * 0.7 - x * 0.4))
	var pe := _pool_e(x, z)
	y -= 0.04 * (1.0 - smoothstep(1.4, 2.4, pe))
	y += 0.035 * exp(-pow((pe - 1.36) / 0.17, 2.0))
	var wt := 1.0 - smoothstep(0.97, 1.3, pe)
	return lerpf(y, minf(y, POOL_WY), wt)

func ground_y(x: float, z: float) -> float:
	return _bog_lift(x, z, super.ground_y(x, z))

func dress() -> void:
	_krng.seed = 4242
	_lrng.seed = 7171
	_moss_st = SurfaceTool.new()
	_moss_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pools()
	# round 4: the shack sits lower, further back and a little left, so its
	# roof and stovepipe stay under the HUD name in the top band
	_shack(Vector3(6.0, -0.9, -10.8))
	for p in [[-8.6, -6.6, 1.3], [-12.5, -3.0, 1.15], [11.6, -3.6, 1.05], [-4.0, -12.0, 1.2], [2.0, -16.0, 1.3], [-14.0, -12.0, 1.4], [14.0, -13.0, 1.2], [9.4, -7.4, 0.9]]:
		_cypress(Vector3(p[0], -0.1, p[1]), p[2])
	_log(Vector3(-7.4, ground_y(-7.4, -5.4) - 0.05, -5.4), 0.25)
	# reeds and cattails round the island rim and in the pool shallows
	for i in 34:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * 10.0, -0.1, sin(a) * 5.4 - 0.8)
		if p.z > 2.5:
			continue
		_reeds(p, rng.randf_range(0.8, 1.3))
	for pl in POOLS:
		for k in 3:
			var a := rng.randf() * TAU
			var p := Vector3(pl[0] + cos(a) * pl[2] * 0.95, 0, pl[1] + sin(a) * pl[3] * 0.95)
			if absf(p.z - 0.1) < 2.0 and absf(p.x) < 5.5:
				continue
			if p.z > 2.6 and absf(p.x) < 3.4:
				continue
			if _near_walk(p.x, p.z, 0.8):
				rng.randf()
				for _b in 30:
					rng.randf()
				continue
			_reeds(Vector3(p.x, ground_y(p.x, p.z), p.z), rng.randf_range(0.6, 1.0))
	for i in 18:
		var p := Vector3(rng.randf_range(-16, 16), -0.27, rng.randf_range(-16, -6))
		if abs(p.x) < 9.0 and p.z > -9.0:
			continue
		_lily(p, rng.randf_range(0.4, 0.8), i % 3 == 0)
	_post_lantern(Vector3(-4.3, ground_y(-4.3, -2.5) - 0.06, -2.5))
	for i in 7:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(6.0, 8.5), 0, sin(a) * 3.2 - 2.5)
		if _in_pool(p.x, p.z, 1.15) or (absf(p.z - 0.1) < 2.0 and absf(p.x) < 5.8):
			continue
		rock(Vector3(p.x, ground_y(p.x, p.z), p.z), rng.randf_range(0.3, 0.65), Color("#4E504A"), Color("#6E7E50"))
	for i in 14:
		var p := Vector3(rng.randf_range(-8.5, 8.5), 0, rng.randf_range(-4.5, 2.5))
		if abs(p.x) < 4.8 or _in_pool(p.x, p.z, 1.2) or _near_walk(p.x, p.z, 0.9):
			continue
		p.y = ground_y(p.x, p.z)
		_toadstool(p, rng.randf_range(0.5, 0.9))
	# foreground framing: cypress knees front-left, a half-sunk rowboat front-right
	_knees(Vector3(-2.85, 0, 3.25), 0.9, 5, 7)
	_knees(Vector3(-3.75, 0, 3.0), 0.55, 3, 0)
	_knees(Vector3(-5.6, 0, -1.9), 0.7)
	_rowboat(Vector3(2.9, 0.0, 3.55), 0.35)
	_frog(Vector3(-5.6, 0, -2.6))
	# cypress knees poking out of the bog pools and the open water
	for pl in [[-6.6, -3.1, 2.7, 1.4], [5.6, -4.3, 2.5, 1.3], [-10.0, 0.6, 1.6, 1.4], [2.55, 3.75, 1.7, 0.9]]:
		for k in 2:
			var a := rng.randf() * TAU
			var rr := rng.randf_range(0.35, 0.8)
			var p := Vector3(pl[0] + cos(a) * pl[2] * rr, 0, pl[1] + sin(a) * pl[3] * rr)
			if absf(p.z - 0.1) < 2.2 and absf(p.x) < 5.5:
				continue
			if _near_walk(p.x, p.z, 0.9) or Vector2(p.x - 2.9, (p.z - 3.55) * 1.8).length() < 1.75:
				rng.randf()
				for _b in 18:
					rng.randf()
				continue
			_knees(Vector3(p.x, -0.3, p.z), rng.randf_range(0.55, 0.8), 3)
	for i in 5:
		var p := Vector3(rng.randf_range(-15, 15), -0.3, rng.randf_range(-15, -8))
		if absf(p.x) < 8.0 and p.z > -10.0:
			continue
		_knees(p, rng.randf_range(0.7, 1.0), 3)
	# far treeline: misty cypress silhouettes in three ranges
	_misty_trees()
	var pool_skip := func(x, z): return _in_pool(x, z, 1.3)
	# tall marsh grass off the lane, ankle-high stubble in it so feet always read
	grass({"count": 1500, "rect": Rect2(-14, -12, 28, 16), "root": Color("#22301A"), "tip": Color("#7E8A3E"), "smin": 0.9, "smax": 1.7, "wind": 0.6,
		"skip": func(x, z): return (z > -5.6 and absf(x) < 8.5) or z > 2.0 or _in_pool(x, z, 1.3)})
	grass({"count": 420, "rect": Rect2(-9, 2.0, 18, 4), "root": Color("#1A2412"), "tip": Color("#4E5E2A"), "smin": 0.5, "smax": 0.95, "wind": 0.5,
		"skip": func(x, z): return z < 2.4 or _pool_e(x, z) < 1.3})
	# round 7: the ankle-high marsh grass grows in clumps and patches with
	# open mud between them, thinner in the fighters' band than at the edges
	# round 8: no tufts on the firm path itself; sedge lines the shoulders
	# where it drops away and grows in big clumps down in the margins
	grass({"count": 1050, "rect": Rect2(-9, -5.8, 18, 8.1), "root": Color("#2A2E18"), "tip": Color("#727A36"), "smin": 0.3, "smax": 0.6, "wind": 0.3,
		"skip": func(x, z):
			if _pool_e(x, z) < 1.25 or _near_walk(x, z, 0.6):
				return true
			var m := _bog_m(x, z)
			if m < 0.08:
				return true
			var pn := sin(x * 0.8 + cos(z * 0.7) * 2.0) * 0.6 + sin(z * 1.3 - x * 0.5 + 1.3) * 0.4
			var sh := smoothstep(0.08, 0.3, m) * (1.0 - smoothstep(0.5, 0.8, m))
			return pn < lerpf(0.35, -0.3, sh) + (0.0 if m > 0.5 else 0.3)})
	_lane_bog()
	litter({"count": 26, "rect": Rect2(-10, -5.5, 20, 9), "kinds": ["leaf", "pebble", "leaf"], "cols": [Color("#5A4A2A"), Color("#6A6A34"), Color("#3A4A2A")], "skip": func(x, z): return (absf(z - 0.1) < 1.3 and absf(x) < 4.2) or _in_pool(x, z, 1.25) or _near_walk(x, z, 0.6)})
	_boardwalk()
	_bank_roots()
	_flush_moss()
	_flush_bark()

## Plain 12-triangle box for boards far from the camera, where a bevel
## would never show (the kit box is 192 triangles).
func _pb(pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _place(bm, m, pos, rot, Vector3.ONE, shadow)

func _in_pool(x: float, z: float, grow := 1.0) -> bool:
	for pl in POOLS:
		if pow((x - pl[0]) / (pl[2] * grow), 2) + pow((z - pl[1]) / (pl[3] * grow), 2) < 1.0:
			return true
	return false

# ---- round 8: boardwalk and bank roots -------------------------------------------
## The boardwalk's centre line: from the back margin behind the fighters,
## across the right-hand pool on posts, out to the shack's porch steps.
const WALK := [Vector3(-0.3, 0, -2.75), Vector3(2.6, 0, -3.6), Vector3(6.0, 0, -4.9), Vector3(6.85, 0, -6.72)]

func _near_walk(x: float, z: float, d: float) -> bool:
	var q := Vector2(x, z)
	for i in WALK.size() - 1:
		var a := Vector2(WALK[i].x, WALK[i].z)
		var b := Vector2(WALK[i + 1].x, WALK[i + 1].z)
		var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if q.distance_to(a.lerp(b, t)) < d:
			return true
	return false

## One flat-shaded box into the bark mesh. Basis columns: x = along the
## grain, y = up, z = across. COLOR = (tone, mossy, 0.1 plank flag, 1).
func _bk_box(ctr: Vector3, b: Basis, size: Vector3, tone: float, mossy: float) -> void:
	var X := b.x.normalized() * size.x * 0.5
	var Y := b.y.normalized() * size.y * 0.5
	var Z := b.z.normalized() * size.z * 0.5
	var faces := [[X, Y, Z, size.y, size.z], [-X, Y, -Z, size.y, size.z], [Y, Z, X, size.z, size.x], [-Y, Z, -X, size.z, size.x], [Z, X, Y, size.x, size.y], [-Z, X, -Y, size.x, size.y]]
	var col := Color(tone, mossy, 0.1, 1.0)
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c := ctr + n
		var q := [c - u - v, c + u - v, c + u + v, c - u + v]
		var su := [0.0, 1.0, 1.0, 0.0]
		var sv := [0.0, 0.0, 1.0, 1.0]
		var lu: float = f[3]
		var lv: float = f[4]
		var v_grain := absf(v.normalized().dot(b.x.normalized())) > 0.99
		var off: int = _bk.v.size()
		var nn := n.normalized()
		for k in 4:
			_bk.v.append(q[k])
			_bk.n.append(nn)
			_bk.c.append(col)
			_bk.u.append(Vector2(sv[k] * lv, su[k] * lu) if v_grain else Vector2(su[k] * lu, sv[k] * lv))
		var tri := [0, 1, 2, 0, 2, 3]
		if ((q[2] - q[0]).cross(q[1] - q[0])).dot(nn) < 0.0:
			tri = [0, 2, 1, 0, 3, 2]
		for k in tri:
			_bk.i.append(off + k)

## Round 8: a short, old plank boardwalk. Loose boards on two stringers over
## pairs of posts; a few boards missing, some tilted or snapped short, moss
## on the boards and slime at the waterline (bark mesh plank pass: no draw).
func _boardwalk() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8181
	var seg_len := []
	var total := 0.0
	for i in WALK.size() - 1:
		var l: float = (WALK[i + 1] - WALK[i]).length()
		seg_len.append(l)
		total += l
	var g0 := ground_y(WALK[0].x, WALK[0].z) + 0.12
	var at := func(s: float) -> Array:
		var acc := 0.0
		for i in seg_len.size():
			if s <= acc + seg_len[i] or i == seg_len.size() - 1:
				var t := clampf((s - acc) / seg_len[i], 0.0, 1.0)
				var p: Vector3 = (WALK[i] as Vector3).lerp(WALK[i + 1], t)
				var d: Vector3 = ((WALK[i + 1] as Vector3) - WALK[i]).normalized()
				# round the corners
				if t < 0.18 and i > 0:
					d = d.lerp(((WALK[i] as Vector3) - WALK[i - 1]).normalized(), 0.5 * (1.0 - t / 0.18)).normalized()
				elif t > 0.82 and i < seg_len.size() - 1:
					d = d.lerp(((WALK[i + 2] as Vector3) - WALK[i + 1]).normalized(), 0.5 * (t - 0.82) / 0.18).normalized()
				var y := maxf(lerpf(g0, 0.15, smoothstep(0.0, 0.3, s / total)), ground_y(p.x, p.z) + 0.1)
				return [Vector3(p.x, y, p.z), d]
			acc += seg_len[i]
		return [WALK[0], Vector3.RIGHT]
	# boards
	var missing := [4, 12, 13, 21, 27]
	var tilted := {2: 0.16, 9: -0.12, 17: 0.2, 24: -0.15}
	var broken := {7: 1.0, 19: -1.0}
	var k := 0
	var s := 0.14
	while s < total - 0.08:
		var a: Array = at.call(s)
		var p: Vector3 = a[0]
		var d: Vector3 = a[1]
		var tone := r.randf()
		var mossy := r.randf()
		var yaw := r.randf_range(-0.06, 0.06)
		var off := r.randf_range(-0.05, 0.05)
		var ln := 1.0 + r.randf_range(-0.06, 0.08)
		if not missing.has(k):
			var dd := d.rotated(Vector3.UP, yaw)
			var side := Vector3(-dd.z, 0, dd.x)
			var b := Basis(side, Vector3.UP, dd)
			var ctr := p + side * off
			if broken.has(k):
				ln = 0.52
				ctr += side * 0.24 * float(broken[k])
			if tilted.has(k):
				b = Basis(dd, float(tilted[k])) * b
				ctr.y -= 0.035
			_bk_box(ctr, b, Vector3(ln, 0.05, 0.22), tone, mossy)
		k += 1
		s += 0.27 + r.randf_range(-0.015, 0.02)
	# stringers under the boards, one pair per stretch
	for i in WALK.size() - 1:
		var s0 := 0.0
		for j in i:
			s0 += seg_len[j]
		var a0: Array = at.call(s0 + 0.02)
		var a1: Array = at.call(s0 + seg_len[i] - 0.02)
		var d: Vector3 = ((WALK[i + 1] as Vector3) - WALK[i]).normalized()
		var side := Vector3(-d.z, 0, d.x)
		for e in [-0.36, 0.36]:
			var p0: Vector3 = a0[0] + side * e + Vector3(0, -0.075, 0)
			var p1: Vector3 = a1[0] + side * e + Vector3(0, -0.075, 0)
			var ax := (p1 - p0).normalized()
			_bk_box((p0 + p1) * 0.5, Basis(ax, side.cross(ax).normalized(), side), Vector3((p1 - p0).length() + 0.2, 0.09, 0.1), r.randf(), r.randf() * 0.5)
	# posts in pairs, sunk into the mud or standing in the water
	var ps := 0.1
	while ps < total:
		var a: Array = at.call(ps)
		var p: Vector3 = a[0]
		var d: Vector3 = a[1]
		var side := Vector3(-d.z, 0, d.x)
		for e in [-0.47, 0.47]:
			var q: Vector3 = p + side * float(e)
			var gy := ground_y(q.x, q.z)
			var bot := gy - 0.2 if gy > POOL_WY + 0.02 else -0.95
			var top := p.y + 0.03
			if r.randf() < 0.35:
				top += r.randf_range(0.2, 0.45)
			var lean := Vector3(r.randf_range(-0.07, 0.07), 0, r.randf_range(-0.07, 0.07))
			var up := (Vector3.UP + lean).normalized()
			var sd := up.cross(d).normalized()
			_bk_box(Vector3(q.x, (bot + top) * 0.5, q.z), Basis(up, sd, up.cross(sd)), Vector3(top - bot, 0.11, 0.11), r.randf(), r.randf())
		ps += 1.45 + r.randf_range(-0.15, 0.15)

## Round 8: exposed roots on the pool banks that face the camera. Some climb
## out of the margin, arch over the bank lip and dive into the water; others
## run along the eroded bank face, half dug out. Bark mesh, no draw.
func _bank_roots() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5353
	for i in 5:
		var pl: Array = POOLS[i]
		var pr := func(a: float, e: float) -> Vector3:
			var rr := 1.0 + 0.12 * sin(3.0 * a + i * 1.7) + 0.07 * sin(5.0 * a + i * 2.9 + 1.0) + 0.04 * sin(9.0 * a + i * 0.6 + 2.0)
			var x: float = pl[0] + cos(a) * pl[2] * rr * e
			var z: float = pl[1] + sin(a) * pl[3] * rr * e
			return Vector3(x, ground_y(x, z), z)
		var n := 4 if pl[3] < 1.0 else 5
		for k in n:
			var a0 := -PI + (k + r.randf_range(0.25, 0.75)) * PI / n
			var c0: Vector3 = pr.call(a0, 1.0)
			if _near_walk(c0.x, c0.z, 0.9) or (absf(c0.z - 0.2) < 1.3 and absf(c0.x) < 4.5):
				continue
			var r0 := r.randf_range(0.05, 0.085)
			var pts := []
			var rad := []
			if k % 2 == 0:
				# over the lip and down into the water
				var drift := r.randf_range(-0.25, 0.25)
				for j in 11:
					var t := float(j) / 10.0
					var e := lerpf(1.85, 0.78, t)
					var q: Vector3 = pr.call(a0 + drift * t + 0.05 * sin(t * 7.0 + k), e)
					var rr := r0 * lerpf(1.0, 0.45, t)
					var y := q.y + rr * lerpf(-0.3, 0.55, smoothstep(0.0, 0.45, t))
					if e < 1.02:
						y = minf(y, POOL_WY + 0.04 - (1.02 - e) * 0.5)
					pts.append(Vector3(q.x, y, q.z))
					rad.append(rr)
			else:
				# along the eroded face, half dug out
				var span := r.randf_range(0.35, 0.6) * (1.0 if r.randf() < 0.5 else -1.0)
				for j in 9:
					var t := float(j) / 8.0
					var e := 1.12 + 0.05 * sin(t * 5.0 + k) + 0.25 * pow(absf(t - 0.5) * 2.0, 2.0)
					var q: Vector3 = pr.call(a0 + span * (t - 0.5), e)
					var rr := r0 * 0.8 * (1.0 - 0.4 * absf(t - 0.5))
					pts.append(Vector3(q.x, q.y + rr * 0.15 - 0.03 * pow(absf(t - 0.5) * 2.0, 2.0), q.z))
					rad.append(rr)
			_bk_tube(pts, rad, 7, 0.6, -2.0)

# ---- bog water ------------------------------------------------------------------
func _pools() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in POOLS.size():
		var pl: Array = POOLS[i]
		_pool_mesh(st, Vector2(pl[0], pl[1]), pl[2], pl[3], i)
	# round 7: the wet mud along the lane edges is now part of the bog ground
	# shader (the old decal bands sat over the roots and stones there)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = POOL_SHADER
	m.set_shader_parameter("noise_tex", noise_tex)
	var sk: Dictionary = T.get("sky", {})
	m.set_shader_parameter("sky_zen", sk.get("zenith", Color("#25465A")))
	m.set_shader_parameter("sky_hor", sk.get("horizon", Color("#F2B070")))
	m.set_shader_parameter("mist", T.get("fog", Color("#8AA296")))
	m.set_shader_parameter("sun_dir", sk.get("sun_dir", Vector3(-0.35, 0.1, -0.93)))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	add_child(mi)
	# lily pads, a few in flower, floating on each pool
	for pl in POOLS:
		for k in int(pl[2] * 3.2):
			var a := rng.randf() * TAU
			var rr := sqrt(rng.randf()) * 0.75
			var x: float = pl[0] + cos(a) * pl[2] * rr
			var z: float = pl[1] + sin(a) * pl[3] * rr
			_lily(Vector3(x, ground_y(x, z) + 0.03, z), rng.randf_range(0.12, 0.24), rng.randf() < 0.3)

## Radial scale shared with bog_shack_pool.gdshader: COLOR.r = e / ES.
const ES := 1.9

func _pool_mesh(st: SurfaceTool, c: Vector2, rx: float, rz: float, seed: int) -> void:
	var seg := 44
	# round 4: the rows run out to 1.9 so each pool gets a wide muddy bank
	var es := [0.0, 0.4, 0.7, 0.88, 0.97, 1.03, 1.1, 1.18, 1.27, 1.38, 1.5, 1.62, 1.76, 1.9]
	var ph := [seed * 1.7, seed * 2.9 + 1.0, seed * 0.6 + 2.0]
	var rows := []
	for e in es:
		var row := []
		for k in seg:
			var a := TAU * k / seg
			var r: float = 1.0 + 0.12 * sin(3.0 * a + ph[0]) + 0.07 * sin(5.0 * a + ph[1]) + 0.04 * sin(9.0 * a + ph[2])
			var x: float = c.x + cos(a) * rx * r * e
			var z: float = c.y + sin(a) * rz * r * e
			# round 8: the normal carries the ground's slope, so the bank is lit
			var gx := ground_y(x + 0.05, z) - ground_y(x - 0.05, z)
			var gz := ground_y(x, z + 0.05) - ground_y(x, z - 0.05)
			row.append([Vector3(x, ground_y(x, z) + 0.018, z), Color(float(e) / ES, 1.0, cos(a) * 0.5 + 0.5, sin(a) * 0.5 + 0.5), Vector3(-gx, 0.1, -gz).normalized()])
		rows.append(row)
	for i in es.size() - 1:
		for k in seg:
			var k2 := (k + 1) % seg
			var q := [rows[i][k], rows[i + 1][k], rows[i][k2], rows[i][k2], rows[i + 1][k], rows[i + 1][k2]]
			for v in q:
				st.set_color(v[1])
				st.set_normal(v[2])
				st.add_vertex(v[0])

func _mud_band(st: SurfaceTool, x0: float, x1: float, z: float, w: float) -> void:
	var vs := [-1.0, -0.55, -0.15, 0.15, 0.55, 1.0]
	var cols := int((x1 - x0) / 0.4)
	var xc := (x0 + x1) * 0.5
	var half := (x1 - x0) * 0.5
	var grid := []
	for j in cols + 1:
		var x := x0 + (x1 - x0) * j / cols
		var wob := sin(x * 0.9 + z) * 0.18 + sin(x * 2.3) * 0.07
		var ww := w * (0.75 + 0.35 * sin(x * 0.6 + z * 2.0))
		var row := []
		for v in vs:
			var zz: float = z + wob + float(v) * ww
			var endf := clampf((absf(x - xc) - (half - 1.6)) / 1.6, 0.0, 1.0)
			var e := 1.04 + 0.31 * maxf(absf(float(v)), endf)
			row.append([Vector3(x, ground_y(x, zz) + 0.014, zz), e, float(v)])
		grid.append(row)
	for j in cols:
		for i in vs.size() - 1:
			var q := [grid[j][i], grid[j + 1][i], grid[j][i + 1], grid[j][i + 1], grid[j + 1][i], grid[j + 1][i + 1]]
			for v in q:
				st.set_color(Color(float(v[1]) / ES, 0.0, 0.5, float(v[2]) * 0.5 + 0.5))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])

# ---- cypress (round 5) --------------------------------------------------------------
## Trunks, buttress roots and knees all go into one bark mesh with its own
## shader (bog_shack_bark): one draw, casting shadows. UV = (around, along) in
## metres, COLOR.r = ridge (0 fissure .. 1 ridge), COLOR.g = 1 on knees/roots.
var _bk := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "i": PackedInt32Array()}

## A rows x cols vertex grid (row-major, open: the last column repeats the
## first so the bark texture has no seam) with smooth normals, faces pointing
## away from the piece's centre.
func _bk_grid(P: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, rows: int, cols: int, ring := true) -> void:
	var ix := PackedInt32Array()
	for r in rows - 1:
		for j in cols - 1:
			var a := r * cols + j
			ix.append_array(PackedInt32Array([a, a + 1, a + cols, a + 1, a + cols + 1, a + cols]))
	var N := PackedVector3Array()
	N.resize(P.size())
	for t in range(0, ix.size(), 3):
		var a := P[ix[t]]
		var fn := (P[ix[t + 2]] - a).cross(P[ix[t + 1]] - a)
		for k in 3:
			N[ix[t + k]] += fn
	if ring:
		for r in rows:
			var a := r * cols
			var b := a + cols - 1
			var m := N[a] + N[b]
			N[a] = m
			N[b] = m
	var score := 0.0
	for r in rows:
		var ctr := Vector3.ZERO
		for j in cols - 1:
			ctr += P[r * cols + j]
		ctr /= float(cols - 1)
		for j in cols:
			var i := r * cols + j
			N[i] = N[i].normalized() if N[i].length_squared() > 1e-12 else Vector3.UP
			score += N[i].dot(P[i] - ctr)
	if score < 0.0:
		for t in range(0, ix.size(), 3):
			var k := ix[t + 1]
			ix[t + 1] = ix[t + 2]
			ix[t + 2] = k
		for i in N.size():
			N[i] = -N[i]
	var off: int = _bk.v.size()
	_bk.v.append_array(P)
	_bk.n.append_array(N)
	_bk.c.append_array(C)
	_bk.u.append_array(U)
	for k in ix:
		_bk.i.append(k + off)

func _flush_bark() -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _bk.v
	arr[Mesh.ARRAY_NORMAL] = _bk.n
	arr[Mesh.ARRAY_COLOR] = _bk.c
	arr[Mesh.ARRAY_TEX_UV] = _bk.u
	arr[Mesh.ARRAY_INDEX] = _bk.i
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = BARK_SHADER
	_stage(m, true)
	m.set_shader_parameter("water_y", T.get("water", {}).get("y", -0.3))
	m.set_shader_parameter("pool_wy", POOL_WY + 0.018)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.set_meta("keep", true)
	mi.set_meta("no_contact", true)
	add_child(mi)

static var _trunk_cache := {}
## Buttressed cypress trunk: wide fluted buttresses at the foot that run out
## into the ground, deep vertical bark ridges up the bole (sharp fissures,
## broad ridges, wavering with height), a gentle lean. Built once per size.
func _trunk_grid(s: float, variant: int) -> Array:
	var key := "%.2f|%d" % [s, variant]
	if _trunk_cache.has(key):
		return _trunk_cache[key]
	var h := 6.8 * s
	var rings := 30
	var sides := 44
	var ph := variant * 1.37
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array()
	var nl := 5 + variant % 2
	for i in rings + 1:
		var tt := float(i) / rings
		var y := -0.7 + (h + 0.7) * pow(tt, 1.45)
		var yy := maxf(y, 0.0)
		var t := clampf(y / h, 0.0, 1.0)
		var base := lerpf(0.46 * s, 0.16 * s, pow(t, 0.55))
		var flare := 1.25 * s * exp(-yy / (0.55 * s))
		var cx := sin(y * 0.35 + ph) * 0.18 * s
		var cz := cos(y * 0.28 + ph) * 0.1 * s
		for k in sides + 1:
			var a := TAU * k / sides
			# buttress lobes: sharp fins at the foot that soften into the bole
			var lobe := 0.5 + 0.5 * sin(nl * a + ph + sin(a * 2.0 + ph) * 0.9)
			lobe = pow(lobe, 2.6)
			var r := base + flare * (0.12 + 0.88 * lobe)
			# bark ridges: broad ridges, narrow deep fissures, twisting slowly
			var f := absf(sin(a * 7.0 + 1.6 * sin(y * 0.45 + ph) + 0.5 * sin(y * 1.7 + a * 3.0)))
			var rd := pow(f, 0.3)
			var f2 := absf(sin(a * 17.0 + y * 0.6 + ph * 2.0))
			rd = rd * 0.75 + pow(f2, 0.5) * 0.25
			r *= 1.0 + 0.17 * (rd - 0.75) * (0.6 + 0.4 * (1.0 - t))
			P.append(Vector3(cx + cos(a) * r, y, cz + sin(a) * r))
			C.append(Color(rd * (1.0 - 0.3 * lobe * (1.0 - smoothstep(0.0, 1.0, yy))), 0.0, 0.0, 1.0))
			U.append(Vector2(a * (0.46 * s + flare * 0.3), y))
	var out := [P, C, U, rings + 1, sides + 1]
	_trunk_cache[key] = out
	return out

func _bk_place(g: Array, xf: Transform3D) -> void:
	var P: PackedVector3Array = g[0]
	var Q := PackedVector3Array()
	Q.resize(P.size())
	for i in P.size():
		Q[i] = xf * P[i]
	_bk_grid(Q, g[1], g[2], g[3], g[4])

## A bark tube (root or branch) along pts with radii, into the bark mesh.
## Round 8: paint = -2 puts the tube in the knees' dark matte pass (exposed
## roots in the mud: dark, wet at the foot, moss only on top).
func _bk_tube(pts: Array, radii: Array, sides := 8, knee := 1.0, paint := -1.0) -> void:
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array()
	var along := 0.0
	for i in pts.size():
		var p: Vector3 = pts[i]
		if i > 0:
			along += p.distance_to(pts[i - 1])
		var fwd: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := fwd.cross(Vector3(0.3, 0.2, 1).normalized()).normalized()
		var up := side.cross(fwd).normalized()
		var rr: float = radii[i]
		for k in sides + 1:
			var a := TAU * k / sides
			var rd := 0.5 + 0.5 * sin(a * 3.0 + along * 2.0)
			P.append(p + (side * cos(a) + up * sin(a)) * rr * (1.0 + 0.08 * (rd - 0.5)))
			if paint < -1.5:
				C.append(Color(rd, 1.0, 1.0, 0.36 + 0.14 * sin(a)))
			else:
				C.append(Color(rd, knee, 0.0, 1.0) if paint < 0.0 else Color(paint, 0.0, 0.3, 1.0))
			U.append(Vector2(a * rr, along))
	_bk_grid(P, C, U, pts.size(), sides + 1)

func _cypress(at: Vector3, s: float) -> void:
	var yaw := rng.randf() * TAU
	_bk_place(_trunk_grid(s, rng.randi() % 4), Transform3D(Basis(Vector3.UP, yaw), at))
	var root_m := mat(Color("#3A2E24"), Color("#5E4E3C"), -0.3, 0.8, 0.85)
	# surface roots snaking out between the buttress fins and into the mud
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf() * 0.5 + yaw
		var d := Vector3(cos(a), 0, sin(a))
		var ln := rng.randf_range(1.5, 2.4) * s
		var sd := d.cross(Vector3.UP) * rng.randf_range(-0.3, 0.3)
		_bk_tube([at + d * 0.55 * s + Vector3(0, 0.35 * s, 0), at + d * ln * 0.5 + sd + Vector3(0, 0.12 * s, 0), at + d * ln * 0.85 + sd * 1.5 + Vector3(0, -0.02, 0), at + d * ln + sd * 1.8 + Vector3(0, -0.3, 0)], [0.17 * s, 0.12 * s, 0.08 * s, 0.05 * s], 8, 0.6)
	_knees(at + Vector3(rng.randf_range(-1.5, 1.5) * s, 0.0, rng.randf_range(0.9, 1.7) * s), 0.6 * s, 3)
	# canopy: flat sculpted tiers on branches
	var leaf := mat(Color("#263E26"), Color("#5A7A3A"), at.y + 5.5 * s, at.y + 8.5 * s, 0.85)
	var dark := mat(Color("#1C2C1E"), Color("#36502E"), at.y + 5.5 * s, at.y + 8 * s, 0.9)
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf()
		var c := at + Vector3(cos(a) * 1.5 * s, 6.5 * s + rng.randf() * 1.0 * s, sin(a) * 0.9 * s)
		_place(lumpy(_sphere(1.2 * s, 12), 0.22 * s, 1.6 / s, k % 5), leaf if k % 2 == 0 else dark, c, Vector3(0, rng.randf() * TAU, 0), Vector3(1.35, 0.42, 1.0))
		for m in 4:
			var o := Vector3(rng.randf_range(-1.1, 1.1) * s, -0.35 * s, rng.randf_range(-0.2, 0.9) * s)
			_moss_hud_safe(c + o, rng.randf_range(0.7, 1.8) * s, rng.randf_range(0.14, 0.26) * s)
		_bk_tube([at + Vector3(0, 5.0 * s, 0), at + (c - at) * Vector3(0.5, 0, 0.5) + Vector3(0, 5.9 * s, 0), c - Vector3(0, 0.3 * s, 0)], [0.16 * s, 0.1 * s, 0.05 * s], 6, 0.3)
	_place(lumpy(_sphere(1.3 * s, 12), 0.2 * s, 1.5 / s, 5), leaf, at + Vector3(0, 7.4 * s, 0), Vector3.ZERO, Vector3(1.4, 0.48, 1.1))
	# trees at the sides of the frame get a low branch dripping moss, so the
	# swamp keeps its moss below the HUD band instead of in it
	var fx := at.x / (CAM.z - at.z) / 0.647
	if absf(fx) > 0.5 and absf(fx) < 1.12:
		_low_moss(at, s, -signf(at.x), root_m)

## Cypress knees (round 6): dark, rough, matte bark knobs. Each cluster mixes
## sizes from stubs to tall knees, every knee leans a little away from the
## cluster centre, and some have a small knee fused to their foot. Own RNG so
## the rest of the swamp keeps its layout.
var _krng := RandomNumberGenerator.new()
func _knees(at: Vector3, s: float, n := 7, burn := -1) -> void:
	# keep the main RNG stepping exactly as the old knees did (6 draws each)
	for _i in (n if burn < 0 else burn) * 6:
		rng.randf()
	for k in n:
		var a := _krng.randf() * TAU
		var r := _krng.randf_range(0.0, 0.75) * s
		var h := _krng.randf_range(0.45, 1.25) * s * (1.0 - r * 0.3)
		if k == 0:
			h = maxf(h, 1.1 * s)
		var p := at + Vector3(cos(a) * r * 1.3, -0.12, sin(a) * r * 0.8)
		var lean := Vector2(cos(a), sin(a)) * (r / maxf(s, 0.01)) * 0.3 + Vector2(_krng.randf_range(-0.18, 0.18), _krng.randf_range(-0.12, 0.12))
		lean = lean.limit_length(0.2)
		var rb := 0.13 * s * (0.6 + h)
		_knee(p, h, rb, lean, p.z > 0.0)
		if _krng.randf() < (0.4 if p.z > 0.0 else 0.2):
			var o := Vector3(cos(a + 1.2), 0, sin(a + 1.2)) * rb * 1.6
			_knee(p + o, h * _krng.randf_range(0.3, 0.5), rb * 0.6, lean * 1.6, p.z > 0.0)

## One knee: a flared, ridged foot, a tapering neck that bends with its lean
## and a bulbous, lumpy knob on top (sometimes two-lobed). COLOR = (ridge,
## kind 1, knee flag 1, height 0 foot .. 1 top) for the bark shader's knee pass.
func _knee(p: Vector3, h: float, rb: float, lean: Vector2, near: bool) -> void:
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array()
	var rows := 12 if near else 6
	var sides := 16 if near else 8
	var ph := _krng.randf() * TAU
	var nk := 4 + _krng.randi() % 3
	var lobe2 := _krng.randf() < 0.35
	var la := _krng.randf() * TAU
	for i in rows + 1:
		var t := float(i) / rows
		var y := h * (1.0 - pow(1.0 - t, 1.25)) - 0.15
		var prof := lerpf(1.0, 0.38, smoothstep(0.0, 0.7, t)) * (1.0 + 0.8 * exp(-t * 7.0))
		var bulge := exp(-pow((t - 0.8) / 0.09, 2.0))
		prof += 0.16 * bulge
		if t > 0.8:
			prof *= pow(maxf(0.0, 1.0 - pow((t - 0.8) / 0.2, 2.0)), 0.5)
		var rr := rb * prof
		var off := Vector3(lean.x, 0, lean.y) * (y + 0.15) * (0.55 + 0.45 * t)
		var ramp := lerpf(0.42, 0.12, smoothstep(0.55, 0.9, t))
		for k in sides + 1:
			var a := TAU * k / sides
			var rd := pow(absf(sin(a * nk * 0.5 + ph + t * 1.4 + 0.35 * sin(a * 2.0 + ph))), 0.45)
			var lump := 1.0 + bulge * (0.14 * sin(a * 3.0 + ph * 2.0) + (0.22 * maxf(0.0, cos(a - la)) if lobe2 else 0.0))
			var m := (1.0 + ramp * (rd - 0.6)) * lump
			P.append(p + off + Vector3(cos(a) * rr * m, y, sin(a) * rr * m))
			C.append(Color(rd, 1.0, 1.0, t))
			U.append(Vector2(a * rb, y))
	_bk_grid(P, C, U, rows + 1, sides + 1)

## Far treeline: three ranges of flat cypress silhouettes in the mist, each
## paler and closer to the fog colour than the one in front. Flat geometry in
## the kit mesh: no extra draw.
func _misty_trees() -> void:
	var fogc: Color = T.get("fog", Color("#8AA296"))
	var L := [[-22.0, Color("#26322C"), 0.55, 8, 0.95], [-29.0, Color("#2E3E37"), 0.68, 11, 1.08], [-38.0, Color("#3A4E47"), 0.8, 14, 1.22]]
	for li in L.size():
		var l: Array = L[li]
		var z: float = l[0]
		var col: Color = (l[1] as Color).lerp(fogc, l[2])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := (8.45 - z) * 0.75 + 4.0
		var n: int = l[3]
		var sc: float = l[4]
		var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
			for v in [a, b, c, a, c, d]:
				st.set_normal(Vector3(0, 0.25, 1).normalized())
				st.add_vertex(v)
		# a low band of shrubs and reeds the trunks stand in
		var segs := 80
		for i in segs:
			var x0 := -half + half * 2.0 * i / segs
			var x1 := -half + half * 2.0 * (i + 1) / segs
			var t0 := 0.6 + 0.35 * absf(sin(x0 * 1.3 + li)) + 0.2 * sin(x0 * 0.4)
			var t1 := 0.6 + 0.35 * absf(sin(x1 * 1.3 + li)) + 0.2 * sin(x1 * 0.4)
			quad.call(Vector3(x0, -1.0, z), Vector3(x0, t0 * sc, z), Vector3(x1, t1 * sc, z), Vector3(x1, -1.0, z))
		for k in n:
			var x := -half + (k + rng.randf_range(0.2, 0.8)) * half * 2.0 / n
			var s := sc * rng.randf_range(0.8, 1.2)
			var h := 6.5 * s
			var zz := z + rng.randf_range(-0.4, 0.4)
			# flared trunk
			var ys := [0.0, 0.5, 1.3, 3.0, h]
			var ws := [1.05, 0.55, 0.36, 0.26, 0.15]
			var lean := rng.randf_range(-0.12, 0.12)
			for q in ys.size() - 1:
				var ya: float = ys[q]
				var yb: float = ys[q + 1]
				var wa: float = ws[q] * s
				var wb: float = ws[q + 1] * s
				quad.call(Vector3(x - wa + lean * ya, ya - 0.2, zz), Vector3(x - wb + lean * yb, yb, zz), Vector3(x + wb + lean * yb, yb, zz), Vector3(x + wa + lean * ya, ya - 0.2, zz))
			# flat-topped canopy tiers (clusters of soft lobes) with moss drapes under them
			var crown := Vector2(x + lean * h * 0.85, h * 0.84)
			for tq in 7:
				var a := rng.randf() * TAU
				var cx := crown.x + cos(a) * rng.randf_range(0.3, 1.4) * s
				var cy := crown.y + sin(a) * rng.randf_range(0.2, 0.6) * s
				var rx := rng.randf_range(0.55, 1.0) * s
				var ry := rng.randf_range(0.35, 0.55) * s
				var m := 16
				var kk := float(k * 7 + tq)
				for j in m:
					var a0 := TAU * j / m
					var a1 := TAU * (j + 1) / m
					var wob0 := 1.0 + 0.22 * sin(a0 * 5.0 + kk) + 0.12 * sin(a0 * 11.0 + kk * 2.3)
					var wob1 := 1.0 + 0.22 * sin(a1 * 5.0 + kk) + 0.12 * sin(a1 * 11.0 + kk * 2.3)
					var p0 := Vector3(cx + cos(a0) * rx * wob0, cy + sin(a0) * ry * (0.8 if sin(a0) < 0.0 else 1.0) * wob0, zz)
					var p1 := Vector3(cx + cos(a1) * rx * wob1, cy + sin(a1) * ry * (0.8 if sin(a1) < 0.0 else 1.0) * wob1, zz)
					for v in [Vector3(cx, cy, zz), p1, p0]:
						st.set_normal(Vector3(0, 0.25, 1).normalized())
						st.add_vertex(v)
				for d in 2:
					var dx := cx + rng.randf_range(-0.8, 0.8) * rx
					var dl := rng.randf_range(0.4, 1.2) * s
					var dw := rng.randf_range(0.04, 0.09) * s
					for v in [Vector3(dx - dw, cy - ry * 0.3, zz), Vector3(dx + dw, cy - ry * 0.3, zz), Vector3(dx + rng.randf_range(-0.05, 0.05), cy - ry * 0.3 - dl, zz)]:
						st.set_normal(Vector3(0, 0.25, 1).normalized())
						st.add_vertex(v)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat(col.lerp(fogc, 0.45), col.darkened(0.1), -0.5, 6.0 * sc, 0.95)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_contact", true)
		add_child(mi)

const CAM := Vector3(0, 1.95, 8.45)  # the wide fight camera (fov 40)
## Degrees above the camera's eye line; the HUD bars and names sit above ~9.
func _elev(p: Vector3) -> float:
	return rad_to_deg(atan2(p.y - CAM.y, Vector2(p.x - CAM.x, p.z - CAM.z).length()))

## Canopy moss: only strands that hang entirely above the wide shot's frame
## (closer shots see them); nothing hangs into the HUD band at the top.
func _moss_hud_safe(top: Vector3, ln: float, w: float) -> void:
	if _elev(top - Vector3(0, ln, 0)) < 16.0:
		return
	_moss(top, ln, w)

## A low side branch reaching toward the lane, thick with hanging moss. Its
## height is picked so the moss sits well below the HUD band (top at ~3.5 deg).
func _low_moss(at: Vector3, s: float, toward: float, m: Material) -> void:
	var d := Vector2(at.x - CAM.x, at.z - CAM.z).length()
	var h := minf(CAM.y + d * tan(deg_to_rad(3.5)) - 0.25, 5.2 * s)
	var tip := Vector3(toward * 2.2 * s, h + 0.25, 0.7 * s)
	_bk_tube([at + Vector3(0, h - 0.5, 0), at + Vector3(toward * 1.0 * s, h, 0.3 * s), at + tip], [0.17 * s, 0.1 * s, 0.04 * s], 6, 0.3)
	for k in 9:
		var t := rng.randf_range(0.2, 1.0)
		var p := at + Vector3(toward * 2.2 * s * t, h - 0.05 + 0.25 * t, 0.7 * s * t + rng.randf_range(-0.15, 0.15))
		_moss(p, rng.randf_range(0.8, 1.7) * s * (1.2 - t * 0.4), rng.randf_range(0.08, 0.14) * s)

## One clump of Spanish moss into the shared swaying moss mesh: three or four
## stringy strands of different lengths, in two crossing planes and two
## depths, so the clump has volume and reads as hair, not a card.
## UV = (across, along 0..1); UV2 = (strand tone, strand length in metres).
func _moss(top: Vector3, ln: float, w: float) -> void:
	var ns := 3 + rng.randi() % 2
	for q in ns:
		var yaw := rng.randf_range(-0.7, 0.7) + (0.0 if q % 2 == 0 else PI * 0.5 * signf(rng.randf() - 0.5) * 0.7)
		var side := Vector3(cos(yaw), 0, sin(yaw))
		var o := Vector3(rng.randf_range(-1, 1) * w * 1.2, rng.randf_range(0.0, 0.06), rng.randf_range(-0.12, 0.12))
		var l := ln * rng.randf_range(0.55, 1.0)
		var ww := w * rng.randf_range(0.7, 1.1)
		var tone := rng.randf()
		var segs := 8
		var ph := rng.randf() * TAU
		var prev: Array = []
		for i in segs + 1:
			var t := float(i) / segs
			var c := top + o + Vector3(sin(t * 4.0 + ph) * 0.07, -l * t, cos(t * 3.0 + ph) * 0.04)
			var wd := ww * (1.0 - t * 0.6) * (0.85 + 0.3 * sin(t * 9.0 + ph))
			var row := [c - side * wd, c + side * wd]
			if i > 0:
				var t0 := float(i - 1) / segs
				var q4 := [[prev[0], Vector2(0, t0)], [prev[1], Vector2(1, t0)], [row[1], Vector2(1, t)], [prev[0], Vector2(0, t0)], [row[1], Vector2(1, t)], [row[0], Vector2(0, t)]]
				for v in q4:
					_moss_st.set_uv(v[1])
					_moss_st.set_uv2(Vector2(tone, l))
					_moss_st.set_normal(Vector3(0, 0.15, 1).normalized())
					_moss_st.add_vertex(v[0])
			prev = row

func _flush_moss() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _moss_st.commit()
	var m := ShaderMaterial.new()
	m.shader = MOSS_SHADER
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	add_child(mi)

# ---- the shack ----------------------------------------------------------------------
func _shack(at: Vector3) -> void:
	var wood := mat(Color("#4E3E30"), Color("#7A6048"), at.y, at.y + 5, 0.9)
	var plank_a := mat(Color("#5E4A36"), Color("#8E7052"), at.y + 1.8, at.y + 4.6, 0.9)
	var plank_b := mat(Color("#4E3E2E"), Color("#76604A"), at.y + 1.8, at.y + 4.6, 0.9)
	var plank_c := mat(Color("#6A5A44"), Color("#9A8462"), at.y + 1.8, at.y + 4.6, 0.9)
	var planks := [plank_a, plank_b, plank_c, plank_a]
	# stilts with cross bracing, standing in the water
	for sx in [-1.7, 1.7]:
		for sz in [-1.3, 1.3, 2.9]:
			cyl(at + Vector3(sx, 0.55, sz), 0.15, 0.19, 2.3, wood, 8, Vector3(rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.04, 0.04)))
		tube(at, [Vector3(sx, 0.2, -1.3), Vector3(sx, 1.6, 1.3)], [0.06, 0.06], wood, 5)
	tube(at, [Vector3(-1.7, 0.3, 1.3), Vector3(1.7, 1.5, 1.3)], [0.06, 0.06], wood, 5)
	# deck of loose boards, a porch out front
	for k in 12:
		var z := -1.5 + k * 0.38
		_pb(at + Vector3(rng.randf_range(-0.06, 0.06), 1.75 + rng.randf_range(-0.02, 0.02), z), Vector3(4.2 + rng.randf_range(-0.2, 0.3), 0.12, 0.34), planks[k % 4], Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02), 0))
	# walls: front boards with gaps, side boards, a frame behind
	box(at + Vector3(0, 3.05, -0.05), Vector3(3.7, 2.4, 2.6), plank_b, Vector3.ZERO, 0.05)
	for k in 9:
		box(at + Vector3(-1.75 + k * 0.44, 3.05 + rng.randf_range(-0.05, 0.05), 1.3), Vector3(0.4, 2.45 + rng.randf_range(-0.1, 0.1), 0.12), planks[(k * 3) % 4], Vector3(0, 0, rng.randf_range(-0.03, 0.03)), 0.04, false)
	for sx in [-1.0, 1.0]:
		for k in 6:
			_pb(at + Vector3(sx * 1.9, 3.05, -1.2 + k * 0.48), Vector3(0.12, 2.4, 0.44), planks[(k + 1) % 4], Vector3(rng.randf_range(-0.02, 0.02), 0, 0), false)
	for y in [1.95, 4.2]:
		box(at + Vector3(0, y, 1.4), Vector3(4.0, 0.16, 0.14), wood, Vector3(0, 0, rng.randf_range(-0.02, 0.02)), 0.03)
	# corrugated tin roof: overlapping rusty panels and patches
	var tin := [mat(Color("#6E6A62"), Color("#9A948A"), at.y + 4, at.y + 6, 0.45), mat(Color("#7A4A2E"), Color("#A86A3E"), at.y + 4, at.y + 6, 0.7), mat(Color("#5E625E"), Color("#868A84"), at.y + 4, at.y + 6, 0.5)]
	for side in [-1.0, 1.0]:
		for k in 7:
			var x := -2.25 + k * 0.75
			var ang: float = side * 0.55
			var pz: float = side * 0.95
			var tm: Material = tin[(k + int(side + 1)) % 3]
			var prot := Vector3(ang, rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03))
			var ppos := at + Vector3(x + rng.randf_range(-0.05, 0.05), 5.0 + rng.randf_range(-0.02, 0.03), pz * 0.95)
			_pb(ppos, Vector3(0.8, 0.06, 2.25), tm, prot)
			# corrugation ribs
			var pb := Basis.from_euler(prot)
			for r in 3:
				var cm := CylinderMesh.new()
				cm.top_radius = 0.03; cm.bottom_radius = 0.03; cm.height = 2.25; cm.radial_segments = 5; cm.rings = 1
				var mi := _place(cm, tm, ppos + pb * Vector3(-0.27 + r * 0.27, 0.04, 0), Vector3.ZERO, Vector3.ONE, false)
				mi.basis = pb * Basis(Vector3.RIGHT, PI * 0.5)
	box(at + Vector3(0, 5.6, 0), Vector3(5.5, 0.14, 0.24), tin[1], Vector3.ZERO, 0.04)
	box(at + Vector3(-1.1, 5.25, 0.8), Vector3(0.9, 0.08, 0.7), tin[1], Vector3(0.55, 0.1, 0), 0.02)
	box(at + Vector3(1.3, 4.95, 1.45), Vector3(0.7, 0.08, 0.6), tin[2], Vector3(0.55, -0.12, 0), 0.02)
	# gable boards
	for k in 5:
		var x := -1.6 + k * 0.8
		var hh := 1.5 - absf(x) * 0.65
		_pb(at + Vector3(x, 4.3 + hh * 0.5, 1.25), Vector3(0.78, hh, 0.1), planks[k % 4], Vector3.ZERO, false)
	# window: warm glow behind a cross frame, crooked shutters
	var win := mat(Color(1.0, 0.72, 0.36), Color(1.0, 0.85, 0.55), 0, 9, 0.4, Color(1.0, 0.62, 0.26), 2.8)
	box(at + Vector3(-0.8, 3.2, 1.36), Vector3(0.9, 0.8, 0.04), win, Vector3.ZERO, 0.02, false)
	var frame := mat(Color("#2E241C"), Color("#4A3A2C"), 0, 9, 0.85)
	box(at + Vector3(-0.8, 3.2, 1.42), Vector3(0.08, 0.86, 0.08), frame, Vector3.ZERO, 0.02)
	box(at + Vector3(-0.8, 3.2, 1.42), Vector3(0.96, 0.08, 0.08), frame, Vector3.ZERO, 0.02)
	box(at + Vector3(-0.8, 3.64, 1.42), Vector3(1.06, 0.1, 0.1), frame, Vector3.ZERO, 0.02)
	box(at + Vector3(-0.8, 2.76, 1.46), Vector3(1.12, 0.1, 0.2), frame, Vector3.ZERO, 0.02)
	box(at + Vector3(-1.5, 3.15, 1.45), Vector3(0.45, 0.9, 0.06), plank_c, Vector3(0, 0.25, 0.05), 0.02)
	box(at + Vector3(-0.08, 3.1, 1.5), Vector3(0.45, 0.9, 0.06), plank_a, Vector3(0, -0.4, -0.12), 0.02)
	# jars on the sill, one full of fireflies
	for k in 3:
		var jc: Color = [Color("#6A8A5A"), Color("#8A6A3A"), Color("#B8C870")][k]
		var jm := mat(jc, jc.lightened(0.3), 0, 9, 0.15, Color(0.7, 1.0, 0.3) if k == 2 else Color.BLACK, 2.5 if k == 2 else 0.0)
		cyl(at + Vector3(-1.1 + k * 0.28, 2.95, 1.6), 0.08, 0.09, 0.26, jm, 10)
		cyl(at + Vector3(-1.1 + k * 0.28, 3.1, 1.6), 0.07, 0.07, 0.05, mat(Color("#8A7A5A")), 10)
	# plank door with a z-brace
	box(at + Vector3(0.9, 2.85, 1.4), Vector3(0.95, 1.95, 0.08), mat(Color("#3A2C20"), Color("#5A4636"), at.y + 1.8, at.y + 3.8, 0.9), Vector3.ZERO, 0.03)
	tube(at, [Vector3(0.5, 2.1, 1.47), Vector3(1.3, 3.6, 1.47)], [0.05, 0.05], frame, 5)
	ball(at + Vector3(0.6, 2.85, 1.48), 0.05, mat(Color("#C8A040"), Color("#E8C870"), 0, 9, 0.3), Vector3.ONE, 6)
	# crooked stovepipe with a cap, smoke rising
	var pipe := mat(Color("#3A3836"), Color("#6A6460"), at.y + 4.5, at.y + 7.0, 0.5)
	cyl(at + Vector3(1.3, 5.45, -0.5), 0.17, 0.17, 0.8, pipe, 10, Vector3(0, 0, 0.08))
	cyl(at + Vector3(1.37, 5.95, -0.5), 0.16, 0.17, 0.32, pipe, 10, Vector3(0, 0, -0.22))
	cyl(at + Vector3(1.41, 6.13, -0.5), 0.27, 0.27, 0.05, pipe, 10)
	cyl(at + Vector3(1.41, 6.08, -0.5), 0.03, 0.03, 0.12, pipe, 4, Vector3.ZERO, false)
	torus(at + Vector3(1.32, 5.7, -0.5), 0.16, 0.21, mat(Color("#7A4A2E")), Vector3(0, 0, 0.08), 12)
	lamp(at + Vector3(-0.8, 3.0, 2.0), Color(1.0, 0.7, 0.35), 2.5, 6.0)
	# porch: railing, a rocking chair, a hanging lantern, a fishing pole
	for k in 6:
		var x := -2.0 + k * 0.8
		if k == 4:
			box(at + Vector3(x - 0.15, 1.88, 2.7), Vector3(0.1, 0.1, 0.85), wood, Vector3(0, 0.5, 0), 0.02)
			continue
		box(at + Vector3(x, 2.25, 3.0), Vector3(0.1, 0.9, 0.1), wood, Vector3(0, 0, rng.randf_range(-0.06, 0.06)), 0.02)
	box(at + Vector3(-0.4, 2.7, 3.0), Vector3(3.4, 0.1, 0.12), wood, Vector3(0, 0, 0.02), 0.03)
	_rocker(at + Vector3(-1.0, 1.81, 2.1), 0.5)
	cyl(at + Vector3(1.85, 3.35, 2.6), 0.012, 0.03, 3.4, mat(Color("#8A6A3A"), Color("#C8A060"), 0, 9, 0.6), 6, Vector3(0.0, 0, -0.32))
	cyl(at + Vector3(1.2, 3.8, 2.6), 0.004, 0.004, 2.2, mat(Color("#D8D8D0")), 3, Vector3.ZERO, false)
	var lan := Node3D.new()
	lan.position = at + Vector3(1.6, 4.25, 1.9)
	add_child(lan)
	var lm := MeshInstance3D.new()
	var lsp := SphereMesh.new()
	lsp.radius = 0.15; lsp.height = 0.38; lsp.radial_segments = 10; lsp.rings = 6
	lm.mesh = lsp
	lm.material_override = glowmat(Color(1.0, 0.66, 0.28), 4.5)
	lm.position = Vector3(0, -0.35, 0)
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lan.add_child(lm)
	sway(lan, 2, 0.07, 1.4)
	cyl(at + Vector3(1.6, 4.0, 1.9), 0.01, 0.01, 0.5, frame, 4, Vector3.ZERO, false)
	lamp(at + Vector3(1.6, 3.8, 2.2), Color(1.0, 0.7, 0.35), 2.0, 5.0)
	# porch steps down to the water
	for k in 4:
		box(at + Vector3(0.9, 1.45 - k * 0.42, 3.4 + k * 0.4), Vector3(1.2, 0.12, 0.4), planks[k % 4], Vector3(0, 0, rng.randf_range(-0.03, 0.03)), 0.03)
	_shack_wear(at, wood, planks, tin)

## Age on the shack: slime lines on the stilts, moss on the roof and ledges,
## patched boards, moss dripping off the porch, and porch clutter.
func _shack_wear(at: Vector3, wood: Material, planks: Array, tin: Array) -> void:
	# slime and weed on the stilts, centred on the bog's waterline
	var wy: float = T.get("water", {}).get("y", -0.3)
	var slime := mat(Color("#1E2814"), Color("#4A5A26"), wy - 0.4, wy + 0.35, 0.3)
	for sx in [-1.7, 1.7]:
		for sz in [-1.3, 1.3, 2.9]:
			cyl(Vector3(at.x + sx, wy + 0.02, at.z + sz), 0.2, 0.235, 0.62, slime, 8, Vector3.ZERO, false)
	# moss clumps creeping over the tin, the ridge and the beam ends
	var moss := mat(Color("#3A5226"), Color("#7A8E3E"), at.y + 4.6, at.y + 5.7, 0.9)
	for side in [-1.0, 1.0]:
		var b := Basis(Vector3.RIGHT, side * 0.55)
		for k in 3:
			var x := rng.randf_range(-2.3, 2.3)
			var lz := rng.randf_range(-0.9, 0.9)
			var p: Vector3 = at + Vector3(x, 5.0, side * 0.9) + b * Vector3(0, 0.07, lz)
			_place(lumpy(_sphere(0.26, 10), 0.08, 5.0, k), moss, p, Vector3(side * 0.55, rng.randf() * 0.4, 0), Vector3(rng.randf_range(1.2, 2.0), 0.32, rng.randf_range(0.9, 1.4)), false)
	for x in [-2.6, -0.6, 2.4]:
		_place(lumpy(_sphere(0.2, 10), 0.06, 6.0, 3), moss, at + Vector3(x, 5.68, 0), Vector3.ZERO, Vector3(1.6, 0.5, 1.3), false)
	for x in [-2.0, 2.0]:
		_place(lumpy(_sphere(0.14, 8), 0.04, 7.0, 2), moss, at + Vector3(x, 2.05, 1.45), Vector3.ZERO, Vector3(1.4, 0.7, 1.2), false)
	# patched boards nailed over the rot
	box(at + Vector3(-0.25, 2.35, 1.4), Vector3(0.75, 0.2, 0.04), planks[2], Vector3(0, 0, 0.14), 0.02, false)
	box(at + Vector3(-0.2, 3.95, 1.39), Vector3(0.55, 0.18, 0.04), planks[1], Vector3(0, 0, -0.1), 0.02, false)
	box(at + Vector3(1.97, 2.5, -0.4), Vector3(0.04, 0.2, 0.7), planks[2], Vector3(0.12, 0, 0), 0.02, false)
	# moss dripping off the porch edge and the deck sides
	for k in 14:
		var x := rng.randf_range(-2.1, 2.1)
		_moss(at + Vector3(x, 1.68, rng.randf_range(2.75, 2.9)), rng.randf_range(0.25, 0.7), rng.randf_range(0.06, 0.12))
	for k in 6:
		_moss(at + Vector3(signf(rng.randf() - 0.5) * 2.15, 1.68, rng.randf_range(-1.4, 2.4)), rng.randf_range(0.2, 0.55), rng.randf_range(0.06, 0.1))
	# porch clutter: a hooped barrel, a crate with a bucket, a rope coil, a washtub
	var dk := mat(Color("#3A2C20"), Color("#6A5440"), at.y + 1.8, at.y + 2.6, 0.85)
	var iron := mat(Color("#4A2E1E"), Color("#8A5A34"), at.y + 1.8, at.y + 2.6, 0.6)
	var by := 1.81
	cyl(at + Vector3(1.72, by + 0.36, 1.78), 0.25, 0.23, 0.72, dk, 12)
	for yy in [0.12, 0.6]:
		cyl(at + Vector3(1.72, by + yy, 1.78), 0.255 if yy > 0.3 else 0.24, 0.255 if yy > 0.3 else 0.24, 0.05, iron, 12, Vector3.ZERO, false)
	cyl(at + Vector3(1.72, by + 0.73, 1.78), 0.24, 0.24, 0.03, planks[2], 12, Vector3.ZERO, false)
	box(at + Vector3(-1.8, by + 0.25, 2.5), Vector3(0.5, 0.5, 0.5), planks[2], Vector3(0, 0.35, 0), 0.03)
	for e in [-1.0, 1.0]:
		box(at + Vector3(-1.8, by + 0.25, 2.5) + Basis(Vector3.UP, 0.35) * Vector3(0, 0, e * 0.26), Vector3(0.62, 0.07, 0.03), dk, Vector3(0, 0.35, e * 0.7), 0.01, false)
	cyl(at + Vector3(-1.78, by + 0.62, 2.48), 0.14, 0.11, 0.24, tin[0], 12)
	torus(at + Vector3(-2.0, 2.45, 3.06), 0.1, 0.17, mat(Color("#8A7A52"), Color("#B8A274"), 0, 9, 0.9), Vector3(PI * 0.5, 0, 0), 12)
	cyl(at + Vector3(2.0, 3.3, 0.25), 0.33, 0.27, 0.16, tin[0], 14, Vector3(0, 0, PI * 0.5), false)

func _rocker(at: Vector3, s: float) -> void:
	var m := mat(Color("#5A4030"), Color("#86664A"), at.y, at.y + 2 * s, 0.85)
	for sx in [-1.0, 1.0]:
		var pts := []
		var rad := []
		for i in 7:
			var t := float(i) / 6.0
			pts.append(Vector3(sx * 0.42 * s, 0.12 * s * pow(2.0 * t - 1.0, 2), lerpf(-0.75, 0.75, t) * s))
			rad.append(0.04 * s)
		tube(at, pts, rad, m, 5)
		cyl(at + Vector3(sx * 0.42 * s, 0.45 * s, 0.25 * s), 0.035 * s, 0.035 * s, 0.75 * s, m, 6)
		cyl(at + Vector3(sx * 0.42 * s, 0.85 * s, -0.4 * s), 0.035 * s, 0.035 * s, 1.6 * s, m, 6, Vector3(-0.2, 0, 0))
	box(at + Vector3(0, 0.82 * s, 0.05 * s), Vector3(0.9 * s, 0.07 * s, 0.75 * s), m, Vector3.ZERO, 0.02)
	for k in 4:
		box(at + Vector3(-0.3 * s + k * 0.2 * s, 1.35 * s, -0.42 * s), Vector3(0.1 * s, 1.0 * s, 0.05 * s), m, Vector3(-0.2, 0, 0), 0.02)
	box(at + Vector3(0, 1.85 * s, -0.52 * s), Vector3(0.95 * s, 0.1 * s, 0.08 * s), m, Vector3(-0.2, 0, 0), 0.02)

# ---- props ----------------------------------------------------------------------------
func _log(at: Vector3, rot: float) -> void:
	var bark := mat(Color("#3E3024"), Color("#6A5A40"), 0.0, 0.9, 0.9)
	var lg := CylinderMesh.new()
	lg.top_radius = 0.42; lg.bottom_radius = 0.5; lg.height = 3.6; lg.radial_segments = 14; lg.rings = 6
	_place(lumpy(lg, 0.05, 2.5, 3), bark, at + Vector3(0, 0.38, 0), Vector3(0, rot, PI * 0.5))
	var b := Basis(Vector3.UP, rot)
	for e in [-1.0, 1.0]:
		var rr: float = 0.4 if e > 0.0 else 0.48
		cyl(at + Vector3(0, 0.38, 0) + b * Vector3(e * 1.81, 0, 0), rr, rr, 0.04, mat(Color("#A88A60"), Color("#C8AA7E"), 0, 1, 0.8), 12, Vector3(0, rot, PI * 0.5))
	# a broken stub of branch and shelf fungus
	tube(at, [b * Vector3(0.6, 0.75, 0), b * Vector3(0.8, 1.25, 0.1)], [0.1, 0.05], mat(Color("#4A3A2C")), 6)
	for k in 3:
		ball(at + b * Vector3(-0.9 + k * 0.35, 0.55 + k * 0.05, 0.46), 0.16, mat(Color("#C8A060"), Color("#E8D090"), 0, 1.2, 0.7), Vector3(1.3, 0.25, 0.9), 8)

func _reeds(at: Vector3, s: float) -> void:
	var m := mat(Color("#4E6A30"), Color("#9AA858"), at.y, at.y + 1.8 * s, 0.85)
	for k in 6:
		var o := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
		var h := rng.randf_range(1.0, 1.8) * s
		var tilt := Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.14, 0.14))
		cyl(at + o + Basis.from_euler(tilt) * Vector3(0, h * 0.5, 0), 0.012, 0.03, h, m, 5, tilt, false)
		if k % 2 == 0:
			cyl(at + o + Basis.from_euler(tilt) * Vector3(0, h - 0.12, 0), 0.05, 0.055, 0.32, mat(Color("#5A3A22"), Color("#7A5232"), 0, 9, 0.9), 6, tilt, false)

static var _pad_mesh: ArrayMesh
## Lily pad: a slightly cupped disc with the notch cut out.
func _pad() -> ArrayMesh:
	if _pad_mesh:
		return _pad_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 18
	var a0 := 0.32
	for k in seg:
		var a := a0 + (TAU - 2.0 * a0) * k / seg
		var b := a0 + (TAU - 2.0 * a0) * (k + 1) / seg
		for v in [Vector3.ZERO, Vector3(cos(a), 0.06, sin(a)), Vector3(cos(b), 0.06, sin(b))]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	_pad_mesh = st.commit()
	return _pad_mesh

func _lily(at: Vector3, s: float, flower: bool) -> void:
	var c := Color("#5A9A3A").lerp(Color("#94B848"), rng.randf())
	_place(_pad(), mat(c.darkened(0.15), c, 0, 1, 0.35), at, Vector3(0, rng.randf() * TAU, 0), Vector3(s * 1.4, 1, s * 1.4), false)
	if flower:
		for k in 6:
			var a := TAU * k / 6.0
			ball(at + Vector3(cos(a) * 0.09, 0.08, sin(a) * 0.09), 0.08, mat(Color("#F0A8C8"), Color("#FFE4F0"), 0, 1, 0.6), Vector3(1, 0.5, 1.7), 6, Vector3(0, -a, 0.5), false)
		ball(at + Vector3(0, 0.1, 0), 0.05, mat(Color("#F5D040")), Vector3.ONE, 6, Vector3.ZERO, false)

func _post_lantern(at: Vector3) -> void:
	var wood := mat(Color("#3E3028"), Color("#6A5644"), 0, 3, 0.9)
	box(at + Vector3(0, 1.2, 0), Vector3(0.18, 2.4, 0.18), wood, Vector3(0.04, 0, 0.07), 0.04)
	box(at + Vector3(0.3, 2.35, 0), Vector3(0.7, 0.1, 0.1), wood, Vector3(0, 0, 0.07), 0.03)
	var iron := mat(Color("#22201E"), Color("#3A3632"), 0, 3, 0.5)
	var lan := Node3D.new()
	lan.position = at + Vector3(0.6, 2.32, 0)
	add_child(lan)
	var specs := [[0.1, 0.12, 0.3, -0.3, glowmat(Color(1.0, 0.7, 0.3), 4.5)], [0.02, 0.16, 0.12, -0.1, iron], [0.14, 0.14, 0.05, -0.5, iron]]
	for sp in specs:
		var cm := CylinderMesh.new()
		cm.top_radius = sp[0]; cm.bottom_radius = sp[1]; cm.height = sp[2]; cm.radial_segments = 10; cm.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = cm; mi.position = Vector3(0, sp[3], 0); mi.material_override = sp[4]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lan.add_child(mi)
	sway(lan, 2, 0.08, 1.7)
	lamp(at + Vector3(0.6, 2.0, 0.3), Color(1.0, 0.7, 0.35), 2.0, 5.0)

func _toadstool(at: Vector3, s: float) -> void:
	cyl(at + Vector3(0, 0.2 * s, 0), 0.07 * s, 0.1 * s, 0.4 * s, mat(Color("#D8D0BC")), 8)
	ball(at + Vector3(0, 0.42 * s, 0), 0.26 * s, mat(Color("#B8722E"), Color("#E09A4A"), at.y + 0.3 * s, at.y + 0.6 * s, 0.6), Vector3(1, 0.55, 1), 10)

## Round 7: lane dressing that sits on the new bog ground. Exposed cypress
## roots snake half-buried across the lane edges (bark mesh, no draw), a few
## flat stepping stones and two old boards lie in the mud at the margins (kit
## mesh, merged). Nothing in the fighters' band. Own rng.
func _lane_bog() -> void:
	var r := _lrng
	# roots: arch out of the mud and dive back in, thinning toward the tip
	# (kept clear of the pool banks: their decal would cover anything this low)
	for spec in [[Vector3(-2.9, 0, -1.3), Vector3(-0.6, 0, -1.1), 0.085], [Vector3(5.4, 0, -1.35), Vector3(2.6, 0, -1.1), 0.1],
			[Vector3(-4.4, 0, 1.35), Vector3(-2.0, 0, 1.2), 0.095], [Vector3(4.4, 0, 1.55), Vector3(3.0, 0, 1.3), 0.075]]:
		var a: Vector3 = spec[0]
		var b: Vector3 = spec[1]
		var r0: float = spec[2]
		var pts := []
		var rad := []
		var n := 12
		var side := (b - a).cross(Vector3.UP).normalized()
		var ph := r.randf() * TAU
		for k in n + 1:
			var t := float(k) / n
			var q := a.lerp(b, t) + side * (0.18 * sin(t * 5.0 + ph) + 0.06 * sin(t * 13.0 + ph * 2.0))
			var rr := r0 * lerpf(1.0, 0.35, t)
			# humps: the root rises out of the mud and sinks back in
			var hump := 0.5 + 0.5 * sin(t * 9.0 + ph)
			var y := ground_y(q.x, q.z) - rr * lerpf(0.65, -0.2, hump) - 0.015 * t
			pts.append(Vector3(q.x, y, q.z))
			rad.append(rr)
		_bk_tube(pts, rad, 8, 0.15, -2.0)
		# a side rootlet
		var m := int(n * r.randf_range(0.3, 0.6))
		var o: Vector3 = pts[m]
		var dd := (side * (1.0 if r.randf() < 0.5 else -1.0) + (b - a).normalized() * 0.6).normalized()
		var sp := []
		var sr := []
		for k in 5:
			var t := float(k) / 4.0
			var q := o + dd * 0.55 * t
			sp.append(Vector3(q.x, ground_y(q.x, q.z) - r0 * 0.25 * (1.0 - t) - 0.015 * t, q.z))
			sr.append(r0 * lerpf(0.45, 0.15, t))
		_bk_tube(sp, sr, 5, 0.15, -2.0)
	# flat stepping stones, wet and mossy at the edges
	var stone := mat(Color("#34362F"), Color("#5E6052"), -0.1, 0.08, 0.35)
	var stones := [[-3.55, 1.62, 0.22], [-2.9, 1.82, 0.19], [3.6, -1.5, 0.24], [4.3, -1.68, 0.2], [5.0, -1.5, 0.26]]
	for st in stones:
		var x: float = st[0]
		var z: float = st[1]
		var rr: float = st[2]
		var y := ground_y(x, z)
		_place(lumpy(_sphere(rr, 10), rr * 0.18, 2.4 / rr * 0.15, r.randi() % 6), stone, Vector3(x, y - rr * 0.08, z), Vector3(r.randf_range(-0.06, 0.06), r.randf() * TAU, r.randf_range(-0.06, 0.06)), Vector3(1.25, 0.22, 1.0), false)
	# two old boards laid over the soft mud, one cracked short
	var wood := mat(Color("#4A3A2A"), Color("#8A7456"), -0.05, 0.08, 0.55)
	box(Vector3(3.15, ground_y(3.15, 1.78) + 0.014, 1.78), Vector3(1.1, 0.045, 0.24), wood, Vector3(0.02, 0.28, 0.015), 0.012, false)
	box(Vector3(3.95, ground_y(3.95, 1.98) + 0.012, 1.98), Vector3(0.62, 0.04, 0.22), wood, Vector3(-0.015, -0.22, 0.03), 0.012, false)

## Half-sunk rowboat (round 7: readable). It sits higher in the water with a
## gentler list, so a band of teal-painted hull shows above a dark algae
## waterline stain and a pale meniscus ring on the pool. A cream gunwale rail
## with a wet highlight traces the rim, light weathered planks line the inside
## and dark ribs stand up out of the murky water in the bilge.
## Round 8 (review: "the clean cream rim is the brightest thing in the lower
## half and looks brand new"): the boat sits low in its pool hollow with only
## a hand's width of freeboard and its bilge flooded to the outside level; the
## rim is dirty off-white at about half the old brightness, smeared with mud,
## patched with moss, with a wet dark line along the water (bark painted pass).
func _rowboat(at: Vector3, rot: float) -> void:
	var wy := ground_y(at.x, at.z) + 0.018
	var n := Node3D.new()
	n.position = Vector3(at.x, wy + 0.12, at.z)
	n.rotation = Vector3(0.08, rot, -0.06)
	add_child(n)
	var L := 2.7
	var W := 0.78
	var D := 0.5
	var low := mat(Color("#1E3A34"), Color("#2A4A40"), -0.6, 0.0, 0.8)
	var stain := mat(Color("#2A3220"), Color("#4A5A2C"), -0.15, 0.15, 0.35)
	var paint := mat(Color("#2E8078"), Color("#7CC4B2"), -0.05, 0.3, 0.6)
	var paint2 := mat(Color("#2A7068"), Color("#6AB0A0"), -0.05, 0.3, 0.65)
	_hull_strip(n, L, W, D, 0.01, 0.5, low, 1.0)
	_hull_strip(n, L, W, D, 0.5, 0.66, stain, 1.0)
	_hull_strip(n, L, W, D, 0.66, 0.83, paint, 1.0)
	_hull_strip(n, L, W, D, 0.83, 1.0, paint2, 1.0)
	var inner := mat(Color("#5A4834"), Color("#B09470"), -0.25, 0.25, 0.75)
	_hull_strip(n, L * 0.97, W * 0.93, D * 0.94, 0.02, 1.0, inner, -1.0)
	# the gunwale: one closed loop of fat cream rail, painted, flaking and wet
	# and glossy on top; it goes in the bark mesh (its painted-wood pass) so
	# the kit grime can't muddy it, at no extra draw
	var bxf := Transform3D(Basis.from_euler(n.rotation), n.position)
	var loop := []
	var lr := []
	for side in [1.0, -1.0]:
		for k in 15:
			var t := -0.995 + 1.99 * k / 14.0
			if side < 0.0:
				t = -t
			loop.append(bxf * (_hull_pt(t, 1.0, side, L, W, D) * Vector3(1.0, 1.0, 0.985) + Vector3(0, 0.03, 0)))
			lr.append(0.05)
	loop.append(loop[0])
	lr.append(lr[0])
	_bk_tube(loop, lr, 8, 0.0, 0.0)
	# the top strakes in bright teal paint (same painted pass): one closed
	# band round the hull, wet and algae-dark where it meets the water
	var vs := [0.56, 0.68, 0.8, 0.91, 1.0]
	var HP := PackedVector3Array(); var HC := PackedColorArray(); var HU := PackedVector2Array()
	var cols := 0
	for vi in vs.size():
		cols = 0
		for side in [1.0, -1.0]:
			for k in 17:
				var t := -0.995 + 1.99 * k / 16.0
				if side < 0.0:
					t = -t
				HP.append(bxf * (_hull_pt(t, vs[vi], side, L * 1.004, W * 1.012, D * 1.004)))
				HC.append(Color(1.0, 0.0, 0.3, 1.0))
				HU.append(Vector2(float(vi) * 0.12, t * L * 0.5 + side * 3.0))
				cols += 1
		HP.append(HP[HP.size() - cols])
		HC.append(HC[HC.size() - cols])
		HU.append(HU[HU.size() - cols] + Vector2(0, 6.0))
		cols += 1
	_bk_grid(HP, HC, HU, vs.size(), cols)
	# ribs: dark frames rising out of the bilge water up to the rail
	var rib := mat(Color("#3A2A1E"), Color("#9A7A56"), -0.25, 0.2, 0.7)
	for t in [-0.66, -0.42, -0.18, 0.06, 0.3, 0.54]:
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for k in 11:
			var u := -1.0 + 2.0 * k / 10.0
			var v := clampf(absf(u), 0.0, 1.0)
			v = 0.22 + 0.78 * v
			var q := _hull_pt(t, v, signf(u) if u != 0.0 else 1.0, L * 0.94, W * 0.83, D * 0.85)
			pts.append(q + Vector3(0, 0.0, 0))
			rad.append(0.036)
		var rb := MeshInstance3D.new()
		rb.mesh = _tube(pts, rad, 5)
		rb.material_override = rib
		n.add_child(rb)
	var seat := MeshInstance3D.new()
	seat.mesh = rbox_mesh(Vector3(0.22, 0.06, W * 1.6), 0.02)
	seat.material_override = rib
	seat.position = Vector3(0.1, 0.0, 0)
	n.add_child(seat)
	# murky bilge water low in the hull, glossy so it picks up the sky
	var wat := MeshInstance3D.new()
	var ws := SphereMesh.new()
	ws.radius = 1.0; ws.height = 0.04; ws.radial_segments = 18; ws.rings = 2
	wat.mesh = ws
	wat.material_override = mat(Color("#24342C"), Color("#3E5246"), -1, 1, 0.04)
	wat.scale = Vector3(1.08, 1, 0.55)
	wat.position = Vector3(0, -0.12, 0)
	n.add_child(wat)
	# nested meshes don't reach the web merge; bring them up to the arena root
	for c in n.get_children():
		var xf: Transform3D = n.transform * c.transform
		n.remove_child(c)
		add_child(c)
		c.transform = xf
	n.queue_free()
	# a pale meniscus ring on the pool where the hull meets the water
	var ring := TorusMesh.new()
	ring.inner_radius = 0.97
	ring.outer_radius = 1.07
	ring.rings = 36
	ring.ring_segments = 4
	var my := wy + 0.017
	_place(ring, mat(Color("#6E8274"), Color("#A0AE9C"), my - 0.01, my + 0.02, 0.1), Vector3(at.x, my, at.z), Vector3(0, rot, 0), Vector3(1.22, 0.25, 0.7), false)

func _hull_pt(t: float, v: float, side: float, L: float, W: float, D: float) -> Vector3:
	var w := W * pow(maxf(0.0, 1.0 - t * t), 0.55) * (1.0 if t < 0.0 else lerpf(1.0, 0.7, t))
	var keel := -D * (1.0 - pow(absf(t), 3.0))
	var sheer := 0.12 * t * t
	var y := lerpf(keel, sheer, v)
	var z := side * w * sqrt(v)
	return Vector3(t * L * 0.5, y, z)

func _hull_strip(n: Node3D, L: float, W: float, D: float, v0: float, v1: float, m: Material, flip: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 16
	for side in [-1.0, 1.0]:
		for k in segs:
			var t0 := -1.0 + 2.0 * k / segs
			var t1 := -1.0 + 2.0 * (k + 1) / segs
			var a := _hull_pt(t0, v0, side, L, W, D)
			var b := _hull_pt(t1, v0, side, L, W, D)
			var c := _hull_pt(t0, v1, side, L, W, D)
			var d := _hull_pt(t1, v1, side, L, W, D)
			var tri := [a, c, b, b, c, d] if side * flip > 0.0 else [a, b, c, b, d, c]
			for v in tri:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	n.add_child(mi)

func _frog(at: Vector3) -> void:
	var y := ground_y(at.x, at.z) + 0.05
	var p := Vector3(at.x, y, at.z)
	_lily(p, 0.45, false)
	var g := mat(Color("#4E8A2E"), Color("#8AC84A"), y, y + 0.35, 0.4)
	ball(p + Vector3(0, 0.15, 0), 0.17, g, Vector3(1.15, 0.8, 1.0), 12)
	ball(p + Vector3(0.12, 0.25, 0.05), 0.11, g, Vector3(1.0, 0.75, 1.0), 10)
	for e in [-1.0, 1.0]:
		ball(p + Vector3(0.16, 0.33, 0.07 * e + 0.05), 0.045, mat(Color("#F4F0D8")), Vector3.ONE, 8)
		ball(p + Vector3(0.19, 0.34, 0.075 * e + 0.05), 0.022, mat(Color("#141414"), Color("#141414"), 0, 1, 0.1), Vector3.ONE, 6)
		ball(p + Vector3(-0.05, 0.07, 0.15 * e), 0.08, g, Vector3(1.6, 0.6, 0.8), 8)
