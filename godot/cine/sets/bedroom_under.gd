## The Bedroom arena for the Chapter 1 film ("Under the Bed"): the game's own room
## (scenes/battle/arenas/bedroom.gd: walls, window, string lights, rug, fortress, toys), with the
## bed lifted onto tall legs so there is a toy-sized world underneath it: slats and side rails
## overhead, the quilt hanging down the room side like a curtain, and the dusty things that end
## up under a kid's bed (dust bunnies, a lost sock, crayons, a block, a marble, a picture book).
## Everything is built with the arena's own pieces, so on the web it merges into the arena's
## couple of meshes (no extra draw calls). Built with its own id ("bedroom-under") so the web
## merge cache never mixes this bed into the fight arena's.
extends "res://scenes/battle/arenas/bedroom.gd"

const LIFT := 1.35            # how much higher the bed stands than the fight arena's
const BED_AT := Vector3(-9.3, 0, -6.6)
## the space under the bed (world): x -11.4..-7.2, z -9.9..-3.3, floor to the slats at y ~1.95
const UNDER_MIN := Vector2(-11.4, -9.9)
const UNDER_MAX := Vector2(-7.2, -3.3)

func _bed(at: Vector3) -> void:
	var wood := mat(Color("#9A6A48"), Color("#C08A60"), 0, 4.5, 0.6)
	var wood_dim := mat(Color("#5E4232"), Color("#7A5A44"), 1.5, 2.2, 0.75)
	var under := mat(Color("#3A3148"), Color("#4A4058"), 1.9, 2.2, 0.95)
	var L := LIFT
	# tall turned legs
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var lp: Vector3 = at + Vector3(sx * 2.1, 0, sz * 3.22)
			cyl(lp + Vector3(0, (L + 0.3) * 0.5, 0), 0.14, 0.17, L + 0.3, wood, 12)
			ball(lp + Vector3(0, 0.55, 0), 0.2, wood, Vector3(1, 0.55, 1), 12)
			cyl(lp + Vector3(0, 0.05, 0), 0.2, 0.22, 0.1, wood_dim, 12)
	# the frame: side rails round the edge, slats across, the fabric underside above them
	for sx in [-1.0, 1.0]:
		box(at + Vector3(sx * 2.2, L + 0.45, 0), Vector3(0.22, 0.6, 7.0), wood, Vector3.ZERO, 0.05)
	for sz in [-1.0, 1.0]:
		box(at + Vector3(0, L + 0.45, sz * 3.4), Vector3(4.6, 0.6, 0.22), wood, Vector3.ZERO, 0.05)
	for i in 9:
		box(at + Vector3(0, L + 0.56, -2.95 + i * 0.74), Vector3(4.2, 0.08, 0.36), wood_dim, Vector3.ZERO, 0.02)
	box(at + Vector3(0, L + 0.66, 0), Vector3(4.25, 0.06, 6.65), under, Vector3.ZERO, 0.02)
	# mattress, quilt, pillow, headboard: the fight arena's bed, lifted
	box(at + Vector3(0, L + 1.0, 0), Vector3(4.3, 0.55, 6.7), mat(Color("#F4F1EA")), Vector3.ZERO, 0.22)
	var quilt := mat(Color("#E8DCC8"), Color("#F6EEDE"), L + 0.4, L + 1.5, 0.95)
	box(at + Vector3(0.05, L + 1.32, 0.7), Vector3(4.45, 0.25, 5.2), quilt, Vector3(0, 0, 0.02), 0.12)
	# the quilt hangs down the room side like a curtain, and a little over the foot
	box(at + Vector3(2.32, L + 0.72, 0.7), Vector3(0.1, 1.4, 5.2), quilt, Vector3(0, 0, 0.03), 0.04)
	box(at + Vector3(0.05, L + 0.95, 3.32), Vector3(4.4, 0.9, 0.1), quilt, Vector3(0.03, 0, 0), 0.04)
	var qc := [Color("#E86A5A"), Color("#F5C431"), Color("#4E9BD6"), Color("#7CC46A"), Color("#F2A0B8"), Color("#FFF6E8"), Color("#9B7AD8")]
	var ps := 0.72
	for iz in 7:
		for ix in 6:
			var c: Color = qc[(ix * 3 + iz * 2 + (ix * iz) % 3) % qc.size()]
			var pc := at + Vector3(0.05 - 2.16 + ps * 0.5 + ix * ps, L + 1.47, 0.7 - 2.52 + ps * 0.5 + iz * ps)
			_slab(_paint, pc, Vector3(ps * 0.46, 0, 0), Vector3(0, 0, ps * 0.46), Vector3(0, 0.012, 0), Color(c, 0.3))
		for row in 2:
			var c2: Color = qc[(iz * 5 + 1 + row * 3) % qc.size()]
			_slab(_paint, at + Vector3(2.38, L + 0.36 + row * 0.7, 0.7 - 2.52 + ps * 0.5 + iz * ps), Vector3(0, 0, ps * 0.46), Vector3(0, 0.33, 0), Vector3(0.012, 0, 0), Color(c2, 0.3))
	box(at + Vector3(0, L + 1.55, -2.8), Vector3(2.6, 0.5, 1.1), mat(Color("#FFFFFF"), Color("#F0F0F5"), L + 1.2, L + 1.8, 0.9), Vector3(0.1, 0, 0), 0.24)
	box(at + Vector3(0, (3.2 + L) * 0.5, -3.55), Vector3(4.7, 3.2 + L, 0.3), wood, Vector3.ZERO, 0.1)
	for k in 5:
		cyl(at + Vector3(-1.6 + k * 0.8, L + 2.2, -3.38), 0.07, 0.07, 1.6, wood, 8)
	box(at + Vector3(0, L + 3.25, -3.5), Vector3(4.9, 0.18, 0.42), wood, Vector3.ZERO, 0.06)
	front_prop("bear", func(): _bear(at + Vector3(1.05, L + 1.45, -0.9), Vector3(0.5, 0, 0.86)))
	_under_things(at)

## The things under the bed. Its own random numbers, so the rest of the room is laid out exactly
## as in the fight arena.
func _under_things(at: Vector3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var dust := mat(Color("#8A8494"), Color("#B4AEBC"), 0, 0.35, 0.98)
	# dust bunnies: little clumps of fluff
	for c in [Vector3(-11.0, 0, -8.1), Vector3(-8.1, 0, -9.4), Vector3(-11.0, 0, -4.6), Vector3(-9.6, 0, -3.9), Vector3(-7.7, 0, -7.9), Vector3(-9.3, 0, -7.2)]:
		var n := r.randi_range(3, 5)
		for k in n:
			var o := Vector3(r.randf_range(-0.18, 0.18), 0, r.randf_range(-0.18, 0.18))
			var rr := r.randf_range(0.06, 0.13)
			ball(c + o + Vector3(0, rr * 0.7, 0), rr, dust, Vector3(1.2, 0.8, 1.1), 8, Vector3(0, r.randf() * TAU, 0), false)
	# a lost sock, a fallen crayon pair, a marble, a block on its corner, a picture book
	var sock := mat(Color("#7A9AD0"), Color("#A8C0E8"), 0, 1, 0.95)
	ball(Vector3(-11.0, 0.05, -6.9), 0.2, sock, Vector3(1.7, 0.3, 0.6), 10, Vector3(0, 0.7, 0))
	ball(Vector3(-11.0, 0, -6.9) + Basis(Vector3.UP, 0.7) * Vector3(0.3, 0.05, 0.1), 0.12, sock, Vector3(1.0, 0.45, 1.0), 8)
	_crayon(Vector3(-9.1, 0, -4.0), PAL[1], 2.3, 0.75)
	_crayon(Vector3(-9.5, 0, -9.6), PAL[3], 0.4, 0.75)
	ball(Vector3(-9.2, 0.13, -8.4), 0.13, mat(Color("#2F8FD8"), Color("#9AD8FF"), 0, 0.3, 0.06), Vector3.ONE, 14)
	_ablock(Vector3(-11.05, 0, -9.55), 0.62, PAL[2], Vector3(0.3, 0.6, 0.2))
	var cover := mat(Color("#D8423A"), Color("#F06A5A"), 0, 0.2, 0.6)
	var page := mat(Color("#F6F0E2"))
	box(Vector3(-8.4, 0.03, -8.7), Vector3(0.9, 0.05, 0.7), cover, Vector3(0, 0.35, 0), 0.02)
	box(Vector3(-8.4, 0.065, -8.7), Vector3(0.84, 0.03, 0.64), page, Vector3(0, 0.35, 0), 0.01)

## the poster over the bed goes up with the taller headboard
func _poster(at: Vector3, size: Vector2, bg: Color, fg: Color) -> void:
	if at.x < -7.0 and at.y < 5.0:
		at.y += LIFT
	super(at, size, bg, fg)
