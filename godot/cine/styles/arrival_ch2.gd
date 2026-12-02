## Chapter 2 arrival, "The Castle" (locked script scene ch2, seven shots), in the Style A film look.
## Plays in place of the ch2 story card (Arrival.play from board_game._story_card).
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##  1. (music only) WIDE: the castle on its hill at night under the chapter title, the drawbridge
##     up. A purple searchlight sweeps from the tallest tower; the Hunter's cold blue frost creeps
##     over the walls. The camera drifts in over the moat.
##  2. (crane clanks) HIGH WIDE over the keep roof: the Hunter's ship hovers beside the keep, two
##     cages already strapped on its back. A wooden crane lifts the last cage (a toy's dark
##     silhouette inside) and swings it across. OVER THE HUNTER'S SHOULDER as it lands; clank.
##  3. CLOSE on the Hunter: he raises his wrist and taps the radio. HUNTER: Cages loaded. Tell the
##     Master I want my ride home.  A deep rumble answers, a flicker of purple light, no face.
##     LOW CLOSE on the helmet.
##  4. LOW, behind the team at the gate, looking up at the keep: Remy barks. On the roof the
##     Hunter hears it and walks to the crenel; HIS VIEW down on the team; LOW ANGLE up at him.
##     HUNTER: Huh. The spark made it. Stay out of my way, tiny.  REACTION: the team bristles.
##  5. (engine roar) LOW WIDE from the courtyard: the Hunter turns away, cape swirling; the ship
##     lifts, folds its legs and ROARS off into the clouds; FROM THE ROOF as it shrinks away.
##  6. TWO-SHOT, Pip and your toy: Pip frowns. PIP: His ride home? And who's the Master?  Your
##     toy looks up at the keep, then nods.
##  7. The keep door: the cold glow brightens and a glossy-dark Young Arthur walks out and raises
##     a wooden sword, eyes flaring. REACTION: the team jumps. WIDE behind the team. PIP: That's
##     Arthur's Shadow Twin. Let's bring the real Arthur home!  Your toy squares up; LOW CLOSE on
##     the Shadow Twin; the music swells; fade.
##
## Playing as: Young Arthur gets Pip's "Hey, that's your Shadow Twin, Arthur!" in shot 7;
## Czernobog (nightwing, giant) and the Galactic Hunter (payne) get their own lines; as the
## Galactic Hunter the villain is his glossy-dark Shadow Hunter (dark ship, purple visor).
##
## The acting is timed to each shot's start or to the END of its line (arrival_set.after_line),
## never to a word inside a line, so lines can be rewritten and re-recorded (tools/cine_voice.py
## ch2) without re-staging. The world is the game's own Castle Courtyard at night with the keep
## built in (cine/sets/castle_night.gd), plus the castle seen from outside for shot 1 (EXT).
extends "res://cine/styles/arrival_set.gd"

const VILLAIN := preload("res://cine/shaders/shadow_villain.gdshader")
const Space := preload("res://cine/cine_space.gd")
const Worlds := preload("res://cine/cine_worlds.gd")
const CREAK := "res://cine/audio/creak.mp3"
const GLOOM_REV := "res://cine/audio/gloom_reverse.mp3"
const BARK := "res://audio/moves/remy-bark.mp3"
const CLANK := "res://audio/moves/hunter-clank.mp3"
const CRANE_CLANK := "res://audio/moves/squire-clank.mp3"
const PLASMA := "res://audio/moves/plasma-sweep.mp3"
const HUFF := "res://audio/moves/czernobog-huff.mp3"
const RUMBLE := "res://audio/moves/stone-rumble.mp3"
const ZAP := "res://audio/moves/shield-zap.mp3"
const CRACKLE := "res://audio/moves/sprout-crackle.mp3"
const SWORD := "res://audio/moves/sword-draw.mp3"
const HUP := "res://audio/moves/arthur-hup.mp3"
const STEP := "res://audio/moves/squire-tap.mp3"

const EXT := Vector3(1500, 0, 0)      # the castle seen from outside (shot 1), far off the set
const HUNTER_H := 1.7
const SHIP_S := 1.5
const FROST := Color(0.6, 0.85, 1.0)
const FROST_DARK := Color(0.75, 0.4, 1.0)
const RADIO := Color(0.7, 0.35, 1.0)

# marks (world space). The courtyard runs out from the gatehouse (z -9.7) toward the camera; the
# keep's face is at z -15 beyond the inner yard, its roof at y 15.
var HERO_AT := Vector3(0.9, 0, -3.6)
var ROO_AT := Vector3(-0.5, 0, -3.0)
var KEEP_LOOK := Vector3(0, 1.6, -15.0)      # the team looking up the passage at the keep
var HUNTER_LOAD := Vector3(-0.6, 15.0, -16.9) # on the roof by the crane, watching the loading
var HUNTER_BACK := Vector3(0.9, 15.0, -18.6)  # out of sight behind the parapet
var SHIP_AT := Vector3(8.6, 15.6, -18.4)      # the ship hovering beside the keep, nose out back
var CRANE_AT := Vector3(1.6, 15.0, -18.4)
const CRANE_MAST := 4.4
const CRANE_JIB := 6.8
const PICK_YAW := 2.75                         # the jib over the last cage on the roof
const ROPE_ROOF := 2.08                        # cage sitting on the roof
const ROPE_UP := 0.4                           # lifted clear of the parapet
const ROPE_DECK := 0.85                        # cage set down on the ship's back
var ARTHUR_IN := Vector3(0, 0, -16.3)          # inside the keep door, in the glow
var ARTHUR_OUT := Vector3(0, 0, -14.35)        # on the door sill

var HH := 1.45          # your toy's height here (Czernobog is giant, Remy dog-size)
var PIP_S := 2.0        # Pip's size in this set
const PIP_GLOW := 0.5   # Pip's glow at night up close (ch1 uses 0.7 indoors; at 2x scale 1.0 whites out the frame)
var PIP_AT := Vector3.ZERO
var TWO := Vector3.ZERO # between your toy and Pip (two-shot look point)
var KF := 1.0           # camera distance factor for a giant hero

var hero_a
var roo                 # Remy (when you're not playing as Remy)
var hunter              # the Galactic Hunter (the Shadow Hunter when you play as him)
var sarthur             # Young Arthur's Shadow Twin
var arthur_eyes: Array = []
var cape                # Space.Cape
var head_att: BoneAttachment3D
var eyes: Node3D        # his visor glow (Worlds.eye_glow form)
var radio: Node3D       # the glow on his wrist radio
var radio_light: OmniLight3D
var answer_light: OmniLight3D   # the Master's purple flicker
var ship                # Space.HunterShip
var crane               # castle_night.Crane
var cages: Array = []   # castle_night.Cage: [0] and [1] on the ship, [2] on the crane hook
var search             # castle_night.Searchlight on the tallest tower (courtyard)
var ext: Node3D         # the castle from outside
var ext_marks := {}
var ext_search
var ext_frost: Array = []
var yard_frost: Array = []
var icicles: MultiMeshInstance3D

func _init() -> void:
	ARENA_ID = "castle"
	ARENA_SCRIPT = "res://cine/sets/castle_night.gd"

# ------------------------------------------------------------------ build

func dress() -> void:
	var CN = load(ARENA_SCRIPT)
	HH = {"nightwing": 3.0, "roo": 1.25, "payne": 1.7}.get(hero, 1.45)
	KF = clampf(HH / 1.45, 1.0, 2.0)
	PIP_AT = Vector3(HERO_AT.x - 0.8 * HH, clampf(HH * 0.85, 1.15, 2.4), HERO_AT.z - 0.15)
	TWO = (HERO_AT + Vector3(0, HH * 0.72, 0)).lerp(PIP_AT, 0.5)
	hero_a = add_hero(HH)
	if hero != "roo":
		roo = add_toy("roo", "roo", 1.25)
	hunter = add_toy("payne", "payne", HUNTER_H)
	if hero == "payne":
		# you play the Galactic Hunter: the one on the roof is his Shadow Twin
		ShadowLook.apply(hunter, true)
		_villain_look(hunter)
	sarthur = shadow_toy("shadow_arthur", "arthur", 1.45)
	_villain_look(sarthur)
	# Arthur's own eyes sit high on his big head (model units, the toy faces +X)
	arthur_eyes = glow_eyes_on_bone(sarthur, "head", [Vector3(0.32, 1.70, -0.085), Vector3(0.32, 1.70, 0.085)], 0.045)
	pip.scale = Vector3.ONE * PIP_S
	_hunter_bits()
	if not is_instance_valid(p):
		return
	# the ship, the crane and the cages
	ship = Space.HunterShip.new()
	p.world.add_child(ship)
	ship.build()
	ship.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SHIP_S), SHIP_AT)
	ship.gear = 0.0
	ship.thrust = 0.6
	ship.dark = 1.0 if hero == "payne" else 0.0
	ship.visible = false
	var wood = arena.mat(Color("#4A3220"), Color("#6A4A2E"), 15.0, 20.0, 0.85)
	var iron = arena.mat(Color("#24242A"), Color("#44444C"), 14.0, 20.0, 0.4)
	crane = CN.Crane.new()
	p.world.add_child(crane)
	crane.build(CRANE_MAST, CRANE_JIB, wood, iron)
	crane.global_position = CRANE_AT
	for i in 3:
		var c = CN.Cage.new()
		p.world.add_child(c)
		c.build([0, 3, 1][i], iron)
		cages.append(c)
	_cages_aboard(false)
	# the searchlight under the tallest tower's roof, sweeping the courtyard
	search = CN.Searchlight.new()
	p.world.add_child(search)
	search.build(arena.COLD, 40.0, 3.4)
	search.global_position = arena.search_at
	search.aim(Vector3(0, 0, -4))
	search.amp = 0.42
	search.speed = 0.5
	_yard_frost()
	# the castle from outside, far off the set (shot 1 only)
	ext = Node3D.new()
	ext.name = "Exterior"
	p.world.add_child(ext)
	ext.global_position = EXT
	ext_marks = arena.build_exterior(ext)
	ext_search = CN.Searchlight.new()
	ext.add_child(ext_search)
	ext_search.build(arena.COLD, 75.0, 7.0)
	ext_search.position = ext_marks.get("search", Vector3(-7.1, 38.6, -3.6))
	ext_search.aim(EXT + Vector3(-40, 2, 70))
	ext_search.amp = 0.6
	ext_search.speed = 0.4
	for fr in ext_marks.get("frost", []):
		var q = Space.DoorFrost.new()
		ext.add_child(q)
		q.build(float(fr[1].x), float(fr[1].y), Vector2(0.5, 0.95), FROST_DARK if hero == "payne" else FROST)
		q.position = fr[0]
		q.rotation.y = float(fr[2])
		q.amount = 0.0
		ext_frost.append(q)
	ext.visible = false
	# Pip's spark lights the toys around it in this big set
	pip.light.omni_range = 4.8

## the Shadow Twin's villain look: a near-black glossy body with a thin violet rim (the board's
## unshaded look glows lavender all over on a rigged toy in Compatibility)
func _villain_look(a: Node3D) -> void:
	var rm := ShaderMaterial.new()
	rm.shader = VILLAIN
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_overlay == ShadowLook.material():
			(mi as MeshInstance3D).material_overlay = rm

## the Hunter's cape, visor glow and wrist radio (on the rig's bones, so they ride his walk)
func _hunter_bits() -> void:
	var eye_col := Color(1.0, 0.3, 0.22) if hero != "payne" else Color(0.8, 0.45, 1.0)
	cape = Space.Cape.new()
	p.world.add_child(cape)
	cape.build(0.62, 0.95, Color(0.12, 0.17, 0.38) if hero != "payne" else Color(0.06, 0.04, 0.1))
	if hunter.f != null and "P" in hunter.f and hunter.f.P.has("head"):
		cape.follow(hunter.f.P.head, HUNTER_H)
		eyes = Worlds.eye_glow(hunter, eye_col)
	else:
		head_att = _head_bone(hunter)
		if head_att:
			cape.follow(head_att, HUNTER_H)
			cape.fwd_from = hunter
			cape.drop = 0.06
			cape.back_off = 0.24
			eyes = _bone_eyes(head_att, HUNTER_H, eye_col)
	cape.visible = false
	Worlds.eye_glow_set(eyes, 1.35)
	# the wrist radio on his front arm: a little lamp that lights when he taps it
	radio = Node3D.new()
	radio.name = "Radio"
	var sk: Skeleton3D = null
	for s in hunter.find_children("*", "Skeleton3D", true, false):
		sk = s
		break
	if sk and sk.find_bone("arm_front") >= 0:
		var bi := sk.find_bone("arm_front")
		var ba := BoneAttachment3D.new()
		ba.bone_name = "arm_front"
		sk.add_child(ba)
		ba.add_child(radio)
		radio.position = sk.get_bone_global_rest(bi).affine_inverse() * Vector3(0.05, 1.08, 0.42)
	else:
		hunter.add_child(radio)
		radio.position = Vector3(0.08, HUNTER_H * 0.57, 0.24)
	Props.halo(radio, Vector3.ZERO, 0.14, RADIO, 1.6, 0.0).set_meta("e", 1.6)
	Props.halo(radio, Vector3.ZERO, 0.05, Color(1.0, 0.85, 1.0), 2.4, 0.0).set_meta("e", 2.4)
	radio_light = OmniLight3D.new()
	radio_light.light_color = RADIO
	radio_light.omni_range = 1.6
	radio_light.light_energy = 0.0
	radio_light.shadow_enabled = false
	radio.add_child(radio_light)
	radio.visible = false
	answer_light = OmniLight3D.new()
	answer_light.light_color = Color(0.6, 0.2, 1.0)
	answer_light.omni_range = 5.0
	answer_light.light_energy = 0.0
	answer_light.shadow_enabled = false
	p.world.add_child(answer_light)

## a BoneAttachment3D on a rigged toy's "head" bone (null if it has none)
func _head_bone(a) -> BoneAttachment3D:
	for s in a.find_children("*", "Skeleton3D", true, false):
		var sk := s as Skeleton3D
		if sk.find_bone("head") >= 0:
			var att := BoneAttachment3D.new()
			att.bone_name = "head"
			sk.add_child(att)
			return att
	return null

## eye glows just proud of the Hunter's visor on the rig's head bone (as style_v5.gd, in the
## Worlds.eye_glow form so eye_glow_set drives them)
func _bone_eyes(att: BoneAttachment3D, toy_h: float, col: Color) -> Node3D:
	var holder := Node3D.new()
	holder.name = "EyeGlow"
	att.add_child(holder)
	var k := 1.0 / maxf(0.00001, att.global_basis.get_scale().x)
	holder.position = Vector3(0.11, 0.09, 0.0) * toy_h * k
	holder.set_meta("k", k)
	var sizes := [0.07, 0.07, 0.2]
	var offs := [Vector3(0, 0, 0.045), Vector3(0, 0, -0.045), Vector3.ZERO]
	for i in 3:
		var g = Props.halo(holder, offs[i] * k, sizes[i] * k, col, 0.0, 1.0 if i == 2 else 0.0)
		g.set_meta("e", 2.6 if i < 2 else 0.9)
	return holder

## the Hunter's frost on the courtyard walls and the gatehouse, and icicles off their copings
func _yard_frost() -> void:
	var col := FROST_DARK if hero == "payne" else FROST
	for spec in [[Vector3(-5.0, 2.4, -9.93), Vector2(4.0, 4.8)], [Vector3(5.0, 2.4, -9.93), Vector2(4.0, 4.8)],
			[Vector3(-2.45, 3.2, -9.66), Vector2(1.5, 6.4)], [Vector3(2.45, 3.2, -9.66), Vector2(1.5, 6.4)],
			[Vector3(-9.4, 2.6, -9.93), Vector2(3.6, 5.2)], [Vector3(9.4, 2.6, -9.93), Vector2(3.6, 5.2)]]:
		var q = Space.DoorFrost.new()
		p.world.add_child(q)
		q.build(spec[1].x, spec[1].y, Vector2(0.5, 0.96), col)
		q.global_position = spec[0]
		q.amount = 0.85
		yard_frost.append(q)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 0.0
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 1
	var im := StandardMaterial3D.new()
	im.albedo_color = Color(0.72, 0.88, 1.0, 0.78)
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.roughness = 0.08
	im.metallic = 0.25
	im.emission_enabled = true
	im.emission = Color(col.r * 0.35, col.g * 0.35, col.b * 0.4)
	cone.material = im
	var pts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	var x := -2.3
	while x <= 2.3:
		pts.append([Vector3(x + rng.randf_range(-0.06, 0.06), 6.58, -9.45), rng.randf_range(0.2, 0.62)])
		x += rng.randf_range(0.28, 0.42)
	for sx in [-1.0, 1.0]:
		x = 3.3
		while x <= 11.5:
			pts.append([Vector3(sx * (x + rng.randf_range(-0.08, 0.08)), 7.0, -9.9), rng.randf_range(0.18, 0.55)])
			x += rng.randf_range(0.35, 0.6)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = pts.size()
	for i in pts.size():
		var h: float = pts[i][1]
		var b := Basis.IDENTITY.scaled(Vector3(0.7 + h * 0.6, h, 0.7 + h * 0.6))
		mm.set_instance_transform(i, Transform3D(b, pts[i][0] - Vector3(0, h * 0.5, 0)))
	icicles = MultiMeshInstance3D.new()
	icicles.multimesh = mm
	icicles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.world.add_child(icicles)

## Moonlight over the castle (on top of Style A's), a touch brighter than the bedroom's so the
## stone reads at night; the torches still rim the toys warm.
func style_light() -> void:
	var env: Environment = arena.env
	arena.sun.light_energy = 0.95
	arena.sun.light_color = Color(0.6, 0.7, 1.0)
	env.ambient_light_color = Color(0.29, 0.35, 0.69)
	env.ambient_light_energy = 0.4
	env.tonemap_exposure = 1.0
	for c in arena.get_children():
		if c is DirectionalLight3D and c != arena.sun and c != arena.fill:
			c.light_energy = 1.5

# ------------------------------------------------------------------ staging helpers

## everything off stage, before a shot shows its own
func clear_stage() -> void:
	kill_tweens()
	for a in [hero_a, roo, hunter, sarthur]:
		if a:
			a.visible = false
			a.p_tremble = 0.0
	pip.visible = false
	pip.scale = Vector3.ONE * PIP_S
	pip.light.omni_range = 4.8
	cape.visible = false
	cape.gust = 0.25
	radio.visible = false
	radio_light.light_energy = 0.0
	answer_light.light_energy = 0.0
	ship.visible = false
	ext.visible = false
	search.visible = true
	search.power = 1.0
	arena.door_glow_m.set_shader_parameter("glow_energy", 1.1)
	arena.door_light.light_energy = 1.6
	for e in arena_eyes():
		e.scale = Vector3(0.5, 1.0, 0.8)

func arena_eyes() -> Array:
	return arthur_eyes

## the team at the gate (your toy, Remy, Pip), looking up the passage at the keep
func team_at_gate() -> void:
	put(hero_a, HERO_AT, KEEP_LOOK)
	if roo:
		put(roo, ROO_AT, KEEP_LOOK)
	pip_at(PIP_AT, KEEP_LOOK + Vector3(0, 6, 0), PIP_GLOW)
	pip.light.omni_range = 4.8

## the Hunter on the roof, cape on, visor lit
func hunter_on(pos: Vector3, look: Vector3) -> void:
	put(hunter, pos, look)
	cape.visible = true
	cape.gust = 0.3
	Worlds.eye_glow_set(eyes, 1.35)

## the ship hovering beside the keep, the cages on its back (all three once loaded)
func ship_hover(loaded: bool) -> void:
	ship.visible = true
	ship.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SHIP_S), SHIP_AT)
	ship.gear = 0.0
	ship.thrust = 0.6
	_cages_aboard(loaded)

## cages [0] and [1] strapped on the ship's back; [2] there too once loaded, else on the crane
## hook down on the roof (shot 2's start)
func _cages_aboard(loaded: bool) -> void:
	var spots := [Vector3(-0.15, 2.68, -2.1), Vector3(0.1, 2.68, 2.0), Vector3(-0.2, 2.68, 0.0)]
	for i in 3:
		var c: Node3D = cages[i]
		if i == 2 and not loaded:
			if c.get_parent() != crane.hook:
				c.reparent(crane.hook, false)
			c.transform = Transform3D.IDENTITY
			crane.yaw = PICK_YAW
			crane.rope_len = ROPE_ROOF
			continue
		if c.get_parent() != ship:
			c.reparent(ship, false)
		c.transform = Transform3D(Basis(Vector3.UP, 0.3 * float(i)).scaled(Vector3.ONE / SHIP_S), spots[i] / SHIP_S)
	if loaded:
		crane.yaw = 0.0
		crane.rope_len = 0.5

func hunter_head() -> Vector3:
	if head_att and is_instance_valid(head_att):
		return head_att.global_position + Vector3(0, HUNTER_H * 0.06, 0)
	if hunter.f != null and "P" in hunter.f and hunter.f.P.has("head"):
		return hunter.f.P.head.global_position
	return hunter.global_position + Vector3(0, HUNTER_H * 0.86, 0)

## the ship's nose (its -Z) along `dir`
func ship_aim(dir: Vector3) -> void:
	ship.global_basis = Basis.looking_at(dir.normalized(), Vector3.UP).scaled(Vector3.ONE * SHIP_S)

func bark(at_keep := true) -> void:
	var dog = hero_a if hero == "roo" else roo
	if dog == null:
		return
	if at_keep:
		dog.face(KEEP_LOOK + Vector3(0, 8, 0))
	dog.hop(0.12, 0.22)
	dog.pose_to({"p_jaw": 0.8, "p_head": 0.2, "p_lean": 0.2, "p_tail": 1.0}, 0.08, 0.18, 0.15)
	p.sfx_file(BARK, 1.0, 0.75)

# ------------------------------------------------------------------ shots

func shots(_pl) -> Array:
	var S := []
	var cut_in := {"kind": "cut"}
	var top: Vector3 = EXT + ext_marks.get("top", Vector3(0, 13, 0))

	# 1. Music only. WIDE: the castle on its hill at night under the chapter title, drawbridge up.
	#    The purple searchlight sweeps from the tallest tower; the frost creeps over the walls.
	var s1 := {"n": 1, "in": {"kind": "dip", "dur": 0.4, "open": 1.6},
		"setup": func():
			clear_stage()
			for q in ext_frost:
				q.amount = 0.12
			ext.visible = true
			search.visible = false,
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.5},
		"cam": {"from": {"pos": top + Vector3(-14, 4, 78), "look": top + Vector3(0, 6.0, 0), "fov": 38.0},
			"via": {"pos": top + Vector3(-11, 6.5, 62)},
			"to": {"pos": top + Vector3(-6, 9, 46), "look": top + Vector3(0, 8.0, 0), "fov": 34.0},
			"move": 7.6, "ease": "inout"},
		"ev": [
			[0.8, func():
				title_card(2.6)
				p.sfx_file(SPARKLE, 0.9, 0.4)],
			[1.4, func():
				# the frost creeps along the walls, crackling
				for q in ext_frost:
					tw(q).tween_property(q, "amount", 0.85, 5.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file(CRACKLE, 1.7, 0.16)],
			[4.2, func(): p.sfx_file(CRACKLE, 1.5, 0.14)],
			[6.3, func(): p.sfx_file(CRACKLE, 1.8, 0.12)],
		],
		"len": 8.8, "line": false}
	S.append(s1)

	# 2. The crane clanks. HIGH WIDE over the keep roof: the ship hovers beside the keep, two
	#    cages on its back; the crane lifts the last cage (a toy's dark shape inside) and swings
	#    it across. OVER THE HUNTER'S SHOULDER as it comes down onto the ship: clank.
	var s2 := {"n": 2, "in": DIP,
		"setup": func():
			clear_stage()
			ship_hover(false)
			hunter_on(HUNTER_LOAD, SHIP_AT)
			hunter.pose_to({"p_lean": 0.05, "p_head": -0.05}, 0.01),
		"cam": {"from": {"pos": Vector3(-10.0, 20.5, -10.8), "look": Vector3(1.6, 16.6, -18.6), "fov": 46.0},
			"to": {"pos": Vector3(-9.2, 20.0, -11.6), "look": Vector3(2.4, 16.8, -18.8), "fov": 44.0},
			"move": 4.2, "ease": "inout"},
		"ev": [
			[0.4, func():
				# the rope takes the weight: the cage lifts off the roof
				tw(crane).tween_property(crane, "rope_len", ROPE_UP, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file(CREAK, 0.8, 0.5)
				p.sfx_file(CRANE_CLANK, 0.7, 0.5)],
			[1.5, func():
				# ... and swings across to the ship
				tw(crane).tween_property(crane, "yaw", 0.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				crane.sway_amt = 0.09
				p.sfx_file(CREAK, 0.65, 0.55)],
			[2.4, func(): hunter.turn_toward(SHIP_AT + Vector3(-1.0, 0, 0), 1.2)],
			[3.1, func(): p.sfx_file(CREAK, 0.72, 0.45)],
			[4.6, func():
				crane.sway_amt = 0.05
				tw(crane).tween_property(crane, "rope_len", ROPE_DECK, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				p.sfx_file(CRANE_CLANK, 0.85, 0.45)],
			[5.75, func():
				# it lands on the ship's back; the Hunter's latch clanks shut
				var c: Node3D = cages[2]
				c.reparent(ship, true)
				tw(crane).tween_property(crane, "rope_len", 0.5, 0.6).set_trans(Tween.TRANS_SINE)
				p.sfx_file(CLANK, 0.9, 0.7)
				p.shake(0.05)],
			[6.2, func(): hunter.pose_to({"p_head": 0.1, "p_lean": -0.05}, 0.2, 0.5, 0.3)],
		],
		"len": 7.6, "line": false}
	cut(s2, 3.9, {"from": {"pos": Vector3(-2.7, 16.35, -15.8), "look": Vector3(6.6, 17.2, -18.9), "fov": 40.0},
		"to": {"pos": Vector3(-2.55, 16.3, -15.95), "look": Vector3(7.2, 17.0, -18.8), "fov": 38.0}, "move": 3.4, "ease": "inout"})
	S.append(s2)

	# 3. CLOSE on the Hunter: he raises his wrist and taps the radio. "Cages loaded. Tell the
	#    Master I want my ride home." The radio answers with a deep rumble and a flicker of purple
	#    light, no face. LOW CLOSE on the helmet as it fades.
	var cam3a := Vector3(1.45, 16.3, -15.95)
	var s3 := {"n": 3, "in": cut_in,
		"setup": func():
			clear_stage()
			ship_hover(true)
			hunter_on(HUNTER_LOAD, cam3a + Vector3(1.4, 0, 1.0))
			radio.visible = true,
		"music": {"stop": 1.4},
		"cam": {"from": {"pos": cam3a + Vector3(0.35, 0.08, 0.3), "look": func(): return hunter_head() + Vector3(0, -0.28, 0), "fov": 36.0},
			"to": {"pos": cam3a, "look": func(): return hunter_head() + Vector3(0, -0.3, 0), "fov": 33.0},
			"move": 1.6, "ease": "inout"},
		"ev": [
			[0.5, func():
				# he lifts his radio wrist to his visor
				hunter.pose_to({"p_arm_f": 0.6, "p_head": -0.12, "p_look": 0.15}, 0.35)],
			[1.15, func():
				# taps it: a blink and a crackle
				hunter.pose_to({"p_arm_b": 0.55}, 0.1, 0.12, 0.15)
				_radio_blink(1.0)
				p.sfx_file(ZAP, 2.2, 0.2)
				p.sfx_file("select", 0.8, 0.18)],
			[1.85, func():
				hunter.pose_to({"p_arm_f": 0.42, "p_head": 0.0}, 0.3)],
		],
		"line_at": 2.6, "hold": hold_for(3, 2.6)}
	after_line(s3, 0.3, func():
		# the answer: a deep rumble and a flicker of purple light, no face
		p.sfx_file(HUFF, 0.5, 0.75)
		p.sfx_file(RUMBLE, 0.55, 0.55)
		p.shake(0.06)
		answer_light.global_position = hunter_head() + Vector3(0.8, -0.2, 0.6)
		var t: Tween = tw(answer_light)
		for k in 6:
			t.tween_property(answer_light, "light_energy", 3.2 if k % 2 == 0 else 0.6, 0.09 + 0.05 * float(k % 3))
		t.tween_property(answer_light, "light_energy", 0.0, 0.5)
		_radio_blink(2.2))
	cut_after_line(s3, 0.5, {"from": {"pos": func(): return hunter_head() + Vector3(1.0, -0.62, 0.55), "look": func(): return hunter_head(), "fov": 32.0},
		"to": {"pos": func(): return hunter_head() + Vector3(0.92, -0.6, 0.5), "look": func(): return hunter_head() + Vector3(0, 0.03, 0), "fov": 30.0},
		"move": 1.8, "ease": "inout"})
	after_line(s3, 1.3, func():
		# he lowers the radio, unbothered
		hunter.pose_to({"p_arm_f": 0.0, "p_arm_b": 0.0, "p_head": 0.08, "p_look": 0.0}, 0.45))
	S.append(s3)

	# 4. LOW behind the team at the gate, looking up at the keep: Remy barks. On the roof the
	#    Hunter hears it and walks to the crenel; HIS VIEW down on the team; LOW ANGLE up at him.
	#    "Huh. The spark made it. Stay out of my way, tiny." REACTION: the team bristles.
	var cren: Vector3 = arena.crenel
	var s4 := {"n": 4, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at_gate()
			ship_hover(true)
			hunter_on(HUNTER_LOAD + Vector3(0.2, 0, -0.5), SHIP_AT)
			pip.worry = 0.3,
		"cam": {"from": {"pos": Vector3(2.0, 0.75 * KF, -0.6 + 1.4 * (KF - 1.0)), "look": Vector3(0.0, 5.0, -15.0), "fov": 54.0},
			"to": {"pos": Vector3(1.85, 0.75 * KF, -0.9 + 1.4 * (KF - 1.0)), "look": Vector3(0.0, 5.6, -15.0), "fov": 52.0},
			"move": 1.2, "ease": "inout"},
		"ev": [
			[0.7, func(): bark()],
			[1.6, func():
				# up on the roof he hears it: a turn of the head, then he walks to the edge
				hunter.pose_to({"p_look": 0.35, "p_head": 0.1}, 0.2)],
			[2.1, func():
				hunter.pose_to({"p_look": 0.0}, 0.25)
				hunter.walk_to(cren, 1.6)
				p.sfx_file(CLANK, 1.1, 0.35)],
			[2.9, func(): p.sfx_file(CLANK, 1.05, 0.35)],
			[3.6, func():
				hunter.face(HERO_AT)
				hunter.pose_to({"p_lean": 0.18, "p_head": -0.3}, 0.3)
				p.sfx_file(CLANK, 1.0, 0.4)],
		],
		"line_at": 6.4, "hold": hold_for(4, 2.2)}
	cut(s4, 1.4, {"from": {"pos": Vector3(3.6, 16.5, -16.6), "look": func(): return hunter_head() + Vector3(0, -0.35, 0), "fov": 40.0},
		"to": {"pos": Vector3(3.4, 16.45, -16.4), "look": func(): return hunter_head() + Vector3(0, -0.4, 0), "fov": 38.0}, "move": 2.4, "ease": "inout"})
	# his view: down over the parapet at the little team by the gate
	cut(s4, 3.9, {"from": {"pos": cren + Vector3(0.15, 1.5, 0.45), "look": TWO + Vector3(0, -0.3, 0), "fov": 30.0},
		"to": {"pos": cren + Vector3(0.12, 1.45, 0.5), "look": TWO + Vector3(0, -0.35, 0), "fov": 27.0}, "move": 0.8, "ease": "out"})
	s4.ev.append([4.1, func():
		if roo:
			roo.pose_to({"p_jaw": 0.0, "p_lean": -0.15}, 0.2)
		pip.face(cren + Vector3(0, 2, 0))
		hero_a.turn_toward(cren, 0.3)])
	# low angle from the gatehouse walk, up at him against the sky
	cut(s4, 4.9, {"from": {"pos": Vector3(2.2, 10.6, -3.6), "look": func(): return hunter_head() + Vector3(0, -0.55, 0), "fov": 14.0},
		"to": {"pos": Vector3(2.1, 10.6, -3.9), "look": func(): return hunter_head() + Vector3(0, -0.5, 0), "fov": 12.5}, "move": 0.9, "ease": "inout"})
	after_line(s4, 0.15, func():
		hunter.pose_to({"p_lean": 0.05, "p_head": -0.1}, 0.4))
	cut_after_line(s4, 0.35, {"from": {"pos": TWO + Vector3(3.0 * KF, -0.35, -1.5 * KF), "look": TWO + Vector3(-0.3, 0.15, 0), "fov": 42.0},
		"to": {"pos": TWO + Vector3(2.8 * KF, -0.35, -1.4 * KF), "look": TWO + Vector3(-0.3, 0.18, 0), "fov": 40.0}, "move": 1.8, "ease": "inout"})
	after_line(s4, 0.5, func():
		# the team bristles: your toy squares up, Remy growls, Pip puffs up
		hero_a.pose_to({"p_lean": 0.22, "p_squash": -0.06, "p_arm_out": 0.45, "p_head": 0.1}, 0.2)
		var dog = hero_a if hero == "roo" else roo
		if dog:
			dog.pose_to({"p_lean": 0.4, "p_head": -0.2, "p_jaw": 0.5}, 0.2, 0.9, 0.4)
			p.sfx_file("res://audio/moves/remy-growl.mp3", 1.1, 0.4)
		tw(pip).tween_property(pip, "worry", 0.0, 0.2)
		pip.hop(0.12, 0.3))
	S.append(s4)

	# 5. The engine roars. LOW WIDE from the courtyard: the Hunter turns away, cape swirling; the
	#    ship lifts, folds its legs and roars off into the clouds; FROM THE ROOF as it shrinks.
	var rise_to := SHIP_AT + Vector3(-0.6, 6.5, -1.2)
	var away := SHIP_AT + Vector3(-50, 38, -125)
	var s5 := {"n": 5, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at_gate()
			hero_a.face(Vector3(4, 10, -18))
			ship_hover(true)
			hunter_on(cren, HERO_AT),
		"cam": {"from": {"pos": Vector3(0.6, 1.0, 2.6), "look": Vector3(0.6, 7.0, -15.0), "fov": 58.0},
			"to": {"pos": Vector3(0.5, 1.0, 2.2), "look": Vector3(2.0, 10.0, -16.5), "fov": 56.0},
			"move": 3.0, "ease": "inout"},
		"ev": [
			[0.35, func():
				# he turns his back on them, cape swirling, and walks off the edge out of sight
				hunter.turn_toward(HUNTER_BACK, 0.35)
				cape.gust = 1.0
				tw(cape).tween_property(cape, "gust", 0.4, 1.6).set_delay(0.3)
				p.sfx_file("whoosh", 0.7, 0.3)],
			[0.75, func():
				hunter.walk_to(HUNTER_BACK, 1.4)
				p.sfx_file(CLANK, 1.0, 0.35)],
			[1.6, func():
				# the engines wake: the ship lifts and folds its legs
				tw(ship).tween_property(ship, "thrust", 1.3, 0.6)
				tw(ship).tween_property(ship, "global_position", rise_to, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file(PLASMA, 0.55, 0.6)
				p.sfx_file(RUMBLE, 0.7, 0.35)],
			[2.3, func(): hunter.visible = false],
			[2.4, func(): hero_a.turn_toward(rise_to, 0.4)],
		],
		"len": 7.6, "line": false}
	cut(s5, 3.3, {"from": {"pos": Vector3(-2.6, 15.7, -16.4), "look": func(): return ship.global_position, "fov": 40.0},
		"to": {"pos": Vector3(-2.7, 15.6, -16.2), "look": func(): return ship.global_position + Vector3(0, 0.6, 0), "fov": 36.0}, "move": 3.6, "ease": "out"})
	s5.ev.append([3.5, func():
		# full burn: it turns its nose to the clouds and roars away
		var d: Vector3 = away - ship.global_position
		var t: Tween = tw(ship)
		t.tween_method(func(k: float):
			ship_aim(Vector3(0, 0, -1).lerp(d.normalized(), k)), 0.0, 1.0, 0.5)
		tw(ship).tween_property(ship, "thrust", 2.5, 0.4)
		tw(ship).tween_property(ship, "global_position", away, 3.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		p.sfx_file("whoosh-big", 0.6, 0.7)
		p.sfx_file(PLASMA, 0.42, 0.7)
		p.sfx_file("thunder", 0.6, 0.35)
		p.shake(0.18)
		p.flash(0.12, 0.4, Color(0.8, 0.7, 1.0))])
	# back on the team, looking up after it
	cut(s5, 5.6, {"from": {"pos": TWO + Vector3(0.2, -0.6, 2.5 * KF), "look": TWO + Vector3(-0.2, 0.9, -2.0), "fov": 42.0},
		"to": {"pos": TWO + Vector3(0.18, -0.62, 2.35 * KF), "look": TWO + Vector3(-0.2, 1.0, -2.0), "fov": 40.0}, "move": 2.0, "ease": "inout"})
	s5.ev.append([5.6, func():
		pip.face(away)
		hero_a.face(away)
		if roo:
			roo.face(away)
		ship.visible = false])
	S.append(s5)

	# 6. TWO-SHOT, Pip and your toy: Pip frowns. "His ride home? And who's the Master?" Your toy
	#    looks up at the keep, then nods.
	var s6 := {"n": 6, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at_gate()
			hero_a.face(PIP_AT)
			pip.face(Vector3(4, 22, -40)),
		"music": {"track": MUSIC, "fade": 2.0, "vol": 0.42, "at": 0.0},
		"cam": {"from": {"pos": TWO + Vector3(-0.25, 0.05, 2.9 * KF), "look": TWO, "fov": 36.0},
			"to": {"pos": TWO + Vector3(-0.18, 0.02, 2.5 * KF), "look": TWO, "fov": 34.0},
			"move": 1.5, "ease": "inout"},
		"ev": [
			[0.35, func(): pip_turn(HERO_AT + Vector3(0, HH * 0.8, 0))],
			[0.8, func():
				# Pip frowns, thinking it over
				tw(pip).tween_property(pip, "squint", 0.65, 0.4).set_trans(Tween.TRANS_SINE)
				tw(pip).tween_property(pip, "worry", 0.45, 0.4)
				tw(pip).tween_property(pip, "at", PIP_AT + Vector3(0, -0.06, 0), 0.6).set_trans(Tween.TRANS_SINE)],
		],
		"line_at": 2.3, "hold": hold_for(6, 1.9)}
	after_line(s6, 0.1, func():
		tw(pip).tween_property(pip, "squint", 0.0, 0.25)
		pip.face(KEEP_LOOK + Vector3(0, 6, 0)))
	cut_after_line(s6, 0.3, {"from": {"pos": HERO_AT + Vector3(-0.9 * KF, HH * 0.42, 1.7 * KF), "look": HERO_AT + Vector3(0, HH * 0.7, 0), "fov": 38.0},
		"to": {"pos": HERO_AT + Vector3(-0.85 * KF, HH * 0.4, 1.6 * KF), "look": HERO_AT + Vector3(0, HH * 0.72, 0), "fov": 36.0}, "move": 1.8, "ease": "inout"})
	after_line(s6, 0.45, func(): wind_turn(hero_a, KEEP_LOOK, 0.4))
	after_line(s6, 1.2, func():
		# a nod: let's go find out
		hero_a.pose_to({"p_head": -0.2}, 0.14, 0.12, 0.2))
	S.append(s6)

	# 7. The keep door: the cold glow brightens and a glossy-dark Young Arthur walks out and
	#    raises a wooden sword, eyes flaring. REACTION. WIDE behind the team. "That's Arthur's
	#    Shadow Twin. Let's bring the real Arthur home!" Your toy squares up; LOW CLOSE on the
	#    Shadow Twin; the music swells; fade.
	var s7 := {"n": 7, "in": cut_in,
		"setup": func():
			clear_stage()
			team_at_gate()
			put(sarthur, ARTHUR_IN, HERO_AT)
			sarthur.pose_to({"p_lean": 0.1, "p_head": -0.1}, 0.01)
			arena.door_light.light_energy = 3.0
			arena.door_glow_m.set_shader_parameter("glow_energy", 2.1),
		"cam": {"from": {"pos": Vector3(0.5, 1.0, -8.4), "look": Vector3(0, 1.9, -15.2), "fov": 42.0},
			"to": {"pos": Vector3(0.15, 1.1, -10.6), "look": Vector3(0, 1.5, -15.0), "fov": 36.0},
			"move": 3.4, "ease": "inout"},
		"ev": [
			[0.3, func():
				# the cold glow inside the keep swells
				tw(arena.door_light).tween_property(arena.door_light, "light_energy", 4.6, 1.0).set_trans(Tween.TRANS_SINE)
				tw(arena).tween_method(func(v: float): arena.door_glow_m.set_shader_parameter("glow_energy", v), 2.1, 3.0, 1.0)
				p.sfx_file(GLOOM_REV, 0.9, 0.55)],
			[0.7, func():
				sarthur.walk_to(ARTHUR_OUT, 2.0)
				p.sfx_file(STEP, 0.7, 0.4)],
			[1.4, func(): p.sfx_file(STEP, 0.68, 0.4)],
			[2.1, func(): p.sfx_file(STEP, 0.7, 0.4)],
			[2.75, func():
				# he raises the wooden sword; the eyes flare
				for e in arthur_eyes:
					var t: Tween = tw(e)
					t.tween_property(e, "scale", Vector3(0.8, 1.6, 1.3), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					t.tween_property(e, "scale", Vector3(0.55, 1.1, 0.88), 0.4)
				sarthur.pose_to({"p_arm_f": 0.95, "p_lean": 0.2, "p_head": -0.15, "p_squash": -0.04}, 0.25)
				p.sfx_file(SWORD, 0.8, 0.6)],
		],
		"line_at": 6.4, "hold": hold_for(7, 3.4)}
	# REACTION: the team jumps
	cut(s7, 3.5, {"from": {"pos": TWO + Vector3(0.35, -0.3, 2.3 * KF), "look": TWO + Vector3(0, 0.05, 0), "fov": 40.0},
		"to": {"pos": TWO + Vector3(0.32, -0.3, 2.2 * KF), "look": TWO + Vector3(0, 0.08, 0), "fov": 39.0}, "move": 0.8, "ease": "out"})
	s7.ev.append([3.65, func():
		if roo:
			roo.hop(0.15, 0.25)
			p.sfx_file("res://audio/moves/remy-yelp.mp3", 1.1, 0.35)
		startle(hero_a, ARTHUR_OUT, 0.8)
		pip_flinch(ARTHUR_OUT + Vector3(0, 1, 0))])
	# WIDE from behind the team, down the passage to the Shadow Twin in the door
	cut(s7, 4.6, {"from": {"pos": Vector3(1.9, 1.5 * KF, -0.3 + 1.2 * (KF - 1.0)), "look": Vector3(0, 1.2, -14.4), "fov": 34.0},
		"to": {"pos": Vector3(1.8, 1.45 * KF, -0.6 + 1.2 * (KF - 1.0)), "look": Vector3(0, 1.2, -14.4), "fov": 33.0}, "move": 1.0, "ease": "inout"})
	s7.ev.append([5.0, func():
		pip.face(ARTHUR_OUT + Vector3(0, 1, 0))
		hero_a.face(ARTHUR_OUT)])
	pip_bounce(5.9, s7.ev, 0.14)
	after_line(s7, 0.2, func():
		# your toy squares up for the fight
		hero_a.pose_to({"p_lean": 0.3, "p_squash": 0.08, "p_arm_out": 0.35, "p_tremble": 0.0}, 0.25))
	cut_after_line(s7, 0.55, {"from": {"pos": Vector3(0.55, 0.35, -12.5), "look": ARTHUR_OUT + Vector3(0, 1.1, 0), "fov": 34.0},
		"to": {"pos": Vector3(0.5, 0.33, -12.75), "look": ARTHUR_OUT + Vector3(0, 1.15, 0), "fov": 32.0}, "move": 2.6, "ease": "inout"})
	after_line(s7, 0.75, func():
		# the Shadow Twin plants its feet and points the sword at them
		sarthur.pose_to({"p_arm_f": 0.7, "p_lean": 0.35, "p_head": -0.25, "p_tremble": 0.2}, 0.18, 1.2, 0.5)
		p.sfx_file(HUP, 0.72, 0.5)
		p.music_level(0.85, 1.0))
	after_line(s7, 1.9, func():
		p.music_stop(1.8)
		p.fade_to(1.0, 1.4))
	S.append(s7)
	return S

## the radio lamp blinks (k: how bright)
func _radio_blink(k: float) -> void:
	var t: Tween = tw(radio_light)
	t.tween_property(radio_light, "light_energy", 1.4 * k, 0.06)
	t.tween_property(radio_light, "light_energy", 0.25, 0.3)
	for h in radio.get_children():
		if h is MeshInstance3D and (h as MeshInstance3D).material_override is ShaderMaterial:
			var m: ShaderMaterial = (h as MeshInstance3D).material_override
			var e := float(h.get_meta("e", 1.0))
			var th: Tween = tw(radio)
			th.tween_method(func(v: float): m.set_shader_parameter("energy", v), e * 1.8 * k, e * 0.6, 0.4)
