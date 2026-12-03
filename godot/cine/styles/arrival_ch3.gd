## Chapter 3 arrival, "The Fishing Pier" (locked script scene ch3, five shots), in the Style A film
## look. Plays in place of the ch3 story card (Arrival.play from board_game._story_card).
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##  1. (music only) WIDE from low over the sea: the pier at nightfall under the chapter title,
##     lanterns swaying over the creaky boardwalk, the lighthouse beam turning far off. Waves slap
##     the posts. CLOSER on the water: Shadow Rock Minnows hop out with little splashes, eyes
##     glowing, and plop back in.
##  2. The guard post: LOW over the team's shoulders, a glossy-dark Rockfish stomps up and down
##     the boardwalk in front of the barrier, each stomp shaking the lanterns; LOW CLOSE as he
##     passes; REACTION on the team. PIP: Hey! That's not our Rockfish!  He wheels round at the end
##     of his beat and glares, eyes flaring, then stomps back.
##  3. ABOVE the treasure chest: lid open, nothing inside, pale net scrapes on its front; the lid
##     creaks in the wind. CLOSE on one gold coin with the Hunter's star badge; it glints. LOW over
##     the water looking back at the team at the edge, a pirate hat bobbing past in the
##     foreground. PIP: That's Crookhook's hat! He tried to steal the hunter's treasure, and got
##     caught in a net!
##  4. LOW behind three shadow Bubble Crabs: they clack and blow bubbles at Pip. CLOSE on Pip:
##     Pip watches one wobble near, bumps it... pop! PIP: Ha! Pop! Okay. Focus.  Pip shakes it off
##     and turns to look down the pier.
##  5. Down the narrow pier from behind the barrier: lanterns all the way to the end, and under
##     the last one the silhouette of an old fish. CLOSER: it's William Bassford's Shadow Twin
##     (the pier's mid foe), glossy-dark gloom under the lantern, eyes flickering purple, the open
##     sea and the harbour town behind it; one slow turn of the head, the eyes flare. PIP: That's
##     not William Bassford! The real one sees everything that happens on this pier.  TWO-SHOT on
##     your toy and Pip; they square up; the music swells; fade.
##
## Playing as: Ragin' Rockfish gets "Hey, that's your Shadow Twin, Rockfish!" in shot 2 (Pip turns
## to him, he squares up to his twin); William Bassford gets "Hey, that's your Shadow Twin,
## Bassford! Let's pop it!" in shot 5 (the same Shadow Twin stands at the end of the pier, he's
## with the team); Capt'n Crookhook gets "Look, it's your treasure chest, Crookhook!..." in shot 3
## and no hat floats by (he's wearing it); the Galactic Hunter gets "...the Shadow Hunter's
## treasure, and got caught in a net!" and the coin's star is his Shadow Hunter's purple.
## Czernobog is giant, Remy dog-size.
##
## Acting is timed to each shot's start or to the END of its line (arrival_set.after_line), never
## to a word inside it, so lines can be rewritten and re-recorded (tools/cine_voice.py ch3)
## without re-staging. The world is the game's own Fishing Pier at nightfall
## (cine/sets/pier_night.gd).
extends "res://cine/styles/arrival_set.gd"

const VILLAIN := preload("res://cine/shaders/shadow_villain.gdshader")
const CREAK := "res://cine/audio/creak.mp3"
const GLOOM_REV := "res://cine/audio/gloom_reverse.mp3"
const SPLASH := "res://audio/moves/splash.mp3"
const STOMP := "res://audio/moves/rockfish-slap.mp3"
const GULP := "res://audio/moves/rockfish-gulp.mp3"
const BLUB := "res://audio/moves/rockfish-blub.mp3"
const FLICK := "res://audio/moves/minnow-flick.mp3"
const BLIP := "res://audio/moves/minnow-blip.mp3"
const BLOOP := "res://audio/moves/crab-bloop.mp3"
const CLACK := "res://audio/moves/crab-clack.mp3"
const POP := "res://audio/moves/glass-pop.mp3"
const BARK := "res://audio/moves/remy-bark.mp3"

const WY := -0.6                   # sea level (fishing_pier.gd)
const ROCK_H := 1.55               # the Shadow Rockfish, a touch bigger than a hero
const BASS_H := 0.95               # William Bassford's Shadow Twin at the end of the pier
const BASS_EYE := Vector3(0.85, 1.0, 0.85)
const MINNOW_H := 0.55
const CRAB_H := 0.5
const STAR := Color(0.55, 0.85, 1.0)        # the Galactic Hunter's star badge
const STAR_DARK := Color(0.72, 0.4, 1.0)    # his Shadow Hunter's

# marks (world space). The main deck runs x -13..13, z -5.75 (back rail) .. 3.36 (front edge);
# the narrow pier goes off from the gap in the back rail (x -2.8..0.8) to the landing at z -14.
var HERO2 := Vector3(1.0, 0, 0.9)          # shot 2: the team on the deck, watching the guard post
var ROO2 := Vector3(2.35, 0, 1.4)
var ROCK_A := Vector3(-2.3, 0, -4.3)       # his beat in front of the barrier
var ROCK_B := Vector3(1.9, 0, -4.3)
var HERO3 := Vector3(-4.4, 0, 2.25)        # shots 3-4: the team at the front edge by the chest
var ROO3 := Vector3(-3.2, 0, 2.6)
var COIN_AT := Vector3(-5.85, 0.0, -0.55)
var HAT_FROM := Vector3(-6.8, 0, 5.3)
var HAT_TO := Vector3(-2.6, 0, 5.5)
var CRAB_C := Vector3(-2.75, 0, 0.9)       # the Bubble Crabs, on the boards beside the team
var HERO5 := Vector3(-4.7, 0, -3.0)        # shot 5: peeking past the barrels at the pier
var GUARD_LOOK := Vector3(0.0, 1.0, -4.4)
# shot 5's close-up on the Shadow Twin, relative to its spot (arena.bass_at)
const CU5_POS := Vector3(-0.75, 0.58, 1.9)
const CU5_FROM := Vector3(-0.82, 0.58, 1.97)
const CU5_LOOK := Vector3(0.08, 0.62, 1.12)
const CU5_FOV := 41.0

var HH := 1.45          # your toy's height here (Czernobog is giant, Remy dog-size)
var PIP_S := 1.6
const PIP_GLOW := 0.4
var KF := 1.0           # camera distance factor for a giant hero

var hero_a
var roo                 # Remy (when you're not playing as Remy)
var srock               # the Shadow Rockfish on guard
var rock_eyes: Array = []
var sbass               # William Bassford's Shadow Twin under the last lantern (every run)
var bass_eyes: Array = []
var minnows: Array = [] # Props.Critter
var crabs: Array = []   # Props.Critter
var bubbles: Array = [] # pier_night.Bubble
var splashes: Array = []# pier_night.Splash
var lamps: Array = []   # pier_night.Lantern, one per hook
var end_lamp            # the one over Bassford
var chest               # pier_night.TreasureChest
var coin                # pier_night.StarCoin
var hat                 # pier_night.TricornHat (null when you're Crookhook)

func _init() -> void:
	ARENA_ID = "fishing_pier"
	ARENA_SCRIPT = "res://cine/sets/pier_night.gd"

# ------------------------------------------------------------------ build

func dress() -> void:
	var PN = load(ARENA_SCRIPT)
	HH = {"nightwing": 3.0, "roo": 1.25, "payne": 1.7, "bass": 0.95}.get(hero, 1.45)
	KF = clampf(HH / 1.45, 1.0, 2.0)
	hero_a = add_hero(HH)
	if hero != "roo":
		roo = add_toy("roo", "roo", 1.25)
	srock = shadow_toy("shadow_rockfish", "rockfish", ROCK_H)
	_villain_look(srock)
	# Rockfish's eyes sit high on the front of his head (model units, the toy faces +X)
	rock_eyes = glow_eyes_on_bone(srock, "head", [Vector3(0.42, 1.62, -0.16), Vector3(0.42, 1.62, 0.16)], 0.05)
	sbass = shadow_toy("shadow_bass", "bass", BASS_H)
	_villain_look(sbass)
	# on the bass's two eye bulges (model units; the body faces +X but the sculpted head is
	# turned about 33 degrees to its left, toward -Z, so the eyes sit off-centre)
	bass_eyes = glow_eyes_on_bone(sbass, "head", [Vector3(0.93, 0.69, -0.025), Vector3(0.63, 0.69, -0.465)], 0.045)
	for e in bass_eyes:
		e.scale = BASS_EYE
	_tuck_far_halo()
	pip.scale = Vector3.ONE * PIP_S
	if not is_instance_valid(p):
		return
	# the lanterns on every hook the set put up; the end one bigger, over Bassford
	for h in arena.lamp_hooks:
		var hk: Array = h
		var at: Vector3 = hk[0]
		var lit: bool = hk[1]
		var L = PN.Lantern.new()
		p.world.add_child(L)
		var big: bool = at.distance_to(arena.end_lamp_at) < 0.3
		L.build(PN.LANTERN_COL, lit, 1.25 if big else 1.0, 5.0 if big else 4.2)
		L.global_position = at
		lamps.append(L)
		if big:
			end_lamp = L
	# the Hunter's emptied chest and the coin he dropped
	var wood = arena.mat(Color("#5A3A22"), Color("#7A5432"), 0.0, 0.8, 0.85)
	var wood2 = arena.mat(Color("#4A301C"), Color("#6A482A"), 0.0, 0.8, 0.85)
	var iron = arena.mat(Color("#24242A"), Color("#44444C"), 0.0, 1.0, 0.4)
	var gold = arena.mat(Color("#9A7020"), Color("#F0C040"), 0.0, 1.0, 0.3)
	var dark = arena.mat(Color("#120C0A"), Color("#1E1410"), 0.0, 1.0, 0.95)
	var scrape = arena.mat(Color("#B8A890"), Color("#D8CCB4"), 0.0, 1.0, 0.9)
	chest = PN.TreasureChest.new()
	p.world.add_child(chest)
	chest.build(wood, wood2, iron, gold, dark, scrape)
	chest.global_position = arena.chest_at
	chest.rotation.y = 0.18
	coin = PN.StarCoin.new()
	p.world.add_child(coin)
	coin.build(0.09, STAR_DARK if hero == "payne" else STAR)
	coin.global_position = COIN_AT
	coin.rotation = Vector3(0.0, 0.5, 0.0)
	if hero != "crookhook":
		hat = PN.TricornHat.new()
		p.world.add_child(hat)
		hat.build(1.6)
		hat.water_y = WY
		hat.at = HAT_FROM
		hat.visible = false
	# the minnows and the crabs: board minions in the Shadow Twin look with glowing eyes
	for i in 3:
		var m = shadow_critter("minnow", MINNOW_H, Vector3(0, 0.44, 0.17), 0.09)
		minnows.append(m)
	for i in 3:
		var c = shadow_critter("crab", CRAB_H, Vector3(0, 0.555, 0.14), 0.115)
		crabs.append(c)
	for i in 5:
		var b = PN.Bubble.new()
		p.world.add_child(b)
		b.build(0.11 + 0.025 * (i % 3))
		b.visible = false
		bubbles.append(b)
	for i in 4:
		var s = PN.Splash.new()
		p.world.add_child(s)
		s.build(1.0)
		splashes.append(s)
	pip.light.omni_range = 3.6

## the Shadow Twin's villain look: a near-black glossy body with a thin violet rim
func _villain_look(a: Node3D) -> void:
	var rm := ShaderMaterial.new()
	rm.shader = VILLAIN
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_overlay == ShadowLook.material():
			(mi as MeshInstance3D).material_overlay = rm

# ------------------------------------------------------------------ staging helpers

## everything off stage, before a shot shows its own
func clear_stage() -> void:
	kill_tweens()
	for a in [hero_a, roo, srock, sbass]:
		if a:
			a.visible = false
			a.p_tremble = 0.0
	for c in minnows + crabs:
		c.visible = false
	for b in bubbles:
		_bubble_reset(b)
	if hat:
		hat.visible = false
		hat.at = HAT_FROM
	pip.visible = false
	pip.scale = Vector3.ONE * PIP_S
	pip.light.omni_range = 3.6
	for L in lamps:
		L.sway = 1.0
		L.power = 1.0
	chest.lid = 1.95
	coin.shine = 0.0
	for e in rock_eyes:
		e.scale = Vector3(0.55, 1.1, 0.88)
	for e in bass_eyes:
		e.scale = BASS_EYE
		e.visible = true

func _bubble_reset(b) -> void:
	b.visible = false
	b.popped = false
	b.ball.visible = true
	b.ball.scale = Vector3.ONE
	b.m.albedo_color.a = 0.16

## Pip's spot beside your toy (left of it, about head height, a touch back)
func pip_by(hero_at: Vector3) -> Vector3:
	return Vector3(hero_at.x - 0.8 * HH, clampf(HH * 0.85, 1.15, 2.4), hero_at.z - 0.15)

## your toy and Remy on their marks, Pip beside, all looking at `look`
func team_at(h_at: Vector3, r_at: Vector3, look: Vector3) -> void:
	put(hero_a, h_at, look)
	if roo:
		put(roo, r_at, look)
	pip_at(pip_by(h_at), look + Vector3(0, 0.6, 0), PIP_GLOW)

## between your toy's head and Pip (two-shot look point)
func two(h_at: Vector3) -> Vector3:
	return (h_at + Vector3(0, HH * 0.72, 0)).lerp(pip_by(h_at), 0.5)

## a gust off the sea: every lantern swings harder for a moment, the boards creak
func gust(k := 2.6, dur := 1.6) -> void:
	for L in lamps:
		var t: Tween = tw(L)
		t.tween_property(L, "sway", k, 0.35).set_trans(Tween.TRANS_SINE)
		t.tween_property(L, "sway", 1.0, dur).set_trans(Tween.TRANS_SINE)
	p.sfx_file(CREAK, randf_range(0.85, 1.05), 0.22)

## a minnow leaps out of the sea from `from` to `to` (both at sea level), splash out and in
func minnow_leap(m, from: Vector3, to: Vector3, dur := 0.85, h := 0.95) -> void:
	m.place(Vector3(from.x, WY - 0.2, from.z))
	m.face(Vector3(to.x, WY, to.z))
	var t: Tween = tw(m)
	t.tween_property(m, "at", Vector3(to.x, WY - 0.2, to.z), dur).set_trans(Tween.TRANS_LINEAR)
	m.hop(h, dur)
	_splash(Vector3(from.x, WY + 0.01, from.z), 0.8)
	p.sfx_file(FLICK, randf_range(0.9, 1.15), 0.4)
	var t2: Tween = tw(m)
	t2.tween_interval(dur * 0.92)
	t2.tween_callback(func():
		_splash(Vector3(to.x, WY + 0.01, to.z), 0.65)
		p.sfx_file(SPLASH, randf_range(1.3, 1.6), 0.28)
		m.visible = false)

func _splash(at: Vector3, s: float) -> void:
	var sp = splashes[0]
	splashes.push_back(splashes.pop_front())
	sp.global_position = at
	sp.go(s)

## one heavy stomp: squash down, the deck thumps, the lanterns jolt
func stomp() -> void:
	srock.pose_to({"p_squash": -0.08, "p_lean": 0.15}, 0.08, 0.06, 0.16)
	p.sfx_file(STOMP, randf_range(0.55, 0.65), 0.45)
	for L in lamps:
		if L.global_position.distance_to(srock.global_position) < 7.0:
			var t: Tween = tw(L)
			t.tween_property(L, "sway", 2.2, 0.1)
			t.tween_property(L, "sway", 1.0, 0.8)

## the Shadow Rockfish stomps from where he is to `to` in `dur` (a stomp every 0.45 s)
func patrol(to: Vector3, dur: float, ev: Array, t0: float) -> void:
	ev.append([t0, func(): srock.walk_to(to, dur)])
	var k := 0.0
	while k < dur - 0.1:
		ev.append([t0 + k + 0.1, func(): stomp()])
		k += 0.45

func eyes_flare() -> void:
	for e in rock_eyes:
		var t: Tween = tw(e)
		t.tween_property(e, "scale", Vector3(0.8, 1.6, 1.3), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(e, "scale", Vector3(0.55, 1.1, 0.88), 0.45)

## the Shadow Twin's eyes: a restless purple flicker, like a lamp guttering (loops all shot)
func bass_eyes_flicker() -> void:
	if bass_eyes.is_empty():
		return
	var em: StandardMaterial3D = bass_eyes[0].material_override
	var hm: StandardMaterial3D = null
	for c in bass_eyes[0].get_parent().get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is QuadMesh:
			hm = (c as MeshInstance3D).material_override
	var hot := Color(2.2, 1.0, 3.2)
	var halo := Color(0.75, 0.35, 1.0, 0.6)
	var t: Tween = tw(sbass)
	t.set_loops()
	for k in [[0.5, 1.0], [0.05, 0.3], [0.06, 0.95], [0.35, 0.8], [0.07, 0.2], [0.1, 1.0], [0.8, 0.9], [0.05, 0.35], [0.12, 1.0]]:
		var d: float = k[0]
		var v: float = k[1]
		t.tween_property(em, "albedo_color", Color(hot.r * v, hot.g * v, hot.b * v), d)
		if hm:
			t.parallel().tween_property(hm, "albedo_color", Color(halo.r, halo.g, halo.b, halo.a * v), d)

func bass_eyes_flare() -> void:
	for e in bass_eyes:
		var t: Tween = tw(e)
		t.tween_property(e, "scale", BASS_EYE * 1.5, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(e, "scale", BASS_EYE, 0.5)

## where he really is: while he walks, the Fighter carries its model forward on the odometer and
## the node lags behind, so his `at` mark is the place to look
func rock_at() -> Vector3:
	return srock.get_parent().to_global(srock.at)

func rock_head() -> Vector3:
	return rock_at() + Vector3(0, ROCK_H * 0.82, 0)

func bark() -> void:
	var dog = hero_a if hero == "roo" else roo
	if dog == null:
		return
	dog.hop(0.12, 0.22)
	dog.pose_to({"p_jaw": 0.8, "p_head": 0.2, "p_lean": 0.2, "p_tail": 1.0}, 0.08, 0.18, 0.15)
	p.sfx_file(BARK, 1.05, 0.5)

# ------------------------------------------------------------------ shots

func shots(_pl) -> Array:
	var S := []
	var cut_in := {"kind": "cut"}

	# 1. Music only. WIDE from low over the sea: the pier at nightfall, lanterns swaying, the
	#    lighthouse beam far off; waves slap the posts. CLOSER: minnows hop out of the water.
	var s1 := {"n": 1, "in": {"kind": "dip", "dur": 0.4, "open": 1.6},
		"setup": func():
			clear_stage(),
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.5},
		"cam": {"from": {"pos": Vector3(-10.5, 0.35, 13.5), "look": Vector3(-1.5, 1.7, -7.0), "fov": 44.0},
			"to": {"pos": Vector3(-8.0, 0.75, 10.2), "look": Vector3(-1.0, 1.6, -7.0), "fov": 40.0},
			"move": 4.4, "ease": "inout"},
		"ev": [
			[0.6, func():
				title_card(2.6)
				p.sfx_file(SPARKLE, 0.9, 0.4)],
			[0.9, func():
				gust(2.2, 2.0)
				p.sfx_file(SPLASH, 0.6, 0.25)],
			[2.6, func(): p.sfx_file(SPLASH, 0.55, 0.22)],
			[3.6, func(): minnow_leap(minnows[0], Vector3(-8.6, 0, 6.0), Vector3(-7.4, 0, 5.6), 0.8, 0.85)],
			[5.0, func(): minnow_leap(minnows[1], Vector3(-6.2, 0, 6.6), Vector3(-5.0, 0, 6.0), 0.9, 1.05)],
			[5.45, func(): minnow_leap(minnows[2], Vector3(-7.2, 0, 7.6), Vector3(-8.2, 0, 7.0), 0.75, 0.8)],
			[6.2, func(): p.sfx_file(BLIP, 1.2, 0.3)],
			[6.6, func(): p.sfx_file(SPLASH, 0.6, 0.22)],
		],
		"len": 7.6, "line": false}
	# CLOSER on the water as the minnows jump, the lanterns behind them
	cut(s1, 4.6, {"from": {"pos": Vector3(-3.6, 0.15, 11.4), "look": Vector3(-6.3, WY + 0.6, 6.2), "fov": 44.0},
		"to": {"pos": Vector3(-3.8, 0.2, 11.0), "look": Vector3(-6.3, WY + 0.65, 6.2), "fov": 42.0}, "move": 3.0, "ease": "inout"})
	S.append(s1)

	# 2. The guard post: LOW over the team's shoulders, the Shadow Rockfish stomps his beat in
	#    front of the barrier. LOW CLOSE as he passes; REACTION. "Hey! That's not our Rockfish!"
	#    He wheels round at the end of his beat, glares, and stomps back.
	var s2 := {"n": 2, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at(HERO2, ROO2, GUARD_LOOK)
			put(srock, ROCK_A, ROCK_B),
		"cam": {"from": {"pos": HERO2 + Vector3(0.8 * KF, 1.4 + 0.9 * KF, 2.7 * KF), "look": Vector3(0.0, 0.9, -4.4), "fov": 42.0},
			"to": {"pos": HERO2 + Vector3(0.65 * KF, 1.35 + 0.9 * KF, 2.4 * KF), "look": Vector3(0.0, 0.9, -4.4), "fov": 40.0},
			"move": 2.4, "ease": "inout"},
		"ev": [],
		"line_at": 4.9, "hold": hold_for(2, 2.6)}
	patrol(ROCK_B, 3.0, s2.ev, 0.3)
	s2.ev.append([0.5, func(): p.sfx_file(BLUB, 0.7, 0.3)])
	# LOW CLOSE on him as he passes (the camera down on the boards, his feet thumping by)
	cut(s2, 2.5, {"from": {"pos": Vector3(3.0, 0.5, -2.6), "look": func(): return rock_head() + Vector3(0, -0.45, 0), "fov": 42.0},
		"to": {"pos": Vector3(3.05, 0.48, -2.75), "look": func(): return rock_head() + Vector3(0, -0.4, 0), "fov": 40.0}, "move": 0.8, "ease": "inout"})
	# REACTION: the team ducks; Pip bounces up
	cut(s2, 3.6, {"from": {"pos": two(HERO2) + Vector3(0.55 * KF, -0.25, -2.3 * KF), "look": two(HERO2) + Vector3(0, 0.02, 0), "fov": 38.0},
		"to": {"pos": two(HERO2) + Vector3(0.5 * KF, -0.25, -2.15 * KF), "look": two(HERO2) + Vector3(0, 0.04, 0), "fov": 37.0}, "move": 0.6, "ease": "out"})
	s2.ev.append([3.7, func():
		if hero == "rockfish":
			# his own Shadow Twin: Rockfish doesn't duck, he leans in and glares
			hero_a.pose_to({"p_lean": 0.2, "p_jaw": 0.35, "p_head": -0.12}, 0.18)
		else:
			hero_a.pose_to({"p_lean": -0.18, "p_squash": -0.06, "p_head": 0.1}, 0.18)
		pip.face(rock_at() + Vector3(0, 1.0, 0))
		tw(pip).tween_property(pip, "worry", 0.7, 0.2)])
	pip_bounce(4.3, s2.ev, 0.14)
	if hero == "rockfish":
		# "Hey, that's your Shadow Twin, Rockfish!": Pip turns to him as the line starts
		s2.ev.append([4.75, func(): pip_turn(HERO2 + Vector3(0, HH * 0.75, 0), 0.3)])
	after_line(s2, 0.1, func(): tw(pip).tween_property(pip, "worry", 0.3, 0.3))
	# he wheels round at the end of his beat and glares their way
	cut_after_line(s2, 0.3, {"from": {"pos": Vector3(1.0, 0.9, -1.6), "look": func(): return rock_head(), "fov": 34.0},
		"to": {"pos": Vector3(0.9, 0.88, -1.75), "look": func(): return rock_head() + Vector3(0, 0.03, 0), "fov": 32.0}, "move": 2.2, "ease": "inout"})
	after_line(s2, 0.4, func():
		wind_turn(srock, HERO2 + Vector3(0, 1, 0), 0.4)
		srock.pose_to({"p_lean": 0.25, "p_jaw": 0.5, "p_head": -0.15}, 0.2, 0.7, 0.4))
	after_line(s2, 0.75, func():
		eyes_flare()
		p.sfx_file(GULP, 0.6, 0.45))
	after_line(s2, 1.6, func():
		srock.walk_to(ROCK_A, 3.0)
		stomp())
	after_line(s2, 2.05, func(): stomp())
	S.append(s2)

	# 3. ABOVE the open, empty treasure chest; the lid creaks in the wind. CLOSE on the gold coin
	#    with the Hunter's star; it glints. LOW over the water, back at the team at the edge, the
	#    pirate hat bobbing past. "That's Crookhook's hat! He tried to steal the hunter's
	#    treasure, and got caught in a net!"
	var CH: Vector3 = arena.chest_at
	var s3 := {"n": 3, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at(HERO3, ROO3, CH)
			if hat:
				hat.at = HAT_FROM
				hat.visible = true,
		"cam": {"from": {"pos": CH + Vector3(0.45, 1.55, 1.25), "look": CH + Vector3(0, 0.2, 0), "fov": 40.0},
			"to": {"pos": CH + Vector3(0.35, 1.35, 1.0), "look": CH + Vector3(0, 0.2, 0), "fov": 36.0},
			"move": 2.2, "ease": "inout"},
		"ev": [
			[0.3, func():
				# the wind lifts the lid a little and lets it fall back, creaking
				var t: Tween = tw(chest)
				t.tween_property(chest, "lid", 2.08, 0.7).set_trans(Tween.TRANS_SINE)
				t.tween_property(chest, "lid", 1.92, 0.9).set_trans(Tween.TRANS_SINE)
				gust(2.0, 1.4)
				p.sfx_file(CREAK, 0.8, 0.4)],
			[0.5, func():
				if hat:
					tw(hat).tween_property(hat, "at", HAT_TO, 10.0).set_trans(Tween.TRANS_LINEAR)],
			[2.6, func():
				var t: Tween = tw(coin)
				t.tween_property(coin, "shine", 1.0, 0.15).set_trans(Tween.TRANS_SINE)
				t.tween_property(coin, "shine", 0.0, 0.6)
				p.sfx_file(SPARKLE, 1.3, 0.4)],
		],
		"line_at": 4.9, "hold": hold_for(3, 1.8)}
	# CLOSE on the coin
	cut(s3, 2.2, {"from": {"pos": COIN_AT + Vector3(0.38, 0.32, 0.46), "look": COIN_AT + Vector3(0, 0.02, 0), "fov": 30.0},
		"to": {"pos": COIN_AT + Vector3(0.3, 0.26, 0.38), "look": COIN_AT + Vector3(0, 0.02, 0), "fov": 28.0}, "move": 1.2, "ease": "inout"})
	if hat:
		# LOW over the water looking back at the team, the hat bobbing past in front
		# (from x -5: the corner piling sits in the gap between your toy and Roo, below their chests)
		cut(s3, 3.6, {"from": {"pos": Vector3(-5.0, 0.3, 8.1 + 1.6 * (KF - 1.0)), "look": Vector3(-4.5, 0.1 + 0.35 * (KF - 1.0), 4.0), "fov": 50.0},
			"to": {"pos": Vector3(-5.05, 0.3, 7.95 + 1.6 * (KF - 1.0)), "look": Vector3(-4.5, 0.15 + 0.35 * (KF - 1.0), 4.0), "fov": 49.0}, "move": 0.6, "ease": "out"})
		s3.ev.append([3.7, func():
			var hp := Vector3(hat.at.x + 1.2, WY, hat.at.z)
			hero_a.face(hp)
			if roo:
				roo.face(hp)
			pip.face(hp)])
		pip_point(4.2, s3.ev, Vector3(-5.2, WY + 0.1, 5.35))
	else:
		# as Crookhook: from behind the chest, its open lid in front, back at the team
		cut(s3, 3.6, {"from": {"pos": CH + Vector3(-0.6, 1.0, -1.5), "look": two(HERO3) + Vector3(0, -0.4, 0), "fov": 40.0},
			"to": {"pos": CH + Vector3(-0.55, 0.98, -1.4), "look": two(HERO3) + Vector3(0, -0.38, 0), "fov": 39.0}, "move": 0.6, "ease": "out"})
		pip_point(4.2, s3.ev, CH + Vector3(0, 0.5, 0))
	after_line(s3, 0.2, func():
		# your toy looks from the hat to the chest and back: so the Hunter took it all
		wind_turn(hero_a, CH, 0.4)
		if roo:
			roo.face(CH)
			roo.pose_to({"p_head": -0.2, "p_tail": 0.0}, 0.2, 0.6, 0.3))
	after_line(s3, 0.9, func(): hero_a.pose_to({"p_head": -0.18, "p_lean": 0.05}, 0.2, 0.5, 0.3))
	S.append(s3)

	# 4. LOW behind three shadow Bubble Crabs: they clack and blow bubbles at Pip. CLOSE on Pip:
	#    a bump... pop! "Ha! Pop! Okay. Focus." Pip shakes it off and looks down the pier.
	var P4: Vector3 = pip_by(HERO3)
	var crab_at := [CRAB_C, CRAB_C + Vector3(0.6, 0, -0.45), CRAB_C + Vector3(0.5, 0, 0.55)]
	var bub_to := [P4 + Vector3(0.42, 0.05, 0.08), P4 + Vector3(0.55, 0.32, -0.2), P4 + Vector3(0.35, -0.22, 0.32), P4 + Vector3(0.7, 0.18, 0.3), P4 + Vector3(0.6, -0.1, -0.35)]
	var s4 := {"n": 4, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at(HERO3, ROO3, CRAB_C)
			pip.face(CRAB_C)
			for i in 3:
				var c = crabs[i]
				c.place(crab_at[i])
				c.face(P4),
		"cam": {"from": {"pos": CRAB_C + Vector3(1.75, 0.5, 1.45), "look": CRAB_C.lerp(P4, 0.5) + Vector3(0, -0.15, 0), "fov": 46.0},
			"to": {"pos": CRAB_C + Vector3(1.6, 0.5, 1.3), "look": CRAB_C.lerp(P4, 0.5) + Vector3(0, -0.12, 0), "fov": 44.0},
			"move": 1.6, "ease": "inout"},
		"ev": [
			[0.3, func():
				for c in crabs:
					c.giggle(2)
				p.sfx_file(CLACK, 1.0, 0.45)],
		],
		"line_at": 3.5, "hold": hold_for(4, 1.8)}
	for i in 5:
		var k := i
		s4.ev.append([0.55 + 0.32 * i, func():
			var b = bubbles[k]
			var c = crabs[k % 3]
			_bubble_reset(b)
			b.visible = true
			var from: Vector3 = c.global_position + Vector3(0, CRAB_H * 0.45, 0)
			b.global_position = from
			b.scale = Vector3.ONE * 0.2
			var t: Tween = tw(b)
			t.set_parallel(true)
			t.tween_property(b, "global_position", bub_to[k], 1.3 + 0.1 * k).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.tween_property(b, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			c.hop(0.05, 0.16)
			p.sfx_file(BLOOP, randf_range(1.0, 1.35), 0.35)])
	s4.ev.append([1.2, func(): pip_turn(bub_to[0], 0.3)])
	# CLOSE on Pip in the bubbles
	cut(s4, 2.0, {"from": {"pos": P4 + Vector3(1.15, -0.05, 1.35), "look": P4 + Vector3(0.25, 0.0, 0), "fov": 34.0},
		"to": {"pos": P4 + Vector3(1.05, -0.05, 1.25), "look": P4 + Vector3(0.25, 0.0, 0), "fov": 33.0}, "move": 0.6, "ease": "out"})
	s4.ev.append([2.5, func():
		# a curious little bump into the nearest one
		var home: Vector3 = pip.at
		var t: Tween = tw(pip)
		t.tween_property(pip, "at", home + (bub_to[0] - home) * 0.55, 0.16).set_trans(Tween.TRANS_SINE)
		t.tween_property(pip, "at", home, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)])
	s4.ev.append([2.66, func():
		bubbles[0].pop()
		_sparkle_at(bub_to[0])
		p.sfx_file(POP, 1.2, 0.6)
		pip.hop(0.12, 0.28)])
	after_line(s4, 0.1, func():
		# shake it off: a quick spin, the other bubbles pop, eyes down the pier
		tw(pip).tween_property(pip, "spin", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
		for i in range(1, 5):
			var b = bubbles[i]
			var t: Tween = tw(b)
			t.tween_interval(0.06 * i)
			t.tween_callback(func(): b.pop())
		p.sfx_file(POP, 1.5, 0.35))
	cut_after_line(s4, 0.45, {"from": {"pos": two(HERO3) + Vector3(1.4 * KF, -0.2, -1.9 * KF), "look": two(HERO3), "fov": 38.0},
		"to": {"pos": two(HERO3) + Vector3(1.3 * KF, -0.2, -1.8 * KF), "look": two(HERO3), "fov": 37.0}, "move": 1.4, "ease": "inout"})
	after_line(s4, 0.6, func():
		pip.spin = 0.0
		pip_turn(arena.bass_at + Vector3(0, 1.2, 0), 0.35)
		wind_turn(hero_a, arena.bass_at, 0.45))
	S.append(s4)

	# 5. Down the narrow pier from behind the barrier: the lanterns to the end and, under the last
	#    one, an old fish's silhouette. CLOSER: Bassford's Shadow Twin, glossy-dark, eyes
	#    flickering purple. "That's not William Bassford! The real one sees everything that happens
	#    on this pier." (as Bassford: "Hey, that's your Shadow Twin, Bassford! Let's pop it!")
	#    TWO-SHOT; they square up; swell; fade.
	var BA: Vector3 = arena.bass_at
	var s5 := {"n": 5, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at(HERO5, HERO5 + Vector3(1.2, 0, 0.45), BA)
			# watching the open sea until it turns on the team
			put(sbass, BA, BA + Vector3(6.0, 0, 1.2))
			sbass.pose_to({"p_head": 0.0}, 0.01)
			bass_eyes_flicker()
			# the close-up's turn leaves the head three-quarters on, and the far eye (on the far side
			# of the sculpted, turned head) would peek past the silhouette as a purple dot; the near
			# eye carries the close-up, and the far one comes back for the cut away (tester, Dec 3)
			_far_eye(false)
			end_lamp.sway = 0.6,
		"music": {"track": MUSIC, "fade": 2.0, "vol": 0.42, "at": 0.0},
		"cam": {"from": {"pos": Vector3(-1.05, 1.05, -3.2), "look": Vector3(-0.6, 1.25, -14.0), "fov": 44.0},
			"to": {"pos": Vector3(-1.0, 1.25, -4.6), "look": Vector3(0.0, 1.0, -14.2), "fov": 38.0},
			"move": 3.2, "ease": "inout"},
		"ev": [
			[0.4, func(): gust(1.8, 2.0)],
			[1.6, func(): p.sfx_file(SPLASH, 0.55, 0.2)],
		],
		"line_at": 5.0, "hold": hold_for(5, 2.8)}
	# CLOSER at the end of the pier: the Shadow Twin on the left third under the last lantern's
	# glow, the open sea and the harbour town behind it; it turns from the sea to face the deck
	# (and us). Shot from the mouth of the landing, just off the bait shack's front corner,
	# looking out past it to the north-east, so the shack stays out of frame at any width (16:9
	# to a wide phone): no wall edge splitting the picture behind the fish, only the crates and
	# the lantern post in the shadows at its shoulder.
	cut(s5, 3.4, {"from": {"pos": BA + CU5_FROM, "look": BA + CU5_LOOK, "fov": CU5_FOV + 1.0},
		"to": {"pos": BA + CU5_POS, "look": BA + CU5_LOOK, "fov": CU5_FOV}, "move": 1.0, "ease": "inout"})
	s5.ev.append([4.0, func():
		# one slow turn from the sea toward the deck (and the camera): it's seen them. The eyes flare.
		# the body squares up to the camera; the bass's head is sculpted turned to its left, so
		# the face ends three-quarters on, both eyes in view
		var y1: float = sbass._near(sbass.yaw_to(sbass.at, BA + Vector3(CU5_POS.x, 0.0, CU5_POS.z)))
		tw(sbass).tween_property(sbass, "yaw", y1, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		sbass.pose_to({"p_head": 0.25, "p_tail": 0.4}, 0.8, 1.2, 0.8)
		bass_eyes_flare()
		p.sfx_file(GLOOM_REV, 0.9, 0.3)])
	# TWO-SHOT on your toy and Pip
	cut_after_line(s5, 0.3, {"from": {"pos": two(HERO5) + Vector3(0.9 * KF, -0.15, -2.2 * KF), "look": two(HERO5), "fov": 38.0},
		"to": {"pos": two(HERO5) + Vector3(0.8 * KF, -0.15, -2.0 * KF), "look": two(HERO5), "fov": 36.0}, "move": 2.4, "ease": "inout"})
	after_line(s5, 0.3, func(): _far_eye(true))
	after_line(s5, 0.5, func():
		hero_a.face(pip.global_position)
		pip_turn(HERO5 + Vector3(0, HH * 0.8, 0)))
	after_line(s5, 1.1, func():
		if hero == "bass":
			# let's pop it: Bassford puffs up, ready
			hero_a.hop(0.1, 0.26)
			hero_a.pose_to({"p_lean": 0.22, "p_jaw": 0.6, "p_head": -0.12, "p_tail": 0.8}, 0.14, 0.5, 0.3)
		else:
			hero_a.pose_to({"p_head": -0.2, "p_lean": 0.12}, 0.14, 0.4, 0.25)
		p.sfx_file(SPARKLE, 1.1, 0.3)
		bark()
		pip.hop(0.1, 0.3))
	after_line(s5, 1.5, func():
		wind_turn(hero_a, BA, 0.45)
		pip.face(BA + Vector3(0, 1.2, 0))
		p.music_level(0.85, 0.8))
	after_line(s5, 1.8, func():
		p.music_stop(1.8)
		p.fade_to(1.0, 1.4))
	S.append(s5)
	return S

## a little puff of sparkle where a bubble popped
func _sparkle_at(at: Vector3) -> void:
	var s = Props.Shard.new()
	p.world.add_child(s)
	s.gem.visible = false
	s.scale = Vector3.ONE * 0.4
	s.global_position = at
	# not a film-owned tween, so the puff always finishes and frees itself
	var t: Tween = s.create_tween()
	t.tween_interval(0.45)
	t.tween_callback(s.queue_free)

func _far_eye(on: bool) -> void:
	if bass_eyes.size() >= 2:
		(bass_eyes[1] as Node3D).visible = on

## the far eye's halo (the bass's head is turned, so its second eye sits round the side, right
## behind the silhouette from the close-up's camera): hidden, so it never floats past the head's
## edge (tester, Dec 3). From this camera its glow adds nothing; the near eye's halo carries it.
func _tuck_far_halo() -> void:
	if bass_eyes.size() < 2:
		return
	var quads: Array = []
	for c in bass_eyes[1].get_parent().get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is QuadMesh:
			quads.append(c)
	if quads.size() >= 2:
		(quads[1] as MeshInstance3D).visible = false
