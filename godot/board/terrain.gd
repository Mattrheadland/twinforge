## Island terrain for the whole board, from one height field shaped by the path.
## The path always sits on ground (ramps follow it), land away from the path steps
## down in carved terraces, and the boardwalk / lily-pad branches run over open water.
## Heavy, so it runs in the bake (tools/bake.gd), never on the phone.
class_name Terrain
extends RefCounted

const WATER := -0.9
const CELL := 0.5
const X0 := -22.0 * BoardData.LAYOUT
const X1 := 162.0 * BoardData.LAYOUT
const Z0 := -16.0 * BoardData.LAYOUT
const Z1 := 17.0 * BoardData.LAYOUT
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
			extra.append([BoardData.at(o, q.x, -0.45, q.z), 3.6 * BoardData.LAYOUT, 0.55])
	# castle keep mound, forest mountain
	var oc: Vector3 = BoardData.WORLD_DEFS[1].origin
	extra.append([BoardData.at(oc, 1, 3.0, -0.5), 2.2 * BoardData.LAYOUT, 0.9])
	var of: Vector3 = BoardData.WORLD_DEFS[4].origin
	extra.append([BoardData.at(of, 14, 5.6, -7), 2.0 * BoardData.LAYOUT, 1.1])
	extra.append([BoardData.at(of, 17.5, 7.5, -9.5), 1.4 * BoardData.LAYOUT, 1.0])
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

## One chunk of terrain (world wi) as a faceted vertex-coloured mesh, or null.
func build_world(wi: int) -> ArrayMesh:
	var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
	var xa := o.x - BoardData.WORLD_GAP * 0.5 - (6.0 * BoardData.LAYOUT if wi == 0 else 0.0)
	var xb := o.x + BoardData.WORLD_GAP * 0.5 + (6.0 * BoardData.LAYOUT if wi == 4 else 0.0)
	var nx := int((xb - xa) / CELL)
	var nz := int((Z1 - Z0) / CELL)
	var hs := PackedFloat32Array()
	hs.resize((nx + 1) * (nz + 1))
	var dps := PackedFloat32Array()
	dps.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			var x := xa + i * CELL
			var z := Z0 + j * CELL
			hs[j * (nx + 1) + i] = height(x, z)
			dps[j * (nx + 1) + i] = path_dist(x, z)
	# smooth normals for the rolling tops (sculpted, not low-poly); cliffs stay carved
	var ns := PackedVector3Array()
	ns.resize(hs.size())
	for j in nz + 1:
		for i in nx + 1:
			var hl := hs[j * (nx + 1) + maxi(i - 1, 0)]
			var hr := hs[j * (nx + 1) + mini(i + 1, nx)]
			var hd := hs[maxi(j - 1, 0) * (nx + 1) + i]
			var hu := hs[mini(j + 1, nz) * (nx + 1) + i]
			ns[j * (nx + 1) + i] = Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized()
	var pal: Dictionary = PALETTES[wi]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for j in nz:
		for i in nx:
			var idx := [j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i]
			var hmax := maxf(maxf(hs[idx[0]], hs[idx[1]]), maxf(hs[idx[2]], hs[idx[3]]))
			if hmax < WATER - 1.0:
				continue
			any = true
			var v := []
			for q in 4:
				var ii := i + (1 if q == 1 or q == 2 else 0)
				var jj := j + (1 if q >= 2 else 0)
				v.append(Vector3(xa + ii * CELL, maxf(hs[idx[q]], -3.4), Z0 + jj * CELL))
			# alternate the diagonal for a less gridded facet pattern
			var tris := [[0, 2, 1], [0, 3, 2]] if (i + j) % 2 == 0 else [[0, 3, 1], [1, 3, 2]]
			for tr in tris:
				var a: Vector3 = v[tr[0]]
				var b: Vector3 = v[tr[1]]
				var c: Vector3 = v[tr[2]]
				var n := (b - a).cross(c - a).normalized()
				if n.y < 0:
					n = -n
				var cy := (a.y + b.y + c.y) / 3.0
				var cx := (a.x + b.x + c.x) / 3.0
				var cz := (a.z + b.z + c.z) / 3.0
				var dp := (dps[idx[tr[0]]] + dps[idx[tr[1]]] + dps[idx[tr[2]]]) / 3.0
				var col := _color(pal, n, cy, cx, cz, dp)
				var ia: int = idx[tr[0]]
				var ib: int = idx[tr[1]]
				var ic: int = idx[tr[2]]
				var smooth := n.y >= 0.62 and ns[ia].y >= 0.62 and ns[ib].y >= 0.62 and ns[ic].y >= 0.62
				if (c - a).cross(b - a).y < 0:
					var tmp := b
					b = c
					c = tmp
					var ti := ib
					ib = ic
					ic = ti
				if smooth:
					st.set_color(col)
					st.set_normal(ns[ia])
					st.add_vertex(a)
					st.set_normal(ns[ib])
					st.add_vertex(b)
					st.set_normal(ns[ic])
					st.add_vertex(c)
				else:
					Art.tri(st, a, b, c, col)
	if not any:
		return null
	return st.commit()

func _color(pal: Dictionary, n: Vector3, y: float, x: float, z: float, dp: float) -> Color:
	var jitter := (Art.hash2(x * 3.1, z * 2.7) - 0.5) * 0.06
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
			var s := posmod(int(floor(x / 0.9)), 3)
			c = pal.top if s == 0 else (pal.top2 if s == 1 else pal.top.darkened(0.06))
		else:
			var patch := Art.hash2(floor(x * 0.4), floor(z * 0.4))
			c = pal.top.lerp(pal.top2, 0.35 * patch)
		if y < WATER + 0.45:
			c = c.lerp(pal.sand, 0.6)
		if dp < 1.25:
			c = c.lerp(pal.path, smoothstep(1.25, 0.6, dp))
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
