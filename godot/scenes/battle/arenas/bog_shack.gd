# Bog Shack: a mossy island in a misty swamp at dusk. Cypress trees with hanging
# moss, a shack on stilts with a glowing window, reeds, lily pads with flowers,
# a fallen log, lanterns on posts, fireflies and low mist.
extends ArenaKit

func theme() -> Dictionary:
	return {
		"shafts": {"count": 7, "col": Color(1.0, 0.78, 0.6), "alpha": 0.12, "x": Vector2(-10.0, 10.0), "z": Vector2(-10.0, -3.0), "w": Vector2(0.7, 1.8), "len": 18.0},
		"fog_amt": 0.85, "fog_begin": 12.0, "fog_end": 42.0,
		"grime_col": Color(0.18, 0.22, 0.13),
		"grime": 0.7,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(5.5, 15.0), "dark": 0.55, "tint": Color(0.75, 0.82, 0.9)},
		"contrast": 1.1,
		"sky": {"zenith": Color("#3B3C78"), "horizon": Color("#E09A7A"), "below": Color("#6A6A70"), "sun_dir": Vector3(-0.3, 0.1, -0.95),
			"sun_col": Color(1.0, 0.7, 0.45), "halo": 0.8, "clouds": 0.4, "cloud_col": Color("#E8A890"), "cloud_shade": Color("#6E5A88")},
		"amb": Color("#A6A0C8"), "amb_e": 0.3,
		"sun": Color(1.0, 0.8, 0.6), "sun_e": 1.35, "sun_rot": Vector3(-14, -50, 0),
		"fill": Color("#8FA6E8"), "fill_e": 0.38,
		"exposure": 1.0, "glow_th": 0.95, "glow": 0.5,
		"fog": Color("#B89AA8"), "fog_d": 0.028, "fog_h": 0.3, "fog_hd": 0.4,
		"ground": {"dust": Color("#4A4A30"), "shore_wet": 1.0, "puddles": 0.9, "wear": 0.5, "pattern": 0, "hill": 0.6, "c1": Color("#4E6E34"), "c2": Color("#6E8A3E"), "c3": Color("#4E5430"), "c4": Color("#E8D86A"),
			"island": Vector2(10.5, 5.6), "island_c": Vector2(0.0, -0.8), "island_sink": 1.6, "glow_col": Color(1.0, 0.75, 0.35)},
		"water": {"deep": Color("#203A2E"), "shallow": Color("#3E5E3A"), "sky": Color("#C9A0A0"), "y": -0.3, "foam": 0.25, "murk": 0.5, "ripple": 0.5, "speed": 0.5},
		"motes": [{"amount": 60, "col": Color(0.85, 1.0, 0.4), "energy": 5.0, "size": 0.06, "box": Vector3(12, 2.0, 7), "pos": Vector3(0, 1.8, -3)}],
		"mist": {"col": Color(0.85, 0.82, 0.9), "alpha": 0.1, "amount": 50, "y": 0.0},
	}

func dress() -> void:
	_shack(Vector3(6.5, 0, -9.5))
	for p in [[-8.5, -6.5, 1.3], [-12.5, -3.0, 1.15], [11.5, -4.0, 1.0], [-4.0, -12.0, 1.2], [2.0, -16.0, 1.3], [-14.0, -12.0, 1.4], [14.0, -13.0, 1.2]]:
		_cypress(Vector3(p[0], -0.2, p[1]), p[2])
	_log(Vector3(-6.4, 0, -2.6), 0.4)
	for i in 30:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * 10.0, -0.1, sin(a) * 5.4 - 0.8)
		if p.z > 2.5:
			continue
		_reeds(p, rng.randf_range(0.8, 1.3))
	for i in 18:
		var p := Vector3(rng.randf_range(-16, 16), -0.27, rng.randf_range(-16, -6))
		if abs(p.x) < 9.0 and p.z > -9.0:
			continue
		_lily(p, rng.randf_range(0.4, 0.8), i % 3 == 0)
	for p in [Vector3(-5.2, 0, -4.4), Vector3(4.8, 0, -4.8)]:
		_post_lantern(p)
	for i in 8:
		var a := rng.randf() * TAU
		rock(Vector3(cos(a) * rng.randf_range(5.5, 8.5), 0, sin(a) * 3.2 - 2.5), rng.randf_range(0.3, 0.7), Color("#5E5E58"), Color("#7E8A62"))
	for i in 12:
		var p := Vector3(rng.randf_range(-8.5, 8.5), 0, rng.randf_range(-4.5, 2.5))
		if abs(p.x) < 4.5:
			continue
		_toadstool(p, rng.randf_range(0.5, 0.9))
	# far treeline silhouettes
	for i in 16:
		var x := -40.0 + i * 5.2
		_cypress(Vector3(x, -0.3, -30.0 - rng.randf() * 8.0), rng.randf_range(1.4, 1.9), false)
	grass({"count": 1800, "rect": Rect2(-14, -12, 28, 16), "root": Color("#2E3E1E"), "tip": Color("#8A9A4A"), "smin": 0.9, "smax": 1.8, "wind": 0.6,
		"skip": func(x, z): return pow(x / 6.0, 2) + pow(z / 2.4, 2) < 1.0})
	litter({"count": 30, "rect": Rect2(-10, -5.5, 20, 9), "kinds": ["twig", "twig", "leaf", "pebble"], "cols": [Color("#4A3A2A"), Color("#5A5A30"), Color("#3A4A2A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	clutter(["root", "root", "rock", "leaves"], 8, Rect2(-10, -5.5, 20, 9))
	skyline(-40.0, -0.3, 8.0, Color("#5A4A60"), "spiky", 31)

func _cypress(at: Vector3, s: float, shadow := true) -> void:
	var bark := mat(Color("#4A3A30"), Color("#6E5A48"), at.y, at.y + 6 * s, 0.9)
	tube(at, [Vector3.ZERO, Vector3(0.1, 2.0 * s, 0), Vector3(-0.1, 4.5 * s, 0.1), Vector3(0.05, 6.5 * s, 0)], [0.9 * s, 0.4 * s, 0.3 * s, 0.18 * s], bark, 9, shadow)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		tube(at, [Vector3(cos(a) * 0.2, 0.6 * s, sin(a) * 0.2), Vector3(cos(a) * 1.1 * s, 0.1, sin(a) * 1.1 * s), Vector3(cos(a) * 1.5 * s, -0.25, sin(a) * 1.5 * s)], [0.25 * s, 0.18 * s, 0.08 * s], bark, 6, shadow)
	var leaf := mat(Color("#2E4E2E"), Color("#5E7E3E"), at.y + 5 * s, at.y + 8 * s, 0.85)
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf()
		var c := at + Vector3(cos(a) * 1.4 * s, 6.4 * s + rng.randf() * 1.0 * s, sin(a) * 0.9 * s)
		ball(c, 1.2 * s, leaf, Vector3(1.3, 0.45, 1.0), 10, Vector3(0, rng.randf() * TAU, 0), shadow)
		if shadow:
			var moss := mat(Color("#7E8E5E"), Color("#A8B47E"), c.y - 2.5 * s, c.y, 0.95)
			for m in 2:
				cyl(c + Vector3(rng.randf_range(-0.6, 0.6) * s, -1.1 * s, rng.randf_range(-0.4, 0.4) * s), 0.08 * s, 0.0, 1.6 * s * rng.randf_range(0.7, 1.2), moss, 5, Vector3(0, 0, PI), false)
	ball(at + Vector3(0, 7.2 * s, 0), 1.3 * s, leaf, Vector3(1.4, 0.5, 1.1), 10, Vector3.ZERO, shadow)

func _shack(at: Vector3) -> void:
	var wood := mat(Color("#5E4A38"), Color("#8A6E50"), at.y, at.y + 5, 0.9)
	for sx in [-1.6, 1.6]:
		for sz in [-1.2, 1.2]:
			cyl(at + Vector3(sx, 0.6, sz), 0.16, 0.2, 2.2, wood, 8)
	box(at + Vector3(0, 1.75, 0), Vector3(4.2, 0.2, 3.2), wood, Vector3.ZERO, 0.05)
	var walls := mat(Color("#6E5A44"), Color("#9A8060"), at.y + 1.8, at.y + 4.5, 0.9)
	for k in 9:
		box(at + Vector3(-1.75 + k * 0.44, 3.05, 1.35), Vector3(0.42, 2.4, 0.14), walls, Vector3(0, 0, rng.randf_range(-0.03, 0.03)), 0.04)
	box(at + Vector3(0, 3.05, 0), Vector3(3.8, 2.4, 2.6), walls, Vector3.ZERO, 0.05)
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(4.8, 1.5, 3.6)
	roof.mesh = pr
	roof.material_override = mat(Color("#4E5E46"), Color("#7A8A5E"), at.y + 4, at.y + 5.8, 0.85)
	roof.position = at + Vector3(0, 5.0, 0)
	roof.rotation.z = 0.04
	add_child(roof)
	box(at + Vector3(-0.8, 3.2, 1.45), Vector3(0.9, 0.8, 0.06), mat(Color(1.0, 0.75, 0.4), Color(1.0, 0.86, 0.55), 0, 9, 0.4, Color(1.0, 0.68, 0.3), 2.6), Vector3.ZERO, 0.02)
	box(at + Vector3(0.9, 2.85, 1.45), Vector3(0.9, 1.9, 0.08), mat(Color("#3E2E22")), Vector3.ZERO, 0.03)
	cyl(at + Vector3(1.3, 5.6, -0.4), 0.22, 0.26, 1.2, mat(Color("#6E6A66")), 10)
	lamp(at + Vector3(-0.8, 3.0, 2.0), Color(1.0, 0.7, 0.35), 2.5, 6.0)
	# porch steps down to the water
	for k in 4:
		box(at + Vector3(0.9, 1.45 - k * 0.42, 1.9 + k * 0.4), Vector3(1.2, 0.12, 0.4), wood, Vector3.ZERO, 0.03)
	motes({"amount": 10, "col": Color(0.7, 0.7, 0.72), "energy": 1.0, "add": false, "size": 0.6, "box": Vector3(0.2, 0.1, 0.2), "pos": at + Vector3(1.3, 6.4, -0.4), "dir": Vector3(0.2, 1, 0), "spread": 15.0, "vel": 0.5, "life": 4.0, "twinkle": 0.6, "tex": soft_dot(64)})

func _log(at: Vector3, rot: float) -> void:
	var bark := mat(Color("#5A4636"), Color("#7A6048"), 0, 1.2, 0.9)
	cyl(at + Vector3(0, 0.45, 0), 0.45, 0.5, 3.6, bark, 12, Vector3(0, rot, PI * 0.5))
	var b := Basis(Vector3.UP, rot)
	for e in [-1.0, 1.0]:
		cyl(at + Vector3(0, 0.45, 0) + b * Vector3(e * 1.81, 0, 0), 0.44, 0.44, 0.04, mat(Color("#C9A877"), Color("#E0C496"), 0, 1, 0.8), 12, Vector3(0, rot, PI * 0.5))
	for k in 3:
		ball(at + Vector3(0, 0.85, 0) + b * Vector3(-1.0 + k * 0.8, 0, 0), 0.22, mat(Color("#6E8A3E"), Color("#8EAA4E"), 0, 1.5, 0.95), Vector3(1.4, 0.4, 1), 8)

func _reeds(at: Vector3, s: float) -> void:
	var m := mat(Color("#5E7A34"), Color("#A8B45E"), at.y, at.y + 1.8 * s, 0.85)
	for k in 5:
		var o := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
		var h := rng.randf_range(1.0, 1.8) * s
		cyl(at + o + Vector3(0, h * 0.5, 0), 0.015, 0.035, h, m, 5, Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)), false)
		if k % 2 == 0:
			cyl(at + o + Vector3(0, h - 0.05, 0), 0.05, 0.05, 0.3, mat(Color("#6E4A2E")), 6, Vector3.ZERO, false)

func _lily(at: Vector3, s: float, flower: bool) -> void:
	cyl(at, 0.6 * s, 0.6 * s, 0.03, mat(Color("#3E6E34"), Color("#5E8E44"), 0, 1, 0.5), 12, Vector3(0, rng.randf() * TAU, 0), false)
	if flower:
		for k in 5:
			var a := TAU * k / 5.0
			ball(at + Vector3(cos(a) * 0.12, 0.08, sin(a) * 0.12), 0.1, mat(Color("#F4B8D0"), Color("#FFE0EC"), 0, 1, 0.6), Vector3(1, 0.5, 1.6), 6, Vector3(0, -a, 0.4), false)
		ball(at + Vector3(0, 0.1, 0), 0.06, mat(Color("#F5D040")), Vector3.ONE, 6, Vector3.ZERO, false)

func _post_lantern(at: Vector3) -> void:
	var wood := mat(Color("#4A3A30"), Color("#6E5A48"), 0, 3, 0.9)
	box(at + Vector3(0, 1.2, 0), Vector3(0.18, 2.4, 0.18), wood, Vector3(0, 0, 0.05), 0.04)
	box(at + Vector3(0.3, 2.35, 0), Vector3(0.7, 0.1, 0.1), wood, Vector3.ZERO, 0.03)
	var l := ball(at + Vector3(0.55, 2.05, 0), 0.17, glowmat(Color(1.0, 0.7, 0.3), 4.5), Vector3(1, 1.3, 1), 10)
	sway(l, 2, 0.08, 1.7)
	lamp(at + Vector3(0.55, 2.0, 0.3), Color(1.0, 0.7, 0.35), 2.0, 5.0)

func _toadstool(at: Vector3, s: float) -> void:
	cyl(at + Vector3(0, 0.2 * s, 0), 0.07 * s, 0.1 * s, 0.4 * s, mat(Color("#E8E0CC")), 8)
	ball(at + Vector3(0, 0.42 * s, 0), 0.26 * s, mat(Color("#C8823A"), Color("#E8A85A"), at.y + 0.3 * s, at.y + 0.6 * s, 0.6), Vector3(1, 0.55, 1), 10)
