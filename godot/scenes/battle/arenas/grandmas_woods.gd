# Grandma's Woods: a sunny clearing in a friendly wood. Soft grass with
# flowers, round leafy trees, grandma's cottage with a red roof and a smoking
# chimney, a white picket fence, stepping stones, red spotted mushrooms, a
# picnic blanket and basket, butterflies and drifting leaves.
extends ArenaKit

func theme() -> Dictionary:
	return {
		"exposure": 0.93,
		"fog_amt": 0.55, "fog_begin": 15.0, "fog_end": 55.0,
		"grime_col": Color(0.28, 0.25, 0.18),
		"grime": 0.35,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(5.0, 14.0), "dark": 0.55, "tint": Color(0.72, 0.7, 0.68)},
		"contrast": 1.12,
		"fog_hd": 0.15,
		"fog_h": 0.6,
		"sky": {"halo": 0.7, "zenith": Color("#4A90E8"), "horizon": Color("#F4E6C8"), "below": Color("#A8D0A0"), "sun_dir": Vector3(-0.4, 0.4, -0.8),
			"sun_col": Color(1.0, 0.9, 0.7), "clouds": 0.5, "cloud_shade": Color("#CCDDEE")},
		"amb": Color("#C8E0C8"), "amb_e": 0.28,
		"sun": Color(1.0, 0.88, 0.68), "sun_e": 2.0, "sun_rot": Vector3(-28, -40, 0),
		"fill": Color("#B0C8FF"), "fill_e": 0.3,
		"fog": Color("#E8E2C8"), "fog_d": 0.013,
		"ground": {"dust": Color("#9A8A60"), "wear": 0.4, "pattern": 0, "hill": 1.8, "c1": Color("#3E7A2C"), "c2": Color("#5E9638"), "c3": Color("#A8865A"), "c4": Color("#FFF2F4"), "glow_col": Color(1.0, 0.8, 0.5)},
		"motes": [
			{"amount": 14, "col": Color(1.0, 0.55, 0.8), "energy": 1.0, "add": false, "size": 0.16, "box": Vector3(10, 1.5, 5), "pos": Vector3(0, 1.6, -2), "turb": 2.0, "turb_max": 0.4, "twinkle": 1.0, "spin": true},
			{"amount": 24, "col": Color(0.95, 0.75, 0.3), "energy": 1.0, "add": false, "size": 0.14, "box": Vector3(12, 0.5, 6), "pos": Vector3(0, 6.0, -3), "gravity": Vector3(0.2, -0.4, 0), "life": 9.0, "turb_max": 0.2, "twinkle": 1.0, "spin": true},
		],
	}

func dress() -> void:
	_cottage(Vector3(-7.5, 0, -10.0))
	_ivy(Vector3(-7.5, 0, -10.0), Basis(Vector3.UP, 0.25), -2.6, 3.2)
	_ivy(Vector3(-7.5, 0, -10.0), Basis(Vector3.UP, 0.25), 2.7, 2.6)
	for p in [[-12.0, -5.0, 4.5, 1.3], [11.0, -6.0, 5.0, 1.4], [6.0, -12.0, 5.5, 1.5], [14.5, -12.5, 5.0, 1.4], [-2.0, -16.0, 6.0, 1.6], [-15.0, -14.0, 5.5, 1.5], [9.5, -1.0, 4.0, 1.1]]:
		var cols := [[Color("#3E8E3E"), Color("#8ACB5A")], [Color("#4E9A3A"), Color("#A8D860")], [Color("#5EA03E"), Color("#C8E070")]]
		var c: Array = cols[rng.randi() % cols.size()]
		round_tree(Vector3(p[0], 0, p[1]), p[2], p[3], Color("#7A5A3E"), c[0], c[1], 6)
	for i in 14:
		var x := -40.0 + i * 6.0
		round_tree(Vector3(x, 1.0, -26.0 - rng.randf() * 6.0), rng.randf_range(5.0, 7.0), 1.8, Color("#5A4A3E"), Color("#3E7A4A"), Color("#6EAA5E"), 4)
	_picket(Vector3(-12.5, 0, -7.2), Vector3(-3.6, 0, -7.6))
	for k in 6:
		var p := Vector3(-3.6 - k * 0.7, 0.02, -2.0 - k * 1.05)
		cyl(p, 0.4, 0.42, 0.08, mat(Color("#A8A098"), Color("#C8C0B8"), 0, 0.2, 0.85), 12, Vector3(0, rng.randf() * TAU, 0))
	for p in [Vector3(-6.0, 0, -2.6), Vector3(5.8, 0, -3.4), Vector3(7.4, 0, 0.6), Vector3(-8.4, 0, 0.4), Vector3(3.2, 0, -6.2)]:
		_shroom(p, rng.randf_range(0.6, 1.0))
	for i in 40:
		var p := Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-9, 3))
		if abs(p.x) < 5.0 and p.z > -5.0:
			continue
		_flower(p)
	_picnic(Vector3(6.8, 0, -4.8))
	for i in 6:
		rock(Vector3(rng.randf_range(-11, 11), 0, rng.randf_range(-8, -3)), rng.randf_range(0.3, 0.6), Color("#8A8A80"), Color("#B0B0A0"))
	grass({"count": 5200, "rect": Rect2(-16, -14, 32, 20), "root": Color("#2E5A1E"), "tip": Color("#9ACB5A"),
		"tints": [Color(1, 1, 1), Color(0.85, 1.0, 0.8), Color(1.1, 1.05, 0.8)],
		"skip": func(x, z): return pow(x / 6.5, 2) + pow(z / 2.6, 2) < 1.0})
	litter({"count": 30, "rect": Rect2(-12, -7, 24, 10.5), "kinds": ["leaf", "leaf", "twig", "pebble"], "cols": [Color("#C8902E"), Color("#A85A2E"), Color("#8A7A5A"), Color("#E8C040")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	clutter(["root", "rock", "leaves", "leaves"], 10, Rect2(-12, -7, 24, 10))
	skyline(-42.0, 0.0, 9.0, Color("#3E6A44"), "trees", 11)
	skyline(-60.0, 0.0, 13.0, Color("#7A9A80"), "trees", 12)

func _cottage(at: Vector3) -> void:
	var wall := hero_mat(Color("#DCCFB4"), Color("#FFF4DE"), at.y, at.y + 3.6, 0.9, {"crack": 0.25, "crack_scale": 1.6, "wet_y": at.y + 0.2, "grain": 0.25})
	var beam := mat(Color("#5A3E2A"), Color("#7A5A3E"), 0, 5, 0.8)
	var body := box(at + Vector3(0, 1.7, 0), Vector3(6.0, 3.4, 4.0), wall, Vector3(0, 0.25, 0), 0.08)
	body.set_meta("keep", true)
	var b := Basis(Vector3.UP, 0.25)
	# fieldstone footing with moss
	var stone := hero_mat(Color("#7A7268"), Color("#A89E90"), at.y, at.y + 0.8, 0.9, {"crack": 0.4, "moss": 0.8, "moss_col": Color("#4E7A34"), "wet_y": at.y + 0.1})
	for side in 4:
		var ln := 6.2 if side % 2 == 0 else 4.2
		var n := int(ln / 0.55)
		for k in n:
			var u := -ln * 0.5 + (k + 0.5) * ln / n
			var lp := Vector3(u, 0.25, 2.08) if side == 0 else (Vector3(u, 0.25, -2.08) if side == 2 else Vector3(3.08 if side == 1 else -3.08, 0.25, u))
			var st := _place(lumpy(_sphere(0.3, 8), 0.07, 3.0, k % 6), stone, at + b * lp, Vector3(0, rng.randf() * TAU, 0), Vector3(1.0, 0.8, 0.8) * rng.randf_range(0.9, 1.15))
			st.set_meta("keep", true)
	for x in [-2.9, -1.0, 1.0, 2.9]:
		box(at + b * Vector3(x, 1.7, 2.02), Vector3(0.2, 3.4, 0.08), beam, Vector3(0, 0.25, 0), 0.03)
	box(at + b * Vector3(0, 3.35, 2.03), Vector3(6.0, 0.2, 0.08), beam, Vector3(0, 0.25, 0), 0.03)
	box(at + b * Vector3(0, 1.6, 2.03), Vector3(6.0, 0.16, 0.08), beam, Vector3(0, 0.25, 0), 0.03)
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(7.0, 2.5, 4.8)
	roof.mesh = pr
	roof.material_override = mat(Color("#5A2420"), Color("#7A3A2E"), 3.4, 6.2, 0.9)
	roof.position = at + Vector3(0, 4.65, 0)
	roof.rotation.y = 0.25
	add_child(roof)
	# clay tiles in overlapping rows, each a little off, some mossy
	var slope := atan2(2.6, 2.45)
	var tiles := [mat(Color("#A8342A"), Color("#D85A44"), 3.4, 6.2, 0.75), mat(Color("#983026"), Color("#C24E3C"), 3.4, 6.2, 0.8), mat(Color("#B8462E"), Color("#E0704E"), 3.4, 6.2, 0.7)]
	var mossy := mat(Color("#5A6A34"), Color("#7A8A44"), 3.4, 6.2, 0.95)
	for sd in [-1.0, 1.0]:
		for row in 8:
			var t := (row + 0.5) / 8.0
			var z: float = sd * 2.5 * (1.0 - t) + sd * 0.02
			var y := 3.45 + 2.6 * t + 0.06
			var off := 0.45 if row % 2 == 1 else 0.0
			for k in 8:
				var x := -3.6 + off + k * 0.9
				if x > 3.7:
					continue
				var m: Material = mossy if rng.randf() < 0.07 else tiles[rng.randi() % 3]
				box(at + b * Vector3(x, y, z), Vector3(0.86, 0.07, 0.56), m, Vector3(-sd * slope + rng.randf_range(-0.04, 0.04), 0.25 + rng.randf_range(-0.03, 0.03), 0), 0.02)
	box(at + b * Vector3(0, 6.1, 0), Vector3(7.4, 0.22, 0.32), tiles[1], Vector3(0, 0.25, 0), 0.08)
	box(at + b * Vector3(2.0, 5.3, -0.6), Vector3(0.8, 2.0, 0.8), mat(Color("#7A4434"), Color("#9A5A44"), 4, 6.4, 0.9), Vector3(0, 0.25, 0), 0.06)
	for row in 7:
		for k in 2:
			var bc: Color = [Color("#A85A44"), Color("#B86A4E"), Color("#8E4A38")][rng.randi() % 3]
			box(at + b * Vector3(2.0 - 0.2 + k * 0.4 + (0.1 if row % 2 == 1 else -0.1) * 0.0, 4.45 + row * 0.27, -0.6 + 0.42), Vector3(0.36, 0.22, 0.05), mat(bc, bc.lightened(0.1), 0, 9, 0.9), Vector3(0, 0.25, 0), 0.02)
	box(at + b * Vector3(2.0, 6.35, -0.6), Vector3(0.95, 0.14, 0.95), mat(Color("#6A6058"), Color("#8A8078"), 0, 9, 0.9), Vector3(0, 0.25, 0), 0.04)
	motes({"amount": 14, "col": Color(0.92, 0.92, 0.95), "energy": 1.0, "add": false, "size": 0.9, "box": Vector3(0.2, 0.1, 0.2), "pos": at + b * Vector3(2.0, 6.5, -0.6), "dir": Vector3(0.3, 1, 0), "spread": 12.0, "vel": 0.6, "life": 5.0, "twinkle": 0.7, "tex": soft_dot(64)})
	box(at + b * Vector3(0, 1.05, 2.05), Vector3(1.1, 2.1, 0.1), mat(Color("#3E7A5A"), Color("#5E9A7A"), 0, 2.2, 0.7), Vector3(0, 0.25, 0), 0.05)
	ball(at + b * Vector3(0.35, 1.05, 2.12), 0.06, mat(Color("#E8C24E")), Vector3.ONE, 6)
	for x in [-1.9, 1.9]:
		box(at + b * Vector3(x, 2.2, 2.05), Vector3(1.0, 0.9, 0.06), mat(Color(1.0, 0.85, 0.55), Color(1.0, 0.92, 0.7), 0, 9, 0.4, Color(1.0, 0.75, 0.4), 0.9), Vector3(0, 0.25, 0), 0.02)
		box(at + b * Vector3(x, 1.68, 2.2), Vector3(1.2, 0.18, 0.3), mat(Color("#7A5A3E")), Vector3(0, 0.25, 0), 0.03)
		for fr in [[0.0, 2.68, 1.2, 0.1], [0.0, 1.73, 1.2, 0.1], [-0.55, 2.2, 0.1, 1.05], [0.55, 2.2, 0.1, 1.05], [0.0, 2.2, 0.06, 0.9], [0.0, 2.2, 1.0, 0.06]]:
			box(at + b * Vector3(x + fr[0], fr[1], 2.1), Vector3(fr[2], fr[3], 0.08), beam, Vector3(0, 0.25, 0), 0.01)
		for sh in [-1.0, 1.0]:
			box(at + b * Vector3(x + sh * 0.85, 2.2, 2.08), Vector3(0.45, 1.05, 0.06), mat(Color("#3E7A5A"), Color("#5E9A7A"), 1.6, 2.8, 0.75), Vector3(0, 0.25 + sh * 0.12, 0), 0.02)
		for k in 4:
			ball(at + b * Vector3(x - 0.45 + k * 0.3, 1.86, 2.22), 0.1, mat([Color("#FF6A8A"), Color("#FFD34A"), Color("#B87AFF")][k % 3]), Vector3.ONE, 6)

func _ivy(at: Vector3, b: Basis, x: float, h: float) -> void:
	var lm := mat(Color("#2E5A2A"), Color("#5E8A3E"), 0, 4, 0.8)
	for i in 26:
		var t := rng.randf()
		var p := at + b * Vector3(x + rng.randf_range(-0.6, 0.6) * (1.0 - t * 0.5), t * h, 2.06)
		ball(p, rng.randf_range(0.12, 0.22), lm, Vector3(1, 1, 0.45), 6)

func _picket(from: Vector3, to: Vector3) -> void:
	var m := mat(Color("#E8E4DC"), Color("#FFFFFF"), 0, 1.2, 0.7)
	var d := to - from
	var ang := atan2(-d.z, d.x)
	var n := int(d.length() / 0.38)
	for i in n:
		var p := from + d * (float(i) / n)
		box(p + Vector3(0, 0.45, 0), Vector3(0.14, 0.9, 0.05), m, Vector3(0, ang, 0), 0.02)
		cyl(p + Vector3(0, 0.95, 0), 0.0, 0.1, 0.16, m, 4, Vector3(0, ang + PI * 0.25, 0))
	for y in [0.3, 0.7]:
		box(from + d * 0.5 + Vector3(0, y, -0.04), Vector3(d.length(), 0.08, 0.04), m, Vector3(0, ang, 0), 0.02)

func _shroom(at: Vector3, s: float) -> void:
	cyl(at + Vector3(0, 0.3 * s, 0), 0.1 * s, 0.14 * s, 0.6 * s, mat(Color("#F4EEE0"), Color("#FFFFFF"), 0, 1, 0.7), 10)
	ball(at + Vector3(0, 0.62 * s, 0), 0.42 * s, mat(Color("#D8322A"), Color("#FF5A4A"), at.y + 0.5 * s, at.y + 0.9 * s, 0.45), Vector3(1, 0.6, 1), 14)
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf()
		var e := rng.randf_range(0.3, 0.9)
		ball(at + Vector3(cos(a) * 0.3 * s * e, 0.62 * s + 0.24 * s * (1.0 - e * 0.6), sin(a) * 0.3 * s * e), 0.07 * s, mat(Color("#FFFFFF")), Vector3(1, 0.5, 1), 6)

func _flower(at: Vector3) -> void:
	var cols := [Color("#FF6A8A"), Color("#FFD34A"), Color("#B87AFF"), Color("#FFFFFF"), Color("#FF8A3A")]
	var c: Color = cols[rng.randi() % cols.size()]
	var h := rng.randf_range(0.25, 0.5)
	cyl(at + Vector3(0, h * 0.5, 0), 0.015, 0.02, h, mat(Color("#4E8A3A")), 4, Vector3.ZERO, false)
	for k in 5:
		var a := TAU * k / 5.0
		ball(at + Vector3(cos(a) * 0.07, h, sin(a) * 0.07), 0.06, mat(c, c.lightened(0.2), 0, 1, 0.6), Vector3(1, 0.4, 1), 6, Vector3.ZERO, false)
	ball(at + Vector3(0, h + 0.01, 0), 0.04, mat(Color("#F5C431")), Vector3.ONE, 6, Vector3.ZERO, false)

func _picnic(at: Vector3) -> void:
	var red := mat(Color("#D8423A"))
	var white := mat(Color("#F4EEE0"))
	for i in 4:
		for j in 4:
			box(at + Vector3(-0.75 + i * 0.5, 0.02, -0.75 + j * 0.5), Vector3(0.5, 0.03, 0.5), red if (i + j) % 2 == 0 else white, Vector3.ZERO, 0.01, false)
	var wick := mat(Color("#B8864E"), Color("#D8A86A"), 0, 1, 0.9)
	box(at + Vector3(0.2, 0.3, 0.1), Vector3(0.9, 0.55, 0.6), wick, Vector3(0, 0.3, 0), 0.08)
	torus(at + Vector3(0.2, 0.62, 0.1), 0.34, 0.4, wick, Vector3(PI * 0.5, 0.3, 0), 14)
	ball(at + Vector3(-0.5, 0.12, 0.4), 0.12, mat(Color("#E8443A"), Color("#FF7A6A"), 0, 0.3, 0.3), Vector3.ONE, 10)
	cyl(at + Vector3(-0.3, 0.2, -0.4), 0.12, 0.12, 0.4, mat(Color("#8AD0FF"), Color("#C8ECFF"), 0, 0.5, 0.1), 10)
