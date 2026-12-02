## "Wanda's Message" (the big reveal; locked script scene wanda_message, story card lore_wanda),
## in the Style A film look, full 3D. Plays after the Bog Shack boss is beaten, in place of the
## lore_wanda card (Arrival.play, once FILMS has it).
##
## Two places, both built in code: Wanda's empty shack at night (cine/sets/wanda_shack.gd) and,
## seen through her cauldron, the Gloom from the opening film (cine/sets/gloom.gd), where she
## stands in chains at Czernobog's red forge. The brew's picture fills the whole screen inside a
## bubbling green rim (cine/shaders/wanda_vision.gdshader), so it reads as "a message in the
## cauldron" and never as a cut to another scene.
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##   1. Moonlight through the open door. Pip floats in, your toy and Remy step in after it. The
##      shack is empty: cobwebs, a cold cauldron, dusty jars. Pip looks round.
##                                        PIP: Her shadow popped. But Wanda didn't come home.
##   2. CLOSE on the cauldron. Remy whines and paws at it. It bubbles to life on its own and glows
##      green; Remy jumps back. The camera leans in over the rim and the green fills the screen.
##   3. The green clears to the Gloom: grey sky, frozen toys, the red forge, and Wanda in chains
##      at its anvil, hammering. She stops, looks up, sees us.  WANDA: Dearies! Can you hear me?
##   4. Over the anvil: glossy-dark shadows drip off it and stand up. WANDA: The hunter took me...
##   5. CLOSE: she leans in and winks.        WANDA: But I hid a tiny star in every one...
##      After the line: one shadow, close, a gold star twinkling inside it; then back in the
##      shack, green-lit faces round the cauldron.
##   6. Over her shoulder to the frozen grey toys, back on her. WANDA: In the Gloom, nobody plays.
##   7. CLOSE, a whisper, a slow push in.     WANDA: And remember. Czernobog never keeps a promise.
##   8. The music cuts out. Wide behind her: in the dark, two huge red eyes open. She freezes.
##                                            CZERNOBOG: Who... are you talking to, witch?
##   9. CLOSE on the eyes. They slowly turn to look straight at us, and flare. (silence)
##  10. SNAP back to the shack, wide: Pip squeaks, Remy rears up and slams the lid down. THUNK.
##      The green dies.
##  11. Pip, shaken.                          PIP: Czernobog has Wanda! He's the hunter's Master!
##  12. Pip, fired up, flaring bright.        PIP: We have to save Wanda!   Your toy cheers.
##  13. At the window: far off in the night sky, the dark arc of the Star Bridge, every lamp on
##      it dead. Pip flicks a spark at it.    PIP: She's past the Star Bridge...
##  14. Remy at the door, sniffing toward the forest. PIP: So we need every Star Shard...
##      Music swells; they head out into the night; fade.
##
## Playing as Wanda (as_variants.witch: shots 3 to 7 skipped): she is home, so the cauldron opens
## straight on the empty forge and the eyes (shot 8, "Who... is watching me?"). Playing as the
## Hunter or as Czernobog only the words change (the JSON's variant lines and clips); as
## Czernobog nobody names him on screen (make_sub). Playing as Remy, Remy is the hero, so there
## is one Remy.
##
## The acting is timed to each shot's start or to the END of its line (arrival_set.after_line,
## from the clip's length), never to a word inside a line, so the script writer can change a line
## and re-record it (tools/cine_voice.py wanda_message godot/cine/voice/lore_wanda) without
## re-staging.
extends "res://cine/styles/arrival_set.gd"

const Shack := preload("res://cine/sets/wanda_shack.gd")
const G := preload("res://cine/sets/gloom.gd")
const VISION := preload("res://cine/shaders/wanda_vision.gdshader")
const CREAK := "res://cine/audio/creak.mp3"
const BUBBLE := "res://cine/audio/bubble.mp3"
const YELP := "res://audio/moves/remy-yelp.mp3"
const BARK := "res://audio/moves/remy-bark.mp3"
const GIGGLE := "res://audio/moves/giggle.mp3"
const STYLE_A_WANDA := 0.72      # Wanda's size in the opening film (her hammer's grip was set at it)

# ---------------------------------------------------------------- marks
# The shack, in room space (Shack: floor y 0, back wall with the window at z -1.9, the door in the
# left wall at x -2.3, the cauldron at (-0.55, 0, -0.85), the stool beside it at (0.13, 0, -0.52)).
const DOOR_OUT := Vector3(-3.0, 0, 0.8)       # just outside the door, on the stoop
const HERO_IN := Vector3(-1.35, 0, 0.78)      # shot 1: a few steps in
const REMY_IN := Vector3(-1.55, 0, 0.32)
const PIP_IN := Vector3(-1.15, 0.95, 0.42)
const HERO_C := Vector3(-0.98, 0, 0.12)       # at the cauldron (shots 2, 5's cutaway, 10)
const REMY_BACK := Vector3(0.4, 0, -0.18)     # by the stool (shots 5, 10 to 12)
const REMY_C2 := Vector3(-1.02, 0, -0.5)      # shot 2: at the cauldron's door side, pawing
const REMY_J2 := Vector3(-1.32, 0, -0.12)     # ... and jumped back
const PIP_C := Vector3(-0.62, 0.92, -0.2)
const PIP_11 := Vector3(-0.32, 0.86, 0.12)
const HERO_11 := Vector3(-0.72, 0, 0.42)
const PIP_13 := Vector3(0.05, 1.05, -1.3)     # left of the window, clear of the camera's view through it
const HERO_13 := Vector3(0.78, 0, -1.12)
const REMY_13 := Vector3(1.32, 0, -1.18)
const REMY_14 := Vector3(-2.02, 0, 0.82)      # at the door, nose out
const PIP_14 := Vector3(-1.62, 0.9, 0.55)
const HERO_14 := Vector3(-1.4, 0, 1.02)
const WIN_C := Vector3(0.4, 1.15, -1.9)       # the window's middle

# The Gloom, in the Gloom set's own space (gloom.gd: the forge at (-6.5, 0, -5) turned -0.35, its
# anvil before the mouth at about (-6.98, 0, 1.85) with its face 1.6 up; the frozen toys round
# the mouth's front, west to south-east).
const ANVIL_G := Vector3(-6.98, 0, 1.85)
const ANVIL_FACE := 1.6
const WANDA_G := Vector3(-8.12, 0, 1.95)      # on an iron step beside the anvil
const STEP_H := 0.55                          # the step lifts her so the anvil comes to her waist
const WANDA_H := 1.45                         # Wanda, hat and all, in the Gloom's scale (a toy ~1.5)
const TO_CAM := Vector3(0.75, 0.0, 0.66)      # from Wanda toward the cauldron's view (her "us")

var shack                 # Shack.ShackSet
var gloom                 # G.GloomSet
var space = null          # (G.world_on looks for these; this film has no space set)
var cockpit = null
var hero_a
var remy                  # Remy (the hero when playing as Remy)
var wanda                 # Wanda in the Gloom (null when you play as her)
var hammer: Node3D
var hammer_rest: Node3D   # left lying on the anvil (the run where Wanda is home)
var step_mi: MeshInstance3D
var chain_mi: MeshInstance3D
var red: OmniLight3D      # the forge's red light on the toys in the Gloom
var shadows: Array = []   # the three Shadow Twins that drip off the anvil
var drips: Array = []     # the glossy black drop under each
var star_glint: Node3D    # Wanda's hidden star, inside shadow 0
var vision: ColorRect     # the cauldron's bubbling green frame over the picture
var vision_m: ShaderMaterial
var _in_gloom := false
var giant_eye_h := 12.31  # the giant's eyes above his feet (measured at build when his model has them)

func _init() -> void:
	ARENA_ID = "bog-shack"

# ================================================================== build

func dress() -> void:
	shack = Shack.make(p.world)
	gloom = G.make(p.world)
	await p.get_tree().process_frame
	if not is_instance_valid(p):
		return
	shack.pip_node = pip
	shack.pip_e = 1.0
	# Pip up close in a dark room: a smaller halo, so it reads as the opening's soft little glow
	# and doesn't wash out the frame (the halo's own energy still follows pip.glow)
	pip.halo_mi.scale = Vector3.ONE * 0.55
	hero_a = add_hero(0.72)
	remy = hero_a if hero == "roo" else add_toy("remy", "roo", 0.62)
	if hero != "witch":
		_wanda()
	else:
		# she's home: her hammer lies where she left it
		hammer_rest = Props.make_hammer()
		gloom.add_child(hammer_rest)
		hammer_rest.position = ANVIL_G + Vector3(-0.15, ANVIL_FACE + 0.04, 0.1)
		hammer_rest.rotation = Vector3(PI * 0.5, 0.35, 0)
		hammer_rest.scale = Vector3.ONE * 1.4
	_shadows()
	red = OmniLight3D.new()
	red.light_color = Color(1.0, 0.32, 0.18)
	red.light_energy = 1.6
	red.omni_range = 9.0
	red.shadow_enabled = false
	gloom.add_child(red)
	red.global_position = gloom.forge_point()
	gloom.giant.visible = false
	if gloom.hands:
		gloom.hands.visible = false
	var e: Vector3 = gloom.giant.eye_point() - gloom.giant.global_position
	if e.y > 5.0 and e.y < 16.0:
		giant_eye_h = e.y
	_vision_layer()

## Wanda at the anvil in chains: her hammer in hand, an iron step under her, a chain from her
## ankle to a ring on the step and on to the anvil's foot.
func _wanda() -> void:
	wanda = add_toy("witch", "witch", WANDA_H)
	var k: float = float(wanda.size) / STYLE_A_WANDA
	hammer = Props.make_hammer()
	wanda.add_child(hammer)
	hammer.position = Vector3(0.12, 0.95, 0.16) * k
	hammer.scale = Vector3.ONE * k
	hammer.rotation = Vector3(0, 0, -1.2)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.12, 0.13)
	iron.metallic = 0.6
	iron.roughness = 0.4
	step_mi = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, STEP_H, 0.78)
	step_mi.mesh = bm
	step_mi.material_override = iron
	gloom.add_child(step_mi)
	step_mi.position = WANDA_G + Vector3(0, STEP_H * 0.5, 0)
	# the chain: links of alternating turn along a sagging curve
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ankle := WANDA_G + Vector3(0.06, STEP_H + 0.07, 0.12)
	var ring := WANDA_G + Vector3(0.18, STEP_H * 0.6, 0.4)
	var foot := ANVIL_G + Vector3(-0.62, 0.12, 0.35)
	var pts: Array = G.curve(ankle, (ankle + ring) * 0.5 + Vector3(0.05, -0.05, 0.12), ring, 4)
	pts.append_array(G.curve(ring, (ring + foot) * 0.5 + Vector3(0, -0.45, 0.1), foot, 9).slice(1))
	var lk := 0.07
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n := maxi(1, int(a.distance_to(b) / lk))
		for j in n:
			var c: Vector3 = a.lerp(b, (float(j) + 0.5) / n)
			var d := (b - a).normalized()
			var sd := d.cross(Vector3.UP).normalized()
			if sd.length() < 0.1:
				sd = Vector3.RIGHT
			var up := sd.cross(d).normalized()
			var w := sd if (i * 7 + j) % 2 == 0 else up
			var loop := []
			var rads := []
			for q in 11:
				var an := TAU * float(q) / 10.0
				loop.append(c + d * cos(an) * lk * 0.62 + w * sin(an) * lk * 0.36)
				rads.append(0.011)
			G.ttube_into(st, loop, rads, 5)
	chain_mi = G.mi(gloom, st.commit(), iron)

## the three Shadow Twins born on the anvil (Rexlet critters in the glossy-dark look), with a drop
## of black under each; the first one carries Wanda's hidden star
func _shadows() -> void:
	var gloss := StandardMaterial3D.new()
	gloss.albedo_color = Color(0.02, 0.015, 0.03)
	gloss.metallic = 0.4
	gloss.roughness = 0.12
	for i in 3:
		var c = shadow_critter("rexlet", 0.58 + 0.04 * float(i % 2), Vector3(0, 0.765, 0.25), 0.088)
		c.lit = 0.0
		shadows.append(c)
		var d := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.18
		sm.radial_segments = 12
		sm.rings = 6
		d.mesh = sm
		d.material_override = gloss
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.world.add_child(d)
		d.visible = false
		drips.append(d)
	star_glint = Node3D.new()
	shadows[0].add_child(star_glint)
	star_glint.position = Vector3(0, 0.3, 0.12)
	var sm := MeshInstance3D.new()
	sm.mesh = Props.star_mesh(0.065, 0.028, 0.02)   # in the XY plane: it faces out of the shadow's chest
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(2.4, 1.8, 0.6)
	sm.material_override = gm
	star_glint.add_child(sm)
	Props.halo(star_glint, Vector3.ZERO, 0.32, Color(1.0, 0.8, 0.35), 0.9)
	star_glint.visible = false

## the cauldron's frame: a full-screen layer under the letterbox and subtitles
func _vision_layer() -> void:
	vision_m = ShaderMaterial.new()
	vision_m.shader = VISION
	vision_m.set_shader_parameter("noise", Props.noise())
	var vs: Vector2 = p.get_viewport().get_visible_rect().size
	vision_m.set_shader_parameter("aspect", vs.x / maxf(1.0, vs.y))
	vision = ColorRect.new()
	vision.name = "WandaVision"
	vision.material = vision_m
	vision.set_anchors_preset(Control.PRESET_FULL_RECT)
	vision.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.ui.add_child(vision)
	if p._vignette and p._vignette.get_parent() == p.ui:
		p.ui.move_child(vision, p._vignette.get_index() + 1)
	_frame(0.0, 0.0)

## Czernobog's run: nobody names him on screen (his line keeps its words)
func make_sub(_pl, root: Control, nm: String, text: String, who: String) -> void:
	if hero == "nightwing" and who == "nightwing":
		nm = ""
	LOOK.make_sub(root, nm, text, who)

# ================================================================== the two places

## a point in the shack (room space) in the film's world
func S(v: Vector3) -> Vector3:
	return shack.at(v)

## a point in the Gloom (its own space) in the film's world
func Gp(v: Vector3) -> Vector3:
	return gloom.to_global(v)

## the vision's green frame: `rim` the bubbling edge, `fill` the green over the whole picture
func _frame(rim: float, fill: float) -> void:
	vision_m.set_shader_parameter("rim", rim)
	vision_m.set_shader_parameter("fill", fill)
	vision.visible = rim > 0.001 or fill > 0.001

func _fill_to(v: float, dur: float) -> void:
	tw(vision).tween_method(func(f: float):
		vision_m.set_shader_parameter("fill", f)
		vision.visible = true, float(vision_m.get_shader_parameter("fill")), v, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## into the shack (the arena's sun off, the room's night air on); the vision's frame off
func to_shack() -> void:
	if _in_gloom:
		G.world_on(self, false)
		_in_gloom = false
	Shack.room_on(self, true)
	_frame(0.0, 0.0)

## into the Gloom, inside the cauldron's frame (green rim; the green over the picture clears in
## `clear` seconds, or at once)
func to_gloom(clear := 0.0) -> void:
	Shack.room_on(self, false)
	if not _in_gloom:
		G.world_on(self, true)
		_in_gloom = true
	for c in arena.get_children():
		if c is DirectionalLight3D and c != arena.sun and c != arena.fill:
			c.light_color = Color(1.0, 0.5, 0.4)
			c.light_energy = 1.0
	if clear > 0.0:
		_frame(1.0, maxf(0.85, float(vision_m.get_shader_parameter("fill"))))
		_fill_to(0.0, clear)
	else:
		_frame(1.0, 0.0)

## everything off stage before a shot puts out its own
func clear_stage() -> void:
	kill_tweens()
	for a in [hero_a, remy, wanda]:
		if a:
			a.visible = false
			a.p_tremble = 0.0
	for c in shadows:
		c.visible = false
		c.scale = Vector3.ONE
	for d in drips:
		d.visible = false
	star_glint.visible = false
	pip.visible = false
	pip.light.omni_range = 2.4
	shack.lid_k = 0.0
	shack.vision = 0.0
	shack.bubble = 0.0
	gloom.giant.visible = false
	gloom.giant.eye = 0.0
	gloom.giant.look = 0.0
	gloom.eye_light = 0.0
	gloom.forge_glow = 1.0

# ---------------------------------------------------------------- the shack's states

## the brew alive and glowing, its picture showing (shot 5's cutaway, shot 10)
func _brew_on(v := 1.0) -> void:
	shack.bubble = 1.0
	shack.vision = v

## round the cauldron: your toy, Remy by the stool, Pip over the rim
func _at_cauldron() -> void:
	put(hero_a, S(HERO_C), S(Vector3(-0.55, 0.45, -0.85)))
	if remy != hero_a:
		put(remy, S(REMY_BACK), S(Vector3(-0.55, 0.45, -0.85)))
	pip_at(S(PIP_C), S(Vector3(-0.55, 0.47, -0.85)), 0.55)

# ---------------------------------------------------------------- the Gloom's states

## Wanda on her step at the anvil, facing us, hammer in hand
func _wanda_home() -> void:
	if wanda == null:
		return
	put(wanda, Gp(WANDA_G + Vector3(0, STEP_H, 0)), Gp(WANDA_G + TO_CAM * 3.0 + Vector3(0, 1.6, 0)))
	hammer.visible = true
	hammer.rotation = Vector3(0, 0, -1.2)

## a point on the anvil's face, by its near edge where she strikes
func _strike_at() -> Vector3:
	return Gp(ANVIL_G + Vector3(-0.35, ANVIL_FACE + 0.02, 0.05))

## one hammer blow (Style A's): the arm comes up, the hammer down on the anvil, sparks
func strike(t0: float, ev: Array, last := false) -> void:
	ev.append([t0, func():
		if wanda == null:
			return
		wanda.turn_toward(Gp(ANVIL_G + Vector3(0, ANVIL_FACE, 0)), 0.2)
		wanda.pose_to({"p_arm_f": 1.3, "p_lean": -0.12}, 0.32)
		tw(hammer).tween_property(hammer, "rotation:z", 1.45, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)])
	ev.append([t0 + 0.42, func():
		if wanda == null:
			return
		wanda.pose_to({"p_arm_f": -0.25, "p_lean": 0.18, "p_squash": 0.05}, 0.12, 0.18, 0.35)
		tw(hammer).tween_property(hammer, "rotation:z", -0.78, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)])
	ev.append([t0 + 0.55, func():
		if wanda == null:
			return
		Props.sparks(p.world, _strike_at() + Vector3(0, 0.08, 0), 64 if last else 40)
		p.sfx_file("block", 1.3 if last else 1.6, 0.5)
		p.sfx_file("hit-1", 1.8, 0.22)
		tw(hammer).tween_property(hammer, "rotation:z", -0.55, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)])

## Wanda turns to us (the cauldron), lowering the hammer
func _wanda_to_us(dur := 0.45) -> void:
	if wanda == null:
		return
	wind_turn(wanda, Gp(WANDA_G + TO_CAM * 3.0 + Vector3(0, 1.6, 0)), dur)
	tw(hammer).tween_property(hammer, "rotation:z", -1.2, 0.4).set_trans(Tween.TRANS_SINE)

## Shadow Twin i oozes up out of the anvil's face, slides down its side as a glossy black drop
## and stands up on the ground, eyes blinking on
func _drip(i: int) -> void:
	var c = shadows[i]
	var d: MeshInstance3D = drips[i]
	var ang := -0.7 + 0.9 * float(i)
	var out := Vector3(cos(ang), 0, sin(ang))
	var top := Gp(ANVIL_G + out * 0.42 + Vector3(0, ANVIL_FACE, 0))
	var edge := Gp(ANVIL_G + out * 0.82 + Vector3(0, ANVIL_FACE - 0.1, 0))
	var land := Gp(ANVIL_G + out * (1.35 + 0.15 * float(i)) + Vector3(0, 0, 0.0))
	c.place(top)
	c.face(Gp(WANDA_G + TO_CAM * 3.0))
	c.lit = 0.0
	c.eyes_on = 0.0
	c.scale = Vector3.ONE * 0.05
	d.visible = true
	d.global_position = top
	d.scale = Vector3(0.6, 0.4, 0.6)
	var t: Tween = tw(c)
	t.tween_property(c, "scale", Vector3.ONE * 0.35, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(c, "at", edge, 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(c, "at", land, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "scale", Vector3(1.0, 0.7, 1.0), 0.45)
	t.tween_property(c, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "eyes_on", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var td: Tween = tw(d)
	td.tween_property(d, "global_position", edge, 0.5).set_trans(Tween.TRANS_SINE)
	td.parallel().tween_property(d, "scale", Vector3(0.7, 1.4, 0.7), 0.5)
	td.tween_property(d, "global_position", land + Vector3(0, 0.01, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	td.tween_property(d, "scale", Vector3(2.2, 0.15, 2.2), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	td.tween_property(d, "scale", Vector3(0.01, 0.01, 0.01), 0.6).set_delay(0.3)
	td.tween_callback(d.hide)
	p.sfx_file("pop", 0.55, 0.35)

## the shadows already standing round the anvil (for shots after 4)
func _shadows_stand() -> void:
	for i in shadows.size():
		var c = shadows[i]
		var ang := -0.7 + 0.9 * float(i)
		var out := Vector3(cos(ang), 0, sin(ang))
		c.place(Gp(ANVIL_G + out * (1.35 + 0.15 * float(i))))
		c.face(Gp(WANDA_G + TO_CAM * 3.0))
		c.scale = Vector3.ONE
		c.lit = 0.0
		c.eyes_on = 1.0

## the giant out in the dark behind Wanda (as seen from `cam`), a black shape with shut eyes,
## his eyes about 7 m up; facing her
func _giant_behind(cam: Vector3) -> void:
	var g = gloom.giant
	var w := Gp(WANDA_G)
	var d := w - cam
	d.y = 0.0
	d = d.normalized()
	var at := w + d * 18.0
	at.y = gloom.global_position.y + 7.0 - giant_eye_h
	g.global_position = at
	var f := w - at
	f.y = 0.0
	g.face_dir(f.normalized())
	g.visible = true
	g.shade = 1.0
	g.eye = 0.0
	g.look = 0.0
	g.breathe = 0.6

# ================================================================== shots

func shots(_pl) -> Array:
	var L := []
	var witch := hero == "witch"
	var cauldron := S(Vector3(-0.55, 0.45, -0.85))
	var brew := S(Vector3(-0.55, 0.47, -0.85))
	var face_w := Gp(WANDA_G + Vector3(0, STEP_H + 1.2, 0))      # Wanda's face
	var cam_w := face_w + TO_CAM * 3.2 + Vector3(0, 0.05, 0)       # the address: the cauldron's eye
	var cam_close := face_w + TO_CAM * 1.3 + Vector3(0, -0.02, 0)

	# 1. Moonlight through the open door. Pip floats in first, your toy and Remy step in after
	#    it. Nobody's home. Pip looks round: the cold cauldron, the shelves, her empty hat peg.
	#    PIP: "Her shadow popped. But Wanda didn't come home."
	var s1 := {"n": 1, "in": {"kind": "dip", "dur": 0.4, "open": 1.4},
		"setup": func():
			clear_stage()
			to_shack()
			put(hero_a, S(DOOR_OUT), S(HERO_IN))
			if remy != hero_a:
				put(remy, S(DOOR_OUT + Vector3(-0.3, 0, 0.35)), S(REMY_IN))
			pip_at(S(DOOR_OUT + Vector3(0.25, 0.95, -0.3)), S(PIP_IN), 0.85),
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.32},
		"cam": {"from": {"pos": S(Vector3(1.75, 1.15, -1.1)), "look": S(Vector3(-2.3, 0.7, 0.75)), "fov": 44.0},
			"to": {"pos": S(Vector3(1.35, 1.05, -0.95)), "look": S(Vector3(-2.1, 0.62, 0.7)), "fov": 42.0},
			"move": 3.4, "ease": "inout"},
		"ev": [
			[0.15, func(): p.sfx_file(CREAK, 0.85, 0.7)],
			[0.4, func():
				tw(pip).tween_property(pip, "at", S(PIP_IN), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)],
			[0.9, func():
				hero_a.walk_to(S(HERO_IN), 1.8)
				if remy != hero_a:
					remy.walk_to(S(REMY_IN), 1.6)],
			[2.6, func():
				# Pip looks round: the cauldron...
				pip_turn(cauldron, 0.35)
				pip.worry = 0.3
				hero_a.turn_toward(S(Vector3(2.2, 0.9, -0.6)), 0.6)],
			[3.3, func():
				# ...the shelves...
				pip_turn(S(Vector3(2.2, 0.9, -0.6)), 0.35)
				if remy != hero_a:
					remy.pose_to({"p_head": -0.3, "p_lean": 0.2}, 0.3, 0.8, 0.4)],
			[4.0, func():
				# ...and back to your toy
				pip_turn(hero_a.at + Vector3(0, 0.55, 0), 0.3)
				tw(pip).tween_property(pip, "worry", 0.7, 0.4)
				tw(pip).tween_property(pip, "glow", 0.7, 0.6)],
		],
		"line_at": 4.6, "hold": hold_for(1, 1.4)}
	# the empty hat peg by the door, low and close, while Pip looks round
	cut(s1, 2.5, {"from": {"pos": S(Vector3(-1.05, 1.05, 1.15)), "look": S(Vector3(-1.75, 1.18, 1.86)), "fov": 38.0},
		"to": {"pos": S(Vector3(-1.1, 1.06, 1.12)), "look": S(Vector3(-1.72, 1.15, 1.86)), "fov": 36.0}, "move": 1.4, "ease": "inout"})
	# back on Pip and your toy in the doorway's light for the line (settled 0.6 s ahead of it)
	cut(s1, 3.5, {"from": {"pos": S(Vector3(0.38, 0.86, 0.02)), "look": S(Vector3(-1.32, 0.6, 0.56)), "fov": 37.0},
		"to": {"pos": S(Vector3(0.32, 0.85, 0.04)), "look": S(Vector3(-1.32, 0.61, 0.56)), "fov": 36.0}, "move": 0.5, "ease": "out"})
	after_line(s1, 0.2, func():
		if remy != hero_a:
			remy.turn_toward(cauldron, 0.5)
			remy.pose_to({"p_head": 0.2, "p_tail": 0.6}, 0.3, 1.0, 0.5))
	L.append(s1)

	# 2. CLOSE on the cauldron, low. Remy trots up, whines, paws at it. It bubbles to life on its
	#    own and glows green; Remy jumps back. The camera leans in over the rim; the green fills
	#    the screen.
	var s2 := {"n": 2, "in": DIP,
		"setup": func():
			clear_stage()
			to_shack()
			if remy != hero_a:
				put(hero_a, S(Vector3(-1.62, 0, 0.42)), cauldron)
			put(remy, S(Vector3(-1.45, 0, -0.05)), cauldron)
			pip_at(S(Vector3(-0.85, 0.95, -0.15)), cauldron, 0.7)
			pip.worry = 0.6,
		"music": {"track": MUSIC, "fade": 1.5, "vol": 0.2},
		"cam": {"from": {"pos": S(Vector3(0.42, 0.6, 0.32)), "look": S(Vector3(-0.7, 0.4, -0.66)), "fov": 40.0},
			"to": {"pos": S(Vector3(0.36, 0.6, 0.26)), "look": S(Vector3(-0.72, 0.4, -0.68)), "fov": 38.0},
			"move": 2.0, "ease": "inout"},
		"ev": [
			[0.2, func(): remy.walk_to(S(REMY_C2), 0.6)],
			[0.9, func():
				# a whine, and a paw at the cold iron
				p.sfx_file(YELP, 1.25, 0.3)
				remy.pose_to({"p_arm_f": 0.9, "p_lean": 0.25, "p_head": 0.15}, 0.18, 0.25, 0.25)],
			[1.6, func():
				p.sfx_file(YELP, 1.15, 0.26)
				remy.pose_to({"p_arm_f": 1.0, "p_lean": 0.3, "p_head": 0.1}, 0.18, 0.25, 0.25)],
			[2.3, func():
				# it wakes up by itself
				p.sfx_file(BUBBLE, 1.0, 0.85)
				tw(shack).tween_property(shack, "bubble", 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)],
			[3.0, func():
				startle(remy, cauldron, 0.8)
				remy.walk_to(S(REMY_J2), 0.5, false)
				pip_flinch(cauldron)],
			[3.3, func():
				if hero_a != remy:
					hero_a.gasp(0.8)
				p.sfx_file("ooh", 1.3, 0.25)],
			[4.4, func():
				# lean in over the rim: the green fills everything
				p.recam({"to": {"pos": S(Vector3(-0.52, 1.12, -0.68)), "look": brew, "fov": 30.0}, "move": 1.9, "ease": "in"}, "glide")
				p.sfx_file("whoosh", 0.6, 0.3)
				_fill_to(1.0, 1.9)],
		],
		"len": 6.5, "tap_after": 2.4}
	L.append(s2)

	# 3. The green clears to the Gloom: grey sky, frozen grey toys, the red forge, and Wanda in
	#    chains at its anvil, hammering. She stops, looks up, and sees us.
	#    WANDA: "Dearies! Can you hear me? It's Wanda!"
	var s3 := {"n": 3, "in": {"kind": "cut"},
		"setup": func():
			clear_stage()
			to_gloom(1.6)
			_wanda_home()
			if wanda:
				wanda.face(Gp(ANVIL_G + Vector3(0, ANVIL_FACE, 0))),
		"music": {"track": G.MUSIC, "fade": 1.8, "vol": 0.6},
		"cam": {"from": {"pos": Gp(Vector3(2.5, 5.2, 12.0)), "look": Gp(Vector3(-7.6, 2.4, -0.2)), "fov": 46.0},
			"to": {"pos": cam_w + TO_CAM * 1.2 + Vector3(0, 0.25, 0), "look": face_w + Vector3(0, -0.15, 0), "fov": 38.0},
			"move": 3.6, "ease": "inout"},
		"ev": [],
		"line_at": 4.4, "hold": hold_for(3, 1.4)}
	strike(0.5, s3.ev)
	strike(1.5, s3.ev)
	strike(2.5, s3.ev, true)
	s3.ev.append([3.4, func():
		# she stops. Looks up. At us.
		if wanda == null:
			return
		wanda.pose_to({"p_head": 0.25, "p_lean": -0.05}, 0.3)
		_wanda_to_us(0.5)])
	s3.ev.append([3.9, func():
		if wanda == null:
			return
		wanda.pose_to({"p_excite": 0.7, "p_head": 0.2, "p_arm_b": 0.6}, 0.25, 1.4, 0.5)
		wanda.hop(0.08, 0.25)])
	L.append(s3)

	# 4. Over the anvil: glossy-dark shadows ooze out of it, drip down its side and stand up.
	#    WANDA: "The hunter took me to Mount Gloom. Czernobog makes me forge his shadows."
	var s4 := {"n": 4, "in": DIP,
		"setup": func():
			clear_stage()
			to_gloom()
			_wanda_home(),
		"cam": {"from": {"pos": Gp(ANVIL_G + Vector3(1.9, 1.75, 2.4)), "look": Gp(Vector3(-7.55, 1.5, 1.9)), "fov": 38.0},
			"to": {"pos": Gp(ANVIL_G + Vector3(1.6, 1.7, 2.2)), "look": Gp(Vector3(-7.6, 1.55, 1.9)), "fov": 36.0},
			"move": 1.0, "ease": "inout"},
		"ev": [
			[0.3, func(): _drip(0)],
			[3.0, func(): _drip(1)],
			[4.6, func(): _drip(2)],
		],
		"line_at": 1.6, "hold": hold_for(4, 1.3)}
	strike(0.0, s4.ev)
	s4.ev.append([1.1, func(): _wanda_to_us(0.35)])
	after_line(s4, 0.2, func():
		# she glances down at them, sorry for them
		if wanda:
			wanda.pose_to({"p_head": -0.25}, 0.3, 0.8, 0.4))
	L.append(s4)

	# 5. CLOSE: she leans in to us and winks. WANDA: "But I hid a tiny star in every one. That's
	#    why they pop!"  After the line: CLOSE on a shadow, a gold star twinkling inside it; then
	#    back in the shack, green-lit faces round the cauldron, Pip's eyes wide.
	var s5 := {"n": 5, "in": DIP,
		"setup": func():
			clear_stage()
			to_gloom()
			_wanda_home()
			_shadows_stand(),
		"cam": {"from": {"pos": cam_close + TO_CAM * 0.4 + Vector3(0, -0.1, 0), "look": face_w + Vector3(0, -0.14, 0), "fov": 34.0},
			"to": {"pos": cam_close + Vector3(0, -0.1, 0), "look": face_w + Vector3(0, -0.12, 0), "fov": 33.0},
			"move": 1.6, "ease": "inout"},
		"ev": [
			[0.6, func():
				# leans close, as if telling a secret
				if wanda:
					wanda.pose_to({"p_lean": 0.18, "p_head": 0.06}, 0.4)],
			[1.4, func():
				# the wink: a tilt of the head, a twinkle
				if wanda:
					wanda.pose_to({"p_head": 0.3, "p_jaw": 0.35}, 0.14, 0.3, 0.3)
				p.sfx_file(SPARKLE, 2.0, 0.25)],
		],
		"line_at": 2.2, "hold": hold_for(5, 3.6), "tap_after": 2.0}
	var glint_cam := {"from": {"pos": Gp(ANVIL_G + Vector3(1.0, 0.55, 1.3)) , "look": Gp(ANVIL_G + Vector3(0.0, 0.32, 0.4)), "fov": 30.0},
		"to": {"pos": Gp(ANVIL_G + Vector3(0.95, 0.5, 1.2)), "look": Gp(ANVIL_G + Vector3(0.0, 0.3, 0.4)), "fov": 28.0}, "move": 1.2, "ease": "inout"}
	after_line(s5, 0.15, func():
		# shadow 0, close: the star inside it twinkles
		var c = shadows[0]
		glint_cam.from.look = c.at + Vector3(0, 0.3, 0)
		glint_cam.to.look = c.at + Vector3(0, 0.3, 0)
		glint_cam.from.pos = c.at + Vector3(0, 0.36, 0) + TO_CAM * 1.65
		glint_cam.to.pos = c.at + Vector3(0, 0.35, 0) + TO_CAM * 1.5
		p.recam(glint_cam, "cut")
		star_glint.visible = true
		star_glint.scale = Vector3.ONE * 0.2
		var t: Tween = tw(star_glint)
		t.tween_property(star_glint, "scale", Vector3.ONE * 1.4, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(star_glint, "scale", Vector3.ONE, 0.4)
		# a little rock side to side (a full spin would show it edge-on, a gold sliver)
		star_glint.rotation.y = -0.35
		var r: Tween = tw(star_glint)
		r.tween_property(star_glint, "rotation:y", 0.35, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		r.tween_property(star_glint, "rotation:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		p.sfx_file(SPARKLE, 1.7, 0.35))
	# from behind the cauldron, over the rim and the brew, down onto the faces lit green
	var react_cam := {"from": {"pos": S(Vector3(-0.68, 1.02, -1.52)), "look": S(Vector3(-0.74, 0.6, -0.08)), "fov": 42.0},
		"to": {"pos": S(Vector3(-0.68, 1.0, -1.46)), "look": S(Vector3(-0.74, 0.6, -0.08)), "fov": 40.0}, "move": 1.6, "ease": "inout"}
	if not s5.has("cuts_after_line"):
		s5["cuts_after_line"] = []
	s5.cuts_after_line.append([0.15, glint_cam])
	s5.cuts_after_line.append([1.75, react_cam])
	after_line(s5, 1.75, func():
		# back in the shack: three faces lit green over the rim
		to_shack()
		_brew_on(1.0)
		_at_cauldron()
		pip.worry = 0.2
		pip.glow = 0.6
		hero_a.pose_to({"p_lean": 0.25, "p_head": -0.15, "p_excite": 0.4}, 0.3)
		p.recam(react_cam, "cut")
		var t: Tween = tw(pip)
		t.tween_interval(0.5)
		t.tween_callback(func():
			pip.hop(0.1, 0.28)
			p.sfx_file("jump", 2.2, 0.15)))
	L.append(s5)

	# 6. She glances over her shoulder: OVER HER SHOULDER to the frozen grey toys round the forge;
	#    back on her. WANDA: "In the Gloom, nobody plays. Not ever. He wants every world just
	#    like it."
	var s6 := {"n": 6, "in": {"kind": "cut"},
		"setup": func():
			clear_stage()
			to_gloom()
			_wanda_home()
			_shadows_stand(),
		"cam": {"from": {"pos": cam_w + Vector3(0, 0.0, 0), "look": face_w + Vector3(0, -0.2, 0), "fov": 36.0},
			"to": {"pos": cam_w - TO_CAM * 0.2, "look": face_w + Vector3(0, -0.2, 0), "fov": 35.0},
			"move": 1.0, "ease": "inout"},
		"ev": [
			[0.35, func():
				if wanda:
					wanda.turn_toward(Gp(Vector3(-12.0, 0.8, 1.2)), 0.5)
					wanda.pose_to({"p_head": -0.05, "p_lean": -0.05}, 0.4)],
			[2.0, func(): _wanda_to_us(0.45)],
		],
		"line_at": 2.9, "hold": hold_for(6, 1.6)}
	# what she looks at: the toys of the Gloom, drained grey, standing still
	cut(s6, 0.7, {"from": {"pos": Gp(WANDA_G + Vector3(0.62, 2.05, 0.72)), "look": Gp(Vector3(-12.2, 0.7, 1.4)), "fov": 40.0},
		"to": {"pos": Gp(WANDA_G + Vector3(0.5, 2.0, 0.7)), "look": Gp(Vector3(-12.4, 0.75, 1.3)), "fov": 37.0}, "move": 1.5, "ease": "inout"})
	cut(s6, 2.25, {"from": {"pos": cam_w - TO_CAM * 0.35, "look": face_w + Vector3(0, -0.12, 0), "fov": 34.0}})
	after_line(s6, 0.3, func():
		if wanda:
			wanda.pose_to({"p_head": -0.2, "p_lean": 0.05}, 0.4, 0.8, 0.5))
	L.append(s6)

	# 7. CLOSE, a whisper; the music sinks; a slow push in, settled before she speaks. She glances side to side first.
	#    WANDA: "And remember. Czernobog never keeps a promise."
	var s7 := {"n": 7, "in": DIP,
		"setup": func():
			clear_stage()
			to_gloom()
			_wanda_home()
			_shadows_stand()
			p.music_level(0.3, 1.2),
		"cam": {"from": {"pos": cam_close + TO_CAM * 0.25 + Vector3(0, -0.1, 0), "look": face_w + Vector3(0, -0.12, 0), "fov": 33.0},
			"to": {"pos": cam_close - TO_CAM * 0.2 + Vector3(0, -0.1, 0), "look": face_w + Vector3(0, -0.11, 0), "fov": 30.0},
			"move": 1.4, "ease": "inout"},
		"ev": [
			[0.3, func():
				if wanda:
					wanda.turn_toward(Gp(WANDA_G + Vector3(1.0, 1.5, -2.0)), 0.25)],
			[0.8, func():
				if wanda:
					wanda.turn_toward(Gp(WANDA_G + Vector3(1.0, 1.5, 2.6)), 0.3)],
			[1.35, func():
				if wanda:
					_wanda_to_us(0.25)
					wanda.pose_to({"p_lean": 0.2, "p_head": 0.04, "p_squash": -0.04}, 0.35)],
		],
		"line_at": 2.1, "hold": hold_for(7, 1.8)}
	L.append(s7)

	# 8. The music cuts out. Wide behind her: in the dark beyond the forge's glow, two huge red
	#    eyes open. She freezes. CZERNOBOG: "Who... are you talking to, witch?"
	#    (Playing as Wanda the forge stands empty, her hammer on the anvil: "Who... is watching me?")
	var cam8_to := Gp(WANDA_G + Vector3(3.5, 1.45, 2.4))
	var s8 := {"n": 8, "in": {"kind": "cut"} if witch else DIP,
		"setup": func():
			clear_stage()
			to_gloom(1.4 if witch else 0.0)
			_wanda_home()
			_shadows_stand()
			_giant_behind(cam8_to)
			gloom.forge_glow = 0.8,
		"music": {"stop": 0.35},
		"cam": {"from": {"pos": Gp(WANDA_G + Vector3(3.9, 1.5, 2.65)), "look": Gp(WANDA_G + Vector3(-6.0, 3.6, -3.0)), "fov": 46.0},
			"to": {"pos": cam8_to, "look": Gp(WANDA_G + Vector3(-6.0, 3.9, -3.2)), "fov": 44.0},
			"move": 2.2, "ease": "inout"},
		"ev": [
			[1.0, func():
				# the eyes open: slowly, then all at once
				var g = gloom.giant
				var t: Tween = tw(g)
				t.tween_property(g, "eye", 0.3, 0.5).set_trans(Tween.TRANS_SINE)
				t.tween_property(g, "eye", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw(gloom).tween_property(gloom, "eye_light", 0.6, 0.75)
				p.sfx_file("boom", 0.45, 0.35)
				p.sfx_file("thunder", 0.6, 0.18)],
			[1.5, func():
				if wanda:
					wanda.pose_to({"p_tremble": 0.35, "p_lean": -0.08, "p_head": 0.1}, 0.15)
					tw(hammer).tween_property(hammer, "rotation:z", -1.45, 0.3)],
		],
		"line_at": 2.9, "hold": hold_for(8, 2.6)}
	after_line(s8, 0.4, func():
		# she turns her head, slowly, to look behind her
		if wanda:
			wanda.turn_toward(gloom.giant.global_position, 1.1))
	L.append(s8)

	# 9. CLOSE on the eyes. They slowly turn to look straight at us. They flare. (silence)
	#    (the set-up is worked out here, with the giant on his shot-8 mark, so the camera's push
	#    is the shot's own move and a preview from shot 9 starts on it)
	_giant_behind(cam8_to)
	var e9: Vector3 = gloom.giant.eye_point()
	var f9: Vector3 = Gp(WANDA_G) - gloom.giant.global_position
	f9.y = 0.0
	f9 = f9.normalized()
	var cpos9: Vector3 = e9 + (Basis(Vector3.UP, deg_to_rad(35.0)) * f9) * 9.0 + Vector3(0, -1.4, 0)
	gloom.giant.visible = false
	var s9 := {"n": 9, "in": {"kind": "cut"},
		"setup": func():
			clear_stage()
			to_gloom()
			_wanda_home()
			_shadows_stand()
			_giant_behind(cam8_to)
			# (Matt, Dec 2: "it shouldn't hurt your eyes, but definitely keep the epic feel")
			# his face mostly in shadow: the menace is the shape, the horns and two red eyes.
			# The eyes start narrowed and never go past fully open (above 1 the shared set adds
			# rays, a bigger halo and glowing cracks, which filled the frame with red).
			gloom.giant.eye = 0.7
			gloom.giant.look_at_dir = (cpos9 - e9).normalized()
			gloom.eye_light = 0.15
			gloom.forge_glow = 0.55,
		"cam": {"from": {"pos": cpos9, "look": e9 + Vector3(0, -0.5, 0), "fov": 34.0},
			"to": {"pos": cpos9 + (e9 - cpos9) * 0.1, "look": e9 + Vector3(0, -0.4, 0), "fov": 30.0}, "move": 5.0, "ease": "inout"},
		"ev": [],
		"len": 5.2, "min_len": 4.1, "tap_after": 3.6}
	s9.ev = [
		[0.9, func():
			# they turn toward us, slowly
			var g = gloom.giant
			tw(g).tween_property(g, "look", 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)],
		[3.3, func():
			# and flare: they snap wide open on the thud (no flash, no bloom), a little red on his
			# face, then a steady glare
			var g = gloom.giant
			tw(g).tween_property(g, "eye", 1.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			var tl: Tween = tw(gloom)
			tl.tween_property(gloom, "eye_light", 0.35, 0.18)
			tl.tween_property(gloom, "eye_light", 0.25, 1.0).set_trans(Tween.TRANS_SINE).set_delay(0.3)
			p.sfx_file("impact", 0.5, 0.5)
			p.shake(0.18)],
	]
	L.append(s9)

	# 10. SNAP back to the shack, wide: Pip squeaks, Remy rears up and slams the lid down on the
	#     cauldron. THUNK. The green dies.
	var s10 := {"n": 10, "in": {"kind": "cut"},
		"setup": func():
			clear_stage()
			to_shack()
			_brew_on(1.0)
			_at_cauldron(),
		"cam": {"from": {"pos": S(Vector3(1.1, 1.32, 1.5)), "look": S(Vector3(-0.32, 0.5, -0.55)), "fov": 46.0},
			"to": {"pos": S(Vector3(1.05, 1.3, 1.44)), "look": S(Vector3(-0.32, 0.5, -0.55)), "fov": 45.0},
			"move": 3.0, "ease": "inout"},
		"ev": [
			[0.12, func():
				# Pip squeaks
				pip_flinch(cauldron)
				p.sfx_file("jump", 2.7, 0.35)
				p.sfx_file("select", 2.5, 0.25)
				if hero_a != remy:
					startle(hero_a, cauldron, 0.9)],
			[0.35, func():
				# Remy rears up at the lid on the stool...
				var to := S(REMY_BACK + Vector3(-0.12, 0, -0.1))
				remy.face(S(Vector3(0.3, 0.4, -0.45)))
				remy.hop(0.2, 0.32, to)
				remy.pose_to({"p_arm_f": 1.2, "p_lean": 0.4, "p_head": 0.2, "p_squash": 0.05}, 0.16, 0.4, 0.3)
				p.sfx_file(BARK, 1.1, 0.35)],
			[0.55, func():
				# ...and shoves it over
				var t: Tween = tw(shack)
				t.tween_property(shack, "lid_k", 1.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_property(shack, "lid_k", 1.03, 0.05)
				t.tween_property(shack, "lid_k", 1.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)],
			[0.81, func():
				# THUNK
				p.sfx_file("block", 0.55, 1.0)
				p.sfx_file("impact", 0.75, 0.55)
				p.shake(0.5)
				shack.vision = 0.0
				tw(shack).tween_property(shack, "bubble", 0.0, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)],
			[1.6, func():
				remy.pose_to({"p_lean": -0.05, "p_head": 0.25, "p_tremble": 0.2}, 0.3, 1.2, 0.5)],
		],
		"len": 4.4, "min_len": 3.6, "tap_after": 2.0}
	L.append(s10)

	# 11. Pip, a little shaken, its light low. PIP: "Czernobog has Wanda! He's the hunter's Master!"
	var s11 := {"n": 11, "in": DIP,
		"setup": func():
			clear_stage()
			to_shack()
			shack.lid_k = 1.0
			put(hero_a, S(HERO_11), S(PIP_11))
			if remy != hero_a:
				put(remy, S(REMY_BACK), S(PIP_11))
			pip_at(S(PIP_11), S(Vector3(-0.55, 0.6, -0.85)), 0.4)
			pip.worry = 0.85
			pip.float_amt = 0.5,
		"music": {"track": MUSIC, "fade": 2.5, "vol": 0.3},
		"cam": {"from": {"pos": S(Vector3(-1.22, 0.82, 1.24)), "look": S(PIP_11 + Vector3(0, -0.12, 0)), "fov": 40.0},
			"to": {"pos": S(Vector3(-1.16, 0.81, 1.18)), "look": S(PIP_11 + Vector3(0, -0.11, 0)), "fov": 38.0},
			"move": 1.2, "ease": "inout"},
		"ev": [
			[0.5, func():
				# it turns from the shut cauldron to your toy
				pip_turn(hero_a.at + Vector3(0, 0.55, 0), 0.35)
				gulp(hero_a)],
		],
		"line_at": 1.8, "hold": hold_for(11, 1.2)}
	L.append(s11)

	# 12. Pip, fired up: it flares bright and bounces. PIP: "We have to save Wanda!" (Playing as
	#     Wanda: "We have to stop him!")  Your toy cheers.
	var s12 := {"n": 12, "in": DIP,
		"setup": func():
			clear_stage()
			to_shack()
			shack.lid_k = 1.0
			put(hero_a, S(HERO_11), S(PIP_11))
			if remy != hero_a:
				put(remy, S(REMY_BACK + Vector3(-0.1, 0, 0.2)), S(PIP_11))
			pip_at(S(PIP_11), hero_a.at + Vector3(0, 0.55, 0), 0.45)
			pip.worry = 0.4,
		"music": {"track": MUSIC, "fade": 1.0, "vol": 0.55},
		"cam": {"from": {"pos": S(Vector3(0.55, 0.32, 0.95)), "look": S(Vector3(-0.45, 0.62, 0.22)), "fov": 42.0},
			"to": {"pos": S(Vector3(0.48, 0.3, 0.9)), "look": S(Vector3(-0.45, 0.64, 0.22)), "fov": 41.0},
			"move": 1.2, "ease": "inout"},
		"ev": [
			[0.4, func():
				# it gathers itself and lights up
				pip.worry = 0.0
				tw(pip).tween_property(pip, "glow", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				var t: Tween = tw(pip)
				t.tween_property(pip, "spin", TAU, 0.6).set_trans(Tween.TRANS_SINE)
				t.tween_callback(func(): pip.spin = 0.0)
				p.sfx_file(SPARKLE, 1.3, 0.4)],
		],
		"line_at": 1.8, "hold": hold_for(12, 1.6)}
	pip_bounce(1.1, s12.ev, 0.16)
	after_line(s12, 0.15, func():
		if hero_a != remy:
			hero_a.cheer(0.9)
		else:
			remy.hop(0.3, 0.4)
		p.sfx_file(BARK, 1.0, 0.4))
	L.append(s12)

	# 13. At the window: far off over the bog, the dark arc of the Star Bridge, every lamp on it
	#     dead. Pip turns to it and flicks a spark at the glass.
	#     PIP: "She's past the Star Bridge. It only lights up when the Forge Star is whole."
	var s13 := {"n": 13, "in": DIP,
		"setup": func():
			clear_stage()
			to_shack()
			shack.lid_k = 1.0
			put(hero_a, S(HERO_13), S(WIN_C))
			if remy != hero_a:
				put(remy, S(REMY_13), S(WIN_C))
			pip_at(S(PIP_13), S(WIN_C), 0.55),
		"cam": {"from": {"pos": S(Vector3(0.62, 0.98, 0.3)), "look": S(WIN_C), "fov": 40.0},
			# on the line the Star Bridge was placed along (a toy's eye through the window's middle),
			# so the whole dead arc sits inside the glass
			"to": {"pos": S(Vector3(0.27, 0.74, -0.2)), "look": S(Vector3(0.425, 1.125, -1.9)), "fov": 36.0},
			"move": 2.0, "delay": 0.0, "ease": "inout"},
		"ev": [],
		"line_at": 2.6, "hold": hold_for(13, 1.4)}
	pip_point(0.9, s13.ev, S(WIN_C + Vector3(0, -0.15, 0.25)))
	s13.ev.append([0.4, func(): hero_a.pose_to({"p_head": 0.25}, 0.4)])
	L.append(s13)

	# 14. Remy at the open door, nose out, sniffing toward the forest; Pip floats to it, your toy
	#     follows. PIP: "So we need every Star Shard. Even the one the hunter took."
	#     Remy barks; they go out into the night; music swells; fade.
	var s14 := {"n": 14, "in": DIP,
		"setup": func():
			clear_stage()
			to_shack()
			shack.lid_k = 1.0
			put(hero_a, S(HERO_14 + Vector3(0.45, 0, -0.2)), S(DOOR_OUT))
			if remy != hero_a:
				put(remy, S(REMY_14), S(DOOR_OUT + Vector3(-1.0, 0, 0)))
			pip_at(S(PIP_14 + Vector3(0.4, 0, -0.1)), S(DOOR_OUT + Vector3(0, 0.9, 0)), 0.7),
		"music": {"track": MUSIC, "fade": 1.5, "vol": 0.6},
		"cam": {"from": {"pos": S(Vector3(0.45, 0.82, -0.15)), "look": S(Vector3(-2.3, 0.62, 0.8)), "fov": 40.0},
			"to": {"pos": S(Vector3(0.2, 0.8, -0.05)), "look": S(Vector3(-2.3, 0.6, 0.8)), "fov": 38.0},
			"move": 1.8, "ease": "inout"},
		"ev": [
			[0.3, func():
				# sniff, sniff: nose down, little hops toward the dark
				remy.pose_to({"p_head": -0.35, "p_lean": 0.3}, 0.25, 0.9, 0.3)
				remy.hop(0.06, 0.18)],
			[0.9, func():
				remy.hop(0.06, 0.18)
				tw(pip).tween_property(pip, "at", S(PIP_14), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				hero_a.walk_to(S(HERO_14), 1.2)],
			[1.5, func():
				remy.pose_to({"p_head": -0.3, "p_lean": 0.3}, 0.2, 0.7, 0.3)
				remy.hop(0.06, 0.18)],
		],
		"line_at": 2.6, "hold": hold_for(14, 2.6), "tap_after": 2.0}
	after_line(s14, 0.2, func():
		remy.turn_toward(hero_a.at, 0.3)
		remy.pose_to({"p_head": 0.25, "p_jaw": 0.5}, 0.15, 0.3, 0.3)
		p.sfx_file(BARK, 1.0, 0.45)
		p.music_level(0.9, 1.2))
	after_line(s14, 0.8, func():
		# out into the night
		remy.walk_to(S(DOOR_OUT + Vector3(-0.6, 0, 0)), 1.2)
		var t: Tween = tw(pip)
		t.tween_property(pip, "at", S(DOOR_OUT + Vector3(-0.4, 0.9, 0.0)), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		dash(hero_a, S(DOOR_OUT), 1.4)
		p.sfx_file("whoosh", 1.5, 0.25))
	after_line(s14, 1.6, func():
		p.music_stop(2.0)
		p.fade_to(1.0, 1.6))
	L.append(s14)
	return L

## previews that start mid-way (TF_CINE_FROM / TF_CINE_ONLY): every shot sets itself up; the
## vision's green is at full when the cauldron's picture is about to clear (shots 3 and, playing
## as Wanda, 8)
func jump_state(n: int) -> void:
	kill_tweens()
	if n == 3 or (n == 8 and hero == "witch"):
		_frame(1.0, 1.0)
