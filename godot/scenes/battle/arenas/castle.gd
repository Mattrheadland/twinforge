# Castle Courtyard: a sunny stone courtyard inside the castle walls. Cobbles,
# a gatehouse, two round towers with flags, banners, torches, a well, crates,
# barrels, a hay cart and a straw practice dummy.
extends ArenaKit

func theme() -> Dictionary:
	return {
		"shafts": {"count": 5, "col": Color(1.0, 0.82, 0.55), "alpha": 0.1, "x": Vector2(-9.0, 9.0), "z": Vector2(-9.0, -4.0), "w": Vector2(0.9, 2.2), "len": 18.0},
		"fog_amt": 0.55, "fog_begin": 16.0, "fog_end": 60.0,
		"grime_col": Color(0.3, 0.27, 0.2),
		"grime": 0.65,
		"stage": {"c": Vector3(0, 0, -1), "r": Vector2(7.0, 20.0), "dark": 0.35, "tint": Color(1.0, 0.9, 0.85)},
		"contrast": 1.08,
		"fog_hd": 0.12,
		"fog_h": 0.6,
		"sky": {"halo": 0.8, "zenith": Color("#3F86E0"), "horizon": Color("#FFD9A8"), "below": Color("#A8C8E8"), "sun_dir": Vector3(-0.6, 0.3, -0.75),
			"sun_col": Color(1.0, 0.82, 0.55), "clouds": 0.55, "cloud_shade": Color("#C9D8EC")},
		"amb": Color("#8FA6D0"), "amb_e": 0.34,
		"sun": Color(1.0, 0.8, 0.55), "sun_e": 1.85, "sun_rot": Vector3(-24, -52, 0),
		"fill": Color("#AFC6FF"), "fill_e": 0.3,
		"fog": Color("#E8C8A0"), "fog_d": 0.016,
		"ground": {"dust": Color("#8A7A64"), "puddles": 0.7, "wear": 0.7, "pattern": 2, "hill": 0.0, "c1": Color("#7A7268"), "c2": Color("#958B7C"), "c3": Color("#5C564F"), "c4": Color("#6E8A4A"), "glow_col": Color(1.0, 0.6, 0.3)},
		"motes": [{"amount": 24, "col": Color(1.0, 0.95, 0.8), "energy": 1.2, "size": 0.03, "box": Vector3(10, 2.5, 5), "pos": Vector3(0, 2.5, -2), "turb_max": 0.05}],
	}

var stone_a := Color("#A79F93")
var stone_b := Color("#C8BFB0")

func dress() -> void:
	_wall(-10.5, 30.0, 5.2)
	_gate(Vector3(0, 0, -10.0))
	for tx in [-9.5, 9.5]:
		_tower(Vector3(tx, 0, -9.6), 2.4, 8.5, Color("#2F6FD0") if tx < 0 else Color("#D8423A"))
	# side walls angling toward the camera
	for sx in [-1.0, 1.0]:
		for i in 7:
			var z := -8.0 + i * 1.6
			box(Vector3(sx * 14.5, 2.2, z), Vector3(1.6, 4.4, 1.6), mat(stone_a.darkened(rng.randf() * 0.1), stone_b, 0, 4.4, 0.9), Vector3(0, rng.randf_range(-0.03, 0.03), 0), 0.12)
	for bx in [-5.2, 5.2]:
		_banner(Vector3(bx, 4.4, -10.0), Color("#C8323A") if bx < 0 else Color("#2F6FD0"))
	for tx in [-3.0, 3.0]:
		_torch(Vector3(tx, 2.8, -9.9))
	_well(Vector3(-7.6, 0, -4.6))
	crate(Vector3(7.4, 0, -4.8), 1.1, Color("#9A6B42"), 0.3)
	crate(Vector3(8.5, 0, -4.2), 0.9, Color("#8E6038"), -0.2)
	crate(Vector3(7.8, 1.1, -4.7), 0.8, Color("#A7774B"), 0.6)
	barrel(Vector3(9.2, 0, -2.6), 1.2, Color("#8A5A34"))
	barrel(Vector3(-9.4, 0, -1.8), 1.2, Color("#8A5A34"))
	barrel(Vector3(-8.6, 0, -0.6), 1.1, Color("#7E5230"))
	_hay(Vector3(-10.8, 0, -5.5))
	_dummy(Vector3(9.0, 0, 1.0))
	for i in 10:
		var x := rng.randf_range(-12.0, 12.0)
		var z := rng.randf_range(-9.0, -6.0)
		if abs(x) > 4.0:
			rock(Vector3(x, 0, z), rng.randf_range(0.25, 0.5), Color("#8F877D"), Color("#B5AC9F"))
	# hills and pines beyond the walls
	for i in 18:
		var x := -40.0 + i * 4.8 + rng.randf_range(-1, 1)
		pine(Vector3(x, 1.5, -24.0 - rng.randf() * 6.0), rng.randf_range(6.0, 9.0), 1.0, Color("#2E6B45"), Color("#4E9A5E"), false)
	for i in 5:
		ball(Vector3(-36.0 + i * 18.0, -4.0, -40.0), 12.0, mat(Color("#5E9A63"), Color("#8CC27A"), -2, 6, 0.95), Vector3(1.4, 0.5, 1), 16, Vector3.ZERO, false)
	grass({"count": 1400, "rect": Rect2(-14, -9.5, 28, 14), "root": Color("#3A4A22"), "tip": Color("#8AA050"), "smin": 0.6, "smax": 1.1,
		"skip": func(x, z): return absf(x) < 11.0 and z > -8.5 and fposmod(sin(x * 12.9 + z * 78.2) * 43758.5, 1.0) < 0.93})
	litter({"count": 40, "rect": Rect2(-13, -9, 26, 13), "kinds": ["straw", "straw", "pebble", "plank"], "cols": [Color("#C8A85A"), Color("#8A8070"), Color("#7A5A3E")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	litter({"count": 18, "rect": Rect2(-13, -9, 26, 13), "kinds": ["leaf"], "cols": [Color("#B8702E"), Color("#8A5A2E"), Color("#C8A040")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})

func _wall(z: float, w: float, h: float) -> void:
	box(Vector3(0, h * 0.5, z - 0.6), Vector3(w, h, 1.0), mat(stone_a.darkened(0.2), stone_a, 0, h, 0.95), Vector3.ZERO, 0.05)
	var rows := int(h / 0.62)
	for r in rows:
		var y := 0.31 + r * 0.62
		var x := -w * 0.5 + (0.6 if r % 2 else 0.0)
		while x < w * 0.5:
			var sw := rng.randf_range(1.0, 1.5)
			if abs(x + sw * 0.5) > 1.8 or y > 3.8:
				var c := stone_a.lerp(stone_b, rng.randf())
				box(Vector3(x + sw * 0.5, y, z), Vector3(sw - 0.06, 0.56, 0.5), mat(c.darkened(0.08), c, y - 0.3, y + 0.3, 0.9), Vector3(0, 0, rng.randf_range(-0.01, 0.01)), 0.08)
			x += sw
	var x2 := -w * 0.5
	while x2 < w * 0.5:
		box(Vector3(x2 + 0.5, h + 0.45, z - 0.3), Vector3(1.0, 0.9, 1.1), mat(stone_a, stone_b, h, h + 1, 0.9), Vector3.ZERO, 0.1)
		x2 += 1.9

func _gate(at: Vector3) -> void:
	box(at + Vector3(0, 1.8, -0.4), Vector3(3.4, 3.6, 0.3), mat(Color("#2A2320")), Vector3.ZERO, 0.02, false)
	cyl(at + Vector3(0, 3.6, -0.3), 1.7, 1.7, 0.4, mat(Color("#2A2320")), 20, Vector3(PI * 0.5, 0, 0), false)
	var iron := mat(Color("#3A3A40"), Color("#5A5A64"), 0, 5, 0.4)
	for i in 7:
		box(at + Vector3(-1.5 + i * 0.5, 2.0, -0.15), Vector3(0.1, 3.9, 0.1), iron, Vector3.ZERO, 0.03)
	for y in [0.9, 2.1, 3.3]:
		box(at + Vector3(0, y, -0.12), Vector3(3.3, 0.1, 0.1), iron, Vector3.ZERO, 0.03)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * 2.1, 2.6, 0.1), Vector3(0.9, 5.2, 1.0), mat(stone_a, stone_b, 0, 5, 0.9), Vector3.ZERO, 0.12)
	box(at + Vector3(0, 5.6, 0.1), Vector3(5.2, 0.9, 1.1), mat(stone_a, stone_b, 5, 6.2, 0.9), Vector3.ZERO, 0.12)
	ball(at + Vector3(0, 5.6, 0.7), 0.5, mat(Color("#D9B44A"), Color("#FFE38A"), 5, 6.2, 0.3), Vector3(1, 1, 0.3), 16)

func _tower(at: Vector3, r: float, h: float, roof: Color) -> void:
	var sm := mat(stone_a.darkened(0.15), stone_b, 0, h, 0.92)
	cyl(at + Vector3(0, h * 0.5, 0), r, r * 1.08, h, sm, 24)
	for k in 6:
		var y := 0.6 + k * 1.3
		torus(at + Vector3(0, y, 0), r * 1.0, r * 1.06, mat(stone_a.darkened(0.25)), Vector3.ZERO, 24)
	for k in 10:
		var a := TAU * k / 10.0
		box(at + Vector3(cos(a) * r * 1.02, h + 0.4, sin(a) * r * 1.02), Vector3(0.8, 0.8, 0.6), sm, Vector3(0, -a, 0), 0.08)
	cyl(at + Vector3(0, h + 2.0, 0), 0.0, r * 1.25, 3.2, mat(roof.darkened(0.2), roof.lightened(0.15), h, h + 3.5, 0.6), 24)
	for k in 3:
		var a := -PI * 0.5 + (k - 1) * 0.9
		box(at + Vector3(cos(a) * r * 1.02, h * (0.45 + k * 0.12), sin(a) * r * 1.02 + 0.05), Vector3(0.35, 0.7, 0.1), mat(Color("#2A2320")), Vector3(0, -a + PI * 0.5, 0), 0.05)
	cyl(at + Vector3(0, h + 4.1, 0), 0.04, 0.04, 1.4, mat(Color("#DDD8CC")), 6)
	var f := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(0.6, 1.0, 0.04)
	pr.left_to_right = 0.0
	f.mesh = pr
	f.material_override = mat(roof.lightened(0.1))
	f.position = at + Vector3(0.5, h + 4.5, 0)
	f.rotation = Vector3(0, 0, -PI * 0.5)
	add_child(f)
	sway(f, 1, 0.3, 2.5)

func _banner(at: Vector3, col: Color) -> void:
	cyl(at + Vector3(0, 0.05, 0.3), 0.06, 0.06, 2.2, mat(Color("#7A5530")), 8, Vector3(0, 0, PI * 0.5))
	var b := box(at + Vector3(0, -1.3, 0.3), Vector3(1.8, 2.6, 0.06), mat(col.darkened(0.15), col, at.y - 2.6, at.y, 0.85), Vector3.ZERO, 0.02)
	sway(b, 0, 0.04, 1.6)
	ball(at + Vector3(0, -1.1, 0.36), 0.42, mat(Color("#E9C24E"), Color("#FFE38A"), 0, 8, 0.35), Vector3(1, 1, 0.2), 16)
	var tip := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(1.8, 0.5, 0.06)
	tip.mesh = pr
	tip.material_override = b.material_override
	tip.position = at + Vector3(0, -2.85, 0.3)
	tip.rotation = Vector3(0, 0, PI)
	add_child(tip)

func _torch(at: Vector3) -> void:
	box(at + Vector3(0, -0.3, 0.15), Vector3(0.18, 0.6, 0.3), mat(Color("#3A3A40")), Vector3.ZERO, 0.03)
	cyl(at + Vector3(0, 0.05, 0.35), 0.12, 0.06, 0.4, mat(Color("#5A3A22")), 8, Vector3(0.3, 0, 0))
	var fl := ball(at + Vector3(0, 0.38, 0.42), 0.16, glowmat(Color(1.0, 0.6, 0.2), 5.0), Vector3(1, 1.6, 1), 10)
	sway(fl, 2, 0.12, 9.0)
	lamp(at + Vector3(0, 0.4, 0.6), Color(1.0, 0.6, 0.3), 2.0, 5.0)

func _well(at: Vector3) -> void:
	var sm := mat(stone_a.darkened(0.1), stone_b, 0, 1.2, 0.9)
	cyl(at + Vector3(0, 0.55, 0), 1.2, 1.3, 1.1, sm, 20)
	cyl(at + Vector3(0, 1.08, 0), 0.95, 0.95, 0.05, mat(Color("#2B4E66"), Color("#3E6E8A"), 0, 2, 0.1), 20)
	var wood := mat(Color("#7A5530"), Color("#9A6B42"), 0, 3.5, 0.8)
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * 1.05, 1.9, 0), Vector3(0.18, 1.8, 0.18), wood, Vector3.ZERO, 0.04)
	cyl(at + Vector3(0, 2.55, 0), 0.1, 0.1, 2.3, wood, 8, Vector3(0, 0, PI * 0.5))
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(3.0, 1.0, 1.8)
	roof.mesh = pr
	roof.material_override = mat(Color("#B5452E"), Color("#D86A4A"), 2.6, 3.6, 0.7)
	roof.position = at + Vector3(0, 3.2, 0)
	add_child(roof)
	cyl(at + Vector3(0.2, 1.7, 0), 0.22, 0.18, 0.35, wood, 10)

func _hay(at: Vector3) -> void:
	var hm := mat(Color("#C9A24A"), Color("#E8C870"), 0, 1.5, 0.95)
	cyl(at + Vector3(0, 0.6, 0), 0.75, 0.75, 1.6, hm, 16, Vector3(PI * 0.5, 0.4, 0))
	cyl(at + Vector3(1.3, 0.6, 0.6), 0.75, 0.75, 1.6, hm, 16, Vector3(PI * 0.5, 0.2, 0))
	cyl(at + Vector3(0.6, 1.75, 0.3), 0.7, 0.7, 1.5, hm, 16, Vector3(PI * 0.5, 0.3, 0))

func _dummy(at: Vector3) -> void:
	var wood := mat(Color("#7A5530"), Color("#9A6B42"), 0, 3, 0.8)
	box(at + Vector3(0, 1.0, 0), Vector3(0.18, 2.0, 0.18), wood, Vector3.ZERO, 0.04)
	box(at + Vector3(0, 1.6, 0), Vector3(1.6, 0.16, 0.16), wood, Vector3.ZERO, 0.04)
	var sack := mat(Color("#C9A86A"), Color("#E2C88E"), 1, 2.6, 0.95)
	ball(at + Vector3(0, 1.4, 0), 0.45, sack, Vector3(1, 1.3, 0.8))
	ball(at + Vector3(0, 2.25, 0), 0.32, sack)
	torus(at + Vector3(0, 1.75, 0), 0.38, 0.44, mat(Color("#8A3A2A")), Vector3.ZERO)
	ball(at + Vector3(0, 1.3, 0.38), 0.18, mat(Color("#D8423A"), Color("#FF6A5A"), 1, 2, 0.6), Vector3(1, 1, 0.3), 12)
