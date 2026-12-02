# Bedroom Block Fortress: a kid's bedroom at lamp-light. Honey floorboards, a
# round rug as the fight ring, a fortress of wooden alphabet blocks, the bed, a
# bookshelf, crayons and marbles on the floor, moonlight through the window.
# Art pass (Nov 29): alphabet blocks with chipped paint and raised letters,
# stepped and toppled stacks; an angled desk lamp throwing a warm pool across
# the left of the floor, a lit patchwork bed and bear, a nightlight on the
# right; crayon scribbles, scuffs and dust on the boards, a fringed fibrous
# rug, and a toy race car and a spilled crayon box framing the front.
# Round 5: the saturated block wall behind both fighters is gone: dimmed,
# desaturated stepped stacks sit to the sides of the lane, one block castle
# (keep, pyramid roof, flag, round turret) stands off to the right as the
# focal build, and the floorboards get real gaps, nail heads, scratches,
# heel scuffs and worn patches.
# Round 6: the empty centre wall is dressed: a muted star-and-stripe kid
# wallpaper (painted in the paint mesh, no extra draw), a proper moulded
# skirting board, two framed crayon drawings (a house under a sun, a rainbow)
# and a low wooden toy chest against the wall behind the lane with a drum, a
# ring stacker and a ball on its lid, all dimmer and calmer than the fighters.
extends ArenaKit

const PAINT_SHADER := preload("res://shaders/arenas/bedroom_paint.gdshader")
const FLOOR_SHADER := preload("res://shaders/arenas/bedroom_floor.gdshader")
const GLOW_SHADER := preload("res://shaders/arenas/bedroom_glow.gdshader")
const PAL := [Color("#E8443A"), Color("#2F7DE1"), Color("#F5C431"), Color("#3CB25A"), Color("#FF8A2B"), Color("#9B59D0")]
# stroke glyphs on a 2 x 4 grid: [x0, y0, x1, y1] per stroke
const GLYPHS := {
	"A": [[0, 0, 1, 4], [1, 4, 2, 0], [0.5, 1.6, 1.5, 1.6]],
	"B": [[0, 0, 0, 4], [0, 4, 1.3, 4], [1.3, 4, 1.9, 3.4], [1.9, 3.4, 1.9, 2.6], [1.9, 2.6, 1.3, 2], [0, 2, 1.4, 2], [1.4, 2, 2, 1.4], [2, 1.4, 2, 0.6], [2, 0.6, 1.4, 0], [1.4, 0, 0, 0]],
	"C": [[2, 4, 0.6, 4], [0.6, 4, 0, 3.4], [0, 3.4, 0, 0.6], [0, 0.6, 0.6, 0], [0.6, 0, 2, 0]],
	"D": [[0, 0, 0, 4], [0, 4, 1.2, 4], [1.2, 4, 2, 3.2], [2, 3.2, 2, 0.8], [2, 0.8, 1.2, 0], [1.2, 0, 0, 0]],
	"E": [[0, 0, 0, 4], [0, 4, 2, 4], [0, 2, 1.5, 2], [0, 0, 2, 0]],
	"H": [[0, 0, 0, 4], [2, 0, 2, 4], [0, 2, 2, 2]],
	"L": [[0, 4, 0, 0], [0, 0, 2, 0]],
	"M": [[0, 0, 0, 4], [0, 4, 1, 2], [1, 2, 2, 4], [2, 4, 2, 0]],
	"O": [[0.6, 0, 1.4, 0], [1.4, 0, 2, 0.6], [2, 0.6, 2, 3.4], [2, 3.4, 1.4, 4], [1.4, 4, 0.6, 4], [0.6, 4, 0, 3.4], [0, 3.4, 0, 0.6], [0, 0.6, 0.6, 0]],
	"S": [[2, 4, 0.6, 4], [0.6, 4, 0, 3.4], [0, 3.4, 0, 2.6], [0, 2.6, 0.6, 2], [0.6, 2, 1.4, 2], [1.4, 2, 2, 1.4], [2, 1.4, 2, 0.6], [2, 0.6, 1.4, 0], [1.4, 0, 0, 0]],
	"T": [[0, 4, 2, 4], [1, 4, 1, 0]],
	"X": [[0, 0, 2, 4], [0, 4, 2, 0]],
	"Z": [[0, 4, 2, 4], [2, 4, 0, 0], [0, 0, 2, 0]],
	"1": [[1, 0, 1, 4], [1, 4, 0.4, 3.4], [0.4, 0, 1.6, 0]],
	"2": [[0, 3.4, 0.6, 4], [0.6, 4, 1.4, 4], [1.4, 4, 2, 3.4], [2, 3.4, 2, 2.6], [2, 2.6, 0, 0], [0, 0, 2, 0]],
	"3": [[0, 4, 1.4, 4], [1.4, 4, 2, 3.4], [2, 3.4, 2, 2.6], [2, 2.6, 1.4, 2], [0.6, 2, 1.4, 2], [1.4, 2, 2, 1.4], [2, 1.4, 2, 0.6], [2, 0.6, 1.4, 0], [1.4, 0, 0, 0]],
	"4": [[1.5, 0, 1.5, 4], [1.5, 4, 0, 1.2], [0, 1.2, 2, 1.2]],
	"7": [[0, 4, 2, 4], [2, 4, 0.7, 0]],
}
# letters and numbers alternate and there are no vowels, so no run of faces can spell a word
const ORDER := "C1D2H3L4M7T2X3Z4"

var _paint: SurfaceTool
var _marks: SurfaceTool
var _glow: SurfaceTool
var _wood: ShaderMaterial
var _wood_dim: ShaderMaterial
var _li := 0

func theme() -> Dictionary:
	return {
		"shafts": {"count": 6, "col": Color(0.6, 0.7, 1.0), "alpha": 0.1, "x": Vector2(1.0, 7.0), "z": Vector2(-7.0, -2.0), "w": Vector2(0.8, 1.6), "len": 12.0},
		"fog_amt": 0.55, "fog_begin": 12.0, "fog_end": 38.0,
		"grime_col": Color(0.32, 0.26, 0.22),
		"grime": 0.35,
		"stage": {"c": Vector3(-1.0, 0, -1.0), "r": Vector2(7.0, 16.0), "dark": 0.32, "tint": Color(1.0, 0.85, 0.8)},
		"contrast": 1.08,
		"indoor": true, "bg": Color(0.16, 0.13, 0.16),
		"amb": Color("#7A72A0"), "amb_e": 0.42,
		"sun": Color(1.0, 0.78, 0.52), "sun_e": 1.5, "sun_rot": Vector3(-32, -42, 0),
		"fill": Color("#7A8CFF"), "fill_e": 0.55, "fill_rot": Vector3(-30, 160, 0),
		"exposure": 1.0, "glow": 0.45, "glow_th": 1.0, "fog": Color(0.2, 0.17, 0.24), "fog_d": 0.022,
		"ground": {"dust": Color("#C8B090"), "wear": 0.55, "pattern": 1, "hill": 0.0, "c1": Color("#A8703F"), "c2": Color("#C68D57"), "c3": Color("#26140A"),
			"rug": 5.2, "rug_a": Color("#2E8FB8"), "rug_b": Color("#F3E2B8"), "glow_col": Color(1.0, 0.72, 0.4)},
		"motes": [{"amount": 40, "col": Color(1.0, 0.9, 0.7), "energy": 1.6, "size": 0.035, "box": Vector3(9, 2.5, 5), "pos": Vector3(-1, 2.6, -2), "turb_max": 0.05}],
	}

func dress() -> void:
	_paint = SurfaceTool.new()
	_paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	_marks = SurfaceTool.new()
	_marks.begin(Mesh.PRIMITIVE_TRIANGLES)
	_glow = SurfaceTool.new()
	_glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wood = mat(Color("#C89A62"), Color("#E6C08A"), 0, 4, 0.55)
	_wood_dim = mat(Color("#7E6248"), Color("#9A7C5E"), 0, 4, 0.6)
	var wall := mat(Color("#8FB7D9"), Color("#B9D6EE"), 0, 9, 0.9)
	var trim := mat(Color("#F2EEE6"), Color("#FFFFFF"), 0, 1, 0.6)
	# walls and baseboards
	box(Vector3(0, 6, -10.2), Vector3(40, 12, 0.4), wall, Vector3.ZERO, 0.05)
	_skirting()
	_wallpaper()
	for sx in [-1.0, 1.0]:
		box(Vector3(15.5 * sx, 6, -2), Vector3(0.4, 12, 18), wall, Vector3(0, -0.12 * sx, 0), 0.05)
	_window(Vector3(5.5, 5.2, -9.95))
	_string_lights()
	_poster(Vector3(-8.6, 4.4, -9.98), Vector2(1.8, 2.3), Color("#F5C431"), Color("#2F7DE1"))
	_poster(Vector3(-2.2, 4.9, -9.98), Vector2(1.4, 1.4), Color("#3CB25A"), Color("#E8443A"))
	_fortress()
	_drawing(Vector3(-0.9, 2.95, -9.97), Vector2(1.3, 1.0), 0)
	_drawing(Vector3(1.75, 3.15, -9.97), Vector2(0.95, 1.2), 1)
	_toy_chest(Vector3(0.35, 0, -9.3))
	_bed(Vector3(-9.3, 0, -6.6))
	_shelf(Vector3(10.6, 0, -8.6))
	_nightstand(Vector3(-6.05, 0, -5.6))
	_nightlight(Vector3(7.3, 0, -9.85))
	# floor toys
	var spots := [Vector3(-6.2, 0, 2.2), Vector3(-5.4, 0, 2.9), Vector3(6.6, 0, 2.6), Vector3(-7.4, 0, -1.5), Vector3(7.8, 0, -2.2)]
	for i in spots.size():
		_crayon(spots[i], PAL[i % PAL.size()], rng.randf() * TAU)
	for i in 9:
		var p := Vector3(rng.randf_range(-8.5, 8.5), 0.13, rng.randf_range(-3.5, 3.5))
		if abs(p.x) < 4.5 and p.z > -2.5:
			p.x = sign(p.x + 0.01) * rng.randf_range(4.8, 8.5)
		var c: Color = PAL[rng.randi() % PAL.size()]
		ball(p, 0.13, mat(c, c.lightened(0.4), 0, 0.3, 0.12), Vector3.ONE, 12)
	_toy_ball(Vector3(-8.2, 0, 0.8), 0.75)
	# a little stack that got knocked over beside the ring
	_ablock(Vector3(5.7, 0, -2.2), 0.9, PAL[0], Vector3(0, 0.3, 0))
	_ablock(Vector3(5.8, 0.9, -2.15), 0.78, PAL[2], Vector3(0, -0.45, 0))
	_ablock(Vector3(6.75, 0, -1.4), 0.78, PAL[1], Vector3(PI * 0.5, 0.5, 0))
	_ablock(Vector3(-4.3, 0, -3.1), 0.9, PAL[3], Vector3(0, 0.5, 0))
	# foreground framing, both well below the lane
	_race_car(Vector3(-2.55, 0, 3.35), 0.55)
	_crayon_box(Vector3(2.55, 0, 3.3), -0.35)
	_flush_blocks()
	_floor_marks()
	_rug()
	litter({"count": 22, "rect": Rect2(-10, -6.5, 20, 9.5), "kinds": ["brick"], "cols": [Color("#D8423A"), Color("#2F6FD0"), Color("#F2C230"), Color("#3AAE5A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2 or z > 2.6})
	litter({"count": 6, "rect": Rect2(-10, -5, 20, 8), "kinds": ["sock"], "cols": [Color("#E8E2D8"), Color("#7A9AD0"), Color("#D86A8A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2 or z > 2.6})
	_commit()

func _commit() -> void:
	var pm := MeshInstance3D.new()
	pm.mesh = _paint.commit()
	var m := ShaderMaterial.new()
	m.shader = PAINT_SHADER
	m.set_shader_parameter("noise_tex", noise_tex)
	pm.material_override = m
	pm.set_meta("keep", true)
	add_child(pm)
	var fm := MeshInstance3D.new()
	fm.mesh = _marks.commit()
	var f := ShaderMaterial.new()
	f.shader = FLOOR_SHADER
	f.set_shader_parameter("noise_tex", noise_tex)
	fm.material_override = f
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fm.set_meta("keep", true)
	add_child(fm)
	var gm := MeshInstance3D.new()
	gm.mesh = _glow.commit()
	var g := ShaderMaterial.new()
	g.shader = GLOW_SHADER
	g.set_shader_parameter("noise_tex", noise_tex)
	gm.material_override = g
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gm.set_meta("keep", true)
	add_child(gm)

# ---- painted geometry helpers ------------------------------------------------------

func _quad(st: SurfaceTool, q: Array, n: Vector3, col: Color, uv: Array, uv2 := Vector2.ZERO) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(uv[i])
		st.set_uv2(uv2)
		st.add_vertex(q[i])

## A thin raised slab: centre c on a surface, half-extent axes u and v, n = outward
## normal scaled by its thickness. Top face carries UV -1..1 for panel edges.
func _slab(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, n: Vector3, col: Color) -> void:
	var t := c + n
	var q := [t - u - v, t + u - v, t + u + v, t - u + v]
	var b := [c - u - v, c + u - v, c + u + v, c - u + v]
	var uvs := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	_quad(st, q, n.normalized(), col, uvs)
	for i in 4:
		var j := (i + 1) % 4
		var qi: Vector3 = q[i]
		var qj: Vector3 = q[j]
		var sn: Vector3 = ((qi + qj) * 0.5 - t).normalized()
		_quad(st, [b[i], b[j], q[j], q[i]], sn, col, [Vector2(0.97, 0.97), Vector2(0.97, 0.97), Vector2(0.97, 0.97), Vector2(0.97, 0.97)])

## A raised stroke letter on a face: c centre, fu right, fv up, fn out.
func _letter(ch: String, c: Vector3, fu: Vector3, fv: Vector3, fn: Vector3, h: float, col: Color) -> void:
	var unit := h / 4.0
	var sw := unit * 0.62
	var o := c - fu * unit - fv * unit * 2.0
	for sg in GLYPHS[ch]:
		var p0: Vector3 = o + fu * (float(sg[0]) * unit) + fv * (float(sg[1]) * unit)
		var p1: Vector3 = o + fu * (float(sg[2]) * unit) + fv * (float(sg[3]) * unit)
		var d := p1 - p0
		var ln := d.length()
		var du := d / ln
		var dv := fn.cross(du).normalized()
		_slab(_paint, (p0 + p1) * 0.5, du * (ln * 0.5 + sw * 0.45), dv * sw * 0.5, fn * h * 0.06, Color(col, 0.6))

## A wooden alphabet block: chamfered natural-wood body, painted panels with
## chipped edges on five faces, a raised letter or number on each. Blocks are
## queued and built together in _flush_blocks(), so a face pressed against a
## neighbour (or facing away from the camera) gets no letter, and every letter
## is turned to the block edge closest to upright, so none reads sideways.
var _bq: Array = []

func _ablock(at: Vector3, s: float, col: Color, rot := Vector3.ZERO, calm := 0.0) -> void:
	var b := Basis.from_euler(rot)
	# rest the lowest corner on the surface
	var lo := 0.0
	for k in 8:
		var cv := b * (Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1) * s * 0.5)
		lo = minf(lo, cv.y)
	_bq.append([at + Vector3(0, -lo, 0), s, col, rot, b, calm])

func _blocked(p: Vector3, self_i: int) -> bool:
	if p.y < 0.02:
		return true
	for j in _bq.size():
		if j == self_i:
			continue
		var q: Array = _bq[j]
		var l: Vector3 = (q[4] as Basis).inverse() * (p - (q[0] as Vector3))
		var h: float = float(q[1]) * 0.5
		if absf(l.x) < h and absf(l.y) < h and absf(l.z) < h:
			return true
	return false

## The block edge direction (of the four in the face plane) closest to want.
func _edge_toward(b: Basis, fn: Vector3, want: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var bd := -2.0
	for ax in [b.x, b.y, b.z]:
		var a: Vector3 = (ax as Vector3).normalized()
		if absf(a.dot(fn)) > 0.5:
			continue
		for sg in [1.0, -1.0]:
			var d: float = (a * sg).dot(want)
			if d > bd:
				bd = d
				best = a * sg
	return best

func _flush_blocks() -> void:
	var faces := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0)]
	var wood := Color("#C89A62")
	for i in _bq.size():
		var q: Array = _bq[i]
		var cen: Vector3 = q[0]
		var s: float = q[1]
		var col: Color = q[2]
		var b: Basis = q[4]
		var calm: float = q[5]
		box(cen, Vector3(s, s, s), _wood_dim if calm > 0.3 else _wood, q[3], s * 0.1)
		var ci := PAL.find(col)
		for k in 6:
			var fn: Vector3 = (b * faces[k]).normalized()
			if fn.y < -0.5:
				continue
			var fc: Vector3 = cen + fn * s * 0.5
			if _blocked(fc + fn * s * 0.12, i):
				continue
			var pc: Color = PAL[(ci + k * 2 + 6) % PAL.size()] if k != 0 else col
			if calm > 0.0:
				# round 5: background blocks lose saturation and value, so the
				# toys in the lane stay the brightest, most colourful things
				pc = Color.from_hsv(pc.h, pc.s * (1.0 - calm * 0.75), pc.v * (1.0 - calm * 0.5)).lerp(wood.darkened(0.3), calm * 0.25)
			# letters upright on the sides, top letters read from the camera
			var want := Vector3.UP if fn.y < 0.7 else Vector3(0, 0, -1)
			var fv := _edge_toward(b, fn, want)
			var fu := fv.cross(fn)
			_slab(_paint, fc, fu * s * 0.38, fv * s * 0.38, fn * s * 0.012, Color(pc, 1.0))
			# faces turned away from the camera keep their paint but no letter
			if fn.z < -0.3:
				continue
			var lc := Color("#C8301E") if pc.get_luminance() > 0.6 else Color("#FFF4DC")
			if calm > 0.0:
				lc = lc.lerp(pc, calm * 0.75)
			_letter(ORDER[_li % ORDER.length()], fc + fn * s * 0.012, fu, fv, fn, s * 0.56, lc)
			_li += 1
	_bq.clear()

## Round 5: the wall of saturated blocks right behind both fighters is gone.
## Behind the lane sit low stepped stacks in dimmed, desaturated paint that
## step down toward the middle (open wall between the fighters), and one focal
## build stands off to the right under the window: a block castle keep with a
## red pyramid roof and flag, and a round turret with a cone roof.
func _fortress() -> void:
	var s := 0.9
	var c := Vector3(7.1, 0, -7.7)
	var ry := -0.28
	var b := Basis(Vector3.UP, ry)
	# keep: two 3 x 2 courses, then a 2 x 2 tower two blocks taller
	for lvl in 4:
		for ix in [-1, 0, 1]:
			if lvl >= 2 and ix == -1:
				continue
			for iz in [0, -1]:
				var ci: int = (lvl * 3 + ix * 2 + iz + 7) % PAL.size()
				_ablock(c + b * Vector3(ix * s, lvl * s, iz * s), s * 0.98, PAL[ci], Vector3(0, ry + rng.randf_range(-0.05, 0.05), 0), 0.2)
	# pyramid roof and flag on the tower
	var roofm := mat(Color("#B83A32"), Color("#E8645A"), 3.6, 4.8, 0.45)
	var tc := c + b * Vector3(0.5 * s, 4.0 * s, -0.5 * s)
	cyl(tc + Vector3(0, 0.55, 0), 0.0, s * 1.42, 1.1, roofm, 4, Vector3(0, ry + PI * 0.25, 0))
	_flag(tc + Vector3(0, 1.0, 0), PAL[2])
	# round turret: the long cylinder block stood on end, a cone roof on top
	var cylm := mat(Color("#2A5E9E"), Color("#4A84C2"), 1.8, 3.4, 0.45)
	var tp := c + b * Vector3(-1.0 * s, 2.0 * s, -0.5 * s)
	cyl(tp + Vector3(0, 0.7, 0), 0.36, 0.36, 1.4, cylm, 20)
	cyl(tp + Vector3(0, 1.42, 0), 0.4, 0.4, 0.04, _wood, 20)
	cyl(tp + Vector3(0, 1.8, 0), 0.0, 0.48, 0.75, roofm, 16)
	# stepped stacks behind the lane, dimmed and kept out from behind the
	# fighters: 3-2-1 down toward the middle on the left, one step up to the
	# castle on the right (castle: 2 high, turret, then the 4-high tower)
	var bs := 0.8
	for st in [[-6.3, -7.8, 3], [-5.45, -7.6, 2], [-4.6, -7.85, 1], [-6.35, -8.7, 2], [5.55, -7.5, 1]]:
		var sx: float = st[0]
		var sz: float = st[1]
		var n: int = st[2]
		for lvl in n:
			_ablock(Vector3(sx + rng.randf_range(-0.05, 0.05), lvl * bs, sz), bs * 0.98, PAL[rng.randi() % PAL.size()], Vector3(0, rng.randf_range(-0.22, 0.22), 0), 0.62)
	# a couple that toppled, low in the middle (round 6: a step nearer, so
	# they sit below the toy chest's front instead of hiding it)
	_ablock(Vector3(-0.5, 0, -6.1), bs, PAL[1], Vector3(PI * 0.5, 0.6, 0), 0.6)
	_ablock(Vector3(1.6, 0, -6.4), bs * 0.9, PAL[4], Vector3(0, 0.5, 0), 0.6)
	_ablock(Vector3(0.8, 0, -5.3), bs, PAL[5], Vector3(0.0, -0.4, -0.62), 0.45)

func _flag(at: Vector3, col: Color) -> Node3D:
	cyl(at + Vector3(0, 0.9, 0), 0.04, 0.05, 1.8, mat(Color("#E7E1D6")), 8)
	var f := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(0.9, 0.6, 0.04)
	pr.left_to_right = 0.0
	f.mesh = pr
	f.material_override = mat(col, col.lightened(0.2), 0, 8, 0.6)
	f.position = at + Vector3(0.45, 1.5, 0)
	f.rotation = Vector3(0, 0, -PI * 0.5)
	add_child(f)
	sway(f, 1, 0.25, 2.2)
	return f

## Round 6: muted kid wallpaper over the back wall: soft dusty-blue stripes
## with small pale stars, drawn by the paint shader (kind 0.15) on one quad
## just off the wall, so it costs no draw. UV = wall metres.
func _wallpaper() -> void:
	var z := -9.99
	var q := [Vector3(-15.3, 0.0, z), Vector3(15.3, 0.0, z), Vector3(15.3, 12.0, z), Vector3(-15.3, 12.0, z)]
	_quad(_paint, q, Vector3(0, 0, 1), Color(0.35, 0.36, 0.4, 0.15), [Vector2(-15.3, 0.0), Vector2(15.3, 0.0), Vector2(15.3, 12.0), Vector2(-15.3, 12.0)])

## Round 6: a moulded skirting board (was a plain white bar): a tall painted
## board with a rounded top bead, a step and a small quarter-round shoe at the
## floor, in a soft warm off-white that sits darker than the lit toys.
func _skirting() -> void:
	var paint := mat(Color("#B9B1A2"), Color("#D2CABA"), 0.0, 0.6, 0.55)
	var shade := mat(Color("#8E877A"), Color("#A49C8E"), 0.0, 0.2, 0.6)
	box(Vector3(0, 0.27, -9.93), Vector3(40, 0.54, 0.14), paint, Vector3.ZERO, 0.015)
	box(Vector3(0, 0.5, -9.84), Vector3(40, 0.06, 0.06), shade, Vector3.ZERO, 0.01, false)
	cyl(Vector3(0, 0.56, -9.86), 0.035, 0.035, 40.0, paint, 8, Vector3(0, 0, PI * 0.5), false)
	cyl(Vector3(0, 0.03, -9.83), 0.045, 0.045, 40.0, shade, 6, Vector3(0, 0, PI * 0.5), false)

## Round 6: a framed crayon drawing on the wall: a pale wood frame with a
## cream mat in the kit mesh (no draw), the paper and its drawing in the paint
## mesh (kind 0.05, picture id in UV2.x). Muted, so it stays background.
func _drawing(at: Vector3, size: Vector2, pic: int) -> void:
	var frame := mat(Color("#8A6E50"), Color("#A88A66"), at.y - 0.6, at.y + 0.6, 0.55)
	var fw := 0.07
	var hx := size.x * 0.5 + 0.09
	var hy := size.y * 0.5 + 0.09
	for sy in [-1.0, 1.0]:
		box(at + Vector3(0, sy * hy, 0.03), Vector3(hx * 2.0 + fw, fw, 0.06), frame, Vector3.ZERO, 0.012, false)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * hx, 0, 0.03), Vector3(fw, hy * 2.0 + fw, 0.06), frame, Vector3.ZERO, 0.012, false)
	box(at + Vector3(0, 0, 0.005), Vector3(hx * 2.0, hy * 2.0, 0.02), mat(Color("#B8B0A0")), Vector3.ZERO, 0.0, false)
	var u := Vector3(size.x * 0.5, 0, 0)
	var v := Vector3(0, size.y * 0.5, 0)
	var c := at + Vector3(0, 0, 0.022)
	_quad(_paint, [c - u - v, c + u - v, c + u + v, c - u + v], Vector3(0, 0, 1), Color(0.78, 0.74, 0.64, 0.05), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector2(float(pic), size.y / size.x))

## Round 6: a low wooden toy chest against the wall behind the lane, in dim,
## desaturated paint so the fighters stay brighter: plank body with a painted
## front panel and a faded star, a domed lid with dark corner straps, and a
## few toys left on top (a drum, a ring stacker, a ball).
func _toy_chest(at: Vector3) -> void:
	var body := mat(Color("#6E5844"), Color("#8A7058"), at.y, at.y + 0.9, 0.7)
	var panel := mat(Color("#5A7A80"), Color("#6A8A90"), at.y, at.y + 0.9, 0.75)
	var strap := mat(Color("#2E2622"), Color("#3E342E"), at.y, at.y + 1.1, 0.45)
	var w := 2.4
	var d := 0.8
	box(at + Vector3(0, 0.4, 0), Vector3(w, 0.8, d), body, Vector3.ZERO, 0.04)
	# plank grooves and a plinth
	for k in 3:
		box(at + Vector3(0, 0.2 + k * 0.22, d * 0.5 + 0.005), Vector3(w - 0.08, 0.015, 0.012), strap, Vector3.ZERO, 0.0, false)
	box(at + Vector3(0, 0.05, 0.02), Vector3(w + 0.08, 0.1, d + 0.06), body, Vector3.ZERO, 0.02)
	box(at + Vector3(0, 0.44, d * 0.5 + 0.02), Vector3(w * 0.62, 0.48, 0.03), panel, Vector3.ZERO, 0.03, false)
	var star := mat(Color("#A8945E"), Color("#B8A46E"), at.y, at.y + 0.9, 0.7)
	cyl(at + Vector3(0, 0.45, d * 0.5 + 0.04), 0.0, 0.17, 0.02, star, 5, Vector3(PI * 0.5, 0, 0), false)
	# domed lid: a squashed half-cylinder along the chest
	cyl(at + Vector3(0, 0.82, 0), 0.43, 0.43, w + 0.06, body, 16, Vector3(0, 0, PI * 0.5), true)
	box(at + Vector3(0, 0.8, 0), Vector3(w + 0.08, 0.06, d + 0.06), body, Vector3.ZERO, 0.02)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * (w * 0.5 - 0.18), 0.45, d * 0.5 + 0.015), Vector3(0.09, 0.82, 0.02), strap, Vector3.ZERO, 0.01, false)
		torus(at + Vector3(sx * (w * 0.5 + 0.02), 0.55, 0), 0.05, 0.08, strap, Vector3(0, 0, PI * 0.5), 8)
	# toys on the lid (the lid top sits at y ~1.25)
	var top := at.y + 1.24
	var drum := mat(Color("#8A3C36"), Color("#A04A42"), top, top + 0.3, 0.6)
	var skin := mat(Color("#C8BEA8"))
	cyl(Vector3(at.x - 0.6, top + 0.17, at.z + 0.05), 0.26, 0.26, 0.34, drum, 14)
	cyl(Vector3(at.x - 0.6, top + 0.345, at.z + 0.05), 0.265, 0.265, 0.02, skin, 14, Vector3.ZERO, false)
	for k in 2:
		cyl(Vector3(at.x - 0.6, top + 0.02 + k * 0.31, at.z + 0.05), 0.272, 0.272, 0.03, skin, 14, Vector3.ZERO, false)
	var cols := [Color("#7A4A6E"), Color("#4A6E8A"), Color("#8A7A3E"), Color("#4E7A52")]
	for k in 4:
		var r := 0.22 - k * 0.04
		torus(Vector3(at.x + 0.35, top + 0.05 + k * 0.095, at.z), r - 0.06, r, mat(cols[k], cols[k].lightened(0.1), 0, 9, 0.5), Vector3.ZERO, 12)
	cyl(Vector3(at.x + 0.35, top + 0.25, at.z), 0.03, 0.03, 0.5, mat(Color("#9A8060")), 6, Vector3.ZERO, false)
	ball(Vector3(at.x + 0.35, top + 0.52, at.z), 0.065, mat(Color("#9A8060")), Vector3.ONE, 8, Vector3.ZERO, false)
	ball(Vector3(at.x + 0.85, at.y + 0.16, at.z + 0.55), 0.16, mat(Color("#8A6A3A"), Color("#A88450"), 0, 0.4, 0.3), Vector3.ONE, 12)

func _window(at: Vector3) -> void:
	var frame := mat(Color("#F4F0E8"), Color("#FFFFFF"), 0, 9, 0.5)
	var night := mat(Color("#0E1A44"), Color("#2A3F8A"), at.y - 1.6, at.y + 1.6, 0.3, Color("#1C2E70"), 1.2)
	box(at, Vector3(4.2, 3.4, 0.08), night, Vector3.ZERO, 0.02, false)
	ball(at + Vector3(0.9, 0.7, 0.06), 0.42, glowmat(Color(1.0, 0.95, 0.78), 3.2), Vector3(1, 1, 0.2), 16, Vector3.ZERO, false)
	for i in 14:
		ball(at + Vector3(rng.randf_range(-1.9, 1.9), rng.randf_range(-1.5, 1.5), 0.06), 0.03, glowmat(Color(1, 1, 0.9), 4.0), Vector3.ONE, 6, Vector3.ZERO, false)
	for x in [-2.15, 0.0, 2.15]:
		box(at + Vector3(x, 0, 0.1), Vector3(0.18, 3.6, 0.2), frame)
	for y in [-1.75, 0.0, 1.75]:
		box(at + Vector3(0, y, 0.1), Vector3(4.5, 0.18, 0.2), frame)
	box(at + Vector3(0, -1.95, 0.25), Vector3(4.9, 0.14, 0.6), frame)
	var curtain := mat(Color("#D9607A"), Color("#F08AA0"), at.y - 2.5, at.y + 2.0, 0.85)
	for sx in [-1.0, 1.0]:
		for k in 4:
			cyl(at + Vector3(sx * (2.5 + k * 0.17), -0.3, 0.35), 0.12, 0.16, 4.6, curtain, 8)
	cyl(at + Vector3(0, 2.15, 0.4), 0.05, 0.05, 6.4, mat(Color("#C9A26B")), 8, Vector3(0, 0, PI * 0.5))

func _string_lights() -> void:
	var cord := mat(Color("#2B2B33"))
	var cols := [Color("#FF5A5A"), Color("#FFD34A"), Color("#5AD1FF"), Color("#7CFF7A"), Color("#FF8AE0")]
	var pts := []
	for i in 29:
		var t := float(i) / 28.0
		var x := lerpf(-13.0, 13.0, t)
		var sag := 0.0
		var seg := fmod(t * 3.0, 1.0)
		sag = 4.0 * seg * (1.0 - seg) * 0.9
		pts.append(Vector3(x, 7.15 - sag, -9.85))
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid := (a + b) * 0.5
		var d := b - a
		cyl(mid, 0.02, 0.02, d.length(), cord, 4, Vector3(0, 0, atan2(d.y, d.x) - PI * 0.5), false)
		var c: Color = cols[i % cols.size()]
		ball(a + Vector3(0, -0.14, 0.03), 0.09, glowmat(c, 3.5), Vector3(1, 1.4, 1), 8, Vector3.ZERO, false)

func _poster(at: Vector3, size: Vector2, bg: Color, fg: Color) -> void:
	box(at, Vector3(size.x + 0.16, size.y + 0.16, 0.06), mat(Color("#F4F0E8")), Vector3.ZERO, 0.02, false)
	box(at + Vector3(0, 0, 0.04), Vector3(size.x, size.y, 0.04), mat(bg, bg.lightened(0.15), at.y - 1, at.y + 1, 0.8), Vector3.ZERO, 0.01, false)
	ball(at + Vector3(0, 0.1, 0.07), min(size.x, size.y) * 0.28, mat(fg, fg.lightened(0.2), at.y - 1, at.y + 1, 0.6), Vector3(1, 1, 0.15), 16, Vector3.ZERO, false)
	box(at + Vector3(0, -size.y * 0.32, 0.07), Vector3(size.x * 0.7, 0.12, 0.03), mat(fg), Vector3.ZERO, 0.01, false)

func _bed(at: Vector3) -> void:
	var wood := mat(Color("#9A6A48"), Color("#C08A60"), 0, 3, 0.6)
	box(at + Vector3(0, 0.45, 0), Vector3(4.6, 0.6, 7.0), wood, Vector3.ZERO, 0.08)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(at + Vector3(sx * 2.15, 0.2, sz * 3.3), Vector3(0.3, 0.4, 0.3), wood, Vector3.ZERO, 0.05)
	box(at + Vector3(0, 1.0, 0), Vector3(4.3, 0.55, 6.7), mat(Color("#F4F1EA")), Vector3.ZERO, 0.22)
	# patchwork quilt, draped over the side that faces the room
	var quilt := mat(Color("#E8DCC8"), Color("#F6EEDE"), 1.0, 1.5, 0.95)
	box(at + Vector3(0.05, 1.32, 0.7), Vector3(4.45, 0.25, 5.2), quilt, Vector3(0, 0, 0.02), 0.12)
	box(at + Vector3(2.3, 0.98, 0.7), Vector3(0.1, 0.8, 5.2), quilt, Vector3(0, 0, 0.05), 0.04)
	var qc := [Color("#E86A5A"), Color("#F5C431"), Color("#4E9BD6"), Color("#7CC46A"), Color("#F2A0B8"), Color("#FFF6E8"), Color("#9B7AD8")]
	var ps := 0.72
	for iz in 7:
		for ix in 6:
			var c: Color = qc[(ix * 3 + iz * 2 + (ix * iz) % 3) % qc.size()]
			var pc := at + Vector3(0.05 - 2.16 + ps * 0.5 + ix * ps, 1.47, 0.7 - 2.52 + ps * 0.5 + iz * ps)
			_slab(_paint, pc, Vector3(ps * 0.46, 0, 0), Vector3(0, 0, ps * 0.46), Vector3(0, 0.012, 0), Color(c, 0.3))
		var c2: Color = qc[(iz * 5 + 1) % qc.size()]
		_slab(_paint, at + Vector3(2.36, 1.0, 0.7 - 2.52 + ps * 0.5 + iz * ps), Vector3(0, 0, ps * 0.46), Vector3(0, 0.36, 0), Vector3(0.012, 0, 0), Color(c2, 0.3))
	box(at + Vector3(0, 1.55, -2.8), Vector3(2.6, 0.5, 1.1), mat(Color("#FFFFFF"), Color("#F0F0F5"), 1.2, 1.8, 0.9), Vector3(0.1, 0, 0), 0.24)
	box(at + Vector3(0, 1.6, -3.55), Vector3(4.7, 3.2, 0.3), wood, Vector3.ZERO, 0.1)
	for k in 5:
		cyl(at + Vector3(-1.6 + k * 0.8, 2.2, -3.38), 0.07, 0.07, 1.6, wood, 8)
	box(at + Vector3(0, 3.25, -3.5), Vector3(4.9, 0.18, 0.42), wood, Vector3.ZERO, 0.06)
	# its own mesh (tag "bear"), so the prologue film can put it away from the tucked-in toys
	front_prop("bear", func(): _bear(at + Vector3(1.05, 1.45, -0.9), Vector3(0.5, 0, 0.86)))

## A worn teddy bear sitting up, facing f.
func _bear(at: Vector3, f: Vector3) -> void:
	var fur := mat(Color("#A8723E"), Color("#D49A5C"), at.y, at.y + 1.3, 0.95)
	var pale := mat(Color("#E2C29A"), Color("#F2D8B4"), at.y, at.y + 1.3, 0.9)
	var dark := mat(Color("#1A1210"), Color("#2A1E18"), at.y, at.y + 1.3, 0.3)
	var bow := mat(Color("#D8303A"), Color("#FF5A60"), at.y, at.y + 1.3, 0.6)
	f = f.normalized()
	var r := Vector3.UP.cross(f).normalized() * -1.0
	ball(at + Vector3(0, 0.42, 0), 0.42, fur, Vector3(1, 1.1, 0.9))
	ball(at + Vector3(0, 0.4, 0) + f * 0.28, 0.26, pale, Vector3(1, 1.15, 0.6))
	var hd := at + Vector3(0, 1.0, 0) + f * 0.04
	ball(hd, 0.32, fur)
	ball(hd + f * 0.26 + Vector3(0, -0.07, 0), 0.14, pale, Vector3(1, 0.85, 0.9))
	ball(hd + f * 0.38 + Vector3(0, -0.02, 0), 0.05, dark)
	for e in [-1.0, 1.0]:
		ball(hd + r * (e * 0.25) + Vector3(0, 0.25, 0), 0.11, fur)
		ball(hd + r * (e * 0.25) + Vector3(0, 0.25, 0) + f * 0.05, 0.06, pale)
		ball(hd + r * (e * 0.12) + f * 0.27 + Vector3(0, 0.09, 0), 0.04, dark)
		ball(at + r * (e * 0.4) + Vector3(0, 0.55, 0) + f * 0.12, 0.13, fur, Vector3(1, 1.6, 1))
		ball(at + r * (e * 0.24) + Vector3(0, 0.1, 0) + f * 0.3, 0.15, fur, Vector3(1, 0.9, 1.4))
		ball(at + r * (e * 0.24) + Vector3(0, 0.1, 0) + f * 0.48, 0.09, pale, Vector3(1, 1, 0.4))
		ball(hd + r * (e * 0.12) + Vector3(0, -0.3, 0) + f * 0.2, 0.08, bow, Vector3(1.3, 0.8, 0.6))
	ball(hd + Vector3(0, -0.3, 0) + f * 0.24, 0.05, bow)

func _shelf(at: Vector3) -> void:
	var wood := mat(Color("#E8DDCB"), Color("#FFFFFF"), 0, 6, 0.6)
	var ry := -0.45
	var b := Basis(Vector3.UP, ry)
	box(at + b * Vector3(0, 2.8, -0.55), Vector3(4.0, 5.6, 0.1), mat(Color("#CFC2AC")), Vector3(0, ry, 0), 0.03)
	for sx in [-1.0, 1.0]:
		box(at + b * Vector3(sx * 1.95, 2.8, 0), Vector3(0.14, 5.6, 1.2), wood, Vector3(0, ry, 0), 0.04)
	box(at + b * Vector3(0, 5.6, 0), Vector3(4.1, 0.14, 1.25), wood, Vector3(0, ry, 0), 0.04)
	var book_cols := [Color("#E8443A"), Color("#2F7DE1"), Color("#F5C431"), Color("#3CB25A"), Color("#9B59D0"), Color("#FF8A2B"), Color("#2BB3B3")]
	for shelf in 4:
		var y := 0.35 + shelf * 1.35
		box(at + b * Vector3(0, y - 0.06, 0), Vector3(3.8, 0.1, 1.15), wood, Vector3(0, ry, 0), 0.02)
		var x := -1.6
		while x < 1.5:
			var w := rng.randf_range(0.14, 0.26)
			var h := rng.randf_range(0.75, 1.1)
			var c: Color = book_cols[rng.randi() % book_cols.size()]
			box(at + b * Vector3(x + w * 0.5, y + h * 0.5, 0.05), Vector3(w, h, 0.85), mat(c.darkened(0.1), c, y, y + h, 0.7), Vector3(0, ry, rng.randf_range(-0.03, 0.03)), 0.03)
			x += w + 0.02

func _nightstand(at: Vector3) -> void:
	var wood := mat(Color("#9A6A48"), Color("#C08A60"), 0, 2, 0.6)
	box(at + Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 1.3), wood, Vector3.ZERO, 0.08)
	box(at + Vector3(0, 0.95, 0.66), Vector3(1.3, 0.45, 0.04), mat(Color("#B07E58"), Color("#C89468"), 0.5, 1.4, 0.6), Vector3.ZERO, 0.03)
	ball(at + Vector3(0, 0.95, 0.7), 0.06, mat(Color("#E0C060")), Vector3.ONE, 8)
	# an angled desk lamp, its head tipped down to throw a warm pool across the floor
	var metal := mat(Color("#2E6FB8"), Color("#4A8AD6"), 1.5, 3.4, 0.35)
	var base := at + Vector3(0.2, 1.5, -0.1)
	cyl(base + Vector3(0, 0.05, 0), 0.3, 0.34, 0.1, metal, 16)
	var elbow := base + Vector3(-0.15, 1.05, -0.05)
	var head := elbow + Vector3(0.55, 0.35, 0.3)
	tube(Vector3.ZERO, [base + Vector3(0, 0.1, 0), elbow], [0.045, 0.045], metal, 6)
	tube(Vector3.ZERO, [elbow, head], [0.045, 0.045], metal, 6)
	ball(elbow, 0.08, metal, Vector3.ONE, 8)
	var target := Vector3(-2.8, 0, -1.6)
	var d := (target - head).normalized()
	var y := -d
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	var z := x.cross(y).normalized()
	var hb := Basis(x, y, z)
	var hm := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.1; cm.bottom_radius = 0.32; cm.height = 0.55; cm.radial_segments = 16; cm.rings = 1
	cm.cap_bottom = false
	hm.mesh = cm
	hm.material_override = metal
	hm.transform = Transform3D(hb, head + d * 0.1)
	add_child(hm)
	ball(head + d * 0.3, 0.17, glowmat(Color(1.0, 0.85, 0.6), 5.0), Vector3.ONE, 10, Vector3.ZERO, false)
	# the warm pool it throws: one real spot (no shadow) plus a painted pool
	var sp := SpotLight3D.new()
	sp.light_color = Color(1.0, 0.72, 0.42)
	sp.light_energy = 6.0
	sp.spot_range = 13.0
	sp.spot_angle = 30.0
	sp.spot_attenuation = 0.7
	sp.shadow_enabled = false
	sp.transform = Transform3D(Basis.looking_at(d, Vector3.UP), head + d * 0.3)
	add_child(sp)
	_pool(Vector3(-4.2, 0, -2.8), d, 4.6, 2.6, Color(1.0, 0.68, 0.36), 1.0)
	# lamplight washing the wall behind it
	var wc := Vector3(-7.4, 2.6, -9.97)
	_quad(_glow, [wc + Vector3(-3, -2.4, 0), wc + Vector3(3, -2.4, 0), wc + Vector3(3, 2.4, 0), wc + Vector3(-3, 2.4, 0)], Vector3(0, 0, 1), Color(1.0, 0.7, 0.4, 1.0), [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)], Vector2(3, 0))
	lamp(head + d * 0.3, Color(1.0, 0.7, 0.4), 2.0, 5.0)

## Plug-in nightlight on the baseboard with a cool glow on wall and floor.
func _nightlight(at: Vector3) -> void:
	box(at + Vector3(0, 0.75, 0.05), Vector3(0.36, 0.5, 0.1), mat(Color("#F2EEE6")), Vector3.ZERO, 0.04, false)
	ball(at + Vector3(0, 0.78, 0.14), 0.2, glowmat(Color(0.7, 0.85, 1.0), 3.0), Vector3(1, 1, 0.35), 12, Vector3.ZERO, false)
	ball(at + Vector3(0.08, 0.84, 0.17), 0.15, mat(Color("#F2EEE6")), Vector3(1, 1, 0.3), 12, Vector3.ZERO, false)
	var cool := Color(0.5, 0.65, 1.0)
	_pool(Vector3(at.x, 0, at.z + 1.3), Vector3(1, 0, 0), 2.4, 1.5, cool, 1.0)
	# glow washing up the wall
	var c := Vector3(at.x, 0.9, at.z + 0.13)
	var u := Vector3(1.5, 0, 0)
	var v := Vector3(0, 1.3, 0)
	_quad(_glow, [c - u - v, c + u - v, c + u + v, c - u + v], Vector3(0, 0, 1), Color(cool, 0.9), [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)], Vector2(3, 0))

## A soft painted light pool on the floor, elongated along dir.
func _pool(c: Vector3, dir: Vector3, ra: float, rb: float, col: Color, strength: float) -> void:
	var a := Vector3(dir.x, 0, dir.z).normalized()
	var b := Vector3(-a.z, 0, a.x)
	_ellipse(c + Vector3(0, 0.01, 0), a * ra, b * rb, Color(col, strength), 3)

func _ellipse(c: Vector3, a: Vector3, b: Vector3, col: Color, mode: int) -> void:
	var st := _glow if mode == 3 else _marks
	var seg := 40
	for i in seg:
		var t0 := TAU * i / seg
		var t1 := TAU * (i + 1) / seg
		var p0 := c + a * cos(t0) + b * sin(t0)
		var p1 := c + a * cos(t1) + b * sin(t1)
		for q in [[c, Vector2.ZERO], [p1, Vector2(cos(t1), sin(t1))], [p0, Vector2(cos(t0), sin(t0))]]:
			st.set_normal(Vector3.UP)
			st.set_color(col)
			st.set_uv(q[1])
			st.set_uv2(Vector2(mode, 0))
			st.add_vertex(q[0])

## A crayon line through floor points (x, z).
func _stroke(pts: Array, w: float, col: Color) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x) * w * 0.5
		var a0 := a - d * w * 0.3
		var b0 := b + d * w * 0.3
		var q := [Vector3(a0.x - n.x, 0.006, a0.y - n.y), Vector3(b0.x - n.x, 0.006, b0.y - n.y), Vector3(b0.x + n.x, 0.006, b0.y + n.y), Vector3(a0.x + n.x, 0.006, a0.y + n.y)]
		_quad(_marks, q, Vector3.UP, col, [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, 1)], Vector2(0, 0))

func _floor_marks() -> void:
	# round 5: one floor-wide overlay (drawn first, under the other marks) for
	# plank gaps, nail heads, scratches, heel scuffs and worn patches
	var fq := [Vector3(-15.5, 0.004, 6.5), Vector3(15.5, 0.004, 6.5), Vector3(15.5, 0.004, -9.9), Vector3(-15.5, 0.004, -9.9)]
	_quad(_marks, fq, Vector3.UP, Color(1, 1, 1, 1), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector2(4, 0))
	# a kid's drawings in crayon: a sun, a zigzag, a spiral, a star
	var sun := Vector2(-5.6, 1.9)
	var ring := []
	for i in 19:
		var t := TAU * i / 18.0
		ring.append(sun + Vector2(cos(t), sin(t) * 0.8) * 0.45)
	_stroke(ring, 0.07, Color(1.0, 0.75, 0.1, 0.9))
	for i in 9:
		var t := TAU * i / 9.0
		var dd := Vector2(cos(t), sin(t) * 0.8)
		_stroke([sun + dd * 0.6, sun + dd * 0.95], 0.06, Color(1.0, 0.55, 0.1, 0.9))
	var zz := []
	for i in 9:
		zz.append(Vector2(-1.4 + i * 0.22, 3.05 + (0.18 if i % 2 == 0 else -0.18)))
	_stroke(zz, 0.06, Color(0.9, 0.2, 0.2, 0.85))
	var sp := []
	for i in 40:
		var t := i * 0.32
		sp.append(Vector2(1.15, 2.75) + Vector2(cos(t), sin(t) * 0.7) * (0.05 + t * 0.045))
	_stroke(sp, 0.05, Color(0.2, 0.45, 0.95, 0.85))
	var star := []
	for i in 6:
		var t := -PI * 0.5 + i * TAU * 2.0 / 5.0
		star.append(Vector2(5.4, 1.9) + Vector2(cos(t), sin(t) * 0.8) * 0.55)
	_stroke(star, 0.06, Color(0.6, 0.3, 0.85, 0.85))
	# scuffs where little feet and toy cars run, dust under the bookshelf
	for i in 16:
		var p := Vector3(rng.randf_range(-9.0, 9.0), 0.008, rng.randf_range(-6.0, 3.8))
		var ang := rng.randf() * TAU
		var a := Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.3, 0.8)
		var b := Vector3(-a.z, 0, a.x).normalized() * rng.randf_range(0.08, 0.2)
		_ellipse(p, a, b, Color(0.12, 0.08, 0.06, 0.28), 2)
	for i in 5:
		var p := Vector3(9.0 + i * 0.35 + rng.randf_range(-0.1, 0.1), 0.008, -7.6 + i * 0.3)
		_ellipse(p, Vector3(0.35, 0, 0), Vector3(0, 0, 0.22), Color(0.55, 0.52, 0.5, 0.5), 2)
	var dust := mat(Color("#8A8480"), Color("#B8B2AC"), 0, 0.3, 1.0)
	for i in 4:
		var p := Vector3(9.1 + i * 0.4, 0.05, -7.5 + i * 0.25 + rng.randf_range(-0.1, 0.1))
		_place(lumpy(_sphere(0.14, 8), 0.05, 6.0, i), dust, p, Vector3(0, rng.randf() * TAU, 0), Vector3(1.3, 0.55, 1.0), false)

## The rug: a fibre overlay over the painted ring and a cream fringe all round.
func _rug() -> void:
	_ellipse(Vector3(0, 0.01, 0), Vector3(5.2, 0, 0), Vector3(0, 0, 2.86), Color(1, 1, 1, 1), 1)
	var n := 380
	for i in n:
		var t := TAU * i / n
		var e := Vector3(cos(t) * 5.2, 0.014, sin(t) * 2.86)
		var nn := Vector3(cos(t) / 5.2, 0, sin(t) / 2.86).normalized()
		var tg := Vector3(-nn.z, 0, nn.x)
		var ln := rng.randf_range(0.16, 0.24)
		var c := e + nn * (ln * 0.5 - 0.02) + tg * rng.randf_range(-0.01, 0.01)
		var col := Color("#F3E2B8").darkened(rng.randf_range(0.0, 0.2))
		_slab(_paint, c, nn * ln * 0.5, tg * 0.016, Vector3(0, 0.012, 0), Color(col, 0.3))

func _crayon(at: Vector3, col: Color, rot: float, sc := 1.0) -> void:
	var m := mat(col.darkened(0.1), col.lightened(0.1), 0, 0.3, 0.55)
	var b := Basis(Vector3.UP, rot)
	var r := 0.12 * sc
	cyl(at + Vector3(0, r, 0), r, r, 1.2 * sc, m, 10, Vector3(0, rot, PI * 0.5))
	cyl(at + Vector3(0, r, 0) + b * Vector3(0.72 * sc, 0, 0), 0.02 * sc, r, 0.25 * sc, m, 10, Vector3(0, rot, -PI * 0.5))
	var paper := mat(Color("#F6F0E2"))
	cyl(at + Vector3(0, r, 0) + b * Vector3(-0.1 * sc, 0, 0), r * 1.04, r * 1.04, 0.7 * sc, paper, 10, Vector3(0, rot, PI * 0.5))
	for e in [-1.0, 1.0]:
		cyl(at + Vector3(0, r, 0) + b * Vector3((-0.1 + e * 0.25) * sc, 0, 0), r * 1.07, r * 1.07, 0.04 * sc, m, 10, Vector3(0, rot, PI * 0.5))

## A crayon box tipped on its side with crayons spilling out of the open end.
func _crayon_box(at: Vector3, rot: float) -> void:
	var b := Basis(Vector3.UP, rot)
	var grn := mat(Color("#2E9E5A"), Color("#4CC478"), 0, 0.5, 0.5)
	var yel := mat(Color("#F5C431"), Color("#FFE07A"), 0, 0.5, 0.5)
	box(at + b * Vector3(0.2, 0.2, 0), Vector3(1.1, 0.4, 0.75), grn, Vector3(0, rot, 0), 0.04)
	box(at + b * Vector3(0.2, 0.41, 0), Vector3(1.12, 0.02, 0.36), yel, Vector3(0, rot, 0), 0.01)
	box(at + b * Vector3(0.2, 0.2, 0.38), Vector3(1.12, 0.2, 0.02), yel, Vector3(0, rot, 0), 0.01)
	# flap folded open at the end facing the ring
	box(at + b * Vector3(-0.42, 0.03, 0), Vector3(0.36, 0.04, 0.72), yel, Vector3(0, rot, 0.08), 0.02)
	var lu := b * Vector3(1, 0, 0)
	var lv := b * Vector3(0, 0, -1)
	for k in 3:
		_letter("ABC"[k], at + b * Vector3(-0.05 + k * 0.25, 0.42, 0), lu, lv, Vector3.UP, 0.24, [Color("#E8443A"), Color("#2F7DE1"), Color("#FFFFFF")][k])
	for k in 4:
		_crayon(at + b * Vector3(-0.35 - k * 0.04, 0.03 + (k % 2) * 0.12, -0.24 + k * 0.16), PAL[k], rot + PI + rng.randf_range(-0.12, 0.12), 0.55)
	for k in 5:
		var p := at + b * Vector3(-0.9 - rng.randf_range(0.0, 0.7), 0, rng.randf_range(-0.6, 0.6))
		_crayon(p, PAL[(k + 2) % PAL.size()], rot + PI + rng.randf_range(-1.2, 1.2), 0.55)

## A chunky toy race car: red body, racing stripe, number roundel, spoiler.
func _race_car(at: Vector3, rot: float) -> void:
	var b := Basis(Vector3.UP, rot)
	var red := mat(Color("#D8282A"), Color("#FF5048"), 0, 0.8, 0.25)
	var wht := mat(Color("#F2EEE6"), Color("#FFFFFF"), 0, 0.8, 0.3)
	var tyre := mat(Color("#18181C"), Color("#2A2A30"), 0, 0.5, 0.8)
	var chrome := mat(Color("#9AA0A8"), Color("#E0E4EA"), 0, 0.5, 0.15)
	var glass := mat(Color("#14202E"), Color("#3A5A7A"), 0.4, 0.8, 0.08)
	var ry := Vector3(0, rot, 0)
	box(at + b * Vector3(0, 0.3, 0), Vector3(1.5, 0.3, 0.74), red, ry, 0.12)
	box(at + b * Vector3(0.6, 0.26, 0), Vector3(0.55, 0.2, 0.68), red, ry + Vector3(0, 0, -0.12), 0.08)
	box(at + b * Vector3(-0.12, 0.55, 0), Vector3(0.66, 0.26, 0.6), red, ry, 0.11)
	box(at + b * Vector3(0.0, 0.55, 0), Vector3(0.44, 0.2, 0.62), glass, ry + Vector3(0, 0, 0.1), 0.06)
	box(at + b * Vector3(-0.36, 0.55, 0), Vector3(0.12, 0.18, 0.62), glass, ry, 0.04)
	box(at + b * Vector3(0.05, 0.455, 0), Vector3(1.62, 0.02, 0.16), wht, ry, 0.01)
	box(at + b * Vector3(-0.12, 0.69, 0), Vector3(0.6, 0.02, 0.16), wht, ry, 0.01)
	# spoiler
	for e in [-1.0, 1.0]:
		box(at + b * Vector3(-0.68, 0.55, e * 0.24), Vector3(0.06, 0.22, 0.05), red, ry, 0.02)
	box(at + b * Vector3(-0.7, 0.67, 0), Vector3(0.24, 0.04, 0.8), wht, ry + Vector3(0, 0, 0.1), 0.02)
	for sx in [-0.48, 0.5]:
		for sz in [-1.0, 1.0]:
			var wp: Vector3 = at + b * Vector3(sx, 0.2, sz * 0.38)
			cyl(wp, 0.2, 0.2, 0.16, tyre, 14, Vector3(PI * 0.5, rot, 0))
			cyl(wp + b * Vector3(0, 0, sz * 0.085), 0.11, 0.11, 0.02, chrome, 10, Vector3(PI * 0.5, rot, 0))
	for e in [-1.0, 1.0]:
		ball(at + b * Vector3(0.86, 0.28, e * 0.22), 0.05, glowmat(Color(1.0, 0.95, 0.75), 2.0), Vector3(0.5, 1, 1), 8, Vector3(0, rot, 0), false)
	# number roundel on the door facing the camera
	var fn := b * Vector3(0, 0, 1)
	var fu := Vector3.UP.cross(fn)
	var dc := at + b * Vector3(0.08, 0.31, 0.37)
	_slab(_paint, dc, fu * 0.16, Vector3.UP * 0.11, fn * 0.01, Color(Color("#FFF6E8"), 0.6))
	_letter("7", dc + fn * 0.01, fu, Vector3.UP, fn, 0.18, Color("#1A1A20"))

func _toy_ball(at: Vector3, r: float) -> void:
	var red := mat(Color("#E8443A"), Color("#FF7A6E"), 0, r * 2, 0.35)
	var yel := mat(Color("#F5C431"), Color("#FFE07A"), 0, r * 2, 0.35)
	ball(at + Vector3(0, r, 0), r, red, Vector3.ONE, 20)
	torus(at + Vector3(0, r, 0), r * 0.98, r * 1.03, yel, Vector3(0.4, 0, 0.3), 28)
	ball(at + Vector3(0, r, 0) + Vector3(0, r * 0.2, r * 0.86), r * 0.28, yel, Vector3(1, 1, 0.3), 12, Vector3(-0.25, 0, 0))
