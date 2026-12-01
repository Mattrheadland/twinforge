## Sculpted ground for the party board (graphics pass, Nov 29).
## Same height field as Terrain, but one smooth indexed mesh per world (no facets),
## with per-vertex data the ground shader reads:
##   COLOR.r = path paint, COLOR.g = shore sand, COLOR.b = second surface
##   (rug in the bedroom, patches elsewhere), COLOR.a = baked ambient occlusion.
## Cliffs are found in the shader from the slope and get carved triplanar stone.
## Heavy, so it runs in the bake only (tools/bake.gd).
class_name GroundBake
extends RefCounted

const CELL := 0.4

## Last baked grids per world, reused by ScatterBake: {xa, nx, nz, hs, dps}
static var grids := {}

static func build_world(t: Terrain, wi: int) -> ArrayMesh:
	var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
	var xa := o.x - BoardData.WORLD_GAP * 0.5 - (6.0 * BoardData.LAYOUT if wi == 0 else 0.0)
	var xb := o.x + BoardData.WORLD_GAP * 0.5 + (6.0 * BoardData.LAYOUT if wi == 4 else 0.0)
	var nx := int(round((xb - xa) / CELL))
	var nz := int(round((Terrain.Z1 - Terrain.Z0) / CELL))
	var w := nx + 1
	var n := w * (nz + 1)
	var t0 := Time.get_ticks_msec()
	var hs := PackedFloat32Array()
	hs.resize(n)
	var dps := PackedFloat32Array()
	dps.resize(n)
	for j in nz + 1:
		for i in w:
			var x := xa + i * CELL
			var z := Terrain.Z0 + j * CELL
			hs[j * w + i] = maxf(t.height(x, z), -3.4)
			dps[j * w + i] = t.path_dist(x, z)
	print("  ground %d: grid %dx%d sampled in %d ms" % [wi, w, nz + 1, Time.get_ticks_msec() - t0])
	# light smoothing pass away from the path so terrace lips read as carved, not stepped
	var sm := hs.duplicate()
	for j in range(1, nz):
		for i in range(1, nx):
			var k := j * w + i
			if dps[k] < 1.9:
				continue
			var avg := (hs[k - 1] + hs[k + 1] + hs[k - w] + hs[k + w]) * 0.25
			sm[k] = lerpf(hs[k], avg, 0.35)
	hs = sm
	grids[wi] = {"xa": xa, "nx": nx, "nz": nz, "hs": hs, "dps": dps}
	# normals from the height field
	var ns := PackedVector3Array()
	ns.resize(n)
	for j in nz + 1:
		for i in w:
			var hl := hs[j * w + maxi(i - 1, 0)]
			var hr := hs[j * w + mini(i + 1, nx)]
			var hd := hs[maxi(j - 1, 0) * w + i]
			var hu := hs[mini(j + 1, nz) * w + i]
			ns[j * w + i] = Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized()
	# ambient occlusion: horizon angle in 8 directions
	var ao := PackedFloat32Array()
	ao.resize(n)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	var steps := [1, 2, 4, 7, 11]
	for j in nz + 1:
		for i in w:
			var h0 := hs[j * w + i]
			var occ := 0.0
			for d: Vector2i in dirs:
				var best := 0.0
				var dl: float = Vector2(d).length() * CELL
				for s in steps:
					var ii: int = i + d.x * s
					var jj: int = j + d.y * s
					if ii < 0 or jj < 0 or ii > nx or jj > nz:
						break
					var e: float = (hs[jj * w + ii] - h0) / (dl * float(s))
					best = maxf(best, e)
				occ += best / sqrt(1.0 + best * best) # sin(atan(e))
			ao[j * w + i] = clampf(1.0 - 0.9 * occ / 8.0, 0.25, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var used := PackedInt32Array()
	used.resize(n)
	used.fill(-1)
	var count := 0
	# vertices (only those near land), then indices
	for j in nz + 1:
		for i in w:
			var k := j * w + i
			var hmax := hs[k]
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					var ii := clampi(i + di, 0, nx)
					var jj := clampi(j + dj, 0, nz)
					hmax = maxf(hmax, hs[jj * w + ii])
			if hmax < Terrain.WATER - 1.0:
				continue
			used[k] = count
			count += 1
			var x := xa + i * CELL
			var z := Terrain.Z0 + j * CELL
			var y := hs[k]
			var path := smoothstep(1.3, 0.75, dps[k])
			var sand := smoothstep(Terrain.WATER + 0.55, Terrain.WATER + 0.1, y)
			var alt := _alt(wi, o, x, z)
			st.set_color(Color(path, sand, alt, ao[k]))
			st.set_normal(ns[k])
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, y, z))
	if count == 0:
		return null
	for j in nz:
		for i in nx:
			var a := used[j * w + i]
			var b := used[j * w + i + 1]
			var c := used[(j + 1) * w + i + 1]
			var d := used[(j + 1) * w + i]
			if a < 0 or b < 0 or c < 0 or d < 0:
				continue
			# split along the shorter diagonal in height so ridges stay crisp
			var p0 := hs[j * w + i]
			var p2 := hs[(j + 1) * w + i + 1]
			var p1 := hs[j * w + i + 1]
			var p3 := hs[(j + 1) * w + i]
			if absf(p0 - p2) <= absf(p1 - p3):
				for v in [a, b, c, a, c, d]:
					st.add_index(v)
			else:
				for v in [a, b, d, b, c, d]:
					st.add_index(v)
	return st.commit()

## Second surface mask: rugs on the bedroom floor, soft patches elsewhere.
static func _alt(wi: int, o: Vector3, x: float, z: float) -> float:
	if wi == 0:
		var r1 := Vector2((x - o.x + 8.5) / 6.0, (z - 0.5) / 4.2).length()
		var r2 := Vector2((x - o.x - 9.0) / 5.0, (z - 2.5) / 3.6).length()
		var r3 := Vector2((x - o.x - 1.0) / 4.0, (z + 8.0) / 3.0).length()
		return clampf(1.0 - smoothstep(0.96, 1.0, minf(minf(r1, r2), r3)), 0.0, 1.0)
	var v := _vnoise(x * 0.16, z * 0.16) * 0.65 + _vnoise(x * 0.45 + 7.0, z * 0.45 - 3.0) * 0.35
	return smoothstep(0.42, 0.7, v)

static func _vnoise(x: float, z: float) -> float:
	var ix := floorf(x)
	var iz := floorf(z)
	var fx := x - ix
	var fz := z - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var a := Art.hash2(ix, iz)
	var b := Art.hash2(ix + 1.0, iz)
	var c := Art.hash2(ix, iz + 1.0)
	var d := Art.hash2(ix + 1.0, iz + 1.0)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)

## Bilinear lookups into the baked grids (fast, for scatter).
static func sample(wi: int, x: float, z: float, which: String) -> float:
	var g: Dictionary = grids[wi]
	var u := clampf((x - float(g.xa)) / CELL, 0.0, float(g.nx) - 0.001)
	var v := clampf((z - Terrain.Z0) / CELL, 0.0, float(g.nz) - 0.001)
	var i := int(u)
	var j := int(v)
	var fu := u - i
	var fv := v - j
	var w: int = int(g.nx) + 1
	var a: PackedFloat32Array = g[which]
	return lerpf(lerpf(a[j * w + i], a[j * w + i + 1], fu), lerpf(a[(j + 1) * w + i], a[(j + 1) * w + i + 1], fu), fv)

# ----------------------------------------------------------------- noise lattice

## The ground shader's value noise reads its lattice from a texture instead of hashing
## every corner with sin() per pixel (22 noise calls, 88 sin per ground pixel). The texel
## at (x, y) holds the shader's old hash of the lattice point (x + LAT_X0, y + LAT_Y0),
## worked in 32-bit floats as the GPU did, stored as half floats (exact for these values),
## and linear filtering at the smoothstepped fraction gives the same bilinear blend.
## The window covers every noise call over the whole board's ground (see ground.gdshader).
const LAT_X0 := -146   # the window grew with the bigger board (BoardData.LAYOUT 1.3)
const LAT_Y0 := -143
const LAT_W := 1624
const LAT_H := 302

static func noise_lattice() -> Image:
	var f := PackedFloat32Array()
	f.resize(1)
	f[0] = 127.1
	var k1 := f[0]
	f[0] = 311.7
	var k2 := f[0]
	f[0] = 43758.5453
	var k3 := f[0]
	var data := PackedFloat32Array()
	data.resize(LAT_W * LAT_H)
	for y in LAT_H:
		f[0] = float(y + LAT_Y0) * k2
		var dy := f[0]
		for x in LAT_W:
			f[0] = float(x + LAT_X0) * k1
			f[0] = f[0] + dy
			f[0] = sin(f[0])
			f[0] = f[0] * k3
			var t := f[0]
			data[y * LAT_W + x] = t - floorf(t)
	var img := Image.create_from_data(LAT_W, LAT_H, false, Image.FORMAT_RF, data.to_byte_array())
	img.convert(Image.FORMAT_RH)
	return img
