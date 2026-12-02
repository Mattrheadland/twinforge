## Chapter 5 arrival, "The Haunted Forest" (locked script scene ch5, four shots), in the Style A
## film look. Plays in place of the ch5 story card (Arrival.play from board_game._story_card).
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##  1. (music only) Under the chapter title: moonlight through the dead oak. Two NETS hang high in
##     its branches with toys curled up inside (they wriggle). The camera drifts down the glowing
##     carved face to the roots: three Jitterbones rattle, and behind them a dark tree shape stands
##     very still.
##  2. WIDE from behind the team, looking up: the nets above, that dark tree below. The nets
##     wriggle; your toy and Remy look up. FRONT on your toy with Pip on its shoulder: Pip turns,
##     bounces, points.  PIP: Jack-Knife and Big Bad Wolfgang are up there!  (playing as Jack-Knife:
##     "Big Bad Wolfgang is up there!"; as Wolfgang: "Jack-Knife is up there!")  Back WIDE: the dark
##     tree CREAKS, leans in, its eyes light up (a glossy-dark Spooky Tree, the Shadow Twin); your toy
##     gulps. LOW on the tree as it creaks again, the Jitterbones clacking at its feet.
##  3. Music out. On Wolfgang's net: a long HOWL, head thrown back, the net shaking. WIDE on the
##     team: everyone jumps. TWO-SHOT:  PIP: That's Wolfgang. He's not bad. I think?  Pip's little
##     shrug; back on the net, Wolfgang gives a sheepish wave. (Skipped when playing as Wolfgang.)
##  4. Music swells. The camera CRANES UP from behind the team, past the nets, past the treetops:
##     far off, a path of little lanterns climbs a mountain into storm clouds (lightning), a dark
##     bridge of dead star-lights arcs off the top, and far off at its end the purple rip into the
##     Gloom glows. Fade.
##
## The acting is timed to each shot's start or to the END of its line (arrival_set.after_line),
## never to a word inside a line, so the words can be rewritten and re-recorded
## (tools/cine_voice.py ch5) without re-staging.
##
## Casting by the toy you play as: Remy walks with the team unless you ARE Remy. Jack-Knife hangs in
## the left net and Wolfgang in the right one, unless you play as one of them: then that net is
## gone and only the other toy is caught (the script's variants). The world is the game's own
## Haunted Forest with the nets and the far view added (cine/sets/haunted_forest_film.gd).
##
## Readability on a phone (from the first ch4 renders): every subject gets its own soft key light
## (the night look alone read too dark), Pip rides at half size and half glow so it stays smaller
## than the hero, and the camera stays 2 to 4 m off the toys so they are framed whole.
extends "res://cine/styles/arrival_set.gd"

const VILLAIN := preload("res://cine/shaders/shadow_villain.gdshader")
const HOWL := "res://audio/moves/howl.mp3"
const WHINE := "res://audio/moves/wolf-yowl.mp3"
const CREAK := "res://audio/moves/tree-creak.mp3"
const RATTLE := "res://audio/moves/bone-rattle.mp3"
const CLACK := "res://audio/moves/jitterbones-clack.mp3"
const SCATTER := "res://audio/moves/bones-scatter.mp3"
const BUMP := "res://audio/moves/jackknife-bonk.mp3"
const THUNDER := "res://audio/sfx/boom.mp3"
const MOON := Color(0.74, 0.82, 1.0)
const GLOOM := Color(0.62, 0.3, 1.0)
const FAR_CAM := Vector3(0.5, 11.5, -6.0)   # where the crane ends (the set lays the far view out for it)
const FAR_LOOK := Vector3(6.0, 14.5, -55.0)
const PIP_SCALE := 0.5      # Pip's star is 0.4 m across at scale 1: half that next to a 0.72 m toy
const PIP_GLOW := 0.5
const EYE_AT := Vector3(0, 0.81, 0.165)   # a Jitterbones' eyes (board minion units, head front)

# marks on the forest floor (x, z); their heights come from the arena's ground at build
const HERO_XZ := Vector2(0.25, -2.6)
const TREE_XZ := Vector2(0.7, -7.0)
const BONES_XZ := [Vector2(-0.35, -6.1), Vector2(1.85, -6.5), Vector2(-2.15, -6.3)]
# F: the team's facing (toward the dark tree and the oak, flat); RIGHT: its right side
const F := Vector3(0.1017, 0.0, -0.9948)
const RIGHT := Vector3(0.9948, 0.0, 0.1017)

var hero_a
var remy_a                 # Remy (your toy itself when playing as Remy)
var tree_s                 # the glossy-dark Spooky Tree (Shadow Twin)
var tree_eyes: Array = []
var jk_net                 # Jack-Knife in the left net (null when you play as Jack-Knife)
var wolf_net               # Wolfgang in the right net (null when you play as Wolfgang)
var bones: Array = []      # three Jitterbones (Props.Critter)
var key: OmniLight3D       # soft moonlight on the team
var net_key: OmniLight3D   # soft moonlight on the nets
var under: OmniLight3D     # the tree's violet underglow (on once its eyes open)

# marks, worked out once the forest is built (dress)
var H := Vector3.ZERO      # your toy
var REMY := Vector3.ZERO
var PIP := Vector3.ZERO    # Pip on your toy's right shoulder
var TWO := Vector3.ZERO    # between your toy's face and Pip
var TREE := Vector3.ZERO
var NA := Vector3.ZERO     # the middle of each net
var NB := Vector3.ZERO
var NETS := Vector3.ZERO   # the middle of the nets that are showing
var BONES: Array = []

func _init() -> void:
	ARENA_ID = "haunted-forest"
	ARENA_SCRIPT = "res://cine/sets/haunted_forest_film.gd"

func _floor(xz: Vector2) -> Vector3:
	return Vector3(xz.x, arena.ground_y(xz.x, xz.y), xz.y)

func dress() -> void:
	H = _floor(HERO_XZ)
	REMY = _floor(Vector2(H.x, H.z) - Vector2(RIGHT.x, RIGHT.z) * 0.55 - Vector2(F.x, F.z) * 0.15)
	PIP = H + RIGHT * 0.2 + Vector3(0, 0.62, 0)
	TWO = H + RIGHT * 0.1 + Vector3(0, 0.56, 0)
	TREE = _floor(TREE_XZ)
	BONES = []
	for b: Vector2 in BONES_XZ:
		BONES.append(_floor(b))
	hero_a = add_hero(0.72)
	remy_a = hero_a if hero == "roo" else add_toy("remy", "roo", 0.62)
	tree_s = shadow_toy("shadow_tree", "tree", 1.15)
	_villain(tree_s)
	# its eyes over the carved ones (spooky-tree: the face is on the trunk's front, +X in model
	# units, the glowing eye holes at about y 1.25, z +-0.1)
	tree_eyes = glow_eyes_on_bone(tree_s, "chest", [Vector3(0.29, 1.25, -0.1), Vector3(0.29, 1.25, 0.1)], 0.05)
	jk_net = null if hero == "jackknife" else add_toy("jk_net", "jackknife", 0.5)
	wolf_net = null if hero == "wolfgang" else add_toy("wolf_net", "wolfgang", 0.5)
	arena.show_net(0, jk_net != null)
	arena.show_net(1, wolf_net != null)
	NA = arena.net_center(0)
	NB = arena.net_center(1)
	if jk_net != null and wolf_net != null:
		NETS = (NA + NB) * 0.5
	else:
		NETS = NA if jk_net != null else NB
	for i in 3:
		bones.append(shadow_critter("bones", 0.42, EYE_AT, 0.07))
	pip.scale = Vector3.ONE * PIP_SCALE

## The board's Shadow Twin look glows lavender all over on a rigged toy in Compatibility; a villain
## gets the near-black glossy body with a thin violet rim (as shadow Remy in the ch1 film).
func _villain(a) -> void:
	var rm := ShaderMaterial.new()
	rm.shader = VILLAIN
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_overlay == ShadowLook.material():
			(mi as MeshInstance3D).material_overlay = rm

## The night look read too dark on a phone in the first ch4 renders: lift the exposure and the
## ambient a little, and give the team, the nets and the tree each a soft light of their own.
func style_light() -> void:
	var env: Environment = arena.env
	env.tonemap_exposure = 1.3
	env.ambient_light_color = Color(0.4, 0.45, 0.85)
	env.ambient_light_energy = 0.75
	arena.sun.light_energy = 1.2
	key = _omni(MOON, 1.5, 5.5, H + RIGHT * 1.0 + Vector3(0, 1.9, 0) - F * 1.4)
	net_key = _omni(MOON, 1.8, 5.0, NETS + Vector3(0, 0.6, 0) - F * 2.4)
	var toward := H - TREE
	toward.y = 0.0
	under = _omni(GLOOM, 0.0, 2.6, TREE + toward.normalized() * 0.6 + Vector3(0, 0.25, 0))

func _omni(col: Color, e: float, rng_m: float, pos: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.omni_range = rng_m
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	l.position = pos
	p.world.add_child(l)
	return l

# ------------------------------------------------------------------ staging helpers

## everything off stage before a shot shows its own
func clear_stage() -> void:
	kill_tweens()
	for a in [hero_a, remy_a, tree_s]:
		a.visible = false
		a.p_tremble = 0.0
	for a in [jk_net, wolf_net]:
		if a != null:
			a.visible = false
	for c in bones:
		c.visible = false
	pip.visible = false
	pip.scale = Vector3.ONE * PIP_SCALE
	for i in 2:
		arena.set_swing(i, 0.0)
		arena.wobble(i, 0.0)
	arena.far_view(false)
	_tree_eyes(0.0)
	under.light_energy = 0.0

## the team on its mark, facing the tree and the oak, Pip on your toy's right shoulder
func team_at() -> void:
	put(hero_a, H, H + F)
	if remy_a != hero_a:
		put(remy_a, REMY, REMY + F)
	pip_at(PIP, NETS, PIP_GLOW)
	pip.float_amt = 0.35    # riding a shoulder: only a little bob
	pip.light.omni_range = 1.6

## the caught toys curled up in their nets, the nets swaying a little on their ropes
func nets_up() -> void:
	for i in 2:
		var a = jk_net if i == 0 else wolf_net
		if a == null:
			continue
		put(a, arena.net_inside(i), H)
		a.pose_to({"p_squash": -0.06, "p_arm_out": 0.45, "p_head": 0.12, "p_tremble": 0.12}, 0.01)
		var t: Tween = tw(arena).set_loops()
		var ph := 0.07 if i == 0 else -0.05
		t.tween_method(_swing.bind(i), -ph, ph, 1.3 + i * 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_method(_swing.bind(i), ph, -ph, 1.3 + i * 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## swing net i to angle a, its toy moving with it
func _swing(a: float, i: int) -> void:
	arena.set_swing(i, a)
	var toy = jk_net if i == 0 else wolf_net
	if toy != null:
		toy.at = arena.net_inside(i)

## the toys in the nets struggle: the net bulges, the toy wriggles (and a muffled bump)
func wriggle(i: int, w := 0.8, dur := 1.2) -> void:
	var toy = jk_net if i == 0 else wolf_net
	if toy == null:
		return
	var t: Tween = tw(arena)
	t.tween_method(_wob.bind(i), 0.0, w, dur * 0.25)
	t.tween_method(_wob.bind(i), w, 0.0, dur * 0.75).set_trans(Tween.TRANS_SINE)
	toy.pose_to({"p_tremble": 0.5, "p_arm_out": 0.85, "p_squash": 0.06}, 0.15, dur * 0.6, 0.4)

## (tween_method passes the value first)
func _wob(w: float, i: int) -> void:
	arena.wobble(i, w)

func wriggle_all(w := 0.8, dur := 1.2) -> void:
	wriggle(0, w, dur)
	wriggle(1, w * 0.85, dur * 1.1)

## the three Jitterbones on their marks round the tree's feet, facing the team
func bones_up() -> void:
	for i in bones.size():
		var c = bones[i]
		c.place(BONES[i])
		c.face(H)

func rattle(gain := 0.6) -> void:
	p.sfx_file(RATTLE, 1.0, gain)
	for c in bones:
		c.giggle(4)

## the dark tree on its mark, facing the team, still
func tree_up(eyes: float) -> void:
	put(tree_s, TREE, H)
	tree_s.pose_to({"p_lean": 0.0, "p_arm_out": 0.0, "p_head": 0.0, "p_twist": 0.0}, 0.01)
	_tree_eyes(eyes)
	under.light_energy = 0.9 * eyes

func _tree_eyes(k: float) -> void:
	for e in tree_eyes:
		(e as Node3D).visible = k > 0.01
		(e as Node3D).scale = Vector3.ONE * maxf(0.01, k)

## the creak: the tree leans in, arms out, its eyes flaring open and the violet underglow rising
func creak(big := true) -> void:
	p.sfx_file(CREAK, 0.85 if big else 0.7, 0.85 if big else 0.6)
	tree_s.pose_to({"p_lean": 0.32 if big else 0.18, "p_arm_out": 0.75, "p_head": -0.15, "p_twist": 0.12}, 0.55, 1.4, 0.7)
	if big:
		var t: Tween = tw(tree_s)
		t.tween_method(_tree_eyes, 0.0, 1.4, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_method(_tree_eyes, 1.4, 1.0, 0.25)
		tw(under).tween_property(under, "light_energy", 1.2, 0.4)

## a camera set-up: from -> to (a slow push), `move` seconds
func shot(from_pos: Vector3, look: Vector3, fov: float, push := 0.05, move := 1.2, fov_to := -1.0) -> Dictionary:
	return {"from": {"pos": from_pos, "look": look, "fov": fov},
		"to": {"pos": from_pos.lerp(look, push), "look": look, "fov": fov_to if fov_to > 0.0 else fov - 1.5}, "move": move, "ease": "out"}

## WIDE from behind the team and to its right, low, looking up: the team lower left, the dark tree
## in the middle, the nets above it (framing checked against the 2.35 letterbox)
func wide_up() -> Dictionary:
	var pos := H - F * 3.8 + RIGHT * 1.4 + Vector3(0, 0.85, 0)
	return shot(pos, Vector3(0.9, H.y + 2.0, -8.6), 48.0, 0.03, 1.4)

## FRONT on your toy and Pip, looking a little up at them (2 m off)
func two_front() -> Dictionary:
	return shot(H + F * 1.9 + RIGHT * 0.7 + Vector3(0, 0.3, 0), TWO, 36.0, 0.04, 0.6)

func shots(_pl) -> Array:
	var S := []
	var cut_in := {"kind": "cut"}
	var hero_face := H + Vector3(0, 0.6, 0)

	# 1. Music only, under the chapter title. Moonlight through the dead oak: the two nets high in
	#    its branches with toys curled up inside, the carved face glowing below them. The nets
	#    wriggle. The camera drifts down the trunk to its roots: three Jitterbones rattle, and behind
	#    them a dark tree shape stands very still (its eyes still dark).
	var s1 := {"n": 1, "in": {"kind": "dip", "dur": 0.4, "open": 1.6},
		"setup": func():
			clear_stage()
			nets_up()
			bones_up()
			tree_up(0.0),
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.5},
		"cam": {"from": {"pos": Vector3(0.6, H.y + 2.2, -3.5), "look": NETS + Vector3(0, -0.3, 0), "fov": 44.0},
			"via": {"pos": Vector3(0.45, H.y + 1.7, -3.4), "look": Vector3(0.4, H.y + 2.4, -8.0)},
			"to": {"pos": Vector3(0.3, H.y + 1.1, -3.3), "look": Vector3(-0.15, H.y + 0.5, -6.6), "fov": 46.0},
			"move": 4.6, "ease": "inout"},
		"ev": [
			[0.7, func():
				title_card(2.0)
				p.sfx_file(SPARKLE, 0.9, 0.35)],
			[1.3, func():
				wriggle_all(0.7, 1.3)
				p.sfx_file(BUMP, 1.25, 0.2)],
			[3.6, func(): rattle(0.6)],
			[4.2, func(): p.sfx_file(CLACK, 1.1, 0.45)],
		],
		"len": 6.0, "line": false}
	S.append(s1)

	# 2. WIDE from behind the team, looking up: the nets wriggle; your toy and Remy look up. FRONT on
	#    your toy and Pip: Pip turns to it, bounces, points up. "Jack-Knife and Big Bad Wolfgang are
	#    up there!" Back WIDE: the dark tree CREAKS, leans in, its eyes flare open (violet light under
	#    it); your toy gulps, Pip goes worried. LOW on the tree as it creaks again; the Jitterbones
	#    clack at its feet.
	var s2 := {"n": 2, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at()
			nets_up()
			bones_up()
			tree_up(0.0),
		"cam": wide_up(),
		"ev": [
			[0.3, func():
				wriggle_all(0.8, 1.2)
				p.sfx_file(BUMP, 1.2, 0.25)],
			[0.7, func():
				hero_a.pose_to({"p_head": 0.35, "p_lean": -0.08}, 0.35)
				if remy_a != hero_a:
					remy_a.pose_to({"p_head": 0.3}, 0.35)],
			[1.45, func(): pip_turn(hero_face)],
		],
		"line_at": 2.6, "hold": hold_for(2, 2.6), "tap_after": 1.0}
	cut(s2, 1.2, two_front())
	pip_bounce(1.75, s2.ev, 0.08)
	pip_point(1.95, s2.ev, NETS)
	cut_after_line(s2, 0.2, wide_up())
	after_line(s2, 0.4, func():
		creak(true)
		pip_turn(TREE + Vector3(0, 0.9, 0), 0.25))
	after_line(s2, 0.75, func():
		gulp(hero_a)
		if remy_a != hero_a:
			remy_a.pose_to({"p_head": -0.2, "p_lean": -0.15, "p_tremble": 0.3}, 0.2, 1.0, 0.4)
		tw(pip).tween_property(pip, "worry", 0.8, 0.25))
	var toward := H - TREE
	toward.y = 0.0
	toward = toward.normalized()
	var side := Vector3(-toward.z, 0.0, toward.x)
	cut_after_line(s2, 1.35, shot(TREE + toward * 1.9 + side * 0.35 + Vector3(0, 0.3, 0), TREE + Vector3(0, 0.85, 0), 40.0, 0.06, 1.2))
	after_line(s2, 1.45, func():
		creak(false)
		for c in bones:
			c.hop(0.08, 0.2)
		p.sfx_file(CLACK, 1.0, 0.5))
	S.append(s2)

	# 3. Music out. On Wolfgang's net: a long HOWL, his head thrown back, the net shaking. WIDE on the
	#    team: everyone jumps (the Jitterbones scatter a step). TWO-SHOT: "That's Wolfgang. He's not
	#    bad. I think?" Pip's little shrug; back on the net, Wolfgang gives a sheepish wave and a
	#    small whine. (Not played as Wolfgang: the script skips this shot then.)
	var s3 := {"n": 3, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at()
			nets_up()
			bones_up()
			tree_up(1.0)
			pip.worry = 0.3,
		"music": {"stop": 0.3},
		"cam": shot(NB + Vector3(-0.7, -1.35, 3.0), NB, 34.0, 0.06, 1.8, 32.0),
		"ev": [
			[0.35, func():
				p.sfx_file(HOWL, 1.0, 0.9)
				if wolf_net != null:
					wolf_net.pose_to({"p_head": 0.6, "p_jaw": 0.75, "p_lean": -0.2, "p_arm_out": 0.3}, 0.3, 1.3, 0.4)
				wriggle(1, 0.5, 1.6)],
			[2.0, func():
				startle(hero_a, NB, 0.8)
				if remy_a != hero_a:
					startle(remy_a, NB, 0.8)
				pip_flinch(NB)
				p.sfx_file(SCATTER, 1.1, 0.35)
				for i in bones.size():
					var c = bones[i]
					var back: Vector3 = BONES[i] + (BONES[i] - H).normalized() * 0.15
					c.skitter(back, 0.4)],
			[3.25, func():
				pip_turn(hero_face)
				tw(pip).tween_property(pip, "worry", 0.6, 0.3)],
		],
		"line_at": 4.1, "hold": hold_for(3, 2.1), "tap_after": 1.0}
	cut(s3, 1.9, shot(H + F * 2.4 - RIGHT * 1.3 + Vector3(0, 0.6, 0), H + Vector3(-0.15, 0.42, 0), 42.0, 0.03, 0.5))
	cut(s3, 2.9, shot(TWO + F * 1.55 + RIGHT * 0.75 + Vector3(0, 0.05, 0), TWO, 34.0, 0.04, 0.6))
	after_line(s3, 0.15, func():
		# a little shrug: a bob, eyes wide; your toy tilts its head
		pip.hop(0.06, 0.25)
		tw(pip).tween_property(pip, "worry", 1.0, 0.2)
		hero_a.pose_to({"p_head": -0.1, "p_twist": 0.2}, 0.25, 0.8, 0.4))
	cut_after_line(s3, 0.45, shot(NB + Vector3(-0.45, -0.8, 2.1), NB + Vector3(0, -0.05, 0), 32.0, 0.04, 1.2))
	after_line(s3, 0.65, func():
		if wolf_net != null:
			# a sheepish wave: a paw up and down twice, head ducked
			var t: Tween = tw(wolf_net)
			t.tween_property(wolf_net, "p_arm_f", 0.9, 0.18)
			t.parallel().tween_property(wolf_net, "p_head", -0.15, 0.18)
			t.tween_property(wolf_net, "p_arm_f", 0.55, 0.16)
			t.tween_property(wolf_net, "p_arm_f", 0.9, 0.16)
			t.tween_property(wolf_net, "p_arm_f", 0.0, 0.35).set_delay(0.3)
			t.parallel().tween_property(wolf_net, "p_head", 0.0, 0.35)
		p.sfx_file(WHINE, 1.5, 0.22))
	S.append(s3)

	# 4. Music swells. The camera CRANES UP from behind the team, past the nets, past the treetops:
	#    far off, a path of little lanterns climbs a mountain into storm clouds (lightning), a dark
	#    bridge of dead star-lights arcs off the top, and far off at its end the purple rip into the
	#    Gloom glows. Fade.
	var start := H - F * 3.8 + RIGHT * 1.4 + Vector3(0, 0.85, 0)
	var s4 := {"n": 4, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at()
			nets_up()
			bones_up()
			tree_up(1.0)
			arena.far_view(true),
		"music": {"track": MUSIC, "fade": 1.0, "vol": 0.75},
		"cam": {"from": {"pos": start, "look": Vector3(0.9, H.y + 2.0, -8.6), "fov": 48.0},
			"via": {"pos": Vector3(0.4, H.y + 6.5, -3.5), "look": Vector3(2.0, 9.5, -28.0)},
			"to": {"pos": FAR_CAM, "look": FAR_LOOK, "fov": 50.0},
			"move": 5.4, "ease": "inout"},
		"ev": [
			[0.2, func():
				hero_a.pose_to({"p_head": 0.3}, 0.5)
				if remy_a != hero_a:
					remy_a.pose_to({"p_head": 0.25}, 0.5)
				pip_turn(FAR_LOOK, 0.4)],
			[3.7, func():
				arena.lightning(p.cam)
				p.sfx_file(THUNDER, 0.6, 0.45)],
			[5.0, func():
				arena.lightning(p.cam)
				p.sfx_file(THUNDER, 0.55, 0.35)],
			[6.1, func(): p.fade_to(1.0, 1.4)],
		],
		"len": 7.6, "line": false}
	S.append(s4)
	return S
