## The Bog Shack for the Chapter 4 film ("The Bog Shack", locked script scene ch4): the game's own
## Bog Shack arena (scenes/battle/arenas/bog_shack.gd: the mossy island, the bog pools, the
## boardwalk, the cypress, the tin-roofed shack on stilts), at night instead of golden dusk, with
## the shack lit GREEN from inside (Wanda's cauldron) so "a shack on stilts glows green" reads
## from across the water.
##
## What the film adds to the shack, all built with the arena's own pieces so on the web it merges
## into the arena's couple of meshes (built with its own id, "bog-shack-film", so the merge cache
## never mixes it into the fight arena's):
##   - a real window: the solid wall block behind the front boards is rebuilt as a hollow room
##     (back wall, ceiling, inner side walls) with the window cut through (no glass, no cross
##     bars), so a figure inside shows as a silhouette against the green glow
##   - the room: a bubbling cauldron, shelves of jars and bottles, herb bundles hanging from the
##     ceiling, a broom in the corner, a little table under the window (Shadow Wanda stands on it)
##   - green light: a green window lamp, a green line under the door, green smoke out of the
##     stovepipe, a soft green glow filling the window from behind
##   - shutters on hinges (kept out of the merge) that can slam shut: set_shutters(), slam()
##   - a frog on a lily pad that puffs its throat when it croaks: croak()
## Everything else in the arena is laid out exactly as in the fight arena (the film's pieces use
## their own random numbers).
extends "res://scenes/battle/arenas/bog_shack.gd"

const SHACK_AT := Vector3(6.0, -0.9, -10.8)     # bog_shack.dress(): _shack(Vector3(6.0, -0.9, -10.8))
const GREEN := Color(0.42, 1.0, 0.3)
const GREEN_DEEP := Color(0.16, 0.62, 0.14)
## the window opening (shack-local): x -1.28..-0.32, y 2.8..3.62, in the front wall
const WIN_C := Vector3(-0.8, 3.2, 1.36)
const FROG_AT := Vector3(2.85, -0.27, -7.95)    # on a lily pad in the open water off the north shore

var shutter_l: Node3D      # hinge pivots (left and right edge of the window)
var shutter_r: Node3D
var room_lamp: OmniLight3D # the cauldron's green light inside the room
var win_glow: MeshInstance3D   # the soft green glow behind the window (a halo inside the room)
var out_glow: MeshInstance3D   # the green bloom in front of the window, seen from across the water
var leak: MeshInstance3D   # green light through the cracks once the shutters are shut
var smoke: CPUParticles3D  # green smoke out of the stovepipe
var steam: CPUParticles3D  # the cauldron's steam, inside the room
var frog: Node3D
var frog_sac: MeshInstance3D
var WANDA_AT := SHACK_AT + Vector3(-0.8, 2.62, 0.62)   # on the little table under the window (world)
var _shut := 0.0
var _fr := RandomNumberGenerator.new()

## Night over the bog: a moon behind the shack, a deep teal sky, cool mist, more fireflies. The
## fight arena's dusk stays as it is.
func theme() -> Dictionary:
	var t := super.theme()
	t["sky"] = {"zenith": Color("#050E16"), "horizon": Color("#1C3A3C"), "below": Color("#0C1A1A"), "sun_dir": Vector3(-0.3, 0.22, -0.93),
		"sun_col": Color(0.86, 0.95, 1.0), "sun_size": 0.9984, "halo": 0.75, "clouds": 0.35, "cloud_col": Color("#2E4A4E"), "cloud_shade": Color("#0C1C20"), "stars": 1.0}
	t["shafts"] = {"count": 3, "col": Color(0.6, 0.78, 1.0), "alpha": 0.05, "x": Vector2(-8.0, 8.0), "z": Vector2(-10.0, -4.0), "w": Vector2(0.7, 1.4), "len": 16.0}
	t["amb"] = Color("#3E6460")
	t["amb_e"] = 0.3
	t["sun"] = Color(0.62, 0.76, 1.0)
	t["sun_e"] = 1.2
	t["fill"] = Color("#4A8A90")
	t["fill_e"] = 0.3
	t["rim"] = Color(0.6, 1.0, 0.5)
	t["rim_e"] = 2.0
	t["fog"] = Color("#162A2A")
	t["fog_d"] = 0.032
	var w: Dictionary = t["water"]
	w["sky"] = Color("#3C5E62")
	w["deep"] = Color("#0A1A18")
	var g: Dictionary = t["ground"]
	g["glow_col"] = GREEN
	t["motes"] = [
		{"amount": 120, "col": Color(0.75, 1.0, 0.35), "energy": 6.0, "size": 0.06, "box": Vector3(13, 2.2, 9), "pos": Vector3(2.0, 1.3, -5.5)},
		{"amount": 40, "col": Color(0.85, 1.0, 0.45), "energy": 5.0, "size": 0.045, "box": Vector3(5, 0.8, 3), "pos": Vector3(3.5, 0.3, -7.6), "turb_max": 0.2},
	]
	t["mist"] = {"col": Color(0.7, 0.86, 0.82), "alpha": 0.16, "amount": 70, "y": -0.05}
	return t

## The window lamp burns green.
func lamp(pos: Vector3, col: Color, energy := 2.5, rng_m := 6.0) -> void:
	if pos.distance_to(SHACK_AT + Vector3(-0.8, 3.0, 2.0)) < 0.05:
		col = GREEN
		energy = 2.2
	super.lamp(pos, col, energy, rng_m)

func _shack(at: Vector3) -> void:
	var n0 := get_child_count()
	super._shack(at)
	var made: Array = get_children().slice(n0)
	var wall_m: Material = null
	var boards := []
	for c in made:
		if not (c is MeshInstance3D):
			continue
		var q: Vector3 = (c as Node3D).position - at
		if q.distance_to(Vector3(0, 3.05, -0.05)) < 0.01:
			wall_m = c.material_override          # the solid wall block: rebuilt hollow below
			_drop(c)
		elif absf(q.z - 1.3) < 0.01 and q.x > -1.4 and q.x < -0.3 and absf(q.y - 3.05) < 0.08:
			boards.append([q, c.rotation, c.material_override])   # the front boards over the window
			_drop(c)
		elif q.distance_to(WIN_C) < 0.01:
			_drop(c)                              # the warm glass: now an open window
		elif q.distance_to(Vector3(-0.8, 3.2, 1.42)) < 0.01:
			_drop(c)                              # the cross bars: they'd cut through the figure in the window
		elif q.distance_to(Vector3(-1.5, 3.15, 1.45)) < 0.01 or q.distance_to(Vector3(-0.08, 3.1, 1.5)) < 0.01:
			_drop(c)                              # the fixed crooked shutters: now on hinges
		elif absf(q.z - 1.6) < 0.01 and q.y > 2.9 and q.y < 3.15 and q.x > -1.2 and q.x < -0.4:
			# the jars on the sill move inside, onto the inner sill, where they stand against the glow
			(c as Node3D).position.z = at.z + 1.02
	if wall_m == null:
		wall_m = mat(Color("#4E3E2E"), Color("#76604A"), at.y + 1.8, at.y + 4.6, 0.9)
	_room(at, wall_m, boards)

## take a static piece out before the web merge sees it
func _drop(c: Node) -> void:
	remove_child(c)
	c.free()

## The hollow room behind the window, its walls, the window cut through the front, the things
## inside, the green light.
func _room(at: Vector3, wall_m: Material, boards: Array) -> void:
	_fr.seed = 4404
	var dark := mat(Color("#1E1712"), Color("#3A2C20"), at.y + 1.8, at.y + 4.4, 0.95)
	# back wall, inner side walls, ceiling (the old block was x -1.85..1.85, y 1.85..4.25, z -1.35..1.25)
	box(at + Vector3(0, 3.05, -1.29), Vector3(3.7, 2.4, 0.12), dark, Vector3.ZERO, 0.03)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * 1.79, 3.05, -0.05), Vector3(0.1, 2.4, 2.6), dark, Vector3.ZERO, 0.03)
	box(at + Vector3(0, 4.21, -0.05), Vector3(3.7, 0.08, 2.6), dark, Vector3.ZERO, 0.02)
	# the front wall round the window opening (x -1.28..-0.32, y 2.78..3.62)
	box(at + Vector3(-1.565, 3.05, 1.19), Vector3(0.57, 2.4, 0.12), wall_m, Vector3.ZERO, 0.03)
	box(at + Vector3(0.765, 3.05, 1.19), Vector3(2.17, 2.4, 0.12), wall_m, Vector3.ZERO, 0.03)
	box(at + Vector3(-0.8, 3.935, 1.19), Vector3(0.96, 0.63, 0.12), wall_m, Vector3.ZERO, 0.03)
	box(at + Vector3(-0.8, 2.315, 1.19), Vector3(0.96, 0.93, 0.12), wall_m, Vector3.ZERO, 0.03)
	# the front boards that crossed the window, cut above and below it
	for b in boards:
		var q: Vector3 = b[0]
		var rz: Vector3 = b[1]
		var bm: Material = b[2]
		box(at + Vector3(q.x, 2.29, 1.3), Vector3(0.4, 0.93, 0.12), bm, Vector3(0, 0, rz.z * 0.5), 0.04, false)
		box(at + Vector3(q.x, 3.96, 1.3), Vector3(0.4, 0.64, 0.12), bm, Vector3(0, 0, rz.z * 0.5), 0.04, false)
	# the frame's side posts (the arena's frame keeps its head and sill), the reveal, the inner
	# sill (the jars stand on it)
	var frame_m := mat(Color("#3A2C20"), Color("#5A4636"), at.y + 2.6, at.y + 3.8, 0.9)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(-0.8 + sx * 0.5, 3.2, 1.42), Vector3(0.08, 0.96, 0.08), frame_m, Vector3.ZERO, 0.02)
	box(at + Vector3(-0.8, 2.83, 1.08), Vector3(1.1, 0.06, 0.34), wall_m, Vector3.ZERO, 0.02)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(-0.8 + sx * 0.5, 3.2, 1.24), Vector3(0.06, 0.86, 0.14), dark, Vector3.ZERO, 0.01)
	# shelves on the back wall, jars and bottles, two of them glowing
	var shelf := mat(Color("#4A3828"), Color("#6A5038"), at.y + 2.5, at.y + 4.0, 0.85)
	var jar_cols := [Color("#5A7A4A"), Color("#7A5A8A"), Color("#8A6A3A"), Color("#3A6A6A"), Color("#9AA860"), Color("#6A3A2A")]
	for row in 2:
		var sy := 3.0 + row * 0.55
		box(at + Vector3(-0.6, sy, -1.1), Vector3(2.0, 0.05, 0.28), shelf, Vector3.ZERO, 0.02)
		for k in 7:
			var x := -1.45 + k * 0.28 + _fr.randf_range(-0.04, 0.04)
			var h := _fr.randf_range(0.14, 0.3)
			var jc: Color = jar_cols[(k + row * 3) % jar_cols.size()]
			var glow_it := (k == 2 and row == 0) or (k == 5 and row == 1)
			var jm := mat(jc, jc.lightened(0.3), 0, 9, 0.2, GREEN if glow_it else Color.BLACK, 3.0 if glow_it else 0.0)
			if k % 3 == 1:
				ball(at + Vector3(x, sy + 0.025 + h * 0.4, -1.1), h * 0.42, jm, Vector3(1, 1.1, 1), 10, Vector3.ZERO, false)
				cyl(at + Vector3(x, sy + 0.025 + h * 0.92, -1.1), 0.02, 0.03, h * 0.35, jm, 6, Vector3.ZERO, false)
			else:
				cyl(at + Vector3(x, sy + 0.025 + h * 0.5, -1.1), 0.06, 0.07, h, jm, 10, Vector3.ZERO, false)
	# herb bundles hanging from the ceiling (they hang in front of the glow, dark shapes)
	var herb := [mat(Color("#2A3A1E"), Color("#4A5A2A"), 0, 9, 0.9), mat(Color("#3A2A1A"), Color("#5A4028"), 0, 9, 0.9)]
	for k in 5:
		var hp := at + Vector3(-1.4 + k * 0.42 + _fr.randf_range(-0.05, 0.05), 3.98, -0.2 + _fr.randf_range(-0.25, 0.35))
		cyl(hp + Vector3(0, 0.1, 0), 0.004, 0.004, 0.22, herb[1], 3, Vector3.ZERO, false)
		cyl(hp + Vector3(0, -0.12, 0), 0.07, 0.015, 0.3, herb[k % 2], 7, Vector3(_fr.randf_range(-0.1, 0.1), 0, _fr.randf_range(-0.1, 0.1)), false)
	# the cauldron on the floor (deck top at local y 1.81), its brew glowing green
	var iron := mat(Color("#18181A"), Color("#34343A"), at.y + 1.8, at.y + 2.6, 0.45)
	var cz := Vector3(-0.55, 1.81, -0.45)
	ball(at + cz + Vector3(0, 0.36, 0), 0.42, iron, Vector3(1.0, 0.82, 1.0), 16)
	torus(at + cz + Vector3(0, 0.66, 0), 0.32, 0.4, iron, Vector3.ZERO, 16)
	for k in 3:
		var a := TAU * k / 3.0
		cyl(at + cz + Vector3(cos(a) * 0.28, 0.06, sin(a) * 0.28), 0.03, 0.05, 0.14, iron, 6)
	cyl(at + cz + Vector3(0, 0.64, 0), 0.31, 0.31, 0.03, glowmat(GREEN, 5.0), 16, Vector3.ZERO, false)
	# a ladle leaning in it, a broom in the corner
	tube(at, [cz + Vector3(0.1, 0.55, 0.05), cz + Vector3(0.36, 1.05, 0.2)], [0.02, 0.02], shelf, 5, false)
	tube(at, [Vector3(1.55, 1.83, -1.0), Vector3(1.45, 3.2, -1.15)], [0.025, 0.025], shelf, 5)
	cyl(at + Vector3(1.56, 1.98, -0.98), 0.03, 0.14, 0.34, mat(Color("#8A7040"), Color("#B09050"), 0, 9, 0.95), 8, Vector3(0.08, 0, -0.06))
	# the little table under the window (Shadow Wanda stands on it), top at local y 2.6
	box(at + Vector3(-0.8, 2.585, 0.62), Vector3(0.7, 0.05, 0.5), shelf, Vector3.ZERO, 0.02)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(at + Vector3(-0.8 + sx * 0.3, 2.2, 0.62 + sz * 0.2), Vector3(0.05, 0.76, 0.05), shelf, Vector3.ZERO, 0.01)
	# a green line of light under the door
	box(at + Vector3(0.9, 1.875, 1.37), Vector3(0.86, 0.025, 0.02), glowmat(GREEN, 3.5), Vector3.ZERO, 0.005, false)
	_room_light(at)
	_shutters(at, wall_m)

## The moving and glowing parts: not merged (kept as their own nodes).
func _room_light(at: Vector3) -> void:
	var P = load("res://cine/cine_props.gd")
	room_lamp = OmniLight3D.new()
	room_lamp.light_color = GREEN
	room_lamp.light_energy = 2.6
	room_lamp.omni_range = 4.0
	room_lamp.omni_attenuation = 1.2
	room_lamp.position = at + Vector3(-0.55, 2.7, -0.45)
	add_child(room_lamp)
	var holder := Node3D.new()
	holder.set_meta("keep", true)
	add_child(holder)
	win_glow = P.halo(holder, at + Vector3(-0.8, 3.15, -0.95), 2.4, GREEN, 1.1, 0.0)
	out_glow = P.halo(holder, at + Vector3(-0.8, 3.2, 1.75), 2.6, GREEN, 0.45, 0.0)
	leak = P.halo(holder, at + Vector3(-0.8, 3.2, 1.56), 1.2, GREEN, 0.0, 1.0)
	steam = _wisps(at + Vector3(-0.55, 2.55, -0.45), Vector3(0.28, 0.05, 0.28), Color(0.6, 1.0, 0.5, 0.35), 0.28, 16, 2.4)
	smoke = _wisps(at + Vector3(1.41, 6.2, -0.5), Vector3(0.1, 0.05, 0.1), Color(0.55, 0.9, 0.5, 0.22), 0.6, 18, 4.5)
	smoke.gravity = Vector3(0.18, 0.32, 0.0)
	_frog(FROG_AT)

## soft rising wisps (cauldron steam, stovepipe smoke)
func _wisps(pos: Vector3, box_e: Vector3, col: Color, sz: float, n: int, life: float) -> CPUParticles3D:
	var P = load("res://cine/cine_props.gd")
	var s := CPUParticles3D.new()
	s.amount = n
	s.lifetime = life
	s.preprocess = life
	s.local_coords = false
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = box_e
	s.direction = Vector3.UP
	s.spread = 12.0
	s.initial_velocity_min = 0.12
	s.initial_velocity_max = 0.3
	s.gravity = Vector3(0, 0.08, 0)
	s.scale_amount_min = 0.6
	s.scale_amount_max = 1.4
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	s.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(col, 0.0), col, Color(col, 0.0)])
	s.color_ramp = ramp
	var q := QuadMesh.new()
	q.size = Vector2(sz, sz)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_texture = P.soft_dot()
	q.material = qm
	s.mesh = q
	s.position = pos
	s.set_meta("keep", true)
	add_child(s)
	return s

## Two shutters on hinges at the window's edges. Open, they hang back against the wall a little
## crooked (as the fight arena's fixed ones do); shut, they meet in the middle.
func _shutters(at: Vector3, wall_m: Material) -> void:
	var plank := mat(Color("#6A5A44"), Color("#9A8462"), at.y + 2.6, at.y + 3.8, 0.9)
	var brace := mat(Color("#3A2C20"), Color("#5A4636"), at.y + 2.6, at.y + 3.8, 0.9)
	var hinge := mat(Color("#2A2624"), Color("#4A4440"), 0, 9, 0.4)
	for side in [-1.0, 1.0]:
		var pv := Node3D.new()
		pv.set_meta("keep", true)
		pv.position = at + Vector3(-0.8 + side * 0.5, 3.2, 1.49)
		add_child(pv)
		var dir: float = -side         # the shutter reaches from its hinge toward the middle
		for k in 3:
			_part(pv, rbox_mesh(Vector3(0.155, 0.88, 0.05), 0.015), plank, Vector3(dir * (0.08 + k * 0.16), _fr.randf_range(-0.02, 0.02), 0.0))
		_part(pv, rbox_mesh(Vector3(0.46, 0.07, 0.04), 0.012), brace, Vector3(dir * 0.24, 0.3, 0.035))
		_part(pv, rbox_mesh(Vector3(0.46, 0.07, 0.04), 0.012), brace, Vector3(dir * 0.24, -0.3, 0.035))
		var zb := _part(pv, rbox_mesh(Vector3(0.62, 0.06, 0.035), 0.012), brace, Vector3(dir * 0.24, 0.0, 0.04))
		zb.rotation.z = 0.98 * side
		for hy in [0.3, -0.3]:
			_part(pv, rbox_mesh(Vector3(0.14, 0.04, 0.02), 0.008), hinge, Vector3(dir * 0.05, hy, 0.06))
		if side < 0.0:
			shutter_l = pv
		else:
			shutter_r = pv
	set_shutters(0.0)

func _part(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi

## 0 = open (back against the wall), 1 = shut. Past 1 is an overshoot (the slam's rebound).
func set_shutters(k: float) -> void:
	_shut = k
	if shutter_l == null:
		return
	# open: swung out and back to about 160 degrees, a little crooked, like the fight arena's
	shutter_l.rotation = Vector3(0, lerpf(-PI * 0.9, 0.0, k), lerpf(0.05, 0.0, clampf(k, 0.0, 1.0)))
	shutter_r.rotation = Vector3(0, lerpf(PI * 0.86, 0.0, k), lerpf(-0.12, 0.0, clampf(k, 0.0, 1.0)))
	var shut := clampf(k, 0.0, 1.0)
	_set_halo(win_glow, lerpf(1.1, 0.0, shut))
	_set_halo(out_glow, lerpf(0.45, 0.1, shut))
	_set_halo(leak, 0.55 * smoothstep(0.85, 1.0, shut))

## the green light through the cracks of the shut shutters: 0..1 (the cauldron pulses behind them)
func leak_k(k: float) -> void:
	_set_halo(leak, 0.55 * k * smoothstep(0.85, 1.0, clampf(_shut, 0.0, 1.0)))
	if room_lamp:
		room_lamp.light_energy = 2.6 * (0.6 + 0.4 * k)

func get_shutters() -> float:
	return _shut

## The slam: a quick swing in, a little bounce off the frame. Returns the tween (the caller owns it).
func slam(tw: Tween, dur := 0.2) -> Tween:
	tw.tween_method(set_shutters, _shut, 1.0, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_method(set_shutters, 1.0, 0.94, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(set_shutters, 0.94, 1.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	return tw

## the room's light: 1 full, 0 dark (the cauldron flares and dims)
func room(k: float) -> void:
	if room_lamp:
		room_lamp.light_energy = 2.6 * k
	_set_halo(win_glow, 1.1 * k * (1.0 - clampf(_shut, 0.0, 1.0)))

func _set_halo(h: MeshInstance3D, e: float) -> void:
	if h and h.material_override is ShaderMaterial:
		(h.material_override as ShaderMaterial).set_shader_parameter("energy", e)

## A frog on a lily pad (the croak in shot 1): a round green body, big eyes, and a throat sac
## that puffs up when it croaks.
func _frog(at: Vector3) -> void:
	frog = Node3D.new()
	frog.set_meta("keep", true)
	frog.position = at
	frog.rotation.y = -0.68         # facing the film's first set-up (the camera low on the water, south-west of it)
	add_child(frog)
	var pad := MeshInstance3D.new()
	pad.mesh = _pad()
	pad.material_override = mat(Color("#2E5A26"), Color("#5A8A3A"), -0.3, -0.2, 0.5)
	pad.scale = Vector3.ONE * 0.62
	pad.position = Vector3(0, 0.01, 0)
	frog.add_child(pad)
	var g := mat(Color("#3E7A26"), Color("#86C44A"), at.y, at.y + 0.35, 0.35)
	var belly := mat(Color("#C8C88A"), Color("#E8E0A8"), at.y, at.y + 0.3, 0.5)
	var eye_w := mat(Color("#F2E880"), Color("#FFF4A0"), 0, 1, 0.2)
	var ink := mat(Color("#101010"), Color("#101010"), 0, 1, 0.1)
	_fpart(SphereMesh.new(), 0.17, g, Vector3(0, 0.13, 0), Vector3(1.0, 0.72, 1.15))
	_fpart(SphereMesh.new(), 0.12, g, Vector3(0, 0.22, 0.1), Vector3(1.05, 0.72, 0.95))
	for e in [-1.0, 1.0]:
		_fpart(SphereMesh.new(), 0.05, eye_w, Vector3(e * 0.065, 0.3, 0.13), Vector3.ONE)
		_fpart(SphereMesh.new(), 0.026, ink, Vector3(e * 0.072, 0.31, 0.172), Vector3(1.0, 1.25, 0.6))
		_fpart(SphereMesh.new(), 0.07, g, Vector3(e * 0.15, 0.06, -0.06), Vector3(0.8, 0.5, 1.7))
		_fpart(SphereMesh.new(), 0.04, g, Vector3(e * 0.11, 0.04, 0.15), Vector3(0.9, 0.5, 1.3))
	frog_sac = _fpart(SphereMesh.new(), 0.06, belly, Vector3(0, 0.15, 0.17), Vector3(1.0, 0.6, 0.7))

func _fpart(sm: SphereMesh, r: float, m: Material, pos: Vector3, scl: Vector3) -> MeshInstance3D:
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	var mi := _part(frog, sm, m, pos)
	mi.scale = scl
	return mi

## the frog croaks: its throat puffs up and down (the caller plays the sound)
func croak(tw: Tween) -> void:
	tw.tween_property(frog_sac, "scale", Vector3(2.3, 1.9, 1.9), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(frog_sac, "scale", Vector3(1.0, 0.6, 0.7), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
