## Ground cover for the party board (graphics pass, Nov 29): grass tufts, flowers,
## reeds, pebbles and small toy clutter, baked to MultiMesh resources per world and
## per chunk (chunks keep camera culling tight on the phone).
class_name ScatterBake
extends RefCounted

const CHUNK := 12.0

static func blade_tuft(blades: int, h: float, spread: float, seed: int, bend: float = 0.25) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, spread)
		var base := Vector3(cos(a) * r, 0, sin(a) * r)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.3, 1.0) * bend
		var bh := h * rng.randf_range(0.6, 1.15)
		var w := h * 0.09 * rng.randf_range(0.8, 1.3)
		var side := Vector3(-sin(a + 1.2), 0, cos(a + 1.2))
		var segs := 3
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for s in segs + 1:
			var t := float(s) / segs
			var c := base + Vector3(0, bh * t, 0) + lean * bh * t * t
			var ww := w * (1.0 - t) * (1.0 - t * 0.2)
			var l := c - side * ww
			var rr := c + side * ww
			if s > 0:
				var t0 := float(s - 1) / segs
				var nrm := (rr - l).cross(c - (base + Vector3(0, bh * t0, 0) + lean * bh * t0 * t0)).normalized()
				for v in [[prev_l, t0], [prev_r, t0], [rr, t], [prev_l, t0], [rr, t], [l, t]]:
					st.set_color(Color(1, 1, 1, v[1]))
					st.set_normal(nrm)
					st.add_vertex(v[0])
			prev_l = l
			prev_r = rr
	return st.commit()

static func flower(petals: int, h: float, petal_col: Color, centre: Color, seed: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# stem
	Art.add_prism(st, Vector3.ZERO, 0.018, 0.012, h, 5, Color(0.35, 0.62, 0.28, 0.4))
	var top := Vector3(0, h, 0)
	for p in petals:
		var a := TAU * p / petals
		var d := Vector3(cos(a), 0.18, sin(a))
		Art.add_ball(st, top + d * 0.07, Vector3(0.07, 0.025, 0.045), Color(petal_col, 1.0), 6, 3)
	Art.add_ball(st, top + Vector3(0, 0.02, 0), Vector3(0.04, 0.03, 0.04), Color(centre, 1.0), 6, 3)
	st.generate_normals()
	return st.commit()

static func pebble(seed: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Art.add_ball(st, Vector3(0, 0.03, 0), Vector3(0.11, 0.06, 0.08), Color(1, 1, 1, 0.6), 8, 4)
	st.generate_normals()
	return st.commit()

## kinds: Array of {mesh, density (per m2), cols: Array[Color], scale: Vector2, where: "top"/"shore"/"any"}
static func build_world(t: Terrain, wi: int, kinds: Array, dress: Object = null) -> Array:
	var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
	var xa := o.x - BoardData.WORLD_GAP * 0.5
	var xb := o.x + BoardData.WORLD_GAP * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001 + wi
	_grid(t, wi, xa, xb)
	var out: Array = [] # [MultiMesh, material key]
	for kd in kinds:
		var chunks := {}
		var area := (xb - xa) * (Terrain.Z1 - Terrain.Z0)
		# density is per square metre of open land (about a tenth of the chunk is open land)
		var tries := int(area * float(kd.density) * 10.0)
		for k in tries:
			var x := rng.randf_range(xa, xb)
			var z := rng.randf_range(Terrain.Z0, Terrain.Z1)
			var y := _at(x, z, _hs)
			if y < Terrain.WATER + (0.05 if kd.where == "shore" else 0.35):
				continue
			if kd.where == "shore" and y > Terrain.WATER + 0.9:
				continue
			var dp := _at(x, z, _dps)
			if dp < float(kd.get("path_gap", 1.2)):
				continue
			var gx := _at(x + 0.3, z, _hs) - y
			var gz := _at(x, z + 0.3, _hs) - y
			if absf(gx) > 0.2 or absf(gz) > 0.2:
				continue
			if dress and not dress.free_at(Vector2(x, z), 0.25):
				continue
			# clumping: thin out by low-frequency noise so cover reads as patches
			var clump := _vnoise(x * 0.35 + wi * 17.0, z * 0.35)
			if rng.randf() > smoothstep(0.1, 0.6, clump) * 1.4:
				continue
			var key := Vector2i(int(floor(x / CHUNK)), int(floor(z / CHUNK)))
			if not chunks.has(key):
				chunks[key] = []
			var s := rng.randf_range(kd.scale.x, kd.scale.y)
			var nrm := Vector3(-gx, 0.3, -gz).normalized()
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
			basis = Basis(Quaternion(Vector3.UP, nrm.lerp(Vector3.UP, 0.6).normalized())) * basis
			var cols: Array = kd.cols
			var c: Color = cols[rng.randi() % cols.size()]
			c = c.lightened(rng.randf_range(-0.08, 0.1))
			chunks[key].append([Transform3D(basis, Vector3(x, y - 0.02, z)), c])
		for key in chunks:
			# raw MultiMesh buffer (12 floats of transform + 4 of custom per instance);
			# the headless bake has no rendering server, so instances are built at load
			var list: Array = chunks[key]
			var buf := PackedFloat32Array()
			buf.resize(list.size() * 16)
			for i in list.size():
				var tr: Transform3D = list[i][0]
				var c: Color = list[i][1]
				var b := tr.basis
				var vals := [b.x.x, b.y.x, b.z.x, tr.origin.x, b.x.y, b.y.y, b.z.y, tr.origin.y, b.x.z, b.y.z, b.z.z, tr.origin.z, c.r, c.g, c.b, c.a]
				for q in 16:
					buf[i * 16 + q] = vals[q]
			out.append([kd.mesh, buf, kd.get("mat", "foliage")])
	return out

# ---------------------------------------------------------------- terrain grid
# Height and path distance on a 0.5 m grid, sampled once per world from Terrain
# (Terrain.height is too slow to call per scatter try).
const GCELL := 0.5
static var _hs := PackedFloat32Array()
static var _dps := PackedFloat32Array()
static var _gx0 := 0.0
static var _gnx := 0
static var _gnz := 0

static func _grid(t: Terrain, wi: int, xa: float, xb: float) -> void:
	_gx0 = xa
	_gnx = int(ceil((xb - xa) / GCELL))
	_gnz = int(ceil((Terrain.Z1 - Terrain.Z0) / GCELL))
	_hs.resize((_gnx + 1) * (_gnz + 1))
	_dps.resize(_hs.size())
	for j in _gnz + 1:
		for i in _gnx + 1:
			var x := xa + i * GCELL
			var z := Terrain.Z0 + j * GCELL
			_hs[j * (_gnx + 1) + i] = t.height(x, z)
			_dps[j * (_gnx + 1) + i] = t.path_dist(x, z)

static func _at(x: float, z: float, a: PackedFloat32Array) -> float:
	var u := clampf((x - _gx0) / GCELL, 0.0, _gnx - 0.001)
	var v := clampf((z - Terrain.Z0) / GCELL, 0.0, _gnz - 0.001)
	var i := int(u)
	var j := int(v)
	var fu := u - i
	var fv := v - j
	var w := _gnx + 1
	return lerpf(lerpf(a[j * w + i], a[j * w + i + 1], fu), lerpf(a[(j + 1) * w + i], a[(j + 1) * w + i + 1], fu), fv)

static func _vnoise(x: float, z: float) -> float:
	var ix := floorf(x)
	var iz := floorf(z)
	var fx := x - ix
	var fz := z - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	return lerpf(lerpf(Art.hash2(ix, iz), Art.hash2(ix + 1.0, iz), fx), lerpf(Art.hash2(ix, iz + 1.0), Art.hash2(ix + 1.0, iz + 1.0), fx), fz)
