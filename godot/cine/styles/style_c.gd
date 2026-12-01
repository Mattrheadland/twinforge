## Style C, "Toy-Box Diorama": the prologue played out on the game's real party board at
## night, seen from above like a tabletop model: tilt-shift blur at the top and bottom of
## the frame, long lenses, slow gliding camera moves with no cuts (only the Boom's white
## flash), toys hopping space to space like board tokens, the storm boiling over the map,
## and the scattered toys flying off over the sea to the other islands. The toy box, the
## TwinForge and the Star Bridge door stand on the Bedroom island. Same locked shots and
## cadence as A and B.
extends "res://cine/styles/bedroom_set.gd"

const GLIDE := {"kind": "glide"}
const BOX_SCALE := 0.8

var bw: BoardWorld
var _night: Node

## Holds the board in its night sky (the Haunted Forest's) wherever the camera goes,
## keeps the sky dome on the camera, and lets every island's little effects run.
class NightDriver extends Node:
	var w: BoardWorld
	var cam: Camera3D
	func _process(_dt: float) -> void:
		w.cam_x = BoardData.WORLD_GAP * 4.0 - 4.0
		w.cam_y = 30.0
		if w.sky_dome:
			w.sky_dome.global_position = cam.global_position
		w._rest_far_fx()
		w._far_detail()

func build(player) -> void:
	p = player
	# where things stand on the Bedroom island (spaces from BoardData's bedroom world)
	BOX_AT = Vector3(-8.6, -0.72, -5.0)
	MAT = Vector3(-6.6, 0.0, 3.9)
	SPOTS = {
		"rex": Vector3(-9.12, 0.0, 5.47),       # the board's second space
		"rockfish": Vector3(-5.5, 0.0, 4.5),     # the star space
		"crookhook": Vector3(-3.0, 0.0, 6.5),    # the shop space
		"roo": Vector3(-3.5, 0.3, 1.5),          # the event space
		"witch": Vector3(-12.0, 0.0, 3.0),       # START
	}
	SIZES = {"rex": 0.9, "rockfish": 0.78, "crookhook": 0.7, "roo": 0.6, "witch": 0.72, "payne": 0.92}
	bw = BoardWorld.new()
	p.world.add_child(bw)
	bw.setup(BoardData.build("rex"))
	bw.env.tonemap_exposure = 1.12
	bw.env.glow_intensity = 0.6
	bw.env.glow_hdr_threshold = 1.0
	bw.env.adjustment_saturation = 1.15
	_night = NightDriver.new()
	_night.w = bw
	_night.cam = p.cam
	p.add_child(_night)
	await p.get_tree().process_frame
	box = Props.ToyBox.new()
	box.position = BOX_AT
	box.scale = Vector3.ONE * BOX_SCALE
	p.world.add_child(box)
	box.build()
	RIM = box.to_global(Vector3(1.3, 1.47, 2.18))
	DOOR_FLOOR = box.to_global(Vector3(2.4, 0.24, -1.7))
	# the island's own toys (baked in small tiles) that would poke through the box: hide
	# the tiles whose middle falls inside its footprint
	var foot := AABB(box.to_global(Vector3(-4.7, -1.0, -2.5)), Vector3(9.4, 8.0, 5.0) * BOX_SCALE)
	for c in bw.get_children():
		if c is MeshInstance3D and c.mesh:
			var bb: AABB = (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
			if bb.size.x < 8.0 and bb.size.z < 8.0 and foot.has_point(bb.get_center()):
				c.visible = false
	game = Props.BoardNight.new()
	game.position = MAT
	p.world.add_child(game)
	game.build()
	# the real board has the spaces: keep only the BoardNight's die and coins
	for c in game.get_children():
		if c != game.die and not game.coins.has(c):
			c.visible = false
	var rex_at: Vector3 = SPOTS.rex
	var fish_at: Vector3 = SPOTS.rockfish
	var ck_at: Vector3 = SPOTS.crookhook
	die_hold = rex_at - MAT + Vector3(0.45, 1.25, -0.1)
	die_land = (rex_at + fish_at) * 0.5 - MAT + Vector3(0.3, 0.31, 1.0)
	for i in game.coins.size():
		var c: Node3D = game.coins[i]
		c.position = ck_at - MAT + Vector3(-1.3 + (i % 3) * 0.16, 0.12 + (i / 3) * 0.07, -0.9 + (i % 2) * 0.1)
	coin_walk = ck_at - MAT + Vector3(-0.75, 0, -0.55)
	storm = Props.Storm.new()
	storm.position = Vector3(-4.0, 6.5, 0.5)
	p.world.add_child(storm)
	storm.build(6.5)
	storm.grow = 0.0
	var blob := _soft_dot()
	for id in SPOTS:
		var a = p.add_actor(id, id, SIZES[id], blob)
		a.place(SPOTS[id])
		a.face(MAT)
	var h = p.add_actor("payne", "payne", SIZES.payne, null)
	h.place(DOOR_FLOOR, -PI * 0.5)
	h.visible = false
	jar = Props.Jar.new()
	h.add_child(jar)
	jar.visible = false
	var cols := [Color(0.35, 0.95, 0.5), Color(0.35, 0.7, 1.0), Color(1.0, 0.6, 0.25)]
	for i in 3:
		var po = Props.Portal.new()
		po.build(cols[i], 1.15)
		p.world.add_child(po)
		portals.append(po)
	# a warm lamp over the game so the toys read against the night board
	var lamp := OmniLight3D.new()
	lamp.position = MAT + Vector3(0.5, 4.5, 1.5)
	lamp.light_color = Color(1.0, 0.82, 0.55)
	lamp.light_energy = 1.6
	lamp.omni_range = 11.0
	lamp.omni_attenuation = 1.2
	p.world.add_child(lamp)
	await style_light()

func _soft_dot() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - d, 0.0, 1.0) ** 1.6 * 0.55))
	return ImageTexture.create_from_image(img)

func style_light() -> void:
	box.star.base_energy = 3.0
	box.star.bright = 1.0
	p.vignette(0.35, Color(0.04, 0.02, 0.12))
	p.letterbox = 0.0
	p.handheld = 0.0
	p.tilt_to(0.55, 0.15, 1.0)
	p.sub_style = "storybook"
	p.voice_files = {1: "res://cine/voice/p01.mp3", 3: "res://cine/voice/p03.mp3", 4: "res://cine/voice/p04.mp3",
		8: "res://cine/voice/p08.mp3", 10: "res://cine/voice/p10.mp3"}

## Storybook captions: a soft dark glass strip across the top, like a board game's card.
func make_sub(_pl, root: Control, nm: String, text: String, who: String) -> void:
	var strip := PanelContainer.new()
	var sb := Glass.panel(Color(0.07, 0.05, 0.16, 0.78), 30, Color(1.0, 0.85, 0.4, 0.8))
	sb.border_width_left = 4; sb.border_width_right = 4; sb.border_width_top = 4; sb.border_width_bottom = 4
	sb.content_margin_left = 40; sb.content_margin_right = 40; sb.content_margin_top = 16; sb.content_margin_bottom = 18
	strip.add_theme_stylebox_override("panel", sb)
	strip.anchor_left = 0.16; strip.anchor_right = 0.84; strip.anchor_top = 1.0; strip.anchor_bottom = 1.0
	strip.offset_top = -200; strip.offset_bottom = -54
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(strip)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	strip.add_child(v)
	if nm != "":
		v.add_child(Glass.label(nm, 28, Color("#D6B4FF") if who in ["hunter", "nightwing"] else Glass.GOLD, 6))
	var l := Glass.label(text, 40, Color(1, 0.97, 0.9), 8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)

## A board-token hop from where a toy stands to a point (the board's hop, a bit higher).
func token_hop(id: String, to: Vector3, dur := 0.4, h := 0.7) -> void:
	var a = p.actor(id)
	a.hop(h, dur, to)
	p.sfx("jump", 0.3)

func shots(_pl) -> Array:
	var S := []
	var star_pos: Vector3 = box.star.global_position
	var box_front: Vector3 = box.to_global(Vector3(0, 0.8, 2.3))
	var door: Vector3 = DOOR_FLOOR + Vector3(0, 0.9, 0)

	# 1. Black. A music box starts.
	S.append({"n": 1, "in": {"kind": "none"}, "setup": reset_all,
		"music": {"track": "res://cine/audio/musicbox.mp3", "fade": 2.5, "vol": 0.9},
		"cam": {"from": {"pos": Vector3(-30.0, 40.0, 46.0), "look": Vector3(-4.0, 0.0, -1.0), "fov": 30.0}},
		"settle": 1.6, "hold": 1.2})

	# 2. A slow glide down over the moonlit board, island to island, to the toy box glowing
	#    on the Bedroom island.
	S.append({"n": 2, "in": {"kind": "dip", "dur": 0.2, "open": 2.4},
		"setup": func(): p.tilt_to(0.5, 0.1, 1.0),
		"cam": {"from": {"pos": Vector3(60.0, 46.0, 52.0), "look": Vector3(30.0, 0.0, -2.0), "fov": 30.0},
			"via": {"pos": Vector3(14.0, 26.0, 34.0), "look": Vector3(-2.0, 0.0, -2.0)},
			"to": {"pos": box_front + Vector3(4.5, 7.5, 14.0), "look": box_front + Vector3(0, 0.0, -1.0), "fov": 28.0},
			"move": 6.0, "ease": "inout"},
		"ev": [[3.5, func(): p.tilt_to(0.52, 0.14, 1.0, 2.0)]],
		"len": 6.0})

	# 3. Still gliding: in close over the lid as it creaks open; the TwinForge and its star.
	S.append({"n": 3, "in": GLIDE,
		"cam": {"to": {"pos": star_pos + Vector3(1.8, 2.2, 5.0), "look": star_pos + Vector3(0, -0.7, 0), "fov": 30.0},
			"move": 3.6, "ease": "inout", "drift": Vector3(0.04, 0.0, 0.03)},
		"ev": [
			[0.2, func():
				p.sfx_file("res://cine/audio/creak.mp3", 1.0, 0.8)
				var tw: Tween = box.create_tween()
				tw.tween_property(box, "lid_open", 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				box.star.bright = 0.4
				var tb: Tween = box.create_tween()
				tb.tween_property(box.star, "bright", 1.25, 2.4).set_delay(0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tb.tween_property(box.star, "bright", 1.0, 1.0)],
			[1.6, func():
				box.crack.visible = false
				box.crack_light.visible = false
				p.sfx("star", 2.0)],
			[2.6, func(): p.tilt_to(0.45, 0.13, 1.0, 1.0)],
		]})

	# 4. The camera lifts and sweeps over board night: the toys hop onto their spaces like
	#    tokens, the die bonks Rockfish, Crookhook pockets a coin, Remy spins, laughter.
	var ev4 := []
	ev4.append([0.0, func():
		for id in SPOTS:
			var a = p.actor(id)
			a.visible = true
			a.at = SPOTS[id] + (box_front - SPOTS[id]).normalized() * 1.6
			a.at.y = SPOTS[id].y
		var k := 0
		for id in SPOTS:
			var tw: Tween = p.create_tween()
			tw.tween_interval(0.25 + k * 0.22)
			tw.tween_callback(token_hop.bind(id, SPOTS[id], 0.42, 0.8))
			k += 1])
	ev4.append([1.6, func():
		for id in SPOTS:
			p.actor(id).face(MAT)])
	die_throw(2.1, ev4)
	tail_chase(1.9, 3.4, ev4)
	coin_sneak(3.6, ev4)
	all_laugh(6.2, ev4)
	ev4.append([0.4, func(): p.tilt_to(0.55, 0.16, 1.0, 1.5)])
	S.append({"n": 4, "in": GLIDE,
		"setup": func():
			party_state()
			for id in SPOTS:
				p.actor(id).visible = false
			game.die.position = die_hold,
		"cam": {"to": {"pos": MAT + Vector3(2.6, 5.4, 9.2), "look": MAT + Vector3(-0.3, 0.5, -0.4), "fov": 34.0},
			"via": {"pos": star_pos + Vector3(4.0, 6.0, 9.0)},
			"move": 3.2, "ease": "inout", "drift": Vector3(-0.08, 0.0, 0.02)},
		"line_at": 3.8,
		"ev": ev4, "hold": 1.6, "min_len": 9.0})

	# 5. Glide over the toys to the little door in the back of the box. The music stops;
	#    the door creaks; a boot steps through.
	var ev5 := []
	ev5.append([0.6, func(): p.music_stop(1.4)])
	ev5.append([2.4, func():
		p.sfx_file("res://cine/audio/creak.mp3", 0.8, 1.0)
		var tw: Tween = box.create_tween()
		tw.tween_property(box, "door_open", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)])
	all_look_door(3.1, ev5)
	hunter_step(4.3, ev5)
	ev5.append([0.2, func(): p.tilt_to(0.42, 0.12, 1.0, 3.0)])
	S.append({"n": 5, "in": GLIDE,
		"setup": func():
			p.actor("rockfish").p_dizzy = 0.0,
		"cam": {"to": {"pos": door + Vector3(3.0, 4.2, 9.0), "look": door + Vector3(0, -0.3, 0), "fov": 26.0},
			"move": 5.6, "ease": "inout"},
		"ev": ev5, "len": 6.8})

	# 6. Down low by the rim: tilt up the Galactic Hunter against the night. Up comes the jar.
	var h = p.actor("payne")
	S.append({"n": 6, "in": GLIDE,
		"setup": func():
			hold_jar(false)
			var tw: Tween = h.create_tween()
			tw.tween_interval(0.2)
			tw.tween_callback(func():
				h.hop(0.9, 0.5, RIM)
				p.sfx_file("land", 0.6, 0.8))
			for id in SPOTS:
				p.actor(id).turn_toward(RIM, 0.6),
		"cam": {"to": {"pos": RIM + Vector3(1.2, 0.2, 4.2), "look": RIM + Vector3(0, 1.6, 0), "fov": 34.0},
			"via": {"pos": RIM + Vector3(2.5, 2.0, 7.0), "look": RIM + Vector3(0, 0.6, 0)},
			"move": 3.4, "ease": "inout"},
		"ev": [
			[0.3, func(): p.tilt_to(0.4, 0.2, 0.7, 2.0)],
			[0.9, func(): h.turn_to(-PI * 0.5 + 0.25, 0.5)],
			[2.8, func():
				hold_jar(true)
				h.pose_to({"p_arm_f": 1.3, "p_lean": -0.1, "p_head": 0.1}, 0.5)
				p.sfx("charge")],
		], "hold": 1.8})

	# 7. In on the jar: pop. The gloom pours out and the camera rises with it as it boils
	#    into a storm over the whole island. Lightning.
	S.append({"n": 7, "in": GLIDE,
		"setup": func():
			hold_jar(true)
			h.p_arm_f = 1.3,
		"cam": {"to": {"pos": func(): return jar.global_position + Vector3(0.6, 0.3, 2.0), "look": jar, "fov": 32.0},
			"move": 0.9, "ease": "inout"},
		"ev": [
			[0.9, func():
				jar.pop(p.world)
				p.sfx("pop")
				p.sfx("whooshBig")],
			[1.2, func():
				p.recam({"to": {"pos": Vector3(6.0, 16.0, 22.0), "look": storm.global_position + Vector3(0, -4.5, 0), "fov": 34.0},
					"move": 3.6, "ease": "inout"}, "glide")
				p.tilt_to(0.6, 0.18, 1.0, 2.5)
				var tw: Tween = storm.create_tween()
				tw.tween_property(storm, "grow", 1.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				var te: Tween = bw.create_tween()
				te.tween_property(bw.sun, "light_energy", 0.25, 2.0)],
			[1.6, func(): p.music("czernobog", 0.4, 0.95)],
			[2.6, func(): bolt(MAT + Vector3(-2.0, 0.2, 0.5), 1.0)],
			[3.9, func(): bolt(MAT + Vector3(4.0, 0.3, -1.0), 0.8)],
		], "len": 6.0})

	# 8. Glide fast and low across the board to Remy: he leaps to the box rim in front of
	#    the Forge Star, arms out.
	var roo = p.actor("roo")
	var guard: Vector3 = box.to_global(Vector3(-1.5, 1.47, 2.18))
	S.append({"n": 8, "in": GLIDE,
		"setup": func():
			for id in SPOTS:
				if id != "roo":
					var a = p.actor(id)
					a.turn_toward(storm.global_position, 0.3)
					a.p_tremble = 0.3,
		"cam": {"to": {"pos": guard + Vector3(1.2, 1.4, 4.6), "look": star_pos + Vector3(0, -0.8, 0), "fov": 34.0},
			"move": 1.6, "ease": "inout"},
		"ev": [
			[0.2, func(): p.tilt_to(0.5, 0.15, 1.0, 1.2)],
			[0.3, func():
				roo.hop(1.6, 0.8, guard)
				p.sfx("jump")],
			[1.15, func():
				roo.turn_to(-PI * 0.5, 0.3)
				roo.pose_to({"p_arm_out": 1.0, "p_arm_f": 0.8, "p_arm_b": 0.8, "p_head": 0.2, "p_jaw": 0.5, "p_excite": 1.0}, 0.25)
				p.sfx("land")],
			[2.3, func(): bolt(box.global_position + Vector3(3.0, 1.0, 1.0), 0.6)],
		], "hold": 1.0})

	# 9. White flash, a held beat of silence, BOOM: the star cracks and the shards arc out
	#    over the sea toward every island.
	var targets := []
	for wi in range(1, 5):
		var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
		targets.append(o + Vector3(-4.0, 6.0, 2.0))
		targets.append(o + Vector3(3.0, 5.0, -3.0))
	S.append({"n": 9, "in": {"kind": "white", "hold": 0.35, "open": 1.4},
		"setup": func():
			p.music_stop(0.05)
			roo.place(guard, -PI * 0.5)
			roo.p_arm_out = 1.0
			p.tilt_to(0.5, 0.2, 0.6),
		"cam": {"from": {"pos": star_pos + Vector3(1.5, 0.35, 2.3), "look": star_pos + Vector3(-0.15, -0.15, 0), "fov": 32.0},
			"to": {"pos": star_pos + Vector3(10.0, 14.0, 24.0), "look": star_pos + Vector3(14.0, 2.0, 0.0), "fov": 40.0},
			"move": 3.2, "delay": 2.1, "ease": "inout"},
		"ev": [
			[0.0, func(): box.star.spin = 3.0],
			[2.0, func():
				box.star.crack(p.world, targets, p.cam)
				p.sfx("boom")
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.0, 0.9)
				p.shake(1.0)
				p.flash(0.6, 0.6, Color(1.0, 0.85, 0.5))
				roo.bonk(1.4)
				roo.hop(0.8, 0.6, guard + Vector3(-0.6, -1.47 * BOX_SCALE, 1.6))
				p.tilt_to(0.55, 0.16, 1.0, 2.0)],
			[2.6, func(): p.music("czernobog", 1.5, 0.8, 9.0)],
		], "len": 6.4})

	# 10. One long glide along the island chain under the line: doors spin open in the
	#     storm and Rex, Wanda and Rockfish are flung off over the sea to the wrong islands.
	var rex = p.actor("rex")
	var wanda = p.actor("witch")
	var fish = p.actor("rockfish")
	var d0: Vector3 = rex.at + Vector3(1.5, 3.2, -1.0)
	var d1: Vector3 = wanda.at + Vector3(1.0, 3.5, -0.5)
	var d2: Vector3 = fish.at + Vector3(1.5, 3.0, -1.0)
	S.append({"n": 10, "in": GLIDE,
		"setup": func():
			portals[0].position = d0
			portals[1].position = d1
			portals[2].position = d2
			for po in portals:
				po.open = 0.0
			storm.grow = 1.0
			box.star.bright = 0.22,
		"cam": {"to": {"pos": MAT + Vector3(2.0, 8.0, 14.0), "look": MAT + Vector3(0, 1.5, 0), "fov": 34.0},
			"move": 2.4, "ease": "inout"},
		"settle": 0.6,
		"ev": [
			[0.1, func():
				for i in 3:
					var tw: Tween = portals[i].create_tween()
					tw.tween_interval(i * 0.5)
					tw.tween_property(portals[i], "open", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[0.4, func(): fling("rex", portals[0], BoardData.WORLD_DEFS[1].origin + Vector3(-2.0, 1.0, 1.0), 2.4, "spin")],
			[1.4, func(): fling("witch", portals[1], BoardData.WORLD_DEFS[2].origin + Vector3(0.0, 1.0, 2.0), 2.6, "twirl")],
			[2.4, func(): fling("rockfish", portals[2], BoardData.WORLD_DEFS[3].origin + Vector3(1.0, 1.0, 0.0), 2.8, "flip")],
			[2.6, func():
				p.recam({"to": {"pos": Vector3(30.0, 30.0, 44.0), "look": Vector3(46.0, 0.0, -2.0), "fov": 38.0},
					"move": 5.4, "ease": "inout"}, "glide")
				p.tilt_to(0.55, 0.12, 1.0, 3.0)],
		], "hold": 1.8, "min_len": 9.0})
	return S

## A toy is pulled into a spinning door over the board and shoots out across the sea to
## another island, shrinking into the distance (they "tumble into all the wrong worlds").
func fling(id: String, door: Node3D, land: Vector3, dur: float, kind: String) -> void:
	var a = p.actor(id)
	a.no_steps()
	a.p_tremble = 0.4
	a.pose_to({"p_arm_out": 1.0, "p_arm_f": 1.2, "p_arm_b": 1.2, "p_jaw": 0.7, "p_head": 0.3}, 0.2)
	var from: Vector3 = a.at
	var mid: Vector3 = door.global_position - Vector3(0, a.height() * 0.4, 0)
	# a bright trail so the toy reads as it streaks away over the sea
	var col: Color = door.get("col") if door.get("col") != null else Color(1.0, 0.9, 0.5)
	var trail := CPUParticles3D.new()
	trail.amount = 48
	trail.lifetime = 0.9
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.3
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 0.3
	trail.scale_amount_min = 0.6
	trail.scale_amount_max = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1)); sc.add_point(Vector2(1, 0))
	trail.scale_amount_curve = sc
	var qm := QuadMesh.new()
	qm.size = Vector2(0.35, 0.35)
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	tm.albedo_color = col
	tm.albedo_texture = _soft_dot_white()
	qm.material = tm
	trail.mesh = qm
	trail.position = Vector3(0, a.height() * 0.5, 0)
	a.add_child(trail)
	var tw: Tween = a.create_tween()
	tw.tween_method(func(k: float):
		var q: Vector3
		if k < 0.3:
			var u := k / 0.3
			q = from.lerp(mid, u)
			q.y += 0.8 * sin(u * PI)
		else:
			var u := (k - 0.3) / 0.7
			q = mid.lerp(land, u)
			q.y += 9.0 * sin(u * PI)
		a.at = q
		match kind:
			"spin":
				a.spin_z = k * TAU * 3.0
				a.yaw = k * TAU * 2.0
			"twirl":
				a.yaw = k * TAU * 6.0
			"flip":
				a.spin_z = -k * TAU * 3.5
		a.shrink = lerpf(1.0, 0.75, k), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		a.spin_z = 0.0
		trail.emitting = false
		p.sfx("land")
		var dt: Tween = door.create_tween()
		dt.tween_property(door, "open", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN))
	p.sfx("whooshBig")

func _soft_dot_white() -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2.0))
	return ImageTexture.create_from_image(img)
