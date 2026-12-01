## Style A, "Storybook Cinema": letterboxed widescreen, moonlit room and a warm Forge
## Star, slow dolly and crane moves, dips to black between shots, a hand-held breath on
## the camera, music that drops to silence when the Hunter comes. Feel: Kingdom Hearts'
## held, dramatic beats and Zelda's quiet music-only establishing shots (feel only).
extends "res://cine/styles/bedroom_set.gd"

const DIP := {"kind": "dip", "dur": 1.0}

func style_light() -> void:
	var env: Environment = arena.env
	# moonlight instead of lamp-light: a cool key, a deep blue room, the star the warm light
	arena.sun.light_color = Color(0.55, 0.65, 1.0)
	arena.sun.light_energy = 0.75
	if arena.fill:
		arena.fill.light_energy = 0.35
		arena.fill.light_color = Color(0.4, 0.45, 0.9)
	env.ambient_light_color = Color(0.32, 0.34, 0.6)
	env.ambient_light_energy = 0.45
	env.tonemap_exposure = 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.08
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 0.95
	box.star.base_energy = 3.2
	box.star.bright = 1.0
	p.vignette(0.62)
	p.letterbox = 1.0
	p.handheld = 0.035
	p.sub_style = "cinema"
	p.voice_files = {1: "res://cine/voice/p01.mp3", 3: "res://cine/voice/p03.mp3", 4: "res://cine/voice/p04.mp3",
		8: "res://cine/voice/p08.mp3", 10: "res://cine/voice/p10.mp3"}

## Cinema subtitles: white, centred in the lower bar, the speaker's name small above.
func make_sub(_pl, root: Control, nm: String, text: String, who: String) -> void:
	var l := Glass.label(text, 46, Color(1, 1, 1, 0.96), 10)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.anchor_left = 0.12; l.anchor_right = 0.88; l.anchor_top = 1.0; l.anchor_bottom = 1.0
	l.offset_top = -128; l.offset_bottom = -14
	root.add_child(l)
	if nm != "":
		var n := Glass.label(nm, 28, Color("#D6B4FF") if who in ["hunter", "nightwing"] else Glass.GOLD, 8)
		n.anchor_left = 0.3; n.anchor_right = 0.7; n.anchor_top = 1.0; n.anchor_bottom = 1.0
		n.offset_top = -168; n.offset_bottom = -124
		root.add_child(n)

func shots(_pl) -> Array:
	var S := []
	var star_pos: Vector3 = box.star.global_position
	var door: Vector3 = DOOR_FLOOR + Vector3(0, 1.3, -0.3)

	# 1. Black. A music box starts. "When the lights go out, the toy box wakes up."
	S.append({"n": 1, "in": {"kind": "none"}, "setup": reset_all,
		"music": {"track": "res://cine/audio/musicbox.mp3", "fade": 2.5, "vol": 0.9},
		"cam": {"from": {"pos": Vector3(8.5, 6.0, 7.5), "look": Vector3(-0.5, 1.5, -6.0), "fov": 42.0}},
		"settle": 1.6, "hold": 1.2, "keep_black": true})

	# 2. Slow drift through the moonlit room to the toy box; warm light under the lid.
	S.append({"n": 2, "in": {"kind": "dip", "dur": 0.2, "open": 2.2},
		"cam": {"from": {"pos": Vector3(8.5, 6.0, 7.5), "look": Vector3(-0.5, 1.6, -6.0), "fov": 42.0},
			"to": {"pos": Vector3(3.2, 3.0, 1.6), "look": Vector3(-0.3, 1.5, -6.0), "fov": 40.0},
			"move": 5.4, "ease": "inout"},
		"len": 5.4})

	# 3. The lid creaks open, the camera glides in under it: the TwinForge and its star.
	S.append({"n": 3, "in": {"kind": "glide"},
		"cam": {"from": {"pos": Vector3(3.2, 3.0, 1.6), "look": Vector3(-0.3, 1.5, -6.0), "fov": 40.0},
			"to": {"pos": Vector3(0.5, 3.0, -2.3), "look": star_pos + Vector3(0.1, -0.95, 0), "fov": 40.0},
			"move": 3.4, "ease": "inout", "drift": Vector3(0.03, 0.0, 0.05)},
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
			[2.4, func(): p.sfx("powerUp")],
		]})

	# 4. Board night on the rug. Rex lobs the giant die, it bonks Rockfish; Crookhook
	#    pockets a coin; Remy chases his tail; everyone laughs.
	var ev4 := []
	die_throw(0.5, ev4)
	tail_chase(0.2, 3.6, ev4)
	coin_sneak(2.2, ev4)
	all_laugh(5.0, ev4)
	S.append({"n": 4, "in": DIP, "setup": party_state,
		"cam": {"from": {"pos": Vector3(-1.5, 7.2, 9.5), "look": MAT + Vector3(0, 0.4, -1.5), "fov": 40.0},
			"to": {"pos": Vector3(0.8, 3.2, 6.6), "look": MAT + Vector3(0, 0.9, -0.8), "fov": 38.0},
			"move": 2.6, "ease": "inout", "drift": Vector3(0.05, 0.0, 0.04)},
		"ev": ev4, "hold": 1.6})

	# 5. Over the toys' shoulders to the little door at the back of the box. The music
	#    stops; the door creaks open; a boot steps through.
	var ev5 := []
	ev5.append([0.6, func(): p.music_stop(1.4)])
	ev5.append([2.4, func():
		p.sfx_file("res://cine/audio/creak.mp3", 0.8, 1.0)
		var tw: Tween = box.create_tween()
		tw.tween_property(box, "door_open", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)])
	all_look_door(3.1, ev5)
	hunter_step(4.3, ev5)
	S.append({"n": 5, "in": DIP,
		"setup": func():
			for id in SPOTS:
				p.actor(id).face(MAT)
			p.actor("rockfish").p_dizzy = 0.0,
		"cam": {"from": {"pos": Vector3(0.9, 1.75, 2.9), "look": door + Vector3(-0.8, -0.2, 0), "fov": 34.0},
			"to": {"pos": Vector3(1.4, 1.95, 0.6), "look": door + Vector3(0, -0.1, 0), "fov": 30.0},
			"move": 6.6, "ease": "inout"},
		"ev": ev5, "len": 6.8})

	# 6. Low angle, slow tilt up the Galactic Hunter on the box's rim. He holds up a jar.
	var h = p.actor("payne")
	S.append({"n": 6, "in": DIP,
		"setup": func():
			h.place(RIM, -PI * 0.5 + 0.3)
			h.visible = true
			hold_jar(false)
			for id in SPOTS:
				p.actor(id).turn_toward(RIM, 0.01),
		"cam": {"from": {"pos": RIM + Vector3(0.9, -1.15, 3.2), "look": RIM + Vector3(0, 0.15, 0), "fov": 48.0},
			"to": {"pos": RIM + Vector3(0.7, -1.05, 3.0), "look": RIM + Vector3(0, 1.9, 0), "fov": 46.0},
			"move": 3.4, "ease": "inout"},
		"ev": [
			[0.3, func(): p.sfx_file("thunder", 0.6, 0.35)],
			[2.6, func():
				hold_jar(true)
				h.pose_to({"p_arm_f": 1.3, "p_lean": -0.1, "p_head": 0.1}, 0.5)
				p.sfx("charge")],
		], "hold": 1.8})

	# 7. Close on the jar: pop! Gloom pours out and boils into a storm under the lid. Lightning.
	S.append({"n": 7, "in": DIP,
		"setup": func():
			h.place(RIM, -PI * 0.5 + 0.3)
			hold_jar(true)
			h.p_arm_f = 1.3,
		"cam": {"from": {"pos": func(): return jar.global_position + Vector3(0.4, 0.15, 1.5), "look": jar, "lift": Vector3(0, 0.3, 0), "fov": 36.0},
			"to": {"pos": RIM + Vector3(1.2, 0.9, 5.2), "look": storm.global_position + Vector3(0, -1.2, 0), "fov": 44.0},
			"move": 3.2, "delay": 0.9, "ease": "inout"},
		"ev": [
			[0.6, func():
				jar.pop(p.world)
				p.sfx("pop")
				p.sfx("whooshBig")],
			[0.9, func():
				var tw: Tween = storm.create_tween()
				tw.tween_property(storm, "grow", 1.0, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				var te: Tween = arena.create_tween()
				te.tween_property(arena.sun, "light_energy", 0.35, 2.0)
				te.parallel().tween_property(arena.env, "ambient_light_energy", 0.3, 2.0)],
			[1.4, func(): p.music("czernobog", 0.4, 0.95)],
			[2.0, func(): bolt(box.global_position + Vector3(-3.0, 1.4, 1.0), 1.0)],
			[3.3, func(): bolt(box.global_position + Vector3(2.5, 1.2, 0.5), 0.8)],
		], "len": 5.6})

	# 8. Fast push on Remy: he leaps onto the rim in front of the Forge Star, arms out.
	var roo = p.actor("roo")
	S.append({"n": 8, "in": DIP,
		"setup": func():
			roo.place(Vector3(-1.4, 0, -2.3))
			roo.yaw = 0.4
			for id in SPOTS:
				if id != "roo":
					var a = p.actor(id)
					a.turn_toward(storm.global_position, 0.01)
					a.p_tremble = 0.3,
		"cam": {"from": {"pos": Vector3(-0.6, 1.3, 2.0), "look": "roo", "look_h": 0.5, "fov": 40.0},
			"to": {"pos": Vector3(-1.2, 1.9, -1.4), "look": star_pos + Vector3(0.1, -0.85, 0), "fov": 36.0},
			"move": 1.4, "ease": "out"},
		"ev": [
			[0.15, func():
				roo.hop(1.7, 0.75, Vector3(-1.5, 1.47, -4.12))
				p.sfx("jump")],
			[0.95, func():
				roo.turn_to(-0.5, 0.3)
				roo.pose_to({"p_arm_out": 1.0, "p_arm_f": 0.8, "p_arm_b": 0.8, "p_head": 0.2, "p_jaw": 0.5, "p_excite": 1.0}, 0.25)
				p.sfx("land")],
			[2.1, func(): bolt(box.global_position + Vector3(3.5, 2.0, 0.2), 0.6)],
		], "hold": 1.0})

	# 9. White flash. A held beat of silence. BOOM: the Forge Star cracks, shards fly.
	var targets := [Vector3(-12, 6, -6), Vector3(-8, 9, 2), Vector3(-3, 10, 8), Vector3(4, 10, 8), Vector3(9, 9, 1), Vector3(13, 6, -5), Vector3(6, 11, -9), Vector3(-6, 11, -9)]
	S.append({"n": 9, "in": {"kind": "white", "hold": 0.35, "open": 1.4},
		"setup": func():
			p.music_stop(0.05)
			roo.place(Vector3(-1.5, 1.47, -4.12), -0.5)
			roo.p_arm_out = 1.0,
		"cam": {"from": {"pos": star_pos + Vector3(1.7, 0.3, 2.6), "look": star_pos + Vector3(-0.2, -0.2, 0), "fov": 32.0},
			"to": {"pos": star_pos + Vector3(1.8, 0.6, 9.5), "look": star_pos + Vector3(0, 1.4, 0), "fov": 46.0},
			"move": 2.0, "delay": 2.1, "ease": "out"},
		"ev": [
			[0.0, func(): box.star.spin = 3.0],
			[2.0, func():
				box.star.crack(p.world, targets, p.cam)
				p.sfx("boom")
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.0, 0.9)
				p.shake(1.0)
				p.flash(0.6, 0.6, Color(1.0, 0.85, 0.5))
				roo.bonk(1.4)
				roo.hop(0.8, 0.6, Vector3(-2.2, 0.0, -2.4))
				var te: Tween = arena.create_tween()
				te.tween_property(arena.env, "ambient_light_energy", 0.22, 1.0)],
			[2.6, func(): p.music("czernobog", 1.5, 0.8, 9.0)],
		], "len": 5.8})

	# 10. Three shots under one line: Rex spins, Wanda twirls, Rockfish flips, each into a
	#     wrong world's door.
	var rex = p.actor("rex")
	var wanda = p.actor("witch")
	var fish = p.actor("rockfish")
	var d0: Vector3 = Vector3(-4.2, 2.9, 1.4)
	var d1: Vector3 = Vector3(0.6, 3.4, 2.2)
	var d2: Vector3 = Vector3(4.6, 2.8, 1.0)
	S.append({"n": 10, "in": DIP,
		"setup": func():
			portals[0].position = d0
			portals[1].position = d1
			portals[2].position = d2
			for po in portals:
				po.open = 0.0
			storm.grow = 1.0
			box.star.bright = 0.22,
		"cam": {"from": {"pos": Vector3(-1.4, 1.8, 6.0), "look": rex.at + Vector3(-0.6, 1.4, 0.6), "fov": 42.0},
			"to": {"pos": Vector3(-2.2, 2.4, 6.4), "look": d0 + Vector3(0.4, -0.6, 0), "fov": 40.0},
			"move": 2.2, "ease": "inout"},
		"settle": 0.6,
		"ev": [
			[0.05, func():
				var tw: Tween = portals[0].create_tween()
				tw.tween_property(portals[0], "open", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[0.3, func(): tumble("rex", portals[0], 1.7, "spin")],
			[2.3, func():
				p.recam({"from": {"pos": Vector3(1.6, 1.6, 4.6), "look": wanda.at + Vector3(0, 1.2, 0), "fov": 40.0},
					"to": {"pos": Vector3(1.4, 2.4, 6.6), "look": d1 + Vector3(0, -0.5, 0), "fov": 40.0},
					"move": 2.0, "ease": "inout"}, "dip", 0.4)],
			[2.5, func():
				var tw: Tween = portals[1].create_tween()
				tw.tween_property(portals[1], "open", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[2.7, func(): tumble("witch", portals[1], 1.6, "twirl")],
			[4.5, func():
				p.recam({"from": {"pos": Vector3(4.2, 1.2, 3.2), "look": fish.at + Vector3(0, 1.0, 0), "fov": 42.0},
					"to": {"pos": Vector3(3.0, 2.2, 6.4), "look": d2 + Vector3(0, -0.4, 0), "fov": 40.0},
					"move": 2.0, "ease": "inout"}, "dip", 0.4)],
			[4.7, func():
				var tw: Tween = portals[2].create_tween()
				tw.tween_property(portals[2], "open", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[4.9, func(): tumble("rockfish", portals[2], 1.6, "flip")],
		], "hold": 1.8, "min_len": 7.6})
	return S
