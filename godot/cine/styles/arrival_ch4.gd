## Chapter 4 arrival, "The Bog Shack" (locked script scene ch4, three shots), in the Style A film
## look. Plays in place of the ch4 story card (Arrival.play from board_game._story_card).
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##  1. (music only) LOW over the misty water at night under the chapter title: fireflies, a frog
##     on a lily pad puffs its throat and croaks. The camera cranes up and back: across the water
##     a shack on stilts glows GREEN.
##  2. FRONT THREE-QUARTER on your toy with Pip on its shoulder, Remy beside it on the boardwalk.
##     Pip turns to your toy, bounces.  PIP: This is Wanda's shack. Maybe she left us a clue.
##     (playing as Wanda: "This is your shack! Maybe there's a clue inside.")  Your toy nods;
##     OVER THE SHOULDER toward the shack; Remy sniffs; they take a step closer.
##  3. Music out. TELEPHOTO on the green window: a glossy-dark Wanda slides into it, reaches out
##     and SLAMS the shutters (a thud, a shake, dust). LOW on Remy: it growls; your toy jumps.
##     TWO-SHOT: Pip's double-take.  PIP: That's not Wanda!  (playing as Wanda: "Hey, that's your
##     Shadow Twin, Wanda!")  A muffled cackle behind the shutters, green light pulsing through
##     the cracks; WIDE from behind the team; in the quiet, a frog croaks; fade.
##
## The acting is timed to each shot's start or to the END of its line (arrival_set.after_line),
## never to a word inside a line, so the words can be rewritten and re-recorded
## (tools/cine_voice.py ch4) without re-staging.
##
## Playing as Remy, your toy IS Remy (no second Remy): it does the growl. The world is the game's
## own Bog Shack at night with the shack lit green inside (cine/sets/bog_shack_film.gd).
extends "res://cine/styles/arrival_set.gd"

const VILLAIN := preload("res://cine/shaders/shadow_villain.gdshader")
const GROWL := "res://audio/moves/remy-growl.mp3"
const SNIFF := "res://audio/moves/sniff.mp3"
const CROAK := "res://audio/moves/frog-croak.mp3"
const RIBBIT := "res://audio/moves/ribbit.mp3"
const CACKLE := "res://audio/moves/wanda-cackle.mp3"
const THUD := "res://audio/moves/barrel-clonk.mp3"
const CREAK := "res://cine/audio/creak.mp3"
const GREEN := Color(0.42, 1.0, 0.3)

# marks (world space). The boardwalk's last run goes from (6.0, -4.9) to the shack's porch steps;
# its deck is about y 0.15. The shack's window (the set's WIN_C) is at about (5.2, 2.3, -9.44).
const WIN := Vector3(5.2, 2.3, -9.44)
const SHACK_LOOK := Vector3(5.45, 1.95, -9.6)
const HERO_AT := Vector3(6.15, 0.17, -5.62)
const REMY_AT := Vector3(5.853, 0.17, -5.237)   # a half step back, on your toy's left
const STEP := Vector3(-0.0482, 0.0, -0.1942)    # one step toward the shack (0.2 along F)
# F: your toy's facing (toward the window, flat); RIGHT: its right side (Pip's shoulder)
const F := Vector3(-0.241, 0.0, -0.971)
const RIGHT := Vector3(0.971, 0.0, -0.241)
const PIP_AT := Vector3(6.364, 0.79, -5.673)    # HERO_AT + RIGHT * 0.22, at shoulder height
const TWO := Vector3(6.26, 0.78, -5.65)         # between your toy's face and Pip
const WANDA_OFF := Vector3(4.45, 1.7, -10.18)   # inside the shack, hidden behind the wall
const WANDA_IN := Vector3(5.2, 1.7, -10.18)     # on the little table under the window
const FROG_LOOK := Vector3(2.85, -0.15, -7.95)  # the frog on its lily pad (the set's FROG_AT)

var hero_a
var remy_a                 # Remy (your toy itself when playing as Remy)
var witch_s                # the glossy-dark Wanda (Shadow Twin)
var witch_eyes: Array = []
var spill: OmniLight3D     # the shack's green light reaching the boardwalk

func _init() -> void:
	ARENA_ID = "bog-shack"
	ARENA_SCRIPT = "res://cine/sets/bog_shack_film.gd"

func dress() -> void:
	hero_a = add_hero(0.72)
	remy_a = hero_a if hero == "roo" else add_toy("remy", "roo", 0.62)
	witch_s = shadow_toy("shadow_witch", "witch", 0.8)
	_villain(witch_s)
	# glowing eyes over her own (wanda-wickwhistle: the head is the big round part, y 1.05..1.4
	# in model units, its front at x ~0.28; the hat starts at the brim, y 1.4)
	witch_eyes = glow_eyes_on_bone(witch_s, "head", [Vector3(0.285, 1.24, -0.085), Vector3(0.285, 1.24, 0.085)], 0.045)

## The board's Shadow Twin look glows lavender all over on a rigged toy in Compatibility; a villain
## gets the near-black glossy body with a thin violet rim (as shadow Remy in the ch1 film).
func _villain(a) -> void:
	var rm := ShaderMaterial.new()
	rm.shader = VILLAIN
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_overlay == ShadowLook.material():
			(mi as MeshInstance3D).material_overlay = rm

func style_light() -> void:
	spill = OmniLight3D.new()
	spill.light_color = GREEN
	spill.light_energy = 0.0
	spill.omni_range = 4.5
	spill.omni_attenuation = 1.4
	spill.position = Vector3(5.6, 1.6, -7.6)
	p.world.add_child(spill)

## everything off stage, the shack open and lit, before a shot shows its own
func clear_stage() -> void:
	kill_tweens()
	for a in [hero_a, remy_a, witch_s]:
		a.visible = false
		a.p_tremble = 0.0
	pip.visible = false
	arena.set_shutters(0.0)
	arena.room(1.0)
	spill.light_energy = 0.0

## the team on the boardwalk (`at` = your toy's mark), facing the shack, Pip on its shoulder
func team_at(step: Vector3) -> void:
	put(hero_a, HERO_AT + step, WIN)
	if remy_a != hero_a:
		put(remy_a, REMY_AT + step, WIN)
	pip_at(PIP_AT + step, WIN, 0.85)
	pip.float_amt = 0.35    # riding a shoulder: only a little bob
	pip.light.omni_range = 2.6
	spill.light_energy = 0.55

## a camera low and close in front of `a`, a little to its left, looking up at its face
func low_on(at: Vector3) -> Dictionary:
	var pos: Vector3 = at + F * 0.85 - RIGHT * 0.32 + Vector3(0, 0.25, 0)
	var look: Vector3 = at + Vector3(0, 0.45, 0)
	return {"from": {"pos": pos, "look": look, "fov": 40.0},
		"to": {"pos": pos.lerp(look, 0.06) + Vector3(0, -0.01, 0), "look": look, "fov": 38.0}, "move": 0.9, "ease": "out"}

func shots(_pl) -> Array:
	var S := []
	var cut_in := {"kind": "cut"}

	# 1. Music only. LOW over the misty water at night: fireflies, the frog on its lily pad croaks
	#    (twice, its throat puffing). The camera cranes up and back over the water: across it, the
	#    shack on stilts glows green. The chapter title over it.
	var s1 := {"n": 1, "in": {"kind": "dip", "dur": 0.4, "open": 1.6},
		"setup": func():
			clear_stage(),
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.5},
		"cam": {"from": {"pos": Vector3(2.05, 0.06, -6.95), "look": FROG_LOOK + Vector3(0, 0.1, 0), "fov": 40.0},
			"via": {"pos": Vector3(1.75, 0.55, -6.45), "look": Vector3(3.6, 0.6, -8.6)},
			"to": {"pos": Vector3(1.3, 1.5, -5.5), "look": Vector3(5.6, 2.0, -10.3), "fov": 42.0},
			"move": 4.6, "ease": "inout"},
		"ev": [
			[0.7, func():
				title_card(2.0)
				p.sfx_file(SPARKLE, 0.9, 0.35)],
			[1.0, func():
				arena.croak(tw(arena.frog_sac))
				p.sfx_file(CROAK, 1.0, 0.55)],
			[2.3, func():
				arena.croak(tw(arena.frog_sac))
				p.sfx_file(RIBBIT, 0.9, 0.45)],
		],
		"len": 5.4, "line": false}
	S.append(s1)

	# 2. FRONT THREE-QUARTER on your toy with Pip on its shoulder (Remy beside it). Your toy peers
	#    at the shack; Pip turns to it and bounces. "This is Wanda's shack. Maybe she left us a
	#    clue." After the line: your toy nods, OVER THE SHOULDER toward the shack, Remy sniffs the
	#    air, and they take a step closer.
	var hero_face := HERO_AT + Vector3(0, 0.6, 0) + F * 0.05
	var s2 := {"n": 2, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at(Vector3.ZERO),
		"cam": {"from": {"pos": Vector3(6.33, 0.74, -7.05), "look": TWO, "fov": 36.0},
			"to": {"pos": Vector3(6.30, 0.73, -6.95), "look": TWO, "fov": 34.0},
			"move": 1.2, "ease": "out"},
		"ev": [
			[0.2, func():
				hero_a.pose_to({"p_lean": 0.15, "p_head": -0.05}, 0.35)],
			[0.75, func(): pip_turn(hero_face)],
		],
		"line_at": 1.8, "hold": hold_for(2, 1.5)}
	pip_bounce(1.1, s2.ev, 0.1)
	after_line(s2, 0.1, func():
		# a nod (head down and back up), and Pip looks back at the shack
		hero_a.pose_to({"p_head": -0.22, "p_lean": 0.05}, 0.12, 0.1, 0.25)
		pip_turn(WIN, 0.3))
	if remy_a != hero_a:
		after_line(s2, 0.2, func():
			p.sfx_file(SNIFF, 1.0, 0.5)
			remy_a.pose_to({"p_head": -0.2, "p_lean": 0.25}, 0.2, 0.5, 0.3))
	cut_after_line(s2, 0.35, {"from": {"pos": Vector3(6.875, 0.95, -4.357), "look": SHACK_LOOK, "fov": 34.0},
		"to": {"pos": Vector3(6.82, 0.93, -4.5), "look": SHACK_LOOK, "fov": 32.0}, "move": 1.6, "ease": "inout"})
	after_line(s2, 0.6, func():
		# a careful step closer, all together
		hero_a.walk_to(HERO_AT + STEP, 0.55, false)
		if remy_a != hero_a:
			remy_a.walk_to(REMY_AT + STEP, 0.55, false)
		tw(pip).tween_property(pip, "at", PIP_AT + STEP, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	S.append(s2)

	# 3. The music drops out. TELEPHOTO on the green window: a glossy-dark Wanda slides into it,
	#    reaches out and SLAMS the shutters (a thud, a shake, a puff of dust). LOW on Remy: it
	#    growls; your toy jumps back. TWO-SHOT: Pip's double-take. "That's not Wanda!" A muffled
	#    cackle behind the shutters, green light pulsing through the cracks; WIDE from behind the
	#    team; your toy squares up; in the quiet a frog croaks; fade.
	var two3 := TWO + STEP
	var hero3_face := HERO_AT + STEP + Vector3(0, 0.6, 0)
	var s3 := {"n": 3, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at(STEP)
			pip.worry = 0.2
			put(witch_s, WANDA_OFF, Vector3(6.0, 1.7, -5.6))
			witch_s.pose_to({"p_lean": 0.0, "p_arm_f": 0.0, "p_arm_out": 0.0}, 0.01),
		"music": {"stop": 1.5},
		"cam": {"from": {"pos": Vector3(5.55, 1.3, -6.15), "look": WIN + Vector3(0, -0.06, 0), "fov": 22.0},
			"to": {"pos": Vector3(5.52, 1.31, -6.3), "look": WIN + Vector3(0, -0.06, 0), "fov": 20.0},
			"move": 2.0, "ease": "inout"},
		"ev": [
			[0.55, func():
				# she glides into the window from the dark side of the room
				witch_s.walk_to(WANDA_IN, 0.45, false)
				p.sfx_file(CREAK, 1.2, 0.35)],
			[1.05, func():
				# leans out, both arms reaching for the shutters
				witch_s.pose_to({"p_lean": 0.35, "p_head": -0.15, "p_arm_f": 0.9, "p_arm_out": 0.5}, 0.22)],
			[1.55, func():
				arena.slam(tw(arena), 0.2)
				p.sfx_file("whoosh", 1.6, 0.25)],
			[1.75, func():
				p.shake(0.1)
				p.sfx_file(THUD, 0.8, 0.85)
				p.sfx_file("impact", 0.7, 0.45)
				Props.sparks(p.world, WIN + Vector3(0, -0.3, 0.3), 16, Color(0.55, 0.47, 0.36), 0.7)
				tw(spill).tween_property(spill, "light_energy", 0.22, 0.25)],
			[1.85, func(): witch_s.visible = false],   # behind the shut shutters now
			[2.35, func():
				p.sfx_file(GROWL, 0.85, 0.85)
				remy_a.pose_to({"p_lean": 0.45, "p_head": -0.3, "p_jaw": 0.6, "p_squash": 0.08, "p_tremble": 0.35}, 0.18, 1.0, 0.45)],
		],
		"line_at": 4.5, "hold": hold_for(3, 2.4), "tap_after": 1.0}
	cut(s3, 2.25, low_on(REMY_AT + STEP if remy_a != hero_a else HERO_AT + STEP))
	if remy_a != hero_a:
		s3.ev.append([2.5, func(): startle(hero_a, WIN, 0.7)])
	cut(s3, 3.25, {"from": {"pos": Vector3(6.164, 0.73, -7.106), "look": two3, "fov": 34.0},
		"to": {"pos": Vector3(6.14, 0.73, -7.0), "look": two3, "fov": 33.0}, "move": 0.6, "ease": "out"})
	pip_doubletake(3.3, s3.ev, WIN, hero3_face)
	after_line(s3, 0.3, func():
		# behind the shutters: a muffled cackle, the cauldron's light pulsing through the cracks
		p.sfx_file(CACKLE, 0.78, 0.32)
		var t: Tween = tw(arena)
		t.tween_method(arena.leak_k, 0.0, 1.0, 0.2)
		t.tween_method(arena.leak_k, 1.0, 0.35, 0.3)
		t.tween_method(arena.leak_k, 0.35, 1.0, 0.25)
		t.tween_method(arena.leak_k, 1.0, 0.55, 0.6))
	cut_after_line(s3, 0.45, {"from": {"pos": Vector3(6.95, 1.05, -4.0), "look": Vector3(5.6, 1.9, -9.6), "fov": 40.0},
		"to": {"pos": Vector3(6.9, 1.08, -4.15), "look": Vector3(5.6, 1.9, -9.6), "fov": 38.0}, "move": 2.0, "ease": "inout"})
	after_line(s3, 0.6, func():
		# your toy squares up; Pip stays close, worried
		hero_a.pose_to({"p_lean": 0.2, "p_arm_out": 0.4, "p_squash": -0.05, "p_tremble": 0.0}, 0.2)
		tw(pip).tween_property(pip, "worry", 0.6, 0.3))
	after_line(s3, 1.3, func():
		arena.croak(tw(arena.frog_sac))
		p.sfx_file(RIBBIT, 1.05, 0.4))
	after_line(s3, 1.4, func(): p.fade_to(1.0, 1.0))
	S.append(s3)
	return S
