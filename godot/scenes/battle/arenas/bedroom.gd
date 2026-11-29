# Bedroom Block Fortress: a kid's bedroom at lamp-light. Honey floorboards, a
# round rug as the fight ring, a fortress of giant toy blocks, the bed, a
# bookshelf, crayons and marbles on the floor, moonlight through the window.
extends ArenaKit

func theme() -> Dictionary:
	return {
		"shafts": {"count": 6, "col": Color(0.6, 0.7, 1.0), "alpha": 0.1, "x": Vector2(1.0, 7.0), "z": Vector2(-7.0, -2.0), "w": Vector2(0.8, 1.6), "len": 12.0},
		"fog_amt": 0.55, "fog_begin": 12.0, "fog_end": 38.0,
		"grime_col": Color(0.32, 0.26, 0.22),
		"grime": 0.35,
		"stage": {"c": Vector3(0, 0, -0.5), "r": Vector2(5.5, 14.0), "dark": 0.5, "tint": Color(1.0, 0.85, 0.8)},
		"contrast": 1.08,
		"indoor": true, "bg": Color(0.16, 0.13, 0.16),
		"amb": Color("#6E6A9A"), "amb_e": 0.3,
		"sun": Color(1.0, 0.8, 0.55), "sun_e": 1.45, "sun_rot": Vector3(-32, -42, 0),
		"fill": Color("#7A8CFF"), "fill_e": 0.5, "fill_rot": Vector3(-30, 160, 0),
		"exposure": 1.0, "glow": 0.45, "glow_th": 1.0, "fog": Color(0.2, 0.17, 0.24), "fog_d": 0.022,
		"ground": {"dust": Color("#C8B090"), "wear": 0.55, "pattern": 1, "hill": 0.0, "c1": Color("#A8703F"), "c2": Color("#C68D57"), "c3": Color("#4A2E1E"),
			"rug": 5.2, "rug_a": Color("#2E8FB8"), "rug_b": Color("#F3E2B8"), "glow_col": Color(1.0, 0.72, 0.4)},
		"motes": [{"amount": 40, "col": Color(1.0, 0.9, 0.7), "energy": 1.6, "size": 0.035, "box": Vector3(9, 2.5, 5), "pos": Vector3(-1, 2.6, -2), "turb_max": 0.05}],
	}

func dress() -> void:
	var wall := mat(Color("#8FB7D9"), Color("#B9D6EE"), 0, 9, 0.9)
	var trim := mat(Color("#F2EEE6"), Color("#FFFFFF"), 0, 1, 0.6)
	# walls and baseboards
	box(Vector3(0, 6, -10.2), Vector3(40, 12, 0.4), wall, Vector3.ZERO, 0.05)
	box(Vector3(0, 0.25, -9.95), Vector3(40, 0.5, 0.2), trim)
	for sx in [-1.0, 1.0]:
		box(Vector3(15.5 * sx, 6, -2), Vector3(0.4, 12, 18), wall, Vector3(0, -0.12 * sx, 0), 0.05)
	_window(Vector3(5.5, 5.2, -9.95))
	_string_lights()
	_poster(Vector3(-8.6, 4.4, -9.98), Vector2(1.8, 2.3), Color("#F5C431"), Color("#2F7DE1"))
	_poster(Vector3(-2.2, 4.9, -9.98), Vector2(1.4, 1.4), Color("#3CB25A"), Color("#E8443A"))
	_fortress()
	_bed(Vector3(-10.5, 0, -6.0))
	_shelf(Vector3(10.6, 0, -8.6))
	_nightstand(Vector3(-6.4, 0, -8.4))
	# floor toys
	var crayon_cols := [Color("#E8443A"), Color("#2F7DE1"), Color("#F5C431"), Color("#3CB25A"), Color("#9B59D0"), Color("#FF8A2B")]
	var spots := [Vector3(-6.2, 0, 2.2), Vector3(-5.4, 0, 2.9), Vector3(6.6, 0, 2.6), Vector3(5.8, 0, 3.3), Vector3(-7.4, 0, -1.5), Vector3(7.8, 0, -2.2)]
	for i in spots.size():
		_crayon(spots[i], crayon_cols[i % crayon_cols.size()], rng.randf() * TAU)
	for i in 9:
		var p := Vector3(rng.randf_range(-8.5, 8.5), 0.13, rng.randf_range(-3.5, 3.5))
		if abs(p.x) < 4.5 and p.z > -2.5:
			p.x = sign(p.x + 0.01) * rng.randf_range(4.8, 8.5)
		var c: Color = crayon_cols[rng.randi() % crayon_cols.size()]
		ball(p, 0.13, mat(c, c.lightened(0.4), 0, 0.3, 0.12), Vector3.ONE, 12)
	# a big rubber ball and a stacked block pair up front
	_toy_ball(Vector3(-8.2, 0, 0.8), 0.75)
	_block(Vector3(7.6, 0, 0.4), 1.0, Color("#E8443A"), 0.3)
	_block(Vector3(7.75, 1.0, 0.45), 0.9, Color("#F5C431"), -0.4)
	_block(Vector3(-4.8, 0, -4.2), 0.9, Color("#3CB25A"), 0.5)
	litter({"count": 26, "rect": Rect2(-10, -6.5, 20, 9.5), "kinds": ["brick"], "cols": [Color("#D8423A"), Color("#2F6FD0"), Color("#F2C230"), Color("#3AAE5A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	litter({"count": 7, "rect": Rect2(-10, -5, 20, 8), "kinds": ["sock"], "cols": [Color("#E8E2D8"), Color("#7A9AD0"), Color("#D86A8A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})
	litter({"count": 10, "rect": Rect2(-11, -6, 22, 10), "kinds": ["plank"], "scale": 0.5, "cols": [Color("#E8D23A"), Color("#3AA0E8"), Color("#E85A3A")], "skip": func(x, z): return absf(z - 0.1) < 1.3 and absf(x) < 4.2})

func _block(at: Vector3, s: float, col: Color, rot := 0.0) -> void:
	var m := mat(col.darkened(0.12), col.lightened(0.08), at.y, at.y + s, 0.45)
	box(at + Vector3(0, s * 0.5, 0), Vector3(s, s, s), m, Vector3(0, rot, 0), s * 0.09)
	# raised panel on each side face, like a printed letter block
	var pm := mat(col.lightened(0.35), col.lightened(0.5), at.y, at.y + s, 0.4)
	var b := Basis(Vector3.UP, rot)
	for k in 4:
		var dir := b * Vector3(sin(k * PI * 0.5), 0, cos(k * PI * 0.5))
		box(at + Vector3(0, s * 0.5, 0) + dir * s * 0.5, Vector3(s * 0.62, s * 0.62, 0.05), pm, Vector3(0, rot + k * PI * 0.5, 0), 0.02)

func _fortress() -> void:
	var cols := [Color("#E8443A"), Color("#2F7DE1"), Color("#F5C431"), Color("#3CB25A"), Color("#FF8A2B"), Color("#9B59D0")]
	var s := 0.9
	# two towers
	for tx in [-5.2, 5.2]:
		for lvl in 4:
			for dx in [-0.5, 0.5]:
				for dz in [-0.5, 0.5]:
					if lvl == 3 and (dx + dz) != 0.0:
						continue
					_block(Vector3(tx + dx * s, lvl * s, -8.0 + dz * s), s * 0.98, cols[(lvl * 2 + int(dx * 2 + 1) + int(dz * 2 + 1) + int(tx)) % cols.size()], rng.randf_range(-0.06, 0.06))
		_flag(Vector3(tx, 4 * s + 0.1, -8.0), cols[int(tx + 5) % cols.size()])
	# back wall between with crenellations
	for i in range(-4, 5):
		for lvl in 2:
			_block(Vector3(i * s, lvl * s, -8.6), s * 0.98, cols[(i + lvl + 7) % cols.size()], rng.randf_range(-0.05, 0.05))
		if i % 2 == 0:
			_block(Vector3(i * s, 2 * s, -8.6), s * 0.98, cols[(i + 9) % cols.size()], rng.randf_range(-0.08, 0.08))
	# a long cylinder block and a roof prism on top of the gate
	var cylm := mat(Color("#2F7DE1"), Color("#5FA3F0"), 1.8, 2.6, 0.45)
	cyl(Vector3(0, 2 * s + 0.35, -8.3), 0.35, 0.35, 2.6, cylm, 20, Vector3(0, 0, PI * 0.5))
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(1.6, 0.9, 0.85)
	roof.mesh = pr
	roof.material_override = mat(Color("#E8443A"), Color("#FF7A6E"), 2.2, 3.4, 0.45)
	roof.position = Vector3(0, 2 * s + 1.15, -8.3)
	add_child(roof)

func _flag(at: Vector3, col: Color) -> Node3D:
	cyl(at + Vector3(0, 0.9, 0), 0.04, 0.05, 1.8, mat(Color("#E7E1D6")), 8)
	var f := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(0.9, 0.6, 0.04)
	pr.left_to_right = 0.0
	f.mesh = pr
	f.material_override = mat(col, col.lightened(0.2), 0, 8, 0.6)
	f.position = at + Vector3(0.45, 1.5, 0)
	f.rotation = Vector3(0, 0, -PI * 0.5)
	add_child(f)
	sway(f, 1, 0.25, 2.2)
	return f

func _window(at: Vector3) -> void:
	var frame := mat(Color("#F4F0E8"), Color("#FFFFFF"), 0, 9, 0.5)
	var night := mat(Color("#0E1A44"), Color("#2A3F8A"), at.y - 1.6, at.y + 1.6, 0.3, Color("#1C2E70"), 1.2)
	box(at, Vector3(4.2, 3.4, 0.08), night, Vector3.ZERO, 0.02, false)
	ball(at + Vector3(0.9, 0.7, 0.06), 0.42, glowmat(Color(1.0, 0.95, 0.78), 3.2), Vector3(1, 1, 0.2), 16, Vector3.ZERO, false)
	for i in 14:
		ball(at + Vector3(rng.randf_range(-1.9, 1.9), rng.randf_range(-1.5, 1.5), 0.06), 0.03, glowmat(Color(1, 1, 0.9), 4.0), Vector3.ONE, 6, Vector3.ZERO, false)
	for x in [-2.15, 0.0, 2.15]:
		box(at + Vector3(x, 0, 0.1), Vector3(0.18, 3.6, 0.2), frame)
	for y in [-1.75, 0.0, 1.75]:
		box(at + Vector3(0, y, 0.1), Vector3(4.5, 0.18, 0.2), frame)
	box(at + Vector3(0, -1.95, 0.25), Vector3(4.9, 0.14, 0.6), frame)
	var curtain := mat(Color("#D9607A"), Color("#F08AA0"), at.y - 2.5, at.y + 2.0, 0.85)
	for sx in [-1.0, 1.0]:
		for k in 4:
			cyl(at + Vector3(sx * (2.5 + k * 0.17), -0.3, 0.35), 0.12, 0.16, 4.6, curtain, 8)
	cyl(at + Vector3(0, 2.15, 0.4), 0.05, 0.05, 6.4, mat(Color("#C9A26B")), 8, Vector3(0, 0, PI * 0.5))

func _string_lights() -> void:
	var cord := mat(Color("#2B2B33"))
	var cols := [Color("#FF5A5A"), Color("#FFD34A"), Color("#5AD1FF"), Color("#7CFF7A"), Color("#FF8AE0")]
	var pts := []
	for i in 29:
		var t := float(i) / 28.0
		var x := lerpf(-13.0, 13.0, t)
		var sag := 0.0
		var seg := fmod(t * 3.0, 1.0)
		sag = 4.0 * seg * (1.0 - seg) * 0.9
		pts.append(Vector3(x, 7.15 - sag, -9.85))
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid := (a + b) * 0.5
		var d := b - a
		cyl(mid, 0.02, 0.02, d.length(), cord, 4, Vector3(0, 0, atan2(d.y, d.x) - PI * 0.5), false)
		var c: Color = cols[i % cols.size()]
		ball(a + Vector3(0, -0.14, 0.03), 0.09, glowmat(c, 3.5), Vector3(1, 1.4, 1), 8, Vector3.ZERO, false)

func _poster(at: Vector3, size: Vector2, bg: Color, fg: Color) -> void:
	box(at, Vector3(size.x + 0.16, size.y + 0.16, 0.06), mat(Color("#F4F0E8")), Vector3.ZERO, 0.02, false)
	box(at + Vector3(0, 0, 0.04), Vector3(size.x, size.y, 0.04), mat(bg, bg.lightened(0.15), at.y - 1, at.y + 1, 0.8), Vector3.ZERO, 0.01, false)
	ball(at + Vector3(0, 0.1, 0.07), min(size.x, size.y) * 0.28, mat(fg, fg.lightened(0.2), at.y - 1, at.y + 1, 0.6), Vector3(1, 1, 0.15), 16, Vector3.ZERO, false)
	box(at + Vector3(0, -size.y * 0.32, 0.07), Vector3(size.x * 0.7, 0.12, 0.03), mat(fg), Vector3.ZERO, 0.01, false)

func _bed(at: Vector3) -> void:
	var wood := mat(Color("#8A5A3B"), Color("#B07A52"), 0, 3, 0.7)
	box(at + Vector3(0, 0.45, 0), Vector3(4.6, 0.6, 7.0), wood, Vector3.ZERO, 0.08)
	box(at + Vector3(0, 1.0, 0), Vector3(4.3, 0.55, 6.7), mat(Color("#F4F1EA")), Vector3.ZERO, 0.22)
	box(at + Vector3(0.05, 1.32, 0.7), Vector3(4.45, 0.25, 5.2), mat(Color("#4E7BD6"), Color("#7AA2EE"), 1.0, 1.5, 0.9), Vector3(0, 0, 0.02), 0.12)
	for k in 5:
		box(at + Vector3(0.06, 1.45, -1.2 + k * 0.95), Vector3(4.47, 0.04, 0.22), mat(Color("#F5C431")), Vector3.ZERO, 0.02)
	box(at + Vector3(0, 1.5, -2.8), Vector3(2.6, 0.5, 1.1), mat(Color("#FFFFFF"), Color("#F0F0F5"), 1.2, 1.8, 0.9), Vector3(0.1, 0, 0), 0.24)
	box(at + Vector3(0, 1.6, -3.55), Vector3(4.7, 3.2, 0.3), wood, Vector3.ZERO, 0.1)
	var bear := mat(Color("#B9834E"), Color("#D39C64"), 1.4, 2.6, 0.95)
	ball(at + Vector3(1.2, 1.85, -2.4), 0.42, bear, Vector3(1, 1.05, 0.9))
	ball(at + Vector3(1.2, 2.45, -2.35), 0.3, bear)
	for e in [-1.0, 1.0]:
		ball(at + Vector3(1.2 + e * 0.22, 2.7, -2.35), 0.1, bear)

func _shelf(at: Vector3) -> void:
	var wood := mat(Color("#E8DDCB"), Color("#FFFFFF"), 0, 6, 0.6)
	var ry := -0.45
	var b := Basis(Vector3.UP, ry)
	box(at + b * Vector3(0, 2.8, -0.55), Vector3(4.0, 5.6, 0.1), mat(Color("#CFC2AC")), Vector3(0, ry, 0), 0.03)
	for sx in [-1.0, 1.0]:
		box(at + b * Vector3(sx * 1.95, 2.8, 0), Vector3(0.14, 5.6, 1.2), wood, Vector3(0, ry, 0), 0.04)
	box(at + b * Vector3(0, 5.6, 0), Vector3(4.1, 0.14, 1.25), wood, Vector3(0, ry, 0), 0.04)
	var book_cols := [Color("#E8443A"), Color("#2F7DE1"), Color("#F5C431"), Color("#3CB25A"), Color("#9B59D0"), Color("#FF8A2B"), Color("#2BB3B3")]
	for shelf in 4:
		var y := 0.35 + shelf * 1.35
		box(at + b * Vector3(0, y - 0.06, 0), Vector3(3.8, 0.1, 1.15), wood, Vector3(0, ry, 0), 0.02)
		var x := -1.6
		while x < 1.5:
			var w := rng.randf_range(0.14, 0.26)
			var h := rng.randf_range(0.75, 1.1)
			var c: Color = book_cols[rng.randi() % book_cols.size()]
			box(at + b * Vector3(x + w * 0.5, y + h * 0.5, 0.05), Vector3(w, h, 0.85), mat(c.darkened(0.1), c, y, y + h, 0.7), Vector3(0, ry, rng.randf_range(-0.03, 0.03)), 0.03)
			x += w + 0.02

func _nightstand(at: Vector3) -> void:
	var wood := mat(Color("#8A5A3B"), Color("#B07A52"), 0, 2, 0.7)
	box(at + Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 1.3), wood, Vector3.ZERO, 0.08)
	cyl(at + Vector3(0, 1.75, 0), 0.08, 0.22, 0.5, mat(Color("#3A3A44"), Color("#5A5A66"), 1.5, 2.0, 0.35), 12)
	cyl(at + Vector3(0, 2.4, 0), 0.05, 0.05, 0.9, mat(Color("#3A3A44")), 8)
	var shade := mat(Color(1.0, 0.85, 0.55), Color(1.0, 0.92, 0.7), 2.6, 3.4, 0.6, Color(1.0, 0.72, 0.35), 2.2)
	cyl(at + Vector3(0, 3.0, 0), 0.32, 0.6, 0.7, shade, 16)
	lamp(at + Vector3(0, 2.7, 0.4), Color(1.0, 0.7, 0.4), 3.0, 7.0)

func _crayon(at: Vector3, col: Color, rot: float) -> void:
	var m := mat(col.darkened(0.1), col.lightened(0.1), 0, 0.3, 0.55)
	var b := Basis(Vector3.UP, rot)
	cyl(at + Vector3(0, 0.12, 0), 0.12, 0.12, 1.2, m, 10, Vector3(0, rot, PI * 0.5))
	cyl(at + b * Vector3(0.72, 0.12, 0), 0.02, 0.12, 0.25, m, 10, Vector3(0, rot, -PI * 0.5))
	var paper := mat(Color("#F6F0E2"))
	cyl(at + b * Vector3(-0.1, 0.12, 0), 0.125, 0.125, 0.7, paper, 10, Vector3(0, rot, PI * 0.5))

func _toy_ball(at: Vector3, r: float) -> void:
	var red := mat(Color("#E8443A"), Color("#FF7A6E"), 0, r * 2, 0.35)
	var yel := mat(Color("#F5C431"), Color("#FFE07A"), 0, r * 2, 0.35)
	ball(at + Vector3(0, r, 0), r, red, Vector3.ONE, 20)
	torus(at + Vector3(0, r, 0), r * 0.98, r * 1.03, yel, Vector3(0.4, 0, 0.3), 28)
	ball(at + Vector3(0, r, 0) + Vector3(0, r * 0.2, r * 0.86), r * 0.28, yel, Vector3(1, 1, 0.3), 12, Vector3(-0.25, 0, 0))
