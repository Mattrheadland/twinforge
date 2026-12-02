## The arrival films (the five chapter arrivals and the Epilogue; the script calls them
## "storybook", built in the locked Style A film look, Matt Dec 1 2026). Each chapter is a small
## subclass (arrival_ch1.gd ...) that names its world, dresses it and writes its shots; this base
## gives every one of them the same film:
##   - the game's own arena for that world (ARENA_ID, or a film version of it in ARENA_SCRIPT),
##     in Style A's moonlight with the letterbox, vignette, hand-held breath and cinema subtitles
##   - the player's toy (`hero`, the toy you play as) and Pip, the last spark of the Forge Star
##   - Shadow Twins: a toy in the glossy-dark look (shadow_toy) or a little critter (shadow_critter)
##   - the chapter's title card from the story's own card (data/story.json kicker and title) over
##     a music-only establishing shot (a world-arrival flyover before anyone talks)
##   - the voices: cine/voice/<scene>/NN.mp3 for every spoken shot (tools/cine_voice.py <scene>)
##   - acting beats in the house feel: react before speaking (a bounce), Pip's double-take, Pip
##     pointing with a spark
## Pacing comes from cine/data/<scene>.json (the locked script's pace block) through the player:
## the camera settles before each line, holds after it, a tap moves on only when the line is done.
extends RefCounted

const Props := preload("res://cine/cine_props.gd")
const LOOK := preload("res://cine/styles/style_a_look.gd")
const DIP := {"kind": "dip", "dur": 1.0}
const MUSIC := "res://cine/audio/musicbox.mp3"
const SPARKLE := "res://cine/audio/sparkle.mp3"

var ARENA_ID := ""          # the world's arena (Arenas.BUILDERS id)
var ARENA_SCRIPT := ""      # optional: a film version of that arena (extends its script)

var p                        # the cine player
var arena: Node3D
var we: WorldEnvironment
var hero := "rex"           # the toy the player plays as (set by Arrival.play)
var scene_id := ""          # cine/data/<scene_id>.json (set by Arrival.play)
var pip                      # Props.PipSpark
var blob: Texture2D
var rim_c := Color(1, 0.86, 0.7, 0)
var _tws: Array = []

# ------------------------------------------------------------------ build

func build(player) -> void:
	p = player
	we = WorldEnvironment.new()
	p.world.add_child(we)
	if ARENA_SCRIPT != "":
		arena = load(ARENA_SCRIPT).new(ARENA_ID + "-film")
	else:
		arena = Arenas.make(ARENA_ID)
	p.world.add_child(arena)
	arena.build(we)
	await p.get_tree().process_frame
	if not is_instance_valid(p):   # the board's watchdog took the film down while this waited
		return
	blob = arena.soft_dot(128)
	var rc: Color = arena.T.get("rim", Color(1.0, 0.86, 0.7))
	rim_c = Color(rc.r, rc.g, rc.b, float(arena.T.get("rim_take", 0.0)))
	LOOK.moonlight(arena)
	LOOK.frame(p)
	# every spoken shot plays its recorded clip
	var vf := {}
	for n in p.lines:
		if str(p.lines[n].get("text", "")) != "":
			vf[n] = "res://cine/voice/%s/%02d.mp3" % [scene_id, int(n)]
	p.voice_files = vf
	if not _can(hero):
		hero = "rex"
	pip = Props.PipSpark.new()
	pip.name = "pip"
	p.world.add_child(pip)
	p.actors["pip"] = pip
	pip.visible = false
	await dress()
	if not is_instance_valid(p):   # the board's watchdog took the film down while this waited
		return
	style_light()

## Chapters override: build the set pieces and the cast. A chapter that awaits in here must
## check `is_instance_valid(p)` after every await and return if the film is gone.
func dress() -> void:
	pass

## Chapters override: their own light on top of the moonlight.
func style_light() -> void:
	pass

## Chapters override: their shots (see arrival_ch1.gd).
## Cinema subtitles with the speaker's name above the line, the same layout as the opening
## (style_a_look.make_sub). On Czernobog's own run his name is left off his lines, as in
## Wanda's Message. A film can still override this.
func make_sub(_pl, root: Control, nm: String, text: String, who: String) -> void:
	if hero == "nightwing" and who == "nightwing":
		nm = ""
	LOOK.make_sub(root, nm, text, who)

func shots(_pl) -> Array:
	return []

## Previews that start mid-way (TF_CINE_FROM): every arrival shot sets up its own state, so
## nothing needs replaying.
func jump_state(_n: int) -> void:
	kill_tweens()

# ------------------------------------------------------------------ cast

func _can(id: String) -> bool:
	var m: Dictionary = Data.toy_model(id)
	return not m.is_empty() and ResourceLoader.exists(str(m.get("glb", "")))

## a toy from the game (rigged model or the code-built Hunter), sized to `h` tall in this set,
## rim-lit like a fighter, hidden until a shot shows it
func add_toy(key: String, toy_id: String, h: float) -> Node3D:
	var a = p.add_actor(key, toy_id, 0.7, blob)
	a.size *= h / maxf(0.2, a.height())
	arena._rim_layer(a, rim_c)
	a.visible = false
	return a

## the player's toy
func add_hero(h := 0.72) -> Node3D:
	return add_toy("hero", hero, h)

## a toy's Shadow Twin: the same toy in the glossy-dark Shadow Twin look (ui/shadow_look.gd)
func shadow_toy(key: String, toy_id: String, h: float) -> Node3D:
	var a := add_toy(key, toy_id, h)
	ShadowLook.apply(a, true)
	return a

## a little critter's Shadow Twin (a board minion, Props.Critter): `eye_at`/`eye_gap` in the
## figure's own units (about 1.0 tall)
func shadow_critter(id: String, h: float, eye_at: Vector3, eye_gap: float):
	var c = Props.Critter.new()
	p.world.add_child(c)
	c.build(id, h, eye_at, eye_gap)
	c.visible = false
	return c

## Glowing villain eyes (the Rexlets' look, Props.Critter) on a rigged toy: one per point in
## `at` (skeleton space, the model's own units), riding bone `bone` so they nod and lunge with
## the head. `r` is the eye's radius in model units. Returns the eye meshes ([] if no rig).
func glow_eyes_on_bone(toy: Node3D, bone: String, at: Array, r: float) -> Array:
	var out: Array = []
	var sks := toy.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return out
	var sk: Skeleton3D = sks[0]
	var bi := sk.find_bone(bone)
	if bi < 0:
		return out
	var ba := BoneAttachment3D.new()
	ba.name = "GlowEyes"
	ba.bone_name = bone
	sk.add_child(ba)
	var rest_inv := sk.get_bone_global_rest(bi).affine_inverse()
	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(2.2, 1.0, 3.2)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.billboard_keep_scale = true
	halo_mat.no_depth_test = false
	halo_mat.albedo_color = Color(0.75, 0.35, 1.0, 0.6)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 32
	gt.height = 32
	halo_mat.albedo_texture = gt
	for v: Vector3 in at:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 10
		sm.rings = 5
		e.mesh = sm
		e.material_override = eye_mat
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ba.add_child(e)
		e.position = rest_inv * v
		e.scale = Vector3(0.5, 1.0, 0.8)   # the roo faces +X: a flat, wide glint
		out.append(e)
		var glow := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * r * 6.0
		glow.mesh = q
		glow.material_override = halo_mat
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ba.add_child(glow)   # not under the squashed eye, so the glow stays round
		glow.position = rest_inv * (v + Vector3(r * 1.2, 0, 0))
	return out

# ------------------------------------------------------------------ helpers

## a tween this film owns: killed when the next shot sets itself up (so a tap that jumps a shot
## early never leaves an old move running into the new one)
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

## Pip floating at `pos`, awake and glowing at `glow`
func pip_at(pos: Vector3, look_at: Vector3, glow := 1.0) -> void:
	pip.place(pos)
	pip.glow = glow
	pip.awake = true
	pip.worry = 0.0
	pip.squint = 0.0
	pip.float_amt = 1.0
	pip.spin = 0.0
	pip.face(look_at)

## the line's length (its clip, or the script's estimate), for timing acting to a line
func line_len(n: int) -> float:
	var L: Dictionary = p.lines.get(n, {})
	return p._voice_len(n, float(L.get("pace", {}).get("speak_est_s", 3.0)))

## the chapter title card (the story card's kicker and title) on the film's title layer
func title_card(hold := 2.6) -> void:
	var c: Dictionary = TFStory.card(scene_id)
	LOOK.chapter_title(p, str(c.get("kicker", "")), str(c.get("title", "")), hold)

# ------------------------------------------------------------------ acting beats

# Staging that survives new words: the script writer can change a line (and re-record it) without
# re-staging, because acting is timed to the shot's start (before the line) or to the line's END
# (`after_line`, read from the clip at build), never to a word in the middle of it.

## A hard cut to a new camera set-up inside a shot (a close-up, a reaction cutaway, back to the
## wide) at `t` seconds into the shot. Kept on the shot (sh.cuts) so the pacing check can see
## that the last set-up before a line settles 0.6 s ahead of it.
func cut(sh: Dictionary, t: float, cam: Dictionary) -> void:
	if not sh.has("ev"):
		sh["ev"] = []
	if not sh.has("cuts"):
		sh["cuts"] = []
	sh.cuts.append([t, cam])
	sh.ev.append([t, func(): p.recam(cam, "cut")])

## Something that happens `dt` seconds after the shot's line has ENDED (a reaction, a cutaway
## in the hold): the line's own length comes from its clip, so new words keep the beat.
func after_line(sh: Dictionary, dt: float, f: Callable) -> void:
	if not sh.has("ev_line"):
		sh["ev_line"] = []
	sh.ev_line.append([line_len(int(sh.n)) + dt, f])

## A cut in the hold after the line (see after_line)
func cut_after_line(sh: Dictionary, dt: float, cam: Dictionary) -> void:
	if not sh.has("cuts_after_line"):
		sh["cuts_after_line"] = []
	sh.cuts_after_line.append([dt, cam])
	after_line(sh, dt, func(): p.recam(cam, "cut"))

## the hold after a line: at least the script's pace (hold_after_s), longer when a reaction needs it
func hold_for(n: int, want: float) -> float:
	var L: Dictionary = p.lines.get(n, {})
	return maxf(want, float(L.get("pace", {}).get("hold_after_s", 1.0)))

## A turn with anticipation and overshoot: a little wind-up the other way, then round past the
## mark and settle (actors only)
func wind_turn(a, point: Vector3, dur := 0.4) -> void:
	var y1: float = a._near(a.yaw_to(a.at, point))
	var y0: float = a.yaw
	var t: Tween = tw(a)
	t.tween_property(a, "yaw", y0 - (y1 - y0) * 0.12, 0.12).set_trans(Tween.TRANS_SINE)
	t.tween_property(a, "yaw", y1, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	a.pose_to({"p_lean": -0.1, "p_head": 0.12}, 0.12, dur * 0.6, 0.3)

## A startle: squash, a jolt back half a step with a hop, arms out, a tremble that lingers
func startle(a, from: Vector3, hold := 0.9) -> void:
	var d: Vector3 = a.at - from
	d.y = 0.0
	var back: Vector3 = a.at + d.normalized() * 0.16 if d.length() > 0.01 else a.at
	a.hop(0.2, 0.3, back)
	a.pose_to({"p_lean": -0.38, "p_head": 0.3, "p_arm_out": 0.85, "p_arm_f": 0.6, "p_jaw": 0.55, "p_tremble": 0.3}, 0.16, hold, 0.6)

## A gulp: head dips, a swallow, a small shiver (nervous, not scared stiff)
func gulp(a) -> void:
	var t: Tween = tw(a)
	t.tween_property(a, "p_head", -0.22, 0.18).set_trans(Tween.TRANS_SINE)
	t.tween_property(a, "p_squash", -0.06, 0.1)
	t.tween_property(a, "p_squash", 0.04, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(a, "p_head", 0.05, 0.3).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(a, "p_squash", 0.0, 0.3)
	a.pose_to({"p_tremble": 0.18}, 0.2, 1.0, 0.5)

## A dash off: wind-up crouch, lean into it, go (and straighten up once running)
func dash(a, to: Vector3, dur: float) -> void:
	a.pose_to({"p_squash": -0.14, "p_lean": -0.15}, 0.14, 0.06, 0.1)
	var t: Tween = tw(a)
	t.tween_interval(0.2)
	t.tween_callback(func():
		a.walk_to(to, dur)
		a.pose_to({"p_lean": 0.3, "p_excite": 0.6}, 0.15, dur * 0.7, 0.3))

## Pip turns with a wind-up and an overshoot
func pip_turn(point: Vector3, dur := 0.3) -> void:
	var y0: float = pip.yaw
	pip.face(point)
	var y1: float = y0 + wrapf(pip.yaw - y0, -PI, PI)
	pip.yaw = y0
	var t: Tween = tw(pip)
	t.tween_property(pip, "yaw", y0 - (y1 - y0) * 0.15, 0.1).set_trans(Tween.TRANS_SINE)
	t.tween_property(pip, "yaw", y1, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Pip flinches: pulls back and down a touch, eyes wide, then a little startled pop up
func pip_flinch(away_from: Vector3) -> void:
	var home: Vector3 = pip.at
	var d: Vector3 = home - away_from
	d.y = 0.0
	var back: Vector3 = home + d.normalized() * 0.12 + Vector3(0, -0.04, 0)
	tw(pip).tween_property(pip, "worry", 1.0, 0.12)
	var t: Tween = tw(pip)
	t.tween_property(pip, "at", back, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(pip, "at", home, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pip.hop(0.1, 0.26)


## React before speaking (the bounce before a line): a quick squash-hop and a sparkle.
func pip_bounce(t0: float, ev: Array, h := 0.14) -> void:
	ev.append([t0, func():
		pip.hop(h, 0.32)
		p.sfx_file("jump", 2.0, 0.22)])

## Pip's double-take: glances at `a`, looks away to `b` as if it's nothing... then snaps back to
## `a`, eyes wide, with a startled hop. A tiny pause lets the joke land.
func pip_doubletake(t0: float, ev: Array, a: Vector3, b: Vector3) -> void:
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
		pip.hop(0.26, 0.34)
		p.sfx_file("jump", 2.3, 0.3)
		p.sfx_file("whoosh", 2.0, 0.18)])

## Pip "points" (no arms): leans in toward `target` and flicks a little spark that arcs to it.
func pip_point(t0: float, ev: Array, target: Vector3) -> void:
	ev.append([t0, func():
		var home: Vector3 = pip.at
		var d: Vector3 = (target - home)
		d.y = 0.0
		var lean: Vector3 = home + d.normalized() * 0.22 + Vector3(0, 0.05, 0)
		pip.face(target)
		var t: Tween = tw(pip)
		t.tween_property(pip, "at", lean, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(pip, "at", home, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.25)
		var s = Props.Shard.new()
		p.world.add_child(s)
		s.gem.visible = false
		s.scale = Vector3.ONE * 0.45
		var from: Vector3 = home + Vector3(0, 0.05, 0)
		var to: Vector3 = target + Vector3(0, 0.2, 0)
		s.global_position = from
		# a low arc (under a bed or a branch there's no room for a big one); not a film-owned
		# tween, so the spark always finishes and frees itself
		var st: Tween = s.create_tween()
		st.tween_method(func(k: float):
			var q := from.lerp(to, k)
			q.y += 0.3 * sin(k * PI)
			s.global_position = q, 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		st.tween_property(s, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		st.tween_callback(s.queue_free)
		p.sfx_file(SPARKLE, 1.7, 0.35)])
