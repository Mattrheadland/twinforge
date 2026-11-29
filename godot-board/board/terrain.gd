## Island terrain for the whole board, from one height field shaped by the path.
## The path always sits on ground (ramps follow it), land away from the path steps
## down in carved terraces, and the boardwalk / lily-pad branches run over open water.
## Heavy, so it runs in the bake (tools/bake.gd), never on the phone.
class_name Terrain
extends RefCounted

const WATER := -0.9
const CELL := 0.5
const X0 := -22.0
const X1 := 162.0
const Z0 := -16.0
const Z1 := 17.0
const TERRACE := 0.75

const PALETTES := [
	# bedroom: a chunk of floor with a rug on top
	{"top": Color("#C8935A"), "top2": Color("#B98450"), "cliff": Color("#8A5A36"), "sand": Color("#E8CFA0"), "path": Color("#C9483E"), "rug": true},
	# castle: meadow, grey stone
	{"top": Color("#7DBB4E"), "top2": Color("#9BCB5A"), "cliff": Color("#8C8A92"), "sand": Color("#D9C68E"), "path": Color("#C29A62")},
	# fishing pier: beach and dune grass, sandstone
	{"top": Color("#E8CF8A"), "top2": Color("#8CC25C"), "cliff": Color("#C99A62"), "sand": Color("#F2DFA4"), "path": Color("#B88A56")},
	# bog: moss and mud
	{"top": Color("#4E7D3C"), "top2": Color("#6B8F3E"), "cliff": Color("#6A5440"), "sand": Color("#7E6A4C"), "path": Color("#A08A62")},
	# haunted forest: night moss, dark rock
	{"top": Color("#3E4F55"), "top2": Color("#4E5E4A"), "cliff": Color("#3A3448"), "sand": Color("#5A5268"), "path": Color("#8C7FB0")},
]

var board: Dictionary
var land: Array = []   # [Vector3 point, radius] samples that hold ground up
var water_path: Array = [] # points the ground must stay clear of (boardwalk, lily pads)
var path_pts: Array = []   # every path sample, for path paint and terrace blend
var extra: Array = []      # hand-placed hills [Vector3 top, radius, slope]
var _grid := {}

func _init(b: Dictionary) -> void:
	board = b
	for sp in b.spaces:
		var wet := _is_wet(sp)
		if wet:
			water_path.append(sp.pos)
		else:
			land.append([sp.pos, 2.5])
		path_pts.append(sp.pos)
		for n in sp.next:
			var sn: Dictionary = b.spaces[n]
			if sn.world != sp.world:
				continue # the bridge between worlds crosses water
			var pts := BoardData.edge_points(b, sp.id, n, 10)
			for p in pts:
				path_pts.append(p)
				if wet or _is_wet(sn):
					water_path.append(p)
				else:
					land.append([p, 1.7])
	# fill each world's middle so islands are one blob with room for props
	for wi in BoardData.WORLD_DEFS.size():
		var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
		for q in [Vector3(-8, 0, -3), Vector3(-2, 0, -6), Vector3(5, 0, -6), Vector3(10, 0, -5), Vector3(0, 0, 3), Vector3(-10, 0, 7), Vector3(8, 0, 8)]:
			extra.append([o + q + Vector3(0, -0.45, 0), 3.6, 0.55])
	# castle keep mound, forest mountain
	var oc: Vector3 = BoardData.WORLD_DEFS[1].origin
	extra.append([oc + Vector3(1, 3.0, -0.5), 2.2, 0.9])
	var of: Vector3 = BoardData.WORLD_DEFS[4].origin
	extra.append([of + Vector3(14, 5.6, -7), 2.0, 1.1])
	extra.append([of + Vector3(17.5, 7.5, -9.5), 1.4, 1.0])
	_bucket()

static func _is_wet(sp: Dictionary) -> bool:
	return sp.pos.y < -0.3

func _bucket() -> void:
	for i in land.size():
		var p: Vector3 = land[i][0]
		var k := int(floor(p.x / 8.0))
		for kk in [k - 1, k, k + 1]:
			if not _grid.has(kk):
				_grid[kk] = []
			_grid[kk].append(i)

## Smooth max (soft union) so plateaus blend into each other.
static func smax(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(a, b, h) + k * h * (1.0 - h)

func height(x: float, z: float) -> float:
	var f := -3.2
	var k := int(floor(x / 8.0))
	if _grid.has(k):
		for i in _grid[k]:
			var p: Vector3 = land[i][0]
			var r: float = land[i][1]
			var d := Vector2(x - p.x, z - p.z).length()
			if d > r + 6.0:
				continue
			var v := p.y - 0.9 * maxf(0.0, d - r) - 0.25 * maxf(0.0, d - r) * maxf(0.0, d - r)
			f = maxf(f, v)
	for e in extra:
		var p: Vector3 = e[0]
		var d := Vector2(x - p.x, z - p.z).length()
		var v: float = p.y - float(e[2]) * maxf(0.0, d - float(e[1])) - 0.08 * maxf(0.0, d - float(e[1])) * maxf(0.0, d - float(e[1]))
		f = smax(f, v, 0.8)
	# keep the water branches clear
	for p in water_path:
		var d := Vector2(x - p.x, z - p.z).length()
		if d < 4.5:
			f = minf(f, WATER - 0.6 + 0.55 * maxf(0.0, d - 1.8))
	# terraces and lumps away from the path
	var near := path_near(x, z)
	var dp := near.x
	var t := smoothstep(1.5, 3.4, dp)
	if f > WATER - 0.4 and t > 0.0:
		var step := floorf(f / TERRACE) * TERRACE
		var frac := (f - step) / TERRACE
		var terr := step + TERRACE * smoothstep(0.5, 1.0, frac)
		var bump := (Art.hash2(floor(x * 0.7), floor(z * 0.7)) - 0.5) * 0.12
		f = lerpf(f, terr + bump, t)
	# never rise over the path: spaces and dots must sit on top
	if dp < 1.7:
		f = lerpf(minf(f, near.y - 0.06), f, smoothstep(1.1, 1.7, dp))
	return f

## Distance to the path and the path's height there.
func path_near(x: float, z: float) -> Vector2:
	var best := 99.0
	var y := 0.0
	for p in path_pts:
		if absf(p.x - x) > best:
			continue
		var d := Vector2(x - p.x, z - p.z).length()
		if d < best:
			best = d
			y = p.y
	return Vector2(best, y)

func path_dist(x: float, z: float) -> float:
	var best := 99.0
	for p in path_pts:
		if absf(p.x - x) > best:
			continue
		var d := Vector2(x - p.x, z - p.z).length()
		if d < best:
			best = d
	return best

func world_at(x: float) -> int:
	return clampi(int(round(x / BoardData.WORLD_GAP)), 0, 4)

## One chunk of terrain (world wi), or null. The height field is sampled every CELL and
## at CELL / FINE so terraces read as carved steps with rounded, sculpted edges. Shared vertices with smooth normals; COLOR = palette tint, UV.x = path mask,
## UV.y = baked ambient occlusion (height-field horizon plus contact shade under props).
const FINE := 2

func build_world(wi: int, contact: Array = []) -> ArrayMesh:
	var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
	var xa := o.x - BoardData.WORLD_GAP * 0.5 - (6.0 if wi == 0 else 0.0)
	var xb := o.x + BoardData.WORLD_GAP * 0.5 + (6.0 if wi == 4 else 0.0)
	var nx := int((xb - xa) / CELL)
	var nz := int((Z1 - Z0) / CELL)
	# fine grid, sampled straight from the height function so terrace edges stay crisp
	# but get a small rounded bevel from the smooth normals (sculpted, not blobby)
	var fc := CELL / FINE
	var fx := nx * FINE
	var fz := nz * FINE
	var W := fx + 1
	var fh := PackedFloat32Array()
	fh.resize(W * (fz + 1))
	var fd := PackedFloat32Array()
	fd.resize(fh.size())
	for j in fz + 1:
		for i in fx + 1:
			var x := xa + i * fc
			var z := Z0 + j * fc
			fh[j * W + i] = height(x, z)
			fd[j * W + i] = path_dist(x, z)
	# normals
	var ns := PackedVector3Array()
	ns.resize(fh.size())
	for j in fz + 1:
		for i in fx + 1:
			var hl := fh[j * W + maxi(i - 1, 0)]
			var hr := fh[j * W + mini(i + 1, fx)]
			var hd := fh[maxi(j - 1, 0) * W + i]
			var hu := fh[mini(j + 1, fz) * W + i]
			ns[j * W + i] = Vector3(hl - hr, 2.0 * fc, hd - hu).normalized()
	# ambient occlusion: horizon angle in 8 directions, plus soft contact shade under props
	var ao := PackedFloat32Array()
	ao.resize(fh.size())
	var dirs := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
	var steps := [1, 3, 6, 11]
	for j in fz + 1:
		for i in fx + 1:
			var h0 := fh[j * W + i]
			var occ := 0.0
			for dvec in dirs:
				var dv: Vector2i = dvec
				var best := 0.0
				var dl := Vector2(dv).length() * fc
				for s: int in steps:
					var ii := i + dv.x * s
					var jj := j + dv.y * s
					if ii < 0 or jj < 0 or ii > fx or jj > fz:
						break
					var rise := (fh[jj * W + ii] - h0) / (dl * s)
					best = maxf(best, rise)
				occ += best / sqrt(1.0 + best * best) # sin of the horizon angle
			var a := clampf(1.0 - occ / 8.0 * 1.15, 0.0, 1.0)
			var px := xa + i * fc
			var pz := Z0 + j * fc
			for c in contact:
				var cp: Vector2 = c[0]
				var cr: float = c[1]
				var d := Vector2(px, pz).distance_to(cp)
				if d < cr * 1.25:
					a *= 1.0 - 0.42 * smoothstep(cr * 1.25, cr * 0.35, d)
			ao[j * W + i] = a
	var pal: Dictionary = PALETTES[wi]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vid := PackedInt32Array()
	vid.resize(fh.size())
	vid.fill(-1)
	var nv := 0
	var any := false
	for j in fz:
		for i in fx:
			var idx := [j * W + i, j * W + i + 1, (j + 1) * W + i + 1, (j + 1) * W + i]
			var hmax := maxf(maxf(fh[idx[0]], fh[idx[1]]), maxf(fh[idx[2]], fh[idx[3]]))
			if hmax < WATER - 1.0:
				continue
			any = true
			for q in idx:
				if vid[q] < 0:
					var qi: int = q % W
					var qj: int = q / W
					var p := Vector3(xa + qi * fc, maxf(fh[q], -3.4), Z0 + qj * fc)
					var n: Vector3 = ns[q]
					st.set_color(_color(pal, n, p.y, p.x, p.z, fd[q]))
					st.set_normal(n)
					st.set_uv(Vector2(clampf(1.0 - fd[q] / 2.0, 0.0, 1.0), ao[q]))
					st.add_vertex(p)
					vid[q] = nv
					nv += 1
			# split each quad along its flatter diagonal
			var d02 := absf(fh[idx[0]] - fh[idx[2]])
			var d13 := absf(fh[idx[1]] - fh[idx[3]])
			if d02 <= d13:
				for t in [0, 1, 2, 0, 2, 3]:
					st.add_index(vid[idx[t]])
			else:
				for t in [0, 1, 3, 1, 2, 3]:
					st.add_index(vid[idx[t]])
	if not any:
		return null
	return st.commit()

func _color(pal: Dictionary, n: Vector3, y: float, x: float, z: float, dp: float) -> Color:
	var jitter := (Art.hash2(floor(x * 1.3), floor(z * 1.3)) - 0.5) * 0.04
	var c: Color
	if y < WATER + 0.18:
		c = pal.sand.darkened(0.25 if y < WATER - 0.1 else 0.0)
	elif n.y < 0.62:
		# cliff: horizontal strata so the carved steps read
		var band := int(floor((y + 10.0) / 0.38)) % 3
		c = pal.cliff.darkened(0.06 * band)
	else:
		if pal.get("rug", false):
			# rug: big soft stripes with a cream border
			# wooden floorboards
			var patch := Art.hash2(floor(x * 0.25), floor(z * 0.25))
			c = pal.top.lerp(pal.top2, 0.5 * patch)
		else:
			var patch := Art.hash2(floor(x * 0.4), floor(z * 0.4))
			c = pal.top.lerp(pal.top2, 0.35 * patch)
		if y < WATER + 0.45:
			c = c.lerp(pal.sand, 0.6)
	return Color(clampf(c.r + jitter, 0, 1), clampf(c.g + jitter, 0, 1), clampf(c.b + jitter, 0, 1))

## Height image for the water shader (shallows and surf). R channel: height mapped
## from [-3.2, 1] to [0, 1]. Covers X0..X1, Z0..Z1 at 0.5 m per pixel.
func shore_image() -> Image:
	var w := int((X1 - X0) / CELL)
	var h := int((Z1 - Z0) / CELL)
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	for j in h:
		for i in w:
			var v := height(X0 + i * CELL, Z0 + j * CELL)
			img.set_pixel(i, j, Color(clampf((v + 3.2) / 4.2, 0, 1), 0, 0))
	return img
