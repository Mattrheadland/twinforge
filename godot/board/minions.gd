## Minion figurines for the board, all made in code. Minions.build(id) returns a
## MinionFigure: a handful of faceted, vertex-coloured parts (body, head, limbs...)
## that the figure animates with its own personality idle.
## Each figure faces +Z, stands on y = 0 and is about 1.0 tall (giant: 2.6, with a
## crown and a glowing ring so it reads as a boss). Budget: <= 8 meshes and
## roughly 1,500-3,000 triangles a figure, so a board full of them stays light.
class_name Minions
extends RefCounted

const NONE := Color(0, 0, 0, 0)
const PUPIL := Color("#1D1828")
const SCLERA := Color("#FBF8F1")
const MOUTH := Color("#3A1626")
const BLUSH := Color("#F08A8A")
const GOLD := Color("#F2BE45")
## Curve detail for the rounded parts: how many more segments balls, limbs and
## lathes get than the counts written in each build (Jitterbones keeps 1.0, its
## sharp bones are meant to be blocky). Set per figure in build().
const DETAIL := 1.5
static var _q := 1.0
static var _cur := ""       # figure being built, for the shared mesh cache
static var _part_i := 0
static var _cache := {}
## Surface texture per minion (board/minion_skin.gdshader): kind, repeats per metre,
## body bump depth, colour-variation strength and, optionally, body roughness and metalness. Jitterbones keeps its plain blocky look.
const SKIN := {
	"rexlet": ["scales", 6.0, 0.0026, 0.8], "squirrel": ["fur", 5.0, 0.0032, 1.0],
	"squire": ["tin", 4.0, 0.0011, 0.7, 0.3, 0.35], "minnow": ["scales", 6.5, 0.0026, 0.8],
	"crab": ["shell", 5.0, 0.0028, 0.9], "frog": ["pebble", 6.0, 0.0026, 0.9],
	"sprout": ["bark", 3.6, 0.007, 1.0], "imp": ["velvet", 5.0, 0.002, 1.0],
}
static var _skin_id := ""
static var _skin_col := Color.GRAY
static var _skin_mats := {}

## One part's mesh: a painted surface plus optional glowing surfaces.
class Kit:
	var st := SurfaceTool.new()
	var glows := {}
	var rough := 0.72
	var rim := 0.3
	var main_mat: Material = null
	# soft shading (board/minion_smooth.gd); Jitterbones keeps its flat facets as Matt asked
	var smooth := not Minions._cur.begins_with("bones")

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func g(col: Color, energy: float = 0.35) -> SurfaceTool:
		var key := "%s_%.2f" % [col.to_html(), energy]
		if not glows.has(key):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			glows[key] = [col, energy, s]
		var e: Array = glows[key]
		return e[2]

	func mesh() -> ArrayMesh:
		# figures of one kind are built the same every time, so each part's mesh
		# is made once and shared (the soft shading pass is the slow bit)
		var key := "%s#%d" % [Minions._cur, Minions._part_i]
		Minions._part_i += 1
		if Minions._cur != "" and Minions._cache.has(key):
			return Minions._cache[key]
		var m := _build()
		if Minions._cur != "":
			Minions._cache[key] = m
		return m

	func _build() -> ArrayMesh:
		var m := ArrayMesh.new()
		var mm := main_mat
		if mm == null:
			mm = Minions.skin_mat(rough, rim) if Minions.SKIN.has(Minions._skin_id) else Art.vmat(rough, rim)
		_commit(m, st, mm)
		for key in glows:
			var e: Array = glows[key]
			var c: Color = e[0]
			var en: float = e[1]
			var s: SurfaceTool = e[2]
			_commit(m, s, Art.glow_mat(c, en))
		return m

	func _commit(m: ArrayMesh, s: SurfaceTool, mat: Material) -> void:
		var arr := s.commit_to_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if v.size() == 0:
			return
		if smooth:
			arr = MinionSmooth.arrays(arr)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, mat)

# ------------------------------------------------------------------ entry

static func build(id: String, giant: bool = false) -> Node3D:
	if not Roster.MINIONS.has(id):
		push_warning("Minions.build: unknown minion '%s', using rexlet" % id)
		id = "rexlet"
	var d: Dictionary = Roster.MINIONS[id]
	var f := MinionFigure.new()
	f.name = "Minion_" + id
	f.id = id
	f.idle = d.idle
	f.giant = giant
	var rig := Node3D.new()
	rig.name = "rig"
	f.add_child(rig)
	f.parts["rig"] = rig
	var c: Color = d.color
	var a: Color = d.accent
	_q = 1.0 if id == "bones" else DETAIL
	_cur = id
	_skin_id = id
	_skin_col = c
	_part_i = 0
	match id:
		"rexlet": _rexlet(f, c, a)
		"squirrel": _squirrel(f, c, a)
		"squire": _squire(f, c, a)
		"minnow": _minnow(f, c, a)
		"crab": _crab(f, c, a)
		"frog": _frog(f, c, a)
		"sprout": _sprout(f, c, a)
		"imp": _imp(f, c, a)
		"bones": _bones(f, c, a)
	_use_baked(f, id)
	if giant:
		_cur = id + "+giant"
		_part_i = 0
		_crown(f, a, c)
		f.scale = Vector3.ONE * 2.6
	_q = 1.0
	_cur = ""
	_skin_id = ""
	f.set_rest()
	return f

# ------------------------------------------------------------------ sculpted minions
# Final character audit (Nov 29): each minion can have a sculpted model, made with the same
# sculpt kit as the fighters (board/minion_models/<id>.rigged.glb plus baked albedo, normal and
# emit maps). It is rigid-skinned with one bone per moving part, named as the parts here, so each
# part's code-built mesh is swapped for its sculpted piece and every idle, cheer and hit still
# moves the same nodes. The code build still runs first: it sets the parts, their pivots and the
# crown spot. A part the sculpt doesn't cover keeps its code-built mesh. No model: all code-built.
const BAKED_DIR := "res://board/minion_models/"
const BAKED_SCALE := 0.5   # sculpts are made at twice minion size, in sculpt-kit axes (front +X)
static var _baked := {}    # id -> {part name: ArrayMesh}, built once per kind and shared

static func _use_baked(f: MinionFigure, id: String) -> void:
	var meshes := _baked_parts(id, f)
	if meshes.is_empty():
		return
	for n in meshes:
		var mi := f.parts.get(n) as MeshInstance3D
		if mi:
			mi.mesh = meshes[n]

static func _baked_parts(id: String, f: MinionFigure) -> Dictionary:
	if _baked.has(id):
		return _baked[id]
	var out := {}
	_baked[id] = out
	var path := BAKED_DIR + id + ".rigged.glb"
	if not ResourceLoader.exists(path):
		return out
	var sc: Node = (load(path) as PackedScene).instantiate()
	var mi := _skinned(sc)
	if mi == null or mi.mesh == null or mi.skin == null:
		sc.free()
		return out
	var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	var bind_names: Array[String] = []
	for i in mi.skin.get_bind_count():
		var nm := String(mi.skin.get_bind_name(i))
		if nm == "" and skel != null and mi.skin.get_bind_bone(i) >= 0:
			nm = skel.get_bone_name(mi.skin.get_bind_bone(i))
		bind_names.append(nm)
	var mat := _baked_mat(id)
	var arr := mi.mesh.surface_get_arrays(0)
	sc.free()
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var TG = arr[Mesh.ARRAY_TANGENT]
	var UV: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var B: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var nb := 4 if B.size() == V.size() * 4 else 8
	# each vertex's part: its heaviest bone
	var vpart := PackedStringArray()
	vpart.resize(V.size())
	for v in V.size():
		var best := 0
		for j in nb:
			if W[v * nb + j] > W[v * nb + best]:
				best = j
		var bi := B[v * nb + best]
		vpart[v] = bind_names[bi] if bi < bind_names.size() else ""
	# sort triangles into parts (by the first corner's part)
	var tris := {}
	for t in range(0, I.size(), 3):
		var pn := vpart[I[t]]
		if not f.parts.has(pn) or pn == "rig":
			continue
		if not tris.has(pn):
			tris[pn] = PackedInt32Array()
		var a: PackedInt32Array = tris[pn]
		a.append(I[t]); a.append(I[t + 1]); a.append(I[t + 2])
		tris[pn] = a
	var has_tan: bool = TG != null and (TG as PackedFloat32Array).size() == V.size() * 4
	for pn in tris:
		var origin := _rig_pos(f.parts[pn], f.parts["rig"])
		var remap := {}
		var pv := PackedVector3Array(); var pnm := PackedVector3Array(); var puv := PackedVector2Array()
		var ptg := PackedFloat32Array(); var idx := PackedInt32Array()
		for old: int in tris[pn]:
			if not remap.has(old):
				remap[old] = pv.size()
				var q: Vector3 = V[old]
				pv.append(Vector3(-q.z, q.y, q.x) * BAKED_SCALE - origin)
				var nn: Vector3 = N[old]
				pnm.append(Vector3(-nn.z, nn.y, nn.x))
				puv.append(UV[old])
				if has_tan:
					var tg: PackedFloat32Array = TG
					ptg.append(-tg[old * 4 + 2]); ptg.append(tg[old * 4 + 1]); ptg.append(tg[old * 4]); ptg.append(tg[old * 4 + 3])
			idx.append(remap[old])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = pv
		a[Mesh.ARRAY_NORMAL] = pnm
		a[Mesh.ARRAY_TEX_UV] = puv
		if has_tan:
			a[Mesh.ARRAY_TANGENT] = ptg
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, mat)
		out[pn] = m
	return out

static func _skinned(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).skin != null:
		return n
	for c in n.get_children():
		var r := _skinned(c)
		if r:
			return r
	return null

# A part's rest position in the rig's space (parts never rotate at rest).
static func _rig_pos(n: Node3D, rig: Node3D) -> Vector3:
	var t := Transform3D()
	while n != null and n != rig:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t.origin

# The fighters' own toy paint (shaders/toy.gdshader) with the sculpt's baked maps.
## Toy-shader look for the sculpted minions: the same shine and rim as the main fighters
## (TFLook), plus a pulsing glow where the baked emit map marks one (sprout's carved face).
const BAKED_LOOK := {"gloss_k": 1.0, "fill_k": 0.35, "rim_pow": 2.2, "contrast": 1.1, "rim_k": 1.0, "sat": 1.12}
const BAKED_GLOW := {
	"sprout": {"emit_energy": 1.4, "emit_color": Color(1.0, 0.72, 0.2), "emit_pulse": 0.3},
	"imp": {"emit_energy": 0.8, "emit_color": Color(1.0, 0.55, 0.8), "emit_pulse": 0.2},
}

static func _baked_mat(id: String) -> Material:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toy.gdshader")
	for k in ["albedo", "normal", "emit"]:
		var tp := BAKED_DIR + "%s_%s.png" % [id, k]
		if ResourceLoader.exists(tp):
			m.set_shader_parameter(k + "_tex", load(tp))
	for k in BAKED_LOOK:
		m.set_shader_parameter(k, BAKED_LOOK[k])
	var glow: Dictionary = BAKED_GLOW.get(id, {})
	for k in glow:
		m.set_shader_parameter(k, glow[k])
	return m

## The textured paint for a minion's parts (one cached material per minion, roughness and rim).
static func skin_mat(rough: float, rim: float) -> Material:
	var key := "%s_%.2f_%.2f" % [_skin_id, rough, rim]
	if _skin_mats.has(key):
		return _skin_mats[key]
	var sk: Array = SKIN[_skin_id]
	var m := ShaderMaterial.new()
	m.shader = preload("res://board/minion_skin.gdshader")
	m.set_shader_parameter("detail_tex", load("res://board/minion_tex/%s.png" % sk[0]))
	m.set_shader_parameter("main_col", Vector3(_skin_col.r, _skin_col.g, _skin_col.b))
	m.set_shader_parameter("tiles", sk[1])
	m.set_shader_parameter("bump_body", sk[2])
	m.set_shader_parameter("colour_k", sk[3])
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("rim_amt", rim)
	if sk.size() > 4:
		m.set_shader_parameter("rough_body", sk[4])
		m.set_shader_parameter("metal_body", sk[5])
	_skin_mats[key] = m
	return m

## Count of meshes and triangles in a built figure (for budgets and tools).
static func stats(n: Node) -> Vector2i:
	var meshes := 0
	var tris := 0
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			meshes += 1
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				tris += v.size() / 3
	for ch in n.get_children():
		var sub := stats(ch)
		meshes += sub.x
		tris += sub.y
	return Vector2i(meshes, tris)

# ------------------------------------------------------------------ geometry helpers

static func _add(f: MinionFigure, nm: String, k: Kit, pos: Vector3, parent: Node3D = null, shadows: bool = true) -> MeshInstance3D:
	var par: Node3D = parent if parent != null else f.parts["rig"]
	var mi := Art.mesh_instance(k.mesh(), null, par, pos, shadows)
	mi.name = nm
	f.parts[nm] = mi
	return mi

## Basis whose Y axis points along dir.
static func _basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var ref := Vector3.UP if absf(y.y) < 0.95 else Vector3.BACK
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)

## Basis whose Z axis (front) points along dir, X stays level.
static func _basis_z(dir: Vector3) -> Basis:
	var z := dir.normalized()
	var ref := Vector3.UP if absf(z.y) < 0.98 else Vector3.BACK
	var x := ref.cross(z).normalized()
	var y := z.cross(x).normalized()
	return Basis(x, y, z)

static func _seg(n: int, lo: int = 3) -> int:
	return maxi(lo, int(round(n * _q)))

## Ball with this figure's curve detail.
static func _ball(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, seg: int = 8, rings: int = 5) -> void:
	Art.add_ball(st, c, r, col, _seg(seg), _seg(rings, 2))

## Prism with this figure's curve detail (round sides only; 4-sided stays square).
static func _prism(st: SurfaceTool, base: Vector3, r0: float, r1: float, h: float, n: int, col: Color, top_col: Color = Color(0, 0, 0, 0), rot: float = 0.0, basis: Basis = Basis()) -> void:
	Art.add_prism(st, base, r0, r1, h, _seg(n) if n > 4 else n, col, top_col, rot, basis)

## Tapered limb from a to b.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, n: int = 6) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	_prism(st, a, r0, r1, d.length(), n, col, NONE, 0.0, _basis_y(d))

static func _cone(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n: int = 5) -> void:
	_limb(st, a, b, r, 0.0, col, n)

## Oriented faceted ellipsoid (rings j0..j1 only, for caps and lids).
static func _oball(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, seg: int, rings: int, b: Basis = Basis(), j0: int = 0, j1: int = -1) -> void:
	var rq := _seg(rings, 2)
	j0 = int(round(float(j0) * rq / rings))
	j1 = -1 if j1 < 0 else int(round(float(j1) * rq / rings))
	rings = rq
	seg = _seg(seg)
	var je := rings if j1 < 0 else j1
	for j in range(j0, je):
		var v0 := PI * j / rings
		var v1 := PI * (j + 1) / rings
		var shade := 0.88 + 0.12 * cos(v0 * 0.9)
		var cc := Color(col.r * shade, col.g * shade, col.b * shade)
		for i in seg:
			var u0 := TAU * i / seg
			var u1 := TAU * (i + 1) / seg
			var p00 := c + b * Vector3(sin(v0) * cos(u0) * r.x, cos(v0) * r.y, sin(v0) * sin(u0) * r.z)
			var p10 := c + b * Vector3(sin(v0) * cos(u1) * r.x, cos(v0) * r.y, sin(v0) * sin(u1) * r.z)
			var p01 := c + b * Vector3(sin(v1) * cos(u0) * r.x, cos(v1) * r.y, sin(v1) * sin(u0) * r.z)
			var p11 := c + b * Vector3(sin(v1) * cos(u1) * r.x, cos(v1) * r.y, sin(v1) * sin(u1) * r.z)
			# wound so the outside is the front face (glow materials cull back faces)
			if j > 0:
				Art.tri(st, p00, p11, p10, cc)
			if j < rings - 1:
				Art.tri(st, p00, p01, p11, cc)

## Surface of revolution from (radius, height) pairs; one colour per band.
static func _lathe(st: SurfaceTool, base: Vector3, prof: Array, cols: Array, n: int, b: Basis = Basis(), rot: float = 0.0, alt: float = 0.0) -> void:
	if alt == 0.0 and n > 4:
		n = _seg(n)
	for j in prof.size() - 1:
		var p0: Vector2 = prof[j]
		var p1: Vector2 = prof[j + 1]
		var col: Color = cols[mini(j, cols.size() - 1)]
		for i in n:
			var a0 := rot + TAU * i / n
			var a1 := rot + TAU * (i + 1) / n
			var cc := col.darkened(alt) if i % 2 == 1 else col
			var shade := 0.93 + 0.07 * cos(a0 - 0.8)
			cc = Color(cc.r * shade, cc.g * shade, cc.b * shade)
			var v00 := base + b * Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v10 := base + b * Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v01 := base + b * Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := base + b * Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			if p0.x < 0.0001:
				Art.tri(st, v00, v01, v11, cc)
			elif p1.x < 0.0001:
				Art.tri(st, v00, v01, v10, cc)
			else:
				Art.quad(st, v00, v01, v11, v10, cc)

## Point on an ellipsoid; yaw 0 / pitch 0 is straight out the front (+Z).
static func _surf(c: Vector3, r: Vector3, yaw: float, pitch: float, lift: float = 0.0) -> Vector3:
	var d := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	return c + d * r * (1.0 + lift)

## Outward normal of an ellipsoid at that same point.
static func _snorm(r: Vector3, yaw: float, pitch: float) -> Vector3:
	var d := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	return Vector3(d.x / r.x, d.y / r.y, d.z / r.z).normalized()

## Big cartoon eye: sclera, pupil (optionally an iris ring), two white glints.
static func _eye(k: Kit, c: Vector3, r: float, dir: Vector3, look: Vector2 = Vector2.ZERO, iris: Color = NONE, pupil: Color = PUPIL, sclera: Color = SCLERA, lid: Color = NONE, lid_tilt: float = 0.3) -> void:
	var b := _basis_z(dir)
	_oball(k.st, c, Vector3(r, r, r), sclera, 10, 6, b)
	var pc := c + b * Vector3(look.x * r * 0.32, look.y * r * 0.3, r * 0.47)
	if iris.a > 0.0:
		_oball(k.st, pc - b.z * r * 0.02, Vector3(r * 0.7, r * 0.7, r * 0.56), iris, 10, 5, b)
		_oball(k.st, pc + b.z * r * 0.05, Vector3(r * 0.44, r * 0.44, r * 0.54), pupil, 8, 4, b)
	else:
		_oball(k.st, pc, Vector3(r * 0.62, r * 0.62, r * 0.56), pupil, 10, 5, b)
	var gl := k.g(Color.WHITE, 0.3)
	_oball(gl, pc + b * Vector3(-0.24 * r, 0.27 * r, 0.52 * r), Vector3(0.21 * r, 0.21 * r, 0.1 * r), Color.WHITE, 6, 4, b)
	_oball(gl, pc + b * Vector3(0.22 * r, -0.2 * r, 0.5 * r), Vector3(0.1 * r, 0.1 * r, 0.05 * r), Color.WHITE, 5, 3, b)
	if lid.a > 0.0:
		_oball(k.st, c, Vector3(r, r, r) * 1.12, lid, 10, 6, b * Basis(Vector3.RIGHT, lid_tilt), 0, 2)

## Curved smile strip painted on an ellipsoid.
static func _smile(st: SurfaceTool, c: Vector3, r: Vector3, pitch: float, span: float, curve: float, thick: float, col: Color, lift: float = 0.035, n: int = 7) -> void:
	for i in n:
		var u0 := -span + 2.0 * span * i / n
		var u1 := -span + 2.0 * span * (i + 1) / n
		var f0 := u0 / span
		var f1 := u1 / span
		var p0 := pitch + curve * f0 * f0
		var p1 := pitch + curve * f1 * f1
		var t0 := thick * (1.0 - 0.65 * f0 * f0)
		var t1 := thick * (1.0 - 0.65 * f1 * f1)
		Art.quad(st, _surf(c, r, u0, p0 + t0 * 0.35, lift), _surf(c, r, u1, p1 + t1 * 0.35, lift),
			_surf(c, r, u1, p1 - t1 * 0.65, lift), _surf(c, r, u0, p0 - t0 * 0.65, lift), col)

## Flat oval decal (blush, spot) lying on an ellipsoid surface.
static func _decal(st: SurfaceTool, c: Vector3, r: Vector3, yaw: float, pitch: float, size: Vector2, col: Color, lift: float = 0.02) -> void:
	var p := _surf(c, r, yaw, pitch, lift)
	var b := _basis_z(_snorm(r, yaw, pitch))
	_oball(st, p, Vector3(size.x, size.y, 0.006), col, 8, 4, b)

## Smooth tube swept through pts (Catmull-Rom), radius per point, rounded ends.
## col_out paints the side facing `out_dir` (a lighter edge), col the rest;
## `fluff` scallops the radius along the length for a soft furry outline.
static func _tube(st: SurfaceTool, pts: Array, rads: Array, col: Color, col_out: Color, out_dir: Vector3, ring: int = 10, steps: int = 4, fluff: float = 0.0) -> void:
	ring = _seg(ring)
	var cs: Array = []
	var rs: Array = []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for k in steps:
			var t := float(k) / steps
			var t2 := t * t
			var t3 := t2 * t
			cs.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
			rs.append(lerpf(rads[i], rads[i + 1], t * t * (3.0 - 2.0 * t)))
	cs.append(pts[pts.size() - 1])
	rs.append(rads[rads.size() - 1])
	var m := cs.size()
	# frames carried along the curve so the rings never twist
	var tan0: Vector3 = (cs[1] - cs[0]).normalized()
	var nrm := tan0.cross(Vector3.RIGHT if absf(tan0.x) < 0.9 else Vector3.UP).normalized()
	var rings_pts: Array = []
	var rings_col: Array = []
	for i in m:
		var tg: Vector3 = ((cs[mini(i + 1, m - 1)] as Vector3) - (cs[maxi(i - 1, 0)] as Vector3)).normalized()
		nrm = (nrm - tg * nrm.dot(tg)).normalized()
		var bn := tg.cross(nrm)
		var r: float = rs[i] * (1.0 + fluff * (0.5 + 0.5 * cos(float(i) / steps * TAU)))
		var row: Array = []
		var crow: Array = []
		for j in ring:
			var a := TAU * j / ring
			var d := nrm * cos(a) + bn * sin(a)
			row.append((cs[i] as Vector3) + d * r)
			crow.append(col.lerp(col_out, clampf(d.dot(out_dir) * 1.6 - 0.4, 0.0, 1.0)))
		rings_pts.append(row)
		rings_col.append(crow)
	for i in m - 1:
		for j in ring:
			var j1 := (j + 1) % ring
			var cc: Color = (rings_col[i][j] as Color).lerp(rings_col[i + 1][j1], 0.5)
			Art.quad(st, rings_pts[i][j], rings_pts[i + 1][j], rings_pts[i + 1][j1], rings_pts[i][j1], cc)
	# rounded caps
	_ball(st, cs[0], Vector3.ONE * rs[0], col, ring, 6)
	_ball(st, cs[m - 1], Vector3.ONE * rs[m - 1], col_out.lerp(col, 0.4), ring, 6)

## Limb with ball ends, so joints read round.
static func _capsule(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, n: int = 8) -> void:
	_limb(st, a, b, r0, r1, col, n)
	_ball(st, a, Vector3.ONE * r0, col, n, 5)
	_ball(st, b, Vector3.ONE * r1, col, n, 5)

## Spike sticking out of an ellipsoid along its normal.
static func _spike(st: SurfaceTool, c: Vector3, r: Vector3, yaw: float, pitch: float, length: float, rad: float, col: Color, n: int = 4) -> void:
	var p := _surf(c, r, yaw, pitch, -0.08)
	var nrm := _snorm(r, yaw, pitch)
	_cone(st, p, p + nrm * length, rad, col, n)

## Fan of triangles from a root point through rim points (fins, wings).
static func _fan(st: SurfaceTool, root: Vector3, rim: Array, col_a: Color, col_b: Color) -> void:
	for i in rim.size() - 1:
		var p0: Vector3 = rim[i]
		var p1: Vector3 = rim[i + 1]
		Art.tri(st, root, p0, p1, col_a if i % 2 == 0 else col_b)

## Flat ring (annulus) in XZ at height y.
static func _ring(st: SurfaceTool, c: Vector3, r0: float, r1: float, n: int, col: Color, rot: float = 0.0) -> void:
	for i in n:
		var a0 := rot + TAU * i / n
		var a1 := rot + TAU * (i + 1) / n
		var i0 := c + Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var i1 := c + Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var o0 := c + Vector3(cos(a0) * r1, 0, sin(a0) * r1)
		var o1 := c + Vector3(cos(a1) * r1, 0, sin(a1) * r1)
		if r0 < 0.0001:
			Art.tri(st, c, o0, o1, col)
		else:
			Art.quad(st, i0, o0, o1, i1, col)

# ------------------------------------------------------------------ the nine

## Rexlet: chubby baby dino, oversized dented hand-me-down helmet with a loose chin
## strap and a sticking-plaster patch, tiny arms, long tail.
static func _rexlet(f: MinionFigure, c: Color, a: Color) -> void:
	var belly := Color("#F5D9A4")
	var dark := c.darkened(0.3)
	var claw := Color("#FFF3DC")
	# body
	var k := Kit.new()
	var bc := Vector3(0, 0.41, -0.02)
	var br := Vector3(0.2, 0.22, 0.19)
	_ball(k.st, bc, br, c, 10, 6)
	_ball(k.st, Vector3(0, 0.38, 0.075), Vector3(0.15, 0.17, 0.125), belly, 10, 6)
	for i in 3:
		_spike(k.st, bc, br, PI, 1.05 - i * 0.42, 0.075 - i * 0.01, 0.042, dark)
	_add(f, "body", k, Vector3.ZERO)
	# tail
	k = Kit.new()
	_limb(k.st, Vector3(0, 0, 0.04), Vector3(0, -0.06, -0.16), 0.12, 0.085, c, 7)
	_ball(k.st, Vector3(0, -0.06, -0.16), Vector3.ONE * 0.085, c, 7, 4)
	_limb(k.st, Vector3(0, -0.06, -0.16), Vector3(0, -0.15, -0.34), 0.085, 0.02, c, 7)
	_cone(k.st, Vector3(0, 0.06, -0.12), Vector3(0, 0.12, -0.18), 0.035, dark, 4)
	_cone(k.st, Vector3(0, 0.0, -0.24), Vector3(0, 0.05, -0.29), 0.028, dark, 4)
	_add(f, "tail", k, Vector3(0, 0.33, -0.16))
	# legs
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		_ball(k.st, Vector3(0, -0.05, 0), Vector3(0.105, 0.125, 0.12), c, 8, 5)
		_limb(k.st, Vector3(0, -0.1, 0), Vector3(0, -0.22, 0.02), 0.075, 0.07, c, 7)
		_ball(k.st, Vector3(0, -0.235, 0.05), Vector3(0.085, 0.048, 0.12), c.darkened(0.06), 8, 4)
		for tz: float in [-1.0, 0.0, 1.0]:
			_cone(k.st, Vector3(tz * 0.04, -0.245, 0.13), Vector3(tz * 0.052, -0.255, 0.2), 0.022, claw, 4)
		_add(f, "leg_r" if s > 0 else "leg_l", k, Vector3(s * 0.12, 0.285, 0.0))
	# arms (tiny)
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		_limb(k.st, Vector3.ZERO, Vector3(s * 0.03, -0.07, 0.07), 0.045, 0.036, c, 6)
		_ball(k.st, Vector3(s * 0.03, -0.075, 0.075), Vector3(0.045, 0.04, 0.045), c, 6, 4)
		_cone(k.st, Vector3(s * 0.04, -0.09, 0.1), Vector3(s * 0.045, -0.11, 0.135), 0.015, claw, 4)
		_cone(k.st, Vector3(s * 0.015, -0.09, 0.1), Vector3(s * 0.012, -0.11, 0.135), 0.015, claw, 4)
		_add(f, "arm_r" if s > 0 else "arm_l", k, Vector3(s * 0.15, 0.5, 0.1))
	# head
	k = Kit.new()
	var hc := Vector3(0, 0.13, 0.02)
	var hr := Vector3(0.195, 0.165, 0.18)
	_ball(k.st, hc, hr, c, 12, 8)
	var sc := Vector3(0, 0.065, 0.15)
	var sr := Vector3(0.145, 0.1, 0.13)
	_ball(k.st, sc, sr, c, 12, 7)
	_ball(k.st, Vector3(0, 0.03, 0.14), Vector3(0.125, 0.055, 0.11), belly, 10, 5)
	for s: float in [-1.0, 1.0]:
		_decal(k.st, sc, sr, s * 0.22, 0.42, Vector2(0.014, 0.01), dark.darkened(0.3), 0.03)
		_decal(k.st, hc, hr, s * 0.95, -0.15, Vector2(0.035, 0.022), BLUSH, 0.03)
		_eye(k, _surf(hc, hr, s * 0.43, 0.3, -0.2), 0.078, _snorm(hr, s * 0.38, 0.28), Vector2(-s * 0.15, 0.0))
		_cone(k.st, _surf(sc, sr, s * 0.25, -0.14, 0.0), _surf(sc, sr, s * 0.25, -0.14, 0.0) + Vector3(0, -0.035, 0.008), 0.016, claw, 4)
	_smile(k.st, sc, sr, -0.12, 0.62, 0.22, 0.05, MOUTH, 0.04)
	# helmet: too big, tilted, a little spike on top, rivets, a patched dent
	var hb := Basis(Vector3.BACK, 0.2) * Basis(Vector3.RIGHT, -0.18)
	var hbase := hc + Vector3(0.0, 0.07, -0.02)
	_lathe(k.st, hbase, [Vector2(0.235, -0.005), Vector2(0.24, 0.025), Vector2(0.205, 0.045), Vector2(0.2, 0.09), Vector2(0.17, 0.155), Vector2(0.105, 0.205), Vector2(0.0, 0.228)],
		[a.darkened(0.25), a.darkened(0.1), a, a.lightened(0.05), a.lightened(0.12), a.lightened(0.2)], 12, hb)
	_cone(k.st, hbase + hb * Vector3(0, 0.215, 0), hbase + hb * Vector3(0, 0.31, -0.02), 0.035, Color("#E8A23A"), 5)
	for i in 5:
		var ang := -PI * 0.15 + i * PI * 0.32
		_ball(k.st, hbase + hb * Vector3(cos(ang) * 0.238, 0.012, sin(ang) * 0.238), Vector3.ONE * 0.016, a.lightened(0.35), 5, 3)
	var pa := 0.5
	var pp := hbase + hb * Vector3(cos(pa) * 0.188, 0.1, sin(pa) * 0.188)
	var pb := _basis_z(hb * Vector3(cos(pa), 0.55, sin(pa)))
	Art.add_bevel_box(k.st, pp, Vector3(0.1, 0.03, 0.012), 0.006, Color("#E9C79A"), NONE, pb * Basis(Vector3.BACK, 0.6))
	Art.add_bevel_box(k.st, pp, Vector3(0.1, 0.03, 0.012), 0.006, Color("#E9C79A"), NONE, pb * Basis(Vector3.BACK, -0.6))
	# loose chin strap on one side
	_limb(k.st, hbase + hb * Vector3(-0.225, 0.0, 0.05), hc + Vector3(-0.15, -0.13, 0.07), 0.013, 0.013, Color("#7A4E2C"), 4)
	Art.add_bevel_box(k.st, hc + Vector3(-0.15, -0.14, 0.07), Vector3(0.03, 0.03, 0.012), 0.005, GOLD)
	_add(f, "head", k, Vector3(0, 0.575, 0.04))
	f.crown_part = "head"
	f.crown_pos = hbase + hb * Vector3(0, 0.2, 0)
	f.crown_size = 1.15

## Sneaky Squirrel: sits up clutching an acorn, half-lidded sideways glance, tall
## tufted ears and a huge S-curled fluffy tail that towers over its head.
static func _squirrel(f: MinionFigure, c: Color, a: Color) -> void:
	var dark := c.darkened(0.25)
	var light := c.lightened(0.12)
	var k := Kit.new()
	_ball(k.st, Vector3(0, 0.29, 0), Vector3(0.165, 0.2, 0.15), c, 10, 6)
	_ball(k.st, Vector3(0, 0.27, 0.065), Vector3(0.12, 0.16, 0.1), a, 10, 6)
	for s: float in [-1.0, 1.0]:
		_ball(k.st, Vector3(s * 0.115, 0.13, 0.04), Vector3(0.09, 0.1, 0.11), c, 8, 5)
		_ball(k.st, Vector3(s * 0.1, 0.025, 0.13), Vector3(0.05, 0.028, 0.09), dark, 8, 4)
	# the acorn
	_ball(k.st, Vector3(0, 0.3, 0.175), Vector3(0.05, 0.06, 0.05), Color("#E0A95A"), 8, 5)
	_ball(k.st, Vector3(0, 0.345, 0.175), Vector3(0.056, 0.03, 0.056), Color("#5C3A1E"), 8, 4)
	_limb(k.st, Vector3(0, 0.37, 0.175), Vector3(0.01, 0.4, 0.175), 0.009, 0.007, Color("#5C3A1E"), 4)
	_add(f, "body", k, Vector3.ZERO)
	# tail: one big fluffy S-curl rising behind the left shoulder, curling over at
	# the top, with a frosted outer edge and a pale tip
	k = Kit.new()
	var pts := [Vector3(0, 0.03, -0.04), Vector3(-0.03, 0.16, -0.12), Vector3(-0.07, 0.33, -0.16), Vector3(-0.09, 0.5, -0.14),
		Vector3(-0.1, 0.66, -0.08), Vector3(-0.15, 0.8, -0.01), Vector3(-0.25, 0.86, 0.03), Vector3(-0.33, 0.8, 0.05), Vector3(-0.34, 0.71, 0.04)]
	var rad := [0.085, 0.13, 0.165, 0.18, 0.17, 0.15, 0.125, 0.1, 0.075]
	_tube(k.st, pts, rad, c.lightened(0.04), c.lightened(0.34), Vector3(-0.6, 0.3, -0.75).normalized(), 9, 4, 0.04)
	# cream curl at the tip
	_ball(k.st, pts[pts.size() - 1] + Vector3(0.0, -0.01, 0.02), Vector3(0.07, 0.06, 0.065), c.lightened(0.45), 8, 5)
	_add(f, "tail", k, Vector3(-0.05, 0.1, -0.13))
	# arms holding the acorn
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		var hand := Vector3(-s * 0.068, -0.085, 0.1)
		_limb(k.st, Vector3.ZERO, hand, 0.04, 0.032, c, 6)
		_ball(k.st, hand, Vector3(0.036, 0.032, 0.034), dark, 6, 4)
		_add(f, "arm_r" if s > 0 else "arm_l", k, Vector3(s * 0.115, 0.41, 0.07))
	# head
	k = Kit.new()
	var hc := Vector3(0, 0.11, 0.01)
	var hr := Vector3(0.155, 0.14, 0.145)
	_ball(k.st, hc, hr, c, 12, 8)
	var mc := Vector3(0, 0.055, 0.105)
	var mr := Vector3(0.088, 0.066, 0.068)
	_ball(k.st, mc, mr, a, 10, 6)
	_ball(k.st, Vector3(0, 0.09, 0.172), Vector3(0.027, 0.02, 0.02), Color("#4A2626"), 6, 4)
	Art.add_bevel_box(k.st, Vector3(-0.011, 0.0, 0.158), Vector3(0.02, 0.036, 0.012), 0.004, Color.WHITE)
	Art.add_bevel_box(k.st, Vector3(0.011, 0.0, 0.158), Vector3(0.02, 0.036, 0.012), 0.004, Color.WHITE)
	_smile(k.st, mc, mr, -0.05, 0.75, 0.25, 0.09, MOUTH, 0.04)
	for s: float in [-1.0, 1.0]:
		_ball(k.st, Vector3(s * 0.115, 0.045, 0.045), Vector3(0.06, 0.05, 0.055), a, 7, 4)
		var e0 := Vector3(s * 0.08, 0.2, -0.01)
		var e1 := Vector3(s * 0.12, 0.34, -0.03)
		_cone(k.st, e0, e1, 0.05, c, 5)
		_cone(k.st, e0 + Vector3(0, 0.02, 0.02), e1 + Vector3(0, -0.04, 0.012), 0.028, Color("#E6A0A0"), 4)
		_cone(k.st, e1 + Vector3(0, -0.03, 0), e1 + Vector3(s * 0.02, 0.08, -0.01), 0.026, dark, 4)
		_eye(k, _surf(hc, hr, s * 0.42, 0.16, -0.2), 0.072, _snorm(hr, s * 0.36, 0.14), Vector2(-0.85, -0.1), NONE, PUPIL, SCLERA, c, 0.42)
	_add(f, "head", k, Vector3(0, 0.49, 0.02))
	f.crown_part = "head"
	f.crown_pos = hc + Vector3(0, 0.13, -0.01)
	f.crown_size = 1.0

## Tin Squire: wind-up tin soldier. Grey tin body, red sash and collar, brass
## epaulettes, painted face with rosy cheeks, shako with a red plume, wooden sword
## held at "present arms", and a brass wind-up key in its back.
static func _squire(f: MinionFigure, c: Color, a: Color) -> void:
	# A wind-up tin soldier built from soft rounded shapes: egg-shaped coat with a
	# flared hem, round head under a tall shako, mitten gloves, rounded boots,
	# the wooden sword held up and the brass key turning in his back.
	var tin := c
	var tin_d := c.darkened(0.22)
	var brass := Color("#D9A93F")
	var wood := Color("#D2A46A")
	var skin := Color("#F4CDA6")
	var glove := Color("#F4F1EA")
	var boot := Color("#2E2836")
	var k := Kit.new()
	k.rough = 0.42
	k.rim = 0.4
	# coat: an egg from the hem up to the shoulders (radius, height above 0.25)
	# flared hem, a nipped waist at the belt, then a fuller chest and square-ish shoulders (no peg-doll tube)
	var prof := [Vector2(0.0, 0.0), Vector2(0.146, 0.0), Vector2(0.172, 0.016), Vector2(0.168, 0.05), Vector2(0.152, 0.1),
		Vector2(0.156, 0.165), Vector2(0.15, 0.225), Vector2(0.134, 0.268), Vector2(0.098, 0.298), Vector2(0.052, 0.313), Vector2(0.0, 0.317)]
	_lathe(k.st, Vector3(0, 0.25, 0), prof, [tin_d, tin_d, tin, tin, tin, tin, tin, tin.lightened(0.05), tin.lightened(0.08), tin.lightened(0.1)], 12)
	var coat_r := func(y: float) -> float:
		var h := y - 0.25
		for i in prof.size() - 1:
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[i + 1]
			if h <= p1.y:
				return lerpf(p0.x, p1.x, clampf((h - p0.y) / maxf(p1.y - p0.y, 0.0001), 0.0, 1.0))
		return 0.0
	# belt with a brass buckle
	_lathe(k.st, Vector3(0, 0.3, 0), [Vector2(0.168, 0.0), Vector2(0.17, 0.02), Vector2(0.167, 0.04)], [Color("#5B3A22"), Color("#5B3A22")], 12)
	_oball(k.st, Vector3(0, 0.32, 0.168), Vector3(0.032, 0.026, 0.012), brass, 8, 4)
	# diagonal sash hugging the coat
	for i in 10:
		var s0 := i / 10.0
		var s1 := (i + 1) / 10.0
		var ag0 := lerpf(-1.05, 0.95, s0)
		var ag1 := lerpf(-1.05, 0.95, s1)
		var y0 := lerpf(0.505, 0.36, s0)
		var y1 := lerpf(0.505, 0.36, s1)
		var r0: float = coat_r.call(y0) * 1.05 + 0.004
		var r1: float = coat_r.call(y1) * 1.05 + 0.004
		Art.quad(k.st, Vector3(sin(ag0) * r0, y0 + 0.026, cos(ag0) * r0), Vector3(sin(ag1) * r1, y1 + 0.026, cos(ag1) * r1),
			Vector3(sin(ag1) * r1, y1 - 0.026, cos(ag1) * r1), Vector3(sin(ag0) * r0, y0 - 0.026, cos(ag0) * r0), a)
	# buttons down the front and rounded epaulettes
	for y: float in [0.385, 0.43, 0.475]:
		var rr: float = coat_r.call(y)
		_ball(k.st, Vector3(0.0, y, rr * 0.99), Vector3(0.015, 0.015, 0.009), brass, 6, 4)
	for sd: float in [-1.0, 1.0]:
		_oball(k.st, Vector3(sd * 0.118, 0.535, 0.0), Vector3(0.062, 0.03, 0.058), brass, 7, 4, Basis(Vector3.BACK, -sd * 0.35))
		for t in 4:
			_limb(k.st, Vector3(sd * (0.15 + 0.004 * t), 0.518, -0.03 + 0.02 * t), Vector3(sd * (0.158 + 0.004 * t), 0.49, -0.03 + 0.02 * t), 0.006, 0.006, brass.darkened(0.1), 5)
	_add(f, "body", k, Vector3.ZERO)
	# legs: rounded trousers with a side stripe, round-toed boots
	for sd: float in [-1.0, 1.0]:
		k = Kit.new()
		k.rough = 0.42
		k.rim = 0.4
		# thigh, a rounded knee, then a slimmer shin: reads as a leg, not a peg
		_capsule(k.st, Vector3(0, 0.0, 0), Vector3(0, -0.1, 0.012), 0.06, 0.052, tin_d, 8)
		_ball(k.st, Vector3(0, -0.103, 0.016), Vector3(0.054, 0.05, 0.054), tin_d.lightened(0.06), 9, 6)
		_capsule(k.st, Vector3(0, -0.103, 0.014), Vector3(0, -0.2, 0.004), 0.05, 0.045, tin_d, 8)
		_limb(k.st, Vector3(sd * 0.056, -0.02, 0.004), Vector3(sd * 0.047, -0.19, 0.006), 0.011, 0.011, a, 6)
		_oball(k.st, Vector3(0, -0.24, 0.026), Vector3(0.066, 0.05, 0.094), boot, 11, 7)
		_oball(k.st, Vector3(0, -0.205, 0.006), Vector3(0.058, 0.032, 0.06), boot.lightened(0.12), 9, 4)
		_lathe(k.st, Vector3(0, -0.282, 0.024), [Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.062, 0.012), Vector2(0.0, 0.012)], [boot.darkened(0.2)], 8, Basis().scaled(Vector3(1.0, 1.0, 1.4)))
		_add(f, "leg_r" if sd > 0 else "leg_l", k, Vector3(sd * 0.072, 0.285, 0))
	# left arm hangs and swings: round shoulder, sleeve, cuff, mitten glove
	k = Kit.new()
	k.rough = 0.42
	_ball(k.st, Vector3.ZERO, Vector3.ONE * 0.052, tin, 7, 4)
	_capsule(k.st, Vector3.ZERO, Vector3(-0.022, -0.17, 0.004), 0.047, 0.04, tin, 6)
	_lathe(k.st, Vector3(-0.021, -0.18, 0.004), [Vector2(0.044, 0.0), Vector2(0.047, 0.015), Vector2(0.044, 0.03)], [a, a], 7)
	_oball(k.st, Vector3(-0.024, -0.225, 0.008), Vector3(0.042, 0.048, 0.04), glove, 7, 5)
	_oball(k.st, Vector3(-0.004, -0.215, 0.032), Vector3(0.016, 0.022, 0.016), glove, 6, 4)
	_add(f, "arm_l", k, Vector3(-0.168, 0.505, 0))
	# right arm presents the wooden sword
	k = Kit.new()
	k.rough = 0.42
	_ball(k.st, Vector3.ZERO, Vector3.ONE * 0.052, tin, 7, 4)
	_capsule(k.st, Vector3.ZERO, Vector3(0.02, -0.12, 0.0), 0.047, 0.043, tin, 6)
	_capsule(k.st, Vector3(0.02, -0.12, 0.0), Vector3(0.0, -0.145, 0.085), 0.043, 0.04, tin, 6)
	_lathe(k.st, Vector3(0.0, -0.145, 0.085), [Vector2(0.044, 0.0), Vector2(0.047, 0.014), Vector2(0.044, 0.028)], [a, a], 7, _basis_y(Vector3(0, -0.1, 1.0)))
	var hand := Vector3(0.0, -0.148, 0.135)
	_oball(k.st, hand, Vector3(0.044, 0.042, 0.042), glove, 7, 5)
	var sb := Basis(Vector3.BACK, -0.12) * Basis(Vector3.RIGHT, 0.12)
	_capsule(k.st, hand + sb * Vector3(0, -0.06, 0.005), hand + sb * Vector3(0, 0.03, 0.005), 0.016, 0.016, Color("#7A4E2C"), 6)
	_oball(k.st, hand + sb * Vector3(0, 0.045, 0.005), Vector3(0.058, 0.014, 0.02), Color("#9C6B3C"), 7, 3, sb)
	# blade: a rounded wooden slat with a pointed tip
	Art.add_bevel_box(k.st, hand + sb * Vector3(0, 0.2, 0.005), Vector3(0.048, 0.29, 0.018), 0.009, wood, NONE, sb)
	var tip0 := hand + sb * Vector3(-0.024, 0.345, 0.005)
	var tip1 := hand + sb * Vector3(0.024, 0.345, 0.005)
	var tipx := hand + sb * Vector3(0.0, 0.392, 0.005)
	Art.tri(k.st, tip0, tipx, tip1, wood.lightened(0.08))
	Art.quad(k.st, tip0 + sb * Vector3(0, 0, 0.009), tipx, tipx, tip0 + sb * Vector3(0, 0, -0.009), wood)
	Art.quad(k.st, tip1 + sb * Vector3(0, 0, -0.009), tipx, tipx, tip1 + sb * Vector3(0, 0, 0.009), wood)
	_ball(k.st, hand + sb * Vector3(0, -0.07, 0.005), Vector3.ONE * 0.022, brass, 6, 4)
	_add(f, "arm_r", k, Vector3(0.168, 0.505, 0))
	# head: a big round face under a tall shako
	k = Kit.new()
	k.rough = 0.5
	var hc := Vector3(0, 0.137, 0.0)
	var hr := Vector3(0.139, 0.134, 0.132)
	_limb(k.st, Vector3(0, -0.01, 0), Vector3(0, 0.05, 0), 0.048, 0.048, skin.darkened(0.08), 7)
	_ball(k.st, hc, hr, skin, 10, 7)
	for sd: float in [-1.0, 1.0]:
		_decal(k.st, hc, hr, sd * 0.72, -0.25, Vector2(0.03, 0.022), Color("#E98A86"), 0.03)
		_eye(k, _surf(hc, hr, sd * 0.36, 0.05, -0.22), 0.06, _snorm(hr, sd * 0.3, 0.05), Vector2(-sd * 0.1, 0.0))
		_ball(k.st, _surf(hc, hr, sd * 1.45, -0.05, -0.1), Vector3(0.026, 0.034, 0.022), skin.darkened(0.04), 7, 4)   # ears
		_oball(k.st, _surf(hc, hr, sd * 1.15, 0.38, -0.12), Vector3(0.05, 0.034, 0.05), Color("#6B4426"), 8, 4)      # hair tufts
	_ball(k.st, _surf(hc, hr, 0.0, -0.1, -0.04), Vector3(0.024, 0.02, 0.02), skin.darkened(0.06), 7, 4)                # nose
	_smile(k.st, hc, hr, -0.42, 0.4, 0.14, 0.06, MOUTH, 0.04)
	# shako: a slightly flared drum with a rounded top edge, red band, visor, badge, plume
	var sh := hc + Vector3(0, 0.064, -0.008)
	_lathe(k.st, sh, [Vector2(0.0, 0.0), Vector2(0.124, 0.0), Vector2(0.126, 0.012), Vector2(0.127, 0.03), Vector2(0.129, 0.055),
		Vector2(0.133, 0.15), Vector2(0.134, 0.162), Vector2(0.126, 0.172), Vector2(0.06, 0.176), Vector2(0.0, 0.177)],
		[tin_d, tin_d, a, a, tin_d, tin_d, tin, tin, tin], 12, Basis().scaled(Vector3(1.07, 1.0, 1.07)))
	_oball(k.st, sh + Vector3(0, 0.004, 0.113), Vector3(0.106, 0.012, 0.058), boot, 12, 4, Basis(Vector3.RIGHT, 0.18))
	Art.add_star(k.st, sh + Vector3(0, 0.1, 0.139), 0.038, 0.017, 0.012, brass, Basis(Vector3.RIGHT, PI * 0.5))
	_ball(k.st, sh + Vector3(0, 0.188, 0.0), Vector3.ONE * 0.026, brass, 8, 5)
	_oball(k.st, sh + Vector3(0, 0.255, -0.008), Vector3(0.042, 0.075, 0.048), a, 7, 6, Basis(Vector3.RIGHT, -0.12))
	_oball(k.st, sh + Vector3(0, 0.312, -0.02), Vector3(0.026, 0.04, 0.03), a.lightened(0.12), 8, 5, Basis(Vector3.RIGHT, -0.25))
	_add(f, "head", k, Vector3(0, 0.555, 0))
	f.crown_part = "head"
	f.crown_pos = sh + Vector3(0, 0.17, 0)
	f.crown_size = 1.3
	# wind-up key with round bows
	k = Kit.new()
	k.rough = 0.35
	k.rim = 0.4
	_capsule(k.st, Vector3.ZERO, Vector3(0, 0, -0.07), 0.016, 0.016, brass, 7)
	for sd: float in [-1.0, 1.0]:
		_oball(k.st, Vector3(sd * 0.052, 0, -0.085), Vector3(0.048, 0.036, 0.016), brass.lightened(0.05), 8, 4)
	_add(f, "key", k, Vector3(0, 0.43, -0.15))

## Rock Minnow: a little blue fish standing on its forked tail, rock-armour plates
## and spikes down its back, big eyes and a wide grin, armoured fin "arms".
static func _minnow(f: MinionFigure, c: Color, a: Color) -> void:
	var belly := c.lerp(Color("#EAF2FF"), 0.5)
	var rock := Color("#6B7189")
	var k := Kit.new()
	var bc := Vector3(0, 0.32, 0)
	var br := Vector3(0.215, 0.3, 0.195)
	_ball(k.st, bc, br, c, 12, 8)
	_ball(k.st, Vector3(0, 0.25, 0.07), Vector3(0.16, 0.21, 0.135), belly, 10, 6)
	_smile(k.st, bc, br, 0.02, 0.5, 0.14, 0.085, MOUTH, 0.035)
	_smile(k.st, bc, br, -0.075, 0.26, 0.05, 0.05, Color("#F07C8C"), 0.045, 5)
	for s: float in [-1.0, 1.0]:
		_eye(k, _surf(bc, br, s * 0.4, 0.4, -0.16), 0.085, _snorm(br, s * 0.36, 0.36), Vector2(-s * 0.12, 0.05))
		_decal(k.st, bc, br, s * 0.85, 0.12, Vector2(0.03, 0.022), BLUSH, 0.03)
		# gill arcs
		for g in 2:
			var gy := s * (1.05 + g * 0.16)
			Art.quad(k.st, _surf(bc, br, gy, 0.22, 0.03), _surf(bc, br, gy + s * 0.03, 0.22, 0.03), _surf(bc, br, gy + s * 0.03, -0.05, 0.03), _surf(bc, br, gy, -0.05, 0.03), c.darkened(0.25))
	# armour plates over the brow, crown and back, each with a stubby spike
	for i in 5:
		var pt := 0.72 + i * 0.42
		var p := _surf(bc, br, 0.0, pt, -0.02)
		var nrm := _snorm(br, 0.0, pt)
		var pb := Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm))
		var w := 0.24 - absf(i - 1.0) * 0.035
		var col := rock if i % 2 == 0 else rock.darkened(0.12)
		# a domed shell segment, like a pill-bug plate, overlapping the next one
		_oball(k.st, p, Vector3(w * 0.56, 0.034, 0.072), col, 12, 6, pb * Basis(Vector3.UP, 0.08 * (i % 2 * 2 - 1)))
		if i > 0:
			_cone(k.st, p + nrm * 0.024, p + nrm * (0.1 - i * 0.008), 0.034, a.darkened(0.12), 7)
			_ball(k.st, p + nrm * (0.1 - i * 0.008), Vector3.ONE * 0.008, a.darkened(0.12), 5, 3)
	for s: float in [-1.0, 1.0]:
		var p := _surf(bc, br, s * 1.3, 0.55, -0.02)
		_oball(k.st, p, Vector3(0.056, 0.026, 0.046), rock, 10, 5, _basis_y(_snorm(br, s * 1.3, 0.55)))
		for sc in 4:
			_decal(k.st, bc, br, s * (1.45 + (sc % 2) * 0.22), -0.25 - sc * 0.13 + (sc % 2) * 0.06, Vector2(0.03, 0.022), c.darkened(0.14), 0.025)
	_add(f, "body", k, Vector3(0, 0.32, 0))
	# tail stalk and forked fin it stands on
	k = Kit.new()
	_lathe(k.st, Vector3(0, -0.18, 0), [Vector2(0.0, 0.0), Vector2(0.06, 0.012), Vector2(0.076, 0.05), Vector2(0.085, 0.11),
		Vector2(0.105, 0.17), Vector2(0.125, 0.215), Vector2(0.13, 0.25), Vector2(0.0, 0.27)], [c], 12)
	for s: float in [-1.0, 1.0]:
		var lb := Basis(Vector3.BACK, -s * 0.48)
		_oball(k.st, Vector3(s * 0.115, -0.215, 0.02), Vector3(0.14, 0.05, 0.085), c.darkened(0.08), 9, 5, lb)
		_oball(k.st, Vector3(s * 0.2, -0.26, 0.025), Vector3(0.055, 0.032, 0.06), rock, 7, 4, lb)
	_add(f, "tail", k, Vector3(0, 0.32, 0))
	# pectoral fins
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		var rim := []
		for i in 5:
			var ang := -0.25 - i * 0.34
			var len := 0.15 if i % 2 == 0 else 0.12
			rim.append(Vector3(s * cos(ang) * len, sin(ang) * len, 0.03 + i * 0.008))
		_fan(k.st, Vector3.ZERO, rim, c.lightened(0.15), rock.lightened(0.1))
		_add(f, "fin_r" if s > 0 else "fin_l", k, Vector3(s * 0.2, 0.6, 0.04))
	f.crown_part = "body"
	f.crown_pos = bc + Vector3(0, 0.33, -0.02)
	f.crown_size = 1.1

## Bubble Crab: wide sideways pier crab, eyes up on stalks, two big raised claws
## with snapping pincers, singing "O" mouth and a stream of bubbles.
static func _crab(f: MinionFigure, c: Color, a: Color) -> void:
	var dark := c.darkened(0.15)
	var k := Kit.new()
	var bc := Vector3(0, 0.21, 0)
	var br := Vector3(0.26, 0.135, 0.205)
	_ball(k.st, bc, br, c, 12, 7)
	_ball(k.st, Vector3(0, 0.155, 0.025), Vector3(0.23, 0.085, 0.18), a, 10, 5)
	for s: float in [-1.0, 1.0]:
		_ball(k.st, Vector3(s * 0.1, 0.32, -0.03), Vector3(0.07, 0.035, 0.06), c.lightened(0.1), 7, 4)
		_spike(k.st, bc, br, s * 1.45, 0.25, 0.05, 0.03, c.lightened(0.05))
		_decal(k.st, bc, br, s * 0.55, 0.05, Vector2(0.035, 0.022), Color("#FFB0A0"), 0.03)
		var s0 := Vector3(s * 0.07, 0.32, 0.1)
		var s1 := Vector3(s * 0.11, 0.5, 0.12)
		_limb(k.st, s0, s1, 0.028, 0.022, c.lightened(0.08), 5)
		_eye(k, Vector3(s * 0.115, 0.555, 0.13), 0.08, Vector3(s * 0.22, 0.08, 1.0), Vector2(-s * 0.12, 0.0))
	# singing mouth
	_decal(k.st, bc, br, 0.0, -0.18, Vector2(0.05, 0.045), MOUTH, 0.03)
	_decal(k.st, bc, br, 0.0, -0.27, Vector2(0.032, 0.02), Color("#F07C8C"), 0.06)
	_add(f, "body", k, Vector3.ZERO)
	# walking legs, three a side, one mesh per side
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		for i in 3:
			var dz := -0.1 + i * 0.1
			var p0 := Vector3(0, 0, dz)
			var p1 := Vector3(s * 0.15, 0.1, dz * 1.4 - 0.02)
			var p2 := Vector3(s * 0.25, -0.15, dz * 1.9 - 0.04)
			_limb(k.st, p0, p1, 0.04, 0.035, dark, 5)
			_ball(k.st, p1, Vector3.ONE * 0.037, dark, 5, 3)
			_limb(k.st, p1, p2, 0.035, 0.014, dark, 5)
		_add(f, "legs_r" if s > 0 else "legs_l", k, Vector3(s * 0.2, 0.155, -0.02))
	# claws, each with a hinged pincer
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		var e := Vector3(s * 0.1, 0.11, 0.05)
		_limb(k.st, Vector3.ZERO, e, 0.045, 0.04, c, 6)
		_ball(k.st, e, Vector3.ONE * 0.042, c, 6, 4)
		_limb(k.st, e, Vector3(s * 0.13, 0.2, 0.08), 0.04, 0.038, c, 6)
		var pc := Vector3(s * 0.15, 0.29, 0.1)
		_oball(k.st, pc, Vector3(0.105, 0.125, 0.085), c, 10, 6, Basis(Vector3.BACK, -s * 0.2))
		_ball(k.st, pc + Vector3(-s * 0.03, 0.02, 0.06), Vector3(0.05, 0.06, 0.035), c.lightened(0.12), 7, 4)
		var j0 := pc + Vector3(-s * 0.04, 0.09, 0.01)
		var j1 := pc + Vector3(-s * 0.075, 0.2, 0.02)
		_limb(k.st, j0, j1, 0.05, 0.03, c, 6)
		_cone(k.st, j1, j1 + Vector3(-s * 0.01, 0.06, 0.0), 0.03, a, 5)
		var claw := _add(f, "claw_r" if s > 0 else "claw_l", k, Vector3(s * 0.24, 0.25, 0.08))
		k = Kit.new()
		var q1 := Vector3(s * 0.035, 0.09, 0.01)
		var q2 := Vector3(-s * 0.005, 0.17, 0.015)
		_limb(k.st, Vector3.ZERO, q1, 0.055, 0.045, c, 6)
		_ball(k.st, q1, Vector3.ONE * 0.045, c, 6, 4)
		_limb(k.st, q1, q2, 0.045, 0.012, a, 6)
		_add(f, "pincer_r" if s > 0 else "pincer_l", k, pc + Vector3(s * 0.04, 0.09, 0.005), claw)
	# bubbles
	k = Kit.new()
	k.main_mat = Art.cmat(Color(0.62, 0.88, 1.0, 0.38), 0.08)
	var bl := [[Vector3(0, 0, 0), 0.035], [Vector3(0.04, 0.1, 0.02), 0.05], [Vector3(-0.02, 0.22, 0.0), 0.068]]
	for e in bl:
		var p: Vector3 = e[0]
		var r: float = e[1]
		_ball(k.st, p, Vector3.ONE * r, Color.WHITE, 8, 5)
		_oball(k.g(Color.WHITE, 0.4), p + Vector3(-r * 0.42, r * 0.45, r * 0.62), Vector3.ONE * r * 0.24, Color.WHITE, 5, 3)
	_add(f, "bubbles", k, Vector3(0.02, 0.2, 0.26), null, false)
	f.crown_part = "body"
	f.crown_pos = bc + Vector3(0, 0.13, -0.04)
	f.crown_size = 1.2

## Bog Frog: squat and wide, bulging eyes on top, huge grin, pink cheeks, and a
## jaunty lily-pad hat with a pink water-lily on it.
static func _frog(f: MinionFigure, c: Color, a: Color) -> void:
	var belly := Color("#EDE5A2")
	var dark := c.darkened(0.25)
	var k := Kit.new()
	_ball(k.st, Vector3(0, 0.24, -0.01), Vector3(0.26, 0.2, 0.23), c, 12, 7)
	var hc := Vector3(0, 0.4, 0.04)
	var hr := Vector3(0.25, 0.15, 0.215)
	_ball(k.st, hc, hr, c, 12, 7)
	_ball(k.st, Vector3(0, 0.2, 0.1), Vector3(0.19, 0.15, 0.14), belly, 10, 6)
	_ball(k.st, Vector3(0, 0.32, 0.135), Vector3(0.16, 0.06, 0.11), belly, 10, 5)
	for s: float in [-1.0, 1.0]:
		_ball(k.st, Vector3(s * 0.13, 0.515, 0.07), Vector3(0.1, 0.095, 0.095), c, 9, 6)
		_eye(k, Vector3(s * 0.13, 0.54, 0.115), 0.08, Vector3(s * 0.25, 0.2, 1.0), Vector2(-s * 0.12, 0.05))
		_decal(k.st, hc, hr, s * 0.72, -0.05, Vector2(0.045, 0.028), a, 0.03)
		_decal(k.st, hc, hr, s * 0.1, 0.32, Vector2(0.01, 0.007), dark.darkened(0.3), 0.03)
		_decal(k.st, Vector3(0, 0.24, -0.01), Vector3(0.26, 0.2, 0.23), s * 2.3, 0.4, Vector2(0.045, 0.035), dark, 0.02)
		# front arms
		_limb(k.st, Vector3(s * 0.15, 0.24, 0.14), Vector3(s * 0.17, 0.04, 0.17), 0.042, 0.035, c, 6)
		_ball(k.st, Vector3(s * 0.17, 0.025, 0.19), Vector3(0.05, 0.022, 0.05), c, 7, 4)
		for tz: float in [-1.0, 0.0, 1.0]:
			_ball(k.st, Vector3(s * 0.17 + tz * 0.03, 0.022, 0.235 - absf(tz) * 0.01), Vector3.ONE * 0.017, c.lightened(0.15), 5, 3)
	_decal(k.st, Vector3(0, 0.24, -0.01), Vector3(0.26, 0.2, 0.23), PI, 0.55, Vector2(0.05, 0.04), dark, 0.02)
	_smile(k.st, hc, hr, -0.12, 0.95, 0.2, 0.05, MOUTH, 0.035, 9)
	_add(f, "body", k, Vector3.ZERO)
	# big folded hind legs
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		_oball(k.st, Vector3(s * 0.04, 0.0, 0.0), Vector3(0.09, 0.12, 0.15), c, 9, 6, Basis(Vector3.RIGHT, -0.4))
		_oball(k.st, Vector3(s * 0.075, -0.13, 0.11), Vector3(0.065, 0.024, 0.1), c.darkened(0.08), 8, 4)
		for tz: float in [-1.0, 0.0, 1.0]:
			_ball(k.st, Vector3(s * 0.075 + tz * 0.04, -0.13, 0.2 - absf(tz) * 0.015), Vector3.ONE * 0.02, c.lightened(0.15), 5, 3)
		_add(f, "leg_r" if s > 0 else "leg_l", k, Vector3(s * 0.2, 0.155, -0.04))
	# lily-pad hat: deep teal pad with a notch and veins, a pink water-lily on top
	k = Kit.new()
	var pad := Color("#3C8F6C")
	var vein := Color("#7CC79E")
	var hb := Basis(Vector3.BACK, -0.26) * Basis(Vector3.RIGHT, 0.16)
	var pr := 0.215
	var n := 14
	for i in n:
		if i == 3:
			continue
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var o0 := hb * Vector3(cos(a0) * pr, 0.012, sin(a0) * pr)
		var o1 := hb * Vector3(cos(a1) * pr, 0.012, sin(a1) * pr)
		var u0 := hb * Vector3(cos(a0) * pr, -0.008, sin(a0) * pr)
		var u1 := hb * Vector3(cos(a1) * pr, -0.008, sin(a1) * pr)
		var top := hb * Vector3(0, 0.022, 0)
		Art.tri(k.st, top, o1, o0, pad if i % 2 == 0 else pad.lightened(0.06))
		Art.tri(k.st, hb * Vector3(0, -0.008, 0), u0, u1, pad.darkened(0.3))
		Art.quad(k.st, o0, o1, u1, u0, pad.darkened(0.15))
		var am := (a0 + a1) * 0.5
		var dv := Vector3(cos(am), 0, sin(am))
		var pv := Vector3(-dv.z, 0, dv.x) * 0.005
		Art.quad(k.st, hb * (dv * 0.03 + pv + Vector3(0, 0.024, 0)), hb * (dv * pr * 0.9 + pv + Vector3(0, 0.016, 0)), hb * (dv * pr * 0.9 - pv + Vector3(0, 0.016, 0)), hb * (dv * 0.03 - pv + Vector3(0, 0.024, 0)), vein)
	for na: float in [TAU * 3 / n, TAU * 4 / n]:
		Art.quad(k.st, hb * Vector3(0, 0.022, 0), hb * Vector3(cos(na) * pr, 0.012, sin(na) * pr), hb * Vector3(cos(na) * pr, -0.008, sin(na) * pr), hb * Vector3(0, -0.008, 0), pad.darkened(0.2))
	var fc := hb * Vector3(0.03, 0.02, 0.03)
	for i in 7:
		var ang := TAU * i / 7.0
		_oball(k.st, fc + hb * Vector3(cos(ang) * 0.055, 0.03, sin(ang) * 0.055), Vector3(0.028, 0.065, 0.038), a, 6, 4,
			hb * Basis(Vector3.UP, -ang) * Basis(Vector3.BACK, -0.8))
	for i in 5:
		var ang := TAU * i / 5.0 + 0.3
		_oball(k.st, fc + hb * Vector3(cos(ang) * 0.026, 0.05, sin(ang) * 0.026), Vector3(0.02, 0.05, 0.028), a.lightened(0.3), 6, 4,
			hb * Basis(Vector3.UP, -ang) * Basis(Vector3.BACK, -0.35))
	_ball(k.st, fc + hb * Vector3(0, 0.06, 0), Vector3.ONE * 0.026, Color("#FFD23F"), 6, 4)
	_add(f, "hat", k, Vector3(0.02, 0.64, -0.08))
	f.crown_part = "hat"
	f.crown_pos = Vector3(0.0, 0.05, 0.0)
	f.crown_size = 1.15

## Spooky Sprout: a walking tree stump with a glowing jack-o-lantern grin (happy,
## not scary), twig arms, root feet, cut-wood rings on top and a two-leaf sprout.
static func _sprout(f: MinionFigure, c: Color, a: Color) -> void:
	var bark := c.lightened(0.14)
	var bark_l := c.lightened(0.26)
	var wood := Color("#D9B07A")
	var n := 28
	var rot := PI * 0.5 - PI / n
	var y0 := 0.05
	var R := 0.2
	var k := Kit.new()
	_lathe(k.st, Vector3(0, y0, 0), [Vector2(0.255, 0.0), Vector2(0.232, 0.04), Vector2(0.212, 0.09), Vector2(R, 0.15), Vector2(R, 0.6),
		Vector2(0.197, 0.645), Vector2(0.19, 0.67)], [bark.darkened(0.1), bark.darkened(0.05), bark, bark, bark, bark_l], n, Basis(), rot, 0.035)
	# bark grooves: thin dark strips running down the sides and back, kept clear of the face
	for gi in 11:
		var ang_u: float = (1.05 + floorf(gi * 0.5) * 0.42 + (gi % 2) * 0.08) * R * (1.0 if gi % 2 == 0 else -1.0)
		var gtop := 0.6 - fmod(gi * 0.137, 0.12)
		var gbot := 0.1 + fmod(gi * 0.091, 0.09)
		var gw := 0.007 + (gi % 3) * 0.002
		Art.quad(k.st, _fpt(ang_u - gw, gtop, 0.002, n, R), _fpt(ang_u + gw, gtop, 0.002, n, R), _fpt(ang_u + gw * 1.4, gbot, 0.002, n, R), _fpt(ang_u - gw * 1.4, gbot, 0.002, n, R), bark.darkened(0.26))
	# root flare bumps
	for i in 5:
		var ang := TAU * i / 5.0 + 0.6
		_ball(k.st, Vector3(sin(ang) * 0.225, y0 + 0.035, cos(ang) * 0.225), Vector3(0.056, 0.05, 0.056), bark.darkened(0.08), 9, 5)
	# cut top: wood rings
	var yt := y0 + 0.67
	var rings := [[0.19, 0.165, bark_l], [0.165, 0.12, wood], [0.12, 0.095, wood.darkened(0.18)], [0.095, 0.05, wood], [0.05, 0.0, wood.darkened(0.25)]]
	for e in rings:
		var ro: float = e[0]
		var ri: float = e[1]
		var col: Color = e[2]
		_ring(k.st, Vector3(0, yt + 0.001, 0), ri, ro, n, col, rot)
	# broken bark teeth at the back rim
	for ang: float in [PI - 0.7, PI - 0.05, PI + 0.6]:
		var base := Vector3(sin(ang) * 0.17, yt - 0.03, cos(ang) * 0.17)
		_cone(k.st, base, base + Vector3(sin(ang) * 0.02, 0.09 - absf(ang - PI) * 0.03, cos(ang) * 0.02), 0.04, bark_l, 4)
	# jack-o-lantern face on the facets
	var glow := k.g(a, 2.4)
	var core := k.g(Color("#FFD24A"), 2.0)
	for s: float in [-1.0, 1.0]:
		var ec := Vector2(s * 0.092, 0.5)
		_face_blob(glow, ec, 0.074, 0.012, n, R, true)
		_face_blob(core, ec + Vector2(0, -0.007), 0.042, 0.018, n, R, true)
		_face_blob(k.g(Color.WHITE, 0.4), ec + Vector2(-0.021, 0.025), 0.014, 0.024, n, R, false)
	var w := 0.16
	var segs := 14
	for i in segs:
		var u0 := -w + 2.0 * w * i / segs
		var u1 := -w + 2.0 * w * (i + 1) / segs
		var t0 := 0.35 + 2.1 * u0 * u0
		var t1 := 0.35 + 2.1 * u1 * u1
		var b0 := t0 - 0.095 * (1.0 - pow(u0 / w, 2.0))
		var b1 := t1 - 0.095 * (1.0 - pow(u1 / w, 2.0))
		Art.quad(glow, _fpt(u0, t0, 0.012, n, R), _fpt(u1, t1, 0.012, n, R), _fpt(u1, b1, 0.012, n, R), _fpt(u0, b0, 0.012, n, R), a)
		var ci0 := lerpf(t0, b0, 0.3)
		var ci1 := lerpf(t1, b1, 0.3)
		var cb0 := lerpf(t0, b0, 0.75)
		var cb1 := lerpf(t1, b1, 0.75)
		if absf(u0) < w * 0.8 and absf(u1) < w * 0.8:
			Art.quad(core, _fpt(u0, ci0, 0.018, n, R), _fpt(u1, ci1, 0.018, n, R), _fpt(u1, cb1, 0.018, n, R), _fpt(u0, cb0, 0.018, n, R), Color.WHITE)
	# two square teeth hanging from the top lip
	for tu: float in [-0.04, 0.045]:
		var tt := 0.35 + 2.1 * tu * tu + 0.004
		Art.quad(k.st, _fpt(tu - 0.018, tt, 0.026, n, R), _fpt(tu + 0.018, tt, 0.026, n, R), _fpt(tu + 0.018, tt - 0.032, 0.026, n, R), _fpt(tu - 0.018, tt - 0.032, 0.026, n, R), bark_l)
	_add(f, "body", k, Vector3.ZERO)
	# sprout
	k = Kit.new()
	var leaf := Color("#86CC4A")
	_limb(k.st, Vector3(0, -0.01, 0), Vector3(0.01, 0.13, 0), 0.016, 0.012, leaf.darkened(0.2), 5)
	_oball(k.st, Vector3(-0.065, 0.14, 0.0), Vector3(0.075, 0.018, 0.042), leaf, 8, 4, Basis(Vector3.BACK, 0.45))
	_oball(k.st, Vector3(0.075, 0.165, 0.0), Vector3(0.08, 0.018, 0.045), leaf.lightened(0.1), 8, 4, Basis(Vector3.BACK, -0.4))
	_add(f, "sprout", k, Vector3(0, yt, 0))
	# twig arms
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		var tw := bark_l
		var e := Vector3(s * 0.13, 0.07, 0.04)
		_limb(k.st, Vector3.ZERO, e, 0.032, 0.022, tw, 5)
		_cone(k.st, e, e + Vector3(s * 0.07, 0.07, 0.01), 0.016, tw, 4)
		_cone(k.st, e, e + Vector3(s * 0.085, -0.01, 0.02), 0.016, tw, 4)
		_cone(k.st, e, e + Vector3(s * 0.02, 0.085, -0.02), 0.014, tw, 4)
		if s < 0:
			_oball(k.st, e + Vector3(s * 0.075, 0.085, 0.01), Vector3(0.03, 0.01, 0.018), leaf, 6, 3, Basis(Vector3.BACK, 0.6))
		_add(f, "arm_r" if s > 0 else "arm_l", k, Vector3(s * 0.19, 0.48, 0.0))
	# root feet
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		_limb(k.st, Vector3.ZERO, Vector3(0, -0.06, 0.02), 0.055, 0.06, bark, 6)
		_oball(k.st, Vector3(0, -0.07, 0.05), Vector3(0.07, 0.035, 0.09), bark.darkened(0.05), 7, 4)
		for tz: float in [-1.0, 0.0, 1.0]:
			_cone(k.st, Vector3(tz * 0.03, -0.08, 0.11), Vector3(tz * 0.045, -0.095, 0.17), 0.02, bark_l, 4)
		_add(f, "leg_r" if s > 0 else "leg_l", k, Vector3(s * 0.1, 0.1, 0.03))
	f.crown_part = "body"
	f.crown_pos = Vector3(0, yt + 0.0, -0.04)
	f.crown_size = 1.55

## Point on the stump's faceted front: u is metres around, v is height.
static func _fpt(u: float, v: float, lift: float, n: int, r: float) -> Vector3:
	var ang := u / r
	var rel := wrapf(ang + PI / n, 0.0, TAU / n) - PI / n
	var rf := r * cos(PI / n) / cos(rel) + lift
	return Vector3(sin(ang) * rf, v, cos(ang) * rf)

## Round (or rounded-triangle) glowing blob on the stump face.
static func _face_blob(st: SurfaceTool, c: Vector2, rad: float, lift: float, n: int, r: float, tri_shape: bool) -> void:
	var seg := 12
	var ctr := _fpt(c.x, c.y, lift, n, r)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var r0 := rad * ((1.0 + 0.16 * cos(3.0 * (a0 - PI * 0.5))) if tri_shape else 1.0)
		var r1 := rad * ((1.0 + 0.16 * cos(3.0 * (a1 - PI * 0.5))) if tri_shape else 1.0)
		var p0 := _fpt(c.x + cos(a0) * r0, c.y + sin(a0) * r0 * 0.95, lift, n, r)
		var p1 := _fpt(c.x + cos(a1) * r1, c.y + sin(a1) * r1 * 0.95, lift, n, r)
		Art.tri(st, ctr, p1, p0, Color.WHITE)

## Shadow Imp: chibi horned shadow with big glowing pink eyes, pointy ears, tiny bat
## wings, a cheeky one-fang grin and a heart-tipped tail.
static func _imp(f: MinionFigure, c: Color, a: Color) -> void:
	var body := c.lightened(0.12)
	var light := c.lightened(0.3)
	var horn := Color("#CDBDEB")
	var k := Kit.new()
	k.rim = 0.7
	_ball(k.st, Vector3(0, 0.29, 0), Vector3(0.14, 0.165, 0.13), body, 10, 6)
	_ball(k.st, Vector3(0, 0.27, 0.06), Vector3(0.1, 0.12, 0.085), light, 10, 5)
	for s: float in [-1.0, 1.0]:
		var root := Vector3(s * 0.06, 0.38, -0.1)
		var rim := [Vector3(s * 0.12, 0.47, -0.15), Vector3(s * 0.21, 0.53, -0.17), Vector3(s * 0.2, 0.44, -0.16), Vector3(s * 0.27, 0.41, -0.17), Vector3(s * 0.2, 0.35, -0.15), Vector3(s * 0.21, 0.28, -0.14), Vector3(s * 0.12, 0.31, -0.12)]
		_fan(k.st, root, rim, c.lerp(a, 0.3), c.lerp(a, 0.18))
		_limb(k.st, root, Vector3(s * 0.21, 0.53, -0.17), 0.012, 0.008, light, 4)
	_add(f, "body", k, Vector3.ZERO)
	# head
	k = Kit.new()
	k.rim = 0.7
	var hc := Vector3(0, 0.15, 0.01)
	var hr := Vector3(0.195, 0.17, 0.17)
	_ball(k.st, hc, hr, body, 12, 8)
	_ball(k.st, Vector3(0, 0.08, 0.09), Vector3(0.12, 0.075, 0.095), light, 10, 6)
	var eg := k.g(a.lightened(0.25), 1.6)
	for s: float in [-1.0, 1.0]:
		var dir := _snorm(hr, s * 0.36, 0.12)
		var ec := _surf(hc, hr, s * 0.38, 0.14, -0.1)
		var eb := _basis_z(dir) * Basis(Vector3.BACK, s * 0.18)
		_oball(eg, ec, Vector3(0.064, 0.08, 0.04), Color.WHITE, 10, 6, eb)
		_oball(k.st, ec + eb * Vector3(-s * 0.01, -0.008, 0.032), Vector3(0.024, 0.032, 0.014), Color("#3A0A28"), 8, 4, eb)
		_oball(k.g(Color.WHITE, 0.4), ec + eb * Vector3(-0.02, 0.03, 0.04), Vector3(0.019, 0.019, 0.008), Color.WHITE, 6, 3, eb)
		# horns
		var p0 := _surf(hc, hr, s * 0.5, 0.95, -0.08)
		var p1 := p0 + Vector3(s * 0.05, 0.06, -0.005)
		var p2 := p1 + Vector3(s * 0.015, 0.055, -0.01)
		var p3 := p2 + Vector3(-s * 0.02, 0.045, -0.01)
		_limb(k.st, p0, p1, 0.048, 0.036, horn, 10)
		_ball(k.st, p1, Vector3.ONE * 0.036, horn, 10, 6)
		_limb(k.st, p1, p2, 0.036, 0.024, horn, 10)
		_ball(k.st, p2, Vector3.ONE * 0.024, horn, 9, 5)
		_cone(k.st, p2, p3, 0.024, a.lightened(0.2), 9)
		# pointy ears
		var q0 := _surf(hc, hr, s * 1.35, 0.15, -0.12)
		_oball(k.st, q0 + Vector3(s * 0.06, 0.02, -0.01), Vector3(0.08, 0.035, 0.018), body, 10, 6, Basis(Vector3.BACK, s * 0.35))
		_cone(k.st, q0 + Vector3(s * 0.1, 0.035, -0.01), q0 + Vector3(s * 0.17, 0.06, -0.02), 0.03, body, 8)
	# grin and one little fang
	_smile(k.st, hc, hr, -0.28, 0.42, 0.22, 0.06, a.darkened(0.15), 0.04)
	var fp := _surf(hc, hr, 0.17, -0.3, 0.02)
	_cone(k.st, fp, fp + Vector3(0, -0.03, 0.005), 0.012, Color.WHITE, 4)
	_add(f, "head", k, Vector3(0, 0.44, 0.01))
	# arms
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		k.rim = 0.7
		var hand := Vector3(s * 0.1, -0.1, 0.03)
		_limb(k.st, Vector3.ZERO, hand, 0.032, 0.024, body, 9)
		_ball(k.st, hand, Vector3.ONE * 0.04, light, 11, 7)
		# three little stubby fingers so the hand reads as a hand, not a bead
		for fi in 3:
			var fa := (fi - 1) * 0.55
			_ball(k.st, hand + Vector3(s * 0.018 + sin(fa) * 0.022 * s, -0.032, 0.012 + cos(fa) * 0.014), Vector3.ONE * 0.014, light, 7, 4)
		_add(f, "arm_r" if s > 0 else "arm_l", k, Vector3(s * 0.125, 0.37, 0.02))
	# legs with curly pointed shoes
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		k.rim = 0.7
		_limb(k.st, Vector3.ZERO, Vector3(s * 0.01, -0.13, 0.0), 0.04, 0.032, body, 9)
		_oball(k.st, Vector3(s * 0.01, -0.15, 0.03), Vector3(0.05, 0.032, 0.078), light, 11, 7)
		_limb(k.st, Vector3(s * 0.01, -0.15, 0.09), Vector3(s * 0.01, -0.125, 0.125), 0.024, 0.014, light, 9)
		_ball(k.st, Vector3(s * 0.01, -0.12, 0.13), Vector3.ONE * 0.016, light, 8, 5)
		_add(f, "leg_r" if s > 0 else "leg_l", k, Vector3(s * 0.07, 0.17, 0))
	# tail with a heart tip
	k = Kit.new()
	k.rim = 0.7
	var tp := [Vector3.ZERO, Vector3(0, -0.04, -0.11), Vector3(0, 0.03, -0.21), Vector3(0, 0.13, -0.24)]
	for i in tp.size() - 1:
		var t0: Vector3 = tp[i]
		var t1: Vector3 = tp[i + 1]
		_limb(k.st, t0, t1, 0.03 - i * 0.005, 0.025 - i * 0.005, body, 8)
		_ball(k.st, t1, Vector3.ONE * (0.025 - i * 0.005), body, 8, 4)
	var hp := Vector3(0, 0.2, -0.245)
	for s: float in [-1.0, 1.0]:
		_ball(k.st, hp + Vector3(s * 0.028, 0.015, 0), Vector3(0.036, 0.036, 0.022), a, 7, 4)
	_oball(k.st, hp + Vector3(0, -0.03, 0), Vector3(0.05, 0.05, 0.02), a, 4, 3, Basis(Vector3.BACK, PI * 0.25) * Basis(Vector3.RIGHT, 0.0))
	_add(f, "tail", k, Vector3(0, 0.2, -0.11))
	f.crown_part = "head"
	f.crown_pos = hc + Vector3(0, 0.165, -0.01)
	f.crown_size = 1.0

## Jitterbones: a friendly cartoon skeleton - big round skull with glowing lavender
## pupils, a happy grin and a chattering jaw, lavender bow tie and sneakers.
static func _bones(f: MinionFigure, c: Color, a: Color) -> void:
	var bone := c.darkened(0.07)
	var bone_d := c.darkened(0.2)
	var socket := Color("#30264A")
	var k := Kit.new()
	_ball(k.st, Vector3(0, 0.3, 0), Vector3(0.1, 0.055, 0.075), bone, 8, 4)
	_limb(k.st, Vector3(0, 0.3, -0.01), Vector3(0, 0.6, -0.01), 0.026, 0.026, bone_d, 6)
	for y: float in [0.36, 0.41]:
		_ball(k.st, Vector3(0, y, -0.01), Vector3(0.036, 0.018, 0.036), bone, 6, 3)
	var rib := [[0.54, 0.125], [0.49, 0.118], [0.44, 0.1]]
	for e in rib:
		var ry: float = e[0]
		var rr: float = e[1]
		for i in 12:
			var a0 := TAU * i / 12.0
			var a1 := TAU * (i + 1) / 12.0
			var o0 := Vector3(cos(a0) * rr, ry, sin(a0) * rr * 0.75 - 0.01)
			var o1 := Vector3(cos(a1) * rr, ry, sin(a1) * rr * 0.75 - 0.01)
			Art.quad(k.st, o0 + Vector3(0, 0.014, 0), o1 + Vector3(0, 0.014, 0), o1 - Vector3(0, 0.014, 0), o0 - Vector3(0, 0.014, 0), bone if i % 2 == 0 else bone.darkened(0.04))
	Art.add_bevel_box(k.st, Vector3(0, 0.49, 0.08), Vector3(0.035, 0.13, 0.022), 0.008, bone)
	_limb(k.st, Vector3(-0.14, 0.58, -0.01), Vector3(0.14, 0.58, -0.01), 0.022, 0.022, bone, 5)
	# bow tie
	var bt := Vector3(0, 0.61, 0.045)
	_ball(k.st, bt, Vector3(0.024, 0.022, 0.018), a.darkened(0.1), 6, 4)
	for s: float in [-1.0, 1.0]:
		_cone(k.st, bt + Vector3(s * 0.085, 0, -0.005), bt, 0.042, a, 4)
	_add(f, "torso", k, Vector3.ZERO)
	# head
	k = Kit.new()
	var hc := Vector3(0, 0.17, 0.0)
	var hr := Vector3(0.195, 0.175, 0.175)
	_ball(k.st, hc, hr, bone, 12, 8)
	var lc := Vector3(0, 0.07, 0.05)
	var lr := Vector3(0.135, 0.075, 0.115)
	_ball(k.st, lc, lr, bone, 10, 6)
	var pg := k.g(a, 1.8)
	for s: float in [-1.0, 1.0]:
		var dir := _snorm(hr, s * 0.34, 0.1)
		var sc := _surf(hc, hr, s * 0.36, 0.1, -0.12)
		var sb := _basis_z(dir)
		_oball(k.st, sc, Vector3(0.078, 0.085, 0.045), socket, 10, 6, sb)
		var pc := sc + sb * Vector3(-s * 0.01, -0.005, 0.03)
		_oball(pg, pc, Vector3(0.036, 0.04, 0.022), a, 8, 5, sb)
		_oball(k.g(Color.WHITE, 0.4), pc + sb * Vector3(-0.014, 0.016, 0.02), Vector3(0.013, 0.013, 0.005), Color.WHITE, 6, 3, sb)
		_decal(k.st, hc, hr, s * 0.78, -0.12, Vector2(0.03, 0.02), Color("#F2B4C8"), 0.03)
	# nose: little upside-down heart
	var np := _surf(lc, lr, 0.0, 0.55, 0.03)
	var nb := _basis_z(_snorm(lr, 0.0, 0.55))
	for s: float in [-1.0, 1.0]:
		_oball(k.st, np + nb * Vector3(s * 0.011, 0.004, 0), Vector3(0.014, 0.012, 0.006), socket, 6, 3, nb)
	_smile(k.st, lc, lr, 0.0, 0.62, 0.18, 0.11, socket, 0.035, 8)
	for i in 4:
		var tu := -0.24 + i * 0.16
		var tp0 := _surf(lc, lr, tu - 0.055, 0.03 + 0.18 * pow(tu / 0.62, 2.0), 0.05)
		var tp1 := _surf(lc, lr, tu + 0.055, 0.03 + 0.18 * pow(tu / 0.62, 2.0), 0.05)
		var tp2 := _surf(lc, lr, tu + 0.055, -0.03 + 0.18 * pow(tu / 0.62, 2.0), 0.05)
		var tp3 := _surf(lc, lr, tu - 0.055, -0.03 + 0.18 * pow(tu / 0.62, 2.0), 0.05)
		Art.quad(k.st, tp0, tp1, tp2, tp3, Color.WHITE)
	var head := _add(f, "head", k, Vector3(0, 0.62, 0))
	# jaw
	k = Kit.new()
	_ball(k.st, Vector3(0, -0.02, 0.05), Vector3(0.115, 0.045, 0.09), bone, 10, 5)
	_add(f, "jaw", k, Vector3(0, 0.035, 0.02), head)
	# arms
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		var el := Vector3(s * 0.05, -0.14, 0.0)
		var wr := Vector3(s * 0.06, -0.27, 0.04)
		_ball(k.st, Vector3.ZERO, Vector3.ONE * 0.034, bone, 6, 4)
		_limb(k.st, Vector3.ZERO, el, 0.022, 0.02, bone, 5)
		_ball(k.st, el, Vector3.ONE * 0.032, bone, 6, 4)
		_limb(k.st, el, wr, 0.02, 0.018, bone, 5)
		var hp := wr + Vector3(s * 0.005, -0.03, 0.01)
		_ball(k.st, hp, Vector3(0.045, 0.042, 0.035), bone, 8, 5)
		for i in 3:
			_cone(k.st, hp + Vector3(s * (0.015 - i * 0.015), -0.025, 0.01), hp + Vector3(s * (0.02 - i * 0.02), -0.065, 0.015), 0.013, bone, 4)
		_add(f, "arm_r" if s > 0 else "arm_l", k, Vector3(s * 0.15, 0.57, -0.01))
	# legs with lavender sneakers
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		var kn := Vector3(0, -0.11, 0.01)
		_ball(k.st, Vector3.ZERO, Vector3.ONE * 0.03, bone, 6, 3)
		_limb(k.st, Vector3.ZERO, kn, 0.024, 0.022, bone, 5)
		_ball(k.st, kn, Vector3.ONE * 0.033, bone, 6, 4)
		_limb(k.st, kn, Vector3(0, -0.21, 0.0), 0.022, 0.02, bone, 5)
		_oball(k.st, Vector3(0, -0.235, 0.035), Vector3(0.06, 0.042, 0.09), a, 9, 5)
		_oball(k.st, Vector3(0, -0.268, 0.035), Vector3(0.062, 0.012, 0.092), Color("#F6F3FA"), 9, 3)
		_add(f, "leg_r" if s > 0 else "leg_l", k, Vector3(s * 0.065, 0.285, 0))
	f.crown_part = "head"
	f.crown_pos = hc + Vector3(0, 0.165, -0.01)
	f.crown_size = 1.05

# ------------------------------------------------------------------ boss dressing

## Giant: a little gold crown on the head and a glowing ring at the feet.
static func _crown(f: MinionFigure, a: Color, body: Color) -> void:
	var par: Node3D = f.parts.get(f.crown_part, f.parts["rig"])
	var k := Kit.new()
	k.rough = 0.35
	k.rim = 0.45
	var gem := Color("#FF4F7A")
	var cr := 0.11 * f.crown_size
	var ch := 0.055 * f.crown_size
	var n := 10
	_lathe(k.st, Vector3.ZERO, [Vector2(cr, 0.0), Vector2(cr * 1.04, ch), Vector2(cr * 0.97, ch)], [GOLD, GOLD.lightened(0.15)], n)
	for i in 5:
		var ang := TAU * i / 5.0 + PI * 0.5
		var b := Vector3(cos(ang) * cr * 1.02, ch * 0.8, sin(ang) * cr * 1.02)
		var tp := Vector3(cos(ang) * cr * 1.08, ch * 2.1, sin(ang) * cr * 1.08)
		_cone(k.st, b, tp, cr * 0.32, GOLD, 4)
		_ball(k.st, tp, Vector3.ONE * cr * 0.13, GOLD.lightened(0.25), 5, 3)
		var gp := Vector3(cos(ang + PI / 5.0) * cr * 1.06, ch * 0.5, sin(ang + PI / 5.0) * cr * 1.06)
		_oball(k.g(gem, 1.6), gp, Vector3.ONE * cr * 0.14, gem, 6, 3)
	var crown := _add(f, "crown", k, f.crown_pos, par)
	crown.rotation.z = 0.12
	f.parts.erase("crown")
	# aura ring on the ground (stays put while the rig bounces)
	# opaque glowing rings read on any ground: dashed gold plus a body-colour band
	var ak := Kit.new()
	ak.main_mat = Art.glow_mat(Color("#FFC233"), 1.1)
	for i in 12:
		var a0 := TAU * i / 12.0
		var a1 := a0 + TAU / 12.0 * 0.7
		for j in 3:
			var b0 := lerpf(a0, a1, j / 3.0)
			var b1 := lerpf(a0, a1, (j + 1) / 3.0)
			Art.quad(ak.st, Vector3(cos(b0) * 0.5, 0.012, sin(b0) * 0.5), Vector3(cos(b1) * 0.5, 0.012, sin(b1) * 0.5),
				Vector3(cos(b1) * 0.44, 0.012, sin(b1) * 0.44), Vector3(cos(b0) * 0.44, 0.012, sin(b0) * 0.44), Color.WHITE)
	var rs := ak.g(body.lightened(0.25), 1.3)
	for i in 36:
		var a0 := TAU * i / 36.0
		var a1 := TAU * (i + 1) / 36.0
		Art.quad(rs, Vector3(cos(a0) * 0.565, 0.01, sin(a0) * 0.565), Vector3(cos(a1) * 0.565, 0.01, sin(a1) * 0.565),
			Vector3(cos(a1) * 0.53, 0.01, sin(a1) * 0.53), Vector3(cos(a0) * 0.53, 0.01, sin(a0) * 0.53), Color.WHITE)
	f.aura = Art.mesh_instance(ak.mesh(), null, f, Vector3.ZERO, false)
	f.aura.name = "aura"
