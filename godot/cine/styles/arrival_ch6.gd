## Chapter 6, "Across the Star Bridge": the Mountaintop (locked script scene "mountaintop", the
## turn), in the Style A film look. Plays in place of story card ch6 (and ch6_hiding, the same
## scene for a Czernobog run) when the hero reaches the final boss space. The set is
## cine/sets/mountaintop.gd: the summit in a storm, the dark Star Bridge climbing into the sky to
## Mount Gloom in its frame of torn, colourless sky.
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##  0. (music only) The storm over the top of the world: a crane in over the cloud sea, lightning,
##     the summit and the dark bridge rising into the sky, under the chapter title.
##  1. Wind on the summit. The bridge stretches up into the storm; the Hunter's ship parked
##     crooked, one leg up on a boulder. He steps out round it, halberd glowing, plants it.
##     LOW on him: HUNTER: End of the line, little toys.
##  2. Over the Hunter's shoulder: your team faces him, Pip glowing.  HUNTER: Hand over your shards...
##  3. Pip, close: it flares up, brave.  PIP: No way! Those shards belong to everyone!
##  4. Thunder: a bolt, and far up the bridge the rip in the sky cracks wider. Behind the Hunter a
##     column of gloom boils up out of the abyss and Czernobog rises out of it, huge, his wings
##     spreading; the music drops to a low drone; the team jumps back.  CZERNOBOG: Hunter. You let
##     them free my toys.  (playing as Czernobog: only a giant shadow with glowing eyes rises)
##  5. The Hunter turns to him, pleading.  HUNTER: I caught you hundreds! You promised me a way home.
##  6. Czernobog, very close, a slow push into his eyes; a held beat.  CZERNOBOG: I promise many things.
##  7. A tendril of gloom reaches from his hand and curls round the Hunter; his armour starts
##     turning glossy-dark from the feet up.  CZERNOBOG: Now you will be my shadow too.
##  8. A fast push: Young Arthur runs in front of the Hunter, sword up.  ARTHUR: Leave him alone!
##  9. (no line) Sacred Slice: Arthur leaps, a gold crescent and the great sword of light come down
##     through the gloom, and it snaps like a rope. The big slash sting.
## 10. (no line) The team pulls the Hunter free: Rex and Remy tug his cape, the gloom lets go.
##     A cheer.
## 11. The Hunter on one knee, looking at the toys.  HUNTER: You saved me. After everything I did.
## 12. He holds out the stolen shard.  HUNTER: Here. It's yours. It always was.
## 13. Pip catches the shard and flares gold.  PIP: The Forge Star is whole! Look!  A beam of
##     starlight shoots up the mountain from far below and runs along the Star Bridge, lighting
##     it tile by tile, all the way to Mount Gloom.
## 14. Far across the lit bridge: Mount Gloom in its frame of torn, colourless sky; a tiny figure in
##     chains at the dark forge waves both arms.  PIP: There's Wanda! Hang on, Wanda! We're coming!
## 15. Czernobog flinches from the light, then spreads his wings, grows bigger and lands on the
##     bridge, blocking it.  CZERNOBOG: Then come and take your toys back. If you dare.
##     (ch6_hiding / playing as Czernobog: the shadow melts in the light; the Gloom Forge flares
##     and sends one last giant shadow streaking down the bridge; it rises, blocking it.
##     PIP: Czernobog is hiding! ... / The Master is hiding! ...  The film ends here.)
## 16. Pip, close, fired up.  PIP: Okay! We dare!  Music swells; fade.
##
## As the Hunter (payne) the villain is his Shadow Twin (glossy-dark, purple eyes, dark ship and
## cape) and 5, 7, 10, 11, 12 are left out (as-variants.json): Arthur's slice pops the Shadow
## Hunter into sparkles and the stolen shard clatters onto the rock; in 13 Pip scoops it up.
## As Wanda, 14 is left out (and no Wanda stands chained at the forge).
##
## Every shot sets up the whole story it expects at its start (stage()), so a tap, a skipped
## shot or a preview that starts mid-way always finds the world in the right state. The acting is
## timed to each shot's start or to the END of its line (arrival_set.after_line), never to a word
## inside a line. The film only SHOWS the Forge Star whole: board_game._forge_catch() fills it
## after the film.
extends "res://cine/styles/arrival_set.gd"

const Set := preload("res://cine/sets/mountaintop.gd")
const Gloom := preload("res://cine/sets/gloom.gd")
const Space := preload("res://cine/cine_space.gd")
const Worlds := preload("res://cine/cine_worlds.gd")
const DRONE := "res://cine/audio/gloom_reverse.mp3"
const S_RUMBLE := "res://audio/moves/stone-rumble.mp3"
const S_WINGS := "res://audio/moves/czernobog-wings.mp3"
const S_HUFF := "res://audio/moves/czernobog-huff.mp3"
const S_SWOOP := "res://audio/moves/czernobog-swoop.mp3"
const S_CLANK := "res://audio/moves/hunter-clank.mp3"
const S_SERVO := "res://audio/moves/servo-step.mp3"
const S_SWORD := "res://audio/moves/sword-draw.mp3"
const S_HUP := "res://audio/moves/arthur-hup.mp3"
const S_STRIKE := "res://audio/moves/orbital-strike.mp3"
const S_POP := "res://audio/moves/glass-pop.mp3"
const S_BARK := "res://audio/moves/remy-bark.mp3"
const S_HAPPY := "res://audio/moves/remy-happy.mp3"
const S_REX := "res://audio/moves/rex-grunt.mp3"
const S_ROAR := "res://audio/moves/rex-roar.mp3"
const S_EEK := "res://audio/moves/wanda-eek.mp3"
const S_WARD := "res://audio/moves/shield-up.mp3"

## toy heights in this set (the Hunter is a big action figure, Remy dog-size, Czernobog a giant)
const SIZES := {"roo": 0.55, "payne": 1.3, "nightwing": 1.0, "rex": 0.9, "arthur": 0.82, "tree": 1.0,
	"rockfish": 0.8, "witch": 0.85, "bass": 0.85, "crookhook": 0.88, "jackknife": 0.85, "wolfgang": 0.9}
const HUNTER_H := 1.32
const GIANT_H := 24.0

# marks (world). The summit's flat is about 7 m round the middle; the bridge's foot is at z -7.
const HERO_AT := Vector3(0.0, 0, 2.4)
const ARTHUR_AT := Vector3(-1.3, 0, 2.75)
const REX_AT := Vector3(1.4, 0, 2.9)
const REMY_AT := Vector3(0.75, 0, 3.45)
const PIP_AT := Vector3(-0.45, 1.22, 2.05)
const HUNTER_AT := Vector3(0.0, 0, -2.3)
const HUNTER_IN := Vector3(-3.2, 0, -3.3)      # behind the ship's nose, where he steps out from
const SHIP_AT := Vector3(-4.6, 0.55, -4.6)
const GIANT_AT := Vector3(21.0, -9.0, -15.0)    # risen out of the abyss behind the Hunter, off the cliff
const GIANT_LOW := Vector3(21.0, -40.0, -15.0)  # down in the gloom, before he rises
const SWORD_S := 3.0
const TEAM_LOOK := Vector3(0.0, 0.55, 2.8)
# after the rescue: the Hunter kneels where he was, the team before him
const KNEEL_AT := Vector3(0.0, 0, -2.0)
const HERO_K := Vector3(0.15, 0, -0.55)
const ARTHUR_K := Vector3(-0.95, 0, -0.75)
const REX_K := Vector3(1.15, 0, -0.45)
const REMY_K := Vector3(0.65, 0, 0.05)
const PIP_K := Vector3(-0.3, 1.0, -0.85)
# at the bridge's foot, looking up it (shots 14 to 16)
const HERO_F := Vector3(0.0, 0, -4.5)
const ARTHUR_F := Vector3(-1.1, 0, -4.2)
const REX_F := Vector3(1.15, 0, -4.15)
const REMY_F := Vector3(0.55, 0, -3.7)
const HUNTER_F := Vector3(-2.2, 0, -3.5)
const PIP_F := Vector3(0.45, 1.25, -4.85)

var hiding := false          # Czernobog hides (card ch6_hiding, or you play as him)
var hero_a
var hunter                   # the Hunter (or his Shadow Twin on the Hunter's own run)
var team := {}               # role -> actor: "arthur", "rex", "remy" (your toy takes its own role)
var wanda                    # Wanda in chains at the Gloom Forge (shot 14)
var wanda_light: OmniLight3D
var ship
var cape
var hero_cape
var head_att: BoneAttachment3D
var eyes: Node3D             # the Hunter's eye glow
var eye_col := Color(1.0, 0.3, 0.22)
var creep: ShaderMaterial
var giant
var wings
var pillar
var rope
var coil
var slash
var sword
var beam
var shard
var comet                    # ch6_hiding shot 15: the last shadow streaking down the bridge
var _comet_m: Array = []

func _init() -> void:
	ARENA_ID = "star-bridge"
	ARENA_SCRIPT = "res://cine/sets/mountaintop.gd"

func build(player) -> void:
	hiding = scene_id == "ch6_hiding" or hero == "nightwing"
	await super(player)
	if not is_instance_valid(p):
		return
	# ch6_hiding is "the same scene": its shots 1 to 14 play ch6's recorded lines
	if scene_id == "ch6_hiding":
		for n in p.voice_files.keys():
			if int(n) != 15:
				p.voice_files[n] = "res://cine/voice/ch6/%02d.mp3" % int(n)

# ------------------------------------------------------------------ cast and props

func dress() -> void:
	eye_col = Color(1.0, 0.3, 0.22) if hero != "payne" else Color(0.8, 0.45, 1.0)
	hero_a = add_hero(float(SIZES.get(hero, 0.88)))
	for role in ["arthur", "rex", "remy"]:
		var toy: String = {"arthur": "arthur", "rex": "rex", "remy": "roo"}[role]
		if toy == hero:
			team[role] = hero_a
		else:
			team[role] = add_toy(role, toy, float(SIZES.get(toy, 0.85)))
	# the Hunter: on his own run, the villain is his Shadow Twin
	if hero == "payne":
		hunter = shadow_toy("payne", "payne", HUNTER_H)
		var vm := ShaderMaterial.new()
		vm.shader = preload("res://cine/shaders/shadow_villain.gdshader")
		for mi in hunter.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).material_overlay == ShadowLook.material():
				(mi as MeshInstance3D).material_overlay = vm
	else:
		hunter = add_toy("payne", "payne", HUNTER_H)
		creep = Set.creep_mat()
		creep.set_shader_parameter("height", HUNTER_H)
		for mi in hunter.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = creep
	cape = Space.Cape.new()
	p.world.add_child(cape)
	cape.build(0.62, 0.95, Color(0.12, 0.17, 0.38) if hero != "payne" else Color(0.06, 0.04, 0.1))
	head_att = _head_bone(hunter)
	if head_att:
		cape.follow(head_att, HUNTER_H)
		cape.fwd_from = hunter
		cape.drop = 0.06
		cape.back_off = 0.24
		eyes = _bone_eyes(head_att, HUNTER_H)
	cape.visible = false
	if hero == "payne":
		# the real Hunter is on the team: his own blue cape
		hero_cape = Space.Cape.new()
		p.world.add_child(hero_cape)
		hero_cape.build(0.62, 0.95, Color(0.12, 0.17, 0.38))
		var ha := _head_bone(hero_a)
		if ha:
			hero_cape.follow(ha, float(SIZES.payne))
			hero_cape.fwd_from = hero_a
			hero_cape.drop = 0.06
			hero_cape.back_off = 0.24
		hero_cape.visible = false
	# his ship, parked crooked with one leg up on a boulder
	ship = Space.HunterShip.new()
	p.world.add_child(ship)
	ship.build()
	ship.scale = Vector3.ONE * 0.78
	ship.gear = 1.0
	ship.thrust = 0.0
	ship.dark = 1.0 if hero == "payne" else 0.0
	ship.position = SHIP_AT
	ship.rotation = Vector3(0.05, 0.75, 0.11)
	# Wanda, chained at the Gloom Forge far up the bridge (not on her own run)
	if hero != "witch":
		wanda = add_toy("chained", "witch", 0.85)
		var wat := Set.POST + Vector3(0.75, 0.05, 0.55)
		wanda.place(wat)
		wanda.face(Set.B3)
		arena.chain(Set.POST + Vector3(0.05, 1.05, 0.05), wat + Vector3(0, 0.42, 0), 0.12)
		arena.chain(Set.POST + Vector3(0.05, 0.55, 0.05), wat + Vector3(0, 0.12, 0.05), 0.08)
		wanda.visible = false
		# the forge's glow on her (only lit for the shot that shows her)
		wanda_light = OmniLight3D.new()
		p.world.add_child(wanda_light)
		wanda_light.position = wat + Vector3(1.4, 1.6, 1.8)
		wanda_light.light_color = Color(1.0, 0.55, 0.4)
		wanda_light.light_energy = 1.6
		wanda_light.omni_range = 5.0
		wanda_light.shadow_enabled = false
		wanda_light.visible = false
	# Czernobog: the giant from the Gloom (cine/sets/gloom.gd), with wings that spread
	giant = Gloom.Giant.new()
	p.world.add_child(giant)
	giant.build(GIANT_H)
	giant.visible = false
	if giant.has_model():
		_finish_giant()
	else:
		# his model is in the late art pack (gloom.gd builds him when it lands): wings and eyes then
		var packs: Node = p.get_node_or_null("/root/Packs")
		if packs and packs.has_signal("rest_ready"):
			packs.rest_ready.connect(_finish_giant, CONNECT_ONE_SHOT)
	pillar = Set.GloomPillar.new()
	p.world.add_child(pillar)
	pillar.build(6.5, 34.0)
	pillar.position = GIANT_AT + Vector3(0, -26.0, 0)
	rope = Set.GloomRope.new()
	p.world.add_child(rope)
	rope.from_fn = func() -> Vector3: return giant_hand()
	rope.to_fn = func() -> Vector3: return hunter.global_position + Vector3(0, HUNTER_H * 0.45, 0)
	rope.coil_r = 0.42
	rope.coil_h = HUNTER_H * 0.55
	rope.radius = 0.24
	rope.visible = false
	coil = Set.GloomCoil.new()
	hunter.add_child(coil)
	coil.build(0.42, HUNTER_H * 1.05)
	slash = Set.Slash.new()
	p.world.add_child(slash)
	slash.build(1.5, 2.4, 0.22)
	sword = Set.LightSword.new()
	p.world.add_child(sword)
	sword.build(SWORD_S)
	beam = Set.StarBeam.new()
	p.world.add_child(beam)
	beam.build(Vector3(0.0, -22.0, -40.0), Vector3(0.0, 0.2, -7.2), 0.55)
	shard = Props.Shard.new()
	p.world.add_child(shard)
	shard.trail.emitting = false
	shard.visible = false
	# ch6_hiding: the last shadow the forge sends, a ball of boiling gloom
	comet = Node3D.new()
	p.world.add_child(comet)
	var rr := RandomNumberGenerator.new()
	rr.seed = 5
	for i in 7:
		var q := QuadMesh.new()
		var s := rr.randf_range(2.2, 3.6)
		q.size = Vector2(s, s)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		var cm = Props.storm_mat(1.0, rr.randf() * 9.0, true)
		cm.set_shader_parameter("swirl", 1.2)
		mi.material_override = cm
		mi.position = Vector3(rr.randf_range(-0.8, 0.8), rr.randf_range(-0.6, 0.6), rr.randf_range(-0.8, 0.8))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		comet.add_child(mi)
		_comet_m.append(cm)
	Props.halo(comet, Vector3.ZERO, 7.0, Color(0.7, 0.3, 1.0), 0.9, 1.0)
	comet.visible = false

## his spreading wings, and the hiding shadow's violet eyes (once his model is in)
func _finish_giant() -> void:
	if not is_instance_valid(giant) or not giant.has_model() or wings != null:
		return
	wings = Set.SpreadWings.new()
	wings.build(giant)
	wings.spread = 0.0
	if hiding:
		# only a shadow with glowing eyes: black against the sky, violet eyes
		for pair in giant.eye_halo:
			for h in pair:
				(h.material_override as ShaderMaterial).set_shader_parameter("color", Color(0.78, 0.42, 1.0))

## The storm's light on top of the moonlight: a cold blue key, a violet fill, the summit dim.
func style_light() -> void:
	arena.sun.light_energy = 0.62
	arena.sun.light_color = Color(0.72, 0.76, 1.0)
	arena.fill.light_energy = 0.32
	arena.fill.light_color = Color(0.55, 0.42, 0.9)
	arena.env.ambient_light_energy = 0.5
	arena.env.ambient_light_color = Color(0.42, 0.42, 0.6)
	arena.env.fog_light_color = Color("#2C2A44")

## Cinema subtitles (Style A); when Czernobog hides, nobody names him (the shadow speaks).
func make_sub(_pl, root: Control, nm: String, text: String, who: String) -> void:
	if hiding and who == "nightwing":
		nm = ""
	LOOK.make_sub(root, nm, text, who)

# ------------------------------------------------------------------ the story's state

## Put the whole world where shot `n` expects it at its start (taps, skipped shots, previews).
func stage(n: int) -> void:
	kill_tweens()
	var pay := hero == "payne"
	# the team
	var spots := {"hero": HERO_AT, "arthur": ARTHUR_AT, "rex": REX_AT, "remy": REMY_AT}
	if n >= 11 and n <= 13:
		spots = {"hero": HERO_K, "arthur": ARTHUR_K, "rex": REX_K, "remy": REMY_K}
	elif n >= 14:
		spots = {"hero": HERO_F, "arthur": ARTHUR_F, "rex": REX_F, "remy": REMY_F}
	for role in spots:
		var a = hero_a if role == "hero" else team[role]
		if a == hero_a and role != "hero":
			continue
		var at: Vector3 = spots[role]
		var look := HUNTER_AT if n < 11 else (KNEEL_AT if n <= 13 else Set.bridge_point(0.2))
		put(a, at, look)
		_rest(a)
	# where Arthur ended up (shots 8 to 10: in front of the Hunter)
	if n >= 9 and n <= 10:
		var ar = team.arthur
		put(ar, arthur_guard(), giant_at_now())
	# Pip
	pip.visible = true
	var pat := PIP_AT if n < 11 else (PIP_K if n <= 13 else PIP_F)
	pip_at(pat, HUNTER_AT + Vector3(0, 1.0, 0) if n < 11 else (KNEEL_AT + Vector3(0, 0.8, 0) if n <= 13 else Set.bridge_point(0.25)), 1.0)
	pip.light.omni_range = 3.2
	# the Hunter
	var hunter_on := n >= 1 and (n <= 9 if pay else true)
	hunter.visible = hunter_on
	cape.visible = hunter_on
	hunter.p_tremble = 0.0
	hunter.hop_y = 0.0
	_rest(hunter)
	if n <= 1:
		put(hunter, HUNTER_IN, HUNTER_AT)
	elif n <= 4:
		put(hunter, HUNTER_AT, TEAM_LOOK)
	elif n <= 10:
		put(hunter, HUNTER_AT, giant_at_now())
	elif n <= 13:
		put(hunter, KNEEL_AT, HERO_K)
		kneel(1.0)
	else:
		put(hunter, HUNTER_F, Set.bridge_point(0.2))
	hunter.visible = hunter_on
	cape.visible = hunter_on
	Worlds.eye_glow_set(eyes, 0.9 if hunter_on else 0.0)
	if hero_cape:
		hero_cape.visible = true
	# the gloom on him
	if creep:
		creep.set_shader_parameter("base_y", 0.0)
		creep.set_shader_parameter("level", 0.6 if (n >= 8 and n <= 10) else 0.0)
	coil.amount = 0.8 if (n >= 8 and n <= 10 and not pay) else 0.0
	rope.reset()
	rope.visible = n >= 8 and n <= 9 and not pay
	rope.reach = 1.0
	slash.visible = false
	sword.visible = false
	# Czernobog (or the shadow)
	giant.visible = n >= 5 or n == 4
	giant.scale = Vector3.ONE
	giant.position = GIANT_AT if n >= 5 else GIANT_LOW
	giant.face_dir(HUNTER_AT - GIANT_AT)
	giant.look = 1.0
	giant.look_at_dir = (HUNTER_AT + Vector3(0, 1, 0) - giant_head_at()).normalized()
	giant.eye = 1.0 if n >= 5 else 0.0
	giant.arms = 0.0
	giant.breathe = 1.0
	giant.shade = 1.0 if hiding else 0.0
	if wings:
		wings.spread = 1.0 if (n >= 5 and not hiding) else 0.0
	pillar.position = GIANT_AT + Vector3(0, -26.0, 0)
	pillar.amount = 1.0 if (n >= 5 and n <= 15) else 0.0
	pillar.scale = Vector3.ONE
	if n >= 8 and n <= 9 and not pay:
		giant.arms = 0.55
	# the sky and the bridge
	arena.tear_m.set_shader_parameter("open", 0.4 if n < 4 else 0.72)
	arena.tear_m.set_shader_parameter("flash", 0.0)
	arena.set_lit(1.0 if n >= 14 else 0.0)
	beam.run = 0.0
	arena.cloud_m.set_shader_parameter("glow_e", 0.0)
	arena.forge_m.set_shader_parameter("energy", 1.6)
	# the shard
	shard.visible = false
	shard.scale = Vector3.ONE * 0.9
	if pay and (n == 13):
		shard.visible = true
		shard.global_position = HUNTER_AT + Vector3(0.1, 0.12, 0.25)
	if wanda:
		wanda.visible = n >= 13
		_rest(wanda)
		wanda_light.visible = n == 14
	comet.visible = false
	pip.glow = 1.0

func jump_state(n: int) -> void:
	stage(n)

## every pose value back to rest
func _rest(a) -> void:
	for k in ["p_lean", "p_squash", "p_jaw", "p_head", "p_arm_f", "p_arm_b", "p_arm_out", "p_twist", "p_tail", "p_look", "p_excite", "p_tremble", "p_dizzy"]:
		a.set(k, 0.0)
	a.hop_y = 0.0

## the Hunter down on one knee (k 1) or standing (k 0)
func kneel(k: float) -> void:
	hunter.hop_y = -0.5 * k
	hunter.p_lean = 0.3 * k
	hunter.p_head = -0.15 * k
	hunter.p_squash = -0.08 * k

## where Czernobog is now (his feet are far below: a point level with the summit, under him)
func giant_at_now() -> Vector3:
	return Vector3(giant.position.x, 0.0, giant.position.z)

## a camera spot out past Arthur, looking back at him and the Hunter: `out` metres from the
## Hunter toward Czernobog, `side` to the side, `up` high
func guard_cam(out: float, side: float, up: float) -> Vector3:
	var d := (GIANT_AT - HUNTER_AT)
	d.y = 0.0
	d = d.normalized()
	var sd := d.cross(Vector3.UP).normalized()
	return HUNTER_AT + d * out + sd * side + Vector3(0, up, 0)

## Arthur's spot in front of the Hunter, between him and Czernobog
func arthur_guard() -> Vector3:
	var d := (GIANT_AT - HUNTER_AT)
	d.y = 0.0
	return HUNTER_AT + d.normalized() * 1.15

## his reaching hand, out in front of his chest (where the gloom tendril comes from)
func giant_hand() -> Vector3:
	if not is_instance_valid(giant):
		return Vector3.ZERO
	return giant.global_transform * (Vector3(0.42, 0.92 + 0.12 * float(giant.arms), 0.2) * float(giant.k))

func giant_eyes() -> Vector3:
	return giant.eye_point()

## where his head is when he stands risen (GIANT_AT)
func giant_head_at() -> Vector3:
	return GIANT_AT + Vector3(0, GIANT_H * 0.86, 0)

## a camera spot in front of his face: `dist` out along where he faces, `side` to his left (+)
## or right, `up` above his eyes
func giant_front(dist: float, side: float, up: float) -> Vector3:
	var f: Vector3 = giant.global_basis.x
	f.y = 0.0
	f = f.normalized()
	var sd := f.cross(Vector3.UP).normalized()
	return giant_eyes() + f * dist + sd * side + Vector3(0, up, 0)

## the point on the gloom tendril where the slice cuts it (a little way out from the Hunter)
func cut_point() -> Vector3:
	return (rope.to_fn.call() as Vector3).lerp(rope.from_fn.call(), 0.14)

## his eyes pulse with his words (he has no jaw to move): over `dur` seconds from now
func giant_say(dur: float) -> void:
	var t: Tween = tw(giant)
	var k := maxi(2, int(dur / 0.8))
	for i in k:
		t.tween_property(giant, "eye", 1.38, 0.18).set_trans(Tween.TRANS_SINE)
		t.tween_property(giant, "eye", 1.0, dur / k - 0.18).set_trans(Tween.TRANS_SINE)

func hunter_head() -> Vector3:
	if head_att and is_instance_valid(head_att):
		return head_att.global_position + Vector3(0, HUNTER_H * 0.08, 0)
	# (his `at` mark, not the node: a walking toy's node lags behind its model)
	return hunter.at + Vector3(0, HUNTER_H * 0.85, 0)

func _head_bone(a) -> BoneAttachment3D:
	for s in a.find_children("*", "Skeleton3D", true, false):
		var sk := s as Skeleton3D
		var bi := sk.find_bone("head")
		if bi >= 0:
			var att := BoneAttachment3D.new()
			att.bone_name = "head"
			sk.add_child(att)
			return att
	return null

func _bone_eyes(att: BoneAttachment3D, toy_h: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = "EyeGlow"
	att.add_child(holder)
	var k := 1.0 / maxf(0.00001, att.global_basis.get_scale().x)
	holder.position = Vector3(0.11, 0.09, 0.0) * toy_h * k
	holder.set_meta("k", k)
	var sizes := [0.07, 0.07, 0.2]
	var offs := [Vector3(0, 0, 0.045), Vector3(0, 0, -0.045), Vector3.ZERO]
	for i in 3:
		var g = Props.halo(holder, offs[i] * k, sizes[i] * k, eye_col, 0.0, 1.0 if i == 2 else 0.0)
		g.set_meta("e", 2.6 if i < 2 else 0.9)
	Worlds.eye_glow_set(holder, 0.0)
	return holder

func _eye_tint(c: Color) -> void:
	if eyes == null:
		return
	for g in eyes.get_children():
		(g.material_override as ShaderMaterial).set_shader_parameter("color", c)

## a lightning stroke somewhere in the storm round the summit
func bolt(from: Vector3, to: Vector3, gain := 0.7) -> void:
	arena.lightning(p.cam, from, to)
	p.flash(0.22, 0.35, Color(0.8, 0.8, 1.0))
	p.sfx_file("thunder", randf_range(0.8, 0.95), gain)

func role(r: String):
	return team[r]

# ------------------------------------------------------------------ the shots

func shots(_pl) -> Array:
	var S := []
	var pay := hero == "payne"
	var cut_in := {"kind": "cut"}

	# 0. Music only. The storm over the top of the world: a crane in over the cloud sea, past the
	#    storm banks, lightning, to the summit with the dark bridge climbing away into the sky.
	var s0 := {"n": 0, "in": {"kind": "dip", "dur": 0.4, "open": 1.8},
		"setup": func():
			stage(0)
			hunter.visible = false
			cape.visible = false
			for a in [hero_a, team.arthur, team.rex, team.remy]:
				a.visible = false
			pip.visible = false,
		"music": {"track": "battle-star-bridge", "fade": 3.0, "vol": 0.45},
		"cam": {"from": {"pos": Vector3(46.0, 18.0, 52.0), "look": Vector3(0.0, 8.0, -30.0), "fov": 48.0},
			"via": {"pos": Vector3(26.0, 8.0, 30.0)},
			"to": {"pos": Vector3(7.5, 3.4, 13.5), "look": Vector3(-0.5, 3.2, -14.0), "fov": 44.0},
			"move": 8.6, "ease": "inout"},
		"ev": [
			[0.8, func():
				title_card(2.6)
				p.sfx_file(SPARKLE, 0.8, 0.3)],
			[2.3, func(): bolt(Vector3(-60, 70, -160), Vector3(-48, -20, -140), 0.5), "fx"],
			[5.6, func(): bolt(Vector3(70, 75, -110), Vector3(58, -22, -96), 0.6), "fx"],
			[7.4, func(): p.sfx_file("whoosh", 0.55, 0.25), "fx"],
		],
		"len": 9.6, "line": false}
	S.append(s0)

	# 1. Wind on the summit. The bridge stretches up into the storm, the ship parked crooked. The
	#    Hunter steps out round its nose, halberd glowing, and plants it. LOW on him: the line.
	var s1 := {"n": 1, "in": DIP,
		"setup": func():
			stage(1)
			for a in [hero_a, team.arthur, team.rex, team.remy]:
				a.visible = false
			pip.visible = false,
		"cam": {"from": {"pos": Vector3(3.6, 0.8, 4.6), "look": Vector3(-2.4, 2.4, -6.5), "fov": 46.0},
			"to": {"pos": Vector3(3.2, 0.75, 4.2), "look": Vector3(-1.9, 2.2, -6.0), "fov": 44.0},
			"move": 3.4, "ease": "inout"},
		"ev": [
			[0.4, func(): cape.gust = 0.6],
			[0.9, func():
				hunter.walk_to(HUNTER_AT, 2.3)
				p.sfx_file(S_SERVO, 0.85, 0.35)],
			[1.7, func(): p.sfx_file(S_SERVO, 0.8, 0.3), "fx"],
			[2.5, func(): p.sfx_file(S_SERVO, 0.85, 0.3), "fx"],
			[3.3, func():
				# he stops, turns square to the camera's side (where the toys will be) and plants it
				hunter.face(TEAM_LOOK)
				hunter.pose_to({"p_arm_f": 0.5, "p_lean": -0.08, "p_head": 0.1}, 0.18, 0.5, 0.4)
				p.sfx_file(S_CLANK, 0.9, 0.55)
				p.shake(0.15)],
		],
		"line_at": 4.6, "hold": hold_for(1, 1.4)}
	cut(s1, 3.9, {"from": {"pos": Vector3(0.75, 0.42, -0.2), "look": func(): return hunter_head() + Vector3(0, -0.05, 0), "fov": 36.0},
		"to": {"pos": Vector3(0.7, 0.4, -0.35), "look": func(): return hunter_head() + Vector3(0, -0.05, 0), "fov": 34.0},
		"move": 0.1, "ease": "inout", "drift": Vector3(0, 0, -0.03)})
	after_line(s1, 0.3, func(): hunter.pose_to({"p_head": -0.08, "p_lean": 0.1}, 0.3, 0.6, 0.5))
	S.append(s1)

	# 2. Over the Hunter's shoulder: your team faces him in the wind, Pip glowing among them.
	var s2 := {"n": 2, "in": cut_in,
		"setup": func():
			stage(2)
			cape.gust = 0.5
			pip.glow = 1.15,
		"cam": {"from": {"pos": Vector3(0.62, 1.6, -3.55), "look": TEAM_LOOK + Vector3(0, 0.15, 0), "fov": 40.0},
			"to": {"pos": Vector3(0.58, 1.58, -3.4), "look": TEAM_LOOK + Vector3(0, 0.15, 0), "fov": 38.0},
			"move": 1.0, "ease": "inout", "drift": Vector3(0, 0, 0.05)},
		"ev": [
			[0.3, func():
				hero_a.pose_to({"p_lean": 0.12, "p_arm_out": 0.3}, 0.25)
				team.rex.pose_to({"p_lean": 0.2, "p_jaw": 0.3}, 0.25)
				team.remy.pose_to({"p_lean": 0.25, "p_head": -0.2}, 0.25)],
			[0.9, func(): p.sfx_file(S_REX, 0.95, 0.3)],
		],
		"line_at": 1.7, "hold": hold_for(2, 1.2)}
	after_line(s2, 0.2, func():
		team.remy.pose_to({"p_lean": 0.4, "p_head": -0.3, "p_jaw": 0.5}, 0.15, 0.6, 0.4)
		p.sfx_file(S_BARK, 0.9, 0.35))
	S.append(s2)

	# 3. Pip, close: a squash, it flares up bright and brave, and answers him.
	var s3 := {"n": 3, "in": cut_in,
		"setup": func():
			stage(3)
			pip.worry = 0.3,
		"cam": {"from": {"pos": PIP_AT + Vector3(1.0, -0.12, -2.2), "look": PIP_AT + Vector3(0, -0.05, 0), "fov": 32.0},
			"to": {"pos": PIP_AT + Vector3(0.92, -0.1, -2.0), "look": PIP_AT + Vector3(0, -0.03, 0), "fov": 30.0},
			"move": 0.9, "ease": "inout"},
		"ev": [
			[0.35, func():
				pip.hop(-0.06, 0.2)
				tw(pip).tween_property(pip, "worry", 0.0, 0.25)
				var t: Tween = tw(pip)
				t.tween_interval(0.15)
				t.tween_property(pip, "glow", 1.25, 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				t.tween_property(pip, "glow", 1.05, 0.5)
				tw(pip).tween_property(pip, "at", PIP_AT + Vector3(0, 0.08, -0.12), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx_file("charge", 1.7, 0.22)],
		],
		"line_at": 1.5, "hold": hold_for(3, 1.1)}
	pip_bounce(1.25, s3.ev, 0.12)
	after_line(s3, 0.1, func(): pip.hop(0.1, 0.26))
	S.append(s3)

	# 4. Thunder. A bolt, and far up the bridge the rip in the sky cracks wider. Then behind the
	#    Hunter the gloom boils up out of the abyss and Czernobog rises out of it, huge, wings
	#    spreading (or, when he hides, only a giant shadow with glowing eyes); the music drops to
	#    a low drone; the team jumps back. He speaks to the Hunter.
	var giant_look := func(): return giant.position + Vector3(0, GIANT_H * 0.72 * giant.scale.y, 0)
	var s4 := {"n": 4, "in": cut_in,
		"setup": func():
			stage(4)
			giant.visible = true
			pillar.amount = 0.0,
		"music": {"stop": 1.4},
		"cam": {"from": {"pos": Vector3(1.4, 1.0, 5.6), "look": Vector3(6.0, 14.0, -60.0), "fov": 44.0},
			"to": {"pos": Vector3(1.3, 1.05, 5.3), "look": Vector3(7.0, 16.0, -60.0), "fov": 42.0},
			"move": 2.2, "ease": "inout"},
		"ev": [
			[0.25, func():
				bolt(Vector3(14, 80, -120), Vector3(9, 26, -88), 0.9)
				p.shake(0.25)],
			[0.75, func():
				# the rip at the end of the bridge cracks wider
				var t: Tween = tw(arena)
				t.tween_method(func(v: float): arena.tear_m.set_shader_parameter("open", v), 0.4, 0.72, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				var tf: Tween = tw(arena)
				tf.tween_method(func(v: float): arena.tear_m.set_shader_parameter("flash", v), 1.0, 0.0, 1.2)
				p.sfx_file(S_RUMBLE, 0.7, 0.6)
				p.flash(0.15, 0.6, Color(0.75, 0.5, 1.0))],
			[2.4, func():
				# the gloom boils up out of the abyss behind the Hunter
				tw(pillar).tween_property(pillar, "amount", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
				p.music(DRONE, 2.0, 0.9)
				p.sfx_file(S_RUMBLE, 0.55, 0.8)
				p.shake(0.2)],
			[2.8, func():
				var t: Tween = tw(giant)
				t.tween_property(giant, "position", GIANT_AT, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				p.sfx_file(S_HUFF, 0.7, 0.5)
				for a in [hero_a, team.arthur, team.rex, team.remy]:
					startle(a, GIANT_AT, 1.4)
				pip_flinch(GIANT_AT)],
			[3.6, func(): p.shake(0.35), "fx"],
			[4.7, func():
				tw(giant).tween_property(giant, "eye", 1.25, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx_file(S_HUFF, 0.6, 0.6)],
			[5.2, func():
				if wings and not hiding:
					tw(wings).tween_property(wings, "spread", 1.0, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					p.sfx_file(S_WINGS, 0.75, 0.9)
					p.sfx_file("whoosh-big", 0.6, 0.5)
				else:
					p.sfx_file(S_SWOOP, 0.55, 0.6)
				tw(giant).tween_property(giant, "eye", 1.0, 0.6).set_delay(0.6)
				hunter.turn_toward(giant_at_now(), 0.5)
				hunter.pose_to({"p_lean": -0.2, "p_head": 0.35}, 0.3)],
		],
		"line_at": 7.0, "hold": hold_for(4, 2.6)}
	# low behind the team, past the Hunter: the abyss where the gloom comes up
	cut(s4, 2.3, {"from": {"pos": Vector3(-4.2, 0.5, 5.6), "look": Vector3(13.0, 1.5, -14.0), "fov": 54.0},
		"to": {"pos": Vector3(-4.1, 0.45, 5.4), "look": Vector3(14.0, 6.5, -14.0), "fov": 54.0}, "move": 3.8, "ease": "inout"})
	# then up at him over the Hunter, small below him
	cut(s4, 6.3, {"from": {"pos": Vector3(-5.6, 0.35, 5.2), "look": func(): return giant.position + Vector3(-3.0, GIANT_H * 0.6, 0), "fov": 56.0},
		"to": {"pos": Vector3(-5.62, 0.34, 5.24), "look": func(): return giant.position + Vector3(-3.0, GIANT_H * 0.6, 0), "fov": 55.8}, "move": 0.1, "ease": "inout", "drift": Vector3(-0.01, -0.004, 0.025)})
	s4.ev.append([7.0, func(): giant_say(line_len(4))])
	after_line(s4, 0.4, func():
		hunter.pose_to({"p_lean": -0.12, "p_head": 0.25, "p_tremble": 0.12}, 0.3))
	S.append(s4)

	# 5. The Hunter turns to him, pleading, arms out: he did everything he was told.
	var s5 := {"n": 5, "in": cut_in,
		"setup": func():
			stage(5)
			hunter.face(TEAM_LOOK),
		"cam": {"from": {"pos": Vector3(-2.0, 0.7, -0.3), "look": Vector3(2.6, 2.6, -4.6), "fov": 46.0},
			"to": {"pos": Vector3(-1.9, 0.68, -0.45), "look": Vector3(2.6, 2.7, -4.6), "fov": 44.0},
			"move": 0.8, "ease": "inout", "drift": Vector3(0, 0, 0.04)},
		"ev": [
			[0.25, func():
				wind_turn(hunter, giant_at_now(), 0.45)
				p.sfx_file(S_SERVO, 0.9, 0.3)],
			[1.2, func():
				hunter.pose_to({"p_arm_out": 0.8, "p_arm_f": 0.7, "p_lean": 0.18, "p_head": 0.3}, 0.3, line_len(5), 0.5)],
		],
		"line_at": 1.4, "hold": hold_for(5, 1.2)}
	after_line(s5, 0.15, func(): hunter.pose_to({"p_head": 0.1, "p_lean": 0.05}, 0.3))
	S.append(s5)

	# 6. Czernobog, very close: a slow push into his eyes. A held beat before he answers.
	var s6 := {"n": 6, "in": cut_in,
		"setup": func():
			stage(6)
			giant.look_at_dir = (HUNTER_AT - giant_head_at()).normalized(),
		"cam": {"from": {"pos": func(): return giant_front(12.5, 2.4, -2.2), "look": giant_eyes, "fov": 32.0},
			"to": {"pos": func(): return giant_front(11.0, 2.1, -1.9), "look": giant_eyes, "fov": 30.0},
			"move": 1.4, "ease": "inout"},
		"ev": [
			[0.6, func():
				giant.breathe = 1.6
				p.sfx_file(S_HUFF, 0.55, 0.55)],
			[1.4, func(): tw(giant).tween_property(giant, "eye", 1.35, 0.4).set_trans(Tween.TRANS_SINE)],
		],
		"line_at": 2.6, "hold": hold_for(6, 1.8)}
	s6.ev.append([2.6, func(): giant_say(line_len(6))])
	S.append(s6)

	# 7. Gloom curls round the Hunter: a tendril reaches from his hand and coils round him, and his
	#    armour starts turning glossy-dark from the feet up. (Not on the Hunter's own run.)
	var s7 := {"n": 7, "in": cut_in,
		"setup": func():
			stage(7)
			rope.visible = true
			rope.reach = 0.0,
		"cam": {"from": {"pos": Vector3(-3.4, 0.9, 1.1), "look": Vector3(3.0, 2.6, -5.0), "fov": 50.0},
			"to": {"pos": Vector3(-3.2, 0.88, 0.9), "look": Vector3(3.0, 2.4, -4.8), "fov": 48.0},
			"move": 1.0, "ease": "inout", "drift": Vector3(0, 0, 0.06)},
		"ev": [
			[0.15, func(): tw(giant).tween_property(giant, "arms", 0.55, 1.2).set_trans(Tween.TRANS_SINE)],
			[0.4, func():
				tw(rope).tween_property(rope, "reach", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				p.sfx_file(S_SWOOP, 0.6, 0.5)],
			[1.2, func():
				tw(coil).tween_property(coil, "amount", 0.8, 3.0).set_trans(Tween.TRANS_SINE)
				hunter.gasp(1.4)
				p.sfx_file(S_CLANK, 0.7, 0.4)],
			[1.6, func():
				if creep:
					var t: Tween = tw(hunter)
					t.tween_method(func(v: float): creep.set_shader_parameter("level", v), 0.0, 0.6, 4.4).set_trans(Tween.TRANS_SINE)
				hunter.pose_to({"p_tremble": 0.35, "p_arm_out": 0.6, "p_lean": -0.15}, 0.3)],
			[3.0, func():
				for a in [hero_a, team.arthur, team.rex, team.remy]:
					a.pose_to({"p_lean": -0.15, "p_tremble": 0.2}, 0.25)
				pip_flinch(HUNTER_AT)],
		],
		"line_at": 1.6, "hold": hold_for(7, 1.8)}
	s7.ev.append([1.6, func(): giant_say(line_len(7))])
	# close on his helmet: the dark climbing, his eyes flickering violet
	cut_after_line(s7, 0.15, {"from": {"pos": guard_cam(2.9, -1.1, 0.95), "look": func(): return hunter_head() + Vector3(0, -0.45, 0), "fov": 34.0},
		"to": {"pos": guard_cam(2.6, -1.0, 0.92), "look": func(): return hunter_head() + Vector3(0, -0.4, 0), "fov": 33.0}, "move": 1.6, "ease": "inout"})
	after_line(s7, 0.5, func():
		_eye_tint(Color(0.8, 0.45, 1.0))
		var t: Tween = tw(hunter)
		t.tween_interval(0.35)
		t.tween_callback(func(): _eye_tint(eye_col))
		t.tween_interval(0.25)
		t.tween_callback(func(): _eye_tint(Color(0.8, 0.45, 1.0))))
	S.append(s7)

	# 8. A fast push in: Young Arthur runs in front of the Hunter and squares up to Czernobog.
	var s8 := {"n": 8, "in": cut_in,
		"setup": func():
			stage(8)
			if not pay:
				_eye_tint(Color(0.8, 0.45, 1.0)),
		"cam": {"from": {"pos": guard_cam(5.6, 2.2, 0.85), "look": HUNTER_AT + Vector3(0.4, 0.75, -0.2), "fov": 44.0},
			"to": {"pos": guard_cam(3.0, 1.0, 0.6), "look": HUNTER_AT + Vector3(0.6, 0.72, -0.3), "fov": 40.0},
			"move": 0.85, "ease": "out"},
		"ev": [
			[0.05, func():
				var ar = team.arthur
				dash(ar, arthur_guard(), 0.75)
				p.sfx_file("whoosh", 1.3, 0.4)
				p.sfx_file(S_HUP, 1.0, 0.6)],
			[1.05, func():
				var ar = team.arthur
				ar.face(giant_at_now())
				ar.pose_to({"p_arm_f": 1.2, "p_lean": 0.2, "p_squash": -0.06, "p_head": 0.25}, 0.18)
				p.sfx_file(S_SWORD, 1.0, 0.6)],
		],
		"line_at": 1.45, "hold": hold_for(8, 1.0)}
	S.append(s8)

	# 9. (no line) Arthur's Sacred Slice: a crouch, a leap, a crescent of gold and the great sword of
	#    light come down through the gloom; it snaps like a rope. On the Hunter's own run the slice
	#    pops the Shadow Hunter into sparkles and the stolen shard clatters onto the rock.
	var cut_pt := func() -> Vector3: return cut_point()
	var s9 := {"n": 9, "in": cut_in,
		"setup": func(): stage(9),
		"cam": {"from": {"pos": Vector3(-3.0, 0.6, 0.5), "look": Vector3(3.6, 2.6, -5.2), "fov": 56.0},
			"to": {"pos": Vector3(-2.9, 0.62, 0.35), "look": Vector3(3.6, 2.9, -5.2), "fov": 55.0},
			"move": 1.8, "ease": "inout"},
		"ev": [
			[0.15, func():
				var ar = team.arthur
				ar.pose_to({"p_squash": -0.16, "p_arm_f": 2.2, "p_lean": -0.25, "p_head": 0.4}, 0.25)
				p.sfx_file("charge", 1.2, 0.45)],
			[0.7, func():
				var ar = team.arthur
				var to: Vector3 = arthur_guard() + (GIANT_AT - HUNTER_AT).normalized() * 0.4 * Vector3(1, 0, 1)
				ar.leap_to(to, 1.3, 0.6, 0.05)
				ar.pose_to({"p_arm_f": -0.4, "p_lean": 0.5}, 0.12, 0.6, 0.4)
				p.sfx_file(S_HUP, 1.1, 0.7)
				var sp: Vector3 = cut_pt.call() if not pay else HUNTER_AT + Vector3(0, 0.8, 0)
				slash.global_position = sp
				slash.look_at(sp + (p.cam.global_position - sp).normalized(), Vector3.UP)
				slash.rotate_object_local(Vector3.BACK, -0.6)
				slash.sweep(0.34)
				p.sfx_file(S_SWORD, 0.8, 0.8)],
			[0.85, func():
				# the great sword of light plunges out of the storm through the gloom
				var sp: Vector3 = cut_pt.call() if not pay else HUNTER_AT + Vector3(0, 0.8, 0)
				sword.visible = true
				sword.global_position = Vector3(sp.x, 22.0, sp.z)
				sword.rotation = Vector3(0, 0.4, 0)
				var t: Tween = tw(sword)
				t.tween_property(sword, "global_position", Vector3(sp.x, 1.58 * SWORD_S - 0.2, sp.z), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_interval(0.35)
				t.tween_property(sword, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				t.tween_callback(func(): sword.visible = false; sword.scale = Vector3.ONE * SWORD_S)],
			[1.1, func():
				var sp: Vector3 = cut_pt.call() if not pay else HUNTER_AT + Vector3(0, 0.8, 0)
				p.flash(0.55, 0.5, Color(1.0, 0.85, 0.5))
				p.shake(0.6)
				p.sfx_file(S_STRIKE, 1.0, 0.8)
				p.sfx_file(S_POP, 0.8, 0.7)
				p.sfx_file("boom", 1.1, 0.5)
				Props.sparks(p.world, sp, 60, Color(2.6, 1.8, 0.6), 4.0)
				Props.sparks(p.world, Vector3(sp.x, 0.1, sp.z), 40, Color(2.6, 1.9, 0.8), 3.0)
				if not pay:
					rope.snap(0.5)
					tw(giant).tween_property(giant, "eye", 1.9, 0.12)
					tw(giant).tween_property(giant, "arms", 0.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					giant.look_at_dir = Vector3(0.3, 0.6, -0.7)
					p.sfx_file(S_HUFF, 0.75, 0.7)
				else:
					# the Shadow Hunter pops into sparkles; the stolen shard clatters onto the rock
					hunter.visible = false
					cape.visible = false
					Worlds.eye_glow_set(eyes, 0.0)
					Props.sparks(p.world, HUNTER_AT + Vector3(0, 0.7, 0), 70, Color(1.6, 0.7, 2.6), 3.4)
					shard.visible = true
					shard.global_position = HUNTER_AT + Vector3(0, 0.9, 0)
					var t: Tween = tw(shard)
					t.tween_property(shard, "global_position", HUNTER_AT + Vector3(0.1, 0.12, 0.25), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					t.tween_property(shard, "global_position", HUNTER_AT + Vector3(0.1, 0.32, 0.25), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					t.tween_property(shard, "global_position", HUNTER_AT + Vector3(0.1, 0.12, 0.25), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					t.tween_callback(func(): p.sfx_file("land", 1.6, 0.4))],
			[1.5, func():
				if not pay:
					tw(giant).tween_property(giant, "eye", 1.0, 0.8)
					tw(coil).tween_property(coil, "amount", 0.45, 1.0)
				var ar = team.arthur
				ar.pose_to({"p_arm_f": 0.6, "p_lean": 0.1, "p_squash": 0.0}, 0.3)],
		],
		"len": 4.8, "line": false}
	# in front of Arthur as he lands, sword up, the Hunter free behind him (or the shard on the rock)
	cut(s9, 1.75, {"from": {"pos": guard_cam(3.4, -1.7, 0.75) if not pay else Vector3(-1.2, 0.5, 0.2),
			"look": HUNTER_AT + Vector3(0.45, 0.75, -0.2) if not pay else HUNTER_AT + Vector3(0.1, 0.2, 0.2), "fov": 42.0},
		"to": {"pos": guard_cam(3.1, -1.55, 0.72) if not pay else Vector3(-1.1, 0.5, 0.05),
			"look": HUNTER_AT + Vector3(0.45, 0.78, -0.2) if not pay else HUNTER_AT + Vector3(0.1, 0.2, 0.2), "fov": 40.0}, "move": 3.0, "ease": "inout"})
	S.append(s9)

	# 10. (no line) The team pulls the Hunter free: Rex and Remy grab his cape and tug, Arthur and
	#     your toy push the gloom off him; it lets go, he stumbles back, and everyone cheers.
	var s10 := {"n": 10, "in": cut_in,
		"setup": func():
			stage(10)
			_eye_tint(Color(0.8, 0.45, 1.0))
			var back := (HUNTER_AT - GIANT_AT)
			back.y = 0.0
			back = back.normalized()
			var side := back.cross(Vector3.UP).normalized()
			put(team.rex, HUNTER_AT + back * 0.75 + side * 0.32, HUNTER_AT)
			put(team.remy, HUNTER_AT + back * 0.7 - side * 0.28, HUNTER_AT)
			if hero_a != team.rex and hero_a != team.remy and hero_a != team.arthur:
				put(hero_a, HUNTER_AT + side * 0.75 + back * 0.15, HUNTER_AT),
		"cam": {"from": {"pos": Vector3(2.9, 0.95, 0.6), "look": Vector3(0.0, 0.75, -1.9), "fov": 44.0},
			"to": {"pos": Vector3(2.75, 0.92, 0.4), "look": Vector3(0.0, 0.75, -1.9), "fov": 42.0},
			"move": 3.6, "ease": "inout"},
		"ev": [
			[0.15, func():
				var back := (HUNTER_AT - GIANT_AT)
				back.y = 0.0
				back = back.normalized()
				for a in [team.rex, team.remy]:
					a.pose_to({"p_lean": -0.45, "p_arm_f": 1.3, "p_arm_b": 1.1, "p_tremble": 0.4, "p_squash": -0.08}, 0.2)
					a.walk_to(a.at + back * 0.35, 1.4, false)
				cape.gust = 1.0
				p.sfx_file(S_REX, 0.9, 0.5)
				p.sfx_file(S_BARK, 1.0, 0.45)],
			[0.4, func():
				if hero_a != team.rex and hero_a != team.remy and hero_a != team.arthur:
					hero_a.pose_to({"p_lean": 0.3, "p_arm_f": 1.0, "p_tremble": 0.3}, 0.2)
				team.arthur.pose_to({"p_arm_f": 1.4, "p_lean": 0.25}, 0.2)],
			[1.1, func():
				if creep:
					var t: Tween = tw(hunter)
					t.tween_method(func(v: float): creep.set_shader_parameter("level", v), 0.6, 0.0, 1.0).set_trans(Tween.TRANS_SINE)
				tw(coil).tween_property(coil, "amount", 0.0, 0.8)
				_eye_tint(eye_col)
				p.sfx_file(S_POP, 1.2, 0.5)
				Props.sparks(p.world, HUNTER_AT + Vector3(0, 0.8, 0), 40, Color(1.6, 0.8, 2.4), 2.4)],
			[1.6, func():
				var back := (HUNTER_AT - GIANT_AT)
				back.y = 0.0
				back = back.normalized()
				hunter.walk_to(HUNTER_AT + back * 0.7, 0.5, false)
				hunter.pose_to({"p_lean": -0.3, "p_arm_out": 0.6, "p_tremble": 0.0}, 0.15, 0.5, 0.4)
				for a in [team.rex, team.remy]:
					a.hop(0.2, 0.32, a.at + back * 0.5)
					a.pose_to({"p_lean": 0.0, "p_arm_f": 0.0, "p_arm_b": 0.0, "p_tremble": 0.0, "p_squash": 0.0}, 0.2)
				p.sfx_file(S_CLANK, 0.85, 0.5)],
			[2.2, func():
				p.sfx_file("cheer", 1.0, 0.7)
				for a in [hero_a, team.arthur, team.rex, team.remy]:
					a.cheer(0.9)
				p.sfx_file(S_HAPPY, 1.0, 0.45)
				pip.hop(0.25, 0.36)
				tw(pip).tween_property(pip, "glow", 1.4, 0.3)],
		],
		"len": 4.4, "line": false}
	S.append(s10)

	# 11. The Hunter on one knee, looking at the toys round him, his eyes their own red again.
	var s11 := {"n": 11, "in": DIP,
		"setup": func():
			stage(11)
			cape.gust = 0.25,
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.42},
		"cam": {"from": {"pos": Vector3(0.95, 0.62, -0.2), "look": func(): return hunter_head() + Vector3(0, -0.12, 0), "fov": 36.0},
			"to": {"pos": Vector3(0.9, 0.6, -0.3), "look": func(): return hunter_head() + Vector3(0, -0.12, 0), "fov": 34.0},
			"move": 1.0, "ease": "inout", "drift": Vector3(0, 0, 0.04)},
		"ev": [
			[0.4, func():
				hunter.p_head = -0.25
				tw(hunter).tween_property(hunter, "p_head", 0.05, 0.9).set_trans(Tween.TRANS_SINE)
				wind_turn(hunter, HERO_K, 0.4)],
			[1.2, func(): hunter.pose_to({"p_head": 0.0, "p_lean": 0.28}, 0.4)],
		],
		"line_at": 1.6, "hold": hold_for(11, 1.2)}
	cut_after_line(s11, 0.2, {"from": {"pos": KNEEL_AT + Vector3(-0.35, 1.0, -0.6), "look": HERO_K + Vector3(0, 0.45, 0), "fov": 40.0},
		"to": {"pos": KNEEL_AT + Vector3(-0.3, 0.98, -0.5), "look": HERO_K + Vector3(0, 0.45, 0), "fov": 39.0}, "move": 1.6, "ease": "inout"})
	after_line(s11, 0.4, func():
		hero_a.pose_to({"p_head": 0.2, "p_excite": 0.3}, 0.3)
		pip.hop(0.08, 0.3))
	S.append(s11)

	# 12. He holds out the stolen shard on his open hand.
	var shard_hand := KNEEL_AT + Vector3(0.12, 0.62, 0.62)
	var s12 := {"n": 12, "in": cut_in,
		"setup": func():
			stage(12)
			shard.visible = true
			shard.global_position = KNEEL_AT + Vector3(0.18, 0.55, 0.3)
			shard.scale = Vector3.ONE * 0.75,
		"cam": {"from": {"pos": Vector3(-2.1, 0.85, -0.9), "look": Vector3(0.0, 0.62, -1.2), "fov": 40.0},
			"to": {"pos": Vector3(-2.0, 0.82, -0.95), "look": Vector3(0.0, 0.62, -1.2), "fov": 38.0},
			"move": 0.8, "ease": "inout", "drift": Vector3(0, 0, 0.05)},
		"ev": [
			[0.3, func():
				hunter.pose_to({"p_arm_f": 1.0, "p_lean": 0.3}, 0.5)
				tw(shard).tween_property(shard, "global_position", shard_hand, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				p.sfx_file(SPARKLE, 1.4, 0.3)],
			[1.0, func():
				var t: Tween = tw(shard)
				t.tween_property(shard, "scale", Vector3.ONE * 1.0, 0.2).set_trans(Tween.TRANS_SINE)
				t.tween_property(shard, "scale", Vector3.ONE * 0.85, 0.4)],
		],
		"line_at": 1.4, "hold": hold_for(12, 1.3)}
	after_line(s12, 0.2, func():
		pip_turn(shard_hand, 0.25)
		pip.hop(0.12, 0.28))
	S.append(s12)

	# 13. Pip catches the shard and flares gold: the Forge Star is whole. A beam of starlight
	#     shoots up the mountain from far below and runs along the Star Bridge, tile by tile, all
	#     the way to Mount Gloom. (On the Hunter's run: Pip scoops it up off the rock.)
	var pip_catch := PIP_K + Vector3(0.05, 0.0, -0.15)
	var s13 := {"n": 13, "in": cut_in,
		"setup": func():
			stage(13)
			if not pay:
				shard.visible = true
				shard.global_position = shard_hand
				shard.scale = Vector3.ONE * 0.85
				hunter.p_arm_f = 1.0
				hunter.p_lean = 0.3,
		"cam": {"from": {"pos": PIP_K + Vector3(-1.15, 0.02, 1.35), "look": PIP_K + Vector3(0.1, -0.12, -0.3), "fov": 40.0},
			"to": {"pos": PIP_K + Vector3(-1.08, 0.02, 1.25), "look": PIP_K + Vector3(0.1, -0.1, -0.3), "fov": 38.0},
			"move": 1.0, "ease": "inout"},
		"ev": [
			[0.2, func():
				if pay:
					# swoops down to the rock and scoops it up
					var low: Vector3 = shard.global_position + Vector3(0, 0.35, 0)
					var t: Tween = tw(pip)
					t.tween_property(pip, "at", low, 0.4).set_trans(Tween.TRANS_SINE)
					t.tween_property(pip, "at", pip_catch, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					var ts: Tween = tw(shard)
					ts.tween_interval(0.4)
					ts.tween_property(shard, "global_position", pip_catch, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				else:
					tw(pip).tween_property(pip, "at", pip_catch, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					var ts: Tween = tw(shard)
					ts.tween_property(shard, "global_position", pip_catch, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file(SPARKLE, 1.2, 0.4)],
			[1.0, func():
				# caught: it sinks into Pip, and Pip flares gold
				var t: Tween = tw(shard)
				t.tween_property(shard, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				t.tween_callback(func(): shard.visible = false)
				var tg: Tween = tw(pip)
				tg.tween_interval(0.2)
				tg.tween_property(pip, "glow", 1.8, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				tg.tween_property(pip, "glow", 1.25, 0.8)
				tw(pip.light).tween_property(pip.light, "omni_range", 5.0, 0.4)
				pip.hop(0.18, 0.36)
				p.flash(0.3, 0.6, Color(1.0, 0.85, 0.5))
				p.sfx_file("reward", 1.0, 0.6)
				Props.sparks(p.world, pip_catch, 50, Color(2.6, 1.9, 0.8), 2.6)
				hunter.pose_to({"p_arm_f": 0.2, "p_lean": 0.15}, 0.5)],
		],
		"line_at": 1.9, "hold": hold_for(13, 6.9)}
	after_line(s13, 0.0, func():
		pip_turn(Set.bridge_point(0.0), 0.3))
	# the cliff from out over the abyss: the beam shoots up the mountain from far below
	cut_after_line(s13, 0.35, {"from": {"pos": Vector3(-13.0, -7.0, -47.0), "look": Vector3(0.0, -12.0, -30.0), "fov": 50.0},
		"to": {"pos": Vector3(-12.0, -3.0, -45.0), "look": Vector3(0.0, -1.0, -12.0), "fov": 50.0}, "move": 1.7, "ease": "inout"})
	after_line(s13, 0.45, func():
		var t: Tween = tw(beam)
		t.tween_property(beam, "run", 1.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw(arena).tween_method(func(v: float): arena.cloud_m.set_shader_parameter("glow_e", v), 0.0, 1.5, 0.6)
		p.sfx_file("charge", 0.7, 0.6)
		p.sfx_file("whoosh-big", 0.8, 0.5))
	# low at the bridge's foot looking up it: the light runs up it step by step
	cut_after_line(s13, 2.1, {"from": {"pos": Vector3(-0.8, 0.55, -3.4), "look": Vector3(0.0, 1.1, -14.0), "fov": 50.0},
		"to": {"pos": Vector3(-0.85, 0.75, -3.0), "look": Vector3(3.0, 16.0, -70.0), "fov": 46.0}, "move": 4.4, "ease": "inout"})
	after_line(s13, 2.25, func():
		p.flash(0.35, 0.5, Color(1.0, 0.85, 0.5))
		p.shake(0.2)
		p.music_level(0.7, 1.5)
		var t: Tween = tw(arena)
		t.tween_method(func(v: float): arena.set_lit(v), 0.0, 1.0, 4.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		var tb: Tween = tw(beam)
		tb.tween_interval(0.6)
		tb.tween_property(beam, "run", 0.0, 0.01)
		# a little chime for the first steps lighting
		for i in 6:
			var tc: Tween = tw(arena)
			tc.tween_interval(0.12 + 0.28 * i)
			tc.tween_callback(func(): p.sfx_file("select", 1.6 + 0.12 * i, 0.22))
		p.sfx_file("level-up", 1.0, 0.5))
	after_line(s13, 4.6, func(): p.sfx_file(SPARKLE, 0.9, 0.45))
	S.append(s13)

	# 14. Far across the lit bridge: Mount Gloom in its frame of torn, colourless sky. A tiny figure
	#     in chains at the dark forge waves both arms. (Not on Wanda's own run.)
	var s14 := {"n": 14, "in": DIP,
		"setup": func():
			stage(14)
			if wanda:
				wanda.visible = true
				wanda.face(Set.B3 + Vector3(0, 0, 4)),
		# far across: the lit bridge running in to Mount Gloom under its torn sky...
		"cam": {"from": {"pos": Set.bridge_point(0.85) + Vector3(-2.2, 7.5, 3.0), "look": Set.POST + Vector3(0.6, 0.9, 0.4), "fov": 30.0},
			"to": {"pos": Set.bridge_point(0.86) + Vector3(-2.1, 7.0, 2.4), "look": Set.POST + Vector3(0.6, 0.8, 0.4), "fov": 25.0},
			"move": 1.2, "ease": "inout", "drift": Vector3(0, 0, 0.35)},
		"ev": [
			[0.1, func(): _wanda_wave(12)],
			[1.1, func(): p.sfx_file(S_EEK, 1.15, 0.25)],
		],
		"line_at": 2.0, "hold": hold_for(14, 1.3)}
	# ...then the long lens finds her: the tiny figure in chains at her post, waving both arms, the
	# forge's red mouth beside her and the colourless sky behind
	var wat := Set.POST + Vector3(0.75, 0.05, 0.55)
	cut(s14, 1.1, {"from": {"pos": wat + Vector3(-0.55, 1.35, 3.9), "look": wat + Vector3(0.5, 0.42, 0), "fov": 30.0},
		"to": {"pos": wat + Vector3(-0.55, 1.35, 3.9), "look": wat + Vector3(0.5, 0.42, 0), "fov": 30.0}, "move": 0.0,
		"drift": Vector3(0.02, -0.01, -0.12)})
	# back with the team at the bridge's foot, looking up at it
	cut_after_line(s14, 0.15, {"from": {"pos": HERO_F + Vector3(0.6, 0.35, 2.4), "look": Set.bridge_point(0.12) + Vector3(0, 1.5, 0), "fov": 46.0},
		"to": {"pos": HERO_F + Vector3(0.55, 0.38, 2.2), "look": Set.bridge_point(0.12) + Vector3(0, 1.8, 0), "fov": 45.0}, "move": 1.5, "ease": "inout"})
	after_line(s14, 0.3, func():
		hero_a.pose_to({"p_lean": 0.2, "p_head": 0.3, "p_excite": 0.5}, 0.3)
		pip.hop(0.12, 0.3))
	S.append(s14)

	# 15. Czernobog flinches from the light, then spreads his wings, grows and lands on the
	#     bridge, blocking it. When he hides: the shadow melts in the light, the Gloom Forge flares
	#     and sends one last giant shadow streaking down the bridge, and it rises there.
	var block := Set.bridge_point(0.22)
	if hiding:
		S.append(_hiding_15(block))
	else:
		var big_look := func(): return giant.position + Vector3(0, GIANT_H * 0.62 * giant.scale.y, 0)
		var s15 := {"n": 15, "in": cut_in,
			"setup": func():
				stage(15)
				p.music("czernobog", 1.0, 0.75),
			"cam": {"from": {"pos": Vector3(-5.6, 0.5, 1.0), "look": giant_look, "fov": 54.0},
				"to": {"pos": Vector3(-5.5, 0.48, 0.8), "look": giant_look, "fov": 53.0},
				"move": 1.4, "ease": "inout"},
			"ev": [
				[0.3, func():
					# he flinches from the light: an arm up over his eyes, recoiling
					tw(giant).tween_property(giant, "arms", 0.85, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					tw(giant).tween_property(giant, "eye", 0.45, 0.25)
					giant.look_at_dir = Vector3(0.5, -0.1, -0.8)
					tw(giant).tween_property(giant, "position", GIANT_AT + Vector3(1.0, -1.2, -1.5), 0.5).set_trans(Tween.TRANS_SINE)
					p.sfx_file(S_HUFF, 0.8, 0.7)
					p.shake(0.2)],
				[1.7, func():
					# then he spreads his wings, rises, and comes down on the bridge, bigger
					tw(giant).tween_property(giant, "arms", 0.0, 0.5)
					tw(giant).tween_property(giant, "eye", 1.6, 0.4)
					giant.look_at_dir = (HERO_F - (block + Vector3(0, 22, 0))).normalized()
					if wings:
						var tw2: Tween = tw(wings)
						tw2.tween_property(wings, "spread", 0.75, 0.3)
						tw2.tween_property(wings, "spread", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					var t: Tween = tw(giant)
					t.tween_property(giant, "position", (GIANT_AT + block) * 0.5 + Vector3(0, 6.0, 0), 1.0).set_trans(Tween.TRANS_SINE)
					t.tween_property(giant, "position", block, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					tw(giant).tween_property(giant, "scale", Vector3.ONE * 1.1, 1.8).set_trans(Tween.TRANS_SINE)
					var tf: Tween = tw(giant)
					tf.tween_interval(0.9)
					tf.tween_callback(func(): giant.face_dir(HERO_F - block))
					tw(pillar).tween_property(pillar, "amount", 0.0, 1.5)
					p.sfx_file(S_WINGS, 0.7, 0.9)
					p.sfx_file(S_SWOOP, 0.6, 0.8)],
				[3.5, func():
					p.shake(0.8)
					p.sfx_file("boom", 0.7, 0.8)
					p.sfx_file(S_RUMBLE, 0.6, 0.7)
					bolt(Vector3(-20, 70, -60), Vector3(-9, 18, -38), 0.6)
					for a in [hero_a, team.arthur, team.rex, team.remy, hunter]:
						startle(a, block, 0.8)
					pip_flinch(block)],
				[3.9, func(): tw(giant).tween_property(giant, "eye", 1.1, 0.6)],
			],
			"line_at": 4.6, "hold": hold_for(15, 1.8)}
		# wide, low behind the team at the foot: his shape over the gold bridge
		cut(s15, 2.0, {"from": {"pos": HERO_F + Vector3(-1.6, 0.4, 5.8), "look": block + Vector3(0, 11.0, 0), "fov": 58.0},
			"to": {"pos": HERO_F + Vector3(-1.58, 0.4, 5.75), "look": block + Vector3(0, 12.0, 0), "fov": 57.8}, "move": 1.8, "ease": "inout", "drift": Vector3(0.02, 0, -0.04)})
		s15.ev.append([4.6, func(): giant_say(line_len(15))])
		cut_after_line(s15, 0.2, {"from": {"pos": HERO_F + Vector3(0.9, 0.3, 1.4), "look": big_look, "fov": 50.0},
			"to": {"pos": HERO_F + Vector3(0.95, 0.28, 1.5), "look": big_look, "fov": 50.0}, "move": 1.5, "ease": "inout"})
		after_line(s15, 0.4, func():
			for a in [hero_a, team.arthur, team.rex]:
				a.pose_to({"p_lean": 0.25, "p_squash": -0.06, "p_arm_out": 0.4, "p_head": 0.2, "p_tremble": 0.0}, 0.25))
		S.append(s15)

		# 16. Pip, close, fired up: it bounces and flares, the team gets ready. Music swells; fade.
		var s16 := {"n": 16, "in": cut_in,
			"setup": func():
				stage(16)
				giant.position = block
				giant.scale = Vector3.ONE * 1.1
				giant.face_dir(HERO_F - block)
				giant.look_at_dir = (HERO_F - (block + Vector3(0, 22, 0))).normalized()
				giant.eye = 1.1
				pillar.amount = 0.0
				pip.worry = 0.2,
			# low and close in front of Pip, tilted up so Czernobog looms over the bridge behind it
			"cam": {"from": {"pos": PIP_F + Vector3(-0.7, -0.35, 2.0), "look": PIP_F + Vector3(0.25, 0.75, -2.0), "fov": 36.0},
				"to": {"pos": PIP_F + Vector3(-0.64, -0.33, 1.85), "look": PIP_F + Vector3(0.25, 0.78, -2.0), "fov": 35.0},
				"move": 0.8, "ease": "inout"},
			"ev": [
				[0.3, func():
					tw(pip).tween_property(pip, "worry", 0.0, 0.2)
					pip_turn(HERO_F + Vector3(0, 0.6, 0), 0.25)
					var t: Tween = tw(pip)
					t.tween_property(pip, "glow", 1.15, 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
					t.tween_property(pip, "glow", 0.95, 0.4)
					p.sfx_file("charge", 1.9, 0.25)],
				# it says its line to the camera, three-quarter on, the giant behind it
				[0.8, func(): pip_turn(PIP_F + Vector3(-0.8, -0.1, 2.0), 0.25)],
			],
			"line_at": 1.5, "hold": hold_for(16, 3.4), "tap_after": 1.8}
		pip_bounce(1.05, s16.ev, 0.16)
		after_line(s16, 0.1, func():
			pip.hop(0.22, 0.34)
			p.sfx_file(SPARKLE, 1.3, 0.4))
		# back wide: the team squares up at the foot of the gold bridge, Czernobog above them
		cut_after_line(s16, 0.3, {"from": {"pos": HERO_F + Vector3(-0.8, 0.5, 3.6), "look": block + Vector3(0, 10.0, 0), "fov": 56.0},
			"to": {"pos": HERO_F + Vector3(-0.75, 0.48, 3.3), "look": block + Vector3(0, 10.5, 0), "fov": 55.0}, "move": 2.4, "ease": "inout"})
		after_line(s16, 0.45, func():
			pip_turn(block + Vector3(0, 10, 0), 0.3)
			for a in [hero_a, team.arthur, team.rex, team.remy]:
				a.pose_to({"p_lean": 0.3, "p_squash": -0.08, "p_arm_out": 0.35, "p_arm_f": 0.6}, 0.2)
			p.sfx_file(S_ROAR, 1.1, 0.35)
			p.music_level(0.95, 0.8))
		after_line(s16, 2.2, func():
			p.music_stop(1.6)
			p.fade_to(1.0, 1.2))
		S.append(s16)
	return S

## Wanda at the forge, waving both arms over her head (n waves)
func _wanda_wave(n: int) -> void:
	if wanda == null:
		return
	wanda.pose_to({"p_arm_f": 2.4, "p_arm_b": 2.2, "p_head": 0.3, "p_excite": 0.8}, 0.25)
	var t: Tween = tw(wanda)
	for i in n:
		t.tween_property(wanda, "p_arm_out", 0.9, 0.22).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(wanda, "p_twist", 0.25, 0.22).set_trans(Tween.TRANS_SINE)
		t.tween_property(wanda, "p_arm_out", 0.1, 0.22).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(wanda, "p_twist", -0.25, 0.22).set_trans(Tween.TRANS_SINE)
		if i % 2 == 0:
			t.parallel().tween_property(wanda, "hop_y", 0.08, 0.22)
		else:
			t.parallel().tween_property(wanda, "hop_y", 0.0, 0.22)

## ch6_hiding shot 15 (and the ch6 film on a Czernobog run): the shadow melts in the light, the
## Gloom Forge flares and sends one last giant shadow streaking down the lit bridge, and it rises
## on the bridge, blocking it. Pip's line; the film ends on it.
func _hiding_15(block: Vector3) -> Dictionary:
	var shadow_look := func(): return giant.position + Vector3(0, GIANT_H * 0.6 * giant.scale.y, 0)
	var s := {"n": 15, "in": cut_in_kind(),
		"setup": func():
			stage(15)
			comet.visible = false,
		# held still on where the shadow stands, so it sinks out of the frame as it melts
		"cam": {"from": {"pos": Vector3(-5.6, 0.5, 1.0), "look": GIANT_AT + Vector3(0, GIANT_H * 0.5, 0), "fov": 54.0},
			"to": {"pos": Vector3(-5.5, 0.48, 0.8), "look": GIANT_AT + Vector3(0, GIANT_H * 0.48, 0), "fov": 53.0},
			"move": 1.0, "ease": "inout"},
		"ev": [
			[0.2, func():
				# the shadow can't stand the light: it shrinks back and melts into the gloom
				tw(giant).tween_property(giant, "eye", 0.0, 0.8)
				tw(giant).tween_property(giant, "position", GIANT_LOW, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				tw(pillar).tween_property(pillar, "amount", 0.0, 1.3)
				p.sfx_file(S_SWOOP, 0.5, 0.6)
				for a in [hero_a, team.arthur, team.rex, team.remy]:
					a.pose_to({"p_excite": 0.5, "p_head": 0.2}, 0.3, 0.5, 0.4)],
			[1.8, func():
				# far up the bridge the Gloom Forge flares red
				giant.visible = false
				var t: Tween = tw(arena)
				t.tween_method(func(v: float): arena.forge_m.set_shader_parameter("energy", v), 1.6, 5.0, 0.4)
				t.tween_method(func(v: float): arena.forge_m.set_shader_parameter("energy", v), 5.0, 2.2, 0.8)
				p.sfx_file(S_RUMBLE, 0.5, 0.7)
				p.music("czernobog", 1.0, 0.75)],
			[2.5, func():
				# ...and sends one last giant shadow streaking down the bridge
				comet.visible = true
				var t: Tween = tw(comet)
				t.tween_method(func(u: float): comet.global_position = Set.bridge_point(u) + Vector3(0, 2.2, 0), 0.97, 0.2, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				p.sfx_file("whoosh-big", 0.55, 0.7)],
			[4.5, func():
				# it lands on the bridge and rises there, a giant shadow blocking it
				comet.visible = false
				p.flash(0.3, 0.5, Color(0.6, 0.35, 1.0))
				p.shake(0.7)
				p.sfx_file("boom", 0.7, 0.8)
				giant.visible = true
				giant.shade = 1.0
				giant.position = block + Vector3(0, -2.0, 0)
				giant.scale = Vector3.ONE * 0.3
				giant.face_dir(HERO_F - block)
				giant.look_at_dir = (HERO_F - (block + Vector3(0, 22, 0))).normalized()
				giant.eye = 0.0
				var t: Tween = tw(giant)
				t.tween_property(giant, "scale", Vector3.ONE * 1.1, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw(giant).tween_property(giant, "position", block, 1.2).set_trans(Tween.TRANS_SINE)
				tw(giant).tween_property(giant, "eye", 1.3, 0.6).set_delay(0.9)
				for a in [hero_a, team.arthur, team.rex, team.remy, hunter]:
					startle(a, block, 0.8)
				pip_flinch(block)
				Props.sparks(p.world, block + Vector3(0, 1.0, 0), 60, Color(1.4, 0.6, 2.4), 3.6)],
		],
		"line_at": 6.9, "hold": hold_for(15, 3.4), "tap_after": 1.8}
	# far up the bridge: the forge flares, the shadow comes streaking down
	cut(s, 1.7, {"from": {"pos": Set.bridge_point(0.8) + Vector3(-2.5, 3.5, 3.0), "look": Set.FORGE + Vector3(0, 1.0, 0), "fov": 34.0},
		"to": {"pos": Set.bridge_point(0.8) + Vector3(-2.5, 3.5, 3.0), "look": func(): return comet.global_position if comet.visible else Set.FORGE + Vector3(0, 1.0, 0), "fov": 40.0}, "move": 2.6, "ease": "inout"})
	# low at the bridge's foot as it lands and rises over them
	cut(s, 4.4, {"from": {"pos": HERO_F + Vector3(-1.6, 0.4, 5.8), "look": block + Vector3(0, 6.0, 0), "fov": 58.0},
		"to": {"pos": HERO_F + Vector3(-1.5, 0.38, 5.6), "look": block + Vector3(0, 12.0, 0), "fov": 57.0}, "move": 1.8, "ease": "inout"})
	# Pip, close, fired up for the line
	# (low and in front of Pip, tilted up so the shadow looms over the bridge behind it)
	cut(s, 6.3, {"from": {"pos": PIP_F + Vector3(-0.7, -0.35, 2.0), "look": PIP_F + Vector3(0.25, 0.75, -2.0), "fov": 36.0},
		"to": {"pos": PIP_F + Vector3(-0.7, -0.35, 2.0), "look": PIP_F + Vector3(0.25, 0.75, -2.0), "fov": 36.0}, "move": 0.0})
	pip_bounce(6.45, s.ev, 0.14)
	s.ev.append([6.35, func():
		pip_turn(PIP_F + Vector3(-0.8, -0.1, 2.0), 0.25)
		tw(pip).tween_property(pip, "glow", 1.0, 0.3)])
	cut_after_line(s, 0.25, {"from": {"pos": HERO_F + Vector3(-0.8, 0.5, 3.6), "look": block + Vector3(0, 10.0, 0), "fov": 56.0},
		"to": {"pos": HERO_F + Vector3(-0.75, 0.48, 3.3), "look": block + Vector3(0, 10.5, 0), "fov": 55.0}, "move": 2.4, "ease": "inout"})
	after_line(s, 0.4, func():
		for a in [hero_a, team.arthur, team.rex, team.remy]:
			a.pose_to({"p_lean": 0.3, "p_squash": -0.08, "p_arm_out": 0.35, "p_arm_f": 0.6}, 0.2)
		pip.hop(0.2, 0.34)
		p.sfx_file(SPARKLE, 1.3, 0.4)
		p.music_level(0.95, 0.8))
	after_line(s, 2.2, func():
		p.music_stop(1.6)
		p.fade_to(1.0, 1.2))
	return s

func cut_in_kind() -> Dictionary:
	return {"kind": "cut"}
