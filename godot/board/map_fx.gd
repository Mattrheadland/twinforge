## Animated map effects for the party board, Mario Party style: every space glows and
## ripples in its own colour, gold stars spin over the star spaces, coins circle the
## shops, chevrons pulse along the path in the travel direction, and each world has its
## own life (balloons and toy blocks, butterflies and tower twinkles, leaping fish and
## gulls, lily pads with hopping frogs, will-o-wisps and pulsing mushrooms).
##
## Cheap by design for a phone WebGL2 build: one MultiMesh per effect type (12 draw
## calls in all, no shadow casting), every motion runs in a shader off TIME and
## per-instance custom data, and the only per-frame script is one flag check for the
## bog's lily pads. Shaders live in board/fx/.
##
## Hook: BoardWorld.setup() ends with `MapFx.attach(self, board)`.
class_name MapFx
extends Node3D

const FX := "res://board/fx/%s.gdshader"

## Space type -> ring palette index; colours are the space discs' own, pushed brighter
## so they read as light.
const TYPE_IDX := {"start": 0, "fight": 1, "star": 2, "lucky": 3, "shop": 4, "minigame": 5, "event": 6, "boss": 7}
const RING_PAL := [
	Color("#FFE066"), Color("#FF5A5A"), Color("#5AB0FF"), Color("#5AF07A"),
	Color("#C884FF"), Color("#FFB02E"), Color("#3AF0E0"), Color("#FF4A7A"),
	Color("#FFFFFF"), Color("#E6FFD0"), Color("#5CEBFF"), Color("#C88CFF"),
]
enum { R_SPLASH = 8, R_BUBBLE = 9, R_MUSH_C = 10, R_MUSH_P = 11 }
## Sprite palette: colour and brightness (over 1 blooms).
const SPRITE_PAL := [
	[Color("#FFE27A"), 2.2], [Color("#FFFFFF"), 2.4], [Color("#FFF4D2"), 2.4], [Color("#E4F8FF"), 1.4],
	[Color("#7CF8FF"), 2.0], [Color("#A8FFC8"), 1.8], [Color("#7AE8FF"), 1.6], [Color("#D09AFF"), 1.6],
	[Color("#4AD8FF"), 0.55], [Color("#B070FF"), 0.55], [Color("#FFC83A"), 0.45],
	[Color("#B8AE98"), 0.12],
]
enum { S_GOLD, S_WHITE, S_TOWER, S_DROP, S_WISP_C, S_WISP_M, S_SPORE_C, S_SPORE_P, S_GLOW_C, S_GLOW_P, S_GLOW_GOLD, S_USED }
## Sprite modes (fx_sprite.gdshader).
enum { M_TWINKLE, M_WISP, M_DROP, M_GLINT, M_SPORE, M_PULSE }
const TOY_PAL := [Color("#FF4A4A"), Color("#3E8BFF"), Color("#FFD23A"), Color("#3DCF5A"), Color("#A86BFF"), Color("#FF9A2E"), Color("#FF7AB8"), Color("#2ED8C8")]
const FROG_PAL := [Color("#5ACB4A"), Color("#8BD83A"), Color("#3FBF7A"), Color("#4CC94A"), Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]
const FISH_PAL := [Color("#FF9A3A"), Color("#FF6A8A"), Color("#FFC83A"), Color("#5AC8FF"), Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]
const FLY_PAL := [Color("#FF6A9A"), Color("#FFD23A"), Color("#5AC8FF"), Color("#FF9A3A"), Color("#B48CFF"), Color("#7CE85A"), Color.WHITE, Color.WHITE]

var _world: Node3D
var _board: Dictionary
var path_pts: PackedVector3Array = PackedVector3Array()
var path_by_world := {}  # world index -> PackedVector3Array (edges inside that world)
var lists := {}          # effect name -> Array of [Transform3D, Color custom]
var mms := {}            # effect name -> MultiMesh
var lily_items: Array = [] # [effect name, index, Transform3D] shown only while the lily pads are up
var lifted: Array = []   # [effect name, index, Transform3D] stars and coins that ride above the token
var lift := 0.0          # how far they are raised for a tall toy (fit_token)
var lily_shown := false
var lily_wait := -1.0
var shard_items := {}    # shard space id -> [star index, sprite indices...] (set_shard_used)
var rnd := RandomNumberGenerator.new()

static func attach(world: Node3D, board: Dictionary) -> Node3D:
	var fx := MapFx.new()
	fx.name = "MapFx"
	world.add_child(fx)
	fx._build(world, board)
	return fx

## Draw calls and triangles this node adds (for budgets and the render script).
static func stats(fx: Node3D) -> String:
	var calls := 0
	var tris := 0
	var parts: Array = []
	for c in fx.get_children():
		if c is MultiMeshInstance3D:
			var mm: MultiMesh = (c as MultiMeshInstance3D).multimesh
			if mm.instance_count == 0:
				continue
			calls += 1
			var per := 0
			for s in mm.mesh.get_surface_count():
				var arr := mm.mesh.surface_get_arrays(s)
				var idx = arr[Mesh.ARRAY_INDEX]
				per += (idx.size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			tris += per * mm.instance_count
			parts.append("%s %dx%d" % [c.name, mm.instance_count, per])
	return "%d draw calls, %d triangles (%s)" % [calls, tris, ", ".join(parts)]

func _build(w: Node3D, b: Dictionary) -> void:
	_world = w
	_board = b
	rnd.seed = 7638
	for k in ["rings", "sprites", "chevrons", "stars", "coins", "balloons", "blocks", "lilies", "frogs", "fish", "gulls", "butterflies"]:
		lists[k] = []
	_collect_path()
	_spaces()
	_chevrons()
	_bedroom(BoardData.WORLD_DEFS[0].origin)
	_castle(BoardData.WORLD_DEFS[1].origin)
	_pier(BoardData.WORLD_DEFS[2].origin)
	_bog(BoardData.WORLD_DEFS[3].origin)
	_forest(BoardData.WORLD_DEFS[4].origin)
	_make("rings", _plane_mesh(), _ring_mat())
	_make("chevrons", _chevron_mesh(), _shader_mat("fx_chevron"))
	_make("stars", _star_mesh(), _toy_mat(0, TOY_PAL, {"spin": 1.3, "bob": 0.12, "bob_rate": 1.7, "rough": 0.35, "spec": 0.8, "rim_amt": 0.5, "emit": 0.35}))
	_make("coins", _coin_mesh(), _toy_mat(1, TOY_PAL, {"spin": 2.6, "bob": 0.07, "bob_rate": 2.2, "rough": 0.3, "spec": 0.9, "rim_amt": 0.5, "emit": 0.3}))
	_make("balloons", _balloon_mesh(), _toy_mat(3, TOY_PAL, {"bob": 0.22, "bob_rate": 0.9, "rough": 0.25, "spec": 0.8, "rim_amt": 0.45, "emit": 0.06}))
	_make("blocks", _block_mesh(), _toy_mat(2, TOY_PAL, {"bob": 0.3, "bob_rate": 1.1, "rough": 0.6, "spec": 0.4, "rim_amt": 0.3}))
	_make("lilies", _lily_mesh(), _toy_mat(4, TOY_PAL, {"rough": 0.6, "spec": 0.4, "rim_amt": 0.25}))
	_make("frogs", _frog_mesh(), _toy_mat(5, FROG_PAL, {"period": 5.0, "rough": 0.4, "spec": 0.6, "rim_amt": 0.35}))
	_make("fish", _fish_mesh(), _toy_mat(6, FISH_PAL, {"rough": 0.3, "spec": 0.8, "rim_amt": 0.4, "emit": 0.08}))
	_make("gulls", _gull_mesh(), _flyer_mat(0, FLY_PAL, 5.5, 0.55, 0.12))
	_make("butterflies", _butterfly_mesh(), _flyer_mat(1, FLY_PAL, 15.0, 0.75, 0.45))
	_make("sprites", _quad_mesh(), _sprite_mat())
	_apply_lilies(false)

## The lily-pad spaces only exist while the pads are up (board_world.gd raises them).
func _process(dt: float) -> void:
	if lily_items.is_empty():
		return
	var g = _world.get("gates")
	var open: bool = g is Dictionary and g.has("lilies") and g["lilies"].open
	if open == lily_shown:
		lily_wait = -1.0
		return
	if not open:
		_apply_lilies(false)
		return
	# wait for the pads to rise before the glow and stars appear on them
	if lily_wait < 0.0:
		lily_wait = 1.3
	lily_wait -= dt
	if lily_wait <= 0.0:
		_apply_lilies(true)

func _apply_lilies(show: bool) -> void:
	lily_shown = show
	lily_wait = -1.0
	for it in lily_items:
		var xf: Transform3D = it[2] if show else Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -50, 0))
		(mms[it[0]] as MultiMesh).set_instance_transform(it[1], xf)

## Toys stand at their fight size on the board (Remy small, Czernobog towering), so the
## stars and shop coins rise to stay a little over the head of the toy being played.
## The heights above are set for a standard 1.35 token; `h` is this token's height.
func fit_token(h: float) -> void:
	var d := maxf(0.0, h + 0.7 - 2.05)
	if is_equal_approx(d, lift):
		return
	lift = d
	for it in lifted:
		var xf: Transform3D = (it[2] as Transform3D).translated(Vector3(0, d, 0))
		var hidden := false
		for li in lily_items:
			if li[0] == it[0] and li[1] == it[1]:
				li[2] = xf
				hidden = not lily_shown
		if not hidden and mms.has(it[0]):
			(mms[it[0]] as MultiMesh).set_instance_transform(it[1], xf)

## A shard space whose Star Shard this save slot already took shows as used: its spinning
## star turns smaller, slower and grey (fx_toy.gdshader) and its glow and twinkles fade to a
## faint warm grey. Only instance custom data changes, so the lily pads' and the tall-toy lift's transforms still hold.
func set_shard_used(id: int, used: bool) -> void:
	var it = shard_items.get(id)
	if it == null or not mms.has("stars"):
		return
	var sc: Color = lists.stars[it[0]][1]
	(mms["stars"] as MultiMesh).set_instance_custom_data(it[0], Color(sc.r, sc.g, 1.0 if used else 0.0, sc.a))
	for k in range(1, it.size()):
		var cu: Color = lists.sprites[it[k]][1]
		if used:
			var mode := int(floor(cu.g + 0.5)) % 8
			cu = Color(cu.r, mode + 8 * S_USED, cu.b, cu.a)
		(mms["sprites"] as MultiMesh).set_instance_custom_data(it[k], cu)

func _lifts(list: String, i: int) -> void:
	lifted.append([list, i, lists[list][i][0]])

# ------------------------------------------------------------------ helpers

func _g(x: float, z: float) -> float:
	if _world.has_method("ground"):
		return _world.call("ground", x, z)
	return 0.0

func _land(x: float, z: float) -> float:
	return maxf(_g(x, z), Terrain.WATER)

func _xf(p: Vector3, s: float = 1.0, yaw: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p)

func _add(list: String, xf: Transform3D, cu: Color) -> int:
	lists[list].append([xf, cu])
	return lists[list].size() - 1

func _sprite(p: Vector3, size: float, mode: int, pal: int, ph: float, z: float = 0.0, w: float = 0.0) -> int:
	return _add("sprites", _xf(p, size), Color(ph, mode + 8 * pal, z, w))

func _seg_lock(seg_id: String) -> String:
	for s in _board.segs:
		if s.id == seg_id:
			return s.lock
	return ""

func _collect_path() -> void:
	for sp in _board.spaces:
		for n in sp.next:
			var inside: bool = _board.spaces[n].world == sp.world
			if not path_by_world.has(sp.world):
				path_by_world[sp.world] = PackedVector3Array()
			for p in BoardData.edge_points(_board, sp.id, n, 24):
				path_pts.append(p)
				if inside:
					path_by_world[sp.world].append(p)

func _path_dist(x: float, z: float) -> float:
	var best := 999.0
	for p in path_pts:
		best = minf(best, Vector2(p.x - x, p.z - z).length())
	return best

## Deterministic scatter: up to n spots in a box (local to o) that pass `ok`, kept apart.
func _spots(o: Vector3, x0: float, x1: float, z0: float, z1: float, n: int, apart: float, ok: Callable) -> Array:
	var out: Array = []
	for _try in 400:
		if out.size() >= n:
			break
		var p := BoardData.at(o, rnd.randf_range(x0, x1), 0, rnd.randf_range(z0, z1))   # box in the old units
		if not ok.call(p):
			continue
		var clear := true
		for q in out:
			if Vector2(q.x - p.x, q.z - p.z).length() < apart:
				clear = false
				break
		if clear:
			out.append(p)
	return out

func _make(list: String, mesh: Mesh, mat: Material) -> void:
	var items: Array = lists[list]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# the Compatibility renderer multiplies COLOR by the instance colour (black when
	# unset), so every instance carries white and the tints come from the palettes
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_custom_data(i, items[i][1])
		mm.set_instance_color(i, Color.WHITE)
	# motion is added in the shaders, so the bounds are the instances' own spread grown by
	# more than any shader motion (flight circles, hops, drifting sprites, the lift over a
	# tall toy); an effect that lives in one world is then culled when the camera is in
	# another instead of costing a draw call everywhere
	if items.is_empty():
		mm.custom_aabb = AABB(Vector3(-30, -8, -26), Vector3(200, 34, 52))
	else:
		var box := AABB((items[0][0] as Transform3D).origin, Vector3.ZERO)
		for it in items:
			box = box.expand((it[0] as Transform3D).origin)
		box.position -= Vector3(10, 6, 10)
		box.size += Vector3(20, 18, 20)
		mm.custom_aabb = box
	mms[list] = mm
	var mi := MultiMeshInstance3D.new()
	mi.name = list
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)

# ------------------------------------------------------------------ materials

func _shader_mat(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(FX % file)
	return m

func _ring_mat() -> ShaderMaterial:
	var m := _shader_mat("fx_ring")
	var pal := PackedVector4Array()
	for c: Color in RING_PAL:
		var l := c.srgb_to_linear()
		pal.append(Vector4(l.r, l.g, l.b, 1.0))
	while pal.size() < 16:
		pal.append(Vector4(1, 1, 1, 1))
	m.set_shader_parameter("palette", pal)
	return m

func _sprite_mat() -> ShaderMaterial:
	var m := _shader_mat("fx_sprite")
	var pal := PackedVector4Array()
	for e in SPRITE_PAL:
		var l: Color = (e[0] as Color).srgb_to_linear()
		pal.append(Vector4(l.r, l.g, l.b, e[1]))
	while pal.size() < 16:
		pal.append(Vector4(1, 1, 1, 1))
	m.set_shader_parameter("palette", pal)
	return m

func _pal3(cols: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Color in cols:
		out.append(Vector3(c.r, c.g, c.b))
	return out

func _toy_mat(mode: int, pal: Array, params: Dictionary) -> ShaderMaterial:
	var m := _shader_mat("fx_toy")
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("palette", _pal3(pal))
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

func _flyer_mat(mode: int, pal: Array, rate: float, amp: float, bias: float) -> ShaderMaterial:
	var m := _shader_mat("fx_flyer")
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("palette", _pal3(pal))
	m.set_shader_parameter("flap_rate", rate)
	m.set_shader_parameter("flap_amp", amp)
	m.set_shader_parameter("flap_bias", bias)
	return m

# ------------------------------------------------------------------ board spaces

func _spaces() -> void:
	for sp in _board.spaces:
		var p: Vector3 = sp.pos
		var lily := _seg_lock(sp.seg) == "lilies"
		var big: bool = sp.type == "boss"
		var r_disc := 1.05 if big else 0.8
		var y := p.y + 0.035
		if lily:
			y = Terrain.WATER + 0.08
		else:
			for k in 8:
				var a := TAU * k / 8.0
				y = maxf(y, _g(p.x + cos(a) * 1.15, p.z + sin(a) * 1.15) + 0.04)
			y = minf(y, p.y + 0.3)
		var night: bool = sp.world == 4
		var ph := float(sp.id) * 0.73
		var i := _add("rings", _xf(Vector3(p.x, y, p.z), (r_disc + 0.08) / 0.52),
			Color(ph, 0 + 8 * TYPE_IDX.get(sp.type, 0), 2.6 + fmod(ph, 0.7), 1.6 if night else 1.0))
		if lily:
			lily_items.append(["rings", i, lists.rings[i][0]])
		var top := Vector3(p.x, (Terrain.WATER + 0.33 if lily else p.y + 0.07), p.z)
		if sp.type == "star":
			var s := top + Vector3(0, 2.05, 0)   # clears a toy token (1.35) standing on the space
			var si := _add("stars", _xf(s), Color(ph, -1, 0, 0))
			var tw := [
				_sprite(s, 1.6, M_PULSE, S_GLOW_GOLD, ph),
				_sprite(s + Vector3(0.42, 0.45, 0.05), 0.7, M_TWINKLE, S_GOLD, ph, 1.9),
				_sprite(s + Vector3(-0.38, 0.16, 0.12), 0.5, M_TWINKLE, S_WHITE, ph + 2.2, 1.5),
			]
			_lifts("stars", si)
			for t in tw:
				_lifts("sprites", t)
			shard_items[int(sp.id)] = [si] + tw
			if lily:
				lily_items.append(["stars", si, lists.stars[si][0]])
				for t in tw:
					lily_items.append(["sprites", t, lists.sprites[t][0]])
		elif sp.type == "shop":
			# three coins circle over the star shop, each with a glint riding along
			var c := top + Vector3(0, 1.95, 0)   # over a toy token's head, like the star
			for k in 3:
				var cph := ph + TAU * k / 3.0
				_lifts("coins", _add("coins", _xf(c), Color(cph, -1, 0.62, 0.9)))
				_lifts("sprites", _sprite(c, 0.55, M_GLINT, S_WHITE, cph, 0.62, 0.9))

# ------------------------------------------------------------------ path chevrons

## A chevron is printed on each baked path dot (same spacing rule as dress.gd), pointing
## the way the path runs.
func _chevrons() -> void:
	for sp in _board.spaces:
		for n in sp.next:
			var sn: Dictionary = _board.spaces[n]
			if sn.world != sp.world:
				continue
			if _seg_lock(sp.seg) == "lilies" or _seg_lock(sn.seg) == "lilies":
				continue
			var pts := BoardData.edge_points(_board, sp.id, n, 40)
			var dots: Array = []
			var acc := 0.0
			var last := pts[0]
			for k in range(1, pts.size()):
				var p: Vector3 = pts[k]
				acc += p.distance_to(last)
				last = p
				if acc < 0.55:
					continue
				acc = 0.0
				if p.distance_to(sp.pos) < 1.0 or p.distance_to(sn.pos) < 1.0:
					continue
				dots.append(p)
			var dist := 0.0
			for k in dots.size():
				var a: Vector3 = dots[maxi(k - 1, 0)]
				var b: Vector3 = dots[mini(k + 1, dots.size() - 1)]
				if k > 0:
					dist += (dots[k] as Vector3).distance_to(dots[k - 1])
				if a.distance_to(b) < 0.01:
					continue
				var fwd := (b - a).normalized()
				var side := Vector3.UP.cross(fwd).normalized()
				var up := fwd.cross(side)
				# printed on top of the dot (dot centre is 0.05 up, 0.08 tall)
				var at: Vector3 = dots[k] + Vector3(0, 0.05, 0) + up * 0.112
				_add("chevrons", Transform3D(Basis(side, up, fwd), at), Color(dist, 1.0 if sp.world == 4 else 0.0, 0, 0))

# ------------------------------------------------------------------ worlds

## Bedroom: balloons drift and toy blocks tumble in the air round the block towers.
func _bedroom(o: Vector3) -> void:
	var balloons := [
		[Vector2(-10.6, -7.6), 4.6, 0], [Vector2(-9.7, -7.1), 4.1, 2], [Vector2(-10.1, -8.3), 3.8, 1],
		[Vector2(2.6, -9.2), 5.1, 4], [Vector2(3.4, -8.8), 4.6, 5],
		[Vector2(10.9, -8.0), 4.4, 6], [Vector2(11.7, -8.5), 4.9, 3],
		[Vector2(-15.6, 2.6), 3.5, 1], [Vector2(-15.0, 3.2), 3.0, 6],
		[Vector2(15.8, -4.6), 3.9, 2], [Vector2(16.4, -4.0), 3.4, 0],
	]
	for i in balloons.size():
		var b: Array = balloons[i]
		var xz: Vector2 = b[0] * BoardData.LAYOUT
		var p := Vector3(o.x + xz.x, _land(o.x + xz.x, o.z + xz.y) + b[1], o.z + xz.y)
		_add("balloons", _xf(p, rnd.randf_range(0.9, 1.1), rnd.randf() * TAU), Color(i * 1.37, b[2], 0, 0))
	var blocks := [[Vector2(-12.4, -1.6), 2.7, 0], [Vector2(8.3, -9.8), 4.0, 1], [Vector2(-3.2, -10.8), 4.3, 2], [Vector2(15.7, -3.2), 3.0, 3], [Vector2(-6.6, -9.6), 3.4, 4]]
	for i in blocks.size():
		var b: Array = blocks[i]
		var xz: Vector2 = b[0] * BoardData.LAYOUT
		var p := Vector3(o.x + xz.x, _land(o.x + xz.x, o.z + xz.y) + b[1], o.z + xz.y)
		_add("blocks", _xf(p, rnd.randf_range(0.55, 0.72)), Color(i * 2.1, b[2], 0.7 + 0.25 * i, 0))
		_sprite(p + Vector3(0.35, 0.45, 0.2), 0.5, M_TWINKLE, S_WHITE, i * 1.9, 1.2)

## Castle: butterflies over the flower borders, twinkles flashing off the tower roofs.
func _castle(o: Vector3) -> void:
	var tops := [[Vector2(1, -0.5), 5.6 + 1.25 * 1.6 - 0.4, 1.25], [Vector2(-7, -7), 3.4 + 0.9 * 1.6, 0.9], [Vector2(9, -7), 3.4 + 0.9 * 1.6, 0.9]]
	var k := 0
	for t in tops:
		var xz: Vector2 = t[0] * BoardData.LAYOUT
		var apex := Vector3(o.x + xz.x, _g(o.x + xz.x, o.z + xz.y) + t[1], o.z + xz.y)
		var r: float = t[2]
		for off in [Vector3(0.08, 0.15, 0.1), Vector3(-0.55, -0.85, 0.55), Vector3(0.6, -1.25, 0.6)]:
			_sprite(apex + off * r, 1.35 if r > 1.0 else 1.1, M_TWINKLE, S_TOWER, k * 1.7, 1.1 + 0.15 * (k % 3))
			k += 1
	var spots := [Vector2(-11.2, 5.0), Vector2(-7.4, 7.8), Vector2(-2.4, 9.4), Vector2(3.2, 9.8), Vector2(7.6, 8.6),
		Vector2(11.6, 5.2), Vector2(-6.2, 2.4), Vector2(8.6, 0.8), Vector2(12.2, -0.6), Vector2(-10.0, -1.6)]
	for i in spots.size():
		var xz: Vector2 = spots[i] * BoardData.LAYOUT
		var p := Vector3(o.x + xz.x, _land(o.x + xz.x, o.z + xz.y) + 1.0, o.z + xz.y)
		# drawn at 1.5x (a toy-sized butterfly would be a speck from the board camera);
		# the path radius is in local units, so it is divided back down
		_add("butterflies", _xf(p, 1.5), Color(i * 2.3, (1.1 + 0.3 * (i % 3)) / 1.5, 0.7 + 0.08 * (i % 4), i % 6))

## Fishing pier: fish leap in arcs with splash rings and droplets, gulls circle above.
func _pier(o: Vector3) -> void:
	var boats := [Vector2(-16, 10), Vector2(16, 3), Vector2(-15, -9), Vector2(9, 13)]
	var heads := {} # spot -> a heading whose take-off and landing points are both in water
	var water := func(p: Vector3) -> bool:
		if _g(p.x, p.z) > Terrain.WATER - 0.04 or _path_dist(p.x, p.z) < 1.1:
			return false
		for bt: Vector2 in boats:
			if Vector2(p.x - o.x, p.z - o.z).distance_to(bt * BoardData.LAYOUT) < 2.5:
				return false
		return true
	var wet := func(p: Vector3) -> bool:
		if not water.call(p) or _path_dist(p.x, p.z) < 1.5:
			return false
		var h0 := rnd.randf() * TAU
		for k in 8:
			var hd := h0 + TAU * k / 8.0
			var d := Basis(Vector3.UP, hd) * Vector3(0, 0, 1.25)
			if water.call(p + d) and water.call(p - d):
				heads[p] = hd
				return true
		return false
	# most fish in the lagoon round the boardwalk, where the board camera looks
	var spots := _spots(o, -7, 9, 1, 12, 4, 3.0, wet)
	spots.append_array(_spots(o, -15, 15, -4, 12.5, 3, 4.0, func(p: Vector3) -> bool:
		for q in spots:
			if Vector2(q.x - p.x, q.z - p.z).length() < 4.0:
				return false
		return wet.call(p)))
	for i in spots.size():
		var p: Vector3 = spots[i]
		var head: float = heads[p]
		p.y = Terrain.WATER
		var period := 2.9 + 0.45 * i
		var ph := i * 1.9
		_add("fish", _xf(p), Color(ph, i % 4, period, head))
		var h := Basis(Vector3.UP, head)
		for e in [[-1.1, 0.0], [1.1, 1.05]]:
			var at: Vector3 = p + h * Vector3(0, 0.03, e[0])
			_add("rings", _xf(at, 0.8), Color(ph, 1 + 8 * R_SPLASH, period, e[1]))
			for d in 5:
				_sprite(at, 0.16, M_DROP, S_DROP, ph, period, e[1])
	var gulls := [[Vector2(-6, -1), 6.6, 4.5, 0.32], [Vector2(5, 2), 7.6, 5.5, -0.26], [Vector2(12, -5.5), 6.2, 2.8, 0.42], [Vector2(-11, 7), 5.6, 3.4, -0.36], [Vector2(1, 9), 7.0, 4.0, 0.3]]
	for i in gulls.size():
		var gd: Array = gulls[i]
		var xz: Vector2 = gd[0] * BoardData.LAYOUT
		_add("gulls", _xf(Vector3(o.x + xz.x, gd[1], o.z + xz.y)), Color(i * 2.4, gd[2], gd[3], -1))

## Bog: lily pads bob on the pond, frogs hop pad to pad, bubble rings rise and spread.
func _bog(o: Vector3) -> void:
	var spaces_here: Array = _board.spaces.filter(func(s): return s.world == 3)
	var pond := func(p: Vector3) -> bool:
		if _g(p.x, p.z) > Terrain.WATER - 0.15:
			return false
		if _path_dist(p.x, p.z) < 1.25:
			return false
		for s in spaces_here:
			if Vector2(s.pos.x - p.x, s.pos.z - p.z).length() < 1.7:
				return false
		return true
	var pads := _spots(o, -6, 8, -2.5, 5.5, 13, 1.15, pond)
	for i in pads.size():
		var p: Vector3 = pads[i]
		p.y = Terrain.WATER + 0.02
		_add("lilies", _xf(p, rnd.randf_range(0.75, 1.05)), Color(rnd.randf() * TAU, -1, 0, 0))
	# frogs: pair up pads a hop apart
	var used := {}
	var frogs := 0
	for i in pads.size():
		if frogs >= 3 or used.has(i):
			continue
		for j in range(i + 1, pads.size()):
			if used.has(j):
				continue
			var d: Vector3 = pads[j] - pads[i]
			d.y = 0
			if d.length() > 0.9 and d.length() < 2.4:
				used[i] = true
				used[j] = true
				var p: Vector3 = pads[i]
				_add("frogs", _xf(Vector3(p.x, Terrain.WATER + 0.07, p.z)), Color(frogs * 1.7, frogs % 4, d.x, d.z))
				frogs += 1
				break
	var bubbles := _spots(o, -6, 8, -2.5, 5.5, 10, 1.0, pond)
	for i in bubbles.size():
		var p: Vector3 = bubbles[i]
		_add("rings", _xf(Vector3(p.x, Terrain.WATER + 0.04, p.z), rnd.randf_range(0.35, 0.55)), Color(i * 1.3, 2 + 8 * R_BUBBLE, rnd.randf_range(2.4, 4.4), 0))

## Haunted forest: will-o-wisps drift beside the path trailing little tails; the glowing
## mushrooms (found in the baked glow mesh) pulse light onto the ground and puff spores.
func _forest(o: Vector3) -> void:
	var anchors: Array = []
	for p in path_by_world.get(4, PackedVector3Array()):
		var clear := true
		for q in anchors:
			if q.distance_to(p) < 3.6:
				clear = false
				break
		if clear:
			anchors.append(p)
	for i in anchors.size():
		var a: Vector3 = anchors[i]
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := a + Vector3(side * 0.9, 1.25, -side * 0.7)
		var ph := i * 2.7
		var pal := S_WISP_C if i % 3 != 2 else S_WISP_M
		var sizes := [0.75, 0.5, 0.36, 0.25, 0.17]
		for k in sizes.size():
			_sprite(p, sizes[k], M_WISP, pal, ph, 1.2, 0.22 * k)
	for m in _mushrooms(4):
		var top: Vector3 = m[0]
		var purple: bool = m[1]
		var gy := _g(top.x, top.z)
		_add("rings", _xf(Vector3(top.x, gy + 0.05, top.z), 1.15), Color(top.x * 0.9, 3 + 8 * (R_MUSH_P if purple else R_MUSH_C), 0, 0))
		_sprite(top + Vector3(0, -0.05, 0), 1.0, M_PULSE, S_GLOW_P if purple else S_GLOW_C, top.x * 0.9)
		for k in 3:
			_sprite(top, 0.13, M_SPORE, S_SPORE_P if purple else S_SPORE_C, k * 0.33 + top.z, 3.2 + k * 0.6, 1.6)

## Glowing mushroom caps in a world's baked glow mesh: [top centre, purple?] per cluster.
func _mushrooms(wi: int) -> Array:
	var mesh: Mesh = load("res://board/baked/glow_%d.res" % wi)
	if mesh == null:
		return []
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c = arr[Mesh.ARRAY_COLOR]
	if c == null:
		return []
	# the baked mesh is indexed: walk its triangle corners so every corner counts, as before
	var idx = arr[Mesh.ARRAY_INDEX]
	if idx != null and idx.is_empty():
		idx = null
	var corners: int = idx.size() if idx != null else v.size()
	var cells := {}
	for k in corners:
		var i: int = idx[k] if idx != null else k
		var col: Color = c[i]
		var purple := false
		if col.g > col.r * 1.5 and col.b > col.g and col.b > 0.6:
			purple = false
		elif col.b > 0.8 and col.r / col.b > 0.735 and col.r / col.b < 0.77 and col.g / col.r < 0.75:
			purple = true
		else:
			continue
		var key := Vector2i(floori(v[i].x / 0.8), floori(v[i].z / 0.8))
		if not cells.has(key):
			cells[key] = [Vector3.ZERO, 0, purple, -99.0]
		cells[key][0] += v[i]
		cells[key][1] += 1
		cells[key][3] = maxf(cells[key][3], v[i].y)
	# merge neighbouring cells into one mushroom
	var out: Array = []
	for key in cells:
		var e: Array = cells[key]
		if e[1] < 20:
			continue
		var p: Vector3 = e[0] / e[1]
		p.y = e[3]
		var merged := false
		for m in out:
			if Vector2(m[0].x - p.x, m[0].z - p.z).length() < 1.0:
				merged = true
				if e[1] > m[2]:
					m[0] = p
					m[2] = e[1]
				break
		if not merged:
			out.append([p, e[2], e[1]])
	return out

# ------------------------------------------------------------------ meshes

func _st(uv := Vector2.ZERO) -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(uv)
	return st

func _plane_mesh() -> Mesh:
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	return pm

func _quad_mesh() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	return q

## A chevron pointing +Z, flat in XZ.
func _chevron_mesh() -> Mesh:
	var st := _st()
	var k := 0.78
	var t := Vector3(0, 0, 0.14) * k
	var ti := Vector3(0, 0, 0.01) * k
	var lo := Vector3(-0.19, 0, -0.05) * k
	var li := Vector3(-0.19, 0, -0.18) * k
	var ro := Vector3(0.19, 0, -0.05) * k
	var ri := Vector3(0.19, 0, -0.18) * k
	Art.quad(st, lo, t, ti, li, Color.WHITE)
	Art.quad(st, t, ro, ri, ti, Color.WHITE)
	return st.commit()

## A puffy faceted gold star standing in XY (faces ±Z), with a friendly pair of eyes.
func _star_mesh() -> Mesh:
	var st := _st()
	var ro := 0.48
	var ri := 0.22
	var d := 0.18
	var pts: Array = []
	for i in 10:
		var a := PI / 2 + TAU * i / 10.0
		var r := ro if i % 2 == 0 else ri
		pts.append(Vector3(cos(a) * r, sin(a) * r, 0))
	for side in [1.0, -1.0]:
		var apex := Vector3(0, 0, d * side)
		for i in 10:
			var col := Color("#FFE27A") if i % 2 == 0 else Color("#F6B81E")
			if side < 0:
				col = col.darkened(0.08)
			Art.tri(st, apex, pts[(i + 1) % 10], pts[i], col)
		for ex in [-0.058, 0.058]:
			Art.add_ball(st, Vector3(ex * 1.3, 0.045, d * 0.62 * side), Vector3(0.034, 0.065, 0.028), Color("#2A1E2E"), 6, 3)
	return st.commit()

## A gold coin standing in XY with a raised star on both faces.
func _coin_mesh() -> Mesh:
	var st := _st()
	var r := 0.25
	var h := 0.04
	var n := 16
	var gold := Color("#FFC21E")
	var face := Color("#FFD84A")
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(a0) * r, sin(a0) * r, 0)
		var p1 := Vector3(cos(a1) * r, sin(a1) * r, 0)
		var shade := 0.85 + 0.15 * cos(a0 - 0.8)
		Art.quad(st, p0 + Vector3(0, 0, h), p1 + Vector3(0, 0, h), p1 - Vector3(0, 0, h), p0 - Vector3(0, 0, h), Color(gold.r * shade, gold.g * shade, gold.b * shade))
		Art.tri(st, Vector3(0, 0, h), p1 + Vector3(0, 0, h), p0 + Vector3(0, 0, h), face)
		Art.tri(st, Vector3(0, 0, -h), p0 - Vector3(0, 0, h), p1 - Vector3(0, 0, h), face.darkened(0.05))
	Art.add_star(st, Vector3(0, 0, h), 0.15, 0.068, 0.03, Color("#FFF0A0"), Basis(Vector3.RIGHT, PI / 2))
	Art.add_star(st, Vector3(0, 0, -h), 0.15, 0.068, 0.03, Color("#FFF0A0"), Basis(Vector3.RIGHT, -PI / 2))
	return st.commit()

## A shiny balloon (tinted) with a knot, a wavy string and a highlight.
func _balloon_mesh() -> Mesh:
	var st := _st(Vector2(1, 0))
	Art.add_ball(st, Vector3.ZERO, Vector3(0.3, 0.37, 0.3), Color.WHITE, 10, 7)
	Art.add_prism(st, Vector3(0, -0.42, 0), 0.06, 0.02, 0.07, 6, Color(0.85, 0.85, 0.85))
	st.set_uv(Vector2(0, 0))
	Art.add_ball(st, Vector3(-0.1, 0.16, 0.2), Vector3(0.05, 0.08, 0.04), Color.WHITE, 5, 3)
	var q := Vector3(0, -0.42, 0)
	for k in 4:
		var nq := Vector3(0.05 * sin(k * 1.9), -0.42 - 0.26 * (k + 1), 0.04 * cos(k * 1.3))
		Art.add_prism(st, q, 0.008, 0.008, (nq - q).length(), 4, Color("#F4F1EA"), Color(0, 0, 0, 0), 0.0, _toward(nq - q))
		q = nq
	return st.commit()

## An ABC-style toy block: tinted frame, white panels, a tinted star on each face.
func _block_mesh() -> Mesh:
	var st := _st(Vector2(1, 0))
	Art.add_bevel_box(st, Vector3.ZERO, Vector3.ONE, 0.09, Color.WHITE)
	var faces := [Basis(), Basis(Vector3.RIGHT, PI), Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.RIGHT, -PI / 2), Basis(Vector3.FORWARD, PI / 2), Basis(Vector3.FORWARD, -PI / 2)]
	for b: Basis in faces:
		st.set_uv(Vector2(0, 0))
		var c := b * Vector3(0, 0.503, 0)
		var e := 0.33
		Art.quad(st, c + b * Vector3(-e, 0, -e), c + b * Vector3(e, 0, -e), c + b * Vector3(e, 0, e), c + b * Vector3(-e, 0, e), Color("#FFF8EA"))
		st.set_uv(Vector2(1, 0))
		Art.add_star(st, b * Vector3(0, 0.505, 0), 0.24, 0.11, 0.03, Color.WHITE, b)
	return st.commit()

## A lily pad (radius 0.6) with its notch.
func _lily_mesh() -> Mesh:
	var st := _st()
	var r := 0.6
	var n := 16
	for k in range(1, n):
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n if k < n - 1 else TAU
		var g := Color("#6CC24E").lerp(Color("#3E9A3C"), float(k % 3) / 3.0)
		Art.tri(st, Vector3(0, 0.04, 0), Vector3(cos(a0) * r, 0, sin(a0) * r), Vector3(cos(a1) * r, 0, sin(a1) * r), g)
		Art.tri(st, Vector3(cos(a0) * r, 0, sin(a0) * r), Vector3(cos(a0) * r, -0.06, sin(a0) * r), Vector3(cos(a1) * r, 0, sin(a1) * r), g.darkened(0.3))
	return st.commit()

## A round toy frog facing +Z, sat with its feet on y = 0.
func _frog_mesh() -> Mesh:
	var st := _st(Vector2(1, 0))
	var s := 1.3
	var body := Color("#FFFFFF")
	Art.add_ball(st, Vector3(0, 0.15, -0.02) * s, Vector3(0.2, 0.15, 0.23) * s, body, 9, 5)
	Art.add_ball(st, Vector3(0, 0.2, 0.12) * s, Vector3(0.16, 0.11, 0.13) * s, body, 8, 4)
	for sx in [-1.0, 1.0]:
		Art.add_ball(st, Vector3(0.17 * sx, 0.07, -0.1) * s, Vector3(0.08, 0.07, 0.15) * s, Color(0.85, 0.85, 0.85), 6, 3)
		Art.add_ball(st, Vector3(0.12 * sx, 0.03, 0.17) * s, Vector3(0.05, 0.03, 0.06) * s, Color(0.85, 0.85, 0.85), 5, 2)
	st.set_uv(Vector2(0, 0))
	Art.add_ball(st, Vector3(0, 0.12, 0.1) * s, Vector3(0.14, 0.09, 0.12) * s, Color("#F2F6C8"), 7, 3)
	for sx in [-1.0, 1.0]:
		Art.add_ball(st, Vector3(0.085 * sx, 0.29, 0.12) * s, Vector3(0.065, 0.065, 0.065) * s, Color.WHITE, 7, 4)
		Art.add_ball(st, Vector3(0.095 * sx, 0.3, 0.175) * s, Vector3(0.032, 0.036, 0.02) * s, Color("#1E1A24"), 5, 3)
	Art.add_bevel_box(st, Vector3(0, 0.19, 0.245) * s, Vector3(0.14, 0.012, 0.02) * s, 0.0, Color("#2E5A2E"))
	return st.commit()

## A chubby fish facing +Z: tinted body, yellow fins, eyes. Built small and scaled up
## at the end so it reads from the board camera.
func _fish_mesh() -> Mesh:
	var st := _st(Vector2(1, 0))
	Art.add_ball(st, Vector3.ZERO, Vector3(0.13, 0.17, 0.36), Color.WHITE, 10, 6)
	st.set_uv(Vector2(0, 0))
	var fin := Color("#FFE07A")
	Art.tri(st, Vector3(0, 0, -0.3), Vector3(0, 0.2, -0.58), Vector3(0, -0.2, -0.58), fin)
	Art.tri(st, Vector3(0, 0.14, 0.05), Vector3(0, 0.27, -0.12), Vector3(0, 0.12, -0.2), fin)
	for sx in [-1.0, 1.0]:
		Art.add_ball(st, Vector3(0.1 * sx, 0.05, 0.22), Vector3(0.045, 0.05, 0.04), Color.WHITE, 6, 3)
		Art.add_ball(st, Vector3(0.12 * sx, 0.055, 0.235), Vector3(0.022, 0.028, 0.02), Color("#1E1A24"), 5, 3)
	var mesh := st.commit()
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] *= 1.4
	arr[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out

## A gull facing +Z: white body, grey wings with black tips (UV.x = 1 on the wings).
func _gull_mesh() -> Mesh:
	var st := _st()
	Art.add_ball(st, Vector3.ZERO, Vector3(0.1, 0.1, 0.3), Color("#F8F8F4"), 8, 5)
	Art.add_ball(st, Vector3(0, 0.07, 0.26), Vector3(0.085, 0.08, 0.09), Color("#FFFFFF"), 7, 4)
	Art.add_prism(st, Vector3(0, 0.06, 0.33), 0.03, 0.0, 0.12, 4, Color("#FFB02E"), Color(0, 0, 0, 0), 0.0, Basis(Vector3.RIGHT, PI / 2))
	Art.tri(st, Vector3(0, 0.02, -0.25), Vector3(-0.1, 0.02, -0.42), Vector3(0.1, 0.02, -0.42), Color("#C8CCD8"))
	st.set_uv(Vector2(1, 0))
	for sx in [-1.0, 1.0]:
		var root_f := Vector3(0.06 * sx, 0.04, 0.12)
		var root_b := Vector3(0.06 * sx, 0.04, -0.1)
		var mid_f := Vector3(0.4 * sx, 0.06, 0.1)
		var mid_b := Vector3(0.4 * sx, 0.06, -0.12)
		var tip := Vector3(0.7 * sx, 0.04, -0.12)
		var tip_b := Vector3(0.6 * sx, 0.05, -0.18)
		Art.quad(st, root_f, mid_f, mid_b, root_b, Color("#C8CCD8"))
		Art.quad(st, mid_f, tip, tip_b, mid_b, Color("#2E2E38"))
	return st.commit()

## A butterfly facing +Z: dark body, two-lobed wings (tinted, with a darker edge and
## white spots). UV.x = 1 on the wings, UV.y = 1 where the tint applies.
func _butterfly_mesh() -> Mesh:
	var st := _st()
	Art.add_ball(st, Vector3(0, 0, 0.0), Vector3(0.028, 0.028, 0.15), Color("#2A2230"), 6, 4)
	Art.add_ball(st, Vector3(0, 0.01, 0.15), Vector3(0.035, 0.035, 0.035), Color("#2A2230"), 6, 3)
	for sx in [-1.0, 1.0]:
		for lobe in [[0.32, 0.03, 0.24, 1.0], [0.22, -0.02, -0.17, 0.8]]:
			var span: float = lobe[0]
			var z0: float = lobe[1]
			var z1: float = lobe[2]
			var root := Vector3(0.02 * sx, 0.0, z0)
			var n := 7
			var ring: Array = []
			for k in n + 1:
				var u := float(k) / n
				var a := u * PI
				ring.append(Vector3(sx * (0.02 + sin(a) * span), 0.0, z0 + (z1 - z0) * (0.5 - 0.5 * cos(a)) + sin(a) * (z1 - z0) * 0.15))
			for k in n:
				var a: Vector3 = ring[k]
				var b: Vector3 = ring[k + 1]
				var am := root.lerp(a, 0.72)
				var bm := root.lerp(b, 0.72)
				st.set_uv(Vector2(1, 1))
				Art.tri(st, root, am, bm, Color.WHITE)
				Art.quad(st, am, a, b, bm, Color(0.55, 0.55, 0.6))
			# a white spot near the tip of each lobe
			st.set_uv(Vector2(1, 0))
			var c: Vector3 = root.lerp(ring[n / 2], 0.8) + Vector3(0, 0.004, 0)
			var e := 0.03 * float(lobe[3])
			Art.quad(st, c + Vector3(-e, 0, -e), c + Vector3(e, 0, -e), c + Vector3(e, 0, e), c + Vector3(-e, 0, e), Color.WHITE)
			st.set_uv(Vector2(0, 0))
	return st.commit()

func _toward(d: Vector3) -> Basis:
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)
