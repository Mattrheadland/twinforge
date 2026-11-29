## Static dressing for each world: props, landmarks, path dots, space discs, bridges.
## Everything static is merged into two meshes per world (painted + glowing), so a
## whole world costs a couple of draw calls on the phone. Runs in the bake.
class_name Dress
extends RefCounted

const TYPE_COLORS := {
	"start": Color("#F4F1EA"), "fight": Color("#E8473A"), "star": Color("#3E7FE0"), "lucky": Color("#3DBA5A"),
	"shop": Color("#8E54D8"), "minigame": Color("#F39A1E"), "event": Color("#1FB8B0"), "boss": Color("#5A1E2E"),
}

var terrain: Terrain
var board: Dictionary
var st: SurfaceTool      # painted
var gl: SurfaceTool      # glowing
var rnd := RandomNumberGenerator.new()
var placed: Array = []   # [Vector2, radius] to keep props apart

func _init(t: Terrain) -> void:
	terrain = t
	board = t.board

func build_world(wi: int) -> Dictionary:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	gl = SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	rnd.seed = 1234 + wi * 77
	placed.clear()
	var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
	# reserve the path
	for sp in board.spaces:
		if sp.world == wi:
			placed.append([Vector2(sp.pos.x, sp.pos.z), 1.3])
	_path(wi)
	_spaces(wi)
	match wi:
		0: _bedroom(o)
		1: _castle(o)
		2: _pier(o)
		3: _bog(o)
		4: _forest(o)
	_scatter(wi, o)
	_bridge_out(wi)
	return {"paint": st.commit(), "glow": gl.commit()}

# ----------------------------------------------------------------- helpers

func ground(x: float, z: float) -> float:
	return terrain.height(x, z)

func free_at(p: Vector2, r: float) -> bool:
	for q in placed:
		if p.distance_to(q[0]) < r + float(q[1]):
			return false
	return true

func reserve(p: Vector3, r: float) -> void:
	placed.append([Vector2(p.x, p.z), r])

func gp(o: Vector3, x: float, z: float) -> Vector3:
	var p := o + Vector3(x, 0, z)
	p.y = ground(p.x, p.z)
	return p

# ----------------------------------------------------------------- modelled props
# Props come from assets/props/*.glb (tools/props/build_props.py) via PropLib. Each prop
# function tries its model first and keeps its old procedural shape as the fallback.
# Per-instance variety uses _h() (a hash of the spot), never rnd, so the layout that
# rnd drives stays exactly as it was; where an old shape drew from rnd, the model path
# draws the same number of values.

## Places a modelled prop; false if its GLB is missing (caller falls back).
func _model(name: String, p: Vector3, rot: float, s: Vector3, tint: Color = Color.WHITE, tint2: Color = Color.WHITE) -> bool:
	if not PropLib.has(name):
		return false
	PropLib.add(st, gl, name, Transform3D(Basis(Vector3.UP, rot) * Basis.from_scale(s), p), tint, tint2)
	return true

## Stable per-spot random number in [0, 1).
func _h(p: Vector3, k: int) -> float:
	return Art.hash2(p.x * 1.37 + k * 3.1, p.z * 0.91 - k * 1.7)

## Mild per-instance size jitter around s.
func _jit(p: Vector3, s: float) -> Vector3:
	return Vector3(s * (0.94 + 0.12 * _h(p, 7)), s * (0.95 + 0.1 * _h(p, 8)), s * (0.94 + 0.12 * _h(p, 9)))

## Tint that turns a model's reference colour into col.
static func _ratio(col: Color, ref: Color) -> Color:
	return Color(col.r / maxf(ref.r, 0.01), col.g / maxf(ref.g, 0.01), col.b / maxf(ref.b, 0.01))

# ----------------------------------------------------------------- path

func _path(wi: int) -> void:
	for sp in board.spaces:
		if sp.world != wi:
			continue
		for n in sp.next:
			var sn: Dictionary = board.spaces[n]
			if sn.world != wi:
				continue
			var pts := BoardData.edge_points(board, sp.id, n, 40)
			var wet: bool = sp.pos.y < -0.3 or sn.pos.y < -0.3
			var lilies: bool = _seg_lock(sp.seg) == "lilies" or _seg_lock(sn.seg) == "lilies"
			if lilies:
				continue # the lily pads are a moving part (board_world.gd)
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
				Art.add_ball(st, p + Vector3(0, 0.05, 0), Vector3(0.22, 0.08, 0.22), Color("#FFF8E8"), 8, 3)
			if wet:
				_boardwalk(pts)

func _seg_lock(seg_id: String) -> String:
	for s in board.segs:
		if s.id == seg_id:
			return s.lock
	return ""

func _boardwalk(pts: PackedVector3Array) -> void:
	var wood := Color("#A87A4C")
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		var mid := (a + b) * 0.5
		var dir := (b - a)
		dir.y = 0
		if dir.length() < 0.001:
			continue
		dir = dir.normalized()
		var basis := Basis(dir.cross(Vector3.UP).normalized(), Vector3.UP, dir).orthonormalized()
		var shade := 0.9 + 0.1 * float(k % 3)
		Art.add_bevel_box(st, mid - Vector3(0, 0.12, 0), Vector3(1.9, 0.12, 0.34), 0.03, wood * shade, Color(0, 0, 0, 0), basis.rotated(Vector3.UP, 0) * Basis(Vector3.RIGHT, 0))
		if k % 6 == 0:
			for sx in [-0.9, 0.9]:
				var post: Vector3 = mid + basis.x * sx
				Art.add_prism(st, Vector3(post.x, Terrain.WATER - 1.2, post.z), 0.11, 0.1, mid.y - Terrain.WATER + 1.5, 6, Color("#7A5534"))

func _spaces(wi: int) -> void:
	for sp in board.spaces:
		if sp.world != wi:
			continue
		if _seg_lock(sp.seg) == "lilies":
			continue
		disc(st, gl, sp.pos, sp.type)
		if sp.pos.y < -0.3:
			# stilts under boardwalk spaces
			for a in 4:
				var ang := TAU * a / 4.0 + 0.4
				Art.add_prism(st, Vector3(sp.pos.x + cos(ang) * 0.7, Terrain.WATER - 1.2, sp.pos.z + sin(ang) * 0.7), 0.1, 0.09, sp.pos.y - Terrain.WATER + 1.1, 6, Color("#6E4C30"))

## A board space: a chunky disc with a printed icon. Used by the bake and at runtime.
static func disc(s: SurfaceTool, g: SurfaceTool, p: Vector3, type: String) -> void:
	var col: Color = TYPE_COLORS.get(type, Color.WHITE)
	var big := type == "boss"
	var r := 1.05 if big else 0.8
	Art.add_prism(s, p + Vector3(0, -0.28, 0), r + 0.06, r + 0.02, 0.3, 20, Color("#F6EEDC"), Color("#FFF8EA"))
	Art.add_prism(s, p + Vector3(0, 0.0, 0), r - 0.1, r - 0.12, 0.06, 20, col.darkened(0.1), col)
	var top := p + Vector3(0, 0.07, 0)
	match type:
		"star":
			Art.add_star(s, top, 0.46, 0.2, 0.1, Color("#FFD23A"))
		"fight":
			for sgn in [-1.0, 1.0]:
				var b := Basis(Vector3.UP, sgn * 0.75)
				Art.add_bevel_box(s, top + Vector3(0, 0.04, 0), Vector3(0.1, 0.06, 0.9), 0.02, Color("#EDEFF5"), Color(0, 0, 0, 0), b)
				Art.add_bevel_box(s, top + b * Vector3(0, 0.06, 0.28), Vector3(0.34, 0.08, 0.08), 0.02, Color("#8A5A30"), Color(0, 0, 0, 0), b)
		"lucky":
			for k in 4:
				var a := TAU * k / 4.0 + PI / 4
				Art.add_ball(s, top + Vector3(cos(a) * 0.17, 0.03, sin(a) * 0.17), Vector3(0.17, 0.05, 0.17), Color("#E8FFD8"), 8, 3)
		"shop":
			Art.add_prism(s, top, 0.32, 0.32, 0.08, 14, Color("#FFC93A"), Color("#FFE27A"))
			Art.add_star(s, top + Vector3(0, 0.08, 0), 0.2, 0.09, 0.05, Color("#FFF2B0"))
		"minigame":
			Art.add_bevel_box(s, top + Vector3(0, 0.2, 0), Vector3(0.4, 0.4, 0.4), 0.07, Color("#FFFFFF"), Color(0, 0, 0, 0), Basis(Vector3.UP, 0.6))
			for k in 3:
				Art.add_ball(s, top + Basis(Vector3.UP, 0.6) * Vector3(-0.1 + 0.1 * k, 0.405, -0.1 + 0.1 * k), Vector3(0.045, 0.02, 0.045), Color("#E8473A"), 6, 2)
		"event":
			Art.add_ball(g, top + Vector3(0, 0.22, 0), Vector3(0.24, 0.32, 0.24), Color("#7FFFF4"), 4, 2)
		"boss":
			for k in 10:
				var a := TAU * k / 10.0
				var bp := p + Vector3(cos(a) * (r - 0.02), 0.06, sin(a) * (r - 0.02))
				Art.add_prism(s, bp, 0.13, 0.0, 0.32, 4, Color("#FFC93A"))
		"start":
			for k in 8:
				var a := TAU * k / 8.0
				Art.add_ball(s, top + Vector3(cos(a) * 0.38, 0.0, sin(a) * 0.38), Vector3(0.12, 0.04, 0.12), Color("#FFC93A") if k % 2 == 0 else Color("#E8473A"), 6, 2)

# ----------------------------------------------------------------- props

func tree(p: Vector3, s: float, leaf: Color) -> void:
	if _model("tree_oak", p, _h(p, 1) * TAU, _jit(p, s), _ratio(leaf, Color("#5FA640"))):
		return
	Art.add_prism(st, p, 0.22 * s, 0.14 * s, 1.3 * s, 6, Color("#7A5232"))
	Art.add_ball(st, p + Vector3(0, 1.6 * s, 0), Vector3(1.0, 0.85, 1.0) * s, leaf, 7, 4)
	Art.add_ball(st, p + Vector3(0.35 * s, 2.2 * s, 0.1 * s), Vector3(0.65, 0.55, 0.65) * s, leaf.lightened(0.1), 7, 4)

func pine(p: Vector3, s: float, leaf: Color) -> void:
	if _model("tree_pine", p, _h(p, 1) * TAU, _jit(p, s), _ratio(leaf, Color("#3E7A3E"))):
		return
	Art.add_prism(st, p, 0.18 * s, 0.12 * s, 0.6 * s, 6, Color("#6A4428"))
	for k in 3:
		Art.add_prism(st, p + Vector3(0, (0.5 + 0.7 * k) * s, 0), (1.0 - 0.25 * k) * s, 0.0, 1.2 * s, 7, leaf.darkened(0.05 * k), Color(0, 0, 0, 0), k * 0.4)

func palm(p: Vector3, s: float) -> void:
	var lean := Vector3(rnd.randf_range(-0.3, 0.3), 0, rnd.randf_range(-0.3, 0.3))
	if _model("palm_a" if lean.length() > 0.22 else "palm_b", p, atan2(-lean.z, lean.x), _jit(p, s)):
		return
	var q := p
	for k in 5:
		var nq := q + (Vector3.UP * 0.55 + lean * 0.12 * k) * s
		Art.add_prism(st, q, 0.16 * s * (1.0 - 0.08 * k), 0.14 * s * (1.0 - 0.08 * k), (nq - q).length(), 6, Color("#9C7448").lightened(0.04 * (k % 2)))
		q = nq
	for k in 7:
		var a := TAU * k / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		var tip := q + d * 1.5 * s + Vector3(0, -0.6 * s, 0)
		var side := d.cross(Vector3.UP) * 0.28 * s
		Art.tri(st, q, q + d * 0.8 * s + side + Vector3(0, 0.15 * s, 0), tip, Color("#4FA34A"))
		Art.tri(st, q, tip, q + d * 0.8 * s - side + Vector3(0, 0.15 * s, 0), Color("#3E8E3C"))
	Art.add_ball(st, q, Vector3(0.18, 0.18, 0.18) * s, Color("#6B4A2A"), 6, 3)

func cypress(p: Vector3, s: float) -> void:
	if _model("cypress", p, _h(p, 1) * TAU, _jit(p, s)):
		return
	Art.add_prism(st, p, 0.35 * s, 0.18 * s, 1.0 * s, 7, Color("#5A4632"))
	Art.add_ball(st, p + Vector3(0, 2.0 * s, 0), Vector3(0.75, 1.6, 0.75) * s, Color("#3C5E34"), 7, 5)
	Art.add_ball(st, p + Vector3(0.1, 3.3 * s, 0), Vector3(0.5, 0.9, 0.5) * s, Color("#476B3A"), 7, 4)
	# hanging moss
	for k in 3:
		var a := TAU * k / 3.0
		var m := p + Vector3(cos(a) * 0.6 * s, 1.6 * s, sin(a) * 0.6 * s)
		Art.add_prism(st, m, 0.12 * s, 0.0, -0.7 * s, 4, Color("#8FA868"))

func twisted(p: Vector3, s: float) -> void:
	var q := p
	var bend := Vector3(rnd.randf_range(-1, 1), 0, rnd.randf_range(-1, 1)).normalized() * 0.25
	if PropLib.has("tree_twisted"):
		for k in 3:
			rnd.randf() # the old branches drew three values
		_model("tree_twisted", p, atan2(-bend.z, bend.x), _jit(p, s))
		return
	for k in 4:
		var nq := q + (Vector3.UP * 0.7 + bend * (1.0 if k % 2 == 0 else -0.6)) * s
		Art.add_prism(st, q, 0.28 * s * (1.0 - 0.18 * k), 0.24 * s * (1.0 - 0.18 * k), (nq - q).length(), 5, Color("#3A2E3E"))
		q = nq
	for k in 3:
		var a := TAU * k / 3.0 + rnd.randf()
		var tip := q + Vector3(cos(a) * 0.9, 0.3, sin(a) * 0.9) * s
		Art.add_prism(st, q, 0.09 * s, 0.02 * s, 0.9 * s, 4, Color("#3A2E3E"), Color(0, 0, 0, 0), 0.0, Basis.looking_at(tip - q, Vector3.FORWARD).rotated(Vector3.RIGHT, 0) * Basis(Vector3.RIGHT, -PI / 2))
	Art.add_ball(st, q + Vector3(0, 0.4 * s, 0), Vector3(0.9, 0.6, 0.9) * s, Color("#4A3A5E"), 6, 3)

func rock(p: Vector3, s: float, col: Color) -> void:
	if _model("rock_a" if _h(p, 2) < 0.5 else "rock_b", p, _h(p, 1) * TAU, _jit(p, s), _ratio(col, Color("#9A96A0"))):
		return
	Art.add_ball(st, p + Vector3(0, 0.15 * s, 0), Vector3(0.7, 0.45, 0.6) * s, col, 6, 3)

func bush(p: Vector3, s: float, col: Color) -> void:
	if _model("bush", p, _h(p, 1) * TAU, _jit(p, s), _ratio(col, Color("#4E9A3E"))):
		return
	Art.add_ball(st, p + Vector3(0, 0.25 * s, 0), Vector3(0.6, 0.45, 0.6) * s, col, 6, 3)
	Art.add_ball(st, p + Vector3(0.35 * s, 0.2 * s, 0.1 * s), Vector3(0.4, 0.35, 0.4) * s, col.lightened(0.08), 6, 3)

func flowers(p: Vector3, cols: Array) -> void:
	if PropLib.has("flowers"):
		var a := 0.0
		for k in 10:
			a += rnd.randf_range(-0.5, 0.5) # the old stems drew ten values
		_model("flowers", p, (a + _h(p, 1)) * TAU, Vector3.ONE * (0.9 + 0.2 * _h(p, 3)))
		return
	for k in 5:
		var q := p + Vector3(rnd.randf_range(-0.5, 0.5), 0, rnd.randf_range(-0.5, 0.5))
		q.y = ground(q.x, q.z)
		Art.add_prism(st, q, 0.02, 0.02, 0.25, 3, Color("#4E8A3A"))
		Art.add_ball(st, q + Vector3(0, 0.28, 0), Vector3(0.09, 0.06, 0.09), cols[k % cols.size()], 5, 2)

func grass(p: Vector3, col: Color, kind: String = "grass") -> void:
	if PropLib.has(kind):
		var a := 0.0
		for k in 15:
			a += rnd.randf() # the old blades drew fifteen values
		_model(kind, p, a * TAU, Vector3.ONE * (0.85 + 0.3 * _h(p, 3)), _ratio(col, Color("#6AAE48")))
		return
	for k in 5:
		var a := rnd.randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * 0.15
		var tip := q + Vector3(cos(a) * 0.12, 0.35 + rnd.randf() * 0.15, sin(a) * 0.12)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.05
		Art.tri(st, q - side, q + side, tip, col.darkened(rnd.randf() * 0.15))

func mushroom(p: Vector3, s: float, cap: Color, glow: bool) -> void:
	if glow and _model("mushroom_glow", p, _h(p, 1) * TAU, _jit(p, s), cap):
		return
	if not glow and _model("mushroom", p, _h(p, 1) * TAU, _jit(p, s)):
		return
	Art.add_prism(st, p, 0.1 * s, 0.08 * s, 0.4 * s, 6, Color("#F2E8D8"))
	if glow:
		Art.add_ball(gl, p + Vector3(0, 0.45 * s, 0), Vector3(0.32, 0.18, 0.32) * s, cap, 7, 3)
	else:
		Art.add_ball(st, p + Vector3(0, 0.45 * s, 0), Vector3(0.32, 0.18, 0.32) * s, cap, 7, 3)
		Art.add_ball(st, p + Vector3(0.12 * s, 0.6 * s, 0.05 * s), Vector3(0.05, 0.02, 0.05) * s, Color.WHITE, 4, 2)

func crystal(p: Vector3, s: float, col: Color) -> void:
	if _model("crystal", p, _h(p, 1) * TAU, _jit(p, s), col.lightened(0.2)):
		return
	for k in 3:
		var a := TAU * k / 3.0
		var b := Basis(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP), 0.3)
		Art.add_prism(gl, p + Vector3(cos(a) * 0.15, 0, sin(a) * 0.15) * s, 0.14 * s, 0.0, (0.9 + 0.3 * k) * s, 5, col.lightened(0.1 * k), Color(0, 0, 0, 0), 0.0, b)

func pumpkin(p: Vector3, s: float) -> void:
	# two in three are jack-o-lanterns (glowing face toward the camera), the rest plain
	if _model("jack" if _h(p, 2) > 0.33 else "pumpkin", p, (_h(p, 1) - 0.5) * 0.9, _jit(p, s)):
		return
	for k in 6:
		var a := TAU * k / 6.0
		Art.add_ball(st, p + Vector3(cos(a) * 0.14, 0.28, sin(a) * 0.14) * s, Vector3(0.22, 0.26, 0.22) * s, Color("#E8781E").darkened(0.05 * (k % 2)), 6, 4)
	Art.add_prism(st, p + Vector3(0, 0.5 * s, 0), 0.05 * s, 0.04 * s, 0.18 * s, 5, Color("#4E6A2A"))
	# glowing face
	Art.add_ball(gl, p + Vector3(0, 0.32 * s, 0.33 * s), Vector3(0.14, 0.05, 0.03) * s, Color("#FFD24A"), 5, 2)
	for sx in [-0.1, 0.1]:
		Art.add_prism(gl, p + Vector3(sx * s, 0.42 * s, 0.33 * s), 0.05 * s, 0.0, 0.08 * s, 3, Color("#FFD24A"), Color(0, 0, 0, 0), 0.0, Basis(Vector3.RIGHT, PI / 2))

func block(p: Vector3, s: float, col: Color, rot: float) -> void:
	var nm: String = ["block_a", "block_b", "block_c"][int(_h(p, 2) * 3.0) % 3]
	if PropLib.has(nm):
		var pal := [Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E"), Color("#3DBA5A"), Color("#8E54D8")]
		var c2: Color = pal[int(_h(p, 3) * 5.0) % 5]
		if c2.is_equal_approx(col):
			c2 = pal[(pal.find(c2) + 2) % 5]
		_model(nm, p, rot, Vector3.ONE * s, col, c2)
		return
	var b := Basis(Vector3.UP, rot)
	Art.add_bevel_box(st, p + Vector3(0, 0.5 * s, 0), Vector3.ONE * s, 0.1 * s, col, Color(0, 0, 0, 0), b)
	# raised panel on top and front, like a letter block
	Art.add_bevel_box(st, p + Vector3(0, s + 0.02, 0), Vector3(0.6, 0.06, 0.6) * s, 0.02, col.lightened(0.3), Color(0, 0, 0, 0), b)
	Art.add_bevel_box(st, p + b * Vector3(0, 0.5 * s, 0.5 * s + 0.02), Vector3(0.55, 0.55, 0.06) * s, 0.02, Color("#FFF6E0"), Color(0, 0, 0, 0), b)

func crayon(p: Vector3, s: float, col: Color, rot: float) -> void:
	if PropLib.has("crayon"):
		# the model lies along +Z centred on its length; the old crayon started at p
		var cb := Basis(Vector3.UP, rot)
		_model("crayon", p + cb * Vector3(0, 0, 0.875 * s), rot, Vector3.ONE * s, col, col.lightened(0.6))
		return
	var b := Basis(Vector3.UP, rot) * Basis(Vector3.RIGHT, PI / 2)
	Art.add_prism(st, p + Vector3(0, 0.15 * s, 0), 0.15 * s, 0.15 * s, 1.4 * s, 6, col, Color(0, 0, 0, 0), 0.0, b)
	Art.add_prism(st, p + Vector3(0, 0.15 * s, 0) + b * Vector3(0, 1.4 * s, 0), 0.15 * s, 0.0, 0.35 * s, 6, col.lightened(0.15), Color(0, 0, 0, 0), 0.0, b)

## style: toy (bedroom), hut (beach hut), cottage, boat (boathouse).
func house(p: Vector3, s: float, wall: Color, roof: Color, rot: float, style: String = "toy") -> void:
	var nm: String = {"toy": "house_toy", "hut": "beach_hut", "cottage": "cottage", "boat": "boathouse"}.get(style, "house_toy")
	if _model(nm, p, rot, Vector3.ONE * s, wall, roof):
		return
	var b := Basis(Vector3.UP, rot)
	Art.add_bevel_box(st, p + Vector3(0, 0.6 * s, 0), Vector3(1.6, 1.2, 1.3) * s, 0.06, wall, Color(0, 0, 0, 0), b)
	for sgn in [-1.0, 1.0]:
		var rb := b * Basis(Vector3.RIGHT, sgn * 0.62)
		Art.add_bevel_box(st, p + b * Vector3(0, 1.45 * s, sgn * 0.36 * s), Vector3(1.85, 0.12, 1.0) * s, 0.03, roof, Color(0, 0, 0, 0), rb)
	Art.add_bevel_box(st, p + b * Vector3(0, 0.4 * s, 0.66 * s), Vector3(0.36, 0.7, 0.06) * s, 0.02, Color("#6A4428"), Color(0, 0, 0, 0), b)
	Art.add_bevel_box(gl, p + b * Vector3(0.45 * s, 0.75 * s, 0.66 * s), Vector3(0.28, 0.28, 0.04) * s, 0.02, Color("#FFD27A"), Color(0, 0, 0, 0), b)

func tower(p: Vector3, r: float, h: float, col: Color, roof: Color) -> void:
	# two modelled towers (keep and corner); their apex is where board_world.gd plants the flag
	var keep := r > 1.0
	if PropLib.has("tower_keep" if keep else "tower_small"):
		var r0 := 1.25 if keep else 0.9
		var h0 := 5.6 if keep else 3.4
		_model("tower_keep" if keep else "tower_small", p, 0.0, Vector3(r / r0, h / h0, r / r0))
		return
	Art.add_prism(st, p, r, r * 0.95, h, 10, col)
	for k in 10:
		if k % 2 == 0:
			var a := TAU * (k + 0.5) / 10.0
			Art.add_bevel_box(st, p + Vector3(cos(a) * r * 0.92, h + 0.2, sin(a) * r * 0.92), Vector3(0.38, 0.4, 0.38) * (r / 1.2), 0.04, col.lightened(0.05), Color(0, 0, 0, 0), Basis(Vector3.UP, -a))
	if roof.a > 0:
		Art.add_prism(st, p + Vector3(0, h + 0.05, 0), r * 1.1, 0.0, r * 1.6, 10, roof)
	# windows
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		Art.add_bevel_box(gl, p + Vector3(cos(a) * r * 0.97, h * 0.62, sin(a) * r * 0.97), Vector3(0.12, 0.3, 0.2), 0.02, Color("#FFD27A"), Color(0, 0, 0, 0), Basis(Vector3.UP, -a))

# ----------------------------------------------------------------- worlds

func _bedroom(o: Vector3) -> void:
	var cols := [Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E"), Color("#3DBA5A"), Color("#8E54D8")]
	# block towers behind the climb
	var towers := [Vector2(-7, -6), Vector2(-1, -7.5), Vector2(6, -6.5), Vector2(14, -6)]
	for ti in towers.size():
		var tp: Vector2 = towers[ti]
		var base := gp(o, tp.x, tp.y)
		var hgt := 2 + (ti % 3)
		for k in hgt:
			block(base + Vector3(rnd.randf_range(-0.08, 0.08), 0.8 * k, 0), 0.8, cols[(ti + k) % 5], rnd.randf_range(-0.3, 0.3))
		reserve(base, 0.9)
	# a pile of crayons and a ball
	for k in 5:
		var p := gp(o, -13 + k * 0.45, -2 + (k % 2) * 0.4)
		crayon(p, 0.9, cols[k], 0.2 + 0.1 * k)
	reserve(gp(o, -12, -2), 1.6)
	var ball := gp(o, -15, -5.5)
	if not _model("ball", ball, 0.6, Vector3.ONE):
		Art.add_ball(st, ball + Vector3(0, 1.0, 0), Vector3(1.0, 1.0, 1.0), Color("#E8473A"), 10, 6)
		Art.add_prism(st, ball + Vector3(0, 0.98, 0), 1.03, 1.03, 0.06, 16, Color("#FFF6E0"))
	reserve(ball, 1.2)
	# ring stack toy
	var rs := gp(o, -9, -8)
	if not _model("ring_stack", rs, 0.0, Vector3.ONE):
		for k in 5:
			Art.add_prism(st, rs + Vector3(0, 0.32 * k, 0), 0.75 - 0.11 * k, 0.72 - 0.11 * k, 0.3, 14, cols[k])
		Art.add_prism(st, rs, 0.12, 0.12, 2.0, 8, Color("#C8A06A"))
		Art.add_ball(st, rs + Vector3(0, 2.0, 0), Vector3(0.22, 0.22, 0.22), Color("#F3C21E"), 8, 4)
	reserve(rs, 1.0)
	# toy-box house
	house(gp(o, 15, 6), 1.3, Color("#F6E2B8"), Color("#3E7FE0"), -0.6)
	reserve(gp(o, 15, 6), 1.8)

func _castle(o: Vector3) -> void:
	var keep := gp(o, 1, -0.5)
	tower(keep + Vector3(0, -0.4, 0), 1.25, 5.6, Color("#B4AEB8"), Color("#3E62C8"))
	reserve(keep, 1.6)
	for tp in [Vector2(-7, -7), Vector2(9, -7)]:
		var p := gp(o, tp.x, tp.y)
		tower(p, 0.9, 3.4, Color("#A8A2AE"), Color("#C8323A"))
		reserve(p, 1.2)
	# wall between back towers
	for k in 14:
		var x := -6.0 + k * 1.1
		var p := gp(o, x, -7.4)
		var wc := Color("#9A94A2").lightened(0.03 * (k % 2))
		# wall_a carries the merlon; every other pair is mirrored so the brick bond never repeats
		var flip := -1.0 if k % 4 >= 2 else 1.0
		if not _model("wall_a" if k % 2 == 0 else "wall_b", p, 0.0, Vector3(flip, 1, 1), _ratio(wc, Color("#9A94A2"))):
			Art.add_bevel_box(st, p + Vector3(0, 0.8, 0), Vector3(1.12, 1.6, 0.7), 0.05, wc)
			if k % 2 == 0:
				Art.add_bevel_box(st, p + Vector3(0, 1.8, 0), Vector3(0.5, 0.4, 0.7), 0.04, Color("#A49EAC"))
		reserve(p, 0.6)
	for k in 3:
		var p := gp(o, -11 + k * 1.2, -4.5)
		if not _model("hay_bale", p, k * 1.3, Vector3.ONE):
			Art.add_prism(st, p, 0.45, 0.45, 0.55, 10, Color("#E2C468"), Color("#F0D884"), 0.0, Basis(Vector3.RIGHT, PI / 2) if false else Basis())
		reserve(p, 0.5)
	# archery target
	var tg := gp(o, 13, 7)
	if not _model("target", tg, 0.0, Vector3.ONE):
		for k in 4:
			Art.add_prism(st, tg + Vector3(0, 0.9, -0.02 * k), 0.6 - 0.14 * k, 0.6 - 0.14 * k, 0.08, 16, [Color.WHITE, Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E")][k], Color(0, 0, 0, 0), 0.0, Basis(Vector3.RIGHT, PI / 2))
	reserve(tg, 0.8)

func _pier(o: Vector3) -> void:
	# lighthouse on the far point (beam turns at runtime)
	var lh := gp(o, 13.5, -6.5)
	if not _model("lighthouse", lh, 0.0, Vector3.ONE):
		for k in 5:
			Art.add_prism(st, lh + Vector3(0, 0.9 * k, 0), 0.9 - 0.06 * k, 0.84 - 0.06 * k, 0.9, 12, Color("#F4F1EA") if k % 2 == 0 else Color("#E8473A"))
		Art.add_prism(gl, lh + Vector3(0, 4.5, 0), 0.5, 0.5, 0.6, 10, Color("#FFF0A8"))
		Art.add_prism(st, lh + Vector3(0, 5.1, 0), 0.65, 0.0, 0.7, 10, Color("#3A3A48"))
	reserve(lh, 1.3)
	# huts and crates
	house(gp(o, -9, -6), 1.1, Color("#7EC4D8"), Color("#F4F1EA"), 0.3, "hut")
	house(gp(o, 6, -7), 1.2, Color("#F2C25A"), Color("#E8473A"), -0.2, "cottage")
	reserve(gp(o, -9, -6), 1.6)
	reserve(gp(o, 6, -7), 1.7)
	# boathouse over the locked shortcut
	var bh := gp(o, 0.6, -2.4)
	house(bh, 1.4, Color("#B07A48"), Color("#3E62C8"), 0.0, "boat")
	reserve(bh, 2.0)
	for k in 6:
		var p := gp(o, -12.5 + (k % 3) * 0.7, -4 + (k / 3) * 0.7)
		if _model("barrel" if k % 3 == 1 else "crate", p, 0.2 * k, Vector3.ONE):
			continue
		Art.add_bevel_box(st, p + Vector3(0, 0.3, 0), Vector3(0.6, 0.6, 0.6), 0.05, Color("#B88A56").darkened(0.05 * (k % 2)), Color(0, 0, 0, 0), Basis(Vector3.UP, 0.2 * k))
	reserve(gp(o, -11.8, -3.6), 1.4)
	# beach umbrellas
	for up in [Vector2(-2, 11), Vector2(9.5, 9)]:
		var p := gp(o, up.x, up.y)
		if p.y > Terrain.WATER + 0.1:
			if not _model("umbrella", p, _h(p, 1) * TAU, Vector3.ONE):
				Art.add_prism(st, p, 0.04, 0.04, 1.4, 5, Color("#EEE"))
				Art.add_prism(st, p + Vector3(0, 1.4, 0), 0.9, 0.0, 0.35, 8, Color("#E8473A"))
			reserve(p, 1.0)

func _bog(o: Vector3) -> void:
	# the shack on stilts by the pond
	var sh := gp(o, -6, -6)
	if not _model("bog_shack", sh, 0.2, Vector3.ONE, Color("#8A7A58"), Color("#5E7A3E")):
		for sx in [-0.7, 0.7]:
			for sz in [-0.6, 0.6]:
				Art.add_prism(st, sh + Vector3(sx, -1.0, sz), 0.09, 0.08, 1.6, 5, Color("#5A4632"))
		house(sh + Vector3(0, 0.5, 0), 1.2, Color("#8A7A58"), Color("#5E7A3E"), 0.2)
	reserve(sh, 2.0)
	var cauldron := gp(o, 8, -6.5)
	if not _model("cauldron", cauldron, 0.0, Vector3.ONE):
		Art.add_ball(st, cauldron + Vector3(0, 0.5, 0), Vector3(0.7, 0.55, 0.7), Color("#2A2A30"), 10, 5)
		Art.add_prism(gl, cauldron + Vector3(0, 0.82, 0), 0.6, 0.6, 0.05, 12, Color("#7CFF6A"))
	reserve(cauldron, 1.0)
	for k in 8:
		var p := gp(o, rnd.randf_range(-13, 14), rnd.randf_range(-9, -4))
		if p.y > Terrain.WATER + 0.2 and free_at(Vector2(p.x, p.z), 0.4):
			if PropLib.has("cattails"):
				var a := 0.0
				for r in 6:
					a += rnd.randf_range(-0.3, 0.3) + rnd.randf_range(-0.3, 0.3) + rnd.randf() # the old stalks drew 18 values
				_model("cattails", p, a * TAU, Vector3.ONE * (0.9 + 0.2 * _h(p, 2)))
			else:
				for r in 6:
					var q := p + Vector3(rnd.randf_range(-0.3, 0.3), 0, rnd.randf_range(-0.3, 0.3))
					Art.add_prism(st, q, 0.04, 0.02, 0.9 + rnd.randf() * 0.4, 4, Color("#7A8A4A"))
					Art.add_prism(st, q + Vector3(0, 0.8, 0), 0.06, 0.06, 0.22, 5, Color("#6A4A2A"))
			reserve(p, 0.5)

func _forest(o: Vector3) -> void:
	# the great glowing tree the firefly path loops around
	var gt := gp(o, 0.5, -1.0)
	var q := gt
	for k in 5:
		var nq := q + Vector3(0.15 * sin(k * 1.3), 0.9, 0.12 * cos(k))
		Art.add_prism(st, q, 1.0 - 0.13 * k, 0.88 - 0.13 * k, (nq - q).length(), 8, Color("#3E3046"))
		q = nq
	for k in 5:
		var a := TAU * k / 5.0
		var b := q + Vector3(cos(a) * 1.8, 0.7 + 0.3 * (k % 2), sin(a) * 1.8)
		Art.add_prism(st, q, 0.28, 0.12, (b - q).length(), 5, Color("#3E3046"), Color(0, 0, 0, 0), 0.0, _toward(b - q))
		Art.add_ball(st, b + Vector3(0, 0.3, 0), Vector3(1.1, 0.7, 1.1), Color("#4E3E66"), 7, 4)
		crystal(b + Vector3(0, 0.75, 0), 0.7, Color("#A88CFF"))
	# roots
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var e := gt + Vector3(cos(a) * 1.9, -0.2, sin(a) * 1.9)
		Art.add_prism(st, gt + Vector3(0, 0.4, 0), 0.32, 0.08, (e - gt).length() + 0.4, 5, Color("#3A2C40"), Color(0, 0, 0, 0), 0.0, _toward(e - gt - Vector3(0, 0.4, 0)))
	reserve(gt, 2.0)
	# the mountain top: dark spires round the final boss
	var top: Vector3 = board.spaces.filter(func(s): return s.final)[0].pos
	for k in 7:
		var a := TAU * k / 7.0 + 0.2
		var p := top + Vector3(cos(a) * 3.2, -1.0, sin(a) * 2.6)
		p.y = ground(p.x, p.z) - 0.2
		if a > 0.9 and a < 2.4:
			continue # leave the front open to the camera
		Art.add_prism(st, p, 0.6, 0.0, 2.2 + 0.8 * (k % 3), 5, Color("#2E2838"))
		crystal(p + Vector3(0, 0.3, 0), 0.5, Color("#FF5A8A"))
	# lanterns on posts along the glade
	for lp in [Vector2(-6, 8), Vector2(3, 10), Vector2(8, 7.5), Vector2(-9, 8)]:
		var p := gp(o, lp.x, lp.y)
		if not _model("lantern_post", p, _h(p, 1) * TAU, Vector3.ONE):
			Art.add_prism(st, p, 0.06, 0.05, 1.5, 5, Color("#2E2838"))
			Art.add_ball(gl, p + Vector3(0, 1.6, 0), Vector3(0.2, 0.25, 0.2), Color("#FFB84A"), 6, 3)
		reserve(p, 0.4)

func _toward(d: Vector3) -> Basis:
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)

# ----------------------------------------------------------------- scatter

func _scatter(wi: int, o: Vector3) -> void:
	var kinds: Array
	match wi:
		0: kinds = ["toytree", "toytree", "block", "marbles", "flowers"]
		1: kinds = ["tree", "tree", "pine", "bush", "rock", "flowers", "grass", "grass"]
		2: kinds = ["palm", "palm", "bush", "rock", "grass", "shell"]
		3: kinds = ["cypress", "cypress", "bush", "mushroom", "grass", "grass", "rock"]
		4: kinds = ["twisted", "twisted", "pine-dark", "mushroom-glow", "pumpkin", "crystal", "grass"]
	var leaf := Color("#5FA640")
	for k in 260:
		var x := o.x + rnd.randf_range(-16, 16)
		var z := rnd.randf_range(-12, 14)
		var y := ground(x, z)
		if y < Terrain.WATER + 0.25:
			continue
		var dp := terrain.path_dist(x, z)
		var kind: String = kinds[rnd.randi() % kinds.size()]
		var tall := kind in ["tree", "pine", "palm", "cypress", "twisted", "pine-dark", "toytree"]
		# tall things stay off the path and out of the camera's line (front of the path)
		if dp < (2.4 if tall else 1.4):
			continue
		if tall and z > _front_z(x) - 1.0:
			continue
		# skip steep spots
		if absf(ground(x + 0.4, z) - y) > 0.25 or absf(ground(x, z + 0.4) - y) > 0.25:
			continue
		var r := 1.0 if tall else 0.45
		if not free_at(Vector2(x, z), r):
			continue
		var p := Vector3(x, y, z)
		reserve(p, r)
		var s := rnd.randf_range(0.8, 1.2)
		match kind:
			"tree": tree(p, s, leaf.lerp(Color("#8CC24A"), rnd.randf() * 0.5))
			"pine": pine(p, s, Color("#3E7A3E"))
			"pine-dark": pine(p, s, Color("#2E3E44"))
			"palm": palm(p, s)
			"cypress": cypress(p, s)
			"twisted": twisted(p, s)
			"bush": bush(p, s * 0.8, Color("#4E9A3E") if wi != 3 else Color("#4E6E34"))
			"rock": rock(p, s * 0.8, Color("#9A96A0") if wi != 3 else Color("#6E6450"))
			"flowers": flowers(p, [Color("#FF6A8A"), Color("#FFD23A"), Color("#FFFFFF"), Color("#B48CFF")])
			"grass": grass(p, Color("#6AAE48") if wi < 3 else (Color("#5E7E3E") if wi == 3 else Color("#4E5E58")), "dune_grass" if wi == 2 else "grass")
			"shell":
				if not _model("shell" if _h(p, 2) < 0.6 else "starfish", p, _h(p, 1) * TAU, Vector3.ONE * (0.8 + 0.4 * _h(p, 3))):
					Art.add_ball(st, p + Vector3(0, 0.05, 0), Vector3(0.18, 0.08, 0.14), Color("#FFD8C8"), 6, 3)
			"mushroom": mushroom(p, s * 0.9, Color("#E8473A"), false)
			"mushroom-glow": mushroom(p, s * 0.9, Color("#7AE8FF") if rnd.randf() < 0.5 else Color("#C08CFF"), true)
			"pumpkin": pumpkin(p, s)
			"crystal": crystal(p, s * 0.8, Color("#8C6CFF"))
			"toytree":
				var tcol: Color = [Color("#3DBA5A"), Color("#F3C21E"), Color("#E8473A")][k % 3]
				if not _model("toy_tree", p, _h(p, 1) * TAU, _jit(p, s), tcol):
					Art.add_prism(st, p, 0.1 * s, 0.1 * s, 1.2 * s, 6, Color("#C8A06A"))
					Art.add_ball(st, p + Vector3(0, 1.5 * s, 0), Vector3(0.6, 0.6, 0.6) * s, tcol, 8, 5)
			"block": block(p, 0.6 * s, [Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E")][k % 3], rnd.randf() * TAU)
			"marbles":
				for m in 4:
					var mp := p + Vector3(rnd.randf_range(-0.4, 0.4), 0.1, rnd.randf_range(-0.4, 0.4))
					var mc := Color.from_hsv(rnd.randf(), 0.6, 0.95)
					if not _model("marble", mp - Vector3(0, 0.1, 0), _h(mp, 1) * TAU, Vector3.ONE, mc):
						Art.add_ball(st, mp, Vector3(0.1, 0.1, 0.1), mc, 6, 4)

## The front edge of the path at x (props in front of it would block the camera).
func _front_z(x: float) -> float:
	var best := -99.0
	for p in terrain.path_pts:
		if absf(p.x - x) < 2.5:
			best = maxf(best, p.z)
	return best if best > -99.0 else 99.0

# ----------------------------------------------------------------- bridges

func _bridge_out(wi: int) -> void:
	for sp in board.spaces:
		if sp.world != wi:
			continue
		for n in sp.next:
			if board.spaces[n].world == wi:
				continue
			var pts := BoardData.edge_points(board, sp.id, n, 40)
			# dots on the bridge
			var acc := 0.0
			for k in range(1, pts.size()):
				acc += pts[k].distance_to(pts[k - 1])
				if acc > 0.55 and pts[k].distance_to(sp.pos) > 1.0 and pts[k].distance_to(board.spaces[n].pos) > 1.0:
					acc = 0.0
					Art.add_ball(st, pts[k] + Vector3(0, 0.05, 0), Vector3(0.22, 0.08, 0.22), Color("#FFF8E8"), 8, 3)
			for k in pts.size() - 1:
				var a := pts[k]
				var b := pts[k + 1]
				var mid := (a + b) * 0.5
				if ground(mid.x, mid.z) > mid.y - 0.05:
					continue
				var dir := (b - a).normalized()
				var flat := Vector3(dir.x, 0, dir.z).normalized()
				var basis := Basis(flat.cross(Vector3.UP).normalized(), Vector3.UP, flat)
				Art.add_bevel_box(st, mid - Vector3(0, 0.1, 0), Vector3(1.7, 0.1, 0.32), 0.03, Color("#B88A56") * (0.92 + 0.08 * (k % 2)), Color(0, 0, 0, 0), basis)
				if k % 5 == 0:
					for sx in [-0.85, 0.85]:
						var post: Vector3 = mid + basis.x * sx
						Art.add_prism(st, post - Vector3(0, 0.1, 0), 0.06, 0.05, 0.75, 5, Color("#7A5534"))
						Art.add_prism(st, Vector3(post.x, Terrain.WATER - 1.0, post.z), 0.1, 0.09, mid.y - Terrain.WATER + 0.9, 6, Color("#6E4C30"))
