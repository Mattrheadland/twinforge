## Inside Wicked Wanda's shack, at night, for "Wanda's Message" (locked script scene
## wanda_message, card lore_wanda; cine/styles/arrival_lore_wanda.gd). Self-contained: the whole
## room is built in code (own work, no art files), far from the bog arena, so neither is ever
## drawn from the other.
##
##   ShackSet    a one-room cottage under a pitched roof: plank floor, plank walls, rafters and
##               a ridge beam, a back window with a cross of mullions and dusty glass, the door
##               on the left wall standing open on the bog. Wanda's things, all left as they
##               were the night she was taken: the cold cauldron on its stone hearth (dead logs
##               and grey ash under it, its lid propped between the rim and a stool), shelves of
##               dusty jars and books, a table with an open spell book, an unlit candle and a
##               cold cup of tea, her broom by the door and an empty hat peg, dried herbs
##               hanging from the beams, a faded rag rug, cobwebs in the corners and on the
##               cauldron's handle. Out of the window and the door: the night over the bog (a
##               big dome: stars, thin moonlit clouds, a cypress treeline, mist on the water)
##               and, far off in the sky, the dark arc of the Star Bridge, every star lamp on it
##               dead (it only lights up when the Forge Star is whole).
##
## Light without engine lights or shadow maps (the iPhone, Compatibility): the room's surfaces
## light themselves (cine/shaders/wanda_shack.gdshader): the moon through the window (each point
## traces back to the window, so the patch on the floor and the cross of the mullions are real),
## a cool glow through the door, the cauldron's green and Pip's gold as soft fake point lights,
## and a beam of moonlight with dust drifting in it. Only the toys take real lights: a dim cool
## moon (one directional light, no shadow) and one green omni light for the brew.
##
## Cost: room 1 draw (every plank, stone, jar's contents, the table and its things merged), lid 1,
## brew 1, glass 1, cobwebs 1, moonbeam 1, dust 1, the night dome 1, the Star Bridge 1 (arc,
## rail, dead lamps and the mountain under its foot), its far glow 1, the brew's glow 1 and
## bubbles and steam 2. About 13 draws.
##
## Using it (arrival_lore_wanda.gd does this):
##   var shack = load("res://cine/sets/wanda_shack.gd").make(p.world)   # built at AT, hidden
##   Shack.room_on(style, true)     # hides the arena's lights, sets the room's air
##   shack.at(Vector3(...))         # a point in the room (room space) in world space
extends RefCounted

const Props := preload("res://cine/cine_props.gd")
const G := preload("res://cine/sets/gloom.gd")   # its mesh builders (tri, tubes, lathes, particles)
const SHACK := preload("res://cine/shaders/wanda_shack.gdshader")
const NIGHT := preload("res://cine/shaders/wanda_night.gdshader")
const BREW := preload("res://cine/shaders/wanda_brew.gdshader")
const SHAFT := preload("res://cine/shaders/shaft.gdshader")
const SELF := "res://cine/sets/wanda_shack.gd"

## where the room stands in the film's world: far from the bog arena (origin) and the Gloom
## (x -800); the camera sees 400 m
const AT := Vector3(520, 0, 0)

# the room (room space: floor at y 0, the back wall at z -1.9, the door in the left wall)
const X0 := -2.3
const X1 := 2.3
const Z0 := -1.9          # back wall (the window)
const Z1 := 1.9           # front wall
const EAVE := 1.75
const RIDGE := 2.6
const WIN := Vector4(0.05, 0.75, 0.8, 1.5)    # the window's opening in the back wall: x0, x1, y0, y1
const DOOR_Z := Vector2(0.4, 1.2)             # the door's opening in the left wall (z from, to)
const DOOR_H := 1.3
const CAULDRON := Vector3(-0.55, 0, -0.85)    # the cauldron's centre on the hearth
const RIM_H := 0.56                           # the cauldron's rim
const BREW_H := 0.47                          # the brew's surface inside it
const STOOL := Vector3(0.13, 0, -0.52)        # the stool beside it (the lid leans on it)
const TABLE := Vector3(1.2, 0, 0.95)
const MOON_AT := Vector3(0.25, 0.62, -0.78)   # toward the moon (high over the window)
const EYE := Vector3(0.2, 0.55, 0.6)          # a toy's eye in the room, for placing the Star Bridge

static func make(parent: Node3D) -> Node3D:
	var s := ShackSet.new()
	s.name = "WandaShack"
	parent.add_child(s)
	s.global_position = AT
	s.build()
	s.visible = false
	return s

## The room's air on (or the arena's back): the arena's sun and fill off, its rim lights turned
## cool, no fog, a deep blue ambient for the toys, the room's own moon on. Saves the arena's
## values the first time and puts them back when turned off.
static func room_on(st, on: bool) -> void:
	var s = st.shack
	if s == null:
		return
	var arena = st.arena
	var env: Environment = arena.env
	if on:
		if not s.has_meta("env"):
			s.set_meta("env", {"fog": env.fog_enabled, "amb_c": env.ambient_light_color, "amb_e": env.ambient_light_energy,
				"exp": env.tonemap_exposure, "sun": arena.sun.visible, "fill": arena.fill.visible if arena.fill else false})
		arena.sun.visible = false
		if arena.fill:
			arena.fill.visible = false
		env.fog_enabled = false
		env.ambient_light_color = Color(0.22, 0.27, 0.48)
		env.ambient_light_energy = 0.9
		env.tonemap_exposure = 1.0
		for c in arena.get_children():
			if c is DirectionalLight3D and c != arena.sun and c != arena.fill:
				c.light_color = Color(0.55, 0.68, 1.0)
				c.light_energy = 1.2
		s.moon.visible = true
		s.visible = true
	else:
		s.visible = false
		s.moon.visible = false
		if s.has_meta("env"):
			var e: Dictionary = s.get_meta("env")
			env.fog_enabled = e.fog
			env.ambient_light_color = e.amb_c
			env.ambient_light_energy = e.amb_e
			env.tonemap_exposure = e.exp
			arena.sun.visible = e.sun
			if arena.fill:
				arena.fill.visible = e.fill
			s.remove_meta("env")

static func _col(st: SurfaceTool, c: Color) -> void:
	st.set_color(c)
	st.set_meta("c", c)

## a box (centre, size, turned by `b`) into `st`, flat-shaded, in the current colour
static func box(st: SurfaceTool, c: Vector3, size: Vector3, b := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var ax := [b.x, b.y, b.z]
	for i in 3:
		for sgn in [-1.0, 1.0]:
			var n: Vector3 = ax[i] * sgn
			var u: Vector3 = ax[(i + 1) % 3]
			var v: Vector3 = ax[(i + 2) % 3]
			var hu: float = h[(i + 1) % 3]
			var hv: float = h[(i + 2) % 3]
			var f: Vector3 = c + n * h[i]
			var q := [f - u * hu - v * hv, f + u * hu - v * hv, f + u * hu + v * hv, f - u * hu + v * hv]
			G.tri(st, q[0], q[1], q[2], n)
			G.tri(st, q[0], q[2], q[3], n)

## a round rod from a to b (radius r0 at a, r1 at b), capped
static func rod(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1 := -1.0, seg := 8) -> void:
	if r1 < 0.0:
		r1 = r0
	G.ttube_into(st, [a, a, b, b], [0.0, r0, r1, 0.0], seg)

## a lathe (profile of Vector2(height, radius), bottom to top faces out) at `at`
static func lathe(st: SurfaceTool, prof: Array, at: Vector3, seg := 18, b := Basis.IDENTITY) -> void:
	G.lathe_y_into(st, prof, at, seg, b)

## a flat quad a b c d, facing `out`
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	G.tri(st, a, b, c, out)
	G.tri(st, a, c, d, out)

# ================================================================== the room

class ShackSet extends Node3D:
	var room_m: ShaderMaterial        # every surface of the room (wanda_shack.gdshader)
	var room_mi: MeshInstance3D
	var lid: Node3D                   # the cauldron's lid (lid_k moves it)
	var lid_rest: Transform3D         # propped between the rim and the stool
	var lid_shut: Transform3D         # flat on the rim
	var brew: MeshInstance3D
	var brew_m: ShaderMaterial
	var brew_halo: MeshInstance3D     # the green glow over the cauldron
	var bubbles: CPUParticles3D
	var steam: CPUParticles3D
	var glass_mi: MeshInstance3D
	var webs_mi: MeshInstance3D
	var beam: MeshInstance3D
	var beam_m: ShaderMaterial
	var dust: CPUParticles3D
	var dome: MeshInstance3D
	var dome_m: ShaderMaterial
	var bridge: MeshInstance3D        # the Star Bridge far off in the sky, dark
	var bridge_mid := Vector3.ZERO    # the middle of its arc (room space)
	var rip: MeshInstance3D           # the faint purple glow at its far end
	var moon: DirectionalLight3D      # the toys' moonlight (the room lights itself)
	var green: OmniLight3D            # the brew's green light on the toys
	var bubble := 0.0:                # 0 cold and still .. 1 bubbling, glowing green
		set(v):
			bubble = v
			_brew_paint()
	var vision := 0.0:                # the brew's middle clears to the Gloom's red glow
		set(v):
			vision = v
			if brew_m:
				brew_m.set_shader_parameter("vision", v)
	var lid_k := 0.0:                 # 0 propped open .. 1 shut on the rim
		set(v):
			lid_k = v
			_lid_place()
	var pip_node: Node3D              # Pip, for its glow on the walls (set by the film)
	var pip_e := 0.0                  # how much of Pip's glow the walls take
	var _t := 0.0

	## a point in the room (room space) in world space
	func at(v: Vector3) -> Vector3:
		return to_global(v)

	func build() -> void:
		room_m = ShaderMaterial.new()
		room_m.shader = SHACK
		room_m.set_shader_parameter("noise", Props.noise())
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_floor(st)
		_walls(st)
		_window(st)
		_door(st)
		_roof(st)
		_hearth(st)
		_cauldron(st)
		_stool(st)
		_shelves(st)
		_table(st)
		_corner_things(st)
		_rug(st)
		_herbs(st)
		room_mi = G.mi(self, G.commit(st), room_m)
		_lid()
		_brew()
		_glass()
		_webs()
		_beam()
		_night()
		_bridge()
		_lights()
		_air()

	# ---------------------------------------------------------------- floor, walls, roof

	func _floor(st: SurfaceTool) -> void:
		var M = load(SELF)
		var rng := RandomNumberGenerator.new()
		rng.seed = 21
		var z := Z0
		while z < Z1 - 0.01:
			var w := minf(rng.randf_range(0.2, 0.27), Z1 - z)
			var tone := rng.randf_range(0.85, 1.1)
			M._col(st, Color(0.3 * tone, 0.205 * tone, 0.135 * tone, 0.0))
			# planks in two lengths, the joins staggered
			var cut := rng.randf_range(-1.2, 1.2)
			M.box(st, Vector3((X0 + cut) * 0.5, -0.02 + rng.randf_range(-0.004, 0.004), z + w * 0.5), Vector3(cut - X0 - 0.01, 0.04, w - 0.012))
			M.box(st, Vector3((cut + X1) * 0.5, -0.02 + rng.randf_range(-0.004, 0.004), z + w * 0.5), Vector3(X1 - cut - 0.01, 0.04, w - 0.012))
			z += w
		# the dark gaps between them
		M._col(st, Color(0.05, 0.035, 0.03, 0.6))
		M.box(st, Vector3(0, -0.035, 0), Vector3(X1 - X0, 0.02, Z1 - Z0))

	## the wall's top at z (the gable walls follow the roof)
	func _top(z: float) -> float:
		return EAVE + (RIDGE - EAVE) * (1.0 - absf(z) / Z1)

	func _walls(st: SurfaceTool) -> void:
		var M = load(SELF)
		var rng := RandomNumberGenerator.new()
		rng.seed = 33
		var t := 0.07
		# back wall (with the window) and front wall: upright planks
		for wz in [Z0 - t * 0.5, Z1 + t * 0.5]:
			var x := X0
			while x < X1 - 0.01:
				var w := minf(rng.randf_range(0.17, 0.24), X1 - x)
				var tone := rng.randf_range(0.82, 1.08)
				M._col(st, Color(0.33 * tone, 0.235 * tone, 0.16 * tone, 0.2))
				var cx := x + w * 0.5
				var in_win: bool = wz < 0.0 and cx > WIN.x - 0.05 and cx < WIN.y + 0.05
				if in_win:
					M.box(st, Vector3(cx, WIN.z * 0.5, wz), Vector3(w - 0.01, WIN.z, t))
					M.box(st, Vector3(cx, (WIN.w + EAVE) * 0.5, wz), Vector3(w - 0.01, EAVE - WIN.w, t))
				else:
					M.box(st, Vector3(cx, EAVE * 0.5, wz), Vector3(w - 0.01, EAVE, t))
				x += w
		# the gable walls (left with the door, right with the shelves): upright planks to the roof
		for wx in [X0 - t * 0.5, X1 + t * 0.5]:
			var z := Z0
			while z < Z1 - 0.01:
				var w := minf(rng.randf_range(0.17, 0.24), Z1 - z)
				var tone := rng.randf_range(0.82, 1.08)
				M._col(st, Color(0.32 * tone, 0.23 * tone, 0.155 * tone, 0.2))
				var cz := z + w * 0.5
				var h := _top(cz)
				var in_door: bool = wx < 0.0 and cz > DOOR_Z.x - 0.02 and cz < DOOR_Z.y + 0.02
				if in_door:
					M.box(st, Vector3(wx, (DOOR_H + h) * 0.5, cz), Vector3(t, h - DOOR_H, w - 0.01))
				else:
					M.box(st, Vector3(wx, h * 0.5, cz), Vector3(t, h, w - 0.01))
				z += w
		# corner posts and a sill beam round the foot of the walls
		M._col(st, Color(0.24, 0.17, 0.11, 0.2))
		for cx in [X0 + 0.06, X1 - 0.06]:
			for cz in [Z0 + 0.06, Z1 - 0.06]:
				M.box(st, Vector3(cx, EAVE * 0.5, cz), Vector3(0.12, EAVE, 0.12))
		M._col(st, Color(0.22, 0.155, 0.1, 0.0))
		M.box(st, Vector3(0, 0.05, Z0 + 0.04), Vector3(X1 - X0, 0.1, 0.06))
		M.box(st, Vector3(0, 0.05, Z1 - 0.04), Vector3(X1 - X0, 0.1, 0.06))
		M._col(st, Color(0.22, 0.155, 0.1, 0.4))
		M.box(st, Vector3(X1 - 0.04, 0.05, 0), Vector3(0.06, 0.1, Z1 - Z0))
		M.box(st, Vector3(X0 + 0.04, 0.05, (Z0 + DOOR_Z.x) * 0.5), Vector3(0.06, 0.1, DOOR_Z.x - Z0))
		M.box(st, Vector3(X0 + 0.04, 0.05, (DOOR_Z.y + Z1) * 0.5), Vector3(0.06, 0.1, Z1 - DOOR_Z.y))

	func _window(st: SurfaceTool) -> void:
		var M = load(SELF)
		var wz := Z0 - 0.035
		var cx := (WIN.x + WIN.y) * 0.5
		var cy := (WIN.z + WIN.w) * 0.5
		M._col(st, Color(0.27, 0.19, 0.12, 0.2))
		# the frame round the opening, standing a little proud inside
		M.box(st, Vector3(WIN.x - 0.035, cy, wz + 0.02), Vector3(0.07, WIN.w - WIN.z + 0.14, 0.11))
		M.box(st, Vector3(WIN.y + 0.035, cy, wz + 0.02), Vector3(0.07, WIN.w - WIN.z + 0.14, 0.11))
		M._col(st, Color(0.27, 0.19, 0.12, 0.0))
		M.box(st, Vector3(cx, WIN.w + 0.035, wz + 0.02), Vector3(WIN.y - WIN.x + 0.14, 0.07, 0.11))
		# the sill, deeper, with a few things left on it
		M.box(st, Vector3(cx, WIN.z - 0.025, wz + 0.06), Vector3(WIN.y - WIN.x + 0.22, 0.05, 0.2))
		# the cross of mullions (win_cross in the shader is half their width)
		M._col(st, Color(0.25, 0.175, 0.11, 0.2))
		M.box(st, Vector3(cx, cy, wz), Vector3(0.044, WIN.w - WIN.z, 0.05))
		M._col(st, Color(0.25, 0.175, 0.11, 0.0))
		M.box(st, Vector3(cx, cy, wz), Vector3(WIN.y - WIN.x, 0.044, 0.05))
		# on the sill: a little dead plant in a pot and a stub of candle
		M._col(st, Color(0.42, 0.25, 0.17, 0.6))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.04), Vector2(0.07, 0.05), Vector2(0.08, 0.055), Vector2(0.08, 0.0)], Vector3(WIN.x + 0.12, WIN.z, wz + 0.08), 10)
		M._col(st, Color(0.22, 0.2, 0.14, 1.0))
		for k in 4:
			var a := TAU * float(k) / 4.0 + 0.3
			var d := Vector3(cos(a) * 0.05, 0.12, sin(a) * 0.05)
			var base := Vector3(WIN.x + 0.12, WIN.z + 0.07, wz + 0.08)
			M.rod(st, base, base + d + Vector3(0, 0, 0), 0.006, 0.002, 4)
			M.rod(st, base + d, base + d * 1.2 + Vector3(sin(a) * 0.04, -0.05, cos(a) * 0.04), 0.003, 0.001, 4)
		M._col(st, Color(0.78, 0.74, 0.62, 1.0))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.022), Vector2(0.05, 0.022), Vector2(0.05, 0.0)], Vector3(WIN.y - 0.1, WIN.z, wz + 0.08), 8)

	func _door(st: SurfaceTool) -> void:
		var M = load(SELF)
		var wx := X0 - 0.035
		var cz := (DOOR_Z.x + DOOR_Z.y) * 0.5
		M._col(st, Color(0.26, 0.18, 0.115, 0.2))
		M.box(st, Vector3(wx + 0.01, DOOR_H * 0.5, DOOR_Z.x - 0.04), Vector3(0.11, DOOR_H, 0.08))
		M.box(st, Vector3(wx + 0.01, DOOR_H * 0.5, DOOR_Z.y + 0.04), Vector3(0.11, DOOR_H, 0.08))
		M._col(st, Color(0.26, 0.18, 0.115, 0.4))
		M.box(st, Vector3(wx + 0.01, DOOR_H + 0.04, cz), Vector3(0.11, 0.08, DOOR_Z.y - DOOR_Z.x + 0.16))
		M.box(st, Vector3(wx + 0.01, 0.015, cz), Vector3(0.13, 0.03, DOOR_Z.y - DOOR_Z.x))
		# the door itself, swung wide open outward on its hinges at the front side
		var hinge := Vector3(X0 - 0.07, 0, DOOR_Z.y)
		var b := Basis(Vector3.UP, deg_to_rad(-105.0))
		var w := DOOR_Z.y - DOOR_Z.x - 0.02
		for i in 4:
			var tone := 0.9 + 0.06 * float(i % 2)
			M._col(st, Color(0.3 * tone, 0.21 * tone, 0.14 * tone, 0.2))
			var lz := -w + (float(i) + 0.5) * w / 4.0
			M.box(st, hinge + b * Vector3(-0.02, DOOR_H * 0.5 - 0.02, lz), Vector3(0.04, DOOR_H - 0.04, w / 4.0 - 0.008), b)
		M._col(st, Color(0.24, 0.165, 0.105, 0.4))
		for y in [0.25, 1.0]:
			M.box(st, hinge + b * Vector3(-0.05, y, -w * 0.5), Vector3(0.025, 0.09, w - 0.04), b)
		M._col(st, Color(0.12, 0.12, 0.13, 0.8))
		for y in [0.25, 1.0]:
			M.box(st, hinge + b * Vector3(-0.06, y, -0.12), Vector3(0.01, 0.05, 0.26), b)
		M.rod(st, hinge + b * Vector3(-0.07, 0.62, -w + 0.08), hinge + b * Vector3(-0.07, 0.62, -w + 0.08) + b * Vector3(-0.05, 0, 0), 0.012, 0.016, 6)
		# the stoop outside, and a step down to the boardwalk
		M._col(st, Color(0.24, 0.17, 0.11, 0.4))
		M.box(st, Vector3(X0 - 0.45, -0.04, cz), Vector3(0.8, 0.06, 1.3))
		M.box(st, Vector3(X0 - 1.0, -0.24, cz), Vector3(0.4, 0.06, 1.1))

	func _roof(st: SurfaceTool) -> void:
		var M = load(SELF)
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		var slope := atan2(RIDGE - EAVE, Z1)
		var run := sqrt(Z1 * Z1 + (RIDGE - EAVE) * (RIDGE - EAVE))
		# the boards under the roof, running along X, both slopes
		for side in [-1.0, 1.0]:
			var b := Basis(Vector3(1, 0, 0), side * slope)
			var s := 0.0
			while s < run - 0.01:
				var w := minf(rng.randf_range(0.16, 0.22), run - s)
				var k := (s + w * 0.5) / run
				var p := Vector3(0, EAVE + (RIDGE - EAVE) * k + 0.07, side * Z1 * (1.0 - k))
				var tone := rng.randf_range(0.75, 1.0)
				M._col(st, Color(0.26 * tone, 0.185 * tone, 0.125 * tone, 0.0))
				M.box(st, p, Vector3(X1 - X0 + 0.2, 0.035, w - 0.008), b)
				s += w
		# rafters following the slopes, a ridge beam, two tie beams across the room
		M._col(st, Color(0.21, 0.145, 0.095, 0.4))
		for rx in [-1.9, -0.95, 0.0, 0.95, 1.9]:
			for side in [-1.0, 1.0]:
				var b := Basis(Vector3(1, 0, 0), side * slope)
				M.box(st, Vector3(rx, (EAVE + RIDGE) * 0.5 - 0.01, side * Z1 * 0.5), Vector3(0.08, 0.1, run), b)
		M._col(st, Color(0.2, 0.14, 0.09, 0.0))
		M.box(st, Vector3(0, RIDGE - 0.05, 0), Vector3(X1 - X0, 0.12, 0.12))
		M._col(st, Color(0.21, 0.145, 0.095, 0.4))
		for tx in [-1.2, 1.2]:
			M.box(st, Vector3(tx, EAVE - 0.06, 0), Vector3(0.1, 0.12, Z1 - Z0))
		# wall plates along the top of the long walls
		M._col(st, Color(0.21, 0.145, 0.095, 0.0))
		for wz in [Z0 + 0.04, Z1 - 0.04]:
			M.box(st, Vector3(0, EAVE - 0.04, wz), Vector3(X1 - X0, 0.08, 0.1))

	# ---------------------------------------------------------------- the hearth and cauldron

	func _hearth(st: SurfaceTool) -> void:
		var M = load(SELF)
		var rng := RandomNumberGenerator.new()
		rng.seed = 55
		var c := CAULDRON
		# a round stone hearth: a ring of rough stones round a flat slab
		M._col(st, Color(0.3, 0.295, 0.29, 0.6))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.5), Vector2(0.035, 0.5), Vector2(0.045, 0.0)], c, 20)
		for k in 13:
			var a := TAU * float(k) / 13.0 + rng.randf_range(-0.08, 0.08)
			var r := 0.56 + rng.randf_range(-0.02, 0.03)
			var tone := rng.randf_range(0.8, 1.15)
			M._col(st, Color(0.33 * tone, 0.32 * tone, 0.31 * tone, 0.6))
			var sz := Vector3(rng.randf_range(0.17, 0.24), rng.randf_range(0.07, 0.11), rng.randf_range(0.12, 0.16))
			M.box(st, c + Vector3(cos(a) * r, sz.y * 0.5, sin(a) * r), sz, Basis(Vector3.UP, -a + rng.randf_range(-0.2, 0.2)) * Basis(Vector3(1, 0, 0), rng.randf_range(-0.08, 0.08)))
		# grey ash and the burnt ends of the last fire
		M._col(st, Color(0.36, 0.35, 0.34, 1.0))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.3), Vector2(0.02, 0.22), Vector2(0.05, 0.08), Vector2(0.055, 0.0)], c + Vector3(0, 0.035, 0), 14)
		M._col(st, Color(0.07, 0.06, 0.055, 0.0))
		for k in 3:
			var a := TAU * float(k) / 3.0 + 0.5
			var o := Vector3(cos(a), 0, sin(a))
			M.rod(st, c + o * 0.3 + Vector3(0, 0.08, 0), c - o * 0.05 + Vector3(0, 0.1, 0), 0.035, 0.03, 7)
		# a little pile of split logs by the hearth, never burnt
		for k in 4:
			var tone := 0.8 + 0.1 * float(k % 2)
			M._col(st, Color(0.38 * tone, 0.27 * tone, 0.18 * tone, 0.0))
			var y := 0.045 + (0.08 if k == 3 else 0.0)
			var zz := -1.65 + float(k % 3) * 0.09 + (0.045 if k == 3 else 0.0)
			M.rod(st, Vector3(-1.95, y, zz), Vector3(-1.45, y, zz + 0.02), 0.045, 0.045, 7)

	func _cauldron(st: SurfaceTool) -> void:
		var M = load(SELF)
		var c := CAULDRON
		var iron := Color(0.2, 0.2, 0.22, 0.8)
		M._col(st, iron)
		# three stubby legs
		for k in 3:
			var a := TAU * float(k) / 3.0 + 0.2
			var o := Vector3(cos(a), 0, sin(a))
			M.rod(st, c + o * 0.2 + Vector3(0, 0.15, 0), c + o * 0.27 + Vector3(0, 0.035, 0), 0.04, 0.03, 6)
			M.box(st, c + o * 0.275 + Vector3(0, 0.02, 0), Vector3(0.09, 0.04, 0.09), Basis(Vector3.UP, -a))
		# the pot: a fat round belly up to a thick rolled rim (outside), then its inner wall
		M.lathe(st, [Vector2(0.09, 0.0), Vector2(0.09, 0.13), Vector2(0.12, 0.24), Vector2(0.19, 0.33), Vector2(0.29, 0.37),
			Vector2(0.39, 0.355), Vector2(0.47, 0.31), Vector2(0.51, 0.295), Vector2(0.53, 0.315), Vector2(RIM_H, 0.33), Vector2(RIM_H + 0.012, 0.31)], c, 24)
		M._col(st, Color(0.08, 0.08, 0.085, 0.8))
		M.lathe(st, [Vector2(RIM_H + 0.012, 0.31), Vector2(RIM_H - 0.005, 0.285), Vector2(BREW_H - 0.04, 0.275)], c, 24)
		# two lugs and the bail handle lying over to the back, a cobweb strung from it
		M._col(st, iron)
		for sx in [-1.0, 1.0]:
			M.box(st, c + Vector3(sx * 0.34, RIM_H - 0.05, 0), Vector3(0.05, 0.08, 0.06))
		var pts := []
		for i in 13:
			var a := PI * float(i) / 12.0
			var v := Vector3(cos(a) * 0.36, sin(a) * 0.36, 0)
			v = Basis(Vector3(1, 0, 0), -1.05) * v
			pts.append(c + Vector3(0, RIM_H - 0.04, 0) + v)
		var rads := []
		for i in 13:
			rads.append(0.014)
		G.ttube_into(st, pts, rads, 6)
		# a ladle hooked over the rim
		M._col(st, Color(0.17, 0.17, 0.19, 0.8))
		M.rod(st, c + Vector3(0.21, RIM_H + 0.01, 0.18), c + Vector3(0.36, RIM_H + 0.26, 0.31), 0.012, 0.01, 5)
		M.rod(st, c + Vector3(0.36, RIM_H + 0.26, 0.31), c + Vector3(0.39, RIM_H + 0.22, 0.34), 0.01, 0.008, 5)

	func _stool(st: SurfaceTool) -> void:
		var M = load(SELF)
		var s := STOOL
		M._col(st, Color(0.36, 0.26, 0.17, 0.4))
		M.lathe(st, [Vector2(0.35, 0.0), Vector2(0.35, 0.17), Vector2(0.39, 0.18), Vector2(0.4, 0.0)], s, 14)
		M._col(st, Color(0.31, 0.22, 0.145, 0.2))
		for k in 3:
			var a := TAU * float(k) / 3.0 + 0.5
			var o := Vector3(cos(a), 0, sin(a))
			M.rod(st, s + o * 0.1 + Vector3(0, 0.35, 0), s + o * 0.16, 0.02, 0.018, 6)

	# ---------------------------------------------------------------- shelves, table, things

	func _shelves(st: SurfaceTool) -> void:
		var M = load(SELF)
		var rng := RandomNumberGenerator.new()
		rng.seed = 67
		var x := X1 - 0.13
		var z0 := -1.55
		var z1 := 0.45
		for y in [0.5, 0.9, 1.3]:
			M._col(st, Color(0.33, 0.235, 0.155, 0.4))
			M.box(st, Vector3(x, y, (z0 + z1) * 0.5), Vector3(0.26, 0.035, z1 - z0))
			M._col(st, Color(0.28, 0.2, 0.13, 0.2))
			for bz in [z0 + 0.12, z1 - 0.12]:
				M.box(st, Vector3(X1 - 0.03, y - 0.07, bz), Vector3(0.05, 0.14, 0.04))
			# what's on it: jars (the glass is its own mesh; here the stuff inside, the corks and
			# labels), books, a little dried pumpkin
			var z := z0 + 0.08
			while z < z1 - 0.1:
				var kind := rng.randi() % 7
				if kind < 4:
					var r := rng.randf_range(0.045, 0.07)
					var h := rng.randf_range(0.11, 0.2)
					var stuff: Color = [Color(0.3, 0.16, 0.36), Color(0.5, 0.33, 0.1), Color(0.2, 0.33, 0.16), Color(0.42, 0.12, 0.1), Color(0.55, 0.52, 0.4)][rng.randi() % 5]
					var fillk := rng.randf_range(0.3, 0.8)
					M._col(st, Color(stuff.r, stuff.g, stuff.b, 1.0))
					M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, r - 0.006), Vector2(h * fillk, r - 0.006), Vector2(h * fillk, 0.0)], Vector3(x, y + 0.02, z + r), 10)
					M._col(st, Color(0.5, 0.38, 0.25, 0.2))
					M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, r * 0.55), Vector2(0.035, r * 0.6), Vector2(0.035, 0.0)], Vector3(x, y + 0.02 + h, z + r), 8)
					M._col(st, Color(0.72, 0.66, 0.52, 1.0))
					M.box(st, Vector3(x - r - 0.001, y + 0.02 + h * 0.45, z + r), Vector3(0.004, h * 0.32, r * 1.1))
					_jars.append([Vector3(x, y + 0.02, z + r), r, h])
					z += r * 2.0 + rng.randf_range(0.015, 0.05)
				elif kind < 6:
					var n := rng.randi_range(2, 4)
					for i in n:
						var bw := rng.randf_range(0.035, 0.055)
						var bh := rng.randf_range(0.15, 0.23)
						var bc: Color = [Color(0.36, 0.13, 0.12), Color(0.15, 0.2, 0.32), Color(0.18, 0.27, 0.16), Color(0.33, 0.25, 0.14)][rng.randi() % 4]
						M._col(st, Color(bc.r, bc.g, bc.b, 1.0))
						var lean := 0.0 if i < n - 1 else 0.18
						M.box(st, Vector3(x + 0.01, y + 0.02 + bh * 0.5, z + bw * 0.5), Vector3(0.17, bh, bw), Basis(Vector3(1, 0, 0), lean))
						z += bw + 0.004
					z += rng.randf_range(0.02, 0.06)
				else:
					M._col(st, Color(0.5, 0.32, 0.14, 1.0))
					M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.05), Vector2(0.03, 0.075), Vector2(0.07, 0.07), Vector2(0.1, 0.03), Vector2(0.105, 0.0)], Vector3(x, y + 0.02, z + 0.08), 12, Basis.IDENTITY.scaled(Vector3(1.0, 0.9, 1.0)))
					M._col(st, Color(0.25, 0.22, 0.12, 0.2))
					M.rod(st, Vector3(x, y + 0.115, z + 0.08), Vector3(x + 0.01, y + 0.15, z + 0.085), 0.008, 0.005, 5)
					z += 0.18

	var _jars: Array = []     # [base, radius, height] of each jar, for its glass

	func _table(st: SurfaceTool) -> void:
		var M = load(SELF)
		var t := TABLE
		M._col(st, Color(0.36, 0.255, 0.165, 0.0))
		M.box(st, t + Vector3(0, 0.5, 0), Vector3(0.95, 0.04, 0.6))
		M._col(st, Color(0.3, 0.215, 0.14, 0.2))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				M.box(st, t + Vector3(sx * 0.41, 0.24, sz * 0.24), Vector3(0.05, 0.48, 0.05))
		M._col(st, Color(0.3, 0.215, 0.14, 0.0))
		M.box(st, t + Vector3(0, 0.12, 0.24), Vector3(0.82, 0.04, 0.03))
		M.box(st, t + Vector3(0, 0.12, -0.24), Vector3(0.82, 0.04, 0.03))
		# the open spell book, its pages fanned a little
		var bk := t + Vector3(-0.12, 0.52, 0.02)
		var tb := Basis(Vector3.UP, 0.25)
		M._col(st, Color(0.3, 0.12, 0.2, 1.0))
		M.box(st, bk + tb * Vector3(0, 0.005, 0), Vector3(0.4, 0.01, 0.27), tb)
		M._col(st, Color(0.78, 0.72, 0.58, 1.0))
		for sx in [-1.0, 1.0]:
			M.box(st, bk + tb * Vector3(sx * 0.095, 0.022, 0), Vector3(0.18, 0.025, 0.25), tb * Basis(Vector3(0, 0, 1), sx * -0.08))
		M._col(st, Color(0.3, 0.27, 0.22, 1.0))
		for i in 6:
			for sx in [-1.0, 1.0]:
				M.box(st, bk + tb * Vector3(sx * (0.095 + 0.0), 0.0365 + sx * -0.006, -0.08 + i * 0.03), Vector3(0.14, 0.002, 0.006), tb * Basis(Vector3(0, 0, 1), sx * -0.08))
		# an unlit candle in its dish, and a cold cup of tea on its saucer
		var cd := t + Vector3(0.28, 0.52, -0.14)
		M._col(st, Color(0.22, 0.22, 0.24, 0.8))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.07), Vector2(0.012, 0.075), Vector2(0.016, 0.075), Vector2(0.016, 0.0)], cd, 12)
		M._col(st, Color(0.86, 0.82, 0.7, 1.0))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.025), Vector2(0.15, 0.025), Vector2(0.16, 0.012), Vector2(0.165, 0.0)], cd + Vector3(0, 0.012, 0), 10)
		M._col(st, Color(0.05, 0.05, 0.05, 1.0))
		M.rod(st, cd + Vector3(0, 0.175, 0), cd + Vector3(0.003, 0.2, 0), 0.003, 0.002, 4)
		var cup := t + Vector3(0.3, 0.52, 0.14)
		M._col(st, Color(0.7, 0.75, 0.82, 1.0))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.07), Vector2(0.008, 0.075), Vector2(0.012, 0.0)], cup, 14)
		M.lathe(st, [Vector2(0.012, 0.0), Vector2(0.012, 0.025), Vector2(0.03, 0.035), Vector2(0.07, 0.045), Vector2(0.072, 0.041), Vector2(0.066, 0.039)], cup, 14)
		M._col(st, Color(0.22, 0.13, 0.06, 1.0))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.041), Vector2(0.06, 0.041), Vector2(0.06, 0.0)], cup + Vector3(0, 0.003, 0), 12)
		M._col(st, Color(0.7, 0.75, 0.82, 1.0))
		G.ttube_into(st, G.curve(cup + Vector3(0.045, 0.06, 0), cup + Vector3(0.085, 0.045, 0), cup + Vector3(0.05, 0.025, 0), 6), [0.006, 0.006, 0.006, 0.006, 0.006, 0.006], 5)
		# a quill in a little ink pot
		var ink := t + Vector3(-0.38, 0.52, -0.18)
		M._col(st, Color(0.08, 0.08, 0.12, 0.8))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.03), Vector2(0.03, 0.035), Vector2(0.05, 0.015), Vector2(0.055, 0.0)], ink, 10)
		M._col(st, Color(0.75, 0.72, 0.68, 1.0))
		M.rod(st, ink + Vector3(0, 0.04, 0), ink + Vector3(0.05, 0.24, 0.03), 0.004, 0.012, 5)
		# her chair, pushed back from the table
		var ch := t + Vector3(-0.15, 0, -0.52)
		var cb := Basis(Vector3.UP, 0.35)
		M._col(st, Color(0.33, 0.235, 0.155, 0.0))
		M.box(st, ch + cb * Vector3(0, 0.32, 0), Vector3(0.32, 0.03, 0.3), cb)
		M._col(st, Color(0.3, 0.215, 0.14, 0.2))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				M.box(st, ch + cb * Vector3(sx * 0.13, 0.16, sz * 0.12), Vector3(0.035, 0.32, 0.035), cb)
			M.box(st, ch + cb * Vector3(sx * 0.13, 0.52, -0.13), Vector3(0.035, 0.4, 0.035), cb)
		M._col(st, Color(0.33, 0.235, 0.155, 0.0))
		for y in [0.55, 0.68]:
			M.box(st, ch + cb * Vector3(0, y, -0.13), Vector3(0.28, 0.05, 0.025), cb)

	func _corner_things(st: SurfaceTool) -> void:
		var M = load(SELF)
		# her broom, leaning by the door
		var b0 := Vector3(X0 + 0.18, 0.02, -0.15)
		var b1 := Vector3(X0 + 0.06, 1.25, -0.08)
		M._col(st, Color(0.4, 0.29, 0.18, 0.2))
		M.rod(st, b0 + (b1 - b0) * 0.18, b1, 0.016, 0.014, 6)
		M._col(st, Color(0.55, 0.45, 0.22, 1.0))
		var d := (b1 - b0).normalized()
		G.ttube_into(st, [b0 - d * 0.01, b0, b0 + d * 0.12, b0 + d * 0.24, b0 + d * 0.25], [0.0, 0.11, 0.085, 0.03, 0.0], 10)
		M._col(st, Color(0.3, 0.17, 0.12, 1.0))
		M.rod(st, b0 + d * 0.2, b0 + d * 0.23, 0.04, 0.035, 8)
		# the hat peg by the door: her hat isn't on it
		var pg := Vector3(X0 + 0.5, 1.28, Z1 - 0.05)
		M._col(st, Color(0.28, 0.2, 0.13, 0.0))
		M.box(st, pg + Vector3(0.12, 0, 0.0), Vector3(0.5, 0.07, 0.02))
		M._col(st, Color(0.33, 0.24, 0.16, 0.4))
		for k in 2:
			M.rod(st, pg + Vector3(0.0 + k * 0.24, 0, -0.01), pg + Vector3(0.0 + k * 0.24, 0.04, -0.12), 0.012, 0.016, 6)
		# her shawl still on the second peg
		M._col(st, Color(0.3, 0.2, 0.36, 1.0))
		G.ellipsoid_into(st, Transform3D(Basis(Vector3(0, 0, 1), 0.05), pg + Vector3(0.24, -0.16, -0.08)), Vector3(0.09, 0.2, 0.05), 10, 6)
		# a basket of mushrooms under the window, a bucket by the hearth
		M._col(st, Color(0.45, 0.33, 0.18, 0.4))
		var bs := Vector3(1.05, 0, Z0 + 0.3)
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.13), Vector2(0.12, 0.16), Vector2(0.13, 0.15), Vector2(0.13, 0.0)], bs, 12)
		G.ttube_into(st, G.curve(bs + Vector3(-0.15, 0.12, 0), bs + Vector3(0, 0.4, 0), bs + Vector3(0.15, 0.12, 0), 8), [0.01, 0.01, 0.01, 0.01, 0.01, 0.01, 0.01, 0.01], 5)
		for k in 4:
			var a := TAU * float(k) / 4.0
			var mp := bs + Vector3(cos(a) * 0.07, 0.12, sin(a) * 0.07)
			M._col(st, Color(0.72, 0.68, 0.58, 1.0))
			M.rod(st, mp, mp + Vector3(0, 0.05, 0), 0.012, 0.012, 5)
			M._col(st, Color(0.5, 0.2, 0.14, 1.0))
			G.ellipsoid_into(st, Transform3D(Basis.IDENTITY, mp + Vector3(0, 0.055, 0)), Vector3(0.04, 0.022, 0.04), 8, 4)
		M._col(st, Color(0.22, 0.22, 0.23, 0.8))
		M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.11), Vector2(0.2, 0.13), Vector2(0.2, 0.12), Vector2(0.01, 0.1)], Vector3(-1.5, 0, -0.35), 14)

	func _rug(st: SurfaceTool) -> void:
		var M = load(SELF)
		var c := Vector3(0.35, 0.006, 0.3)
		var rings := [[0.0, Color(0.42, 0.22, 0.2)], [0.25, Color(0.5, 0.42, 0.26)], [0.45, Color(0.3, 0.24, 0.36)], [0.62, Color(0.48, 0.24, 0.2)], [0.8, Color(0.36, 0.3, 0.22)], [1.0, Color(0.3, 0.19, 0.17)]]
		var seg := 28
		var rx := 0.95
		var rz := 0.62
		for i in rings.size() - 1:
			var r0: float = rings[i][0]
			var r1: float = rings[i + 1][0]
			var col: Color = rings[i][1]
			M._col(st, Color(col.r, col.g, col.b, 1.0))
			for j in seg:
				var a0 := TAU * float(j) / seg
				var a1 := TAU * float(j + 1) / seg
				var q := [c + Vector3(cos(a0) * rx * r0, 0, sin(a0) * rz * r0), c + Vector3(cos(a1) * rx * r0, 0, sin(a1) * rz * r0),
					c + Vector3(cos(a1) * rx * r1, 0, sin(a1) * rz * r1), c + Vector3(cos(a0) * rx * r1, 0, sin(a0) * rz * r1)]
				M.quad(st, q[0], q[1], q[2], q[3], Vector3.UP)

	func _herbs(st: SurfaceTool) -> void:
		var M = load(SELF)
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for tx in [-1.2, 1.2]:
			for k in 3:
				var hz := -1.1 + float(k) * 0.9 + rng.randf_range(-0.15, 0.15)
				var top := Vector3(tx, EAVE - 0.12, hz)
				var ln := rng.randf_range(0.18, 0.32)
				M._col(st, Color(0.45, 0.4, 0.3, 1.0))
				M.rod(st, top, top - Vector3(0, ln, 0), 0.004, 0.004, 4)
				var hc: Color = [Color(0.3, 0.34, 0.22), Color(0.38, 0.32, 0.2), Color(0.32, 0.25, 0.3)][k]
				M._col(st, Color(hc.r, hc.g, hc.b, 1.0))
				var b0 := top - Vector3(0, ln, 0)
				G.ttube_into(st, [b0, b0 - Vector3(0, 0.03, 0), b0 - Vector3(0, 0.14, 0), b0 - Vector3(0, 0.2, 0), b0 - Vector3(0, 0.21, 0)], [0.0, 0.025, 0.06, 0.04, 0.0], 8)

	# ---------------------------------------------------------------- moving and glowing parts

	func _lid() -> void:
		var M = load(SELF)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		M._col(st, Color(0.2, 0.2, 0.22, 0.8))
		# a shallow iron dome with a lip, and a ring handle on top (pivot at its middle, on the rim)
		M.lathe(st, [Vector2(-0.012, 0.0), Vector2(-0.012, 0.345), Vector2(0.008, 0.35), Vector2(0.03, 0.3), Vector2(0.06, 0.15), Vector2(0.068, 0.0)], Vector3.ZERO, 22)
		M.rod(st, Vector3(0, 0.06, 0), Vector3(0, 0.1, 0), 0.02, 0.016, 6)
		var ring := []
		var rads := []
		for i in 13:
			var a := TAU * float(i) / 12.0
			ring.append(Vector3(cos(a) * 0.045, 0.13 + sin(a) * 0.035, 0))
			rads.append(0.009)
		G.ttube_into(st, ring, rads, 5)
		lid = Node3D.new()
		add_child(lid)
		G.mi(lid, G.commit(st), room_m)
		# shut: flat on the rim; propped: one edge on the rim (toward the stool), the other on the
		# stool's seat
		lid_shut = Transform3D(Basis.IDENTITY, CAULDRON + Vector3(0, RIM_H + 0.012, 0))
		var d := (STOOL - CAULDRON)
		d.y = 0.0
		d = d.normalized()
		var e0 := CAULDRON + d * 0.26 + Vector3(0, RIM_H + 0.01, 0)
		var e1 := CAULDRON + d * 0.95 + Vector3(0, 0.405, 0)
		var mid := (e0 + e1) * 0.5
		var axis := d.cross(Vector3.UP).normalized()
		var tilt := atan2(e0.y - e1.y, (e1 - e0).length())
		lid_rest = Transform3D(Basis(axis, tilt), mid + Vector3(0, 0.012, 0))
		_lid_place()

	func _lid_place() -> void:
		if lid == null:
			return
		var k := clampf(lid_k, 0.0, 1.05)
		var q0 := lid_rest.basis.get_rotation_quaternion()
		var q1 := lid_shut.basis.get_rotation_quaternion()
		var b := Basis(q0.slerp(q1, minf(k, 1.0)))
		var p := lid_rest.origin.lerp(lid_shut.origin, minf(k, 1.0))
		p.y += sin(minf(k, 1.0) * PI) * 0.04 - maxf(0.0, k - 1.0) * 0.2
		lid.transform = Transform3D(b, p)

	func _brew() -> void:
		brew_m = ShaderMaterial.new()
		brew_m.shader = BREW
		brew_m.set_shader_parameter("noise", Props.noise())
		brew = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.58, 0.58)
		brew.mesh = pm
		brew.material_override = brew_m
		brew.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(brew)
		brew.position = CAULDRON + Vector3(0, BREW_H, 0)
		brew_halo = Props.halo(self, CAULDRON + Vector3(0, BREW_H + 0.2, 0), 1.6, Color(0.35, 1.0, 0.45), 0.0)
		bubbles = G.particles(self, 26, 0.9, Color(0.5, 1.0, 0.55, 0.9), Color(0.3, 1.0, 0.45, 0.6), 0.035)
		bubbles.position = CAULDRON + Vector3(0, BREW_H + 0.01, 0)
		bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		bubbles.emission_sphere_radius = 0.2
		bubbles.direction = Vector3.UP
		bubbles.spread = 25.0
		bubbles.initial_velocity_min = 0.08
		bubbles.initial_velocity_max = 0.25
		bubbles.emitting = false
		steam = G.particles(self, 22, 2.6, Color(0.4, 0.95, 0.5, 0.25), Color(0.3, 0.6, 0.45, 0.0), 0.22)
		steam.position = CAULDRON + Vector3(0, BREW_H + 0.05, 0)
		steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		steam.emission_sphere_radius = 0.18
		steam.direction = Vector3.UP
		steam.spread = 20.0
		steam.initial_velocity_min = 0.08
		steam.initial_velocity_max = 0.18
		steam.scale_amount_min = 0.7
		steam.scale_amount_max = 1.8
		steam.preprocess = 0.0
		steam.emitting = false
		_brew_paint()

	func _brew_paint() -> void:
		if brew_m == null:
			return
		var b := clampf(bubble, 0.0, 1.0)
		brew_m.set_shader_parameter("bubble", b)
		(brew_halo.material_override as ShaderMaterial).set_shader_parameter("energy", 0.75 * b)
		bubbles.emitting = b > 0.3
		steam.emitting = b > 0.15
		if green:
			green.light_energy = 1.7 * b
			green.visible = b > 0.01
		if room_m:
			room_m.set_shader_parameter("glow_e", 1.25 * b)

	func _glass() -> void:
		var M = load(SELF)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		M._col(st, Color(1, 1, 1, 1))
		for j in _jars:
			var b: Vector3 = j[0]
			var r: float = j[1]
			var h: float = j[2]
			M.lathe(st, [Vector2(0.0, 0.0), Vector2(0.0, r), Vector2(h * 0.85, r), Vector2(h * 0.95, r * 0.65), Vector2(h, r * 0.6)], b, 12)
		# the window's panes, dusty
		var wz := Z0 - 0.035
		M.quad(st, Vector3(WIN.x, WIN.z, wz), Vector3(WIN.y, WIN.z, wz), Vector3(WIN.y, WIN.w, wz), Vector3(WIN.x, WIN.w, wz), Vector3(0, 0, 1))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.5, 0.6, 0.75, 0.16)
		m.rim_enabled = false
		glass_mi = G.mi(self, G.commit(st), m)

	## cobwebs: radial threads and a spiral, strung across corners and the cauldron's handle
	func _webs() -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# corner of the back wall and the left gable, under the roof
		_web(st, Vector3(X0 + 0.02, EAVE - 0.02, Z0 + 0.02), Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), 0.38)
		# over the window's top corner
		_web(st, Vector3(WIN.x - 0.07, WIN.w + 0.07, Z0 + 0.01), Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3.ZERO, 0.2)
		# between the shelf and the wall
		_web(st, Vector3(X1 - 0.01, 1.28, 0.45), Vector3(0, 0, -1), Vector3(0, -1, 0), Vector3(-1, 0, 0), 0.22)
		# from the cauldron's handle down to its rim
		var hc := CAULDRON + Vector3(0, RIM_H - 0.04, 0) + Basis(Vector3(1, 0, 0), -1.05) * Vector3(0, 0.36, 0)
		_web(st, hc, Vector3(1, 0, 0), Vector3(0, -0.6, 0.8).normalized(), Vector3.ZERO, 0.17)
		# the front right corner, high up
		_web(st, Vector3(X1 - 0.02, EAVE - 0.02, Z1 - 0.02), Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, -1), 0.32)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.72, 0.78, 0.9, 0.32)
		webs_mi = G.mi(self, G.commit(st), m)

	## one web from a corner `c`, spreading along u and v (and w, for a corner of three faces)
	func _web(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, w: Vector3, r: float) -> void:
		var spokes := []
		var n := 7
		for i in n:
			var t := float(i) / (n - 1)
			var d: Vector3
			if w == Vector3.ZERO:
				d = (u * cos(t * PI * 0.5) + v * sin(t * PI * 0.5)).normalized()
			else:
				d = (u * cos(t * PI * 0.5) + v * sin(t * PI * 0.5) + w * 0.45).normalized()
			spokes.append(d * r * (0.85 + 0.15 * sin(float(i) * 2.3)))
		var thr := 0.0025
		var nrm := u.cross(v).normalized()
		for s in spokes:
			_thread(st, c, c + s, thr, nrm)
		for k in 6:
			var f := 0.18 + 0.15 * float(k)
			for i in n - 1:
				var a: Vector3 = c + spokes[i] * f
				var b: Vector3 = c + spokes[i + 1] * f
				var mid := (a + b) * 0.5 + (c - (a + b) * 0.5) * 0.08   # a little sag toward the corner
				_thread(st, a, mid, thr, nrm)
				_thread(st, mid, b, thr, nrm)

	func _thread(st: SurfaceTool, a: Vector3, b: Vector3, w: float, nrm: Vector3) -> void:
		var d := (b - a).normalized()
		var s := d.cross(nrm).normalized() * w
		if s.length() < 0.0001:
			s = d.cross(Vector3.UP).normalized() * w
		G.tri(st, a - s, b - s, b + s, nrm)
		G.tri(st, a - s, b + s, a + s, nrm)

	func _beam() -> void:
		var md := -MOON_AT.normalized()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wz := Z0 - 0.01
		var c := [Vector3(WIN.x, WIN.z, wz), Vector3(WIN.y, WIN.z, wz), Vector3(WIN.y, WIN.w, wz), Vector3(WIN.x, WIN.w, wz)]
		var far := []
		for p in c:
			far.append((p as Vector3) + md * ((p as Vector3).y / -md.y))   # down to the floor
		for i in 4:
			var a: Vector3 = c[i]
			var b: Vector3 = c[(i + 1) % 4]
			var fa: Vector3 = far[i]
			var fb: Vector3 = far[(i + 1) % 4]
			var nrm := (b - a).cross(fa - a).normalized()
			st.set_normal(nrm)
			for v in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [fb, Vector2(1, 1)], [a, Vector2(0, 0)], [fb, Vector2(1, 1)], [fa, Vector2(0, 1)]]:
				st.set_uv(v[1])
				st.add_vertex(v[0])
		beam_m = ShaderMaterial.new()
		beam_m.shader = SHAFT
		beam_m.set_shader_parameter("noise", Props.noise())
		beam_m.set_shader_parameter("color", Color(0.55, 0.68, 1.0))
		beam_m.set_shader_parameter("amount", 0.55)
		beam = G.mi(self, st.commit(), beam_m)
		# dust turning slowly in the beam
		dust = G.particles(self, 36, 9.0, Color(0.75, 0.82, 1.0, 0.5), Color(0.6, 0.7, 1.0, 0.25), 0.012)
		var mid := (Vector3((WIN.x + WIN.y) * 0.5, (WIN.z + WIN.w) * 0.5, Z0) + Vector3((WIN.x + WIN.y) * 0.5, 0, Z0) + md * (((WIN.z + WIN.w) * 0.5) / -md.y)) * 0.5
		dust.position = mid
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		dust.emission_box_extents = Vector3(0.3, 0.45, 0.45)
		dust.direction = Vector3(0.2, 1, 0.1)
		dust.spread = 180.0
		dust.initial_velocity_min = 0.005
		dust.initial_velocity_max = 0.03

	func _night() -> void:
		dome = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 90.0
		sm.height = 180.0
		sm.radial_segments = 40
		sm.rings = 20
		dome.mesh = sm
		dome_m = ShaderMaterial.new()
		dome_m.shader = NIGHT
		dome_m.set_shader_parameter("noise", Props.noise())
		dome_m.set_shader_parameter("moon_at", MOON_AT.normalized())
		dome.material_override = dome_m
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dome)
		dome.position = Vector3(0, 1.0, 0)

	## The Star Bridge, far out over the bog: a dark arc of stone across the sky with a rail and a
	## row of dead star lamps (grey, unlit: the Forge Star isn't whole), its near foot on a black
	## hill and its far end fading into a faint purple glow, the way to Mount Gloom.
	func _bridge() -> void:
		var dir := (Vector3((WIN.x + WIN.y) * 0.5, (WIN.z + WIN.w) * 0.5, Z0) - EYE).normalized()
		var ctr := EYE + dir * 70.0
		var side := dir.cross(Vector3.UP).normalized()
		var up := side.cross(dir).normalized()
		var R := 9.0
		var pts := []
		var rads := []
		var rail := []
		var rrad := []
		var n := 30
		for i in n:
			var th := lerpf(deg_to_rad(12.0), deg_to_rad(168.0), float(i) / (n - 1))
			var p := ctr + side * cos(th) * R + up * (sin(th) * R - 5.5)
			pts.append(p)
			rads.append(0.5)
			rail.append(p + up * 0.75 * (0.6 + 0.4 * sin(th)) + side * 0.0)
			rrad.append(0.12)
		bridge_mid = ctr + up * (R - 5.5)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_color(Color(0.02, 0.025, 0.05))
		G.ttube_into(st, pts, rads, 8)
		G.ttube_into(st, rail, rrad, 5)
		# posts between deck and rail
		for i in range(1, n - 1, 2):
			G.ttube_into(st, [pts[i], rail[i]], [0.08, 0.08], 4)
		# the black hill under the near foot
		var foot: Vector3 = pts[0]
		var hill_c := foot - up * 6.0 + side * 1.0
		for k in 10:
			var a0 := TAU * float(k) / 10.0
			var a1 := TAU * float(k + 1) / 10.0
			var b0 := hill_c + side * cos(a0) * 9.0 + dir * sin(a0) * 9.0
			var b1 := hill_c + side * cos(a1) * 9.0 + dir * sin(a1) * 9.0
			G.tri(st, foot + up * 0.4, b0, b1, -dir)
		# the dead star lamps along the rail
		st.set_color(Color(0.23, 0.24, 0.29))
		var star: ArrayMesh = Props.star_mesh(0.42, 0.2, 0.15)
		var arr := star.surface_get_arrays(0)
		var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var basis := Basis(side, up, -dir)
		for i in range(1, n - 1, 2):
			var at: Vector3 = rail[i] + up * 0.45
			var idx: Array = Array(I) if I.size() > 0 else range(V.size())
			for t in range(0, idx.size(), 3):
				var a: Vector3 = at + basis * V[idx[t]]
				var b: Vector3 = at + basis * V[idx[t + 1]]
				var c: Vector3 = at + basis * V[idx[t + 2]]
				st.set_normal(-dir)
				st.add_vertex(a)
				st.add_vertex(b)
				st.add_vertex(c)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		bridge = G.mi(self, st.commit(), m)
		# the far end: a faint purple glow where it leads
		rip = Props.halo(self, pts[n - 1] + up * 0.5, 9.0, Color(0.55, 0.25, 0.9), 0.35)

	## the middle of the Star Bridge's arc, in world space
	func bridge_point() -> Vector3:
		return to_global(bridge_mid)

	func _lights() -> void:
		moon = DirectionalLight3D.new()
		moon.light_color = Color(0.55, 0.66, 1.0)
		moon.light_energy = 0.55
		moon.shadow_enabled = false
		add_child(moon)
		var md := -MOON_AT.normalized()
		moon.basis = Basis.looking_at(md, Vector3.UP)
		moon.visible = false
		green = OmniLight3D.new()
		green.light_color = Color(0.4, 1.0, 0.5)
		green.light_energy = 0.0
		green.omni_range = 2.4
		green.omni_attenuation = 1.4
		green.shadow_enabled = false
		add_child(green)
		green.position = CAULDRON + Vector3(0, BREW_H + 0.3, 0)
		green.visible = false

	## the shader's light uniforms in world space (the room stands at AT)
	func _air() -> void:
		var wz := to_global(Vector3(0, 0, Z0)).z
		var o := global_position
		room_m.set_shader_parameter("floor_y", o.y)
		room_m.set_shader_parameter("moon_dir", -MOON_AT.normalized())
		room_m.set_shader_parameter("win", Vector4(WIN.x + o.x, WIN.y + o.x, WIN.z + o.y, WIN.w + o.y))
		room_m.set_shader_parameter("win_z", wz)
		room_m.set_shader_parameter("door_pos", to_global(Vector3(X0, DOOR_H * 0.5, (DOOR_Z.x + DOOR_Z.y) * 0.5)))
		room_m.set_shader_parameter("glow_pos", to_global(CAULDRON + Vector3(0, BREW_H + 0.12, 0)))
		dome_m.set_shader_parameter("center", to_global(Vector3(0, 1.0, 0)))

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		_t += dt
		if pip_node and is_instance_valid(pip_node) and pip_node.visible:
			room_m.set_shader_parameter("pip_pos", pip_node.global_position)
			room_m.set_shader_parameter("pip_e", pip_e * clampf(float(pip_node.get("glow")), 0.0, 1.5))
		else:
			room_m.set_shader_parameter("pip_e", 0.0)
		# the brew's light breathes as it bubbles
		if bubble > 0.01:
			var br := 1.0 + 0.12 * sin(_t * 5.3) + 0.06 * sin(_t * 11.0 + 1.3)
			room_m.set_shader_parameter("glow_e", 1.25 * bubble * br)
			if green:
				green.light_energy = 1.7 * bubble * br
