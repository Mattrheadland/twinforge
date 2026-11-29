# Fishing Pier: a wooden pier deck over the sea at golden hour. Plank deck as
# the ring, posts and rope rails, the pier running out behind, barrels, crab
# pots, a rowboat and a fishing boat bobbing, buoys, a lighthouse on the rocks.
extends ArenaKit

func theme() -> Dictionary:
	return {
		"exposure": 0.92,
		"shafts": {"count": 4, "col": Color(1.0, 0.8, 0.55), "alpha": 0.08, "x": Vector2(-8.0, 6.0), "z": Vector2(-6.0, -2.0), "w": Vector2(1.0, 2.0), "len": 16.0},
		"fog_amt": 0.6, "fog_begin": 16.0, "fog_end": 70.0,
		"grime_col": Color(0.24, 0.25, 0.18),
		"grime": 0.55,
		"stage": {"c": Vector3(0, 0, -0.3), "r": Vector2(5.0, 14.0), "dark": 0.62, "tint": Color(0.7, 0.55, 0.75)},
		"contrast": 1.12,
		"fog_hd": 0.15,
		"fog_h": 0.2,
		"sky": {"zenith": Color("#5A7FD0"), "horizon": Color("#FFC98A"), "below": Color("#E8B88A"), "sun_dir": Vector3(0.45, 0.16, -0.88),
			"sun_col": Color(1.0, 0.82, 0.55), "halo": 0.9, "clouds": 0.45, "cloud_col": Color("#FFE6C8"), "cloud_shade": Color("#E39A8A")},
		"amb": Color("#C9C0E0"), "amb_e": 0.26,
		"sun": Color(1.0, 0.84, 0.62), "sun_e": 2.1, "sun_rot": Vector3(-18, -62, 0),
		"fill": Color("#9FB8FF"), "fill_e": 0.32,
		"fog": Color("#F0B890"), "fog_d": 0.016,
		"ground": {"dust": Color("#8E8676"), "shore_wet": 0.9, "puddles": 0.55, "wear": 0.6, "pattern": 1, "hill": 0.0, "c1": Color("#9A7454"), "c2": Color("#B88D66"), "c3": Color("#3F2C20"),
			"island": Vector2(11.0, 5.2), "island_c": Vector2(0.0, -0.4), "island_sink": 3.0},
		"water": {"deep": Color("#123A62"), "shallow": Color("#1E6A88"), "sky": Color("#D8A888"), "y": -0.45, "foam": 0.7, "ripple": 0.55},
		"motes": [{"amount": 30, "col": Color(1.0, 0.9, 0.7), "energy": 2.0, "size": 0.04, "box": Vector3(14, 0.3, 8), "pos": Vector3(0, -0.3, -12), "turb_max": 0.03}],
	}

var wood_a := Color("#8A6446")
var wood_b := Color("#B08660")

func dress() -> void:
	var wm := mat(wood_a.darkened(0.25), wood_a, -2, 1, 0.85)
	# deck edge beam and pilings around the ring deck
	for i in 15:
		var a := TAU * i / 15.0
		var p := Vector3(cos(a) * 10.6, 0, sin(a) * 4.9 - 0.4)
		if p.z > 2.0:
			continue
		cyl(p + Vector3(0, -0.4, 0), 0.28, 0.32, 2.4, wm, 10)
		cyl(p + Vector3(0, 0.55, 0), 0.24, 0.28, 0.5, wm, 10)
		ball(p + Vector3(0, -0.95, 0), 0.34, mat(Color("#3F5A3A"), Color("#5E7A4A"), -1.2, -0.6, 0.9), Vector3(1, 0.5, 1), 10)
	# edge boards around the deck
	var eb := mat(wood_a.darkened(0.15), wood_b.darkened(0.05), -0.4, 0.1, 0.85)
	for i in 40:
		var a0 := TAU * i / 40.0
		var a1 := TAU * (i + 1) / 40.0
		var p0 := Vector3(cos(a0) * 10.25, -0.1, sin(a0) * 4.85 - 0.4)
		var p1 := Vector3(cos(a1) * 10.25, -0.1, sin(a1) * 4.85 - 0.4)
		var d := p1 - p0
		box((p0 + p1) * 0.5, Vector3(d.length() + 0.08, 0.32, 0.28), eb, Vector3(0, atan2(-d.z, d.x), 0), 0.05)
	# rope rail along the back
	var rope := mat(Color("#C9A877"), Color("#E0C496"), 0, 2, 0.95)
	for i in 6:
		var x := -9.0 + i * 3.6
		box(Vector3(x, 0.6, -5.0), Vector3(0.24, 1.2, 0.24), wm, Vector3.ZERO, 0.05)
		if i < 5:
			for y in [0.6, 1.05]:
				tube(Vector3(x, y, -5.0), [Vector3.ZERO, Vector3(1.8, -0.18, 0), Vector3(3.6, 0, 0)], [0.04, 0.04, 0.04], rope, 5)
	# the pier running out to sea behind the ring
	for i in 12:
		var z := -6.0 - i * 1.2
		box(Vector3(-1.0, -0.05, z), Vector3(3.6, 0.14, 1.1), mat(wood_a.lerp(wood_b, rng.randf()), wood_b, -0.2, 0.1, 0.8), Vector3(0, rng.randf_range(-0.02, 0.02), 0), 0.04)
		if i % 2 == 0:
			for sx in [-1.0, 1.0]:
				cyl(Vector3(-1.0 + sx * 1.9, -0.5, z), 0.2, 0.22, 2.2, wm, 8)
				cyl(Vector3(-1.0 + sx * 1.9, 0.35, z), 0.16, 0.18, 0.7, wm, 8)
	# pier hut at the far end
	_hut(Vector3(-1.0, 0, -21.0))
	barrel(Vector3(-8.2, 0, -3.2), 1.0, Color("#7E5A3A"), Color("#4A4A50"))
	barrel(Vector3(-7.2, 0, -3.8), 0.9, Color("#8A6440"), Color("#4A4A50"))
	_crab_pot(Vector3(7.8, 0, -3.4))
	_crab_pot(Vector3(8.8, 0, -2.4))
	_crab_pot(Vector3(8.2, 0.75, -3.0))
	_coil(Vector3(6.6, 0, 1.2))
	_rod(Vector3(-6.6, 0, -4.6))
	_bucket(Vector3(-6.0, 0, 1.4))
	_boat(Vector3(9.5, -0.45, -11.0), 0.25)
	_rowboat(Vector3(-11.5, -0.45, -6.5))
	for p in [Vector3(-6.0, -0.45, -12.0), Vector3(5.0, -0.45, -16.0), Vector3(14.0, -0.45, -4.0)]:
		_buoy(p)
	_lighthouse(Vector3(-16.0, 0, -34.0))
	for i in 4:
		ball(Vector3(10.0 + i * 12.0, -6.0, -60.0 - i * 4.0), 10.0, mat(Color("#7C7FA8"), Color("#A69BC0"), -2, 6, 0.95), Vector3(1.6, 0.55, 1), 16, Vector3.ZERO, false)
	litter({"count": 22, "rect": Rect2(-9.5, -4, 19, 7.5), "kinds": ["shell", "pebble", "twig"], "cols": [Color("#E8DCC8"), Color("#C8B8A0"), Color("#4A5A3A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	litter({"count": 8, "rect": Rect2(-9.5, -4, 19, 7.5), "kinds": ["plank"], "scale": 0.7, "cols": [Color("#7A5A40"), Color("#5A4A3A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	clutter(["rope", "net", "crate", "barrel"], 9, Rect2(-10, -4.5, 20, 8.5))
	skyline(-48.0, -0.5, 6.0, Color("#8A6A7A"), "islands", 3)
	skyline(-70.0, -0.5, 10.0, Color("#B08A90"), "hills", 4)

func _hut(at: Vector3) -> void:
	var walls := mat(Color("#5E8FB0"), Color("#7FB0CC"), 0, 3, 0.8)
	box(at + Vector3(0, 1.3, 0), Vector3(3.4, 2.6, 2.8), walls, Vector3.ZERO, 0.06)
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(4.0, 1.2, 3.3)
	roof.mesh = pr
	roof.material_override = mat(Color("#B5452E"), Color("#D86A4A"), 2.6, 4.0, 0.7)
	roof.position = at + Vector3(0, 3.2, 0)
	add_child(roof)
	box(at + Vector3(0, 1.4, 1.42), Vector3(1.1, 0.8, 0.06), mat(Color("#FFD27A"), Color("#FFE6A8"), 0, 3, 0.4, Color(1.0, 0.75, 0.4), 1.2), Vector3.ZERO, 0.02)

func _crab_pot(at: Vector3) -> void:
	var frame := mat(Color("#3E6E8A"), Color("#5A92B0"), 0, 1, 0.5)
	box(at + Vector3(0, 0.36, 0), Vector3(1.0, 0.72, 0.8), mat(Color("#2B4E66"), Color("#3E6E8A"), 0, 1, 0.6), Vector3(0, rng.randf() * 0.4, 0), 0.04)
	for y in [0.04, 0.68]:
		box(at + Vector3(0, y, 0), Vector3(1.04, 0.06, 0.84), frame, Vector3.ZERO, 0.02)
	ball(at + Vector3(0.2, 0.75, 0.1), 0.12, mat(Color("#FF6A3A")), Vector3(1, 0.6, 1), 8)

func _coil(at: Vector3) -> void:
	var rope := mat(Color("#C9A877"), Color("#E0C496"), 0, 0.6, 0.95)
	for k in 4:
		torus(at + Vector3(0, 0.07 + k * 0.1, 0), 0.32 - k * 0.03, 0.44 - k * 0.03, rope, Vector3.ZERO, 18)

func _rod(at: Vector3) -> void:
	cyl(at + Vector3(0.6, 1.3, 0), 0.02, 0.05, 2.8, mat(Color("#3A2A20"), Color("#C9A877"), 0, 3, 0.4), 6, Vector3(0, 0, -0.45))
	ball(at + Vector3(0.15, 0.4, 0), 0.12, mat(Color("#D8D8E0"), Color("#FFFFFF"), 0, 1, 0.3), Vector3(1, 1, 0.6), 10)

func _bucket(at: Vector3) -> void:
	cyl(at + Vector3(0, 0.3, 0), 0.35, 0.28, 0.6, mat(Color("#D8423A"), Color("#FF6A5A"), 0, 0.6, 0.5), 14)
	cyl(at + Vector3(0, 0.55, 0), 0.31, 0.31, 0.04, mat(Color("#2E6E8A"), Color("#4A9AB0"), 0, 1, 0.1), 14)

func _buoy(at: Vector3) -> void:
	var red := mat(Color("#E8443A"), Color("#FF6A5A"), at.y, at.y + 1, 0.4)
	var white := mat(Color("#F4F0E8"))
	var n := Node3D.new()
	n.position = at
	add_child(n)
	bob(n, 0.08, 1.4)
	for part in [[0.15, 0.36, red], [0.45, 0.33, white], [0.72, 0.26, red]]:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = part[1]
		s.height = part[1] * 1.3
		mi.mesh = s
		mi.material_override = part[2]
		mi.position = Vector3(0, part[0], 0)
		n.add_child(mi)

func _boat(at: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rot
	add_child(n)
	bob(n, 0.12, 0.9)
	var hull := mat(Color("#F2EEE6"), Color("#FFFFFF"), -1, 1.2, 0.5)
	var add := func(mesh: Mesh, m: Material, p: Vector3, r := Vector3.ZERO, s := Vector3.ONE):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh; mi.material_override = m; mi.position = p; mi.rotation = r; mi.scale = s
		n.add_child(mi)
	var sp := SphereMesh.new(); sp.radius = 1.0; sp.height = 2.0; sp.is_hemisphere = true
	add.call(sp, hull, Vector3(0, 0.3, 0), Vector3(PI, 0, 0), Vector3(4.2, 1.3, 1.5))
	add.call(rbox_mesh(Vector3(8.2, 0.25, 2.9), 0.1), mat(Color("#2F6FD0")), Vector3(0, 0.35, 0))
	add.call(rbox_mesh(Vector3(2.4, 1.6, 2.0), 0.12), mat(Color("#F4F0E8"), Color("#FFFFFF"), 0, 2, 0.6), Vector3(-0.8, 1.2, 0))
	add.call(rbox_mesh(Vector3(2.7, 0.2, 2.3), 0.08), mat(Color("#D8423A")), Vector3(-0.8, 2.1, 0))
	var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.08; c.height = 4.0
	add.call(c, mat(Color("#7A5530")), Vector3(1.4, 2.4, 0))

func _rowboat(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = 0.9
	add_child(n)
	bob(n, 0.07, 1.2)
	var sp := SphereMesh.new(); sp.radius = 1.0; sp.height = 2.0; sp.is_hemisphere = true
	var mi := MeshInstance3D.new()
	mi.mesh = sp; mi.material_override = mat(Color("#C8823A"), Color("#E0A060"), -1, 0.6, 0.7)
	mi.position = Vector3(0, 0.35, 0); mi.rotation = Vector3(PI, 0, 0); mi.scale = Vector3(1.9, 0.6, 0.8)
	n.add_child(mi)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.92; tm.outer_radius = 1.04
	rim.mesh = tm; rim.material_override = mat(Color("#7A4A2A")); rim.position = Vector3(0, 0.35, 0); rim.scale = Vector3(1.9, 1, 0.8)
	n.add_child(rim)

func _lighthouse(at: Vector3) -> void:
	for i in 6:
		rock(at + Vector3(rng.randf_range(-4, 4), -0.8, rng.randf_range(-2.5, 2.5)), rng.randf_range(2.0, 3.6), Color("#6E6A72"), Color("#9A949E"))
	var h := 11.0
	for k in 5:
		var c := Color("#F4F0E8") if k % 2 == 0 else Color("#D8423A")
		var r0 := lerpf(1.7, 1.1, k / 5.0)
		var r1 := lerpf(1.7, 1.1, (k + 1) / 5.0)
		cyl(at + Vector3(0, 0.8 + h / 5.0 * (k + 0.5), 0), r1, r0, h / 5.0, mat(c.darkened(0.1), c, 0, h, 0.6), 18, Vector3.ZERO, false)
	cyl(at + Vector3(0, h + 1.4, 0), 0.9, 0.9, 1.2, glowmat(Color(1.0, 0.92, 0.6), 4.0), 14, Vector3.ZERO, false)
	cyl(at + Vector3(0, h + 2.5, 0), 0.0, 1.3, 1.0, mat(Color("#2B2B33")), 14, Vector3.ZERO, false)
	torus(at + Vector3(0, h + 0.85, 0), 1.2, 1.45, mat(Color("#2B2B33")), Vector3.ZERO, 18)
