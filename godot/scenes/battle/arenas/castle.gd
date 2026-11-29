# Castle Courtyard: a stone courtyard inside the castle walls in late-afternoon
# light (graphics thread, art-review pass). Every wall, tower and well is built
# from offset bevelled blocks with dark mortar between them, moss on the bottom
# courses, soot above the torches and the odd cracked or missing block. Real
# raised cobbles, worn pale and smooth down the fight lane, with dirt and moss
# in the gaps and a puddle at the front. The gate's portcullis is half raised
# on chains and a winch, with a sunlit inner yard glowing beyond it. Story
# props: iron-banded crates and stave barrels, a weapon rack with wooden swords
# and shields, a straw dummy and hay bales, a cart with a broken wheel by the
# well, and woven banners with a stitched border and an embroidered sun.
extends ArenaKit

const COBBLE := preload("res://shaders/arenas/castle_cobble.gdshader")
const FLOOR := preload("res://shaders/arenas/castle_ground.gdshader")
const BANNER := preload("res://shaders/arenas/castle_banner.gdshader")
const PUDDLE_SH := preload("res://shaders/arenas/castle_puddle.gdshader")
const WARM := Color(1.0, 0.62, 0.3)
## round 5: a faint bounce glow on the right-hand props (crates, barrels, rack,
## shields), which sit in the tower's cool shade and went muddy dark there
const BOUNCE_E := 0.35

func theme() -> Dictionary:
	return {
		"shafts": {"count": 3, "col": Color(1.0, 0.74, 0.45), "alpha": 0.09, "x": Vector2(-9.0, 3.0), "z": Vector2(-9.0, -5.0), "w": Vector2(1.0, 2.2), "len": 18.0},
		"fog_amt": 0.5, "fog_begin": 18.0, "fog_end": 64.0,
		"grime_col": Color(0.3, 0.26, 0.2),
		"grime": 0.8,
		"stage": {"c": Vector3(0, 0, -1), "r": Vector2(8.0, 22.0), "dark": 0.3, "tint": Color(0.95, 0.88, 0.9)},
		"contrast": 1.1, "sat": 1.1, "exposure": 1.0,
		"fog_hd": 0.1,
		"fog_h": 0.6,
		# round 4: late afternoon. A deep blue zenith warming to apricot at the
		# horizon with soft gold-lit clouds; the sun sits low on the right and
		# rakes along the wall, so every block throws a small shadow and the right
		# tower drops the right half of the wall into cool blue shade.
		"sky": {"halo": 1.2, "zenith": Color("#2F6CC8"), "horizon": Color("#FFB878"), "below": Color("#C8A890"), "sun_dir": Vector3(0.86, 0.26, 0.44),
			"sun_col": Color(1.0, 0.7, 0.42), "clouds": 0.62, "cloud_col": Color("#FFF2E0"), "cloud_shade": Color("#C89AA8")},
		"fog_sky": 0.08,
		"amb": Color("#7A90D0"), "amb_e": 0.42,
		"sun": Color(1.0, 0.72, 0.44), "sun_e": 2.5, "sun_rot": Vector3(-17, 66, 0),
		"fill": Color("#8EAAFF"), "fill_e": 0.4, "fill_rot": Vector3(-30, -35, 0),
		"rim": Color(1.0, 0.78, 0.52), "rim_e": 2.6, "rim_rot": Vector3(-14, -150, 0),
		"fog": Color("#E8B890"), "fog_d": 0.016,
		"ground": {"pattern": 0, "hill": 0.0, "c1": Color("#221C17"), "c2": Color("#29221B"), "c3": Color("#2C3420"), "c4": Color("#30291F"), "glow_col": WARM},
		"motes": [{"amount": 26, "col": Color(1.0, 0.9, 0.7), "energy": 1.3, "size": 0.03, "box": Vector3(10, 2.5, 5), "pos": Vector3(0, 2.5, -3), "turb_max": 0.05}],
	}

const COBBLES_WARM := ["#8A8278", "#9A8E7C", "#A08C70", "#86786A", "#B09A7E", "#7C7268"]
const COBBLES_COOL := ["#7A7E82", "#6E7378", "#868A8C", "#646A70", "#8E9092", "#5E6266"]
# round 7: warmer and more varied: sandstone and honey tans, warm and neutral
# greys (no blue), and the odd dark, pale or rusty block; a few go mossy
const STONES_WARM := ["#B8A07E", "#C4AC88", "#A88E6C", "#BFA68A", "#9E8668", "#CDB896", "#B09272"]
const STONES_COOL := ["#9C968C", "#8E8880", "#AAA49A", "#827C74", "#B2ACA2", "#958E84"]
const STONES_ODD := ["#6C665E", "#5E5A54", "#D6CCB6", "#8E7A5C", "#A07A5A"]
const STONE_MOSS := Color("#5E6E3E")
const STONE_SH := preload("res://shaders/arenas/castle_stone.gdshader")
var stone_a := Color("#A79F93")
var stone_b := Color("#C8BFB0")
var torch_x: Array = [-3.5, 3.5]
var _blocks := {}
var _stone_st := SurfaceTool.new()
var _patch := FastNoiseLite.new()
var _pools: Array = []        # [Vector3 world, radius] for the cobble shader

func dress() -> void:
	_stone_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_patch.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_patch.frequency = 0.22
	_patch.seed = 11
	_wall()
	_gatehouse()
	for tx in [-9.5, 9.5]:
		_tower(Vector3(tx, 0, -9.6), 2.4, 8.6, Color("#2F6FD0") if tx < 0 else Color("#D8423A"))
	# side walls angling toward the camera (only seen on wide cameras)
	for sx in [-1.0, 1.0]:
		for i in 7:
			var z := -8.0 + i * 1.6
			var sc := _stone_col(0.04, Vector3(sx * 14.5, 2.0, z))
			_bb(Transform3D.IDENTITY, Vector3(sx * 14.5, 2.2, z), Vector3(1.6, 4.4, 1.6), _stone(sc.darkened(0.15), sc.lightened(0.05)), Vector3(0, rng.randf_range(-0.03, 0.03), 0), 0.12, 0.03)
	_banners()
	for tx in torch_x:
		_torch(Vector3(tx, 2.8, -9.95))
	_inner_yard()
	_winch(Vector3(-3.9, 0, -9.3))
	_well(Vector3(-8.3, 0, -6.0))
	_cart(Transform3D(Basis(Vector3.UP, 0.5), Vector3(-5.2, 0, -7.6)))
	# right: iron-banded crates and barrels, the weapon rack
	_crate(Transform3D(Basis(Vector3.UP, 0.25), Vector3(6.9, 0, -5.2)), 1.05)
	_crate(Transform3D(Basis(Vector3.UP, -0.3), Vector3(8.05, 0, -4.7)), 0.9)
	_crate(Transform3D(Basis(Vector3.UP, 0.55), Vector3(7.0, 1.05, -5.1)), 0.78)
	_barrel(Vector3(6.6, 0, -3.6), 1.15)
	_barrel(Vector3(7.65, 0, -3.3), 1.05)
	_barrel(Vector3(5.9, 0, -6.6), 1.1)
	_rack(Transform3D(Basis(Vector3.UP, -0.35), Vector3(5.75, 0, -2.3)))
	# left: practice dummy and hay
	_dummy(Transform3D(Basis(Vector3.UP, 0.4), Vector3(-5.5, 0, -2.2)))
	_bale(Transform3D(Basis(Vector3.UP, 0.25), Vector3(-6.9, 0, -3.7)))
	_bale(Transform3D(Basis(Vector3.UP, 1.45), Vector3(-6.75, 0.52, -3.65)))
	hay_clump(Vector3(-6.1, 0.08, -3.0), 0.45)
	hay_clump(Vector3(-4.6, 0.08, -2.9), 0.3)
	# foreground framing: a tumble of fallen blocks bottom-left, a puddle bottom-right
	_apple_barrel(Vector3(-3.35, 0, 4.0))
	_puddle(Vector3(2.55, 0, 3.35), Vector2(1.05, 0.55))
	_cobbles()
	_kerb()
	_finish_stone()
	# hills and pines beyond the walls
	for i in 18:
		var x := -40.0 + i * 4.8 + rng.randf_range(-1, 1)
		pine(Vector3(x, 1.5, -24.0 - rng.randf() * 6.0), rng.randf_range(6.0, 9.0), 1.0, Color("#2A5E40"), Color("#5A9A5A"), false)
	for i in 5:
		ball(Vector3(-36.0 + i * 18.0, -4.0, -40.0), 12.0, mat(Color("#5E8A5A"), Color("#A8B878"), -2, 6, 0.95), Vector3(1.4, 0.5, 1), 16, Vector3.ZERO, false)
	skyline(-52.0, 2.0, 7.0, Color("#8A9AB8"), "hills", 3)
	# weeds in the cracks along the wall foot and the courtyard edges
	grass({"count": 520, "rect": Rect2(-13, -9.8, 26, 14.5), "root": Color("#3A4A22"), "tip": Color("#9AAA50"), "smin": 0.5, "smax": 1.0,
		"skip": func(x, z): return _weed_skip(x, z)})
	# round 6: a grass verge beyond the kerb, thick at the kerb's foot and in
	# the turf, thinner on the worn dirt strip between them
	grass({"count": 1000, "rect": Rect2(-17, -9.7, 34, 18.0), "root": Color("#34461E"), "tip": Color("#A8B858"), "smin": 0.6, "smax": 1.25,
		"tints": [Color(1, 1, 1), Color(0.86, 0.95, 0.8), Color(1.08, 1.0, 0.82)],
		"skip": func(x, z): return _verge_skip(x, z)})

# ---- mesh helpers --------------------------------------------------------------------
## A bevelled block: flat faces, chamfered edges and corners that catch the low
## sun. jit nudges the 24 corner points so no two stones are the same.
func _bblock(size: Vector3, b: float, jit := 0.0, variant := 0) -> ArrayMesh:
	b = minf(b, minf(size.x, minf(size.y, size.z)) * 0.42)
	var key := "%s|%.3f|%.3f|%d" % [str(size), b, jit, variant]
	if _blocks.has(key):
		return _blocks[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	var h := size * 0.5
	var P := {}
	for cx in [-1, 1]:
		for cy in [-1, 1]:
			for cz in [-1, 1]:
				var c := Vector3(cx, cy, cz)
				for k in 3:
					var p := Vector3(cx * h.x, cy * h.y, cz * h.z)
					for a in 3:
						if a != k:
							p[a] -= c[a] * b
					P[_pk(c, k)] = p
	if jit > 0.0:
		for kk in P:
			P[kk] += Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * jit
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var u := (k + 1) % 3
		var v := (k + 2) % 3
		for s in [-1, 1]:
			if variant > 0 and k == 2 and s == -1:
				continue          # back face, buried in the wall
			var q: Array = []
			for sg in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var c := Vector3.ZERO
				c[k] = s
				c[u] = sg.x
				c[v] = sg.y
				q.append(P[_pk(c, k)])
			var o := Vector3.ZERO
			o[k] = s
			_quad(st, q[0], q[1], q[2], q[3], o)
	for k1 in 3:
		for k2 in range(k1 + 1, 3):
			var k3 := 3 - k1 - k2
			for s1 in [-1, 1]:
				for s2 in [-1, 1]:
					if variant > 0 and ((k1 == 2 and s1 == -1) or (k2 == 2 and s2 == -1)):
						continue          # back chamfers, buried
					if variant > 1 and k3 == 2:
						continue          # chamfers running into the wall: hidden in the joint
					var ca := Vector3.ZERO
					ca[k1] = s1
					ca[k2] = s2
					ca[k3] = -1
					var cb := ca
					cb[k3] = 1
					var o := Vector3.ZERO
					o[k1] = s1
					o[k2] = s2
					_quad(st, P[_pk(ca, k1)], P[_pk(cb, k1)], P[_pk(cb, k2)], P[_pk(ca, k2)], o)
	for cx in [-1, 1]:
		for cy in [-1, 1]:
			for cz in [-1, 1]:
				if variant > 0 and cz == -1:
					continue
				var c := Vector3(cx, cy, cz)
				_tri(st, P[_pk(c, 0)], P[_pk(c, 1)], P[_pk(c, 2)], c)
	var m := st.commit()
	_blocks[key] = m
	return m

func _pk(c: Vector3, k: int) -> int:
	return int((c.x + 1) * 0.5) * 4 + int((c.y + 1) * 0.5) * 2 + int((c.z + 1) * 0.5) + k * 8

## One triangle, wound so its front faces `out` (Godot fronts are clockwise).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(out) > 0.0:
		var t := b
		b = c
		c = t
		n = -n
	var fn := -n.normalized() if n.length() > 0.000001 else out.normalized()
	st.set_normal(fn)
	st.add_vertex(a)
	st.set_normal(fn)
	st.add_vertex(b)
	st.set_normal(fn)
	st.add_vertex(c)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	_tri(st, a, b, c, out)
	_tri(st, a, c, d, out)

## Place a block (or any mesh) under a parent transform, so grouped props can
## be turned as a whole and still bake into the static merge.
## variant (stone mesh only): 1 drops the buried back of a coursed block, 2
## also the chamfers running into the wall (round 7, for the smaller stones).
func _bb(T0: Transform3D, lpos: Vector3, size: Vector3, m, lrot := Vector3.ZERO, b := 0.03, jit := 0.0, shadow := true, variant := 0) -> MeshInstance3D:
	if m is Array:
		_stone_block(T0 * Transform3D(Basis.from_euler(lrot), lpos), size, b, jit, m[0], m[1], 0.0, variant)
		return null
	var mi := _place(_bblock(size, b, jit, 0), m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, shadow)
	mi.transform = T0 * Transform3D(Basis.from_euler(lrot), lpos)
	return mi

func _pm(T0: Transform3D, mesh: Mesh, lpos: Vector3, m: Material, lrot := Vector3.ZERO, scl := Vector3.ONE, shadow := true) -> MeshInstance3D:
	var mi := _place(mesh, m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, shadow)
	mi.transform = T0 * Transform3D(Basis.from_euler(lrot) * Basis.from_scale(scl), lpos)
	return mi

func _cylm(rt: float, rb: float, h: float, seg := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

func _torm(r_in: float, r_out: float, seg := 16, rs := 6) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r_in
	t.outer_radius = r_out
	t.rings = seg
	t.ring_segments = rs
	return t

func _ballm(r: float, seg := 8) -> SphereMesh:
	return _sphere(r, seg)

## Lathe: a profile of (radius, y) points spun round Y. groove > 0 pinches every
## other column, which reads as barrel staves or roof tiles.
func _lathe(prof: Array, segs: int, groove := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size() - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			var g0 := 1.0 - (groove if j % 2 == 0 else 0.0)
			var g1 := 1.0 - (groove if (j + 1) % 2 == 0 else 0.0)
			var v00 := Vector3(cos(a0) * p0.x * g0, p0.y, sin(a0) * p0.x * g0)
			var v01 := Vector3(cos(a1) * p0.x * g1, p0.y, sin(a1) * p0.x * g1)
			var v10 := Vector3(cos(a0) * p1.x * g0, p1.y, sin(a0) * p1.x * g0)
			var v11 := Vector3(cos(a1) * p1.x * g1, p1.y, sin(a1) * p1.x * g1)
			var am := (a0 + a1) * 0.5
			var slope := Vector2(p1.y - p0.y, -(p1.x - p0.x)).normalized()
			var out := Vector3(cos(am) * slope.x, slope.y, sin(am) * slope.x)
			_quad(st, v00, v01, v11, v10, out)
	return st.commit()

## A building stone. Warm and cool families come in patches across the walls
## (old work and later repairs), with the odd dark or pale block mixed in.
func _stone_col(dark := 0.0, p := Vector3(INF, 0, 0)) -> Color:
	var cool := rng.randf() < 0.42
	if p.x != INF:
		cool = _patch.get_noise_3dv(p) + rng.randf_range(-0.35, 0.35) > 0.0
	var pal: Array = STONES_COOL if cool else STONES_WARM
	if rng.randf() < 0.09:
		pal = STONES_ODD
	# pulled a little toward one warm mid tone so the smaller stones vary
	# without turning into a patchwork
	var c := Color(pal[rng.randi() % pal.size()]).lerp(Color("#A09484"), 0.3).darkened(dark + rng.randf() * 0.08)
	if p.x != INF and rng.randf() < 0.07:
		c = c.lerp(STONE_MOSS, rng.randf_range(0.3, 0.55))
	return c

## Stone marker: blocks given this instead of a material go into the one
## weathered stone mesh (castle_stone shader) rather than the kit merge.
func _stone(lo: Color, hi: Color, _y0 := 0.0, _y1 := 0.0, _r := 0.0) -> Array:
	return [lo, hi]

## Append a bevelled block to the stone mesh. COLOR = linear colour (lo at the
## block's foot to hi at its top), COLOR.a = block id; UV.x = 1 on the chamfers
## (worn edges), UV.y = how far a face turns from the wall face (coursed
## blocks: their sides sit in the mortar joint and darken), UV2.x = kind.
func _stone_block(xf: Transform3D, size: Vector3, b: float, jit: float, lo: Color, hi: Color, dressed := 0.0, variant := 0) -> void:
	var mesh := _bblock(size, b, jit, variant)
	var nface := 36 if variant == 0 else 30
	var arr := mesh.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var nb := xf.basis.inverse().transposed()
	var id := rng.randf()
	var l0 := lo.srgb_to_linear()
	var l1 := hi.srgb_to_linear()
	for i in V.size():
		var t := clampf(V[i].y / size.y + 0.5, 0.0, 1.0)
		var c := l0.lerp(l1, t)
		c.a = id
		_stone_st.set_color(c)
		_stone_st.set_uv(Vector2(0.0 if i < nface else 1.0, (1.0 - clampf(N[i].z, 0.0, 1.0)) if variant > 0 else 0.0))
		_stone_st.set_uv2(Vector2(0.0, dressed))
		_stone_st.set_normal((nb * N[i]).normalized())
		_stone_st.add_vertex(xf * V[i])

# ---- walls -----------------------------------------------------------------------------
const WALL_Z := -10.0      # front face of the curtain wall
const WALL_H := 5.2
const COURSE := 0.58

## Round 7: course heights for a run of walling: smaller stones in varied
## courses (some thin, some deep) instead of one uniform 0.58 m course.
func _courses(total: float) -> Array:
	var out := []
	var y := 0.0
	while y < total - 0.01:
		var h: float = [0.3, 0.36, 0.42, 0.46, 0.34, 0.4][rng.randi() % 6]
		if total - y - h < 0.26:
			h = total - y
		out.append([y + h * 0.5, h])
		y += h
	return out

func _wall() -> void:
	# round 7: a lighter lime mortar, so the deeper joints read as recessed
	# mortar rather than black gaps
	var mortar := mat(Color("#62574A"), Color("#76695A"), 0, WALL_H, 0.95)
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * 8.9, WALL_H * 0.5, WALL_Z - 0.55), Vector3(12.2, WALL_H, 0.6), mortar, Vector3.ZERO, 0.02)
	var cs := _courses(WALL_H)
	var rows := cs.size()
	for r in rows:
		var y: float = cs[r][0]
		var ch: float = cs[r][1]
		var x := -15.0 - rng.randf() * 0.5
		while x < 15.0:
			var w: float = [0.45, 0.55, 0.62, 0.7, 0.8, 0.95][rng.randi() % 6]
			var cx := x + w * 0.5
			x += w
			if absf(cx) < 2.95 + w * 0.5:
				continue          # the gatehouse covers the middle
			if absf(cx) > 7.0 and absf(cx) < 12.0:
				continue          # hidden inside the towers
			var miss := r > 2 and r < rows - 2 and rng.randf() < 0.025
			if miss:
				# a fallen block: dark hole, a chunk of it on the floor below
				box(Vector3(cx, y, WALL_Z - 0.32), Vector3(w - 0.08, ch - 0.08, 0.1), mat(Color("#1E1B18")), Vector3.ZERO, 0.02, false)
				_bb(Transform3D.IDENTITY, Vector3(cx + rng.randf_range(-0.4, 0.4), 0.15, WALL_Z + 0.5 + rng.randf() * 0.4), Vector3(w * 0.6, ch * 0.7, 0.36), _stone(_stone_col(0.1), stone_b.darkened(0.1)), Vector3(rng.randf() * 0.3, rng.randf() * TAU, 0.2), 0.05, 0.03)
				continue
			_wall_block(cx, y, w, r, ch)
	# coping and merlons along the top
	var x2 := -15.0
	while x2 < 15.0:
		if absf(x2 + 0.5) > 2.9 and not (absf(x2 + 0.5) > 7.2 and absf(x2 + 0.5) < 11.8):
			_bb(Transform3D.IDENTITY, Vector3(x2 + 0.5, WALL_H + 0.08, WALL_Z - 0.2), Vector3(1.02, 0.18, 0.8), _stone(_stone_col(0.05), _stone_col(-0.08)), Vector3.ZERO, 0.04)
		x2 += 1.0
	x2 = -14.6
	while x2 < 14.6:
		if absf(x2) > 3.4 and not (absf(x2) > 7.0 and absf(x2) < 12.0):
			_bb(Transform3D.IDENTITY, Vector3(x2, WALL_H + 0.62, WALL_Z - 0.3), Vector3(0.95, 0.9, 0.6), _stone(_stone_col(0.06, Vector3(x2, WALL_H, 0)), _stone_col(-0.06, Vector3(x2, WALL_H, 0))), Vector3(0, rng.randf_range(-0.04, 0.04), 0), 0.06, 0.025)
		x2 += 1.65

func _wall_block(cx: float, y: float, w: float, r: int, ch := COURSE) -> void:
	var c := _stone_col(0.0, Vector3(cx, y, 0))
	var lo := c.darkened(0.06)
	var hi := c.lightened(0.06)
	if y < 1.0:
		lo = c.lerp(Color("#4E6A30"), clampf(0.75 - y * 0.6, 0.0, 0.75))          # moss on the bottom courses
	for tx in torch_x:
		var d := absf(cx - float(tx))
		if d < 1.1 and y > 2.6 and y < 5.0:
			var k: float = clampf(1.0 - d / 1.1, 0.0, 1.0) * clampf(1.0 - (y - 3.0) / 2.2, 0.25, 1.0)
			lo = lo.lerp(Color("#1C1814"), k * 0.85)          # soot above the torches
			hi = hi.lerp(Color("#3A322A"), k * 0.7)
	var m = _stone(lo, hi)
	var z := WALL_Z - 0.25 + rng.randf_range(-0.03, 0.03)
	if rng.randf() < 0.06 and w > 1.0:
		# cracked block: two halves with a slanted gap
		var w1 := w * rng.randf_range(0.4, 0.6)
		_bb(Transform3D.IDENTITY, Vector3(cx - w * 0.5 + w1 * 0.5 - 0.02, y, z), Vector3(w1 - 0.07, ch - 0.06, 0.5), m, Vector3(0, 0, 0.05), 0.04, 0.015, true, 1)
		_bb(Transform3D.IDENTITY, Vector3(cx + w1 * 0.5 + 0.02, y - 0.01, z + 0.02), Vector3(w - w1 - 0.07, ch - 0.07, 0.5), m, Vector3(0, 0.02, -0.04), 0.04, 0.015, true, 1)
	else:
		# round 7: a deeper raked joint (0.055) and a little more set and tilt
		_bb(Transform3D.IDENTITY, Vector3(cx, y, z), Vector3(w - 0.055, ch - 0.055, 0.5), m, Vector3(0, rng.randf_range(-0.02, 0.02), rng.randf_range(-0.015, 0.015)), 0.04, 0.018, true, 1)

# ---- gatehouse, portcullis and the sunlit inner yard -----------------------------------------
const GATE_R := 1.6
const GATE_SPRING := 3.2
const GZ := -9.75

func _arch_top(x: float, r: float) -> float:
	return GATE_SPRING + sqrt(maxf(r * r - x * x, 0.0)) if absf(x) < r else -1.0

func _gatehouse() -> void:
	var mortar := mat(Color("#4A4036"))
	box(Vector3(-2.25, 3.2, GZ - 0.45), Vector3(1.3, 6.4, 0.5), mortar, Vector3.ZERO, 0.02)
	box(Vector3(2.25, 3.2, GZ - 0.45), Vector3(1.3, 6.4, 0.5), mortar, Vector3.ZERO, 0.02)
	box(Vector3(0, 5.75, GZ - 0.45), Vector3(3.4, 1.3, 0.5), mortar, Vector3.ZERO, 0.02)
	var gcs := _courses(11 * COURSE)
	for r in gcs.size():
		var y: float = gcs[r][0]
		var ch: float = gcs[r][1]
		var x := -3.0 + rng.randf() * 0.3
		while x < 3.0:
			var w: float = [0.42, 0.5, 0.58, 0.66, 0.5, 0.74][rng.randi() % 6]
			w = minf(w, 3.0 - x)
			var cx := x + w * 0.5
			x += w
			if w < 0.25:
				continue
			# keep clear of the arch and its ring of wedge stones
			var xn := clampf(0.0, cx - w * 0.5, cx + w * 0.5)
			if absf(xn) < GATE_R + 0.48 and y - ch * 0.5 < _arch_top(xn, GATE_R + 0.48):
				continue
			var c := _stone_col(-0.04, Vector3(cx, y, 0))
			var lo := c.darkened(0.12)
			if y < 1.0:
				lo = c.lerp(Color("#4E6A30"), clampf(0.7 - y * 0.6, 0.0, 0.7))
			_bb(Transform3D.IDENTITY, Vector3(cx, y, GZ - 0.2 + rng.randf_range(-0.02, 0.02)), Vector3(w - 0.05, ch - 0.05, 0.42), _stone(lo, c.lightened(0.05)), Vector3(0, 0, rng.randf_range(-0.012, 0.012)), 0.04, 0.018, true, 1)
	# wedge stones round the arch, a gold-crowned keystone
	var vm = _stone(Color("#A49886"), Color("#C8BCA6"))
	for i in 13:
		var a := PI * (i + 0.5) / 13.0
		var c := Vector3(cos(a) * (GATE_R + 0.25), GATE_SPRING + sin(a) * (GATE_R + 0.25), GZ - 0.15)
		var big := i == 6
		_bb(Transform3D.IDENTITY, c + (Vector3(cos(a), sin(a), 0) * 0.06 if big else Vector3.ZERO), Vector3(0.36 if not big else 0.5, 0.5 if not big else 0.66, 0.5), vm, Vector3(0, 0, a - PI * 0.5), 0.05, 0.015)
	ball(Vector3(0, GATE_SPRING + GATE_R + 0.58, GZ + 0.12), 0.24, mat(Color("#D9B44A"), Color("#FFE38A"), 4.5, 5.9, 0.3), Vector3(1, 1, 0.45), 14)
	# jambs (straight sides of the opening)
	for sx in [-1.0, 1.0]:
		for k in 6:
			var y := 0.27 + k * 0.54
			_bb(Transform3D.IDENTITY, Vector3(sx * (GATE_R + 0.22), y, GZ - 0.18), Vector3(0.44 if k % 2 else 0.5, 0.5, 0.52), vm, Vector3.ZERO, 0.05, 0.015)
	# gatehouse parapet: corbels, a projecting course and merlons
	for i in 9:
		_bb(Transform3D.IDENTITY, Vector3(-2.8 + i * 0.7, 6.45, GZ + 0.05), Vector3(0.28, 0.32, 0.5), _stone(Color("#8E8A84"), Color("#ADA89E")), Vector3.ZERO, 0.04)
	_bb(Transform3D.IDENTITY, Vector3(0, 6.75, GZ - 0.05), Vector3(6.4, 0.3, 0.85), _stone(Color("#9A9690"), Color("#BEB8AC")), Vector3.ZERO, 0.05)
	for i in 5:
		_bb(Transform3D.IDENTITY, Vector3(-2.6 + i * 1.3, 7.3, GZ - 0.05), Vector3(0.75, 0.8, 0.6), _stone(_stone_col(0.05), _stone_col(-0.08)), Vector3.ZERO, 0.06, 0.02)
	# passage: dark stone sides and ceiling
	var pm := mat(Color("#2A2622"), Color("#4A423A"), 0, 4.8, 0.95)
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * (GATE_R + 0.15), 2.4, GZ - 1.8), Vector3(0.3, 4.8, 3.0), pm, Vector3.ZERO, 0.03)
	box(Vector3(0, 4.95, GZ - 1.8), Vector3(3.6, 0.3, 3.0), pm, Vector3.ZERO, 0.03)
	# portcullis: half raised, iron grid with spiked feet, on two chains
	var iron := mat(Color("#2E2E34"), Color("#55555E"), 2, 5, 0.42)
	var bot := 2.25
	for i in 7:
		var x := -1.35 + i * 0.45
		var top := _arch_top(x, GATE_R) + 0.6
		var h := top - bot
		box(Vector3(x, bot + h * 0.5, GZ - 0.52), Vector3(0.09, h, 0.09), iron, Vector3.ZERO, 0.02)
		cyl(Vector3(x, bot - 0.12, GZ - 0.52), 0.045, 0.0, 0.26, iron, 6)
	for y in [bot + 0.15, bot + 0.85, bot + 1.55]:
		var dy := maxf(y - GATE_SPRING, 0.0)
		var hw := sqrt(maxf(GATE_R * GATE_R - dy * dy, 0.0))
		box(Vector3(0, y, GZ - 0.58), Vector3(hw * 2.0 - 0.1, 0.1, 0.06), iron, Vector3.ZERO, 0.02)
	for sx in [-1.0, 1.0]:
		_chain(Vector3(sx * 1.15, bot + 1.6, GZ - 0.44), Vector3(sx * 1.15, _arch_top(1.15, GATE_R) - 0.02, GZ - 0.44), 0.055, iron)

func _inner_yard() -> void:
	# beyond the passage: a courtyard still in full sun, glowing warm through the gate
	var lit := mat(Color("#D8A06A"), Color("#FFD8A0"), -0.5, 7.0, 0.9, Color(1.0, 0.66, 0.36), 0.55)
	var shade := mat(Color("#8A6A58"), Color("#B8906E"), 0, 6, 0.9, Color(1.0, 0.6, 0.35), 0.18)
	box(Vector3(0, 3.5, -17.2), Vector3(10.0, 7.0, 0.6), lit, Vector3.ZERO, 0.05, false)
	box(Vector3(-4.6, 3.0, -14.6), Vector3(0.6, 6.0, 5.0), shade, Vector3.ZERO, 0.05, false)
	box(Vector3(4.6, 3.0, -14.6), Vector3(0.6, 6.0, 5.0), lit, Vector3.ZERO, 0.05, false)
	# a door, a window with a lantern glow, a flower box and a little tree
	box(Vector3(-0.9, 1.1, -16.85), Vector3(1.2, 2.2, 0.12), mat(Color("#5A3A24"), Color("#7A5232"), 0, 2.2, 0.8, Color(0.6, 0.35, 0.15), 0.25), Vector3.ZERO, 0.03, false)
	box(Vector3(1.4, 2.0, -16.85), Vector3(0.9, 1.0, 0.1), glowmat(Color(1.0, 0.72, 0.35), 1.6), Vector3.ZERO, 0.02, false)
	box(Vector3(1.4, 1.45, -16.75), Vector3(1.1, 0.2, 0.3), mat(Color("#7A4A2A"), Color("#9A6A42"), 0, 2, 0.8, Color(1, 0.6, 0.3), 0.3), Vector3.ZERO, 0.02, false)
	for k in 5:
		ball(Vector3(1.0 + k * 0.2, 1.62, -16.7), 0.09, mat(Color("#E04848"), Color("#FF8A6A"), 0, 2, 0.6, Color(1, 0.3, 0.2), 0.6), Vector3.ONE, 6, Vector3.ZERO, false)
	cyl(Vector3(0.6, 1.0, -15.4), 0.08, 0.1, 2.0, mat(Color("#5A3E26"), Color("#7A5636"), 0, 2, 0.9, Color(0.6, 0.35, 0.2), 0.3), 6, Vector3.ZERO, false)
	ball(Vector3(0.6, 2.4, -15.4), 0.8, mat(Color("#5E8A30"), Color("#B8D060"), 1.6, 3.2, 0.8, Color(0.6, 0.7, 0.2), 0.45), Vector3(1, 0.9, 1), 12, Vector3.ZERO, false)
	_pools.append([Vector3(0, 0, -14.2), 4.0])
	_pools.append([Vector3(0, 0, -12.4), 1.6])

## Chain of oval links from a to b, each turned 90 degrees from the last.
func _chain(a: Vector3, b: Vector3, lr: float, m: Material) -> void:
	var d := (b - a)
	var n := int(d.length() / (lr * 2.6)) + 1
	var dn := d.normalized()
	var p1 := dn.cross(Vector3.FORWARD if absf(dn.z) < 0.9 else Vector3.RIGHT).normalized()
	var p2 := dn.cross(p1).normalized()
	var tm := _torm(lr * 0.55, lr, 10, 5)
	for i in n:
		var up := p1 if i % 2 == 0 else p2
		var bs := Basis(dn, up, dn.cross(up)) * Basis.from_scale(Vector3(1.6, 1, 1))
		var mi := _place(tm, m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		mi.transform = Transform3D(bs, a + d * (float(i) + 0.5) / float(n))

func _winch(at: Vector3) -> void:
	var T0 := Transform3D(Basis.IDENTITY, at)
	var wood := mat(Color("#5E4028"), Color("#8A6440"), 0, 2, 0.85)
	var iron := mat(Color("#2E2E34"), Color("#55555E"), 0, 2, 0.42)
	for sx in [-1.0, 1.0]:
		_bb(T0, Vector3(sx * 0.55, 0.65, 0), Vector3(0.14, 1.3, 0.14), wood, Vector3(0, 0, sx * 0.12))
		_bb(T0, Vector3(sx * 0.6, 0.06, 0), Vector3(0.18, 0.12, 0.9), wood)
		_pm(T0, _cylm(0.3, 0.3, 0.08, 14), Vector3(sx * 0.62, 1.1, 0), wood, Vector3(0, 0, PI * 0.5))
		for k in 4:
			_bb(T0, Vector3(sx * 0.68, 1.1, 0), Vector3(0.05, 0.85, 0.06), wood, Vector3(k * PI * 0.25, 0, 0))
	_pm(T0, _cylm(0.17, 0.17, 1.0, 14), Vector3(0, 1.1, 0), wood, Vector3(0, 0, PI * 0.5))
	for k in 6:
		_pm(T0, _torm(0.15, 0.2, 12, 5), Vector3(-0.3 + k * 0.12, 1.1, 0), iron, Vector3(0, 0, PI * 0.5))
	_bb(T0, Vector3(0.82, 1.1, 0.0), Vector3(0.05, 0.05, 0.5), iron)
	_bb(T0, Vector3(0.82, 1.1, 0.25), Vector3(0.28, 0.06, 0.06), iron)
	# chain up to a pulley under the gatehouse parapet
	var pul := Vector3(-2.95, 5.0, GZ + 0.15)
	cyl(pul, 0.22, 0.22, 0.08, iron, 14, Vector3(PI * 0.5, 0, 0))
	box(pul + Vector3(0, 0.2, -0.12), Vector3(0.12, 0.4, 0.25), iron, Vector3.ZERO, 0.02)
	_chain(at + Vector3(0.05, 1.3, 0.0), pul + Vector3(0, -0.2, 0), 0.06, iron)

func _torch(at: Vector3) -> void:
	var iron := mat(Color("#2A2A30"), Color("#4A4A54"), 2, 4, 0.45)
	box(at + Vector3(0, -0.35, 0.02), Vector3(0.22, 0.5, 0.06), iron, Vector3.ZERO, 0.02)
	box(at + Vector3(0, -0.2, 0.18), Vector3(0.06, 0.06, 0.34), iron, Vector3(0.5, 0, 0), 0.02)
	torus(at + Vector3(0, 0.0, 0.32), 0.07, 0.11, iron, Vector3.ZERO, 12)
	cyl(at + Vector3(0, 0.02, 0.33), 0.08, 0.05, 0.5, mat(Color("#4A3020"), Color("#6A4428"), 2.5, 3.2, 0.8), 8)
	cyl(at + Vector3(0, 0.27, 0.33), 0.1, 0.085, 0.1, mat(Color("#2A1E16"), Color("#3A2A1E"), 0, 5, 0.9, Color(1.0, 0.4, 0.1), 0.6), 8)
	var fl := ball(at + Vector3(0, 0.48, 0.34), 0.15, glowmat(Color(1.0, 0.55, 0.18), 5.5), Vector3(1, 1.7, 1), 10, Vector3.ZERO, false)
	sway(fl, 2, 0.12, 9.0)
	# a real warm light on every platform (only these two, no shadows), so the
	# torch throws a flickering pool over the stones; the kit flickers `lamps`
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.28)
	l.light_energy = 3.4
	l.omni_range = 5.0
	l.omni_attenuation = 1.0
	l.shadow_enabled = false
	l.light_specular = 0.35
	l.position = at + Vector3(0, 0.45, 0.75)
	add_child(l)
	lamps.append([l, 3.4])

# ---- banners: one cloth mesh for both, waving in the shader -------------------------------
func _banners() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 10
	var ny := 18
	var W := 1.8
	var H := 2.8
	for bx in [-5.4, 5.4]:
		var col: Color = (Color("#C02A34") if bx < 0 else Color("#2A62C8")).srgb_to_linear()
		var o := Vector3(bx, 4.75, WALL_Z + 0.32)
		for j in ny:
			for i in nx:
				var q: Array = []
				for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u := float(i + c.x) / nx
					var v := float(j + c.y) / ny
					q.append([o + Vector3((u - 0.5) * W, -v * H, 0), Vector2(u, v)])
				for t in [[0, 1, 2], [0, 2, 3]]:
					for k in t:
						st.set_color(col)
						st.set_normal(Vector3(0, 0, 1))
						st.set_uv(q[k][1])
						st.add_vertex(q[k][0])
		# rod with gold finials, and iron brackets into the wall
		cyl(o + Vector3(0, 0.04, 0), 0.05, 0.05, W + 0.4, mat(Color("#6A4A2A"), Color("#8A6440"), 4, 5, 0.6), 8, Vector3(0, 0, PI * 0.5))
		for sx in [-1.0, 1.0]:
			ball(o + Vector3(sx * (W * 0.5 + 0.22), 0.04, 0), 0.08, mat(Color("#D9B44A"), Color("#FFE38A"), 4, 5, 0.3), Vector3.ONE, 8)
			box(o + Vector3(sx * W * 0.42, 0.04, -0.17), Vector3(0.05, 0.05, 0.34), mat(Color("#2A2A30")), Vector3.ZERO, 0.01)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = BANNER
	m.set_shader_parameter("aspect", H / W)
	_stage(m)
	mi.material_override = m
	add_child(mi)

# ---- towers --------------------------------------------------------------------------------
func _tower(at: Vector3, r: float, h: float, roof: Color) -> void:
	var core := mat(Color("#6E6252"), Color("#807262"), 0, h, 0.95)
	cyl(at + Vector3(0, h * 0.5, 0), r * 0.96, r * 0.98, h, core, 20)
	var n := 18
	var courses := int(h / COURSE)
	var face := 1.0 if at.x < 0 else -1.0       # side that looks into the courtyard
	var slit_a: Array = [PI * 0.5 + face * 0.35, PI * 0.5 + face * 1.1]
	# round 7: smaller stones in varied courses, each course laid round the
	# drum in stones of mixed length; arrow slits in two height bands with a
	# sill and lintel stone at each end
	var bands := [Vector2(2.9, 4.6), Vector2(5.8, 7.5)]
	var slit_w := 0.36
	var cs := _courses(courses * COURSE)
	for cI in cs.size():
		var y: float = cs[cI][0]
		var ch: float = cs[cI][1]
		var rr := r + (0.12 if y < 1.1 else 0.0)
		var in_band := false
		var near_band := false
		for bd: Vector2 in bands:
			if y > bd.x and y < bd.y:
				in_band = true
			elif y > bd.x - 0.3 and y < bd.y + 0.3:
				near_band = true
		var circ := TAU * rr
		var ws := []
		var tot := 0.0
		while tot < circ - 0.3:
			var w: float = [0.48, 0.56, 0.64, 0.72, 0.84, 0.6][rng.randi() % 6]
			ws.append(w)
			tot += w
		var a0 := rng.randf() * TAU
		var acc := 0.0
		for w0 in ws:
			var bw: float = w0 * circ / tot
			var a := a0 + (acc + bw * 0.5) / rr
			acc += bw
			var p := at + Vector3(cos(a) * rr, y, sin(a) * rr)
			# blocks on the far side face away from every fight camera and hide
			# behind the core: leave them out
			var on := Vector3(cos(a), 0, sin(a))
			if on.dot(Vector3(-5.0, 4.0, 13.0) - p) < -0.8 and on.dot(Vector3(5.0, 4.0, 13.0) - p) < -0.8:
				continue
			var slit := false
			for sa in slit_a:
				var da := absf(wrapf(a - float(sa), -PI, PI))
				if da * rr < bw * 0.5 + slit_w * 0.5 and (in_band or near_band):
					slit = true
			var c := _stone_col(0.02, p)
			var lo := c.darkened(0.12)
			if y < 1.0:
				lo = c.lerp(Color("#4E6A30"), clampf(0.7 - y * 0.6, 0.0, 0.7))
			var m = _stone(lo, c.lightened(0.04))
			var rot := Vector3(0, -a + PI * 0.5, rng.randf_range(-0.012, 0.012))
			if slit:
				if in_band:
					# arrow slit: stones either side leave a dark gap down the middle
					var tg := Vector3(-sin(a), 0, cos(a))
					for sd in [-1.0, 1.0]:
						var sa2: float = a + sd * (slit_w * 0.5 + 0.16) / rr
						_bb(Transform3D.IDENTITY, at + Vector3(cos(sa2) * rr, y, sin(sa2) * rr), Vector3(0.3, ch - 0.05, 0.5), m, Vector3(0, -sa2 + PI * 0.5, 0), 0.035, 0.012, true, 2)
				continue
			_bb(Transform3D.IDENTITY, p, Vector3(bw - 0.04, ch - 0.045, 0.5), m, rot, 0.04, 0.016, true, 2)
	for sa in slit_a:
		for bd: Vector2 in bands:
			for yy in [bd.x - 0.2, bd.y + 0.2]:
				var p2 := at + Vector3(cos(sa) * (r + 0.05), yy, sin(sa) * (r + 0.05))
				_bb(Transform3D.IDENTITY, p2, Vector3(1.05, 0.36, 0.56), _stone(Color("#A89070"), Color("#CDB896")), Vector3(0, -float(sa) + PI * 0.5, 0), 0.05, 0.01, true, 1)
	# corbels, a projecting parapet and merlons
	var top := courses * COURSE
	for k in n:
		var a := TAU * k / n
		_bb(Transform3D.IDENTITY, at + Vector3(cos(a) * (r + 0.12), top + 0.18, sin(a) * (r + 0.12)), Vector3(0.28, 0.36, 0.55), _stone(Color("#8E8A84"), Color("#ADA89E")), Vector3(0, -a + PI * 0.5, 0), 0.04)
	for k in n:
		var a := TAU * (k + 0.5) / n
		var rr := r + 0.32
		_bb(Transform3D.IDENTITY, at + Vector3(cos(a) * rr, top + 0.55, sin(a) * rr), Vector3(TAU * rr / n - 0.05, 0.38, 0.5), _stone(_stone_col(0.05), _stone_col(-0.08)), Vector3(0, -a + PI * 0.5, 0), 0.05, 0.015)
	for k in 9:
		var a := TAU * (k + 0.25) / 9.0
		var rr := r + 0.32
		_bb(Transform3D.IDENTITY, at + Vector3(cos(a) * rr, top + 1.12, sin(a) * rr), Vector3(0.9, 0.78, 0.5), _stone(_stone_col(0.05), _stone_col(-0.08)), Vector3(0, -a + PI * 0.5, 0), 0.06, 0.02)
	# a tiled cone roof: stepped rows and tile ribs catch the low sun
	var prof: Array = []
	var rows := 9
	var rh := 3.6
	for i in rows:
		var t0 := float(i) / rows
		var t1 := float(i + 1) / rows
		prof.append(Vector2(r * 1.12 * (1.0 - t0) + 0.12, top + 0.6 + rh * t0))
		prof.append(Vector2(r * 1.12 * (1.0 - t1) + 0.02, top + 0.6 + rh * t1 - 0.02))
	prof.append(Vector2(0.0, top + 0.6 + rh))
	_pm(Transform3D.IDENTITY, _lathe(prof, 36, 0.035), at, mat(roof.darkened(0.3), roof.lightened(0.12), top + 0.6, top + 0.6 + rh, 0.55))
	ball(at + Vector3(0, top + 0.6 + rh + 0.05, 0), 0.16, mat(Color("#D9B44A"), Color("#FFE38A"), 0, 20, 0.3), Vector3.ONE, 10)
	cyl(at + Vector3(0, top + rh + 1.4, 0), 0.04, 0.04, 1.5, mat(Color("#DDD8CC")), 6)
	var f := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(0.6, 1.0, 0.04)
	pr.left_to_right = 0.0
	f.mesh = pr
	f.material_override = mat(roof.lightened(0.1))
	f.position = at + Vector3(0.5, top + rh + 1.85, 0)
	f.rotation = Vector3(0, 0, -PI * 0.5)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	sway(f, 1, 0.3, 2.5)

# ---- well and cart ---------------------------------------------------------------------------
func _well(at: Vector3) -> void:
	var T0 := Transform3D(Basis.IDENTITY, at)
	cyl(at + Vector3(0, 0.5, 0), 1.0, 1.0, 1.0, mat(Color("#24201C")), 16)
	for cI in 2:
		for k in 12:
			var a := TAU * (k + (0.5 if cI % 2 else 0.0)) / 12.0
			var y := 0.25 + cI * 0.48
			var c := _stone_col(0.02)
			var lo := c.lerp(Color("#4E6A30"), 0.5) if cI == 0 else c.darkened(0.12)
			_bb(T0, Vector3(cos(a) * 1.12, y, sin(a) * 1.12), Vector3(0.56, 0.44, 0.34), _stone(lo, c), Vector3(0, -a + PI * 0.5, 0), 0.05, 0.02)
	for k in 12:
		var a := TAU * (k + 0.25) / 12.0
		_bb(T0, Vector3(cos(a) * 1.1, 1.05, sin(a) * 1.1), Vector3(0.6, 0.14, 0.5), _stone(Color("#9E9688"), Color("#C0B8A8")), Vector3(0, -a + PI * 0.5, 0), 0.04, 0.015)
	cyl(at + Vector3(0, 0.85, 0), 0.92, 0.92, 0.04, mat(Color("#1E3A4A"), Color("#2E5A6A"), 0, 2, 0.08), 18)
	var wood := mat(Color("#5E4028"), Color("#8A6440"), 0, 3.5, 0.85)
	for sx in [-1.0, 1.0]:
		_bb(T0, Vector3(sx * 1.05, 1.9, 0), Vector3(0.16, 1.9, 0.16), wood)
	_pm(T0, _cylm(0.1, 0.1, 2.3, 10), Vector3(0, 2.5, 0), wood, Vector3(0, 0, PI * 0.5))
	for k in 4:
		_pm(T0, _torm(0.09, 0.14, 10, 5), Vector3(-0.15 + k * 0.1, 2.5, 0), mat(Color("#B89A6A"), Color("#D8BA8A"), 0, 3, 0.9), Vector3(0, 0, PI * 0.5))
	_pm(T0, _cylm(0.015, 0.015, 0.9, 4), Vector3(0.0, 2.05, 0), mat(Color("#B89A6A")))
	# bucket on the rim
	var bk := mat(Color("#6A4A2A"), Color("#8A6440"), 1, 1.6, 0.8)
	_pm(T0, _lathe([Vector2(0.15, 0.0), Vector2(0.19, 0.32), Vector2(0.0, 0.32)], 12, 0.04), Vector3(0.75, 1.12, 0.6), bk)
	_pm(T0, _torm(0.17, 0.2, 12, 5), Vector3(0.75, 1.36, 0.6), mat(Color("#2E2E34")))
	# shingled roof: two sloped boards of tile rows
	var tile := mat(Color("#8A3A26"), Color("#C8664A"), 2.6, 3.6, 0.75)
	for sz in [-1.0, 1.0]:
		for row in 4:
			var t := float(row) / 4.0
			_bb(T0, Vector3(0, 3.55 - t * 0.85, sz * (0.12 + t * 0.95)), Vector3(2.9, 0.08, 0.36), tile, Vector3(sz * 0.72, 0, 0), 0.03, 0.01)
	_bb(T0, Vector3(0, 3.62, 0), Vector3(3.0, 0.14, 0.16), wood)

func _cart(T0: Transform3D) -> void:
	var wood := mat(Color("#6A4A2C"), Color("#9A7246"), 0, 1.4, 0.85)
	var dark := mat(Color("#4A3220"), Color("#6A4A2C"), 0, 1.2, 0.85)
	var iron := mat(Color("#2E2E34"), Color("#55555E"), 0, 1.5, 0.45)
	# tipped toward the broken side (+z), its axle end resting on a stone
	var Tc := T0 * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, -0.07, 0))
	_bb(Tc, Vector3(0, 0.78, 0), Vector3(2.2, 0.1, 1.25), dark)
	for k in 5:
		_bb(Tc, Vector3(-0.88 + k * 0.44, 0.85, 0), Vector3(0.4, 0.05, 1.25), wood, Vector3(0, 0, rng.randf_range(-0.02, 0.02)), 0.015)
	for sz in [-1.0, 1.0]:
		for k in 2:
			_bb(Tc, Vector3(0, 1.0 + k * 0.17, sz * 0.6), Vector3(2.2, 0.14, 0.05), wood, Vector3.ZERO, 0.015)
		_bb(Tc, Vector3(1.0, 1.08, sz * 0.6), Vector3(0.07, 0.45, 0.07), dark)
		_bb(Tc, Vector3(-1.0, 1.08, sz * 0.6), Vector3(0.07, 0.45, 0.07), dark)
	_bb(Tc, Vector3(-1.07, 1.08, 0), Vector3(0.05, 0.4, 1.2), wood, Vector3.ZERO, 0.015)
	for sz in [-1.0, 1.0]:
		_bb(Tc, Vector3(1.85, 0.42, sz * 0.38), Vector3(1.8, 0.07, 0.07), dark, Vector3(0, 0, -0.42), 0.02)
	_pm(Tc, _cylm(0.05, 0.05, 1.5, 6), Vector3(0, 0.55, 0), iron, Vector3(PI * 0.5, 0, 0))
	# intact wheel on the far side
	_wheel(Tc * Transform3D(Basis.IDENTITY, Vector3(0, 0.55, -0.72)), wood, dark, iron, false)
	# broken wheel lying on the ground, a stone propping the axle
	_wheel(T0 * Transform3D(Basis(Vector3.RIGHT, -1.35) * Basis(Vector3.UP, 0.4), Vector3(0.75, 0.16, 1.4)), wood, dark, iron, true)
	_bb(T0, Vector3(0, 0.2, 0.68), Vector3(0.42, 0.36, 0.42), _stone(_stone_col(0.1), _stone_col()), Vector3(0, 0.3, 0), 0.08, 0.04)
	# cargo: sacks tied with rope
	var sack := mat(Color("#B8986A"), Color("#D8C090"), 0.8, 1.5, 0.95)
	_pm(Tc, _ballm(0.32, 10), Vector3(-0.5, 1.1, 0.2), sack, Vector3(0.2, 0.4, 0), Vector3(1.3, 0.75, 1.0))
	_pm(Tc, _ballm(0.3, 10), Vector3(0.15, 1.08, -0.25), sack, Vector3(-0.1, 1.2, 0), Vector3(1.3, 0.7, 1.0))
	_pm(Tc, _torm(0.08, 0.12, 10, 5), Vector3(-0.08, 1.12, 0.2), mat(Color("#7A5A3A")), Vector3(0, 0, PI * 0.5))

func _wheel(T0: Transform3D, wood: Material, dark: Material, iron: Material, broken: bool) -> void:
	_pm(T0, _torm(0.5, 0.6, 24, 6), Vector3.ZERO, iron, Vector3(PI * 0.5, 0, 0))
	_pm(T0, _torm(0.44, 0.52, 24, 6), Vector3.ZERO, wood, Vector3(PI * 0.5, 0, 0))
	_pm(T0, _cylm(0.11, 0.11, 0.2, 10), Vector3.ZERO, dark, Vector3(PI * 0.5, 0, 0))
	for k in 8:
		var a := TAU * k / 8.0
		if broken and (k == 2 or k == 3 or k == 6):
			if k != 3:
				_bb(T0, Vector3(cos(a) * 0.18, sin(a) * 0.18, 0), Vector3(0.18, 0.05, 0.05), wood, Vector3(0, 0, a + 0.2), 0.01)
			continue
		_bb(T0, Vector3(cos(a) * 0.3, sin(a) * 0.3, 0), Vector3(0.4, 0.05, 0.05), wood, Vector3(0, 0, a), 0.01)

# ---- crates, barrels, rack, dummy, hay --------------------------------------------------------
func _crate(T0: Transform3D, s: float) -> void:
	# round 5: the right-hand props sit in the tower's blue shade; their wood and
	# iron are a step lighter and warmer so they still read there
	var cols := [Color("#A87648"), Color("#B88652"), Color("#9C6C40"), Color("#C2925C")]
	var iron := mat(Color("#44444C"), Color("#7A7A86"), 0, 2, 0.4, Color("#44444C"), BOUNCE_E)
	_bb(T0, Vector3(0, s * 0.5, 0), Vector3(s * 0.94, s * 0.94, s * 0.94), mat(Color("#523A24"), Color(-1, 0, 0), 0.0, 3.0, 0.7, Color("#523A24"), BOUNCE_E), Vector3.ZERO, 0.02)
	var pw := s / 3.0
	for k in 3:
		for f in 4:
			var b := Basis(Vector3.UP, f * PI * 0.5)
			var c: Color = cols[rng.randi() % cols.size()]
			_bb(T0 * Transform3D(b, Vector3.ZERO), Vector3(0, pw * (k + 0.5), s * 0.48), Vector3(s * 0.9, pw - 0.03, 0.05), mat(c.darkened(0.1), c, 0, 2, 0.85, c.darkened(0.1), BOUNCE_E), Vector3(0, 0, rng.randf_range(-0.01, 0.01)), 0.012)
		var c2: Color = cols[rng.randi() % cols.size()]
		_bb(T0, Vector3(-s / 3.0 + k * pw, s * 0.97, 0), Vector3(pw - 0.03, 0.05, s * 0.92), mat(c2.darkened(0.08), c2, 0, 2, 0.85, c2.darkened(0.08), BOUNCE_E), Vector3.ZERO, 0.012)
	# iron straps round the middle, angle irons on every corner, rivets
	for f in 4:
		var b := Basis(Vector3.UP, f * PI * 0.5)
		var Tf := T0 * Transform3D(b, Vector3.ZERO)
		_bb(Tf, Vector3(0, s * 0.5, s * 0.51), Vector3(s * 0.96, 0.07, 0.02), iron, Vector3.ZERO, 0.008)
		_bb(Tf, Vector3(s * 0.48, s * 0.5, s * 0.48), Vector3(0.09, s * 0.98, 0.09), iron, Vector3.ZERO, 0.01)
		for y in [0.18, 0.82]:
			_pm(Tf, _ballm(0.022, 6), Vector3(0.0, s * y, s * 0.51), iron)
	for z in [-1.0, 1.0]:
		_bb(T0, Vector3(0, s * 0.99, z * s * 0.3), Vector3(s * 0.98, 0.02, 0.07), iron, Vector3.ZERO, 0.008)

func _barrel(at: Vector3, s: float) -> void:
	var prof: Array = []
	for i in 7:
		var t := float(i) / 6.0
		prof.append(Vector2((0.32 + 0.07 * sin(t * PI)) * s, t * s))
	var c := Color("#A87044").lerp(Color("#BC8250"), rng.randf())
	var ry := rng.randf() * TAU
	var T0 := Transform3D(Basis(Vector3.UP, ry), at)
	_pm(T0, _lathe(prof, 28, 0.035), Vector3.ZERO, mat(c.darkened(0.25), c.lightened(0.05), at.y, at.y + s, 0.8, c.darkened(0.25), BOUNCE_E))
	var iron := mat(Color("#44444C"), Color("#7A7A86"), 0, 2, 0.4, Color("#44444C"), BOUNCE_E)
	for y in [0.1, 0.32, 0.68, 0.9]:
		var rr := (0.32 + 0.07 * sin(y * PI)) * s
		_pm(T0, _torm(rr - 0.01, rr + 0.03, 24, 4), Vector3(0, y * s, 0), iron)
	_pm(T0, _cylm(0.305 * s, 0.305 * s, 0.03, 20), Vector3(0, s * 0.98, 0), mat(Color("#74502E"), Color("#966A40"), 0, 2, 0.85, Color("#74502E"), BOUNCE_E))
	for k in 2:
		_bb(T0, Vector3(0, s * 1.0, (k - 0.5) * 0.18 * s), Vector3(0.6 * s, 0.01, 0.015), mat(Color("#2A1A10"), Color(-1, 0, 0), 0.0, 3.0, 0.7, Color("#2A1A10"), BOUNCE_E), Vector3.ZERO, 0.004)
	_pm(T0, _cylm(0.04, 0.04, 0.03, 8), Vector3(0.14 * s, s * 1.0, 0.1 * s), mat(Color("#3A2616"), Color(-1, 0, 0), 0.0, 3.0, 0.7, Color("#3A2616"), BOUNCE_E))

func _rack(T0: Transform3D) -> void:
	var wood := mat(Color("#7A5636"), Color("#A47C50"), 0, 1.6, 0.85, Color("#7A5636"), BOUNCE_E)
	for sx in [-1.0, 1.0]:
		_bb(T0, Vector3(sx * 0.8, 0.72, 0), Vector3(0.11, 1.44, 0.11), wood)
		_bb(T0, Vector3(sx * 0.8, 0.05, 0), Vector3(0.14, 0.1, 0.7), wood)
		_pm(T0, _ballm(0.07, 8), Vector3(sx * 0.8, 1.48, 0), wood)
	_bb(T0, Vector3(0, 1.25, 0.02), Vector3(1.7, 0.08, 0.12), wood)
	_bb(T0, Vector3(0, 0.22, 0.12), Vector3(1.7, 0.08, 0.24), wood)
	# four wooden practice swords leaning on the top rail
	var blade := mat(Color("#B89064"), Color("#D8B888"), 0.2, 1.4, 0.75, Color("#B89064"), BOUNCE_E)
	var grip := mat(Color("#6A3A24"), Color("#8A4A2E"), 0, 2, 0.8, Color("#6A3A24"), BOUNCE_E)
	for k in 4:
		var x := -0.55 + k * 0.37
		var Ts := T0 * Transform3D(Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.FORWARD, rng.randf_range(-0.06, 0.06)), Vector3(x, 0.26, 0.18))
		_bb(Ts, Vector3(0, 0.52, 0), Vector3(0.075, 0.9, 0.025), blade, Vector3.ZERO, 0.01)
		_pm(Ts, _cylm(0.0, 0.045, 0.1, 4), Vector3(0, 1.02, 0), blade, Vector3(0, PI * 0.25, 0), Vector3(1, 1, 0.35))
		_bb(Ts, Vector3(0, 0.06, 0), Vector3(0.24, 0.05, 0.05), grip, Vector3.ZERO, 0.012)
		_pm(Ts, _cylm(0.02, 0.022, 0.2, 6), Vector3(0, -0.07, 0), grip)
		_pm(Ts, _ballm(0.035, 6), Vector3(0, -0.19, 0), mat(Color("#C8A040"), Color("#E8C870"), 0, 2, 0.35, Color("#C8A040"), BOUNCE_E))
	# two round shields leaning against the posts
	_shield(T0 * Transform3D(Basis(Vector3.UP, 0.15) * Basis(Vector3.RIGHT, -0.25), Vector3(-1.15, 0.46, 0.25)), Color("#C83A34"), Color("#E8C04A"))
	_shield(T0 * Transform3D(Basis(Vector3.UP, -0.25) * Basis(Vector3.RIGHT, -0.22), Vector3(1.15, 0.46, 0.3)), Color("#2F64C8"), Color("#F0EADA"))
	# a pot helmet on the post top
	_pm(T0, _cylm(0.13, 0.15, 0.2, 12), Vector3(0.8, 1.6, 0), mat(Color("#6A6A74"), Color("#A8A8B4"), 1.5, 1.8, 0.35, Color("#6A6A74"), BOUNCE_E), Vector3(0.1, 0, 0.12))

func _shield(T0: Transform3D, c: Color, c2: Color) -> void:
	var face := mat(c.darkened(0.15), c, -1, 2, 0.75, c.darkened(0.15), BOUNCE_E)
	_pm(T0, _cylm(0.42, 0.42, 0.05, 20), Vector3.ZERO, face, Vector3(PI * 0.5, 0, 0))
	var st := mat(c2.darkened(0.1), c2, -1, 2, 0.7, c2.darkened(0.1), BOUNCE_E)
	_bb(T0, Vector3(0, 0, 0.03), Vector3(0.14, 0.8, 0.02), st, Vector3.ZERO, 0.006)
	_bb(T0, Vector3(0, 0, 0.03), Vector3(0.8, 0.14, 0.02), st, Vector3.ZERO, 0.006)
	_pm(T0, _torm(0.4, 0.45, 24, 5), Vector3.ZERO, mat(Color("#4A4A52"), Color("#7A7A86"), -1, 2, 0.4, Color("#4A4A52"), BOUNCE_E), Vector3(PI * 0.5, 0, 0))
	_pm(T0, _ballm(0.09, 10), Vector3(0, 0, 0.04), mat(Color("#C8A040"), Color("#FFE08A"), -1, 2, 0.3, Color("#C8A040"), BOUNCE_E), Vector3.ZERO, Vector3(1, 1, 0.6))

func _dummy(T0: Transform3D) -> void:
	var wood := mat(Color("#5E4028"), Color("#8A6440"), 0, 2.4, 0.85)
	var straw := mat(Color("#B8903E"), Color("#E8C870"), 0.6, 2.4, 0.95)
	var rope := mat(Color("#7A5A36"), Color("#9A7A50"), 0, 3, 0.9)
	_bb(T0, Vector3(0, 0.06, 0), Vector3(1.0, 0.1, 0.14), wood)
	_bb(T0, Vector3(0, 0.06, 0), Vector3(0.14, 0.1, 1.0), wood)
	_bb(T0, Vector3(0, 0.9, 0), Vector3(0.12, 1.8, 0.12), wood)
	_bb(T0, Vector3(0, 1.55, 0), Vector3(1.5, 0.1, 0.1), wood, Vector3(0, 0, 0.04))
	# straw arms bound with rope, tufts poking out of the ends
	for sx in [-1.0, 1.0]:
		_pm(T0, _cylm(0.09, 0.11, 0.55, 8), Vector3(sx * 0.55, 1.56, 0), straw, Vector3(0, 0, PI * 0.5))
		_pm(T0, _torm(0.095, 0.125, 10, 4), Vector3(sx * 0.55, 1.56, 0), rope, Vector3(0, 0, PI * 0.5))
		for q in 5:
			_pm(T0, _cylm(0.006, 0.01, 0.22, 3), Vector3(sx * 0.86, 1.56 + rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06)), straw, Vector3(rng.randf_range(-0.4, 0.4), 0, PI * 0.5 + sx * rng.randf_range(-0.4, 0.4)), Vector3.ONE, false)
	# sack body with a painted target, rope ties, a sack head and a pot helmet
	var sack := mat(Color("#B8986A"), Color("#DCC496"), 0.8, 2.4, 0.95)
	_pm(T0, _ballm(0.42, 14), Vector3(0, 1.22, 0), sack, Vector3.ZERO, Vector3(1.0, 1.25, 0.75))
	for y in [0.82, 1.62]:
		_pm(T0, _torm(0.14, 0.2, 12, 4), Vector3(0, y, 0), rope)
	var red := mat(Color("#C83A34"), Color("#E85A4A"), 1, 2, 0.7)
	_pm(T0, _torm(0.17, 0.24, 18, 4), Vector3(0, 1.26, 0.31), red, Vector3(PI * 0.5 - 0.15, 0, 0), Vector3(1, 0.4, 1))
	_pm(T0, _torm(0.06, 0.1, 14, 4), Vector3(0, 1.26, 0.32), mat(Color("#F0E8D8")), Vector3(PI * 0.5 - 0.15, 0, 0), Vector3(1, 0.4, 1))
	_pm(T0, _ballm(0.05, 8), Vector3(0, 1.26, 0.33), red)
	_pm(T0, _ballm(0.28, 12), Vector3(0, 1.98, 0), sack, Vector3.ZERO, Vector3(1, 1.05, 0.95))
	_pm(T0, _cylm(0.27, 0.3, 0.24, 14), Vector3(0, 2.2, 0), mat(Color("#3A3A42"), Color("#6A6A76"), 2.0, 2.4, 0.4), Vector3(0.08, 0, -0.18))
	for q in 7:
		var a := TAU * q / 7.0
		_pm(T0, _cylm(0.006, 0.01, 0.2, 3), Vector3(cos(a) * 0.12, 1.72, sin(a) * 0.12), straw, Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7), Vector3.ONE, false)

func _bale(T0: Transform3D) -> void:
	var c := Color("#C9A24A").lerp(Color("#D8B460"), rng.randf())
	_bb(T0, Vector3(0, 0.26, 0), Vector3(1.1, 0.52, 0.58), mat(c.darkened(0.25), c.lightened(0.12), T0.origin.y, T0.origin.y + 0.55, 0.95), Vector3.ZERO, 0.09, 0.03)
	for x in [-0.28, 0.28]:
		_bb(T0, Vector3(x, 0.26, 0), Vector3(0.035, 0.54, 0.6), mat(Color("#6A4A2A")), Vector3.ZERO, 0.01)
	var straw := mat(Color("#B8903E"), Color("#E8C870"), 0, 1.2, 0.95)
	for q in 8:
		_pm(T0, _cylm(0.006, 0.01, 0.24, 3), Vector3(rng.randf_range(-0.5, 0.5), 0.52, rng.randf_range(-0.26, 0.26)), straw, Vector3(rng.randf_range(-1.2, 1.2), rng.randf() * TAU, rng.randf_range(-1.2, 1.2)), Vector3.ONE, false)

# ---- floor --------------------------------------------------------------------------------------
## The kit floor shows only in the joints between the cobbles: it receives
## shadows but never casts them.
func _ground() -> void:
	super._ground()
	# round 5: our own floor: dark mossy grout under the cobbles, earth and grass
	# beyond them, blended over a ragged band at the pavement's edge
	ground_mat.shader = FLOOR
	ground_mat.set_shader_parameter("noise_tex", noise_tex)
	_stage(ground_mat)
	for c in get_children():
		if c is MeshInstance3D and c.material_override == ground_mat:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Weeds: along the wall foot and the courtyard edges as before, and now also
## tufts sprouting from the joints between the cobbles, never in the lane.
func _weed_skip(x: float, z: float) -> bool:
	if absf(z - 0.1) < 1.9 and absf(x) < 5.6:
		return true
	if z < -8.9 or absf(x) > 6.5 + sin(z * 1.7) * 0.8:
		return false
	if _pd(x, z) < 1.1:
		return true
	# round 6: the gutter, the kerb and the verge beyond have their own tufts
	if _field_e(x, z) < KERB_E[0] + 0.12:
		return true
	return _joint_d(x, z) > 0.012 or _patch.get_noise_2d(x * 2.0, z * 2.0) < 0.05

## Verge tufts: none on the kerb or in the gutter, a dense fringe at the kerb's
## foot, sparse on the worn dirt strip, thick in the turf beyond.
func _verge_skip(x: float, z: float) -> bool:
	if z < -9.6:
		return true
	# never spend tufts outside the wide shot
	if absf(x) > 0.62 * (16.0 - z) + 3.0:
		return true
	var e := _field_e(x, z)
	if e > KERB_E[2] - 0.02:
		return true
	var n := _patch.get_noise_2d(x * 2.4, z * 2.4)
	if e > KERB_E[2] - 0.22:
		return n < -0.35
	if e > -0.75 + n * 0.25:
		return n < 0.3
	return n < -0.6

## Front-left story prop: an iron-banded barrel tipped over against two fallen
## wall stones, a spill of red apples rolling out of its open end.
func _apple_barrel(at: Vector3) -> void:
	var T0 := Transform3D(Basis(Vector3.UP, -0.42), at)
	# two fallen wall stones, same bevelled stone as the towers
	var c := _stone_col(0.02)
	_bb(T0, Vector3(-0.74, 0.24, -0.44), Vector3(0.95, 0.48, 0.55), _stone(c.lerp(Color("#4E6A30"), 0.3).darkened(0.08), c.lightened(0.06)), Vector3(0.02, 0.15, 0.0), 0.06, 0.03)
	var c2 := _stone_col(0.04)
	_bb(T0, Vector3(-1.08, 0.2, 0.2), Vector3(0.72, 0.4, 0.48), _stone(c2.darkened(0.1), c2.lightened(0.04)), Vector3(0.0, 0.55, 0.2), 0.06, 0.03)
	_bb(T0, Vector3(0.3, 0.07, -0.52), Vector3(0.22, 0.14, 0.18), _stone(_stone_col(0.06), _stone_col()), Vector3(0.3, 0.7, 0.2), 0.03, 0.02)
	# the barrel lies on its side, axis along local +x, its far end against the stones
	var Lb := 0.95
	var Tb := T0 * Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.RIGHT, 0.3), Vector3(0.12, 0.33, 0.1))
	var staves := 15
	var rad := func(t: float) -> float: return 0.3 + 0.06 * sin(t * PI)
	var cols := [Color("#8A5A34"), Color("#9A6A3E"), Color("#7C5030"), Color("#A47446"), Color("#8E6038")]
	for k in staves:
		var a0 := TAU * (k + 0.04) / staves
		var a1 := TAU * (k + 0.96) / staves
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := 7
		var cw := 3
		var V: Array = []
		for i in rows:
			var t := float(i) / (rows - 1)
			var x := (t - 0.5) * Lb
			var row: Array = []
			for j in cw:
				var a := lerpf(a0, a1, float(j) / (cw - 1))
				var r: float = rad.call(t) * (1.0 + 0.012 * sin(float(k) * 2.7))
				row.append(Vector3(x, cos(a) * r, sin(a) * r))
			V.append(row)
		for i in rows - 1:
			for j in cw - 1:
				var p00: Vector3 = V[i][j]
				var p01: Vector3 = V[i][j + 1]
				var p10: Vector3 = V[i + 1][j]
				var p11: Vector3 = V[i + 1][j + 1]
				var o := ((p00 + p11) * 0.5 - Vector3((p00.x + p11.x) * 0.5, 0, 0)).normalized()
				_stave_tri(st, p00, p01, p11, o)
				_stave_tri(st, p00, p11, p10, o)
		st.generate_normals()
		var sc: Color = cols[k % cols.size()]
		_pm(Tb, st.commit(), Vector3.ZERO, mat(sc.darkened(0.2), sc.lightened(0.08), at.y, at.y + 0.75, 0.82))
	# dark inside, seen through the open end
	var inner := SurfaceTool.new()
	inner.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var t0 := float(i) / 4.0 * 0.6 + 0.4
		var t1 := float(i + 1) / 4.0 * 0.6 + 0.4
		for k in staves:
			var a0 := TAU * k / staves
			var a1 := TAU * (k + 1) / staves
			var r0: float = rad.call(t0) - 0.025
			var r1: float = rad.call(t1) - 0.025
			var q0 := Vector3((t0 - 0.5) * Lb, cos(a0) * r0, sin(a0) * r0)
			var q1 := Vector3((t0 - 0.5) * Lb, cos(a1) * r0, sin(a1) * r0)
			var q2 := Vector3((t1 - 0.5) * Lb, cos(a1) * r1, sin(a1) * r1)
			var q3 := Vector3((t1 - 0.5) * Lb, cos(a0) * r1, sin(a0) * r1)
			var inw := -Vector3(0, cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5))
			_stave_tri(inner, q0, q1, q2, inw)
			_stave_tri(inner, q0, q2, q3, inw)
	inner.generate_normals()
	_pm(Tb, inner.commit(), Vector3.ZERO, mat(Color("#1C120C"), Color("#3A2616"), at.y, at.y + 0.7, 0.9))
	# closed head at the far end, a thick rim at the open end
	_pm(Tb, _cylm(0.29, 0.29, 0.03, 18), Vector3(-Lb * 0.5 + 0.03, 0, 0), mat(Color("#6A4428"), Color("#8A5E38"), at.y, at.y + 0.7, 0.85), Vector3(0, 0, PI * 0.5))
	_pm(Tb, _torm(0.27, 0.305, 20, 4), Vector3(Lb * 0.5, 0, 0), mat(Color("#5A3A20"), Color("#8A6040"), at.y, at.y + 0.7, 0.85), Vector3(0, 0, PI * 0.5))
	# iron hoops, smooth tori sitting proud of the staves
	var iron := mat(Color("#2A2A30"), Color("#5C5C66"), at.y, at.y + 0.75, 0.38)
	for t in [0.06, 0.27, 0.73, 0.94]:
		var r: float = rad.call(t)
		_pm(Tb, _torm(r - 0.005, r + 0.022, 22, 5), Vector3((t - 0.5) * Lb, 0, 0), iron, Vector3(0, 0, PI * 0.5))
	# apples: three in the mouth, a trail rolling out toward the lane
	var mouth: Vector3 = Tb * Vector3(Lb * 0.5, 0, 0)
	var red := [mat(Color("#9A1414"), Color("#E8402E"), at.y, at.y + 0.2, 0.32), mat(Color("#B01E18"), Color("#F0603A"), at.y, at.y + 0.2, 0.32)]
	var green := mat(Color("#5A8A1E"), Color("#C8D84A"), at.y, at.y + 0.2, 0.35)
	var stem := mat(Color("#3A2614"), Color("#5A3A1E"), 0, 1, 0.8)
	var leaf := mat(Color("#2E6A1E"), Color("#5EA03A"), 0, 1, 0.6)
	var spots := [Vector3(-0.14, 0.0, -0.08), Vector3(-0.06, 0.0, 0.1), Vector3(-0.1, 0.0, 0.01),
		Vector3(0.25, 0, 0.05), Vector3(0.42, 0, 0.22), Vector3(0.36, 0, -0.12), Vector3(0.6, 0, 0.1), Vector3(0.75, 0, 0.36),
		Vector3(0.92, 0, 0.05), Vector3(1.1, 0, 0.3), Vector3(1.32, 0, 0.18), Vector3(0.55, 0, 0.42)]
	var bx: Vector3 = (Tb.basis * Vector3.RIGHT)
	bx.y = 0.0
	bx = bx.normalized()
	var bz := bx.cross(Vector3.UP)
	for i in spots.size():
		var sp: Vector3 = spots[i]
		var r := rng.randf_range(0.068, 0.082)
		var p: Vector3
		if i < 3:
			# resting on the staves just inside the mouth, the third on top
			p = mouth + bx * sp.x + bz * sp.z * 0.8
			p.y = at.y + 0.075 + r + (0.12 if i == 2 else 0.0)
		else:
			p = mouth + bx * sp.x + bz * sp.z
			p.y = at.y + r + 0.035
		var am: Material = green if i == 5 or i == 9 else red[i % 2]
		var rot := Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
		var ab := Basis.from_euler(rot)
		_place(_apple_mesh(), am, p, rot, Vector3(r, r * 0.92, r) / 0.08, false)
		var top := p + ab * Vector3(0, r * 0.82, 0)
		_place(_cylm(0.006, 0.009, 0.05, 5), stem, top + ab * Vector3(0.0, 0.02, 0.0), rot + Vector3(0.25, 0, 0.15))
		if i % 3 == 0:
			_place(_ballm(0.03, 6), leaf, top + ab * Vector3(0.028, 0.012, 0.0), rot, Vector3(1.0, 0.18, 0.5))

func _stave_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

## An apple: a smooth sphere with a dimple at the stem and a softer one below.
static var _apple: ArrayMesh
func _apple_mesh() -> ArrayMesh:
	if _apple:
		return _apple
	var sp := SphereMesh.new()
	sp.radius = 0.08
	sp.height = 0.16
	sp.radial_segments = 12
	sp.rings = 6
	var arr := sp.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var rr := Vector2(p.x, p.z).length() / 0.08
		var dimple := exp(-pow(rr / 0.35, 2.0))
		if p.y > 0.0:
			p.y -= dimple * 0.03 * (p.y / 0.08)
		else:
			p.y += dimple * 0.015 * (-p.y / 0.08)
		p.x *= 1.0 + 0.04 * (p.y / 0.08)
		p.z *= 1.0 + 0.04 * (p.y / 0.08)
		v[i] = p
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	_apple = st.commit()
	return _apple

var _puddle_c := Vector3.ZERO
var _puddle_r := Vector2.ZERO
const PUDDLE_Y := 0.035
## The puddle (round 7): its own soft transparent sheet of water (one draw),
## an irregular noise-edged pool sunk below the cobble tops so the rim stones
## poke through. It thins out over a broken margin to nothing (no ring); the
## damp, darkened cobbles round it come from castle_cobble (puddle uniforms).
func _puddle(at: Vector3, r: Vector2) -> void:
	_puddle_c = at
	_puddle_r = r
	var b := Basis(Vector3.UP, 0.25)
	var c := at + Vector3(0, PUDDLE_Y, 0)
	var n := 48
	var rf := [0.0, 0.4, 0.7, 0.88, 1.02, 1.16]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for k in rf.size():
		var ring: Array = []
		for i in n:
			var a := TAU * i / n
			var w := 1.0 + 0.16 * _patch.get_noise_2d(cos(a) * 3.0 + 40.0, sin(a) * 3.0) * 2.0 + 0.05 * sin(a * 7.0)
			ring.append(c + b * Vector3(cos(a) * r.x * w * rf[k], 0, sin(a) * r.y * w * rf[k]))
		pts.append(ring)
	for k in rf.size() - 1:
		for i in n:
			var j := (i + 1) % n
			var q := [[pts[k][i], rf[k]], [pts[k][j], rf[k]], [pts[k + 1][j], rf[k + 1]], [pts[k + 1][i], rf[k + 1]]]
			for t in [[0, 2, 1], [0, 3, 2]]:
				for kk in t:
					st.set_uv(Vector2(float(q[kk][1]) / 1.16, 0.0))
					st.set_normal(Vector3.UP)
					st.add_vertex(q[kk][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = PUDDLE_SH
	var sk: Dictionary = T.get("sky", {})
	m.set_shader_parameter("sky_hi", sk.get("zenith", Color("#3C78D0")))
	m.set_shader_parameter("sky_lo", sk.get("horizon", Color("#FFC58A")))
	m.set_shader_parameter("sun_dir", sk.get("sun_dir", Vector3(0.86, 0.26, 0.44)))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	mi.set_meta("no_contact", true)
	add_child(mi)

## How far a point is from the puddle, in units of its radius (1 = the rim).
func _pd(x: float, z: float) -> float:
	var d := Basis(Vector3.UP, -0.25) * Vector3(x - _puddle_c.x, 0, z - _puddle_c.z)
	var a := atan2(d.z / _puddle_r.y, d.x / _puddle_r.x)
	var w := 1.0 + 0.16 * _patch.get_noise_2d(cos(a) * 3.0 + 40.0, sin(a) * 3.0) * 2.0 + 0.05 * sin(a * 7.0)
	return Vector2(d.x / _puddle_r.x, d.z / _puddle_r.y).length() / w

## The one weathered stone mesh: every wall, gate, tower, well and fallen block.
func _finish_stone() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _stone_st.commit()
	var m := ShaderMaterial.new()
	m.shader = STONE_SH
	_stage(m, true)
	var tp := PackedVector4Array()
	for tx in torch_x:
		tp.append(Vector4(float(tx), 2.8, -9.95, 1.15))
	m.set_shader_parameter("torch_pts", tp)
	var sk: Dictionary = T.get("sky", {})
	m.set_shader_parameter("sky_hi", sk.get("zenith", Color("#3C78D0")))
	m.set_shader_parameter("sky_lo", sk.get("horizon", Color("#FFC58A")))
	mi.material_override = m
	mi.set_meta("keep", true)
	add_child(mi)

# ---- cobbles: a Voronoi pavement ----------------------------------------------------------------
## Round 4: the cobbles are re-laid on a Voronoi layout instead of rows. Sites
## on a jittered grid; each stone is its cell, inset by a varying joint, with a
## bevelled shoulder and a low domed top (one mesh, about 18 triangles a stone,
## cached for the page). Worn low, flat, pale and polished down the fight lane;
## taller, tilted, darker and mossier toward the walls; sunk where the puddle
## lies so the rim stones poke through; wet and dark in a ring round it.
const CX := 0.31
const CZ := 0.27
static var _cob_mesh: ArrayMesh
var _sites := {}

func _site(ix: int, iz: int) -> Vector2:
	var k := Vector2i(ix, iz)
	if _sites.has(k):
		return _sites[k]
	var h := hash(k)
	var jx := float(h & 1023) / 1023.0 - 0.5
	var jz := float((h >> 10) & 1023) / 1023.0 - 0.5
	var p := Vector2((ix + 0.5 + jx * 0.82) * CX, (iz + 0.5 + jz * 0.82) * CZ)
	_sites[k] = p
	return p

## Distance from a point to the nearest joint (cell edge), for weeds in the gaps.
func _joint_d(x: float, z: float) -> float:
	var ix := int(floor(x / CX))
	var iz := int(floor(z / CZ))
	var p := Vector2(x, z)
	var d1 := INF
	var s1 := Vector2.ZERO
	var d2 := INF
	var s2 := Vector2.ZERO
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var s := _site(ix + dx, iz + dz)
			var d := p.distance_squared_to(s)
			if d < d1:
				d2 = d1
				s2 = s1
				d1 = d
				s1 = s
			elif d < d2:
				d2 = d
				s2 = s
	var n := (s2 - s1).normalized()
	return absf((p - (s1 + s2) * 0.5).dot(n))

func _cobble_ok(xc: float, zc: float) -> bool:
	var half := minf(14.5, (8.6 - zc) * 0.66 + 0.8)
	if zc < -9.95:
		half = GATE_R - 0.05 if zc > -12.6 else 4.3
	if absf(xc) > half or zc > 5.8 or zc < -17.0:
		return false
	if zc > -9.95 and zc < -7.0 and Vector2(absf(xc) - 9.5, zc + 9.6).length() < 2.55:
		return false
	if Vector2(xc + 8.3, zc + 6.0).length() < 1.3:
		return false
	return true

## Round 5: how far (m) a point sits inside the pavement's outline (matches
## _cobble_ok and castle_ground.gdshader's field_e).
func _field_e(xc: float, zc: float) -> float:
	if zc < -9.95:
		return 1.0
	var hw := minf(14.5, (8.6 - zc) * 0.66 + 0.8)
	return minf(hw - absf(xc), 5.8 - zc)

func _cobbles() -> void:
	if _cob_mesh == null:
		_cob_mesh = _build_cobbles()
	var mi := MeshInstance3D.new()
	mi.mesh = _cob_mesh
	var m := ShaderMaterial.new()
	m.shader = COBBLE
	_stage(m)
	var pts := PackedVector4Array()
	for p in _pools.slice(0, 8):
		var v: Vector3 = p[0]
		pts.append(Vector4(v.x, v.y, v.z, p[1]))
	while pts.size() < 8:
		pts.append(Vector4(0, -100, 0, 0.001))
	m.set_shader_parameter("glow_pts", pts)
	m.set_shader_parameter("glow_count", mini(_pools.size(), 8))
	m.set_shader_parameter("pud_c", Vector2(_puddle_c.x, _puddle_c.z))
	m.set_shader_parameter("pud_r", _puddle_r)
	m.set_shader_parameter("pud_rot", -0.25)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	mi.set_meta("no_contact", true)
	add_child(mi)

func _build_cobbles() -> ArrayMesh:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
	var U := PackedVector2Array(); var U2 := PackedVector2Array(); var I := PackedInt32Array()
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var patch := FastNoiseLite.new()
	patch.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	patch.frequency = 0.28
	patch.seed = 5
	for iz in range(int(floor(-17.2 / CZ)), int(ceil(6.0 / CZ))):
		for ix in range(int(floor(-15.0 / CX)), int(ceil(15.0 / CX))):
			var s := _site(ix, iz)
			if not _cobble_ok(s.x, s.y):
				continue
			var lane := (1.0 - smoothstep(1.4, 2.6, absf(s.y - 0.1))) * (1.0 - smoothstep(5.0, 7.5, absf(s.x)))
			if lane < 0.3 and r.randf() < 0.03:
				continue          # a lost stone: the packed dirt shows
			# round 5: toward the pavement's edge the stones thin out, sink and
			# go mossy, so the field melts into the earth and grass beyond
			# round 6: the field stops in a clean line at the gutter; the stones
			# next to it sit a touch lower and darker, but none go missing
			var fe := _field_e(s.x, s.y)
			if s.y > -9.95 and fe < KERB_E[0] - 0.12:
				continue
			var edge := (1.0 - smoothstep(KERB_E[0], KERB_E[0] + 0.9, fe + patch.get_noise_2d(s.x * 3.0, s.y * 3.0) * 0.3)) * 0.55
			# the cell: a square clipped by the half-planes to the 8 neighbours,
			# each joint pulled back by its own half-width
			var poly: Array = [s + Vector2(-CX, -CZ) * 1.6, s + Vector2(CX, -CZ) * 1.6, s + Vector2(CX, CZ) * 1.6, s + Vector2(-CX, CZ) * 1.6]
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dz == 0:
						continue
					var o := _site(ix + dx, iz + dz)
					var nd := (o - s).normalized()
					# round 5: packed tight, a thin dark grout joint between stones
					var g := 0.005 + 0.006 * float(hash(Vector2i(mini(ix, ix + dx) * 7 + maxi(ix, ix + dx), mini(iz, iz + dz) * 7 + maxi(iz, iz + dz))) % 100) / 100.0
					g += (1.0 - lane) * 0.003
					poly = _clip(poly, (s + o) * 0.5 - nd * g, nd)
					if poly.size() < 3:
						break
			if poly.size() >= 3 and s.y > -9.95 and fe < KERB_E[0] + 0.6:
				var cut := KERB_E[0] + 0.012
				var ns := Vector2(1.0, 0.66).normalized()
				poly = _clip(poly, Vector2(6.476 - cut, 0.0), ns)
				if poly.size() >= 3:
					poly = _clip(poly, Vector2(-(6.476 - cut), 0.0), Vector2(-ns.x, ns.y))
				if poly.size() >= 3:
					poly = _clip(poly, Vector2(0.0, 5.8 - cut), Vector2(0.0, 1.0))
				if poly.size() >= 3 and _parea(poly) < 0.012:
					continue
			if poly.size() < 3:
				continue
			var ctr := Vector2.ZERO
			for p: Vector2 in poly:
				ctr += p
			ctr /= poly.size()
			var pd := _pd(ctr.x, ctr.y)
			# worn flat down the lane, low domes elsewhere, half-sunk at the edge
			var h := lerpf(0.075, 0.032, lane) * r.randf_range(0.88, 1.12) * (1.0 - edge * 0.4)
			var y0 := -0.006 - edge * 0.03
			if pd < 1.08:
				y0 -= 0.075 * clampf(1.0 - pd, 0.0, 1.0) + 0.015
			var tilt := Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)) * (1.0 - lane) * (0.05 + edge * 0.06)
			var k := lerpf(0.84, 0.93, lane) * r.randf_range(0.97, 1.02)
			# colour family by patch: warm grey and tan, or cool grey, with strays
			var cool := patch.get_noise_2d(s.x, s.y) + r.randf_range(-0.45, 0.45) > 0.05
			var pal: Array = COBBLES_COOL if cool else COBBLES_WARM
			# lower stone-to-stone contrast: every stone pulled toward one mid tone,
			# and the lane worn paler still
			var col := Color(pal[r.randi() % pal.size()]).darkened(r.randf() * 0.06).lerp(Color("#948A7E"), 0.38).lerp(Color("#CAC2B4"), lane * 0.5)
			var wall := clampf(maxf(maxf(smoothstep(-6.0, -9.8, s.y), smoothstep(5.5, 9.5, absf(s.x) - s.y * 0.3)), edge), 0.0, 1.0)
			col = col.darkened(wall * 0.18)
			if s.y < -9.95:
				col = col.darkened(0.25)
			var wet := 1.0 - smoothstep(0.85, 1.65, pd)
			var lc := col.srgb_to_linear()
			lc.a = clampf(lane, 0.0, 1.0)
			var cid := r.randf()
			var base := V.size()
			var n := poly.size()
			var far := s.y < -6.0
			for p: Vector2 in poly:
				var off: Vector2 = p - ctr
				var dy := off.dot(tilt)
				V.append(Vector3(p.x, y0 + dy, p.y))
				var od := Vector3(off.x, 0, off.y).normalized()
				N.append((od * 0.6 + Vector3(tilt.x, 0, tilt.y) * -1.5 + Vector3.UP * 0.8).normalized())
				C.append(lc)
				U.append(Vector2(0.0, wet))
				U2.append(Vector2(cid, wall))
			for p: Vector2 in poly:
				var off: Vector2 = (p - ctr) * k
				var q: Vector2 = ctr + off
				var dy := off.dot(tilt)
				V.append(Vector3(q.x, y0 + h * (0.45 if far else 0.86) + dy, q.y))
				var od := Vector3(off.x, 0, off.y).normalized()
				N.append((od * lerpf(0.2, 0.06, lane) + Vector3(-tilt.x, 0, -tilt.y) * 1.5 + Vector3.UP).normalized())
				C.append(lc)
				U.append(Vector2(0.86, wet))
				U2.append(Vector2(cid, wall))
			V.append(Vector3(ctr.x, y0 + h, ctr.y))
			N.append((Vector3.UP + Vector3(-tilt.x, 0, -tilt.y) * 1.5).normalized())
			C.append(lc)
			U.append(Vector2(1.0, wet))
			U2.append(Vector2(cid, wall))
			var ci := base + 2 * n
			for i in n:
				var j := (i + 1) % n
				if far:
					# far yard: shoulder fan only, the joint ring hides under the floor
					_ctri(V, I, base + n + i, base + n + j, ci)
					continue
				_ctri(V, I, base + i, base + j, base + n + j)
				_ctri(V, I, base + i, base + n + j, base + n + i)
				_ctri(V, I, base + n + i, base + n + j, ci)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_INDEX] = I
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

func _parea(poly: Array) -> float:
	var a := 0.0
	for i in poly.size():
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return absf(a) * 0.5

# ---- kerb and gutter (round 6) ----------------------------------------------------------------
## The cobble field is edged like a real courtyard: a gutter of long, dished,
## damp slabs right against the cobbles, then a raised kerb of dressed pale
## stone, then the dirt strip and grass verge painted by castle_ground. Offsets
## are in the same "inside the outline" metric as _field_e: the cobbles stop
## at KERB_E[0], the gutter runs to KERB_E[1], the kerb to KERB_E[2].
const KERB_E := [0.38, 0.08, -0.2]

## A point on the outline at offset e: side = -1 / 1 for the slanted sides
## (parametrised by z), 0 for the front edge (parametrised by x).
func _edge_pt(side: int, t: float, e: float) -> Vector3:
	if side == 0:
		return Vector3(t, 0, 5.8 - e)
	return Vector3(side * ((8.6 - t) * 0.66 + 0.8 - e), 0, t)

func _kerb() -> void:
	var gut := Color("#7A746A")
	var e_g := (float(KERB_E[0]) + float(KERB_E[1])) * 0.5
	var e_k := (float(KERB_E[1]) + float(KERB_E[2])) * 0.5
	for side in [-1, 1, 0]:
		# run from the wall (or the left corner) to the front corner (or the right one)
		for layer in 2:
			var e: float = e_g if layer == 0 else e_k
			var a: Vector3
			var b: Vector3
			if side == 0:
				var cx := 2.648 - 0.34 * e
				a = _edge_pt(0, -cx, e)
				b = _edge_pt(0, cx, e)
			else:
				a = _edge_pt(side, -9.9, e)
				b = _edge_pt(side, 5.8 - e, e)
			var along := (b - a)
			var total := along.length()
			var dir := along / total
			var across := Vector3.UP.cross(dir)
			var w: float
			if layer == 0:
				w = (float(KERB_E[0]) - float(KERB_E[1])) * 0.84
			else:
				w = (float(KERB_E[1]) - float(KERB_E[2])) * 0.84
			var d := 0.0
			while d < total - 0.05:
				var ln := rng.randf_range(0.48, 0.62) if layer == 0 else rng.randf_range(0.7, 0.98)
				ln = minf(ln, total - d)
				var mid := a + dir * (d + ln * 0.5)
				var bas := Basis(across, Vector3.UP, dir).rotated(Vector3.UP, rng.randf_range(-0.012, 0.012))
				if layer == 0:
					# gutter: a flat slab, its top just under the cobble shoulders
					var xf := Transform3D(bas, mid + Vector3(0, -0.02, 0))
					var c := gut.lerp(Color(_stone_col()), 0.25).darkened(rng.randf() * 0.12)
					_stone_block(xf, Vector3(w, 0.06, ln - 0.018), 0.014, 0.004, c.darkened(0.1), c, 0.5)
				else:
					var c := Color(STONES_WARM[rng.randi() % STONES_WARM.size()]).lerp(Color(STONES_COOL[rng.randi() % STONES_COOL.size()]), 0.5).lerp(Color("#D2CEC4"), 0.45).darkened(rng.randf() * 0.08)
					if rng.randf() < 0.15:
						c = c.darkened(0.18)
					var xf := Transform3D(bas.rotated(dir, rng.randf_range(-0.02, 0.02)), mid + Vector3(0, 0.035 + rng.randf_range(-0.008, 0.008), 0))
					_stone_block(xf, Vector3(w, 0.2, ln - 0.016), 0.03, 0.006, c.darkened(0.2), c, 1.0)
				d += ln
	# square corner stones where the slanted sides meet the front kerb
	for sx in [-1.0, 1.0]:
		var p := _edge_pt(int(sx), 5.8 - e_k, e_k)
		var c := Color("#B4AC9C").darkened(rng.randf() * 0.08)
		_stone_block(Transform3D(Basis(Vector3.UP, sx * 0.29), p + Vector3(0, 0.04, 0)), Vector3(0.3, 0.21, 0.3), 0.035, 0.006, c.darkened(0.28), c, 1.0)

## Upward-facing triangle, wound to face up (Godot fronts are clockwise).
func _ctri(V: PackedVector3Array, I: PackedInt32Array, a: int, b: int, c: int) -> void:
	if (V[b] - V[a]).cross(V[c] - V[a]).y > 0.0:
		I.append_array(PackedInt32Array([a, c, b]))
	else:
		I.append_array(PackedInt32Array([a, b, c]))

## Keep the part of a convex polygon on the near side of the line through p0
## with normal nd (Sutherland-Hodgman, one edge).
func _clip(poly: Array, p0: Vector2, nd: Vector2) -> Array:
	var out: Array = []
	var n := poly.size()
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var da := (a - p0).dot(nd)
		var db := (b - p0).dot(nd)
		if da <= 0.0:
			out.append(a)
		if (da <= 0.0) != (db <= 0.0):
			out.append(a + (b - a) * (da / (da - db)))
	return out
