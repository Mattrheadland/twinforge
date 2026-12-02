## Style A, "Storybook Cinema" (Matt's pick, Dec 1 2026): the locked Prologue (v3), all 20 shots.
## Letterboxed widescreen, a moonlit room and a warm Forge Star, slow dolly and crane moves,
## dips to black between shots, a hand-held breath on the camera, music that drops to silence
## when the Hunter comes. Feel: Kingdom Hearts' held, dramatic beats and Zelda's quiet
## music-only establishing shots (feel only, nothing copied).
##
## Pacing follows the locked script's `pace` block (cine/data/prologue.json): the camera settles
## before every line, holds after it, real silence on the drop-outs, and the only snap cut is
## the Boom's white flash. `hero` is the player's toy. It stayed safe with the kid (shots 16, 19
## and 20), tucked in with the three starters (Battle Rex, Ragin' Rockfish, Spooky Tree), so none
## of those four is ever forged, netted or tumbled. The shot 11 tumblers are unnamed silhouettes.
## `remy_on_pillow` (on when the hero is Remy): the Boom bounces Remy onto the kid's pillow, so
## the shot 12 net catches the pile without him.
extends "res://cine/styles/bedroom_set.gd"

const DIP := {"kind": "dip", "dur": 1.0}
const VOICE := "res://cine/voice/p%02d.mp3"
const SAFE := ["rex", "rockfish", "tree"]   # the starters: tucked in with the kid (shot 16)
const TUMBLE_KINDS := ["spin", "twirl", "flip"]
const SIL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 body : source_color = vec4(0.05, 0.04, 0.12, 1.0);
uniform vec4 rim : source_color = vec4(0.6, 0.9, 1.0, 1.0);
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = body.rgb + rim.rgb * f * 1.6;
}
"""

var hero := "rex"
var remy_on_pillow := false  # set by Prologue.play (default: hero is Remy)
# who plays which part this time (set in _cast from the hero)
var forged := ""             # the brand new toy Wanda hammers awake (shot 4), later netted
var pile: Array = []         # the toys netted with Remy (shot 12)
var sil_ids: Array = []      # the shapes under the shot 11 silhouettes (never shown lit)
var bed_ids: Array = []      # the toys tucked in with the kid: the starters plus the hero

var WANDA_AT := Vector3(-0.5, 0.73, -6.9)    # on the forge's plinth, beside the right anvil
var ANVIL_TOP := Vector3(-1.08, 1.25, -6.7)  # the right anvil's face
var REMY_AT := Vector3(-2.2, 0.0, -2.4)      # where the Boom knocks Remy
var NET_AT := Vector3(-2.3, 0.0, -2.5)
var DOOR_IN := Vector3(2.4, 0.24, -7.95)     # just inside the Star Bridge door
# the kid's bed (the arena's bed: x -11.6..-7.0, z -10.1..-3.1, quilt top 1.47, pillow z -9.4)
var HERO_BED := Vector3(-8.8, 1.49, -8.45)
var HERO_STAND := Vector3(-8.3, 1.49, -7.85)
# where the other tucked-in toys lie, under the kid's arm, and how far each leans back
# spread across the shot-16 frame so none hides behind your toy: right of it, left of it, behind
var BED_SPOTS := [Vector3(-8.6, 1.49, -8.95), Vector3(-8.8, 1.49, -7.95), Vector3(-9.2, 1.49, -9.15)]
var BED_TILT := [0.5, 0.36, 0.46]

var hammer: Node3D
var hammer_rest: Node3D      # the hammer left lying by the anvil once Wanda is gone
var ladle: Node3D
var ingot: MeshInstance3D
var net1          # Props.Net over Remy and the pile
var net2          # Props.Net over Wanda
var rope1         # Props.Rope from the Hunter's hand to net1
var rope2
var lamps         # Props.BridgeLamps round the door
var sleeper       # Props.Sleeper: the kid under the quilt (never a face)
var hero_quilt: MeshInstance3D
var big_shard: Node3D
var pip          # Props.PipSpark
var _tws: Array = []

# ------------------------------------------------------------------ build

func build(player) -> void:
	SPOTS["witch"] = WANDA_AT
	await super(player)
	if not is_instance_valid(p):   # the board's watchdog took the film down while this waited
		return
	_no_bear()
	_cast()
	_props()
	# a grown-up run as the Galactic Hunter: the Hunter who nets everyone is his glossy-dark
	# Shadow Hunter, and the real one is the toy tucked in with the kid (locked as-variants, payne)
	if hero == "payne" and p.actor("payne") != null:
		ShadowLook.apply(p.actor("payne"), true)

## The bedroom's teddy bear sits right where the tucked-in toys go (shots 16, 19, 20) and blocks
## them, so the film puts it away.
func _no_bear() -> void:
	var n := 0
	# on the web the arena merges its props, but the bear is a tagged front prop with its own mesh
	for node in arena.occluders.get("bear", []):
		node.visible = false
		n += 1
	var at := Vector3(-8.25, 2.05, -7.5)
	for mi in arena.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is SphereMesh and (mi as Node3D).global_position.distance_to(at) < 1.0:
			mi.visible = false
			n += 1
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine: bear parts hidden %d" % n)

func _can(id: String) -> bool:
	var m: Dictionary = Data.toy_model(id)
	return not m.is_empty() and ResourceLoader.exists(str(m.get("glb", "")))

func _pick(pool: Array, used: Array) -> String:
	for id in pool:
		if not (id in used) and _can(id):
			return id
	return ""

## Who plays which part. The hero and the starters stayed safe, so they're never forged,
## netted or tumbled; the pile and the forged toy come from the rest of the cast.
func _cast() -> void:
	if not _can(hero):
		hero = "rex"
	var used := [hero, "roo", "witch", "payne", "crookhook"] + SAFE
	forged = _pick(["bass", "arthur", "jackknife", "wolfgang"], used)
	if forged != "":
		used.append(forged)
	pile = [forged] if forged != "" else []
	for i in 2:
		var id := _pick(["arthur", "jackknife", "bass", "wolfgang"], used)
		if id != "":
			pile.append(id)
			used.append(id)
	# silhouettes only (no toy reads as caught that is safe): shapes from outside the safe four
	for id in ["wolfgang", "jackknife", "crookhook", "arthur", "bass"]:
		if sil_ids.size() < 3 and id != hero and not (id in SAFE) and _can(id):
			sil_ids.append(id)
	while sil_ids.size() < 3 and not sil_ids.is_empty():
		sil_ids.append(sil_ids[0])
	bed_ids = [hero]
	for id in SAFE:
		if id != hero and _can(id):
			bed_ids.append(id)
	var blob: Texture2D = arena.soft_dot(128)
	var rc: Color = arena.T.get("rim", Color(1.0, 0.86, 0.7))
	var rim_c := Color(rc.r, rc.g, rc.b, float(arena.T.get("rim_take", 0.0)))
	var extra := {}
	if forged != "":
		extra["forged"] = [forged, 0.4]
	for i in pile.size():
		if pile[i] != forged:
			extra["pile%d" % i] = [pile[i], 0.55]
	for i in bed_ids.size():
		extra["hero" if i == 0 else "bed%d" % i] = [bed_ids[i], 0.6]
	for key in extra:
		var a = p.add_actor(key, extra[key][0], extra[key][1], blob)
		a.visible = false
		arena._rim_layer(a, rim_c)
	# the toys on the bed: each about the size of the bear beside it
	for i in bed_ids.size():
		var b = _bed(i)
		b.size *= (1.0 if i == 0 else 0.9) / maxf(0.2, b.height())
	var cols := [Color(0.35, 0.95, 0.5), Color(0.35, 0.7, 1.0), Color(1.0, 0.6, 0.25)]
	for i in sil_ids.size():
		var a = p.add_actor("sil%d" % i, sil_ids[i], 0.72, null)
		a.size *= 1.25 / maxf(0.2, a.height())
		a.visible = false
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = SIL_SHADER
		m.shader = sh
		m.set_shader_parameter("rim", cols[i % 3])
		_paint_all(a, m)
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine cast: hero %s forged %s pile %s silhouettes %s bed %s remy_on_pillow %s" % [hero, forged, pile, sil_ids, bed_ids, remy_on_pillow])

func _paint_all(n: Node, m: Material) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).material_override = m
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_paint_all(c, m)

func _bed(i: int):
	return p.actor("hero") if i == 0 else p.actor("bed%d" % i)

## the hero and the starters tucked in under the kid's arm (the hero nearest the camera)
func tuck_all(with_hero := true) -> void:
	for i in range(1, bed_ids.size()):
		var b = _bed(i)
		put(b, BED_SPOTS[(i - 1) % BED_SPOTS.size()], Vector3(-7.0, 1.6, -7.6))
		b.spin_z = BED_TILT[(i - 1) % BED_TILT.size()]
		b.p_head = -0.1
	if with_hero:
		var h = p.actor("hero")
		put(h, HERO_BED, Vector3(-7.0, 1.6, -7.6))
		h.spin_z = 0.42
		h.p_head = -0.1

func _pile_actor(i: int):
	return p.actor("forged") if pile[i] == forged else p.actor("pile%d" % i)

func _props() -> void:
	var w = p.actor("witch")
	hammer = Props.make_hammer()
	w.add_child(hammer)
	hammer.position = Vector3(0.12, 0.95, 0.16)
	hammer.rotation = Vector3(0, 0, -1.2)
	ladle = Props.make_ladle()
	w.add_child(ladle)
	ladle.position = Vector3(0.12, 0.95, 0.16)
	ladle.visible = false
	hammer_rest = Props.make_hammer()
	p.world.add_child(hammer_rest)
	hammer_rest.position = ANVIL_TOP + Vector3(-0.28, 0.04, 0.12)
	hammer_rest.rotation = Vector3(PI * 0.5, 0.35, 0)
	hammer_rest.visible = false
	ingot = Props.add_box(p.world, ANVIL_TOP + Vector3(0, 0.05, 0), Vector3(0.24, 0.1, 0.15), Props.glow_mat(Color(1.0, 0.45, 0.12), 1.8))
	ingot.visible = false
	net1 = Props.Net.new()
	p.world.add_child(net1)
	net1.build(1.3)
	net1.visible = false
	net2 = Props.Net.new()
	p.world.add_child(net2)
	net2.build(0.85)
	net2.visible = false
	var hu = p.actor("payne")
	rope1 = Props.Rope.new()
	p.world.add_child(rope1)
	rope1.a = hu
	rope1.a_off = Vector3(0.55, 1.5, 0.35)
	rope1.b_fn = net1.top
	rope1.visible = false
	rope2 = Props.Rope.new()
	p.world.add_child(rope2)
	rope2.a = hu
	rope2.a_off = Vector3(0.55, 1.5, 0.35)
	rope2.b_fn = net2.top
	rope2.visible = false
	big_shard = Props.Shard.new()
	p.world.add_child(big_shard)
	big_shard.scale = Vector3.ONE * 1.5
	big_shard.trail.emitting = false   # it sits still here: no comet trail
	big_shard.visible = false
	# the Star Bridge door's little lamps, arched round the door on the box's back wall
	lamps = Props.BridgeLamps.new()
	p.world.add_child(lamps)
	var c := Vector3(2.4, 0.24, -8.33)
	var pts := []
	for i in 9:
		var a := lerpf(PI * 0.98, PI * 0.02, i / 8.0)
		pts.append(c + Vector3(cos(a) * 1.02, 1.45 + sin(a) * 1.55, 0))
	lamps.build(pts)
	# the kid asleep under the quilt (never a face: the blanket's pulled right up)
	var quilt = Props.mat(Color("#E3D6C0"), Color("#F4ECDC"), 1.2, 2.3, 0.95)
	sleeper = Props.Sleeper.new()
	p.world.add_child(sleeper)
	# the arm lies low across the toys' tummies and the hand ends under the little quilt
	sleeper.build(Vector3(-10.05, 1.5, -6.9), Vector3(-9.9, 1.98, -9.0), Vector3(-9.6, 1.84, -8.1), HERO_BED + Vector3(0.32, 0.2, 0.12), quilt, false)
	# a fold of quilt over the tucked-in toys' feet
	hero_quilt = Props.add_ball(p.world, Vector3(-9.05, 1.58, -8.35), 1.0, quilt, 20)
	hero_quilt.scale = Vector3(0.8, 0.18, 0.72)
	sleeper.visible = false
	hero_quilt.visible = false
	pip = Props.PipSpark.new()
	pip.name = "pip"
	p.world.add_child(pip)
	p.actors["pip"] = pip
	pip.visible = false

# ------------------------------------------------------------------ light, subtitles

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
	# every spoken shot by number; Pip's three (17-19) play a placeholder murmur under the
	# subtitle until p17.mp3, p18.mp3 and p19.mp3 are dropped into cine/voice/
	var vf := {}
	for n in [1, 3, 4, 5, 7, 9, 11, 12, 13, 14, 16, 17, 18, 19]:
		vf[n] = VOICE % n
	p.voice_files = vf

## Cinema subtitles: white, centred in the lower bar, the speaker's name small above.
func make_sub(_pl, root: Control, nm: String, text: String, who: String) -> void:
	# a column pinned to the bottom margin that grows UPWARD, so a long line (3 lines at the
	# game's 1280x720 canvas) never runs off the screen and the name always sits just above it
	var col := VBoxContainer.new()
	col.anchor_left = 0.12; col.anchor_right = 0.88; col.anchor_top = 1.0; col.anchor_bottom = 1.0
	col.offset_top = -14; col.offset_bottom = -14
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", -4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if nm != "":
		var n := Glass.label(nm, 28, Color("#D6B4FF") if who in ["hunter", "nightwing"] else Glass.GOLD, 8)
		n.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(n)
	var l := Glass.label(text, 46, Color(1, 1, 1, 0.96), 10)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(l)
	root.add_child(col)

# ------------------------------------------------------------------ helpers

## a tween this scene owns: killed when the next shot sets itself up (so a tap that jumps a
## shot early never leaves an old move running into the new one)
func tw(n: Node) -> Tween:
	var t: Tween = n.create_tween()
	_tws.append(t)
	return t

func kill_tweens() -> void:
	for t in _tws:
		if t and t.is_valid():
			t.kill()
	_tws.clear()

## a toy on its mark, visible, settled
func put(a, pos: Vector3, look_at := Vector3.INF) -> void:
	a.place(pos)
	if look_at != Vector3.INF:
		a.face(look_at)
	a.visible = true
	a.p_tremble = 0.0
	a.p_dizzy = 0.0

## everything that can be on screen after the Boom, hidden (each late shot then shows its own)
func clear_stage() -> void:
	kill_tweens()
	for k in p.actors:
		var a = p.actors[k]
		a.visible = false
		if "p_tremble" in a:
			a.p_tremble = 0.0
			a.p_dizzy = 0.0
	for n in [net1, net2, rope1, rope2, big_shard, sleeper, hero_quilt, ingot]:
		n.visible = false
	net1.wobble = 0.0
	net2.wobble = 0.0
	for po in portals:
		po.open = 0.0
	hold_jar(false)

func after_boom() -> void:
	box.lid_open = 1.0
	box.crack.visible = false
	box.crack_light.visible = false
	box.star.set_cracked()
	box.star.spin = 0.5
	hammer_rest.visible = true

## Wanda at her forge, hammer in hand
func wanda_home() -> void:
	var w = p.actor("witch")
	put(w, WANDA_AT, ANVIL_TOP)
	hammer.visible = true
	hammer.rotation = Vector3(0, 0, -1.2)
	ladle.visible = false

func reset_all() -> void:
	super()
	kill_tweens()
	lamps.all_lit(true)
	hammer_rest.visible = false
	for n in [net1, net2, rope1, rope2, big_shard, sleeper, hero_quilt, pip, ingot]:
		n.visible = false
	for k in p.actors:
		if k == "hero" or k == "forged" or k.begins_with("pile") or k.begins_with("bed") or k.begins_with("sil"):
			p.actors[k].visible = false

func party_state() -> void:
	super()
	wanda_home()

## Previews that start mid-way (TF_CINE_FROM): put the story where shot n expects it.
func jump_state(n: int) -> void:
	reset_all()
	if n >= 3:
		wanda_home()
	if n >= 5:
		party_state()
	if n >= 7:
		box.door_open = 1.0
		for id in SPOTS:
			p.actor(id).turn_toward(DOOR_FLOOR, 0.01)
	if n >= 9:
		storm.grow = 1.0
		p.actor("payne").visible = true
	if n >= 11:
		after_boom()
		arena.env.ambient_light_energy = 0.22
		arena.sun.light_energy = 0.35
	if n >= 16:
		storm.grow = 0.0
		lamps.all_lit(false)
		box.door_open = 0.0

## one hammer blow: the arm comes up, the hammer comes down on the glowing lump, sparks
func strike(t0: float, ev: Array, last := false) -> void:
	var w = p.actor("witch")
	ev.append([t0, func():
		w.pose_to({"p_arm_f": 1.3, "p_lean": -0.12}, 0.32)
		tw(hammer).tween_property(hammer, "rotation:z", 1.45, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)])
	ev.append([t0 + 0.42, func():
		w.pose_to({"p_arm_f": -0.25, "p_lean": 0.18, "p_squash": 0.05}, 0.12, 0.18, 0.35)
		tw(hammer).tween_property(hammer, "rotation:z", -0.78, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)])
	ev.append([t0 + 0.55, func():
		Props.sparks(p.world, ANVIL_TOP + Vector3(0, 0.1, 0), 70 if last else 44)
		p.sfx_file("block", 1.35 if last else 1.7, 0.55)
		p.sfx_file("hit-1", 1.9, 0.25)
		ingot.scale = Vector3(1.25, 0.7, 1.25)
		tw(ingot).tween_property(ingot, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw(hammer).tween_property(hammer, "rotation:z", -0.55, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)])

## drag a net and the toys under it to `to` (and through the door: they shrink and vanish
## as they pass its plane)
func drag(net, toys: Array, to: Vector3, dur: float, ease_kind := Tween.EASE_IN_OUT) -> void:
	var from: Vector3 = net.global_position
	var offs := []
	for a in toys:
		offs.append(a.at - from)
	var step := func(k: float) -> void:
		var q := from.lerp(to, k)
		net.global_position = q
		var thru := clampf((q.z + 8.35) / 0.9, 0.0, 1.0)   # 1 in the box .. 0 through the door
		net.scale = Vector3.ONE * maxf(0.001, thru)
		net.visible = thru > 0.02
		for i in toys.size():
			toys[i].at = q + offs[i]
			toys[i].shrink = maxf(0.001, thru)
			toys[i].visible = thru > 0.02
	tw(net).tween_method(step, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(ease_kind)

## Wanda kicking and wriggling in the net
func wriggle(t0: float, until: float, ev: Array) -> void:
	var w = p.actor("witch")
	ev.append([t0, func():
		net2.wobble = 1.0
		w.p_tremble = 0.7])
	var t := t0
	var i := 0
	while t < until:
		var odd := i % 2 == 1
		ev.append([t, func():
			w.pose_to({"p_arm_out": 1.0 if odd else 0.4, "p_arm_f": 1.4 if odd else 0.3, "p_arm_b": 0.3 if odd else 1.4, "p_jaw": 0.6, "p_head": 0.2 if odd else -0.1}, 0.14)
			w.hop(0.1, 0.26)])
		t += 0.42
		i += 1

func _hand(h) -> Vector3:
	return h.global_position + h.global_basis * Vector3(0.6, 1.6, 0.4)

# ------------------------------------------------------------------ the title card

func title_card() -> void:
	var root: Control = p.title_root()
	for c in root.get_children():
		c.queue_free()
	var vs := Vector2(1920, 1080)
	var mid := vs.x * 0.5
	var y0 := vs.y * 0.27
	var holder := Control.new()
	holder.size = vs
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.modulate.a = 0.0
	# laid out on 1920 wide; centred on a wider screen (the iPhone's film canvas is about 2341)
	holder.position.x = maxf(0.0, (root.get_viewport().get_visible_rect().size.x - vs.x) * 0.5)
	root.add_child(holder)
	var drop := Glass.label("TWINFORGE", 168, Color("#3A1670"), 40)
	drop.size = Vector2(vs.x, 210)
	drop.position = Vector2(0, y0 + 14)
	holder.add_child(drop)
	var logo := Glass.label("TWINFORGE", 168, Glass.GOLD, 36)
	logo.size = Vector2(vs.x, 210)
	logo.position = Vector2(0, y0)
	logo.pivot_offset = Vector2(mid, 105)
	holder.add_child(logo)
	var ribbon := Panel.new()
	var rb := StyleBoxFlat.new()
	rb.bg_color = Color("#D2337A")
	rb.border_color = Glass.INK
	rb.set_border_width_all(7)
	rb.set_corner_radius_all(18)
	rb.skew = Vector2(0.18, 0)
	rb.shadow_color = Color(0.03, 0.02, 0.09, 0.5)
	rb.shadow_size = 10
	rb.shadow_offset = Vector2(0, 8)
	ribbon.add_theme_stylebox_override("panel", rb)
	ribbon.size = Vector2(900, 96)
	ribbon.position = Vector2(mid - 450, y0 + 222)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.pivot_offset = ribbon.size * 0.5
	holder.add_child(ribbon)
	var sub := Glass.label("The Great Toy Box Mix-Up", 54, Color.WHITE, 12)
	sub.position = ribbon.position
	sub.size = ribbon.size
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(sub)
	logo.scale = Vector2(0.86, 0.86)
	ribbon.scale = Vector2(0.7, 0.7)
	sub.modulate.a = 0.0
	var t: Tween = tw(holder)
	t.tween_property(holder, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(logo, "scale", Vector2.ONE, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(ribbon, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(sub, "modulate:a", 1.0, 0.4)
	var tb: Tween = tw(logo)
	tb.set_loops(3)
	tb.tween_property(logo, "modulate", Color(1.12, 1.08, 0.95), 1.2).set_trans(Tween.TRANS_SINE)
	tb.tween_property(logo, "modulate", Color.WHITE, 1.2).set_trans(Tween.TRANS_SINE)

# ------------------------------------------------------------------ the 20 shots

func shots(_pl) -> Array:
	var S := []
	var star_pos: Vector3 = box.star.global_position
	var door: Vector3 = DOOR_FLOOR + Vector3(0, 1.3, -0.3)
	var w = p.actor("witch")
	var h = p.actor("payne")
	var roo = p.actor("roo")
	var hero_a = p.actor("hero")
	var nt = p.actor("forged")

	# 1. Black. A soft music box starts. "When the lights go out, the toy box wakes up."
	S.append({"n": 1, "in": {"kind": "none"}, "setup": reset_all,
		"music": {"track": "res://cine/audio/musicbox.mp3", "fade": 2.5, "vol": 0.9},
		"cam": {"from": {"pos": Vector3(8.5, 6.0, 7.5), "look": Vector3(-0.5, 1.5, -6.0), "fov": 42.0}},
		"settle": 1.6, "hold": 2.2, "keep_black": true})

	# 2. Slow drift through the moonlit room to the toy box; warm light under the lid.
	#    (Music-only establishing shot.)
	S.append({"n": 2, "in": {"kind": "dip", "dur": 0.2, "open": 2.2},
		"cam": {"from": {"pos": Vector3(8.5, 6.0, 7.5), "look": Vector3(-0.5, 1.6, -6.0), "fov": 42.0},
			"to": {"pos": Vector3(3.2, 3.0, 1.6), "look": Vector3(-0.3, 1.5, -6.0), "fov": 40.0},
			"move": 5.4, "ease": "inout"},
		"len": 5.6, "tap_after": 3.0})

	# 3. The lid creaks open, the camera glides in under it: the TwinForge, two little anvils
	#    under the glowing Forge Star, Wanda at her forge in the glow.
	#    "Inside is the TwinForge, under the glowing Forge Star."
	S.append({"n": 3, "in": {"kind": "glide"},
		"setup": wanda_home,
		"cam": {"from": {"pos": Vector3(3.2, 3.0, 1.6), "look": Vector3(-0.3, 1.5, -6.0), "fov": 40.0},
			"to": {"pos": Vector3(0.5, 3.0, -2.3), "look": star_pos + Vector3(0.1, -0.95, 0), "fov": 40.0},
			"move": 3.4, "ease": "inout", "drift": Vector3(0.03, 0.0, 0.05)},
		"ev": [
			[0.2, func():
				p.sfx_file("res://cine/audio/creak.mp3", 1.0, 0.8)
				tw(box).tween_property(box, "lid_open", 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				box.star.bright = 0.4
				var tb: Tween = tw(box)
				tb.tween_property(box.star, "bright", 1.25, 2.4).set_delay(0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tb.tween_property(box.star, "bright", 1.0, 1.0)],
			[1.6, func():
				box.crack.visible = false
				box.crack_light.visible = false
				p.sfx("star", 2.0)],
			[2.4, func(): p.sfx("powerUp"), "fx"],
		]})

	# 4. Close on the anvils. Wanda hammers a shower of sparks into a brand new toy; it
	#    blinks awake and hops off. "Wanda, the forge-keeper, made every toy in the box."
	var ev4 := []
	ev4.append([0.3, func():
		ingot.visible = true
		ingot.scale = Vector3.ONE])
	strike(0.5, ev4)
	strike(1.45, ev4)
	strike(2.4, ev4, true)
	ev4.append([3.05, func():
		ingot.visible = false
		p.flash(0.25, 0.4, Color(1.0, 0.8, 0.5))
		p.sfx_file("res://cine/audio/sparkle.mp3", 1.1, 0.7)
		w.pose_to({"p_head": 0.2, "p_jaw": 0.4, "p_excite": 0.6}, 0.3, 1.2, 0.5)
		if nt:
			put(nt, ANVIL_TOP + Vector3(0, 0.02, 0), Vector3(0.1, 1.0, -4.7))
			nt.shrink = 0.01
			tw(nt).tween_property(nt, "shrink", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)])
	ev4.append([3.7, func():
		if nt:
			nt.pose_to({"p_head": 0.35, "p_excite": 1.0, "p_arm_out": 0.5}, 0.2, 0.5, 0.3)
			nt.hop(0.12, 0.25)
			p.sfx_file("select", 1.7, 0.3)])
	ev4.append([5.0, func():
		if nt:
			nt.hop(0.45, 0.5, ANVIL_TOP + Vector3(0.15, -0.52, 0.65))
			p.sfx("jump")])
	ev4.append([5.8, func():
		if nt:
			nt.hop(0.3, 0.42, Vector3(-0.85, 0.24, -5.55))
			p.sfx_file("land", 1.6, 0.4)])
	S.append({"n": 4, "in": DIP,
		"setup": func():
			kill_tweens()
			wanda_home()
			box.lid_open = 1.0
			box.crack.visible = false
			box.crack_light.visible = false
			box.star.bright = 1.0,
		"cam": {"from": {"pos": Vector3(0.45, 1.8, -4.45), "look": Vector3(-1.0, 1.3, -6.8), "fov": 36.0},
			"to": {"pos": Vector3(0.1, 1.55, -4.7), "look": Vector3(-0.95, 1.2, -6.7), "fov": 33.0},
			"move": 2.4, "ease": "inout", "drift": Vector3(0.0, 0.0, 0.03)},
		"ev": ev4, "line_at": 4.3, "min_len": 7.2})

	# 5. Board night on the rug. Rex lobs the giant die, it bonks Rockfish; Crookhook pockets
	#    a coin; Remy chases his tail; everyone laughs.
	#    "Every night, the toys play. And every night, the star shines a little brighter."
	var ev5 := []
	die_throw(0.5, ev5)
	tail_chase(0.2, 3.6, ev5)
	coin_sneak(2.2, ev5)
	all_laugh(5.0, ev5)
	S.append({"n": 5, "in": DIP,
		"setup": func():
			kill_tweens()
			party_state()
			if nt:
				nt.visible = false,
		"cam": {"from": {"pos": Vector3(-1.5, 7.2, 9.5), "look": MAT + Vector3(0, 0.4, -1.5), "fov": 40.0},
			"to": {"pos": Vector3(0.8, 3.2, 6.6), "look": MAT + Vector3(0, 0.9, -0.8), "fov": 38.0},
			"move": 2.6, "ease": "inout", "drift": Vector3(0.05, 0.0, 0.04)},
		"ev": ev5, "hold": 1.6})

	# 6. Over the toys' shoulders to the little door at the back of the box. The music stops;
	#    the Star Bridge door creaks open; a boot steps through. (No line.)
	var ev6 := []
	ev6.append([0.6, func(): p.music_stop(1.4)])
	ev6.append([2.4, func():
		p.sfx_file("res://cine/audio/creak.mp3", 0.8, 1.0)
		tw(box).tween_property(box, "door_open", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)])
	all_look_door(3.1, ev6)
	hunter_step(4.3, ev6)
	S.append({"n": 6, "in": DIP,
		"setup": func():
			for id in SPOTS:
				if id != "witch":
					p.actor(id).face(MAT)
			w.face(ANVIL_TOP)
			p.actor("rockfish").p_dizzy = 0.0,
		"cam": {"from": {"pos": Vector3(0.9, 1.75, 2.9), "look": door + Vector3(-0.8, -0.2, 0), "fov": 34.0},
			"to": {"pos": Vector3(1.4, 1.95, 0.6), "look": door + Vector3(0, -0.1, 0), "fov": 30.0},
			"move": 6.6, "ease": "inout"},
		"ev": ev6, "len": 6.8, "tap_after": 5.4})

	# 7. Low angle, slow tilt up the Galactic Hunter on the box's rim. He holds up a jar of
	#    swirling purple. "Sorry, little toys. Orders are orders."
	S.append({"n": 7, "in": DIP,
		"setup": func():
			box.door_open = 1.0
			h.place(RIM, -PI * 0.5 + 0.3)
			h.visible = true
			hold_jar(false)
			for id in SPOTS:
				p.actor(id).turn_toward(RIM, 0.01),
		"cam": {"from": {"pos": RIM + Vector3(0.9, -1.15, 3.2), "look": RIM + Vector3(0, 0.15, 0), "fov": 48.0},
			"to": {"pos": RIM + Vector3(0.7, -1.05, 3.0), "look": RIM + Vector3(0, 1.9, 0), "fov": 46.0},
			"move": 3.4, "ease": "inout"},
		"ev": [
			[0.3, func(): p.sfx_file("thunder", 0.6, 0.35), "fx"],
			[2.6, func():
				hold_jar(true)
				h.pose_to({"p_arm_f": 1.3, "p_lean": -0.1, "p_head": 0.1}, 0.5)
				p.sfx("charge")],
		], "hold": 1.8})

	# 8. Close on the jar: pop! Gloom pours out and boils into a storm cloud inside the toy box.
	#    Lightning. (No line: the gloom theme comes in under the thunder.)
	S.append({"n": 8, "in": DIP,
		"setup": func():
			h.place(RIM, -PI * 0.5 + 0.3)
			h.visible = true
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
				tw(storm).tween_property(storm, "grow", 1.0, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				var te: Tween = tw(arena)
				te.tween_property(arena.sun, "light_energy", 0.35, 2.0)
				te.parallel().tween_property(arena.env, "ambient_light_energy", 0.3, 2.0)],
			[1.4, func(): p.music("czernobog", 0.4, 0.95)],
			[2.0, func(): bolt(box.global_position + Vector3(-3.0, 1.4, 1.0), 1.0), "fx"],
			[3.3, func(): bolt(box.global_position + Vector3(2.5, 1.2, 0.5), 0.8), "fx"],
		], "len": 5.6, "tap_after": 4.2})

	# 9. Fast push on Remy: he leaps up in front of the Forge Star, arms out.
	#    "Remy Roo jumped to guard the star..." Thunder rolls in the held beat after the line.
	S.append({"n": 9, "in": DIP,
		"setup": func():
			storm.grow = 1.0
			hold_jar(false)
			put(roo, Vector3(-1.4, 0, -2.3))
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
		],
		"ev_line": [[3.0, func(): bolt(box.global_position + Vector3(3.5, 2.0, 0.2), 0.6)]],
		"hold": 1.5})

	# 10. White flash. A held beat of silence. BOOM: the Forge Star cracks; shards shoot out
	#     like fireworks through every door. (The one snap cut in the film.)
	var targets := [Vector3(-12, 6, -6), Vector3(-8, 9, 2), Vector3(-3, 10, 8), Vector3(4, 10, 8), Vector3(9, 9, 1), Vector3(13, 6, -5), Vector3(6, 11, -9), Vector3(-6, 11, -9)]
	S.append({"n": 10, "in": {"kind": "white", "hold": 0.35, "open": 1.4},
		"setup": func():
			p.music_stop(0.05)
			put(roo, Vector3(-1.5, 1.47, -4.12))
			roo.yaw = -0.5
			roo.p_arm_out = 1.0,
		"cam": {"from": {"pos": star_pos + Vector3(1.7, 0.3, 2.6), "look": star_pos + Vector3(-0.2, -0.2, 0), "fov": 32.0},
			"to": {"pos": star_pos + Vector3(1.8, 0.6, 9.5), "look": star_pos + Vector3(0, 1.4, 0), "fov": 46.0},
			"move": 2.0, "delay": 2.1, "ease": "out"},
		"ev": [
			[0.0, func(): box.star.spin = 3.0],
			[2.0, func():
				if not box.star.cracked:
					box.star.crack(p.world, targets, p.cam)
				p.sfx("boom")
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.0, 0.9)
				p.shake(1.0)
				p.flash(0.6, 0.6, Color(1.0, 0.85, 0.5))
				roo.bonk(1.4)
				if remy_on_pillow:
					# the Boom bounces Remy clean out of the box, off toward the kid's bed
					roo.hop(2.6, 0.9, Vector3(-6.2, 1.2, -6.6))
					var tv: Tween = tw(roo)
					tv.tween_property(roo, "shrink", 0.001, 0.25).set_delay(0.65)
					tv.tween_callback(func(): roo.visible = false)
				else:
					roo.hop(0.8, 0.6, REMY_AT)
				tw(arena).tween_property(arena.env, "ambient_light_energy", 0.22, 1.0)],
			[2.6, func(): p.music("czernobog", 1.5, 0.8, 9.0)],
		], "len": 5.8, "tap_after": 4.0})

	# 11. Three quick shots under one line: toy silhouettes (no toy you could name, so nobody
	#     safe reads as caught) spinning, twirling and flipping, each into a wrong world's door.
	#     "Shards flew. Doors spun. And the toys tumbled into all the wrong worlds."
	var d0 := Vector3(-4.2, 2.9, 1.4)
	var d1 := Vector3(1.4, 3.2, 3.5)
	var d2 := Vector3(4.6, 2.8, 1.0)
	var sil_at := [SPOTS.rex, SPOTS.crookhook, SPOTS.rockfish]
	var sil := []
	for i in sil_ids.size():
		sil.append(p.actor("sil%d" % i))
	var tumble_sil := func(i: int, dur: float) -> void:
		if i < sil.size():
			tumble("sil%d" % i, portals[i], dur, TUMBLE_KINDS[i])
	S.append({"n": 11, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 1.0
			arena.env.ambient_light_energy = 0.22
			if not remy_on_pillow:
				put(roo, REMY_AT)
				roo.yaw = 0.6
				roo.p_dizzy = 1.0
			for id in ["witch"]:
				put(p.actor(id), WANDA_AT, Vector3(0.6, 1.0, -3.0))
				p.actor(id).p_tremble = 0.4
			portals[0].position = d0
			portals[1].position = d1
			portals[2].position = d2
			for i in sil.size():
				put(sil[i], sil_at[i], storm.global_position)
				sil[i].p_tremble = 0.4,
		"cam": {"from": {"pos": Vector3(-1.4, 1.8, 6.0), "look": sil_at[0] + Vector3(-0.6, 1.4, 0.6), "fov": 42.0},
			"to": {"pos": Vector3(-2.2, 2.4, 6.4), "look": d0 + Vector3(0.4, -0.6, 0), "fov": 40.0},
			"move": 1.8, "ease": "inout"},
		"line_at": 2.4,
		"ev": [
			[0.05, func():
				tw(portals[0]).tween_property(portals[0], "open", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[0.3, func(): tumble_sil.call(0, 1.7)],
			[2.9, func():
				p.recam({"from": {"pos": Vector3(4.6, 1.5, 4.4), "look": SPOTS.crookhook + Vector3(0, 1.0, 0), "fov": 40.0},
					"to": {"pos": Vector3(3.4, 2.4, 7.0), "look": d1 + Vector3(0, -0.5, 0), "fov": 40.0},
					"move": 2.0, "ease": "inout"}, "dip", 0.4), "fx"],
			[3.1, func():
				tw(portals[1]).tween_property(portals[1], "open", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[3.3, func(): tumble_sil.call(1, 1.6)],
			[5.3, func():
				p.recam({"from": {"pos": Vector3(4.2, 1.2, 3.2), "look": SPOTS.rockfish + Vector3(0, 1.0, 0), "fov": 42.0},
					"to": {"pos": Vector3(3.0, 2.2, 6.4), "look": d2 + Vector3(0, -0.4, 0), "fov": 40.0},
					"move": 2.0, "ease": "inout"}, "dip", 0.4), "fx"],
			[5.5, func():
				tw(portals[2]).tween_property(portals[2], "open", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop")],
			[5.7, func(): tumble_sil.call(2, 1.6)],
		], "hold": 1.8, "min_len": 8.6})

	# 12. Medium on the Hunter. He drops off the rim, his net swoops over Remy and a pile of
	#     toys, and he snatches up one big shard.
	#     "One shard for the Master. And a net full of toys."
	var pile_spots := [Vector3(-2.95, 0, -1.95), Vector3(-1.6, 0, -2.95), Vector3(-2.85, 0, -3.0)]
	var shard_at := Vector3(-0.45, 0.32, -1.75)
	S.append({"n": 12, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 1.0
			box.door_open = 1.0
			if not remy_on_pillow:
				put(roo, REMY_AT, Vector3(0.6, 0, -1.8))
				roo.p_dizzy = 0.8
				roo.p_tremble = 0.3
			for i in pile.size():
				var a = _pile_actor(i)
				put(a, pile_spots[i % pile_spots.size()], Vector3(0.6, 0, -1.8))
				a.p_dizzy = 0.6
				a.p_tremble = 0.3
			h.place(RIM, -PI * 0.5 + 0.6)
			h.visible = true
			h.p_arm_f = 0.0
			big_shard.visible = true
			big_shard.global_position = shard_at
			big_shard.scale = Vector3.ONE * 1.5,
		"cam": {"from": {"pos": Vector3(2.6, 2.0, 1.9), "look": Vector3(0.3, 1.2, -3.2), "fov": 42.0},
			"to": {"pos": Vector3(1.7, 1.75, 1.0), "look": Vector3(-0.9, 1.0, -2.4), "fov": 40.0},
			"move": 3.6, "ease": "inout"},
		"ev": [
			[0.3, func():
				h.hop(0.55, 0.6, Vector3(0.35, 0, -2.85))
				p.sfx("jump")],
			[0.95, func():
				p.sfx_file("land", 0.55, 0.9)
				p.shake(0.25)
				h.turn_toward(NET_AT, 0.35)],
			[1.4, func():
				h.pose_to({"p_arm_f": -0.5, "p_lean": -0.2}, 0.25)
				p.sfx("whoosh")],
			[1.65, func():
				h.pose_to({"p_arm_f": 1.4, "p_lean": 0.2}, 0.15, 0.4, 0.4)
				net1.throw_to(_hand(h), NET_AT, 0.8, 1.8)
				p.sfx("whooshBig")],
			[2.45, func():
				p.sfx_file("land", 0.7, 0.8)
				p.sfx("softHit")
				rope1.visible = true
				for i in pile.size():
					_pile_actor(i).gasp(1.0)],
			[2.5, func():
				if not remy_on_pillow:
					roo.gasp(1.2)],
			[2.95, func(): h.walk_to(Vector3(0.1, 0, -2.15), 0.6)],
			[3.6, func():
				h.turn_toward(shard_at, 0.2)
				h.pose_to({"p_arm_f": 0.9, "p_lean": 0.25}, 0.2)
				var from: Vector3 = big_shard.global_position
				var lift := func(k: float) -> void:
					big_shard.global_position = from.lerp(_hand(h) + Vector3(0, 0.25 * k, 0), k)
				tw(big_shard).tween_method(lift, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
				p.sfx("coin")],
			[4.0, func():
				h.pose_to({"p_arm_f": 1.6, "p_lean": -0.1, "p_head": 0.2}, 0.35)
				var from: Vector3 = big_shard.global_position
				var up := func(k: float) -> void:
					big_shard.global_position = from.lerp(h.global_position + h.global_basis * Vector3(0.5, 2.05, 0.35), k)
				tw(big_shard).tween_method(up, 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("star", 1.0)],
		], "line_at": 4.9})

	# 13. The TwinForge. Wanda swings her ladle at him. Whump! A second net drops over her.
	#     "And the forge-keeper. The Master needs you." (Left out when the player is Wanda.)
	var w_net := Vector3(0.15, 0.24, -6.5)
	S.append({"n": 13, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 1.0
			box.door_open = 1.0
			put(w, WANDA_AT)
			hammer.visible = false
			ladle.visible = true
			ladle.rotation = Vector3(0, 0, 0.3)
			h.place(Vector3(1.25, 0.24, -6.25))
			h.face(WANDA_AT)
			h.visible = true
			h.p_arm_f = 0.0
			w.face(h.at),
		"cam": {"from": {"pos": Vector3(-0.55, 1.55, -4.35), "look": Vector3(0.3, 1.25, -6.6), "fov": 41.0},
			"to": {"pos": Vector3(-0.3, 1.45, -4.5), "look": Vector3(0.35, 1.15, -6.6), "fov": 39.0},
			"move": 2.8, "ease": "inout"},
		"ev": [
			[0.4, func():
				w.pose_to({"p_lean": 0.3, "p_head": -0.15, "p_jaw": 0.5}, 0.25)
				p.sfx_file("select", 0.7, 0.3)],
			[0.8, func():
				w.hop(0.35, 0.45, w_net)
				p.sfx("jump")],
			[1.35, func():
				w.pose_to({"p_arm_f": 1.4}, 0.2)
				tw(ladle).tween_property(ladle, "rotation:z", 1.6, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)],
			[1.7, func():
				w.pose_to({"p_arm_f": -0.2, "p_lean": 0.35}, 0.12, 0.3, 0.4)
				var t: Tween = tw(ladle)
				t.tween_property(ladle, "rotation:z", -0.7, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_property(ladle, "rotation:z", 0.3, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)],
			[1.84, func():
				p.sfx_file("block", 0.95, 0.8)
				p.sfx("softHit")
				h.bonk(0.35)],
			[2.4, func():
				h.pose_to({"p_arm_f": 1.5, "p_head": 0.15}, 0.3)
				p.sfx("whoosh")],
			[2.6, func(): net2.drop_on(w_net, 3.2, 0.45)],
			[3.05, func():
				p.sfx_file("land", 0.55, 1.0)
				p.sfx("bigHit")
				p.shake(0.3)
				rope2.visible = true
				w.gasp(1.0)
				w.p_tremble = 0.5
				h.pose_to({"p_arm_f": 0.6}, 0.4)],
		], "line_at": 4.1})

	# 14. Close on the net. Wanda kicks and wriggles as the Hunter drags both nets back through
	#     the Star Bridge door. WANDA: "Let go of me, you big tin can!" (Emma reads her.)
	var n1_at := Vector3(1.0, 0.24, -6.9)
	var ev14 := []
	wriggle(0.1, 6.6, ev14)
	ev14.append([3.6, func():
		h.pose_to({"p_lean": -0.35, "p_arm_f": 0.9}, 0.2, 0.25, 0.3)
		p.sfx_file("whoosh", 0.7, 0.4)
		drag(net2, [w], net2.global_position.lerp(DOOR_IN, 0.18), 0.45)])
	ev14.append([4.5, func():
		p.recam({"to": {"pos": Vector3(2.1, 1.6, -4.55), "look": door + Vector3(-0.4, -0.5, 0.5), "fov": 40.0},
			"move": 2.6, "ease": "inout"}, "glide"), "fx"])
	ev14.append([4.6, func():
		h.pose_to({"p_lean": -0.35, "p_arm_f": 0.9}, 0.2)
		h.walk_to(DOOR_IN + Vector3(0, 0, -1.2), 1.6, false)
		var toys1 := []
		if not remy_on_pillow:
			toys1.append(roo)
		for i in pile.size():
			toys1.append(_pile_actor(i))
		drag(net1, toys1, DOOR_IN + Vector3(0, 0, -1.3), 2.4, Tween.EASE_IN)
		p.sfx_file("whoosh", 0.55, 0.5)])
	ev14.append([6.1, func():
		h.visible = false
		drag(net2, [w], DOOR_IN + Vector3(0, 0, -1.2), 2.2, Tween.EASE_IN)])
	ev14.append([8.4, func():
		net2.wobble = 0.0
		w.p_tremble = 0.0
		w.visible = false
		net1.visible = false
		net2.visible = false
		rope1.visible = false
		rope2.visible = false])
	S.append({"n": 14, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 1.0
			box.door_open = 1.0
			put(w, w_net, Vector3(0.6, 0.24, -4.6))
			ladle.visible = true
			net2.visible = true
			net2.global_position = w_net
			net2.scale = Vector3.ONE
			net1.visible = true
			net1.global_position = n1_at
			net1.scale = Vector3.ONE
			if not remy_on_pillow:
				put(roo, n1_at + Vector3(0.2, 0, 0.3), Vector3(0.6, 0.24, -4.6))
				roo.p_tremble = 0.5
			var offs := [Vector3(-0.45, 0, -0.2), Vector3(0.4, 0, -0.35), Vector3(-0.2, 0, 0.45)]
			for i in pile.size():
				var a = _pile_actor(i)
				put(a, n1_at + offs[i % 3], Vector3(0.6, 0.24, -4.6))
				a.p_tremble = 0.4
			h.place(DOOR_IN)
			h.face(w_net)
			h.visible = true
			h.p_arm_f = 0.9
			rope1.visible = true
			rope2.visible = true,
		# a medium shot from up near the rim (low angles here look into the forge clutter)
		"cam": {"from": {"pos": Vector3(-0.75, 1.88, -4.3), "look": w_net + Vector3(0.1, 0.92, 0), "fov": 45.0},
			"to": {"pos": Vector3(-0.6, 1.8, -4.45), "look": w_net + Vector3(0.08, 0.88, 0), "fov": 42.0},
			"move": 0.6, "ease": "inout"},
		"ev": ev14, "line_at": 1.2, "hold": 1.8, "min_len": 8.8})

	# 15. Wide. The door slams. The Star Bridge's lights go out one by one; far thunder; the
	#     storm drifts apart. Real silence after the last light. (No line.)
	var ev15 := []
	ev15.append([0.45, func():
		tw(box).tween_property(box, "door_open", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		p.music_stop(0.9)])
	ev15.append([0.7, func():
		p.sfx("bigHit")
		p.sfx_file("block", 0.55, 0.9)
		p.shake(0.4)])
	for i in 9:
		ev15.append([1.6 + i * 0.34, func():
			lamps.set_lit(i, false)
			p.sfx_file("select", 0.62 - i * 0.015, 0.14)])
	ev15.append([2.2, func():
		var t: Tween = tw(storm)
		t.tween_property(storm, "grow", 0.0, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.parallel().tween_property(arena.env, "ambient_light_energy", 0.3, 3.6)])
	ev15.append([3.2, func(): p.sfx_file("thunder", 0.5, 0.22), "fx"])
	S.append({"n": 15, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 1.0
			box.door_open = 1.0
			lamps.all_lit(true),
		"cam": {"from": {"pos": Vector3(3.6, 3.7, 2.4), "look": Vector3(1.0, 1.5, -7.4), "fov": 40.0},
			"to": {"pos": Vector3(3.2, 3.9, 2.8), "look": Vector3(0.8, 1.6, -7.4), "fov": 40.0},
			"move": 6.6, "ease": "linear"},
		"len": 6.9, "tap_after": 5.0})

	# 16. Quiet. A slow pan across the dark room to the kid's pillow: Battle Rex, Ragin' Rockfish
	#     and Spooky Tree tucked under the kid's arm, your toy among them, nearest the camera (the
	#     kid stays under the quilt; never a face). The music box comes back.
	#     "A few toys stayed safe, tucked in tight with the kid. One of them was you."
	S.append({"n": 16, "in": {"kind": "dip", "dur": 1.4, "open": 1.6},
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 0.0
			box.door_open = 0.0
			lamps.all_lit(false)
			arena.env.ambient_light_energy = 0.32
			arena.sun.light_energy = 0.55
			sleeper.visible = true
			hero_quilt.visible = true
			tuck_all(),
		"music": {"track": "res://cine/audio/musicbox.mp3", "fade": 3.5, "vol": 0.5},
		"cam": {"from": {"pos": Vector3(-4.2, 3.4, -3.0), "look": Vector3(-7.4, 1.8, -8.4), "fov": 44.0},
			"to": {"pos": Vector3(-7.15, 2.45, -7.55), "look": HERO_BED + Vector3(-0.15, 0.42, -0.25), "fov": 36.0},
			"move": 5.0, "ease": "inout", "drift": Vector3(0.0, 0.0, 0.025)},
		"hold": 1.8})

	# 17. Low on the floor by the empty anvils. A tiny glow flickers awake. It's Pip.
	#     "Ow. Hi! I'm Pip. The last spark off Wanda's anvil."
	var pip_at := Vector3(-1.7, 0.84, -6.05)
	S.append({"n": 17, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 0.0
			lamps.all_lit(false)
			pip.place(pip_at)
			pip.glow = 0.0
			pip.awake = false
			pip.worry = 0.0
			pip.float_amt = 0.0
			pip.spin = 0.0
			pip.face(Vector3(-1.1, 0.8, -4.7)),
		"cam": {"from": {"pos": Vector3(-1.0, 0.82, -4.65), "look": pip_at + Vector3(0, 0.3, -0.3), "fov": 40.0},
			"to": {"pos": Vector3(-1.15, 0.78, -4.85), "look": pip_at + Vector3(0, 0.22, -0.2), "fov": 37.0},
			"move": 2.2, "ease": "inout"},
		"ev": [
			[0.9, func():
				var t: Tween = tw(pip)
				for g in [0.45, 0.05, 0.7, 0.15, 1.0]:
					t.tween_property(pip, "glow", g, 0.16)
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.5, 0.35)],
			[1.9, func():
				pip.awake = true
				pip.hop(0.22, 0.45, pip_at + Vector3(0, 0.16, 0))
				tw(pip).tween_property(pip, "float_amt", 1.0, 0.6)
				p.sfx_file("jump", 1.9, 0.3)],
		],
		"ev_line": [[0.75, func(): pip.hop(0.12, 0.3)]],
		"line_at": 3.0})

	# 18. Pip's view: the cracked star, the empty box, the empty TwinForge. Pip spins round,
	#     worried. "Everyone's gone. Even Wanda! We have to get them home before the kid wakes up."
	var pip18 := Vector3(-1.42, 1.0, -5.92)
	var pip18_end := Vector3(-0.85, 1.05, -5.55)
	S.append({"n": 18, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 0.0
			lamps.all_lit(false)
			pip.place(pip18)
			pip.glow = 1.0
			pip.awake = true
			pip.float_amt = 1.0
			pip.worry = 0.0
			pip.spin = 0.0
			pip.face(star_pos),
		"cam": {"from": {"pos": Vector3(-1.05, 1.0, -5.0), "look": star_pos + Vector3(0, -0.1, 0), "fov": 48.0},
			"to": {"pos": Vector3(-1.6, 1.25, -4.75), "look": Vector3(0.9, 0.85, -7.3), "fov": 44.0},
			"move": 3.4, "delay": 0.9, "ease": "inout"},
		"ev": [
			[0.3, func():
				tw(pip).tween_property(pip, "worry", 1.0, 0.4)
				tw(pip).tween_property(pip, "spin", TAU * 2.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file("whoosh", 1.6, 0.25)],
			[1.4, func():
				tw(pip).tween_property(pip, "at", pip18_end, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)],
			[3.6, func():
				pip.spin = 0.0
				pip.face(Vector3(-1.6, 1.25, -4.75))],
		],
		"line_at": 4.9})

	# 19. Two-shot on the quilt. Your toy wriggles out from under the kid's arm and Pip hops
	#     onto its shoulder. "I'll ask the questions. You do the bopping. Deal?"
	S.append({"n": 19, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 0.0
			lamps.all_lit(false)
			sleeper.visible = true
			hero_quilt.visible = true
			tuck_all()
			hero_a.face(Vector3(-6.7, 1.6, -6.9))
			hero_a.spin_z = 0.3
			pip.place(Vector3(-7.2, 3.1, -6.6))
			pip.glow = 1.0
			pip.awake = true
			pip.worry = 0.0
			pip.spin = 0.0
			pip.float_amt = 1.0
			pip.visible = false,
		"cam": {"from": {"pos": Vector3(-6.55, 2.5, -6.55), "look": Vector3(-8.45, 2.0, -7.95), "fov": 35.0},
			"to": {"pos": Vector3(-6.75, 2.4, -6.75), "look": HERO_STAND + Vector3(0, 0.55, 0), "fov": 33.0},
			"move": 2.0, "ease": "inout"},
		"ev": [
			[0.3, func():
				tw(hero_a).tween_property(hero_a, "spin_z", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
				hero_a.hop(0.3, 0.45, HERO_STAND)
				p.sfx_file("jump", 1.3, 0.3)],
			[0.9, func():
				hero_a.face(Vector3(-6.75, 1.6, -6.75))
				hero_a.pose_to({"p_arm_out": 0.3}, 0.3)],
			[1.1, func():
				pip.visible = true
				pip.face(Vector3(-6.75, 2.4, -6.75))
				var from: Vector3 = pip.at
				var sh: Vector3 = HERO_STAND + Vector3(0, hero_a.height() * 0.9, 0) + hero_a.global_basis * Vector3(0, 0, 0.22)
				var arc := func(k: float) -> void:
					var q := from.lerp(sh, k)
					q.y += 0.6 * sin(k * PI)
					pip.at = q
				tw(pip).tween_method(arc, 0.0, 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.6, 0.3)],
			[1.95, func():
				pip.hop(0.1, 0.22)
				pip.float_amt = 0.25
				p.sfx_file("jump", 2.0, 0.25)
				hero_a.pose_to({"p_look": 0.5, "p_head": 0.15, "p_excite": 0.6}, 0.3, 1.2, 0.5)],
		],
		"line_at": 2.7, "hold": 1.3})

	# 20. Title: "TWINFORGE: The Great Toy Box Mix-Up", over the sleeping room, the music box
	#     swelling. A slow crane up, then a gentle fade.
	S.append({"n": 20, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			storm.grow = 0.0
			lamps.all_lit(false)
			sleeper.visible = true
			hero_quilt.visible = true
			tuck_all(false)
			put(hero_a, HERO_STAND, Vector3(-6.75, 1.6, -6.75)),
		"cam": {"from": {"pos": Vector3(3.0, 5.2, 8.6), "look": Vector3(-2.6, 1.6, -6.6), "fov": 44.0},
			"to": {"pos": Vector3(2.4, 6.6, 9.8), "look": Vector3(-2.6, 2.4, -6.6), "fov": 44.0},
			"move": 7.6, "ease": "inout"},
		"ev": [
			[0.6, func():
				p.music_level(0.85, 2.0)
				title_card()
				p.sfx("star", 1.0)
				p.sfx_file("res://cine/audio/sparkle.mp3", 0.9, 0.6)],
			[6.0, func():
				p.music_stop(1.8)
				p.fade_to(1.0, 1.5)],
		], "len": 7.6, "tap_after": 2.5})
	return S
