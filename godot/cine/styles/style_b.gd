## Style B, "Party Pop": the full bright frame, the bedroom's own warm lamp-light, star
## iris wipes between shots, bouncy takes on every toy, comic hit words (BONK! POP!),
## round speech bubbles, and the camera settling with a little overshoot. Feel: Mario
## Party's toy-like brightness and big readable reactions (feel only). Same locked shots
## and the same Nintendo cadence as the other styles; only the look and acting change.
extends "res://cine/styles/bedroom_set.gd"

const IRIS := {"kind": "iris", "dur": 1.1}

func style_light() -> void:
	var env: Environment = arena.env
	# keep the arena's warm lamps; lift the room so it reads bright and toy-like
	env.ambient_light_energy = float(env.ambient_light_energy) * 1.25
	env.tonemap_exposure = 1.08
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.28
	env.adjustment_contrast = 1.04
	env.adjustment_brightness = 1.03
	env.glow_intensity = 0.55
	box.star.base_energy = 2.6
	box.star.bright = 1.0
	p.vignette(0.22, Color(0.25, 0.08, 0.05))
	p.letterbox = 0.0
	p.handheld = 0.0
	p.sub_style = "bubble"
	p.voice_files = {1: "res://cine/voice/p01.mp3", 3: "res://cine/voice/p03.mp3", 4: "res://cine/voice/p04.mp3",
		8: "res://cine/voice/p08.mp3", 10: "res://cine/voice/p10.mp3"}

## Speech bubbles: a round glass panel low on screen that pops in with a bounce; the
## speaker's name sits on a coloured tag at its corner.
func make_sub(_pl, root: Control, nm: String, text: String, who: String) -> void:
	var bubble := PanelContainer.new()
	var sb := Glass.panel(Color(1.0, 0.98, 0.93, 0.95), 48, Glass.INK)
	sb.border_width_left = 7; sb.border_width_right = 7; sb.border_width_top = 7; sb.border_width_bottom = 7
	sb.content_margin_left = 44; sb.content_margin_right = 44; sb.content_margin_top = 22; sb.content_margin_bottom = 26
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, 10)
	bubble.add_theme_stylebox_override("panel", sb)
	bubble.anchor_left = 0.14; bubble.anchor_right = 0.86; bubble.anchor_top = 1.0; bubble.anchor_bottom = 1.0
	bubble.offset_top = -230; bubble.offset_bottom = -50
	bubble.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(bubble)
	var l := Glass.label(text, 44, Glass.INK, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.add_child(l)
	if nm != "":
		var tag := PanelContainer.new()
		var tb := Glass.panel(Color("#8A5AE8") if who in ["hunter", "nightwing"] else Color("#3CB25A"), 26, Glass.INK)
		tb.border_width_left = 5; tb.border_width_right = 5; tb.border_width_top = 5; tb.border_width_bottom = 5
		tb.content_margin_left = 24; tb.content_margin_right = 24; tb.content_margin_top = 4; tb.content_margin_bottom = 6
		tag.add_theme_stylebox_override("panel", tb)
		tag.add_child(Glass.label(nm, 30, Color.WHITE, 8))
		tag.anchor_left = 0.14; tag.anchor_top = 1.0; tag.anchor_bottom = 1.0
		tag.offset_left = 30; tag.offset_top = -270; tag.offset_bottom = -214
		root.add_child(tag)
		_pop(tag, 0.08)
	_pop(bubble, 0.0)

func _pop(c: Control, delay: float) -> void:
	c.scale = Vector2(0.6, 0.6)
	c.modulate.a = 0.0
	(func():
		c.pivot_offset = c.size * Vector2(0.5, 1.0)).call_deferred()
	var tw: Tween = c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "modulate:a", 1.0, 0.18)

## A comic hit word that pops on screen near a point in the world, wobbles, and fades.
func pow_word(text: String, at: Vector3, col: Color, size := 96, tilt := -0.12) -> void:
	var root: Control = p.title_root()
	var sp: Vector2 = p.cam.unproject_position(at)
	var vs: Vector2 = p.get_viewport().get_visible_rect().size
	sp = sp / vs * Vector2(p.W, p.H)
	var l := Glass.label(text, size, col, 22)
	l.size = Vector2(600, 200)
	l.position = sp - l.size * 0.5
	l.pivot_offset = l.size * 0.5
	l.rotation = tilt
	l.scale = Vector2(0.2, 0.2)
	root.add_child(l)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.18)
	tw.parallel().tween_property(l, "rotation", tilt * 0.4, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.55)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(l, "position:y", l.position.y - 40.0, 0.3)
	tw.tween_callback(l.queue_free)

## A short FOV punch on the camera for a reaction beat.
func punch(amount := 4.0) -> void:
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "fov_add", -amount, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "fov_add", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Everyone's big take: a hop, a squash, arms up.
func take(id: String, h := 0.4) -> void:
	var a = p.actor(id)
	a.hop(h, 0.42)
	a.pose_to({"p_arm_out": 1.0, "p_arm_f": 1.2, "p_arm_b": 1.2, "p_jaw": 0.8, "p_head": 0.25, "p_squash": 0.12}, 0.12, 0.9, 0.4)

func shots(_pl) -> Array:
	var S := []
	var star_pos: Vector3 = box.star.global_position
	var door: Vector3 = DOOR_FLOOR + Vector3(0, 1.3, -0.3)

	# 1. Black. A music box starts. The line shows in a bubble on black.
	S.append({"n": 1, "in": {"kind": "none"}, "setup": reset_all,
		"music": {"track": "res://cine/audio/musicbox.mp3", "fade": 1.5, "vol": 0.9},
		"cam": {"from": {"pos": Vector3(0.0, 2.6, 9.0), "look": Vector3(0, 1.4, -6.0), "fov": 44.0}},
		"settle": 1.2, "hold": 1.0})

	# 2. A smooth swing across the lamp-lit room to the toy box, warm glow under the lid.
	S.append({"n": 2, "in": {"kind": "dip", "dur": 0.2, "open": 1.4},
		"setup": func():
			box.star.bright = 1.0,
		"cam": {"from": {"pos": Vector3(-7.5, 4.8, 6.5), "look": Vector3(-1.5, 1.2, -5.0), "fov": 46.0},
			"to": {"pos": Vector3(0.0, 2.6, 3.4), "look": Vector3(0, 1.3, -6.0), "fov": 42.0},
			"move": 3.6, "ease": "inout"},
		"ev": [[0.8, func(): p.sfx("star", 1.5)]],
		"len": 4.2})

	# 3. The lid flips open with a bounce; the TwinForge sparkles; the camera hops in close.
	S.append({"n": 3, "in": {"kind": "glide"},
		"cam": {"from": {"pos": Vector3(0.0, 2.6, 3.4), "look": Vector3(0, 1.3, -6.0), "fov": 42.0},
			"to": {"pos": Vector3(-0.6, 2.9, -2.5), "look": star_pos + Vector3(0, -0.6, 0), "fov": 40.0},
			"move": 2.4, "delay": 1.0, "ease": "back"},
		"ev": [
			[0.2, func():
				p.sfx_file("res://cine/audio/creak.mp3", 1.25, 0.6)
				var tw: Tween = box.create_tween()
				tw.tween_property(box, "lid_open", 1.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				box.star.bright = 0.6],
			[0.7, func():
				box.crack.visible = false
				box.crack_light.visible = false
				var tb: Tween = box.create_tween()
				tb.tween_property(box.star, "bright", 1.5, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tb.tween_property(box.star, "bright", 1.0, 0.8)
				p.sfx("powerUp")],
			[2.6, func(): p.sfx("star")],
		]})

	# 4. Board night, front and centre like a party board: the die bonks Rockfish (BONK!),
	#    Crookhook pockets a coin, Remy spins, everyone falls about laughing.
	var ev4 := []
	die_throw(0.5, ev4)
	ev4.append([1.2, func():
		pow_word("BONK!", p.actor("rockfish").global_position + Vector3(0, 1.9, 0), Color("#FFC914"))
		punch(3.0)])
	tail_chase(0.2, 3.6, ev4)
	coin_sneak(2.2, ev4)
	ev4.append([3.95, func():
		pow_word("YOINK!", p.actor("crookhook").global_position + Vector3(0, 1.7, 0), Color("#7FE0FF"), 72, 0.12)])
	all_laugh(5.0, ev4)
	ev4.append([5.0, func():
		for id in SPOTS:
			var a = p.actor(id)
			a.hop(0.25, 0.35)
		p.sfx("jump")])
	S.append({"n": 4, "in": IRIS, "setup": party_state,
		"music": {"track": "board", "fade": 1.2, "vol": 0.7},
		"cam": {"from": {"pos": Vector3(0.0, 8.5, 6.5), "look": MAT + Vector3(0, 0.3, -0.6), "fov": 44.0},
			"to": {"pos": Vector3(0.0, 4.6, 6.8), "look": MAT + Vector3(0, 0.7, -0.6), "fov": 42.0},
			"move": 2.2, "ease": "back"},
		"ev": ev4, "hold": 1.6})

	# 5. The toys turn to the little door: the party music scratches off, the door creaks,
	#    everyone jumps, and a big boot thumps down.
	var ev5 := []
	ev5.append([0.8, func():
		p.music_stop(0.25)
		p.sfx_file("fall", 1.6, 0.5)])
	ev5.append([2.2, func():
		p.sfx_file("res://cine/audio/creak.mp3", 0.9, 1.0)
		var tw: Tween = box.create_tween()
		tw.tween_property(box, "door_open", 1.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)])
	ev5.append([3.0, func():
		for id in SPOTS:
			var a = p.actor(id)
			a.turn_toward(DOOR_FLOOR, 0.3)
			take(id, 0.35)
		p.sfx("ooh")
		punch(3.5)])
	hunter_step(4.2, ev5)
	ev5.append([4.95, func():
		pow_word("THUD!", DOOR_FLOOR + Vector3(0, 0.6, 1.0), Color("#FF8A3C"), 84, 0.1)])
	S.append({"n": 5, "in": IRIS,
		"setup": func():
			for id in SPOTS:
				p.actor(id).face(MAT)
			p.actor("rockfish").p_dizzy = 0.0,
		"cam": {"from": {"pos": Vector3(0.0, 2.4, 4.4), "look": MAT + Vector3(0, 0.8, -1.5), "fov": 44.0},
			"to": {"pos": Vector3(1.0, 2.3, 1.2), "look": door + Vector3(0, -0.2, 0), "fov": 36.0},
			"move": 2.2, "delay": 0.6, "ease": "inout"},
		"ev": ev5, "len": 6.6})

	# 6. Low angle on the Galactic Hunter, framed big and bold. Up comes the jar.
	var h = p.actor("payne")
	S.append({"n": 6, "in": IRIS,
		"setup": func():
			h.place(RIM, -PI * 0.5)
			h.visible = true
			hold_jar(false)
			for id in SPOTS:
				p.actor(id).turn_toward(RIM, 0.01),
		"cam": {"from": {"pos": RIM + Vector3(0.0, -0.6, 4.2), "look": RIM + Vector3(0, 1.0, 0), "fov": 44.0},
			"to": {"pos": RIM + Vector3(0.0, -0.9, 3.4), "look": RIM + Vector3(0, 1.5, 0), "fov": 44.0},
			"move": 2.0, "ease": "back"},
		"ev": [
			[0.3, func(): p.sfx("bigHit", 0.6)],
			[2.2, func():
				hold_jar(true)
				h.pose_to({"p_arm_f": 1.3, "p_lean": -0.15, "p_head": 0.15, "p_squash": 0.08}, 0.3)
				p.sfx("charge")
				punch(2.5)],
		], "hold": 1.5})

	# 7. POP! The cork flies, the gloom boils up into a cartoon storm cloud, zap zap.
	S.append({"n": 7, "in": IRIS,
		"setup": func():
			h.place(RIM, -PI * 0.5)
			hold_jar(true)
			h.p_arm_f = 1.3,
		"cam": {"from": {"pos": func(): return jar.global_position + Vector3(0.0, 0.2, 1.8), "look": jar, "lift": Vector3(0, 0.25, 0), "fov": 40.0},
			"to": {"pos": RIM + Vector3(0.0, 1.0, 6.2), "look": storm.global_position + Vector3(0, -1.4, 0), "fov": 48.0},
			"move": 2.4, "delay": 1.0, "ease": "inout"},
		"ev": [
			[0.6, func():
				jar.pop(p.world)
				p.sfx("pop")
				pow_word("POP!", jar.global_position + Vector3(0, 0.5, 0), Color("#C77DFF"), 100)
				punch(4.0)],
			[0.9, func():
				var tw: Tween = storm.create_tween()
				tw.tween_property(storm, "grow", 1.0, 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				var te: Tween = arena.create_tween()
				te.tween_property(arena.sun, "light_energy", float(arena.sun.light_energy) * 0.55, 1.6)
				p.sfx("whooshBig")],
			[1.4, func(): p.music("czernobog", 0.6, 0.85)],
			[2.2, func(): bolt(box.global_position + Vector3(-3.0, 1.4, 1.0), 0.9)],
			[3.4, func(): bolt(box.global_position + Vector3(2.5, 1.2, 0.5), 0.7)],
		], "len": 5.4})

	# 8. Remy springs up in front of the star, arms wide: the hero pose.
	var roo = p.actor("roo")
	S.append({"n": 8, "in": IRIS,
		"setup": func():
			roo.place(Vector3(-1.4, 0, -2.3))
			roo.yaw = -PI * 0.5
			for id in SPOTS:
				if id != "roo":
					var a = p.actor(id)
					a.turn_toward(storm.global_position, 0.01)
					a.p_tremble = 0.35,
		"cam": {"from": {"pos": Vector3(-1.4, 1.0, 1.6), "look": "roo", "look_h": 0.6, "fov": 42.0},
			"to": {"pos": Vector3(-1.5, 2.1, -0.9), "look": star_pos + Vector3(0, -0.9, 0), "fov": 40.0},
			"move": 1.2, "ease": "back"},
		"ev": [
			[0.15, func():
				roo.hop(1.8, 0.7, Vector3(-1.5, 1.47, -4.12))
				p.sfx("jump")],
			[0.9, func():
				roo.turn_to(-PI * 0.5, 0.2)
				roo.pose_to({"p_arm_out": 1.0, "p_arm_f": 1.0, "p_arm_b": 1.0, "p_head": 0.25, "p_jaw": 0.6, "p_excite": 1.0, "p_squash": 0.1}, 0.18)
				p.sfx("ready")
				punch(3.0)],
			[2.0, func(): bolt(box.global_position + Vector3(3.5, 2.0, 0.2), 0.5)],
		], "hold": 1.0})

	# 9. White flash, a held beat of silence, then BOOM: the star bursts into fireworks.
	var targets := [Vector3(-12, 6, -6), Vector3(-8, 9, 2), Vector3(-3, 10, 8), Vector3(4, 10, 8), Vector3(9, 9, 1), Vector3(13, 6, -5), Vector3(6, 11, -9), Vector3(-6, 11, -9)]
	S.append({"n": 9, "in": {"kind": "white", "hold": 0.35, "open": 1.4},
		"setup": func():
			p.music_stop(0.05)
			roo.place(Vector3(-1.5, 1.47, -4.12), -PI * 0.5)
			roo.p_arm_out = 1.0,
		"cam": {"from": {"pos": star_pos + Vector3(1.9, 0.5, 2.7), "look": star_pos + Vector3(-0.2, -0.2, 0), "fov": 34.0},
			"to": {"pos": star_pos + Vector3(0.0, 0.8, 10.0), "look": star_pos + Vector3(0, 1.6, 0), "fov": 50.0},
			"move": 1.6, "delay": 2.1, "ease": "back"},
		"ev": [
			[0.0, func(): box.star.spin = 3.0],
			[2.0, func():
				box.star.crack(p.world, targets, p.cam)
				p.sfx("boom")
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.1, 1.0)
				p.shake(1.1)
				p.flash(0.7, 0.5, Color(1.0, 0.9, 0.55))
				pow_word("BOOM!", star_pos + Vector3(0, 1.2, 0), Color("#FFC914"), 150, -0.08)
				roo.bonk(1.4)
				roo.hop(0.9, 0.6, Vector3(-2.2, 0.0, -2.4))],
			[2.7, func(): p.music("czernobog", 1.0, 0.8, 9.0)],
		], "len": 5.8})

	# 10. Three quick shots, each opened with a star iris: Rex spins, Wanda twirls,
	#     Rockfish flips, each into a wrong world's door with a WHOOSH.
	var rex = p.actor("rex")
	var wanda = p.actor("witch")
	var fish = p.actor("rockfish")
	var d0: Vector3 = Vector3(-4.2, 2.9, 1.4)
	var d1: Vector3 = Vector3(0.6, 3.4, 2.2)
	var d2: Vector3 = Vector3(4.6, 2.8, 1.0)
	S.append({"n": 10, "in": IRIS,
		"setup": func():
			portals[0].position = d0
			portals[1].position = d1
			portals[2].position = d2
			for po in portals:
				po.open = 0.0
			storm.grow = 1.0
			box.star.bright = 0.3,
		"cam": {"from": {"pos": Vector3(-2.7, 1.8, 6.4), "look": rex.at + Vector3(0, 1.3, 0.8), "fov": 44.0},
			"to": {"pos": Vector3(-3.4, 2.4, 7.0), "look": d0 + Vector3(0.2, -0.7, 0), "fov": 44.0},
			"move": 2.0, "ease": "inout"},
		"settle": 0.6,
		"ev": [
			[0.05, func():
				var tw: Tween = portals[0].create_tween()
				tw.tween_property(portals[0], "open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[0.3, func(): tumble("rex", portals[0], 1.6, "spin")],
			[1.0, func(): pow_word("WHOOSH!", d0 + Vector3(0.5, 0.8, 0), Color("#7CFF9B"), 72, -0.15)],
			[2.3, func():
				p.recam({"from": {"pos": Vector3(0.4, 1.4, 5.4), "look": wanda.at + Vector3(0, 1.2, 0), "fov": 44.0},
					"to": {"pos": Vector3(0.6, 2.4, 7.2), "look": d1 + Vector3(0, -0.6, 0), "fov": 44.0},
					"move": 1.8, "ease": "inout"}, "iris", 0.5)],
			[2.5, func():
				var tw: Tween = portals[1].create_tween()
				tw.tween_property(portals[1], "open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[2.7, func(): tumble("witch", portals[1], 1.5, "twirl")],
			[4.5, func():
				p.recam({"from": {"pos": Vector3(4.0, 1.3, 4.2), "look": fish.at + Vector3(0, 1.0, 0), "fov": 44.0},
					"to": {"pos": Vector3(4.4, 2.2, 6.8), "look": d2 + Vector3(0, -0.5, 0), "fov": 44.0},
					"move": 1.8, "ease": "inout"}, "iris", 0.5)],
			[4.7, func():
				var tw: Tween = portals[2].create_tween()
				tw.tween_property(portals[2], "open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[4.9, func(): tumble("rockfish", portals[2], 1.5, "flip")],
		], "hold": 1.8, "min_len": 7.6})
	return S
