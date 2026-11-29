# Star Fortress Bridge: a glowing bridge deck floating in space. Panelled deck
# with light seams as the ring, glowing rail posts, the bridge running out to a
# star fortress on a floating rock, ringed planets, a nebula, floating crystals.
extends ArenaKit

func theme() -> Dictionary:
	return {
		"fog_amt": 0.5, "fog_begin": 18.0, "fog_end": 70.0,
		"grime_col": Color(0.16, 0.16, 0.3),
		"grime": 0.25,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(6.0, 16.0), "dark": 0.5, "tint": Color(0.7, 0.7, 1.2)},
		"contrast": 1.1,
		"sky": {"zenith": Color("#0A0820"), "horizon": Color("#2A1E5E"), "below": Color("#140E34"), "sun_dir": Vector3(-0.5, 0.35, -0.8),
			"sun_col": Color(0.85, 0.9, 1.0), "sun_size": 0.9985, "halo": 0.6, "clouds": 0.0, "stars": 1.4, "nebula": 0.9,
			"neb_a": Color("#B03AD0"), "neb_b": Color("#2A8AE8")},
		"amb": Color("#8A88D8"), "amb_e": 0.38,
		"sun": Color(0.9, 0.92, 1.0), "sun_e": 1.2, "sun_rot": Vector3(-40, -30, 0),
		"fill": Color("#C87AFF"), "fill_e": 0.4, "fill_rot": Vector3(-15, 160, 0),
		"exposure": 1.05, "glow_th": 0.8, "glow": 0.6, "sat": 1.12,
		"fog": Color("#2A1E5E"), "fog_d": 0.012,
		"ground": {"dust": Color("#8A8AC0"), "wear": 0.35, "pattern": 4, "hill": 0.0, "c1": Color("#5A5E8A"), "c2": Color("#7A7EB0"), "c3": Color("#1E1C3A"), "c4": Color("#5AD8FF"),
			"seam_glow": 2.2, "island": Vector2(11.0, 4.6), "island_c": Vector2(0.0, -0.6), "island_sink": 40.0, "glow_col": Color(0.4, 0.85, 1.0)},
		"motes": [{"amount": 50, "col": Color(0.8, 0.9, 1.0), "energy": 3.5, "size": 0.05, "box": Vector3(16, 6, 10), "pos": Vector3(0, 2.0, -6), "turb_max": 0.04}],
	}

func dress() -> void:
	var metal := mat(Color("#4A4E78"), Color("#7A7EB0"), -2, 2, 0.35)
	var trim := mat(Color("#C8B4FF"), Color("#E8DEFF"), 0, 2, 0.3)
	var cyan := glowmat(Color(0.35, 0.85, 1.0), 4.0)
	# deck rim, underside and supports
	for i in 44:
		var a0 := TAU * i / 44.0
		var a1 := TAU * (i + 1) / 44.0
		var p0 := Vector3(cos(a0) * 10.2, -0.15, sin(a0) * 4.25 - 0.6)
		var p1 := Vector3(cos(a1) * 10.2, -0.15, sin(a1) * 4.25 - 0.6)
		var d := p1 - p0
		box((p0 + p1) * 0.5, Vector3(d.length() + 0.06, 0.4, 0.4), metal, Vector3(0, atan2(-d.z, d.x), 0), 0.08)
		box((p0 + p1) * 0.5 + Vector3(0, 0.08, 0), Vector3(d.length() + 0.06, 0.06, 0.44), cyan, Vector3(0, atan2(-d.z, d.x), 0), 0.02, false)
	ball(Vector3(0, -1.2, -1.0), 1.0, metal, Vector3(8.6, 1.0, 3.2), 24)
	cyl(Vector3(0, -4.0, -0.6), 0.6, 2.5, 4.0, metal, 16)
	ball(Vector3(0, -6.2, -0.6), 0.8, cyan, Vector3.ONE, 12, Vector3.ZERO, false)
	# rail posts with glowing tips along the back half
	for i in 9:
		var a := PI + PI * (i + 0.5) / 9.0
		var p := Vector3(cos(a) * 9.6, 0, sin(a) * 4.0 - 0.6)
		if abs(p.x) < 1.6:
			continue
		cyl(p + Vector3(0, 0.6, 0), 0.08, 0.12, 1.2, trim, 10)
		ball(p + Vector3(0, 1.3, 0), 0.14, cyan, Vector3.ONE, 10)
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * 6.0, 1.1, -4.4), Vector3(7.0, 0.06, 0.06), cyan, Vector3(0, sx * 0.12, 0), 0.02, false)
	# bridge to the fortress
	for i in 14:
		var z := -5.4 - i * 1.5
		box(Vector3(0, -0.1, z), Vector3(3.2, 0.25, 1.4), metal, Vector3.ZERO, 0.06)
		box(Vector3(0, 0.04, z), Vector3(0.12, 0.04, 1.3), cyan, Vector3.ZERO, 0.01, false)
		for sx in [-1.0, 1.0]:
			if i % 2 == 0:
				cyl(Vector3(sx * 1.6, 0.5, z), 0.05, 0.07, 1.0, trim, 8)
				ball(Vector3(sx * 1.6, 1.05, z), 0.09, cyan, Vector3.ONE, 8, Vector3.ZERO, false)
	_fortress(Vector3(0, 0, -32.0))
	_planet(Vector3(-28.0, 14.0, -60.0), 6.0, Color("#E87A5A"), Color("#FFC08A"), true)
	_planet(Vector3(30.0, 22.0, -80.0), 9.0, Color("#3A6AD0"), Color("#7AC8FF"), false)
	_planet(Vector3(16.0, 6.0, -40.0), 1.8, Color("#C8C0E0"), Color("#FFFFFF"), false)
	for i in 10:
		var p := Vector3(rng.randf_range(-16, 16), rng.randf_range(1.0, 6.0), rng.randf_range(-16, -6))
		if abs(p.x) < 3.0:
			p.x += 6.0 * sign(p.x + 0.01)
		_crystal(p, rng.randf_range(0.5, 1.1), [Color(0.6, 0.4, 1.0), Color(0.35, 0.85, 1.0), Color(1.0, 0.5, 0.85)][i % 3])
	for p in [Vector3(-7.0, 1.3, -3.8), Vector3(7.0, 1.3, -3.8)]:
		lamp(p, Color(0.4, 0.85, 1.0), 2.0, 6.0)
	litter({"count": 16, "rect": Rect2(-9, -4, 18, 7), "kinds": ["plank", "pebble"], "scale": 0.5, "cols": [Color("#5A5E8A"), Color("#8A8EC0"), Color("#3A3E6A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})

func _fortress(at: Vector3) -> void:
	var rockm := mat(Color("#3A3058"), Color("#6A5A90"), at.y - 8, at.y, 0.9)
	cyl(at + Vector3(0, -4.0, 0), 9.0, 2.0, 8.0, rockm, 14, Vector3(0, 0.3, 0), false)
	var wall := mat(Color("#5A5E8A"), Color("#B8BCE8"), at.y, at.y + 14, 0.4)
	var win := glowmat(Color(1.0, 0.85, 0.5), 3.0)
	box(at + Vector3(0, 2.5, 0), Vector3(12, 5, 6), wall, Vector3.ZERO, 0.3, false)
	for k in 5:
		box(at + Vector3(-4.0 + k * 2.0, 3.0, 3.05), Vector3(0.6, 1.0, 0.1), win, Vector3.ZERO, 0.05, false)
	for t in [[-6.0, 10.0, 1.5], [6.0, 10.0, 1.5], [-2.5, 13.0, 1.3], [2.5, 13.0, 1.3], [0.0, 17.0, 1.6]]:
		cyl(at + Vector3(t[0], t[1] * 0.5, -1.0), t[2], t[2] * 1.1, t[1], wall, 16, Vector3.ZERO, false)
		cyl(at + Vector3(t[0], t[1] + 1.6, -1.0), 0.0, t[2] * 1.4, 3.2, mat(Color("#7A4AD8"), Color("#C89AFF"), at.y + t[1], at.y + t[1] + 3, 0.4), 16, Vector3.ZERO, false)
		ball(at + Vector3(t[0], t[1] + 3.4, -1.0), 0.3, glowmat(Color(1.0, 0.85, 0.4), 4.0), Vector3.ONE, 8, Vector3.ZERO, false)
		for k in 3:
			box(at + Vector3(t[0], t[1] * (0.4 + k * 0.18), -1.0 + t[2] * 1.02), Vector3(0.35, 0.6, 0.1), win, Vector3.ZERO, 0.04, false)
	box(at + Vector3(0, 1.6, 3.05), Vector3(2.4, 3.2, 0.1), glowmat(Color(0.35, 0.85, 1.0), 2.5), Vector3.ZERO, 0.1, false)

func _planet(at: Vector3, r: float, a: Color, b: Color, ring: bool) -> void:
	ball(at, r, mat(a, b, at.y - r, at.y + r, 0.8, b, 0.25), Vector3.ONE, 24, Vector3(0.3, 0, 0.2), false)
	if ring:
		var t := TorusMesh.new()
		t.inner_radius = r * 1.4
		t.outer_radius = r * 2.0
		t.rings = 32
		t.ring_segments = 4
		_place(t, mat(b, a.lightened(0.3), 0, 1, 0.6, b, 0.3), at, Vector3(0.35, 0, 0.25), Vector3(1, 0.04, 1), false)

func _crystal(at: Vector3, s: float, col: Color) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	bob(n, 0.25, 0.8 + rng.randf() * 0.4)
	var inner := Node3D.new()
	n.add_child(inner)
	spin(inner, 1, 0.4 + rng.randf() * 0.5)
	for k in 2:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0 if k == 0 else 0.35 * s
		c.bottom_radius = 0.35 * s if k == 0 else 0.0
		c.height = 0.9 * s
		c.radial_segments = 6
		mi.mesh = c
		mi.material_override = mat(col.darkened(0.2), col.lightened(0.3), at.y - s, at.y + s, 0.15, col, 1.4)
		mi.position = Vector3(0, 0.45 * s if k == 0 else -0.45 * s, 0)
		inner.add_child(mi)
