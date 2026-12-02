## Chapter 1 arrival, "Under the Bed" (locked script scene ch1, six shots), in the Style A film
## look. Plays in place of the old ch1 story card (Arrival.play from board_game._story_card).
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##  0. (music only) WIDE crane down the moonlit bedroom under the chapter title; LOW ANGLE at the
##     dark gap: your toy peers in, Pip floats in first and bobs "come on", your toy gulps, follows.
##  1. Very dark. EXTREME CLOSE-UP: a pair of purple eyes snaps open. WIDE: more open all round,
##     your toy trembles, Pip flinches.                       PIP: Hello? Who's there?  (a giggle)
##  2. Pip gathers itself and flares, rising. LOW ANGLE on the gang caught in the light, leaning
##     back from it.        PIP (off): Shadow Twins! Gloomy copies!  They giggle, skitter
##     back; BACK WIDE, your toy gasps.
##  3. CLOSE on Pip, squinting. PIP: Remember our shadows getting sucked away?... Even you!  Pip turns
##     to your toy; REACTION, low and close: it looks at Pip, at the shadows, and gulps.
##  4. TWO-SHOT from the foot of the bed: Pip squashes, twirls, brightens; your toy turns to it.
##     PIP: But here's the good part...  LOW ANGLE: your toy's cheer.
##  5. Music out; the camera creeps toward the far corner. A growl: LOW ANGLE, a glossy-dark Remy
##     steps out of the shadow. BACK on the pair: Pip's double-take, your toy jumps back.
##     PIP: That's not Remy...  (playing as Remy: "Hey, that's your Shadow Twin, Remy! ...")
##     It growls again; your toy squares up.
##  6. CLOSE on the rug: a Star Shard glints. BACK under the bed, looking out past the nightstand:
##     Pip spots it, flicks a spark at it. PIP: Every Star Shard... Let's go!  Your toy
##     crouches and dashes out, Pip zooms after; music swells; fade.
##
## The acting is timed to each shot's start or to the END of its line (arrival_set.after_line,
## from the clip's length), never to a word inside a line, so the words can be rewritten and
## re-recorded (tools/cine_voice.py ch1) without re-staging.
##
## The kid is never in it. The world is the game's own Bedroom with the bed lifted on tall legs
## (cine/sets/bedroom_under.gd).
extends "res://cine/styles/arrival_set.gd"

const GROWL := "res://audio/moves/remy-growl.mp3"
const VILLAIN := preload("res://cine/shaders/shadow_villain.gdshader")
const GIGGLE := "res://audio/moves/giggle.mp3"
const EEP := "res://audio/moves/rexlet-eep.mp3"

# marks (world space). Under the bed: x -11.4..-7.2, z -9.9..-3.3, slats overhead at y ~1.9;
# the quilt hangs down the room side (x -7) to y 1.37.
var HERO_AT := Vector3(-7.95, 0, -5.75)
var PIP_AT := Vector3(-7.72, 0.66, -6.22)
var PIP1 := Vector3(-8.23, 0.65, -6.44)       # shot 1: a step ahead of your toy, peering in
var PIP2 := Vector3(-8.52, 0.75, -6.25)       # shot 2: floats up as it lights the place
var GANG := Vector3(-10.1, 0.25, -6.05)       # where the Rexlets huddle (look point)
var REX_AT := [Vector3(-9.95, 0, -6.35), Vector3(-10.35, 0, -5.7), Vector3(-9.8, 0, -7.25), Vector3(-10.55, 0, -6.85)]
var REMY_AT := Vector3(-10.62, 0, -8.92)      # the far corner, by the headboard
var SHARD_AT := Vector3(-3.3, 0.32, -1.5)     # on the rug, out in the moonlight

const SHOT1_END := Vector3(-6.25, 0.6, -6.8)     # just outside the hanging quilt, looking in
const SHOT1_LOOK := Vector3(-10.0, 0.38, -6.0)

var rexlets: Array = []
var remy               # the glossy-dark Remy (Shadow Twin)
var remy_eyes: Array = []   # its glowing eyes (on its head bone)
var hero_a
var shard              # Props.Shard on the rug

func _init() -> void:
	ARENA_ID = "bedroom"
	ARENA_SCRIPT = "res://cine/sets/bedroom_under.gd"

func dress() -> void:
	hero_a = add_hero(0.72)
	remy = shadow_toy("shadow_roo", "roo", 0.62)
	# Matt judges on sight: this is the one shot that has to say "that's NOT Remy". A near-black
	# glossy body with only a thin violet rim (a lit overlay, cine/shaders/shadow_villain.gdshader:
	# the board's unshaded look glows lavender all over on a rigged toy in Compatibility), and the
	# Rexlets' glowing eyes riding its head bone, over its own eyes.
	var rm := ShaderMaterial.new()
	rm.shader = VILLAIN
	for mi in remy.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_overlay == ShadowLook.material():
			(mi as MeshInstance3D).material_overlay = rm
	remy_eyes = glow_eyes_on_bone(remy, "head", [Vector3(0.93, 1.695, -0.11), Vector3(0.93, 1.695, 0.11)], 0.062)
	for i in REX_AT.size():
		var c = shadow_critter("rexlet", 0.42 + 0.03 * float(i % 2), Vector3(0, 0.765, 0.25), 0.088)   # over the figure's own eyes (board/minions.gd _rexlet)
		rexlets.append(c)
	shard = Props.Shard.new()
	p.world.add_child(shard)
	shard.trail.emitting = false
	shard.scale = Vector3.ONE * 1.15
	shard.visible = false

## Under the bed the moon can't reach: a dim, cool room light; `k` 0 is pitch dark (only eyes
## and Pip's little glow), 1 is the gloom once Pip has lit up. Out in the room, moonlight.
func under_light(k: float) -> void:
	var env: Environment = arena.env
	env.ambient_light_energy = lerpf(0.16, 0.26, k)
	arena.fill.light_energy = lerpf(0.08, 0.18, k)
	for c in arena.get_children():
		if c is DirectionalLight3D and c != arena.sun and c != arena.fill:
			# the fighters' rim lights: just a thread of rim in the dark
			c.light_energy = lerpf(0.35, 1.1, k)

func room_light() -> void:
	LOOK.moonlight(arena)
	for c in arena.get_children():
		if c is DirectionalLight3D and c != arena.sun and c != arena.fill:
			c.light_energy = 1.4

## everything off stage, before a shot shows its own
func clear_stage() -> void:
	kill_tweens()
	for a in [hero_a, remy]:
		a.visible = false
		a.p_tremble = 0.0
	for c in rexlets:
		c.visible = false
	pip.visible = false
	shard.visible = false
	pip.light.omni_range = 2.4

func gang_at(lit: float, eyes: float, back := 0.0) -> void:
	for i in rexlets.size():
		var c = rexlets[i]
		c.place(REX_AT[i] + Vector3(-back, 0, 0))
		c.face(PIP_AT)
		c.lit = lit
		c.eyes_on = eyes

func shots(_pl) -> Array:
	var S := []
	var pip_look_gang := GANG + Vector3(0, 0.1, 0)
	var cut_in := {"kind": "cut"}

	# 0. Music only. WIDE: the moonlit bedroom, the chapter title, the camera cranes down to the
	#    floor. LOW ANGLE at the dark gap under the bed: your toy stops at the edge and peers in;
	#    Pip floats in first and bobs "come on"; your toy gulps and follows into the dark.
	var walk1 := Vector3(-6.75, 0, -4.45)        # the edge of the bed (clear of the nightstand)
	var pip_hem := Vector3(-7.3, 0.62, -5.5)      # just inside, under the hanging quilt
	var s0 := {"n": 0, "in": {"kind": "dip", "dur": 0.4, "open": 1.6},
		"setup": func():
			clear_stage()
			room_light()
			put(hero_a, Vector3(-4.6, 0, -3.9), walk1)
			pip_at(Vector3(-4.3, 0.95, -4.2), walk1 + Vector3(0, 0.6, 0))
			shard.visible = false,
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.55},
		"cam": {"from": {"pos": Vector3(5.6, 6.2, 8.4), "look": Vector3(-4.5, 1.4, -5.6), "fov": 46.0},
			"via": {"pos": Vector3(-0.6, 3.2, 3.6)},
			"to": {"pos": Vector3(-4.9, 0.62, -3.3), "look": Vector3(-7.6, 0.55, -5.4), "fov": 42.0},
			"move": 4.8, "ease": "inout"},
		"ev": [
			[0.6, func():
				title_card(2.4)
				p.sfx_file(SPARKLE, 0.9, 0.4)],
			[2.2, func():
				hero_a.walk_to(walk1, 2.2)
				tw(pip).tween_property(pip, "at", Vector3(-7.05, 0.85, -4.55), 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)],
			[4.5, func():
				# your toy stops at the edge and peers into the dark
				hero_a.face(pip_hem)
				hero_a.pose_to({"p_lean": 0.28, "p_head": -0.18, "p_look": 0.2}, 0.35)
				tw(pip).tween_property(pip, "at", pip_hem, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)],
			[5.5, func():
				# Pip turns back and bobs: come on!
				pip_turn(hero_a.at + Vector3(0, 0.5, 0))
				var t: Tween = tw(pip)
				t.tween_interval(0.2)
				t.tween_callback(func(): pip.hop(0.12, 0.26))
				t.tween_interval(0.32)
				t.tween_callback(func(): pip.hop(0.12, 0.26))
				p.sfx_file("jump", 2.2, 0.18)],
			[6.3, func():
				hero_a.pose_to({"p_lean": 0.0, "p_look": 0.0}, 0.2)
				gulp(hero_a)],
			[7.1, func():
				hero_a.walk_to(HERO_AT, 1.6)
				tw(pip).tween_property(pip, "at", PIP1, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)],
		],
		"len": 8.2, "line": false}
	# from inside the dark, low, looking out at your toy in the moonlight (what the eyes see)
	cut(s0, 4.4, {"from": {"pos": Vector3(-8.9, 0.16, -5.6), "look": Vector3(-6.8, 0.45, -4.9), "fov": 50.0},
		"to": {"pos": Vector3(-8.84, 0.16, -5.57), "look": Vector3(-6.8, 0.45, -4.9), "fov": 48.0}, "move": 3.6, "ease": "inout"})
	S.append(s0)

	# 1. Under the bed, very dark. EXTREME CLOSE-UP in the black: one pair of purple eyes snaps
	#    open. WIDE: more pairs open all around; your toy trembles, Pip flinches. "Hello? Who's
	#    there?" ... and the dark answers with a giggle.
	var s1 := {"n": 1, "in": DIP,
		"setup": _dark_state,
		"cam": {"from": {"pos": Vector3(-9.2, 0.3, -6.4), "look": Vector3(-9.95, 0.27, -6.36), "fov": 40.0},
			"to": {"pos": Vector3(-9.26, 0.3, -6.4), "look": Vector3(-9.95, 0.27, -6.36), "fov": 37.0},
			"move": 1.5, "ease": "inout"},
		"ev": [
			[0.6, func(): _eyes_open(0)],
			[1.75, func(): _eyes_open(2)],
			[2.05, func(): _eyes_open(1)],
			[2.3, func():
				_eyes_open(3)
				hero_a.pose_to({"p_tremble": 0.3, "p_lean": -0.15}, 0.2)],
			[2.55, func(): pip_flinch(GANG)],
		],
		"line_at": 3.6, "hold": 1.6}
	cut(s1, 1.5, {"from": {"pos": Vector3(-5.95, 0.68, -7.05), "look": Vector3(-10.0, 0.4, -6.0), "fov": 44.0},
		"to": {"pos": SHOT1_END, "look": SHOT1_LOOK, "fov": 40.0}, "move": 1.4, "ease": "inout"})
	after_line(s1, 0.35, func():
		for c in rexlets:
			c.giggle(2)
		p.sfx_file(GIGGLE, 1.55, 0.3)
		pip_flinch(GANG))
	S.append(s1)

	# 2. Pip lights up (no cut: the camera holds where it was): it gathers itself and FLARES, rising.
	#    LOW ANGLE on the gang, caught in the light: they flinch... Pip (off) over them: "Shadow
	#    Twins! Gloomy copies!" Then they giggle and skitter back; BACK WIDE, your toy gasps.
	var s2 := {"n": 2, "in": {"kind": "glide"},
		"setup": func():
			# carries on from shot 1 (a tap there may have cut its eye-opens short)
			kill_tweens()
			for c in rexlets:
				c.eyes_on = 1.0
			pip.glow = 0.45
			pip.worry = 1.0,
		"cam": {"to": {"pos": SHOT1_END, "look": SHOT1_LOOK, "fov": 40.0}, "move": 0.0},
		"ev": [
			[0.15, func():
				pip.hop(-0.07, 0.28)   # gathers itself (a little dip) before it flares
				p.sfx_file("charge", 1.6, 0.25)],
			[0.45, func():
				var t: Tween = tw(pip)
				t.tween_property(pip, "glow", 1.5, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				t.tween_property(pip, "glow", 1.15, 0.6)
				tw(pip.light).tween_property(pip.light, "omni_range", 4.2, 0.5).set_trans(Tween.TRANS_SINE)
				tw(pip).tween_property(pip, "worry", 0.0, 0.4)
				tw(pip).tween_property(pip, "at", PIP2, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx_file(SPARKLE, 1.2, 0.5)
				p.flash(0.18, 0.5, Color(1.0, 0.85, 0.5))
				var tl: Tween = tw(arena)
				tl.tween_method(under_light, 0.0, 1.0, 0.6)
				for c in rexlets:
					tw(c).tween_property(c, "lit", 1.0, 0.5)],
			[1.35, func():
				# caught in the light: lean back from it, squinting
				for c in rexlets:
					var t: Tween = tw(c)
					t.tween_property(c, "lean", -0.35, 0.12).set_trans(Tween.TRANS_SINE)
					t.tween_property(c, "lean", -0.12, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx_file(EEP, 1.7, 0.25)],
		],
		"line_at": 2.3, "hold": hold_for(2, 2.2)}
	cut(s2, 1.1, {"from": {"pos": Vector3(-9.05, 0.2, -6.3), "look": Vector3(-10.2, 0.3, -6.4), "fov": 46.0},
		"to": {"pos": Vector3(-9.1, 0.2, -6.3), "look": Vector3(-10.2, 0.3, -6.4), "fov": 44.0}, "move": 0.5, "ease": "inout"})
	after_line(s2, 0.1, func():
		for c in rexlets:
			c.lean = 0.0
			c.giggle(3)
		p.sfx_file(GIGGLE, 1.45, 0.45))
	after_line(s2, 0.6, func():
		for i in rexlets.size():
			var c = rexlets[i]
			c.skitter(REX_AT[i] + Vector3(-0.55 - 0.1 * float(i), 0, 0), 0.6)
		p.sfx_file(EEP, 1.5, 0.35))
	cut_after_line(s2, 1.15, {"from": {"pos": Vector3(-7.7, 0.75, -3.6), "look": Vector3(-9.0, 0.42, -6.2), "fov": 50.0}, "move": 0.0})
	after_line(s2, 1.3, func():
		hero_a.face(GANG)
		hero_a.gasp(0.7)
		for c in rexlets:
			c.face(PIP2))
	S.append(s2)

	# 3. CLOSE on Pip, squinting at them. "Remember our shadows getting sucked away? Somebody's
	#    turning them into copies. Even you!" After the line Pip turns to your toy... REACTION, LOW and close: your toy
	#    looks at Pip, back at the shadows, and gulps.
	var s3 := {"n": 3, "in": cut_in,
		"setup": func():
			clear_stage()
			room_light()
			under_light(1.0)
			put(hero_a, HERO_AT, GANG)
			pip_at(PIP_AT, pip_look_gang, 0.7)   # dimmer this close, so its face reads
			pip.light.omni_range = 4.2
			gang_at(1.0, 1.0, 0.6)
			for c in rexlets:
				c.visible = true,
		"cam": {"from": {"pos": Vector3(-9.05, 0.73, -7.08), "look": PIP_AT + Vector3(0, 0.02, 0.0), "fov": 32.0},
			"to": {"pos": Vector3(-8.95, 0.72, -7.0), "look": PIP_AT + Vector3(0, 0.02, 0.0), "fov": 30.0},
			"move": 1.4, "ease": "inout"},
		"ev": [
			[0.35, func():
				tw(pip).tween_property(pip, "squint", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
				tw(pip).tween_property(pip, "at", PIP_AT + Vector3(-0.1, -0.03, 0.0), 0.6).set_trans(Tween.TRANS_SINE)],
		],
		"line_at": 2.0, "hold": hold_for(3, 2.3)}
	after_line(s3, 0.1, func():
		tw(pip).tween_property(pip, "squint", 0.0, 0.15)
		pip_turn(hero_a.at + Vector3(0, 0.5, 0))
		pip.hop(0.1, 0.26))
	cut_after_line(s3, 0.45, {"from": {"pos": Vector3(-9.14, 0.25, -5.92), "look": Vector3(-7.95, 0.5, -5.75), "fov": 36.0},
		"to": {"pos": Vector3(-9.08, 0.25, -5.9), "look": Vector3(-7.95, 0.5, -5.75), "fov": 34.0}, "move": 1.6, "ease": "inout"})
	after_line(s3, 0.6, func(): wind_turn(hero_a, PIP_AT, 0.35))
	after_line(s3, 1.2, func(): wind_turn(hero_a, GANG, 0.3))
	after_line(s3, 1.55, func(): gulp(hero_a))
	S.append(s3)

	# 4. TWO-SHOT from the foot of the bed: Pip brightens (a squash, a twirl, an overshoot) and
	#    your toy turns to it. "But here's the good part. Pop a shadow, and its real toy zooms
	#    home!" After the line: LOW ANGLE, your toy's hero moment, a cheer.
	var hero4 := Vector3(-8.21, 0, -5.91)
	var pip4 := Vector3(-7.41, 0.64, -5.8)
	var two := Vector3(-7.8, 0.42, -5.95)
	var s4 := {"n": 4, "in": cut_in,
		"setup": func():
			clear_stage()
			room_light()
			under_light(1.0)
			put(hero_a, hero4, GANG)
			hero_a.pose_to({"p_tremble": 0.12}, 0.1)
			pip_at(pip4, hero4 + Vector3(0, 0.5, 0), 1.0)
			pip.light.omni_range = 4.2
			pip.worry = 0.4,
		"cam": {"from": {"pos": Vector3(-8.0, 0.62, -3.4), "look": two, "fov": 36.0},
			"to": {"pos": Vector3(-8.05, 0.6, -3.6), "look": two, "fov": 34.0},
			"move": 1.6, "ease": "inout"},
		"ev": [
			[0.3, func():
				# react before speaking: a squash, then brighten, a happy twirl and a bounce
				tw(pip).tween_property(pip, "worry", 0.0, 0.3)
				pip.hop(-0.06, 0.2)
				var t: Tween = tw(pip)
				t.tween_interval(0.15)
				t.tween_property(pip, "glow", 1.5, 0.25).set_trans(Tween.TRANS_SINE)
				t.tween_property(pip, "glow", 1.15, 0.5)
				var ts: Tween = tw(pip)
				ts.tween_interval(0.15)
				ts.tween_property(pip, "spin", TAU * 1.08, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				ts.tween_property(pip, "spin", TAU, 0.2).set_trans(Tween.TRANS_SINE)
				ts.tween_callback(func(): pip.spin = 0.0)
				var th: Tween = tw(pip)
				th.tween_interval(0.15)
				th.tween_callback(func(): pip.hop(0.2, 0.4))
				p.sfx_file(SPARKLE, 1.5, 0.35)],
			[1.1, func():
				pip.face(hero4 + Vector3(0, 0.5, 0))
				hero_a.pose_to({"p_tremble": 0.0}, 0.2)
				wind_turn(hero_a, pip4, 0.35)],
		],
		"line_at": 2.4, "hold": hold_for(4, 1.9)}
	after_line(s4, 0.05, func():
		hero_a.pose_to({"p_squash": -0.12, "p_lean": -0.1}, 0.12, 0.05, 0.1))
	cut_after_line(s4, 0.2, {"from": {"pos": Vector3(-7.9, 0.12, -7.2), "look": Vector3(-8.0, 0.45, -5.9), "fov": 42.0},
		"to": {"pos": Vector3(-7.92, 0.11, -7.1), "look": Vector3(-8.0, 0.47, -5.9), "fov": 40.0}, "move": 1.6, "ease": "out"})
	after_line(s4, 0.3, func():
		hero_a.cheer(0.8)
		pip.hop(0.16, 0.3)
		p.sfx_file("jump", 1.4, 0.25))
	S.append(s4)

	# 5. The far corner. The music drops out; the camera creeps toward the dark. A growl: LOW
	#    ANGLE, a glossy-dark Remy steps out of the shadow. BACK on the pair: Pip's double-take,
	#    your toy jumps back. "That's not Remy. Remy never growls at me!" (playing as Remy: "Hey,
	#    that's your Shadow Twin, Remy! You never growl at me.") It growls again; your toy squares up.
	var pip5 := Vector3(-8.05, 0.7, -6.75)    # your toy and Pip either side of the corner in frame
	var hero5 := Vector3(-8.5, 0, -5.95)
	var ots5 := {"from": {"pos": Vector3(-7.0, 0.6, -5.15), "look": Vector3(-10.25, 0.35, -8.55), "fov": 34.0}, "move": 0.0}
	var s5 := {"n": 5, "in": cut_in,
		"setup": func():
			clear_stage()
			room_light()
			under_light(0.85)
			put(hero_a, hero5, pip5)
			pip_at(pip5, hero5 + Vector3(0, 0.5, 0), 0.85)
			pip.light.omni_range = 4.0
			put(remy, REMY_AT, PIP_AT)
			remy.pose_to({"p_lean": 0.25, "p_squash": 0.08, "p_head": -0.15}, 0.01),
		"music": {"stop": 0.6},
		"cam": {"from": {"pos": Vector3(-6.95, 0.66, -4.6), "look": Vector3(-10.1, 0.38, -8.4), "fov": 40.0},
			"to": ots5.from, "move": 2.6, "ease": "inout"},
		"ev": [
			[2.0, func():
				p.sfx_file(GROWL, 0.82, 0.8)
				remy.pose_to({"p_squash": -0.1, "p_lean": -0.1}, 0.15)],
			[2.25, func():
				# the menace beat (the roo has no jaw): head drops low, shoulders forward, a quick
				# lunge at the camera and a shudder, then it holds there, head down, staring
				remy.pose_to({"p_lean": 0.55, "p_head": -0.4, "p_jaw": 0.75, "p_squash": 0.1, "p_arm_f": 0.5, "p_arm_b": 0.4, "p_tremble": 0.45}, 0.16, 1.3, 0.5)
				remy.walk_to(REMY_AT + Vector3(0.32, 0, 0.3), 0.28, false)
				p.shake(0.12)],
			[3.45, func(): hero_a.turn_toward(REMY_AT, 0.25)],
		],
		"line_at": 5.0, "hold": hold_for(5, 2.0)}
	cut(s5, 1.9, {"from": {"pos": Vector3(-9.4, 0.12, -7.88), "look": Vector3(-10.45, 0.46, -8.78), "fov": 40.0},
		"to": {"pos": Vector3(-9.48, 0.12, -7.95), "look": Vector3(-10.45, 0.45, -8.78), "fov": 37.0}, "move": 1.4, "ease": "out"})
	cut(s5, 3.3, ots5)
	pip_doubletake(3.3, s5.ev, REMY_AT + Vector3(0, 0.35, 0), hero5 + Vector3(0, 0.5, 0))
	s5.ev.append([4.5, func(): startle(hero_a, REMY_AT, 0.7)])
	after_line(s5, 0.35, func():
		p.sfx_file(GROWL, 0.9, 0.45)
		remy.pose_to({"p_lean": 0.45, "p_head": -0.35, "p_jaw": 0.6, "p_tremble": 0.35}, 0.2, 0.7, 0.4))
	after_line(s5, 0.6, func():
		# your toy squares up between Pip and the shadow
		hero_a.pose_to({"p_lean": 0.25, "p_squash": -0.06, "p_arm_out": 0.5, "p_head": -0.08, "p_tremble": 0.0}, 0.18))
	S.append(s5)

	# 6. CLOSE on the rug: a Star Shard glints in the moonlight. BACK under the bed, looking out
	#    between the nightstand and the bed's foot: Pip spots it and flicks a spark at it. "Every
	#    Star Shard fills up the Forge Star. Pop the boss, and it lets go of the rest. Let's go!"
	#    Over the line Pip fires your toy up and it gets set. After the line your
	#    toy crouches and dashes out, Pip zooms after; the music swells; fade.
	var pip6 := Vector3(-8.27, 0.64, -4.23)
	var hero6 := Vector3(-7.58, 0, -4.9)
	var s6 := {"n": 6, "in": cut_in,
		"setup": func():
			clear_stage()
			room_light()
			under_light(1.0)
			put(hero_a, hero6, SHARD_AT)
			hero_a.p_lean = 0.0
			pip_at(pip6, hero6 + Vector3(0, 0.5, 0), 0.7)
			pip.light.omni_range = 3.6
			shard.visible = true
			shard.global_position = SHARD_AT
			shard.scale = Vector3.ONE * 1.15,
		"music": {"track": MUSIC, "fade": 2.0, "vol": 0.5, "at": 0.0},
		"cam": {"from": {"pos": Vector3(-1.62, 0.2, -0.28), "look": SHARD_AT + Vector3(0, 0.08, 0), "fov": 34.0},
			"to": {"pos": Vector3(-1.75, 0.2, -0.37), "look": SHARD_AT + Vector3(0, 0.08, 0), "fov": 32.0},
			"move": 1.4, "ease": "inout"},
		"ev": [
			[0.4, func(): _twinkle()],
			[1.85, func():
				pip_turn(SHARD_AT, 0.25)
				pip.hop(0.18, 0.32)
				p.sfx_file("jump", 2.0, 0.22)],
			[2.15, func(): wind_turn(hero_a, SHARD_AT, 0.3)],
		],
		"line_at": 3.6, "hold": 2.8, "tap_after": 2.0}
	cut(s6, 1.5, {"from": {"pos": Vector3(-9.7, 0.45, -5.8), "look": SHARD_AT + Vector3(0, 0.18, 0), "fov": 40.0},
		"to": {"pos": Vector3(-9.4, 0.45, -5.6), "look": SHARD_AT + Vector3(0, 0.18, 0), "fov": 36.0}, "move": 1.4, "ease": "inout"})
	# then a slow push in over the line (it runs about 6 s), so the frame never sits still
	s6.ev.append([3.0, func():
		p.recam({"to": {"pos": Vector3(-9.28, 0.43, -5.52), "look": SHARD_AT + Vector3(0, 0.3, 0), "fov": 34.5},
			"move": 6.5, "ease": "inout"}, "glide")])
	pip_point(2.45, s6.ev, SHARD_AT)
	s6.ev.append([2.9, func(): _twinkle()])
	# while Pip talks: it turns to your toy and bobs, all fired up, your toy looks back at it and
	# nods; then your toy turns to the shard and crouches, ready to go (only if the line is long
	# enough that this lands before the dash, which waits for the line's end)
	var ll6: float = line_len(6)
	if ll6 > 3.4:
		s6.ev.append([4.9, func():
			pip.face(hero6 + Vector3(0, 0.5, 0))
			# swoops down toward your toy (down, so it stays in this low frame)
			tw(pip).tween_property(pip, "at", pip6 + Vector3(0.12, -0.12, -0.12), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			hero_a.turn_toward(pip6, 0.3)])
		s6.ev.append([5.4, func():
			hero_a.pose_to({"p_head": -0.18, "p_squash": 0.05}, 0.12, 0.1, 0.25)])
	if ll6 > 4.6:
		s6.ev.append([3.6 + ll6 - 1.1, func():
			wind_turn(hero_a, SHARD_AT, 0.25)
			pip.face(SHARD_AT)])
		s6.ev.append([3.6 + ll6 - 0.6, func():
			hero_a.pose_to({"p_lean": 0.3, "p_squash": 0.12, "p_arm_out": 0.2, "p_tremble": 0.0}, 0.25)])
	after_line(s6, 0.15, func():
		# off they go, out from under the bed toward the shard
		dash(hero_a, hero6 + Vector3(1.38, 0, 1.0), 1.3)
		pip.hop(-0.06, 0.18)
		var t: Tween = tw(pip)
		t.tween_interval(0.15)
		t.tween_property(pip, "at", pip6 + Vector3(1.9, 0.07, 0.6), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		p.sfx_file("whoosh", 1.7, 0.3)
		p.music_level(0.85, 1.0))
	after_line(s6, 1.4, func():
		p.music_stop(1.8)
		p.fade_to(1.0, 1.4))
	S.append(s6)
	return S

## shot 1: under the bed in the dark, the Rexlets only eyes (still shut)
func _dark_state() -> void:
	clear_stage()
	room_light()
	under_light(0.0)
	put(hero_a, HERO_AT, GANG)
	hero_a.pose_to({"p_lean": -0.08, "p_tremble": 0.12}, 0.2)
	pip_at(PIP1, GANG + Vector3(0, 0.1, 0), 0.45)
	pip.worry = 0.5
	pip.light.omni_range = 2.2
	gang_at(0.0, 0.0)
	for c in rexlets:
		c.visible = true

## previews that start mid-way (TF_CINE_FROM / TF_CINE_ONLY): shot 2 glides on from shot 1, so
## it needs shot 1's dark room and camera; every other shot sets itself up
func jump_state(n: int) -> void:
	kill_tweens()
	if n == 2:
		_dark_state()
		for c in rexlets:
			c.eyes_on = 1.0
		p.cam_pos = SHOT1_END
		p.cam_look = SHOT1_LOOK
		p.cam_fov = 40.0

## a pair of purple eyes blinks open in the dark
func _eyes_open(i: int) -> void:
	if i >= rexlets.size():
		return
	var c = rexlets[i]
	c.eyes_on = 0.01
	tw(c).tween_property(c, "eyes_on", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.sfx_file("select", 2.2 + 0.15 * float(i), 0.12)

## the shard on the rug glints
func _twinkle() -> void:
	var t: Tween = tw(shard)
	t.tween_property(shard, "scale", Vector3.ONE * 1.5, 0.16).set_trans(Tween.TRANS_SINE)
	t.tween_property(shard, "scale", Vector3.ONE * 1.15, 0.4).set_trans(Tween.TRANS_SINE)
	tw(shard.gem).tween_property(shard.gem, "rotation:y", shard.gem.rotation.y + TAU, 0.8).set_trans(Tween.TRANS_SINE)
	p.sfx_file(SPARKLE, 1.9, 0.3)
