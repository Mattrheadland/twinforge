# Skull Cove: a sunny pirate cove late in the afternoon. Rippled sand beach as
# the ring, turquoise water with a sparkle band, a carved skull rock with deep
# eye sockets, a waterfall pouring from one eye and treasure glowing in its
# mouth, swaying palms, an open treasure chest, a crab, a three-masted pirate
# ship at anchor, a cannon and an X in the sand up front.
# Art pass (Nov 29): planked ship with sails and rigging, deeper skull, warm low sun.
extends ArenaKit

const SAIL_SHADER := preload("res://shaders/arenas/skull_cove_sail.gdshader")
const FROND_SHADER := preload("res://shaders/arenas/skull_cove_frond.gdshader")
const FALLS_SHADER := preload("res://shaders/arenas/skull_cove_falls.gdshader")
const ROCK_SHADER := preload("res://shaders/arenas/skull_cove_rock.gdshader")
const DIG_SHADER := preload("res://shaders/arenas/skull_cove_dig.gdshader")
const SEA_SHADER := preload("res://shaders/arenas/skull_cove_sea.gdshader")

var _fronds: SurfaceTool

func theme() -> Dictionary:
	return {
		"exposure": 0.95,
		"fog_amt": 0.45, "fog_begin": 18.0, "fog_end": 85.0,
		"grime_col": Color(0.3, 0.24, 0.17),
		"grime": 0.6,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(5.5, 15.0), "dark": 0.38, "tint": Color(0.72, 0.84, 0.98)},
		"contrast": 1.12, "sat": 1.12,
		"fog_hd": 0.1,
		"fog_h": 0.0,
		"sky": {"zenith": Color("#2A6FD0"), "horizon": Color("#F4E0B8"), "below": Color("#8CD8E8"), "sun_dir": Vector3(0.82, 0.34, -0.3),
			"sun_col": Color(1.0, 0.88, 0.68), "halo": 0.7, "clouds": 0.45, "cloud_col": Color("#FFF4E6"), "cloud_shade": Color("#C8B8C8")},
		"amb": Color("#B8DCF4"), "amb_e": 0.3,
		"sun": Color(1.0, 0.86, 0.64), "sun_e": 2.3, "sun_rot": Vector3(-24, 106, 0),
		"fill": Color("#8EC4FF"), "fill_e": 0.36, "fill_rot": Vector3(-25, -70, 0),
		"rim": Color(1.0, 0.82, 0.55), "rim_e": 2.0,
		"fog": Color("#D8F0FF"), "fog_d": 0.01,
		# round 6: island_sink 2.8 (was 1.6). The kit's far ring lift left the sunk
		# sand hovering round the water line, and its furrow ridges poked through
		# the sea as pale streaks all the way out; now it stays well under.
		"ground": {"dust": Color("#C2A87A"), "shore_wet": 1.0, "wear": 0.4, "pattern": 3, "hill": 0.45, "c1": Color("#E6CA90"), "c2": Color("#F6E4B6"), "c3": Color("#A88A5C"), "c4": Color("#FFF2E6"),
			"lane_col": Color("#D8BC88"), "lane_amt": 0.35, "breakup": 0.5, "furrow_h": 0.035,
			"island": Vector2(12.0, 6.5), "island_c": Vector2(0.0, -0.5), "island_sink": 2.8, "glow_col": Color(1.0, 0.85, 0.3)},
		# round 6: a bluer sky reflection and softer ripples on the kit water, so the
		# shallows no longer flash white; the open sea beyond is our own overlay
		"water": {"deep": Color("#0B5E92"), "shallow": Color("#36DCCF"), "sky": Color("#8CCCEB"), "y": -0.3, "foam": 1.2, "ripple": 0.4,
			# perf: the open sea (_open_sea) is fully opaque past 1.85 island radii,
			# so the kit water underneath only has to reach a little past that
			"size": Vector2(48, 26), "at": Vector2(0, -0.5)},
		"motes": [{"amount": 40, "col": Color(1.0, 1.0, 0.9), "energy": 3.0, "size": 0.05, "box": Vector3(16, 0.1, 8), "pos": Vector3(0, -0.2, -14), "turb_max": 0.02, "life": 2.0, "twinkle": 0.0}],
	}

func dress() -> void:
	_fronds = SurfaceTool.new()
	_fronds.begin(Mesh.PRIMITIVE_TRIANGLES)
	_skull_rock(Vector3(-1.0, -0.4, -13.0))
	for p in [[-8.8, -4.6, 6.0, 0.35], [-11.0, -1.5, 5.2, 0.5], [9.0, -5.2, 6.4, -0.4], [11.5, -2.0, 5.0, -0.55], [6.0, -9.5, 7.0, -0.2]]:
		_palm(Vector3(p[0], 0, p[1]), p[2], p[3])
	_chest(Vector3(6.6, 0, -3.2))
	_crab(Vector3(5.3, 0, -2.1), 0.8)
	_crab(Vector3(-6.2, 0, 2.6), -0.5)
	barrel(Vector3(-6.8, 0, -3.6), 1.0, Color("#8A5A34"))
	barrel(Vector3(-7.7, 0, -2.9), 0.95, Color("#7E5230"))
	crate(Vector3(-6.0, 0, -4.6), 0.9, Color("#A7774B"), 0.4)
	_ship(Vector3(11.0, -0.3, -21.0), -2.72)
	# foreground framing: a cannon and its shot front-right, an X dug in the sand
	# with a shovel and a big wet rock front-left
	front_prop("cannon", func(): _cannon(Vector3(3.6, 0, 3.55), -0.62))
	front_prop("dig", func(): _x_marks(Vector3(-1.75, 0, 3.15)))
	# (the old plain rock drew from rng here; keep the draws so every prop after it stays put)
	rng.randi()
	for k in 5:
		rng.randf()
	# shells, starfish and scallops along the tide line
	for i in 16:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(5.5, 10.5), 0, sin(a) * rng.randf_range(3.0, 5.6) - 0.5)
		if absf(p.x) < 5.2 and absf(p.z - 0.1) < 2.2:
			continue
		match i % 3:
			0: _starfish(p, rng.randf_range(0.3, 0.45))
			1: _scallop(p, rng.randf_range(0.16, 0.24), Color("#F4C8B0") if i % 2 == 0 else Color("#F8E6D6"))
			_: ball(p + Vector3(0, 0.04, 0), 0.12, mat(Color("#F4D8C8"), Color("#FFF2EA"), 0, 0.2, 0.5), Vector3(1, 0.5, 1.2), 8, Vector3(0, rng.randf() * TAU, 0))
	for i in 9:
		var a := rng.randf_range(PI * 1.05, PI * 1.95)
		_barnacled_rock(Vector3(cos(a) * 12.5, -0.3, sin(a) * 6.8 - 0.5), rng.randf_range(0.8, 1.6))
	litter({"count": 30, "rect": Rect2(-11, -5.5, 22, 10), "kinds": ["shell", "shell", "pebble", "coin"], "cols": [Color("#F4E8DA"), Color("#E8A8A0"), Color("#C8B090"), Color("#F0D8C0")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	clutter(["pool", "rock", "rope", "pool"], 6, Rect2(-11, -5.5, 22, 3.6))
	# drifts of pebbles and broken shell along the tide line and round the front corners
	_pebbles(30, Rect2(-11.5, -6.0, 23, 2.6))
	_pebbles(14, Rect2(-5.5, 2.6, 11, 2.2), 2.6)
	front_prop("rock", func(): _boulder(Vector3(-3.35, 0, 3.8)))
	_open_sea()
	var fm := MeshInstance3D.new()
	_fronds.generate_normals()
	fm.mesh = _fronds.commit()
	var m := ShaderMaterial.new()
	m.shader = FROND_SHADER
	fm.material_override = m
	fm.set_meta("keep", true)
	add_child(fm)

# ---- the skull ------------------------------------------------------------------------
func _skull_rock(at: Vector3) -> void:
	# carved sea-worn rock: big noisy shapes, cracks, moss on top, a wet base
	var rk := hero_mat(Color("#7E7064"), Color("#C8B8A6"), at.y, at.y + 9.5, 0.9,
		{"crack": 0.6, "crack_scale": 0.7, "moss": 0.7, "moss_col": Color("#4E7A3A"), "wet_y": at.y + 1.5, "strata": 0.7})
	var dark := hero_mat(Color("#04080C"), Color("#0C1A22"), at.y, at.y + 9, 0.95, {})
	var head := _place(lumpy(_sphere(4.6, 44), 0.3, 0.5, 1), rk, at + Vector3(0, 4.9, 0), Vector3(0, 0.1, 0), Vector3(1.12, 1.0, 0.92))
	head.set_meta("keep", true)
	var brow := _place(lumpy(_sphere(1.0, 20), 0.18, 1.3, 2), rk, at + Vector3(0, 6.25, 3.85), Vector3.ZERO, Vector3(3.9, 0.8, 0.95))
	brow.set_meta("keep", true)
	for sx in [-1.0, 1.0]:
		var cheek := _place(lumpy(_sphere(1.2, 18), 0.22, 1.2, 3 + int(sx)), rk, at + Vector3(sx * 2.6, 3.7, 3.2), Vector3.ZERO, Vector3(1.0, 0.8, 0.9))
		cheek.set_meta("keep", true)
		# deep socket: a black cavity set well back, ringed by a thick carved lip
		var sock := _place(lumpy(_sphere(1.25, 18), 0.15, 1.6, 4), dark, at + Vector3(sx * 1.65, 4.95, 3.55), Vector3.ZERO, Vector3(1, 1.15, 0.6))
		sock.set_meta("keep", true)
		var tm := TorusMesh.new()
		tm.inner_radius = 0.95
		tm.outer_radius = 1.65
		tm.rings = 28
		tm.ring_segments = 10
		var lip := _place(lumpy(tm, 0.13, 1.5, 6 + int(sx)), rk, at + Vector3(sx * 1.65, 4.95, 4.05), Vector3(PI * 0.5, 0, 0), Vector3(1.0, 0.75, 1.18))
		lip.set_meta("keep", true)
		ball(at + Vector3(sx * 1.65, 4.75, 4.33), 0.17, glowmat(Color(0.35, 1.0, 0.9), 2.6), Vector3(1, 0.8, 0.4), 8)
	var nose := _place(lumpy(_sphere(0.6, 12), 0.1, 2.0, 5), dark, at + Vector3(0, 3.55, 4.25), Vector3.ZERO, Vector3(0.8, 1.1, 0.5))
	nose.set_meta("keep", true)
	var jaw := _place(lumpy(_sphere(1.0, 20), 0.2, 1.1, 6), rk, at + Vector3(0, 1.7, 2.4), Vector3.ZERO, Vector3(3.0, 1.45, 2.0))
	jaw.set_meta("keep", true)
	# the mouth: a cool dark cave with treasure glinting deep inside
	# the mouth shares the hollows' material, so the whole dark cavity is one draw
	var mouth := _place(lumpy(_sphere(1.0, 16), 0.1, 1.5, 7), dark, at + Vector3(0, 1.85, 4.0), Vector3.ZERO, Vector3(1.9, 0.72, 0.5))
	mouth.set_meta("keep", true)
	var gold := mat(Color("#C8902A"), Color("#FFD86A"), at.y + 1.0, at.y + 2.0, 0.25, Color(1.0, 0.72, 0.25), 1.4)
	# a heaped hoard on the floor of the mouth, coins spilling over the lip
	var heap := mat(Color("#D09A30"), Color("#FFD060"), at.y + 1.0, at.y + 1.7, 0.3, Color(1.0, 0.72, 0.25), 0.9)
	ball(at + Vector3(-0.3, 1.18, 4.0), 1.0, heap, Vector3(1.3, 0.36, 0.38), 14)
	for k in 26:
		var gx := rng.randf_range(-1.5, 1.0)
		ball(at + Vector3(gx, 1.38 + rng.randf() * 0.12 - absf(gx + 0.3) * 0.12, rng.randf_range(4.0, 4.35)), rng.randf_range(0.07, 0.11), gold, Vector3(1.4, 0.35, 1.4), 8)
	ball(at + Vector3(-0.4, 1.7, 4.3), 0.13, glowmat(Color(0.3, 1.0, 0.85), 3.0), Vector3.ONE, 8)
	ball(at + Vector3(-1.5, 1.66, 4.3), 0.1, glowmat(Color(1.0, 0.3, 0.4), 2.5), Vector3.ONE, 8)
	lamp(at + Vector3(-1.0, 1.7, 4.7), Color(0.35, 1.0, 0.85), 1.8, 4.5)
	# teeth: chipped, uneven, one knocked out; a lower row pointing up
	var tooth := hero_mat(Color("#9C8C74"), Color("#D2C4A8"), at.y + 1, at.y + 3, 0.7, {"crack": 0.55, "crack_scale": 3.0, "wet_y": at.y + 0.8})
	for k in 6:
		if k == 4:
			continue
		var h := rng.randf_range(0.6, 0.8) * (0.6 if k == 1 else 1.0)
		var t := _place(lumpy(_sphere(0.5, 14), 0.09, 2.6, k), tooth, at + Vector3(-1.45 + k * 0.58, 2.6 - h * 0.45 - absf(k - 2.5) * 0.05, 4.3), Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.12, 0.12) + (0.25 if k == 1 else 0.0)), Vector3(0.5, h, 0.42))
		t.set_meta("keep", true)
	for k in 5:
		var h := rng.randf_range(0.4, 0.55)
		var t := _place(lumpy(_sphere(0.5, 12), 0.08, 2.6, k + 3), tooth, at + Vector3(-1.75 + k * 0.62, 1.2 + h * 0.4, 4.2), Vector3(0, 0, rng.randf_range(-0.15, 0.15)), Vector3(0.44, h, 0.38))
		t.set_meta("keep", true)
	# fallen boulders round the base
	for i in 7:
		_barnacled_rock(at + Vector3(rng.randf_range(-6.5, 6.5), 0, rng.randf_range(-2, 3.5)), rng.randf_range(1.2, 2.4))
	# barnacles and kelp along the waterline of the skull itself
	var barn := mat(Color("#B8B0A0"), Color("#E8E2D4"), at.y, at.y + 2, 0.8)
	var kelp := mat(Color("#3E5A26"), Color("#7A8E3A"), at.y - 0.4, at.y + 1.8, 0.5)
	for k in 26:
		var a := rng.randf_range(-1.2, 1.2)
		var p := at + Vector3(sin(a) * 4.9, rng.randf_range(0.4, 1.4), cos(a) * 4.0 + 0.4)
		cyl(p, 0.03, rng.randf_range(0.08, 0.14), rng.randf_range(0.08, 0.14), barn, 7, Vector3(rng.randf_range(-0.5, 0.5) + 1.2, a, 0), false)
	for k in 14:
		var a := rng.randf_range(0.5, 1.15) * (1.0 if k % 2 == 0 else -1.0)
		var p := at + Vector3(sin(a) * 4.7, rng.randf_range(1.0, 1.7), cos(a) * 3.9 + 0.5)
		var d := Vector3(sin(a), 0, cos(a)) * 0.25
		tube(p, [Vector3.ZERO, d + Vector3(0, -0.4, 0), d * 1.3 + Vector3(0.05, -0.9, 0), d * 1.4 + Vector3(-0.05, -1.5, 0)], [0.07, 0.06, 0.05, 0.03], kelp, 5, false)
	_waterfall(at)

## Water pouring from the outer corner of the right eye, down the cheek into the sea.
func _waterfall(at: Vector3) -> void:
	var path := [Vector3(1.45, 4.2, 4.6), Vector3(1.75, 3.9, 5.05), Vector3(2.0, 3.0, 5.45), Vector3(2.15, 1.6, 5.75), Vector3(2.25, 0.2, 5.9), Vector3(2.3, -0.4, 5.95)]
	var widths := [0.35, 0.42, 0.5, 0.62, 0.75, 0.85]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := path.size()
	for i in n - 1:
		for side in [0.0]:
			var a: Vector3 = at + path[i]
			var b: Vector3 = at + path[i + 1]
			var wa: float = widths[i]
			var wb: float = widths[i + 1]
			var ax := Vector3(1, 0, -0.25).normalized()
			var q := [[a - ax * wa, Vector2(0, float(i) / (n - 1))], [a + ax * wa, Vector2(1, float(i) / (n - 1))], [b + ax * wb, Vector2(1, float(i + 1) / (n - 1))],
				[a - ax * wa, Vector2(0, float(i) / (n - 1))], [b + ax * wb, Vector2(1, float(i + 1) / (n - 1))], [b - ax * wb, Vector2(0, float(i + 1) / (n - 1))]]
			for v in q:
				st.set_uv(v[1])
				st.set_normal(Vector3(0, 0.2, 1).normalized())
				st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = FALLS_SHADER
	m.set_shader_parameter("noise_tex", noise_tex)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	add_child(mi)
	# white water where it lands, and a wet streak on the rock behind
	var foam := mat(Color("#E8F8FF"), Color("#FFFFFF"), -0.5, 0.5, 0.4)
	for k in 9:
		var a := TAU * k / 9.0
		ball(at + Vector3(2.3 + cos(a) * 0.7, -0.3, 5.95 + sin(a) * 0.4), rng.randf_range(0.22, 0.38), foam, Vector3(1.3, 0.45, 1.0), 8, Vector3.ZERO, false)
	ball(at + Vector3(2.3, -0.28, 5.95), 1.2, mat(Color("#BEEFF4"), Color("#E8FCFF"), -0.5, 0.0, 0.3), Vector3(1.2, 0.05, 0.7), 14, Vector3.ZERO, false)

func _barnacled_rock(at: Vector3, s: float) -> void:
	rock(at, s, Color("#6E6258"), Color("#A89888"))
	var barn := mat(Color("#B0A898"), Color("#E0DACC"), at.y, at.y + 0.6, 0.8)
	for k in 5:
		var a := rng.randf() * TAU
		cyl(at + Vector3(cos(a) * 0.45 * s, 0.12 * s + rng.randf() * 0.15, sin(a) * 0.4 * s), 0.02, 0.08 * s, 0.07 * s, barn, 6, Vector3(cos(a) * 0.8, 0, sin(a) * 0.8), false)

## A sea boulder sculpted from a sphere: cleavage planes slice it into flat
## chiselled faces, noise breaks every face, and the hero shader adds cracks,
## sandy strata, moss on top and a dark wet foot. Barnacles, limpets, weed and
## a wet sand skirt round its base.
## Sea-worn pebbles and shell bits: small, flat, no shadows (they sit in the sand).
func _pebbles(n: int, rect: Rect2, clear_x := 0.0) -> void:
	var cols := [Color("#A49C8E"), Color("#C2B6A2"), Color("#8E8A84"), Color("#D8CCB8"), Color("#B8A890")]
	var shells := [Color("#F4E6D6"), Color("#F0C8B8"), Color("#E8D8C0")]
	var k := 0
	while k < n:
		var x := rect.position.x + rng.randf() * rect.size.x
		var z := rect.position.y + rng.randf() * rect.size.y
		if absf(x) < clear_x:
			continue
		k += 1
		var y := ground_y(x, z)
		var ry := rng.randf() * TAU
		var s := rng.randf_range(0.6, 1.25)
		if k % 4 == 0:
			var sc: Color = shells[rng.randi() % shells.size()]
			cyl(Vector3(x, y + 0.03 * s, z), 0.01, 0.09 * s, 0.06 * s, mat(sc.darkened(0.1), sc.lightened(0.2), y, y + 0.08, 0.4), 7, Vector3(rng.randf_range(-0.4, 0.4), ry, 0), false)
		else:
			var c: Color = cols[rng.randi() % cols.size()]
			ball(Vector3(x, y + 0.02 * s, z), 0.075 * s, mat(c.darkened(0.12), c.lightened(0.05), y, y + 0.1, 0.55), Vector3(1.35, 0.5, 1.0), 6, Vector3(0, ry, 0), false)

## Round 4: the front-left boulder rebuilt as a smooth sea-worn rock. A
## subdivided icosphere pushed out by fbm noise (done once here), squashed,
## flattened where it sits in the sand, with smooth normals and a cavity /
## ridge term in the vertex colour for the rock shader. The big rock and its
## smaller companion are one mesh, so they cost one draw.
func _ico(subdiv: int) -> Array:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var V := PackedVector3Array([Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)])
	for i in V.size():
		V[i] = V[i].normalized()
	var F := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for s in subdiv:
		var mid := {}
		var nf := []
		for f in F:
			var m := []
			for e in 3:
				var a: int = f[e]
				var b: int = f[(e + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mid.has(key):
					mid[key] = V.size()
					V.append(((V[a] + V[b]) * 0.5).normalized())
				m.append(mid[key])
			nf.append([f[0], m[0], m[2]])
			nf.append([f[1], m[1], m[0]])
			nf.append([f[2], m[2], m[1]])
			nf.append([m[0], m[1], m[2]])
		F = nf
	return [V, F]

func _rock_mesh(st: SurfaceTool, xf: Transform3D, subdiv: int, seed: int, base_y := -0.42) -> void:
	var ico := _ico(subdiv)
	var V: PackedVector3Array = ico[0]
	var F: Array = ico[1]
	var R := PackedFloat32Array()
	R.resize(V.size())
	var P := PackedVector3Array()
	P.resize(V.size())
	for i in V.size():
		var p := _rock_p(V[i], seed, base_y)
		R[i] = p.length()
		P[i] = p
	# neighbours, for the cavity / ridge term
	var nb := []
	nb.resize(V.size())
	for i in V.size():
		nb[i] = {}
	for f in F:
		for e in 3:
			nb[f[e]][f[(e + 1) % 3]] = true
			nb[f[e]][f[(e + 2) % 3]] = true
	# which way Godot wants the triangles wound (match a built-in mesh)
	var sm := SphereMesh.new()
	var sa := sm.get_mesh_arrays()
	var sv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]
	var si: PackedInt32Array = sa[Mesh.ARRAY_INDEX]
	var flip := false
	for k in range(0, si.size(), 3):
		var c0 := sv[si[k]]; var c1 := sv[si[k + 1]]; var c2 := sv[si[k + 2]]
		var nn := (c1 - c0).cross(c2 - c0)
		if nn.length() > 1e-6:
			flip = nn.dot(c0 + c1 + c2) > 0.0
			break
	var nbas := xf.basis.inverse().transposed()
	var base: int = st.get_meta("n", 0)
	# smooth normals: area-weighted face normals, oriented outward
	var N := PackedVector3Array()
	N.resize(V.size())
	for f in F:
		var a := P[f[0]]; var b := P[f[1]]; var c := P[f[2]]
		var fn := (b - a).cross(c - a)
		if fn.dot(a + b + c) < 0.0:
			fn = -fn
		for e in 3:
			N[f[e]] += fn
	for i in V.size():
		var lap := 0.0
		for j in nb[i]:
			lap += R[j]
		lap = R[i] - lap / nb[i].size()
		var flat := clampf((P[i].y - base_y) / 0.25, 0.0, 1.0)
		st.set_color(Color(clampf(-lap * 14.0 - 0.1, 0.0, 1.0) + (1.0 - flat) * 0.35, clampf(lap * 14.0, 0.0, 1.0) * flat, 0.0, 1.0))
		st.set_normal((nbas * N[i].normalized()).normalized())
		st.add_vertex(xf * P[i])
	for f in F:
		if flip:
			st.add_index(base + f[0]); st.add_index(base + f[1]); st.add_index(base + f[2])
		else:
			st.add_index(base + f[0]); st.add_index(base + f[2]); st.add_index(base + f[1])
	st.set_meta("n", base + V.size())

var _rock_noise := {}
## The rock surface along the unit direction d (local space): fbm pushed out,
## squashed a little, and pressed flat below base_y where it sits in the sand.
func _rock_p(d: Vector3, seed: int, base_y := -0.42) -> Vector3:
	if not _rock_noise.has(seed):
		var n1 := FastNoiseLite.new()
		n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n1.seed = seed
		n1.frequency = 0.9
		n1.fractal_octaves = 4
		n1.fractal_gain = 0.45
		_rock_noise[seed] = n1
	var nz: FastNoiseLite = _rock_noise[seed]
	# round 5: more mid and fine relief (ridged knobs, pitting) so it reads as stone
	var rdg := 1.0 - absf(nz.get_noise_3dv(d * 3.4 + Vector3(9, 3, 4))) * 2.0
	var r := 1.0 + nz.get_noise_3dv(d * 0.9) * 0.34 + nz.get_noise_3dv(d * 2.2 + Vector3(5, 1, 3)) * 0.1 + nz.get_noise_3dv(d * 5.5 + Vector3(2, 7, 1)) * 0.025 + rdg * 0.03
	var p := d * r
	p.y *= 0.82
	# broad sea-worn faces: soft plane cuts whose edges round off over ~0.15 m,
	# so the rock has big calm planes and rounded shoulders, never facets
	var k := 0.2
	for i in 6:
		var a := float(i) * 2.399 + float(seed % 7)
		var n := Vector3(cos(a), 0.35 + 0.5 * sin(a * 1.7 + float(seed)), sin(a)).normalized()
		var e := p.dot(n) - (0.76 + 0.1 * sin(a * 3.1))
		p -= n * (0.5 * (e + sqrt(e * e + k * k)) - 0.5 * k)
	if p.y < base_y:
		p.y = base_y + (p.y - base_y) * 0.1
	return p

## A point on a rock's surface (world) and its rough outward direction, for
## seating barnacles and weed on it. a = angle round, dy = how far down.
func _on_rock(xf: Transform3D, seed: int, a: float, dy: float) -> Array:
	# a is a world angle: turn it into the rock's local frame
	var d := (xf.basis.inverse() * Vector3(cos(a), 0, sin(a))).normalized()
	d = Vector3(d.x, 0, d.z).normalized()
	d = Vector3(d.x, dy, d.z).normalized()
	var p := _rock_p(d, seed)
	var n := (xf.basis.inverse().transposed() * Vector3(d.x, d.y * 0.6, d.z)).normalized()
	return [xf * p, n]

func _boulder(at: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var big := Transform3D(Basis.from_euler(Vector3(0.05, 2.2, -0.04)).scaled(Vector3(0.95, 0.88, 0.8)), at + Vector3(0, 0.37, 0))
	_rock_mesh(st, big, 4, 4417)
	var small := Transform3D(Basis.from_euler(Vector3(0.2, 4.1, 0.15)).scaled(Vector3(0.42, 0.4, 0.36)), at + Vector3(-0.72, 0.17, -0.5))
	_rock_mesh(st, small, 2, 913)
	var m := ShaderMaterial.new()
	m.shader = ROCK_SHADER
	m.set_shader_parameter("noise_tex", noise_tex)
	m.set_shader_parameter("foot_y", at.y)
	_stage(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.set_meta("keep", true)
	add_child(mi)
	# round 5: the barnacles are in the rock shader now, in a band above the wet
	# foot; the old cylinder crust read as white dot rows and pale chips. Burn the
	# rng exactly as before so every prop after this stays put.
	for k in 22:
		rng.randf()
		rng.randf_range(-0.42, -0.2)
		rng.randf_range(0.05, 0.08)
		if k % 3 != 0:
			rng.randf_range(0.05, 0.09)
	# weed hanging off the sea side
	var weed := mat(Color("#2E4A1E"), Color("#6A7E2E"), at.y, at.y + 0.8, 0.5)
	for k in 6:
		var hit := _on_rock(big, 4417, rng.randf_range(-2.5, -0.7), -0.05)
		var p: Vector3 = hit[0]
		var o: Vector3 = hit[1] * Vector3(1, 0, 1)
		tube(p, [Vector3.ZERO, o * 0.08 + Vector3(0, -0.16, 0), o * 0.13 + Vector3(0, -0.33, 0)], [0.035, 0.028, 0.015], weed, 4, false)
	# a few pebbles washed against it
	for k in 9:
		var a := rng.randf() * TAU
		var p := at + Vector3(cos(a) * rng.randf_range(0.85, 1.3), 0.02, sin(a) * rng.randf_range(0.7, 1.05))
		var pc: Color = [Color("#9A9488"), Color("#B8AC98"), Color("#7E7A74"), Color("#CCC0AC")][k % 4]
		ball(Vector3(p.x, ground_y(p.x, p.z) + 0.02, p.z), rng.randf_range(0.05, 0.1), mat(pc.darkened(0.15), pc, 0, 0.15, 0.6), Vector3(1.3, 0.55, 1.0), 6, Vector3(0, rng.randf() * TAU, 0), false)

# ---- palms --------------------------------------------------------------------------------
func _palm(at: Vector3, h: float, lean: float) -> void:
	var bark := mat(Color("#86684A"), Color("#C8A47A"), at.y, at.y + h, 0.85)
	var pts := []
	var rad := []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(sin(t * 1.4) * lean * h * 0.45, t * h, 0))
		rad.append(lerpf(0.32, 0.18, t))
	# Round 4: one ridged trunk instead of a smooth tube with rings slipped over
	# it: every 0.3 m the bark steps out into the lip of an old leaf scar, so
	# the low sun rakes across real ridges all the way up.
	var tp := PackedVector3Array()
	var tr := PackedFloat32Array()
	var rl := 0.3
	var nr := int(h / rl)
	for i in nr:
		for f in [0.0, 0.55, 0.92]:
			var t: float = (i + f) * rl / h
			var r: float = lerpf(0.32, 0.18, t) * (1.0 + 0.04 * sin(i * 1.9)) * (0.9 if f == 0.0 else (0.98 if f < 0.6 else 1.14))
			tp.append(Vector3(sin(t * 1.4) * lean * h * 0.45, t * h, 0))
			tr.append(r)
	tp.append(pts[8])
	tr.append(0.17)
	_place(_tube(tp, tr, 8), bark, at)
	var top: Vector3 = at + pts[8]
	# a ragged skirt of dead fronds under the crown
	var dead := mat(Color("#7A6038"), Color("#A88A58"), top.y - 1.5, top.y, 0.9)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf() * 0.4
		tube(top, [Vector3.ZERO, Vector3(cos(a) * 0.5, -0.5, sin(a) * 0.5), Vector3(cos(a) * 0.7, -1.3, sin(a) * 0.7)], [0.1, 0.08, 0.03], dead, 5)
	for k in 10:
		var a := TAU * k / 10.0 + rng.randf() * 0.35
		_frond(top, a, rng.randf_range(2.8, 3.6), rng.randf_range(-0.15, 0.35))
	for k in 4:
		ball(top + Vector3(cos(k * 1.7) * 0.32, -0.35, sin(k * 1.7) * 0.32), 0.22, mat(Color("#5E3E24"), Color("#8A6040"), 0, 9, 0.7), Vector3.ONE, 10)

## One feathery frond into the shared swaying frond mesh: an arching rib with
## drooping leaflets down both sides.
func _frond(top: Vector3, a: float, ln: float, lift: float) -> void:
	var d := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-d.z, 0, d.x)
	var ph := rng.randf()
	var col := Color("#2E8A3A").lerp(Color("#5CB848"), rng.randf())
	var tipc := col.lerp(Color("#B8C860"), 0.35)
	var stations := 18
	var rib := []
	for i in stations + 1:
		var u := float(i) / stations
		rib.append(top + d * (u * ln) + Vector3(0, (0.55 + lift) * u * ln * 0.5 - 1.1 * u * u * ln * 0.5, 0))
	for i in stations:
		var u := float(i) / stations
		var u1 := float(i + 1) / stations
		var p0: Vector3 = rib[i]
		var p1: Vector3 = rib[i + 1]
		var ll := 0.95 * sin(PI * clampf(u * 1.05 + 0.08, 0.0, 1.0)) * (ln / 3.2)
		var c := col.lerp(tipc, u)
		for sgn in [-1.0, 1.0]:
			var tip: Vector3 = p0 + side * sgn * ll + Vector3(0, -0.35 * ll, 0) + d * 0.25 * ll
			var tri := [[p0, u], [p1, u1], [tip, u + 0.04]]
			for v in tri:
				_fronds.set_color(c)
				_fronds.set_uv(Vector2(v[1], ph))
				_fronds.add_vertex(v[0])
		# the rib itself
		var w := 0.05 * (1.0 - u)
		var q := [[p0 - side * w, u], [p1 - side * w * 0.9, u1], [p1 + side * w * 0.9, u1], [p0 - side * w, u], [p1 + side * w * 0.9, u1], [p0 + side * w, u]]
		for v in q:
			_fronds.set_color(c.darkened(0.2))
			_fronds.set_uv(Vector2(v[1], ph))
			_fronds.add_vertex(v[0])

# ---- treasure, crabs, cannon ----------------------------------------------------------------
func _chest(at: Vector3) -> void:
	var wood := mat(Color("#6A3E22"), Color("#A06438"), at.y, at.y + 1.2, 0.75)
	var band := mat(Color("#3A3434"), Color("#5A5250"), at.y, at.y + 1.4, 0.4)
	var gold := mat(Color("#E8B83A"), Color("#FFE27A"), at.y, at.y + 1.4, 0.25, Color(1.0, 0.75, 0.2), 0.6)
	var hoard := mat(Color("#F0B830"), Color("#FFE680"), at.y + 0.6, at.y + 1.3, 0.2, Color(1.0, 0.72, 0.22), 2.2)
	var ry := -0.4
	var b := Basis(Vector3.UP, ry)
	box(at + Vector3(0, 0.4, 0), Vector3(1.6, 0.8, 1.0), wood, Vector3(0, ry, 0), 0.06)
	# lid thrown open, resting back on its hinges
	var hinge := at + b * Vector3(0, 0.82, -0.5)
	var lb := b * Basis(Vector3.RIGHT, -1.95)
	var lid := MeshInstance3D.new()
	lid.mesh = rbox_mesh(Vector3(1.64, 0.2, 1.02), 0.06)
	lid.material_override = wood
	lid.transform = Transform3D(lb, hinge + lb * Vector3(0, 0.1, 0.51))
	add_child(lid)
	for k in 2:
		var lband := MeshInstance3D.new()
		lband.mesh = rbox_mesh(Vector3(0.12, 0.24, 1.05), 0.02)
		lband.material_override = band
		lband.transform = Transform3D(lb, hinge + lb * Vector3(-0.55 + k * 1.1, 0.1, 0.51))
		add_child(lband)
	for k in 2:
		box(at + Vector3(0, 0.4, 0) + b * Vector3(-0.55 + k * 1.1, 0, 0), Vector3(0.12, 0.84, 1.04), band, Vector3(0, ry, 0), 0.02)
	box(at + b * Vector3(0, 0.62, 0.51), Vector3(0.22, 0.26, 0.06), gold, Vector3(0, ry, 0), 0.02)
	# heaped glowing gold, gems and a goblet
	ball(at + Vector3(0, 0.82, 0), 0.62, hoard, Vector3(1.25, 0.42, 0.75), 14)
	for k in 12:
		ball(at + b * Vector3(rng.randf_range(-0.6, 0.6), 0.95 + rng.randf() * 0.12, rng.randf_range(-0.3, 0.3)), 0.1, hoard, Vector3(1, 0.35, 1), 8)
	for k in 4:
		var gc: Color = [Color(1, 0.25, 0.35), Color(0.3, 0.9, 1.0), Color(0.4, 1.0, 0.4), Color(0.8, 0.4, 1.0)][k]
		ball(at + b * Vector3(-0.45 + k * 0.3, 1.08, rng.randf_range(-0.15, 0.15)), 0.09, mat(gc, gc.lightened(0.4), 0, 2, 0.1, gc, 1.4), Vector3.ONE, 8)
	cyl(at + b * Vector3(0.45, 1.25, 0.05), 0.14, 0.06, 0.25, gold, 10)
	cyl(at + b * Vector3(0.45, 1.06, 0.05), 0.03, 0.03, 0.2, gold, 6)
	for i in 18:
		var p := at + b * Vector3(rng.randf_range(-1.7, 1.7), 0.03, rng.randf_range(0.6, 1.8))
		cyl(p, 0.1, 0.1, 0.03, gold, 10, Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), false)
	lamp(at + Vector3(0, 1.4, 0.4), Color(1.0, 0.8, 0.35), 1.8, 4.0)

func _crab(at: Vector3, rot: float) -> void:
	var red := mat(Color("#C8361E"), Color("#FF6A3A"), at.y, at.y + 0.35, 0.4)
	var b := Basis(Vector3.UP, rot)
	ball(at + Vector3(0, 0.14, 0), 0.22, red, Vector3(1.3, 0.55, 1.0), 12, Vector3(0, rot, 0))
	for sgn in [-1.0, 1.0]:
		for k in 3:
			var o := b * Vector3((-0.12 + k * 0.12), 0.12, sgn * 0.2)
			tube(at, [o, o + b * Vector3(0, 0.06, sgn * 0.18), o + b * Vector3(0.02, -0.12, sgn * 0.3)], [0.03, 0.025, 0.015], red, 5, false)
		var cl := at + b * Vector3(0.3, 0.16, sgn * 0.18)
		tube(at, [b * Vector3(0.18, 0.14, sgn * 0.12), b * Vector3(0.3, 0.16, sgn * 0.18)], [0.035, 0.035], red, 5, false)
		ball(cl + b * Vector3(0.08, 0.02, 0), 0.08, red, Vector3(1.4, 0.8, 0.9), 8, Vector3(0, rot, 0))
		cyl(at + b * Vector3(0.18, 0.25, sgn * 0.06), 0.012, 0.012, 0.12, red, 5, Vector3.ZERO, false)
		ball(at + b * Vector3(0.18, 0.32, sgn * 0.06), 0.03, mat(Color("#101010"), Color("#303030"), 0, 1, 0.1), Vector3.ONE, 6)

func _cannon(at: Vector3, rot: float) -> void:
	var wood := mat(Color("#5A3820"), Color("#86583A"), at.y, at.y + 0.8, 0.8)
	var iron := mat(Color("#1E1E22"), Color("#4A4A52"), at.y, at.y + 1.0, 0.35)
	var b := Basis(Vector3.UP, rot)
	box(at + Vector3(0, 0.3, 0), Vector3(1.3, 0.3, 0.7), wood, Vector3(0, rot, 0), 0.04)
	for k in 2:
		box(at + Vector3(0, 0.5, 0) + b * Vector3(-0.2, 0, (k - 0.5) * 0.56), Vector3(1.0, 0.4, 0.1), wood, Vector3(0, rot, 0), 0.03)
	# wheels: discs facing sideways
	for sx in [-0.45, 0.45]:
		for sz in [-0.42, 0.42]:
			var w := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.2; cm.bottom_radius = 0.2; cm.height = 0.1; cm.radial_segments = 12; cm.rings = 1
			w.mesh = cm
			w.material_override = wood
			w.transform = Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), at + b * Vector3(sx, 0.2, sz))
			add_child(w)
	# barrel, banded, angled a touch up, pointing out to sea
	var bb := b * Basis(Vector3.FORWARD, -0.12) * Basis(Vector3.FORWARD, -PI * 0.5)
	var bar := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.13; bc.bottom_radius = 0.2; bc.height = 1.6; bc.radial_segments = 16; bc.rings = 1
	bar.mesh = bc
	bar.material_override = iron
	bar.transform = Transform3D(bb, at + Vector3(0, 0.82, 0) + b * Vector3(0.2, 0, 0))
	add_child(bar)
	for t in [-0.7, -0.2, 0.75]:
		var r := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.16 - t * 0.03; rm.outer_radius = 0.22 - t * 0.03; rm.rings = 16; rm.ring_segments = 6
		r.mesh = rm
		r.material_override = iron
		r.transform = Transform3D(bb, at + Vector3(0, 0.82, 0) + b * Vector3(0.2, 0, 0) + bb * Vector3(0, t, 0))
		add_child(r)
	ball(at + Vector3(0, 0.82, 0) + b * Vector3(-0.68, -0.08, 0), 0.17, iron, Vector3.ONE, 10)
	# a pyramid of shot beside it
	var shot := at + b * Vector3(0.1, 0, -0.85)
	var lay := [[-1, -1], [1, -1], [-1, 1], [1, 1]]
	for q in lay:
		ball(shot + b * Vector3(q[0] * 0.13, 0.13, q[1] * 0.13), 0.13, iron, Vector3.ONE, 10)
	ball(shot + Vector3(0, 0.33, 0), 0.13, iron, Vector3.ONE, 10)

func _x_marks(at: Vector3) -> void:
	# round 5: no more red plank X. The X is dug into the sand: two shallow
	# crossing trenches with damp dark floors and fresh spoil lips, a spoil
	# mound beside it and the shovel stuck in the mound (skull_cove_dig.gdshader).
	var arms := [Vector2(cos(0.75), -sin(0.75)), Vector2(cos(-0.75), -sin(-0.75))]
	var mound := Vector2(-0.78, -0.5)
	var dn := FastNoiseLite.new()
	dn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	dn.seed = 77
	dn.frequency = 6.0
	var x0 := -1.3; var x1 := 1.0; var z0 := -1.0; var z1 := 0.9
	var step := 0.035
	var nx := int(ceil((x1 - x0) / step)) + 1
	var nzc := int(ceil((z1 - z0) / step)) + 1
	var H := PackedFloat32Array(); H.resize(nx * nzc)
	var A := PackedFloat32Array(); A.resize(nx * nzc)
	var D := PackedFloat32Array(); D.resize(nx * nzc)
	for j in nzc:
		for i in nx:
			var q := Vector2(x0 + i * step, z0 + j * step)
			var dx := 9.0
			for ar in arms:
				var dir: Vector2 = ar
				var t := clampf(q.dot(dir), -0.62, 0.62)
				dx = minf(dx, (q - dir * t).length())
			var n1 := dn.get_noise_2d(q.x, q.y)
			var n2 := dn.get_noise_2d(q.x * 2.7 + 5.0, q.y * 2.7)
			dx += n1 * 0.025
			var lip := 0.07 * (0.75 + 0.45 * n2)
			var h: float
			if dx < 0.2:
				h = lerpf(0.012 + 0.004 * n2, lip, smoothstep(0.1, 0.2, dx))
			else:
				h = lip * (1.0 - smoothstep(0.2, 0.42, dx))
			var md := (q - mound).length() + n1 * 0.05
			var mh := 0.17 * (1.0 - smoothstep(0.0, 0.4, md)) * (1.0 - 0.25 * smoothstep(0.0, 0.4, md))
			mh += 0.015 * n2 * (1.0 - smoothstep(0.2, 0.42, md))
			h = maxf(h, mh)
			var al := maxf(1.0 - smoothstep(0.3, 0.44, dx), 1.0 - smoothstep(0.32, 0.46, md))
			H[j * nx + i] = h
			A[j * nx + i] = al
			D[j * nx + i] = 1.0 - smoothstep(0.1, 0.19, dx)
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array()
	var dry := Color("#EADCC0"); var spoil := Color("#D6C29E"); var wetc := Color("#94805E")
	for j in nzc:
		for i in nx:
			var k := j * nx + i
			var wx := at.x + x0 + i * step
			var wz := at.z + z0 + j * step
			P.append(Vector3(wx, ground_y(wx, wz) + 0.012 + H[k], wz))
			var hl := H[k - 1] if i > 0 else H[k]
			var hr := H[k + 1] if i < nx - 1 else H[k]
			var hd := H[k - nx] if j > 0 else H[k]
			var hu := H[k + nx] if j < nzc - 1 else H[k]
			N.append(Vector3(hl - hr, 2.0 * step, hd - hu).normalized())
			var col := dry.lerp(spoil, smoothstep(0.015, 0.05, H[k]) * (1.0 - D[k])).lerp(wetc, D[k])
			var lc := col.srgb_to_linear()
			C.append(Color(lc.r, lc.g, lc.b, A[k]))
			# wall shade: strongest at the foot of the trench walls
			var wall := smoothstep(0.0, 0.5, D[k]) * (1.0 - smoothstep(0.55, 1.0, D[k])) * 2.0
			U.append(Vector2(D[k], clampf(wall, 0.0, 1.0)))
	var ix := PackedInt32Array()
	for j in nzc - 1:
		for i in nx - 1:
			var k := j * nx + i
			if A[k] + A[k + 1] + A[k + nx] + A[k + nx + 1] <= 0.001:
				continue
			ix.append_array(PackedInt32Array([k, k + 1, k + nx, k + 1, k + nx + 1, k + nx]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = P
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = DIG_SHADER
	_stage(m)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	add_child(mi)
	var hw := mat(Color("#8A6440"), Color("#B88A5A"), 0, 1.4, 0.8)
	var steel := mat(Color("#5A5E64"), Color("#9AA0A8"), 0, 1.4, 0.3)
	var sb := Basis.from_euler(Vector3(0.3, 0.4, -0.28))
	var base := at + Vector3(-0.8, ground_y(at.x - 0.8, at.z - 0.45) + 0.1, -0.45)
	var sh := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.03; sc.bottom_radius = 0.035; sc.height = 1.2; sc.radial_segments = 8; sc.rings = 1
	sh.mesh = sc
	sh.material_override = hw
	sh.transform = Transform3D(sb, base + sb * Vector3(0, 0.75, 0))
	add_child(sh)
	var blade := MeshInstance3D.new()
	blade.mesh = rbox_mesh(Vector3(0.26, 0.32, 0.03), 0.02)
	blade.material_override = steel
	blade.transform = Transform3D(sb, base + sb * Vector3(0, 0.05, 0))
	add_child(blade)
	var grip := MeshInstance3D.new()
	grip.mesh = rbox_mesh(Vector3(0.2, 0.05, 0.05), 0.02)
	grip.material_override = hw
	grip.transform = Transform3D(sb, base + sb * Vector3(0, 1.36, 0))
	add_child(grip)

func _starfish(at: Vector3, s: float) -> void:
	var m := mat(Color("#FF6A3A"), Color("#FFA87A"), 0, 0.3, 0.75)
	for k in 5:
		var a := TAU * k / 5.0
		ball(at + Vector3(cos(a) * 0.32 * s, 0.05, sin(a) * 0.32 * s), 0.38 * s, m, Vector3(1.0, 0.3, 0.35), 8, Vector3(0, -a, 0), false)
	ball(at + Vector3(0, 0.07, 0), 0.2 * s, m, Vector3(1, 0.5, 1), 8, Vector3.ZERO, false)
	for k in 5:
		var a := TAU * k / 5.0
		ball(at + Vector3(cos(a) * 0.3 * s, 0.1 * s + 0.04, sin(a) * 0.3 * s), 0.035 * s, mat(Color("#FFE0C0")), Vector3.ONE, 6)

## Scallop: a fan of ribs fanning out from the hinge.
func _scallop(at: Vector3, s: float, col: Color) -> void:
	var m := mat(col.darkened(0.15), col, at.y, at.y + 0.15, 0.55)
	var ry := rng.randf() * TAU
	var b := Basis(Vector3.UP, ry)
	for k in 7:
		var a := -0.9 + k * 0.3
		var d := b * Vector3(sin(a), 0, cos(a))
		tube(at, [Vector3(0, 0.03, 0), d * s * 0.6 + Vector3(0, 0.07 * s / 0.2 * 0.6, 0), d * s + Vector3(0, 0.02, 0)], [0.02, 0.05 * s / 0.2, 0.04 * s / 0.2], m, 5, false)
	_place(_pbox(Vector3(0.14 * s / 0.2, 0.04, 0.06)), m, at + b * Vector3(0, 0.03, -0.03), Vector3(0, ry, 0), Vector3.ONE, false)

# ---- the ship ---------------------------------------------------------------------------------
const L := 15.0
const BEAM := 2.3

func _hw(t: float) -> float:
	if t >= 0.0:
		return BEAM * pow(maxf(0.0, 1.0 - t * t), 0.55)
	return BEAM * 0.95 * pow(maxf(0.0, 1.0 - pow(-t, 6.0)), 0.3)

func _keel(t: float) -> float:
	return -1.9 * (1.0 - pow(absf(t), 3.0)) + (0.6 * t * t * t if t > 0.0 else 0.0)

func _sheer(t: float) -> float:
	return 1.5 + 0.45 * t * t + 1.3 * smoothstep(-0.5, -0.85, t)

func _hp(t: float, v: float, side: float) -> Vector3:
	var y := lerpf(_keel(t), _sheer(t), v)
	var z := side * _hw(t) * pow(sin(v * PI * 0.5), 0.7) * (1.0 - 0.07 * smoothstep(0.75, 1.0, v))
	return Vector3(t * L * 0.5, y, z)

func _strip(st: SurfaceTool, v0: float, v1: float, inner := false) -> void:
	var segs := 28
	for side in [-1.0, 1.0]:
		for k in segs:
			var t0 := lerpf(-0.97, 1.0, float(k) / segs)
			var t1 := lerpf(-0.97, 1.0, float(k + 1) / segs)
			var a := _hp(t0, v0, side); var b := _hp(t1, v0, side)
			var c := _hp(t0, v1, side); var d := _hp(t1, v1, side)
			if inner:
				var sh := Vector3(0, 0, -side * 0.12)
				a += sh; b += sh; c += sh; d += sh
			var flip: bool = (side > 0.0) != inner
			var tri := [a, c, b, b, c, d] if flip else [a, b, c, b, d, c]
			for v in tri:
				st.add_vertex(v)

func _ship(at: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rot
	add_child(n)
	var plank_a := mat(Color("#4A2E1C"), Color("#7A4E30"), -2, 2, 0.8)
	var plank_b := mat(Color("#5A3A24"), Color("#8A5A38"), -2, 2, 0.8)
	var paint := mat(Color("#B8862E"), Color("#E0B04A"), 0, 3, 0.6)
	var black := mat(Color("#18161A"), Color("#2A262A"), -2, 4, 0.6)
	var trim := mat(Color("#C89A3A"), Color("#F0C860"), 0, 5, 0.35)
	var deck_m := mat(Color("#8A6A48"), Color("#B08C62"), 0, 4, 0.85)
	var spar := mat(Color("#4A3020"), Color("#6A4A30"), 0, 15, 0.8)
	var rope := mat(Color("#2A2018"), Color("#3A3024"), 0, 15, 0.9)
	var add := func(mesh: Mesh, m: Material, xf: Transform3D):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh; mi.material_override = m; mi.transform = xf
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	# hull: strakes of planking, a black wale, a painted gunport band
	var bands := [[0.0, 0.14, plank_a], [0.14, 0.28, plank_b], [0.28, 0.42, plank_a], [0.42, 0.53, plank_b], [0.53, 0.58, black], [0.58, 0.8, paint], [0.8, 0.84, black], [0.84, 1.0, plank_b]]
	for bd in bands:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_strip(st, bd[0], bd[1])
		st.generate_normals()
		add.call(st.commit(), bd[2], Transform3D.IDENTITY)
	var ist := SurfaceTool.new()
	ist.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(ist, 0.78, 1.0, true)
	ist.generate_normals()
	add.call(ist.commit(), plank_a, Transform3D.IDENTITY)
	# deck
	var dst := SurfaceTool.new()
	dst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 28:
		var t0 := lerpf(-0.95, 0.97, k / 28.0)
		var t1 := lerpf(-0.95, 0.97, (k + 1) / 28.0)
		var yd0 := _sheer(t0) - 0.45
		var yd1 := _sheer(t1) - 0.45
		var a := Vector3(t0 * L * 0.5, yd0, -_hw(t0) * 0.93); var b := Vector3(t1 * L * 0.5, yd1, -_hw(t1) * 0.93)
		var c := Vector3(t0 * L * 0.5, yd0, _hw(t0) * 0.93); var d := Vector3(t1 * L * 0.5, yd1, _hw(t1) * 0.93)
		for v in [a, b, c, c, b, d]:
			dst.add_vertex(v)
	dst.generate_normals()
	add.call(dst.commit(), deck_m, Transform3D.IDENTITY)
	# transom with stern windows
	var tst := SurfaceTool.new()
	tst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 10:
		var v0 := k / 10.0
		var v1 := (k + 1) / 10.0
		var a := _hp(-0.97, v0, -1.0); var b := _hp(-0.97, v1, -1.0)
		var c := _hp(-0.97, v0, 1.0); var d := _hp(-0.97, v1, 1.0)
		for v in [a, c, b, b, c, d]:
			tst.add_vertex(v)
	tst.generate_normals()
	add.call(tst.commit(), plank_b, Transform3D.IDENTITY)
	var glow := mat(Color(1.0, 0.75, 0.4), Color(1.0, 0.85, 0.55), 0, 9, 0.4, Color(1.0, 0.65, 0.3), 1.6)
	# rails along the sheer, gold-trimmed
	for side in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for k in 21:
			var t := lerpf(-0.97, 1.0, k / 20.0)
			pts.append(_hp(t, 1.0, side) + Vector3(0, 0.05, 0))
			rad.append(0.07)
		add.call(_tube(pts, rad, 6), trim, Transform3D.IDENTITY)
		var wpts := PackedVector3Array()
		for k in 21:
			var t := lerpf(-0.97, 1.0, k / 20.0)
			wpts.append(_hp(t, 0.555, side) + Vector3(0, 0, side * 0.04))
		add.call(_tube(wpts, rad, 6), black, Transform3D.IDENTITY)
		# gun ports with open red lids and cannon muzzles
		for g in 8:
			var t := lerpf(-0.48, 0.5, g / 7.0)
			var p := _hp(t, 0.69, side) + Vector3(0, 0, side * 0.05)
			add.call(_pbox(Vector3(0.42, 0.42, 0.1)), black, Transform3D(Basis.IDENTITY, p))
			add.call(_pbox(Vector3(0.46, 0.06, 0.48)), mat(Color("#A82A1E"), Color("#D84A30"), 0, 4, 0.6), Transform3D(Basis(Vector3.RIGHT, side * 0.5), p + Vector3(0, 0.3, side * 0.18)))
			var cm := CylinderMesh.new()
			cm.top_radius = 0.08; cm.bottom_radius = 0.11; cm.height = 0.7; cm.radial_segments = 10; cm.rings = 1
			add.call(cm, black, Transform3D(Basis(Vector3.RIGHT, side * PI * 0.5), p + Vector3(0, 0, side * 0.25)))
		# stern-castle windows and a stern lantern
		for k in 3:
			var t := -0.9 + k * 0.1
			add.call(_pbox(Vector3(0.45, 0.5, 0.08)), glow, Transform3D(Basis.IDENTITY, _hp(t, 0.93, side) + Vector3(0, 0, side * 0.04)))
			add.call(_pbox(Vector3(0.55, 0.6, 0.06)), trim, Transform3D(Basis.IDENTITY, _hp(t, 0.93, side) + Vector3(0, 0, side * 0.01)))
	var lsp := SphereMesh.new()
	lsp.radius = 0.25; lsp.height = 0.6; lsp.radial_segments = 10; lsp.rings = 6
	add.call(lsp, glowmat(Color(1.0, 0.7, 0.3), 4.0), Transform3D(Basis.IDENTITY, Vector3(-L * 0.5 * 0.97 - 0.1, _sheer(-0.97) + 0.6, 0)))
	# bowsprit and figurehead knob
	var bs := CylinderMesh.new()
	bs.top_radius = 0.07; bs.bottom_radius = 0.16; bs.height = 6.0; bs.radial_segments = 8; bs.rings = 1
	var bsb := Basis(Vector3.BACK, -PI * 0.5 + 0.32)
	var bs_root := Vector3(L * 0.5 - 0.3, _sheer(1.0) - 0.1, 0)
	add.call(bs, spar, Transform3D(bsb, bs_root + bsb * Vector3(0, 3.0, 0)))
	var bs_tip: Vector3 = bs_root + bsb * Vector3(0, 6.0, 0)
	# masts, yards, crow's nest
	var sail_st := SurfaceTool.new()
	sail_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var masts := [[0.42, 11.0, 5.4], [-0.02, 13.5, 6.4], [-0.52, 9.5, 4.6]]
	var tops := []
	var yaw := 0.75
	for mi in masts.size():
		var ms: Array = masts[mi]
		var mx: float = ms[0] * L * 0.5
		var deck_y: float = _sheer(ms[0]) - 0.45
		var mh: float = ms[1]
		var cm := CylinderMesh.new()
		cm.top_radius = 0.11; cm.bottom_radius = 0.22; cm.height = mh; cm.radial_segments = 10; cm.rings = 1
		add.call(cm, spar, Transform3D(Basis.IDENTITY, Vector3(mx, deck_y + mh * 0.5, 0)))
		var top := Vector3(mx, deck_y + mh, 0)
		tops.append(top)
		if mi == 1:
			var cn := CylinderMesh.new()
			cn.top_radius = 0.75; cn.bottom_radius = 0.55; cn.height = 0.5; cn.radial_segments = 14; cn.rings = 1
			add.call(cn, spar, Transform3D(Basis.IDENTITY, Vector3(mx, deck_y + mh * 0.74, 0)))
		# yards braced round so the sails catch the light toward the beach
		var yb := Basis(Vector3.UP, yaw)
		var yw: float = ms[2]
		var levels := [[0.36, 1.0], [0.62, 0.8], [0.86, 0.6]] if mi != 2 else [[0.42, 1.0], [0.72, 0.75]]
		for li in levels.size():
			var lv: Array = levels[li]
			var y: float = deck_y + mh * lv[0]
			var w: float = yw * lv[1]
			var yc := CylinderMesh.new()
			yc.top_radius = 0.07; yc.bottom_radius = 0.07; yc.height = w + 0.6; yc.radial_segments = 6; yc.rings = 1
			add.call(yc, spar, Transform3D(yb * Basis(Vector3.RIGHT, PI * 0.5), Vector3(mx, y, 0)))
			var next_y: float = (deck_y + mh * levels[li - 1][0]) if li > 0 else deck_y + 1.2
			if li == 0:
				next_y = deck_y + 1.5
			# a sail hangs below this yard down to the yard (or the rail) beneath
			var sh := (y - next_y) * 0.92 if li > 0 else (y - next_y) * 0.95
			_sail(sail_st, Vector3(mx, y - 0.05, 0), yb, w * 0.95, sh, 0.55 + 0.1 * li)
		# shrouds down to the rails, both sides
		for side in [-1.0, 1.0]:
			for k in 3:
				var foot := Vector3(mx - 0.5 + k * 0.5, _sheer(ms[0]) + 0.05, side * _hw(ms[0]) * 0.98)
				add.call(_tube(PackedVector3Array([foot, top - Vector3(0, mh * 0.25, 0)]), PackedFloat32Array([0.025, 0.02]), 4), rope, Transform3D.IDENTITY)
	# stays fore and aft
	var stays := [[tops[0], bs_tip], [tops[1], tops[0] - Vector3(0, 1.0, 0)], [tops[2], tops[1] - Vector3(0, 2.5, 0)], [tops[2], Vector3(-L * 0.5 * 0.97, _sheer(-0.97) + 0.3, 0)], [tops[0] - Vector3(0, 3.5, 0), bs_tip]]
	for sy in stays:
		add.call(_tube(PackedVector3Array([sy[0], sy[1]]), PackedFloat32Array([0.025, 0.025]), 4), rope, Transform3D.IDENTITY)
	# jib from the foremast down to the bowsprit
	_jib(sail_st, tops[0] - Vector3(0, 1.2, 0), bs_tip - Vector3(0.3, 0.1, 0), Vector3(L * 0.5 * 0.42 + 0.6, _sheer(0.42) + 0.6, 0))
	# the Jolly Roger at the main truck
	_flag(sail_st, tops[1] + Vector3(0, 0.05, 0), 1.9, 1.2)
	sail_st.generate_normals()
	var sm := ShaderMaterial.new()
	sm.shader = SAIL_SHADER
	var smi := MeshInstance3D.new()
	smi.mesh = sail_st.commit()
	smi.material_override = sm
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(smi)
	# a little foam where the hull meets the sea
	var foam := mat(Color("#D8F4F8"), Color("#FFFFFF"), -0.5, 0.0, 0.4)
	for k in 12:
		var t := lerpf(-0.9, 0.95, k / 11.0)
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := _hp(t, 0.42, side)
		add.call(_sphere(0.5, 8), foam, Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 0.06, 0.6)), Vector3(p.x, 0.02, p.z + side * 0.2)))
	# lift everything to the arena root so the static parts merge
	for c in n.get_children():
		var xf: Transform3D = n.transform * c.transform
		n.remove_child(c)
		add_child(c)
		c.transform = xf
		if c.material_override == sm:
			c.set_meta("keep", true)
	n.queue_free()

## A plain 12-triangle box for small far detail on the ship (20 m out a
## rounded box's 192 triangles are invisible).
func _pbox(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm

func _sail(st: SurfaceTool, top: Vector3, b: Basis, w: float, h: float, billow: float) -> void:
	var nx := 8
	var ny := 6
	var grid := []
	for j in ny + 1:
		var row := []
		var v := float(j) / ny
		for i in nx + 1:
			var u := float(i) / nx
			var foot_w := lerpf(1.0, 1.12, v)
			var x := (u - 0.5) * w * foot_w
			var y := -v * h + 0.25 * h * v * sin(u * PI) * 0.4
			var z := billow * sin(u * PI) * sin(clampf(v * 1.1, 0.0, 1.0) * PI * 0.85) * (0.6 + 0.4 * v)
			row.append([top + b * Vector3(z, y, x), Vector2(u, v)])
		grid.append(row)
	for j in ny:
		for i in nx:
			var q := [grid[j][i], grid[j + 1][i], grid[j][i + 1], grid[j][i + 1], grid[j + 1][i], grid[j + 1][i + 1]]
			for p in q:
				st.set_color(Color(0, 0, 0, 1))
				st.set_uv(p[1])
				st.add_vertex(p[0])

func _jib(st: SurfaceTool, head: Vector3, tack: Vector3, clew: Vector3) -> void:
	var n := 6
	for j in n:
		for i in n - j:
			var f := func(a: float, b: float) -> Vector3:
				var p: Vector3 = head + (tack - head) * a + (clew - head) * b
				return p + Vector3(0, 0, 0.35 * sin(PI * clampf(a + b, 0.0, 1.0)) * (1.0 - absf(a - b)))
			var a0 := float(j) / n
			var b0 := float(i) / n
			var d := 1.0 / n
			var tris := [[a0, b0], [a0 + d, b0], [a0, b0 + d]]
			if i < n - j - 1:
				tris += [[a0 + d, b0], [a0 + d, b0 + d], [a0, b0 + d]]
			for t in tris:
				st.set_color(Color(0, 0, 0, 1))
				st.set_uv(Vector2(t[1], t[0]))
				st.add_vertex(f.call(t[0], t[1]))

func _flag(st: SurfaceTool, hoist: Vector3, w: float, h: float) -> void:
	var nx := 8
	var ny := 4
	for j in ny:
		for i in nx:
			var pts := []
			for q in [[i, j], [i, j + 1], [i + 1, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
				var u := float(q[0]) / nx
				var v := float(q[1]) / ny
				pts.append([hoist + Vector3(-u * w, -v * h, 0), Vector2(u, v)])
			for p in pts:
				st.set_color(Color(1, 0, 0, 1))
				st.set_uv(p[1])
				st.add_vertex(p[0])

# ---- the open sea and the far islands (round 6) -------------------------------------------
# The kit water stays for the turquoise shallows and the foam at the beach;
# from a few metres out an overlay of our own takes over (fading in, so there is
# no seam): turquoise deepening to blue toward the horizon, soft swell crests,
# a broad sun sheen on the sun's side and darker water away from it, the old
# sparkle band, and its own haze into the horizon. Then three layers of
# islands, each hazier than the one in front: green slopes lit from the sun
# side, a sand rim at the waterline and palms fringing the tops. One mesh, one
# draw (it replaces the glint plane): the sea first, the islands after it in
# index order, so the islands sit on the sea without any sorting trouble.
# UV.x: 0 sea, 1 island. UV.y: haze (islands).
var _sv: PackedVector3Array
var _sn: PackedVector3Array
var _sc: PackedColorArray
var _su: PackedVector2Array

func _stri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color, u: Vector2) -> void:
	_sv.append_array(PackedVector3Array([a, b, c]))
	_sn.append_array(PackedVector3Array([na, nb, nc]))
	_sc.append_array(PackedColorArray([ca, cb, cc]))
	_su.append_array(PackedVector2Array([u, u, u]))

func _open_sea() -> void:
	_sv = PackedVector3Array()
	_sn = PackedVector3Array()
	_sc = PackedColorArray()
	_su = PackedVector2Array()
	var gd: Dictionary = T.ground
	var isl: Vector2 = gd.island
	var ic: Vector2 = gd.island_c
	# the sea: elliptical rings round the island out to the horizon
	var rings := [1.22, 1.4, 1.65, 2.0, 2.6, 3.5, 5.0, 7.5, 11.0, 17.0, 26.0]
	var segs := 56
	var y := -0.25
	var u := Vector2(0, 0)
	var w := Color(1, 1, 1, 1)
	for k in rings.size() - 1:
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			var p := []
			for q in [[rings[k], a0], [rings[k], a1], [rings[k + 1], a0], [rings[k + 1], a1]]:
				p.append(Vector3(ic.x + cos(q[1]) * isl.x * q[0], y, ic.y + sin(q[1]) * isl.y * q[0]))
			_stri(p[0], p[2], p[1], Vector3.UP, Vector3.UP, Vector3.UP, w, w, w, u)
			_stri(p[1], p[2], p[3], Vector3.UP, Vector3.UP, Vector3.UP, w, w, w, u)
	# far layer first (hazy blue), then the middle, then the near green islands
	_isle(Vector3(-52, 0, -118), 34.0, 10.0, 7.5, 0.74, 3, 0)
	_isle(Vector3(26, 0, -126), 40.0, 11.0, 6.5, 0.76, 4, 0)
	_isle(Vector3(-4, 0, -80), 22.0, 8.0, 7.0, 0.56, 5, 6)
	_isle(Vector3(47, 0, -76), 17.0, 7.0, 5.5, 0.58, 6, 5)
	_isle(Vector3(-30, 0, -50), 10.5, 5.0, 4.6, 0.34, 7, 8)
	_isle(Vector3(-14, 0, -54), 4.0, 2.4, 1.7, 0.38, 8, 3)
	_isle(Vector3(32, 0, -52), 11.0, 5.5, 5.0, 0.36, 9, 8)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _sv
	arr[Mesh.ARRAY_NORMAL] = _sn
	arr[Mesh.ARRAY_COLOR] = _sc
	arr[Mesh.ARRAY_TEX_UV] = _su
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = SEA_SHADER
	m.set_shader_parameter("noise_tex", noise_tex)
	m.set_shader_parameter("island", isl)
	m.set_shader_parameter("island_c", ic)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	mi.set_meta("no_contact", true)
	add_child(mi)

## One island: a noisy mound with a sand rim at the waterline, green slopes, a
## darker wooded crown, grey cliff on its steep side, and palms along the top.
func _isle(c: Vector3, rx: float, rz: float, h: float, haze: float, seed: int, palms: int) -> void:
	var fn := FastNoiseLite.new()
	fn.seed = seed
	fn.frequency = 1.6
	var segs := 28
	var rf := [1.08, 1.0, 0.94, 0.84, 0.7, 0.54, 0.36, 0.18, 0.0]
	var peak := Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.2, 0.1))
	var P := []
	for k in rf.size():
		var ring := []
		for j in segs:
			var a := TAU * j / segs
			var d := Vector2(cos(a), sin(a))
			var wob := 1.0 + 0.18 * fn.get_noise_2d(d.x, d.y) + 0.06 * sin(a * 5.0 + seed)
			var r: float = rf[k] * wob
			var q: Vector2 = d * r + peak * (1.0 - float(rf[k]))
			var hy: float
			if k == 0:
				hy = -0.9
			elif k == 1:
				hy = 0.1
			else:
				var t: float = 1.0 - float(rf[k])
				hy = 0.1 + h * pow(t, 0.75) * (0.85 + 0.3 * fn.get_noise_2d(d.x * 2.0 + 5.0, d.y * 2.0))
			ring.append(c + Vector3(q.x * rx, hy, q.y * rz))
		P.append(ring)
	var sand := Color("#E2D2A2")
	var meadow := Color("#8CBA72")
	var wood := Color("#4E8A56")
	var crown := Color("#3A7448")
	var cliff := Color("#8C8A7A")
	var u := Vector2(1, haze)
	var cols := []
	for k in rf.size():
		var row := []
		for j in segs:
			var col: Color
			if k <= 1:
				col = sand
			elif k == 2:
				col = meadow.lerp(sand, 0.35)
			elif k == 3:
				col = meadow
			elif k <= 5:
				col = meadow.lerp(wood, 0.6)
			elif k == 6:
				col = wood
			else:
				col = crown
			# a grey cliff face on the side away from the sun
			var a := TAU * j / segs
			if k >= 3 and k <= 6 and cos(a) < -0.55 and sin(a) > -0.2:
				col = col.lerp(cliff, 0.55)
			col = col.darkened(rng.randf() * 0.06)
			row.append(col.srgb_to_linear())
		cols.append(row)
	# smooth normals (soft slopes, no facet spokes): average the faces round each vertex
	var NS := []
	for k in rf.size():
		var row := []
		row.resize(segs)
		row.fill(Vector3.ZERO)
		NS.append(row)
	for k in rf.size() - 1:
		for j in segs:
			var j1 := (j + 1) % segs
			var fnm := ((P[k + 1][j] as Vector3) - (P[k][j] as Vector3)).cross((P[k][j1] as Vector3) - (P[k][j] as Vector3))
			if fnm.y < 0.0:
				fnm = -fnm
			for kk in [[k, j], [k, j1], [k + 1, j], [k + 1, j1]]:
				NS[kk[0]][kk[1]] += fnm
	for k in rf.size() - 1:
		for j in segs:
			var j1 := (j + 1) % segs
			var a: Vector3 = P[k][j]
			var b: Vector3 = P[k][j1]
			var d: Vector3 = P[k + 1][j]
			var e: Vector3 = P[k + 1][j1]
			var na: Vector3 = (NS[k][j] as Vector3).normalized()
			var nb: Vector3 = (NS[k][j1] as Vector3).normalized()
			var nd: Vector3 = (NS[k + 1][j] as Vector3).normalized()
			var ne: Vector3 = (NS[k + 1][j1] as Vector3).normalized()
			_stri(a, d, b, na, nd, nb, cols[k][j], cols[k + 1][j], cols[k][j1], u)
			_stri(b, d, e, nb, nd, ne, cols[k][j1], cols[k + 1][j], cols[k + 1][j1], u)
	# palms: a thin leaning trunk and a star of drooping fronds
	var trunk := Color("#6E5A40").srgb_to_linear()
	var leaf := Color("#2E7A3A").srgb_to_linear()
	var leaf2 := Color("#4E9A44").srgb_to_linear()
	for i in palms:
		var k := rng.randi_range(4, 7)
		var j := rng.randi_range(0, segs - 1)
		var base: Vector3 = (P[k][j] as Vector3).lerp(P[k][(j + 1) % segs], rng.randf())
		if base.z > c.z + rz * 0.35:
			base = base.lerp(Vector3(c.x, base.y, c.z), 0.4)
		var ph := rng.randf_range(1.6, 2.6) * clampf(h / 6.0, 0.6, 1.2)
		var top := base + Vector3(rng.randf_range(-0.5, 0.5), ph, 0)
		var tw := 0.09 * ph
		_stri(base + Vector3(-tw, -0.2, 0), top + Vector3(-tw * 0.5, 0, 0), base + Vector3(tw, -0.2, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, trunk, trunk, trunk, u)
		_stri(base + Vector3(tw, -0.2, 0), top + Vector3(-tw * 0.5, 0, 0), top + Vector3(tw * 0.5, 0, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK, trunk, trunk, trunk, u)
		var nf := 6
		for f in nf:
			var a := TAU * f / nf + rng.randf_range(-0.3, 0.3)
			var ln := ph * rng.randf_range(0.45, 0.6)
			var dir := Vector3(cos(a), 0, sin(a) * 0.6)
			var mid := top + dir * ln * 0.55 + Vector3(0, ln * 0.12, 0)
			var tip := top + dir * ln + Vector3(0, -ln * 0.35, 0)
			var side := Vector3(-dir.z, 0, dir.x) * ln * 0.14
			var lc: Color = leaf if f % 2 == 0 else leaf2
			_stri(top, mid + side, tip, Vector3.UP, Vector3.UP, Vector3.UP, lc, lc, lc, u)
			_stri(top, tip, mid - side, Vector3.UP, Vector3.UP, Vector3.UP, lc, lc, lc, u)
