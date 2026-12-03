## Chapter 4 arrival, "The Bog Shack" (locked script scene ch4, three shots), in the Style A film
## look. Plays in place of the ch4 story card (Arrival.play from board_game._story_card).
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##  1. (music only) LOW over the misty water at night under the chapter title: fireflies, a frog
##     on a lily pad (a firefly lights it) puffs its throat and croaks. The camera cranes up and
##     back: across the water, under a big moon, a shack on stilts glows GREEN.
##  2. FRONT THREE-QUARTER on your toy with Pip small on its shoulder, Remy beside it on the
##     boardwalk. Pip turns to your toy, bounces.  PIP: This is Wanda's shack. Maybe she left us a
##     clue.  (playing as Wanda: "This is your shack! Maybe there's a clue inside.")  Your toy
##     nods; OVER THE SHOULDER toward the lit window (its head low in the corner); Remy sniffs;
##     they take a step closer.
##  3. Music out. TELEPHOTO on the green window (3.4 s): a glossy-dark Wanda glides into it, a
##     black shape against the green; her eyes flare violet; she reaches out and SLAMS the
##     shutters (a thud, a shake, a puff of dust); green light pulses through the cracks. CLOSE
##     and low on Remy (2.5 s): head down, it growls. TWO-SHOT: your toy gulps, Pip's
##     double-take.  PIP: That's not Wanda!  (playing as Wanda: "Hey, that's your Shadow Twin,
##     Wanda!")  A muffled cackle behind the shutters, the green pulsing again; WIDE from behind
##     the team; your toy squares up; in the quiet, a frog croaks; fade.
##
## Light (Dec 2 render review): night that reads, not murk. The moon low beside the shack
## (cool rim from behind), a blue-teal ambient, the shack's green as the key on its own front,
## the porch and the team (`spill`, one omni), Pip dimmed under the bloom. Dynamic lights in the
## film: sun, fill, the arena's rims, the room lamp, the spill, Pip's, and the frog's firefly
## in shot 1 only.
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
const SPILL := 1.5        # the shack's green key on its own front, the porch and the team
const WALL_FILL := 2.3    # the cool moon fill on the shack's front (the over-the-shoulder and the closing wide)

# marks (world space). The boardwalk's last run goes from (6.0, -4.9) to the shack's porch steps;
# its deck is about y 0.15. The shack's window (the set's WIN_C) is at about (5.2, 2.3, -9.44):
# its opening runs x 4.72..5.68, y 1.9..2.72; the porch rail in front of it is broken (the set).
const WIN := Vector3(5.2, 2.3, -9.44)
const SHACK_LOOK := Vector3(5.45, 1.95, -9.6)
const HERO_AT := Vector3(6.15, 0.17, -5.62)
const REMY_AT := Vector3(5.853, 0.17, -5.237)   # a half step back, on your toy's left
const STEP := Vector3(-0.0482, 0.0, -0.1942)    # one step toward the shack (0.2 along F)
# F: your toy's facing (toward the window, flat); RIGHT: its right side (Pip's shoulder)
const F := Vector3(-0.241, 0.0, -0.971)
const RIGHT := Vector3(0.971, 0.0, -0.241)
# Shadow Wanda: hidden inside the shack to the RIGHT of the window (no sight line from the
# telephoto reaches her there), then she glides left onto the little table under the window
# She floats (a shadow): her feet below the sill, out of sight, so her eyes sit in the middle of
# the window (y 2.31), her hat under its head, her collar on the sill.
const WANDA_OFF := Vector3(6.35, 1.3, -9.98)
const WANDA_IN := Vector3(5.2, 1.3, -9.98)
const TELE_AT := Vector3(5.3, 1.98, -5.45)      # the telephoto on the window (over the rail's gap; clear of the reeds and posts behind it)
const FROG_LOOK := Vector3(2.85, -0.15, -7.95)  # the frog on its lily pad (the set's FROG_AT)
# the set-up from behind the team (behind()): back along F, out to the RIGHT, up from your toy's
# feet; and where it looks (on the shack's front, a little left of and below the window)
const BACK_K := Vector3(1.25, 0.18, 0.65)
const BACK_LOOK := Vector3(4.84, 1.28, -9.12)
# Pip rides your toy's shoulder SMALL (as in the opening film): a spark the size of its head
const EYES := [Vector3(0.085, 1.47, 0.02), Vector3(0.085, 1.47, -0.072)]
const PIP_SCALE := 0.45
const PIP_GLOW := 0.38   # under 0.4 its falling sparkle dust stays off (big next to a small Pip)

var hero_a
var remy_a                 # Remy (your toy itself when playing as Remy)
var witch_s                # the glossy-dark Wanda (Shadow Twin)
var witch_eyes: Array = []
var eyes_k := 1.0          # her eyes' glow (0 dark .. 1 lit; they flare on in shot 3)
var _eye_base: Array = []  # [node, base scale] for the eyes and their halos
var spill: OmniLight3D     # the shack's green light reaching the boardwalk
var wall_fill: OmniLight3D # a cool moon fill on the shack's front for the shots from behind the team
var pip_sh := Vector3.ZERO # Pip's spot on your toy's shoulder (before the step closer)
var two := Vector3.ZERO    # between your toy's face and Pip (the two-shot's look point)

func _init() -> void:
	ARENA_ID = "bog-shack"
	ARENA_SCRIPT = "res://cine/sets/bog_shack_film.gd"

func dress() -> void:
	hero_a = add_hero(0.72)
	remy_a = hero_a if hero == "roo" else add_toy("remy", "roo", 0.62)
	# big enough that her head, hat and collar fill the window from the sill up
	witch_s = shadow_toy("shadow_witch", "witch", 1.3)
	witch_s.no_steps()     # she glides (a shadow doesn't walk)
	_villain(witch_s)
	# glowing eyes over her own (wanda-wickwhistle.rigged.glb, 1.93 units tall with the hat, faces
	# +X: her eyes are at y 1.47, on the face's surface at x ~0.07, z +0.02 and -0.07; measured
	# from front and side renders of the model on Dec 2. The guess at y 1.24 put them on her collar.)
	witch_eyes = glow_eyes_on_bone(witch_s, "head", EYES, 0.03)
	if not witch_eyes.is_empty():
		for c in witch_eyes[0].get_parent().get_children():
			_eye_base.append([c, (c as Node3D).scale])
	# Pip's shoulder: a little behind and to the right of the head (Wanda's height counts her hat)
	var shf: float = 0.52 if hero == "witch" else 0.72
	pip_sh = HERO_AT + RIGHT * 0.12 - F * 0.06 + Vector3(0, hero_a.height() * shf, 0)
	two = (HERO_AT + Vector3(0, hero_a.height() * 0.78, 0)).lerp(pip_sh, 0.4)

## The board's Shadow Twin look glows lavender all over on a rigged toy in Compatibility; a villain
## gets the near-black glossy body with a thin violet rim (as shadow Remy in the ch1 film).
func _villain(a) -> void:
	var rm := ShaderMaterial.new()
	rm.shader = VILLAIN
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_overlay == ShadowLook.material():
			(mi as MeshInstance3D).material_overlay = rm

## Shadow Wanda's eyes: 0 dark, 1 lit (a pop: they swell in as they light)
func set_eyes(k: float) -> void:
	eyes_k = k
	for e in _eye_base:
		(e[0] as Node3D).scale = (e[1] as Vector3) * maxf(0.001, k)
		(e[0] as Node3D).visible = k > 0.01

## Night that reads (Matt, Dec 2: "too dark and murky"): the moonlight up and cooler, a blue-teal
## ambient so no face sinks to black, the exposure up a touch, the bloom kept for real lights
## only (Pip and the green glow, not every highlight). On top of Style A's moonlight.
func style_light() -> void:
	var env: Environment = arena.env
	arena.sun.light_color = Color(0.68, 0.8, 1.0)
	arena.sun.light_energy = 1.35
	if arena.fill:
		arena.fill.light_color = Color(0.45, 0.62, 0.9)
		arena.fill.light_energy = 0.45
	env.ambient_light_color = Color(0.38, 0.5, 0.64)
	env.ambient_light_energy = 0.62
	env.tonemap_exposure = 1.12
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.05
	spill = OmniLight3D.new()
	spill.light_color = GREEN
	spill.light_energy = 0.0
	spill.omni_range = 6.0
	spill.omni_attenuation = 1.3
	spill.position = Vector3(5.5, 2.0, -7.9)    # in front of the porch: the shack's front, the porch and the boardwalk
	p.world.add_child(spill)
	# the second tester (Dec 2): from behind the team the shack's front read nearly black. A cool
	# moonlit fill just in front of its wall, above the porch (no shadows: it's the moon's bounce,
	# short range, so it barely reaches the team on the boardwalk); on only in the set-ups that
	# look at the shack from behind the team, never in the telephoto (Wanda's silhouette)
	wall_fill = OmniLight3D.new()
	wall_fill.light_color = Color(0.56, 0.7, 1.0)
	wall_fill.light_energy = 0.0
	wall_fill.omni_range = 3.4
	wall_fill.omni_attenuation = 0.9
	wall_fill.shadow_enabled = false
	wall_fill.position = Vector3(5.6, 3.1, -7.75)
	p.world.add_child(wall_fill)

## everything off stage, the shack open and lit, before a shot shows its own
func clear_stage() -> void:
	kill_tweens()
	for a in [hero_a, remy_a, witch_s]:
		a.visible = false
		a.p_tremble = 0.0
	pip.visible = false
	arena.out_mul = 1.0
	arena.set_shutters(0.0)
	arena.room(1.0)
	arena.leak_k(0.0)
	arena.frog_light(false)
	spill.light_energy = SPILL
	wall_fill.light_energy = 0.0
	set_eyes(1.0)

## the team on the boardwalk (`step` from your toy's mark), facing the shack, Pip small on its
## shoulder with a soft glow
func team_at(step: Vector3) -> void:
	put(hero_a, HERO_AT + step, WIN)
	if remy_a != hero_a:
		put(remy_a, REMY_AT + step, WIN)
	pip_at(pip_sh + step, WIN, PIP_GLOW)
	pip.scale = Vector3.ONE * PIP_SCALE
	pip.float_amt = 0.25    # riding a shoulder: only a little bob
	pip.light.omni_range = 1.4

## a camera low and close in front of `at` (Remy), a little to its left, looking up at its face;
## your toy and Pip stay out of the frame on its right
## k scales the framing to the dog's size (1.0 is Remy at 0.62; Roo as your toy is bigger),
## so the head sits in frame the same way for both.
func low_on(at: Vector3, k := 1.0) -> Dictionary:
	var pos: Vector3 = at + (F * 0.95 - RIGHT * 0.25 + Vector3(0, 0.2, 0)) * k
	var look: Vector3 = at + (F * 0.17 + Vector3(0, 0.39, 0)) * k   # its face (the growl drops the head low and forward)
	return {"from": {"pos": pos, "look": look, "fov": 33.0},
		"to": {"pos": pos.lerp(look, 0.08), "look": look + Vector3(0, 0.01, 0), "fov": 31.0}, "move": 1.6, "ease": "out"}

## From behind the team toward the lit shack (shot 2's over-the-shoulder, shot 3's closing wide).
## The second tester (Dec 2): the old set-up left your toy small on the bottom edge, Remy cut off
## at the left and the shack's front black. Now a wider lens from about the same spot (further
## back or lower, the cattails beside the boardwalk fill the frame), panned left and tilted down:
## your toy's head and shoulders sit in the lower third, Remy whole beside it on the left, the lit
## window high in the frame (and the wall_fill on the shack's front).
func behind(step: Vector3, fov: float, move: float) -> Dictionary:
	var pos: Vector3 = HERO_AT + step - F * BACK_K.x + RIGHT * BACK_K.y + Vector3(0, BACK_K.z, 0)
	var look: Vector3 = BACK_LOOK + step
	return {"from": {"pos": pos, "look": look, "fov": fov},
		"to": {"pos": pos + F * 0.1 + Vector3(0, 0.01, 0), "look": look + Vector3(0, 0.02, 0), "fov": fov - 2.0}, "move": move, "ease": "inout"}

## Pip's double-take (arrival_set.pip_doubletake) for a Pip riding a shoulder: the same glance,
## look away and snap back, with a smaller startled hop, so it stays on the shoulder and in frame.
func pip_doubletake_small(t0: float, ev: Array, a: Vector3, b: Vector3) -> void:
	ev.append([t0, func(): pip.face(a)])
	ev.append([t0 + 0.45, func():
		var y0: float = pip.yaw
		pip.face(b)
		var y1: float = pip.yaw
		pip.yaw = y0
		tw(pip).tween_property(pip, "yaw", y0 + wrapf(y1 - y0, -PI, PI), 0.25).set_trans(Tween.TRANS_SINE)])
	ev.append([t0 + 1.15, func():
		var y0: float = pip.yaw
		pip.face(a)
		var y1: float = pip.yaw
		pip.yaw = y0
		tw(pip).tween_property(pip, "yaw", y0 + wrapf(y1 - y0, -PI, PI), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw(pip).tween_property(pip, "worry", 1.0, 0.1)
		pip.hop(0.1, 0.3)
		p.sfx_file("jump", 2.3, 0.3)
		p.sfx_file("whoosh", 2.0, 0.18)])

## your toy and Pip moved out of the growl close-up's frame (on) or back on their marks (off)
const ASIDE := Vector3(0.728, 0.0, -0.181)   # RIGHT * 0.75
func _aside(on: bool) -> void:
	var d: Vector3 = ASIDE if on else -ASIDE
	hero_a.place(hero_a.at + d)   # (where the startle's hop back left it)
	pip.place(pip.at + d)

## a slow green pulse through the shut shutters' cracks (the cauldron flaring behind them)
func pulse(t: Tween, beats: Array) -> void:
	var k0 := 0.0
	for b in beats:
		t.tween_method(arena.leak_k, k0, float(b[0]), float(b[1])).set_trans(Tween.TRANS_SINE)
		k0 = float(b[0])

func shots(_pl) -> Array:
	var S := []
	var cut_in := {"kind": "cut"}

	# 1. Music only. LOW over the misty water at night: fireflies, the frog on its lily pad (a
	#    firefly lights it) croaks twice, its throat puffing. The camera cranes up and back over
	#    the water: across it, under the moon, the shack on stilts glows green, its light lying on
	#    the water. The chapter title over it.
	var s1 := {"n": 1, "in": {"kind": "dip", "dur": 0.4, "open": 1.6},
		"setup": func():
			clear_stage()
			arena.frog_light(true)
			arena.out_mul = 0.7      # a soft bloom round the window, not over it
			arena.set_shutters(0.0),
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.5},
		"cam": {"from": {"pos": Vector3(2.05, 0.06, -6.95), "look": FROG_LOOK + Vector3(0, 0.1, 0), "fov": 40.0},
			"via": {"pos": Vector3(1.55, 0.75, -6.1), "look": Vector3(3.9, 0.7, -8.9)},
			"to": {"pos": Vector3(0.2, 1.8, -3.6), "look": Vector3(5.4, 2.0, -10.1), "fov": 44.0},
			"move": 4.4, "ease": "inout"},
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
		"len": 5.8, "line": false}
	S.append(s1)

	# 2. FRONT THREE-QUARTER on your toy with Pip small on its shoulder (Remy beside it). Your toy
	#    peers at the shack; Pip turns to it and bounces. "This is Wanda's shack. Maybe she left us
	#    a clue." After the line: your toy nods, OVER THE SHOULDER toward the shack (low, its head
	#    in the corner, the whole lit window clear over the broken rail), Remy sniffs the air, and
	#    they take a step closer.
	var hero_face := HERO_AT + Vector3(0, hero_a.height() * 0.8, 0) + F * 0.05
	var s2 := {"n": 2, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at(Vector3.ZERO),
		"cam": {"from": {"pos": two + Vector3(0.05, -0.04, -1.42), "look": two, "fov": 36.0},
			"to": {"pos": two + Vector3(0.04, -0.05, -1.32), "look": two, "fov": 34.0},
			"move": 1.2, "ease": "out"},
		"ev": [
			[0.2, func():
				hero_a.pose_to({"p_lean": 0.15, "p_head": -0.05}, 0.35)],
			[0.75, func(): pip_turn(hero_face)],
		],
		"line_at": 1.8, "hold": hold_for(2, 2.4)}
	pip_bounce(1.1, s2.ev, 0.06)
	after_line(s2, 0.1, func():
		# a nod (head down and back up), and Pip looks back at the shack
		hero_a.pose_to({"p_head": -0.22, "p_lean": 0.05}, 0.12, 0.1, 0.25)
		pip_turn(WIN, 0.3))
	if remy_a != hero_a:
		after_line(s2, 0.2, func():
			p.sfx_file(SNIFF, 1.0, 0.5)
			remy_a.pose_to({"p_head": -0.2, "p_lean": 0.25}, 0.2, 0.5, 0.3))
	# over its RIGHT shoulder toward the lit window (behind(): your toy in the lower third, Remy
	# whole on the left, the window high), the shack's front in a cool moon fill
	cut_after_line(s2, 0.35, behind(Vector3.ZERO, 50.0, 2.0))
	after_line(s2, 0.35, func(): wall_fill.light_energy = WALL_FILL)
	after_line(s2, 0.6, func():
		# a careful step closer, all together
		hero_a.walk_to(HERO_AT + STEP, 0.55, false)
		if remy_a != hero_a:
			remy_a.walk_to(REMY_AT + STEP, 0.55, false)
		tw(pip).tween_property(pip, "at", pip_sh + STEP, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	S.append(s2)

	# 3. The music drops out. TELEPHOTO on the lit green window (a slow creep in): a glossy-dark
	#    Wanda glides into it, a black shape against the green; her eyes flare violet; she leans
	#    out, reaches, and SLAMS the shutters (a thud, a shake, a puff of dust); green light pulses
	#    through the cracks. LOW on Remy: it growls; your toy jumps. TWO-SHOT: Pip's double-take.
	#    "That's not Wanda!" A muffled cackle behind the shutters, the green pulsing again; WIDE
	#    from behind the team; your toy squares up; in the quiet a frog croaks; fade.
	var two3 := two + STEP
	var hero3_face := HERO_AT + STEP + Vector3(0, hero_a.height() * 0.8, 0)
	var s3 := {"n": 3, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at(STEP)
			pip.worry = 0.2
			arena.out_mul = 0.25     # no green bloom washing over her silhouette
			arena.set_shutters(0.0)
			put(witch_s, WANDA_OFF, TELE_AT)
			witch_s.pose_to({"p_lean": 0.0, "p_head": 0.0, "p_arm_f": 0.0, "p_arm_out": 0.0}, 0.01)
			set_eyes(0.0),
		"music": {"stop": 1.5},
		"cam": {"from": {"pos": TELE_AT, "look": WIN + Vector3(0, -0.04, 0), "fov": 18.0},
			"to": {"pos": TELE_AT + Vector3(-0.02, 0.01, -0.25), "look": WIN + Vector3(0, -0.04, 0), "fov": 15.5},
			"move": 3.3, "ease": "inout"},
		"ev": [
			[0.45, func():
				# she glides into the window from the dark side of the room
				witch_s.walk_to(WANDA_IN, 0.7, false)
				p.sfx_file(CREAK, 1.15, 0.4)
				p.sfx_file("whoosh", 0.55, 0.22)],
			[1.25, func():
				# her eyes flare on
				tw(witch_s).tween_method(set_eyes, 0.0, 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx_file(SPARKLE, 0.45, 0.4)
				witch_s.pose_to({"p_head": 0.1, "p_squash": -0.04}, 0.25)],
			[1.85, func():
				# leans out, both arms reaching for the shutters
				witch_s.pose_to({"p_lean": 0.35, "p_head": -0.15, "p_arm_f": 0.9, "p_arm_out": 0.55, "p_squash": 0.0}, 0.25)],
			[2.25, func():
				arena.slam(tw(arena), 0.18)
				p.sfx_file("whoosh", 1.6, 0.25)],
			[2.43, func():
				p.shake(0.55)
				p.sfx_file(THUD, 0.75, 0.9)
				p.sfx_file("impact", 0.65, 0.5)
				arena.dust_puff(WIN + Vector3(0, -0.05, 0.12))
				tw(spill).tween_property(spill, "light_energy", SPILL * 0.5, 0.25)],
			[2.6, func(): witch_s.visible = false],   # behind the shut shutters now
			[2.65, func():
				pulse(tw(arena), [[1.0, 0.12], [0.35, 0.35], [1.0, 0.2], [0.6, 0.5]])],
			[3.5, func():
				# fierce toward the shack: a little down on its legs, leaning right in, head low but
				# its eyes still up at the window (and at us), jaw wide, tail stiff, trembling
				p.sfx_file(GROWL, 0.85, 0.9)
				remy_a.pose_to({"p_lean": 0.5, "p_head": -0.2, "p_jaw": 0.8, "p_squash": -0.04, "p_tail": 0.6, "p_tremble": 0.4}, 0.18, 1.3, 0.45)
				p.shake(0.12)],
		],
		"line_at": 7.7, "hold": hold_for(3, 3.2), "tap_after": 1.0}
	# Roo as your toy stands tall at the cut and after the growl: a little more room so its ears stay in
	cut(s3, 3.4, low_on(REMY_AT + STEP, 1.0) if remy_a != hero_a else low_on(HERO_AT + STEP, hero_a.height() / 0.62 * 1.18))
	if remy_a != hero_a:
		s3.ev.append([3.7, func(): startle(hero_a, WIN, 1.8)])
	if remy_a != hero_a and hero != "rex":
		# the low camera stands in front of Remy, and your toy (a step ahead of it, on its right)
		# would fill the frame's left side, very near (Wanda's dark sleeve, the second tester,
		# Dec 2): for this cut your toy and Pip stand further right, out of the frame, and are
		# back on their marks at the two-shot. (Rex's edge in the corner reads fine, the tester:
		# he stays.)
		s3.ev.append([3.4, func(): _aside(true)])
		s3.ev.append([5.9, func(): _aside(false)])
	cut(s3, 5.9, {"from": {"pos": two3 + Vector3(-0.05, -0.05, -1.26), "look": two3, "fov": 34.0},
		"to": {"pos": two3 + Vector3(-0.07, -0.05, -1.16), "look": two3, "fov": 33.0}, "move": 0.6, "ease": "out"})
	pip_doubletake_small(5.95, s3.ev, WIN, hero3_face)
	s3.ev.append([6.3, func(): gulp(hero_a)])
	after_line(s3, 0.3, func():
		# behind the shutters: a muffled cackle, the cauldron's light pulsing through the cracks
		p.sfx_file(CACKLE, 0.78, 0.32)
		pulse(tw(arena), [[1.0, 0.2], [0.35, 0.3], [1.0, 0.25], [0.4, 0.35], [1.0, 0.25], [0.6, 0.6]]))
	# behind them (behind(), a touch wider than shot 2's): the team in the lower third against the
	# shack, its front in the cool moon fill, the cracks pulsing green over them
	cut_after_line(s3, 0.5, behind(STEP, 53.0, 2.4))
	after_line(s3, 0.5, func(): wall_fill.light_energy = WALL_FILL)
	after_line(s3, 0.7, func():
		# your toy squares up; Pip stays close, worried
		hero_a.pose_to({"p_lean": 0.2, "p_arm_out": 0.4, "p_squash": -0.05, "p_tremble": 0.0}, 0.2)
		tw(pip).tween_property(pip, "worry", 0.6, 0.3))
	after_line(s3, 1.6, func():
		arena.croak(tw(arena.frog_sac))
		p.sfx_file(RIBBIT, 1.05, 0.4))
	after_line(s3, 2.2, func(): p.fade_to(1.0, 1.0))
	S.append(s3)
	return S
