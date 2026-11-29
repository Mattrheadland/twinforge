# Skull Cove: a sunny pirate cove. Sand beach as the ring, turquoise water, a
# big skull-shaped rock with a cave, palm trees, a treasure chest spilling gold,
# a pirate ship at anchor, barrels, a rowboat, starfish and shells.
extends ArenaKit

func theme() -> Dictionary:
	return {
		"fog_amt": 0.45, "fog_begin": 18.0, "fog_end": 80.0,
		"grime_col": Color(0.3, 0.24, 0.17),
		"grime": 0.4,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(8.0, 24.0), "dark": 0.18, "tint": Color(0.9, 0.95, 1.0)},
		"contrast": 1.08,
		"fog_hd": 0.1,
		"fog_h": 0.0,
		"sky": {"zenith": Color("#2C7BE0"), "horizon": Color("#BCEBFF"), "below": Color("#8CD8E8"), "sun_dir": Vector3(0.4, 0.6, -0.7),
			"sun_col": Color(1.0, 0.96, 0.85), "clouds": 0.4, "cloud_shade": Color("#C8DCEE")},
		"amb": Color("#BFE0F0"), "amb_e": 0.34,
		"sun": Color(1.0, 0.95, 0.82), "sun_e": 1.9, "sun_rot": Vector3(-38, -28, 0),
		"fill": Color("#9FD0FF"), "fill_e": 0.32,
		"fog": Color("#CFF0FF"), "fog_d": 0.01,
		"ground": {"dust": Color("#C2A87A"), "shore_wet": 1.0, "wear": 0.45, "pattern": 3, "hill": 0.4, "c1": Color("#E8CF98"), "c2": Color("#F4E2B4"), "c3": Color("#B89A68"), "c4": Color("#FFF2E6"),
			"island": Vector2(12.0, 6.5), "island_c": Vector2(0.0, -0.5), "island_sink": 1.6, "glow_col": Color(1.0, 0.85, 0.3)},
		"water": {"deep": Color("#0E6E9E"), "shallow": Color("#2ED4D0"), "sky": Color("#BCEBFF"), "y": -0.3, "foam": 1.0, "ripple": 0.6},
		"motes": [{"amount": 40, "col": Color(1.0, 1.0, 0.9), "energy": 3.0, "size": 0.05, "box": Vector3(16, 0.1, 8), "pos": Vector3(0, -0.2, -14), "turb_max": 0.02, "life": 2.0, "twinkle": 0.0}],
	}

func dress() -> void:
	_skull_rock(Vector3(-1.0, -0.4, -13.0))
	for p in [[-8.8, -4.6, 6.0, 0.35], [-11.0, -1.5, 5.2, 0.5], [9.0, -5.2, 6.4, -0.4], [11.5, -2.0, 5.0, -0.55], [6.0, -9.5, 7.0, -0.2]]:
		_palm(Vector3(p[0], 0, p[1]), p[2], p[3])
	_chest(Vector3(6.6, 0, -3.2))
	barrel(Vector3(-6.8, 0, -3.6), 1.0, Color("#8A5A34"))
	barrel(Vector3(-7.7, 0, -2.9), 0.95, Color("#7E5230"))
	crate(Vector3(-6.0, 0, -4.6), 0.9, Color("#A7774B"), 0.4)
	_ship(Vector3(16.0, -0.3, -24.0))
	for i in 12:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(6.0, 10.0), 0, sin(a) * rng.randf_range(3.0, 5.0) - 0.5)
		if abs(p.x) < 4.5 and p.z > -3.0:
			continue
		if i % 3 == 0:
			_starfish(p, rng.randf_range(0.3, 0.45))
		else:
			ball(p + Vector3(0, 0.04, 0), 0.12, mat(Color("#F4D8C8"), Color("#FFF2EA"), 0, 0.2, 0.5), Vector3(1, 0.5, 1.2), 8, Vector3(0, rng.randf() * TAU, 0))
	for i in 9:
		var a := rng.randf_range(PI * 1.05, PI * 1.95)
		rock(Vector3(cos(a) * 12.5, -0.3, sin(a) * 6.8 - 0.5), rng.randf_range(0.8, 1.6), Color("#7E6E62"), Color("#A8988A"))
	for i in 4:
		ball(Vector3(-30.0 + i * 20.0, -5.0, -55.0), 10.0, mat(Color("#3E8E5E"), Color("#6EB86E"), -2, 6, 0.95), Vector3(1.4, 0.6, 1), 16, Vector3.ZERO, false)
	litter({"count": 34, "rect": Rect2(-11, -5.5, 22, 10), "kinds": ["shell", "shell", "pebble", "twig"], "cols": [Color("#F4E8DA"), Color("#E8A8A0"), Color("#C8B090"), Color("#8A6A4A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	litter({"count": 12, "rect": Rect2(-11, -5.5, 22, 10), "kinds": ["leaf"], "scale": 1.6, "cols": [Color("#3A6A3A"), Color("#2A5A3A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})

func _skull_rock(at: Vector3) -> void:
	var rk := mat(Color("#9A8A7E"), Color("#D2C4B4"), at.y, at.y + 9, 0.9)
	var dark := mat(Color("#1E1A22"))
	ball(at + Vector3(0, 4.8, 0), 4.6, rk, Vector3(1.1, 1.0, 0.9), 24)
	box(at + Vector3(0, 1.4, 0.8), Vector3(5.2, 2.8, 3.6), rk, Vector3.ZERO, 1.2)
	for sx in [-1.0, 1.0]:
		ball(at + Vector3(sx * 1.7, 5.0, 3.2), 1.25, dark, Vector3(1, 1.1, 0.6), 16)
		ball(at + Vector3(sx * 1.7, 5.0, 3.55), 0.25, glowmat(Color(0.4, 1.0, 0.9), 2.5), Vector3(1, 1, 0.4), 8)
	ball(at + Vector3(0, 3.4, 3.7), 0.55, dark, Vector3(0.8, 1.0, 0.6), 10)
	box(at + Vector3(0, 1.3, 2.6), Vector3(2.8, 1.8, 0.4), dark, Vector3.ZERO, 0.5)
	for k in 5:
		box(at + Vector3(-1.2 + k * 0.6, 2.05, 2.75), Vector3(0.45, 0.5, 0.35), mat(Color("#E8DCCB"), Color("#FFF6EA"), 0, 9, 0.6), Vector3.ZERO, 0.1)
	for i in 6:
		rock(at + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-2, 3)), rng.randf_range(1.2, 2.2), Color("#8A7A6E"), Color("#B8A898"))
	lamp(at + Vector3(0, 1.5, 3.8), Color(0.4, 1.0, 0.9), 2.0, 5.0)

func _palm(at: Vector3, h: float, lean: float) -> void:
	var bark := mat(Color("#8A6A48"), Color("#B8946A"), at.y, at.y + h, 0.85)
	var pts := []
	var rad := []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(sin(t * 1.4) * lean * h * 0.45, t * h, 0))
		rad.append(lerpf(0.32, 0.18, t))
	tube(at, pts, rad, bark, 9)
	var top: Vector3 = at + pts[8]
	for i in 8:
		torus(at + pts[i] + Vector3(0, 0.1, 0), rad[i] * 0.9, rad[i] * 1.15, mat(Color("#6E5238")), Vector3(0, 0, -lean * 0.4 * (i / 8.0)), 10)
	var leaf := mat(Color("#2E8A3E"), Color("#6ACB5A"), top.y - 2.0, top.y + 0.5, 0.7)
	var crown := Node3D.new()
	crown.position = top
	add_child(crown)
	sway(crown, 2, 0.05, 1.1)
	for k in 8:
		var a := TAU * k / 8.0 + rng.randf() * 0.3
		var fr := MeshInstance3D.new()
		fr.mesh = _tube(PackedVector3Array([Vector3.ZERO, Vector3(1.2, 0.35, 0), Vector3(2.4, -0.1, 0), Vector3(3.2, -0.9, 0)]), PackedFloat32Array([0.12, 0.42, 0.34, 0.04]), 6)
		fr.material_override = leaf
		fr.rotation = Vector3(0, a, 0)
		fr.scale = Vector3(1, 0.5, 1)
		crown.add_child(fr)
	for k in 3:
		ball(top + Vector3(cos(k * 2.1) * 0.3, -0.35, sin(k * 2.1) * 0.3), 0.22, mat(Color("#6E4A2E"), Color("#8A6040"), 0, 9, 0.7), Vector3.ONE, 10)

func _chest(at: Vector3) -> void:
	var wood := mat(Color("#7A4A2A"), Color("#A86A3E"), at.y, at.y + 1.2, 0.75)
	var gold := mat(Color("#E8B83A"), Color("#FFE27A"), at.y, at.y + 1.4, 0.25, Color(1.0, 0.75, 0.2), 0.6)
	box(at + Vector3(0, 0.4, 0), Vector3(1.6, 0.8, 1.0), wood, Vector3(0, -0.4, 0), 0.06)
	var b := Basis(Vector3.UP, -0.4)
	cyl(at + Vector3(0, 0.8, 0) + b * Vector3(0, 0.25, -0.45), 0.5, 0.5, 1.62, wood, 14, Vector3(-0.9, -0.4, PI * 0.5))
	for k in 2:
		box(at + Vector3(0, 0.4, 0) + b * Vector3(-0.55 + k * 1.1, 0, 0), Vector3(0.12, 0.84, 1.04), gold, Vector3(0, -0.4, 0), 0.02)
	ball(at + Vector3(0, 0.9, 0), 0.5, gold, Vector3(1.4, 0.35, 0.8), 14)
	for i in 14:
		var p := at + b * Vector3(rng.randf_range(-1.6, 1.6), 0.03, rng.randf_range(0.6, 1.6))
		cyl(p, 0.1, 0.1, 0.03, gold, 10, Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)))
	ball(at + Vector3(0.2, 1.05, 0.1), 0.12, mat(Color("#E8443A"), Color("#FF8A7A"), 0, 2, 0.1, Color(1, 0.3, 0.3), 1.0), Vector3.ONE, 8)
	lamp(at + Vector3(0, 1.2, 0.4), Color(1.0, 0.8, 0.35), 1.6, 4.0)

func _ship(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = -0.5
	add_child(n)
	bob(n, 0.15, 0.7)
	var hull := mat(Color("#5A3A24"), Color("#8A5A34"), -1, 3, 0.8)
	var add := func(mesh: Mesh, m: Material, p: Vector3, r := Vector3.ZERO, s := Vector3.ONE):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh; mi.material_override = m; mi.position = p; mi.rotation = r; mi.scale = s
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	var sp := SphereMesh.new(); sp.radius = 1.0; sp.height = 2.0; sp.is_hemisphere = true; sp.radial_segments = 20
	add.call(sp, hull, Vector3(0, 1.0, 0), Vector3(PI, 0, 0), Vector3(7.0, 2.4, 2.4))
	add.call(rbox_mesh(Vector3(14.0, 0.5, 4.8), 0.2), mat(Color("#C8963A")), Vector3(0, 1.1, 0))
	add.call(rbox_mesh(Vector3(3.6, 2.0, 4.6), 0.2), hull, Vector3(-5.0, 2.2, 0))
	var sail := mat(Color("#F4EEE0"), Color("#FFFFFF"), 2, 12, 0.9)
	for mx in [-1.8, 2.6]:
		var c := CylinderMesh.new(); c.top_radius = 0.12; c.bottom_radius = 0.18; c.height = 10.0
		add.call(c, mat(Color("#5A3A24")), Vector3(mx, 6.0, 0))
		for k in 2:
			add.call(rbox_mesh(Vector3(0.15, 2.8 - k * 0.6, 4.6 - k * 0.8), 0.1), sail, Vector3(mx + 0.2, 4.4 + k * 3.2, 0), Vector3(0, PI * 0.5, 0), Vector3(1, 1, 1))
	var fl := PrismMesh.new(); fl.size = Vector3(1.4, 0.9, 0.04); fl.left_to_right = 0.0
	add.call(fl, mat(Color("#1E1A22")), Vector3(2.6 + 0.7, 11.2, 0), Vector3(0, 0, -PI * 0.5))

func _starfish(at: Vector3, s: float) -> void:
	var m := mat(Color("#FF7A4A"), Color("#FFA87A"), 0, 0.3, 0.75)
	for k in 5:
		var a := TAU * k / 5.0
		ball(at + Vector3(cos(a) * 0.32 * s, 0.05, sin(a) * 0.32 * s), 0.38 * s, m, Vector3(1.0, 0.3, 0.35), 8, Vector3(0, -a, 0))
	ball(at + Vector3(0, 0.07, 0), 0.2 * s, m, Vector3(1, 0.5, 1), 8)
