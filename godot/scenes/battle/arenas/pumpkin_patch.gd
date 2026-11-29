# Midnight Pumpkin Patch: a friendly Halloween night. Soil rows, pumpkins of all
# sizes, glowing jack-o'-lanterns, curly vines, a wooden fence, a scarecrow, hay
# bales, a tall corn row behind, a big harvest moon, fireflies and ground mist.
extends ArenaKit

func theme() -> Dictionary:
	return {
		"shafts": {"count": 5, "col": Color(0.6, 0.7, 1.0), "alpha": 0.09, "x": Vector2(-9.0, 9.0), "z": Vector2(-9.0, -3.0), "w": Vector2(0.8, 1.8), "len": 16.0},
		"fog_amt": 0.75, "fog_begin": 13.0, "fog_end": 48.0,
		"grime_col": Color(0.25, 0.2, 0.15),
		"grime": 0.5,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(5.0, 14.0), "dark": 0.6, "tint": Color(0.6, 0.65, 1.0)},
		"contrast": 1.12,
		"sky": {"zenith": Color("#141A48"), "horizon": Color("#3E3A88"), "below": Color("#2A2858"), "sun_dir": Vector3(0.35, 0.28, -0.9),
			"sun_col": Color(1.0, 0.78, 0.45), "sun_size": 0.9965, "halo": 0.9, "clouds": 0.3, "cloud_col": Color("#5A5AA0"), "cloud_shade": Color("#2A2A60"), "stars": 1.0},
		"amb": Color("#7A80C8"), "amb_e": 0.3,
		"sun": Color(0.75, 0.82, 1.0), "sun_e": 1.45, "sun_rot": Vector3(-42, -35, 0),
		"fill": Color(1.0, 0.7, 0.45), "fill_e": 0.3, "fill_rot": Vector3(-20, 170, 0),
		"exposure": 1.05, "glow_th": 0.85, "glow": 0.55, "sat": 1.12,
		"fog": Color("#3A3E80"), "fog_d": 0.02, "fog_h": 0.3, "fog_hd": 0.2,
		"ground": {"dust": Color("#5A4A3A"), "puddles": 0.35, "wear": 0.4, "pattern": 5, "hill": 1.4, "c1": Color("#4A3428"), "c2": Color("#6A4A36"), "c3": Color("#3E5A34"), "c4": Color("#C9A24A"), "glow_col": Color(1.0, 0.55, 0.15)},
		"motes": [{"amount": 50, "col": Color(1.0, 0.7, 0.3), "energy": 4.5, "size": 0.05, "box": Vector3(12, 2.0, 7), "pos": Vector3(0, 1.6, -3)}],
		"mist": {"col": Color(0.6, 0.62, 0.95), "alpha": 0.08, "amount": 50, "y": 0.1},
	}

func dress() -> void:
	# corn row behind
	for i in 60:
		var x := -22.0 + i * 0.75 + rng.randf_range(-0.2, 0.2)
		_corn(Vector3(x, 0, -11.0 + rng.randf_range(-0.8, 0.8)), rng.randf_range(2.6, 3.4))
	fence(Vector3(-14, 0, -7.5), Vector3(-4, 0, -7.8), Color("#7A5A3E"), 7)
	fence(Vector3(4, 0, -7.8), Vector3(14, 0, -7.5), Color("#7A5A3E"), 7)
	_scarecrow(Vector3(-3.0, 0, -8.8))
	var hm := mat(Color("#B8923E"), Color("#D8B460"), 0, 1.4, 0.95)
	box(Vector3(8.6, 0.45, -5.6), Vector3(1.8, 0.9, 1.0), hm, Vector3(0, 0.3, 0), 0.15)
	box(Vector3(9.5, 0.45, -4.6), Vector3(1.8, 0.9, 1.0), hm, Vector3(0, -0.2, 0), 0.15)
	box(Vector3(9.0, 1.35, -5.1), Vector3(1.8, 0.9, 1.0), hm, Vector3(0, 0.1, 0), 0.15)
	_pumpkin(Vector3(9.0, 1.8, -5.1), 0.55, true)
	# jack-o'-lanterns lighting the ring edge
	for p in [Vector3(-6.4, 0, -3.8), Vector3(6.2, 0, -3.6), Vector3(-8.6, 0, 0.8), Vector3(8.4, 0, 1.0), Vector3(0.6, 0, -6.4)]:
		_pumpkin(p, rng.randf_range(0.7, 0.95), true)
	for i in 30:
		var p := Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-9.5, 3.0))
		if abs(p.x) < 5.0 and p.z > -5.0:
			continue
		_pumpkin(p, rng.randf_range(0.3, 0.7), false)
	for i in 10:
		var p := Vector3(rng.randf_range(-12, 12), 0.05, rng.randf_range(-8, 2))
		if abs(p.x) < 5.0 and p.z > -5.0:
			continue
		_vine(p)
	_tree(Vector3(-12.5, 0, -6.0))
	_tree(Vector3(13.0, 0, -8.0))
	# distant barn
	var red := mat(Color("#7A2A2A"), Color("#A84A3E"), 0, 6, 0.85)
	box(Vector3(14.0, 2.5, -22.0), Vector3(7, 5, 5), red, Vector3(0, -0.4, 0), 0.1)
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(7.8, 2.6, 5.6)
	roof.mesh = pr
	roof.material_override = mat(Color("#3A3448"))
	roof.position = Vector3(14.0, 6.3, -22.0)
	roof.rotation.y = -0.4
	add_child(roof)
	box(Vector3(13.2, 2.6, -19.3), Vector3(1.2, 1.0, 0.1), glowmat(Color(1.0, 0.75, 0.35), 2.5), Vector3(0, -0.4, 0), 0.02)
	grass({"count": 1600, "rect": Rect2(-16, -10.5, 32, 15), "root": Color("#4A4A22"), "tip": Color("#C8B060"), "smin": 0.8, "smax": 1.5,
		"skip": func(x, z): return absf(x) < 9.0 and z > -9.0})
	litter({"count": 40, "rect": Rect2(-12, -8, 24, 11.5), "kinds": ["straw", "straw", "leaf", "twig"], "cols": [Color("#C8A04A"), Color("#B8702E"), Color("#5A3A2A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	clutter(["hay", "hay", "leaves", "crate"], 9, Rect2(-12, -8, 24, 11))
	skyline(-40.0, 0.5, 7.0, Color("#1E2050"), "trees", 21)
	skyline(-58.0, 0.5, 11.0, Color("#2E2E6A"), "hills", 22)

func _pumpkin(at: Vector3, s: float, lit: bool) -> void:
	var col := Color("#F07A1E") if rng.randf() > 0.2 else Color("#E8A030")
	var m := mat(col.darkened(0.25), col.lightened(0.08), at.y, at.y + 1.2 * s, 0.55)
	var ry := rng.randf() * TAU if not lit else rng.randf_range(-0.3, 0.3)
	for k in 8:
		var a := TAU * k / 8.0 + ry
		ball(at + Vector3(cos(a) * 0.32 * s, 0.5 * s, sin(a) * 0.32 * s), 0.5 * s, m, Vector3(0.6, 0.95, 0.6), 12, Vector3(0, -a, 0))
	ball(at + Vector3(0, 0.5 * s, 0), 0.6 * s, m, Vector3(1, 0.85, 1), 14)
	tube(at + Vector3(0, 0.95 * s, 0), [Vector3.ZERO, Vector3(0.05, 0.2, 0) * s, Vector3(0.18, 0.32, 0.04) * s], [0.09 * s, 0.07 * s, 0.05 * s], mat(Color("#5A6A2E"), Color("#7A8A3E"), 0, 9, 0.8), 6)
	if lit:
		var g := glowmat(Color(1.0, 0.72, 0.2), 4.5)
		var f := at + Vector3(0, 0.55 * s, 0.86 * s * 0.85)
		for sx in [-1.0, 1.0]:
			var e := MeshInstance3D.new()
			var pr := PrismMesh.new()
			pr.size = Vector3(0.28, 0.24, 0.12) * s
			e.mesh = pr
			e.material_override = g
			e.position = f + Vector3(sx * 0.22 * s, 0.14 * s, 0)
			add_child(e)
		box(f + Vector3(0, -0.14 * s, 0.0), Vector3(0.5, 0.11, 0.12) * s, g, Vector3.ZERO, 0.02)
		for k in 3:
			box(f + Vector3(-0.17 * s + k * 0.17 * s, -0.08 * s, 0.0), Vector3(0.08, 0.1, 0.12) * s, g, Vector3.ZERO, 0.01)
		lamp(at + Vector3(0, 0.6 * s, 0.9 * s), Color(1.0, 0.55, 0.2), 1.6, 3.5)

func _corn(at: Vector3, h: float) -> void:
	var stalk := mat(Color("#5E6A2E"), Color("#A8A050"), 0, h, 0.85)
	cyl(at + Vector3(0, h * 0.5, 0), 0.04, 0.07, h, stalk, 5, Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06)), false)
	for k in 3:
		var y := h * (0.35 + k * 0.2)
		var a := rng.randf() * TAU
		box(at + Vector3(cos(a) * 0.35, y, sin(a) * 0.35), Vector3(0.75, 0.04, 0.16), stalk, Vector3(0, -a, -0.5), 0.02, false)
	if rng.randf() > 0.5:
		ball(at + Vector3(0.1, h * 0.6, 0.05), 0.09, mat(Color("#D8B44A"), Color("#F0D070"), 0, 9, 0.7), Vector3(1, 2.4, 1), 6, Vector3.ZERO, false)

func _scarecrow(at: Vector3) -> void:
	var wood := mat(Color("#6E5238"), Color("#8A6A48"), 0, 4, 0.85)
	box(at + Vector3(0, 1.6, 0), Vector3(0.16, 3.2, 0.16), wood, Vector3.ZERO, 0.04)
	box(at + Vector3(0, 2.5, 0), Vector3(2.4, 0.14, 0.14), wood, Vector3.ZERO, 0.04)
	box(at + Vector3(0, 2.2, 0), Vector3(1.0, 1.1, 0.5), mat(Color("#3E6EA8"), Color("#5A8AC8"), 1.6, 2.8, 0.9), Vector3(0, 0, 0.04), 0.15)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * 0.85, 2.45, 0), Vector3(0.7, 0.32, 0.32), mat(Color("#C8423A"), Color("#E86A5A"), 2, 3, 0.9), Vector3(0, 0, sx * 0.1), 0.12)
		cyl(at + Vector3(sx * 1.3, 2.4, 0), 0.0, 0.14, 0.3, mat(Color("#D8B460")), 6, Vector3(0, 0, sx * PI * 0.5))
	ball(at + Vector3(0, 3.2, 0), 0.42, mat(Color("#C9A86A"), Color("#E2C88E"), 2.8, 3.6, 0.95))
	for sx in [-1.0, 1.0]:
		ball(at + Vector3(sx * 0.14, 3.28, 0.36), 0.06, mat(Color("#1E1A22")), Vector3.ONE, 6)
	tube(at + Vector3(0, 3.08, 0.33), [Vector3(-0.15, 0.03, 0), Vector3(0, -0.04, 0.02), Vector3(0.15, 0.03, 0)], [0.025, 0.025, 0.025], mat(Color("#1E1A22")), 4)
	var hat := mat(Color("#6E5238"), Color("#8A6A48"), 3.4, 4.2, 0.9)
	cyl(at + Vector3(0, 3.52, 0), 0.75, 0.75, 0.05, hat, 16, Vector3(0.08, 0, 0))
	cyl(at + Vector3(0, 3.85, 0), 0.08, 0.36, 0.7, hat, 14, Vector3(0.08, 0, 0.1))
	var crow := mat(Color("#1E1A28"), Color("#3A3448"), 0, 9, 0.6)
	ball(at + Vector3(1.0, 2.68, 0), 0.16, crow, Vector3(1.4, 1, 0.9), 8)
	ball(at + Vector3(1.18, 2.82, 0), 0.1, crow, Vector3.ONE, 8)
	cyl(at + Vector3(1.32, 2.81, 0), 0.0, 0.035, 0.12, mat(Color("#E8A030")), 5, Vector3(0, 0, -PI * 0.5))

func _vine(at: Vector3) -> void:
	var m := mat(Color("#3E5A2A"), Color("#5E7A3A"), 0, 0.5, 0.8)
	var pts := []
	var rad := []
	var a := rng.randf() * TAU
	var p := Vector3.ZERO
	for i in 7:
		pts.append(p + Vector3(0, 0.04 + 0.03 * sin(i * 1.7), 0))
		rad.append(0.04)
		a += rng.randf_range(-0.9, 0.9)
		p += Vector3(cos(a), 0, sin(a)) * 0.45
	tube(at, pts, rad, m, 5, false)
	for i in range(1, 7, 2):
		ball(at + pts[i] + Vector3(0, 0.05, 0), 0.22, mat(Color("#3E6A2E"), Color("#6E9A4A"), 0, 0.4, 0.7), Vector3(1.2, 0.25, 1), 8, Vector3(0, rng.randf() * TAU, 0), false)

func _tree(at: Vector3) -> void:
	var bark := mat(Color("#3A3040"), Color("#5A4A5E"), 0, 7, 0.9)
	tube(at, [Vector3.ZERO, Vector3(0.3, 2.5, 0), Vector3(-0.2, 5.0, 0.1), Vector3(0.4, 6.5, 0)], [0.55, 0.32, 0.22, 0.1], bark, 8)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		var s := Vector3(0.0, rng.randf_range(3.0, 5.5), 0)
		tube(at + s, [Vector3.ZERO, Vector3(cos(a) * 1.0, 0.7, sin(a) * 0.6), Vector3(cos(a) * 2.0, 0.9 + rng.randf(), sin(a) * 1.0)], [0.14, 0.08, 0.03], bark, 5)
