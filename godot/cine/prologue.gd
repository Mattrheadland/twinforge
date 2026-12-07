## The Prologue cutscene (locked script v3, Style A "Storybook Cinema"), playable from anywhere.
##
##     var skipped: bool = await Prologue.play(self, {"hero": hero_id})
##     var skipped: bool = await Prologue.play(self, hero_id)        # the same, short form
##
## Options (all optional):
##   hero            the toy the player plays as (default "rex")
##   skip_shots      shot numbers to leave out (default: [13, 14] when hero is "witch")
##   remy_on_pillow  the Boom bounces Remy onto the kid's pillow and shot 12's net catches the
##                   pile without him (default: true when hero is "roo")
##   layer           the CanvasLayer the film draws on (default 80)
##   v5              the locked v5 script instead (cine/data/prologue_v5.json, cine/styles/style_v5.gd;
##                   only some of its 37 shots are built so far, see style_v5.gd)
##
## Builds the whole film in its own SubViewport with its own 3D world (so it never touches the
## caller's scene or camera), on a CanvasLayer above everything, plays it, and frees it all
## when it ends or the player presses SKIP. `hero` is the toy the player plays as: it is the
## toy tucked in with the kid (with Battle Rex, Ragin' Rockfish and Spooky Tree) in shots 16, 19
## and 20, and none of those is ever shown caught.
## The film stops whatever music is playing; the caller starts its own again afterwards.
class_name Prologue
extends RefCounted

const PLAYER := preload("res://cine/cine_player.gd")
const STYLE := "res://cine/styles/style_a.gd"
const STYLE_V5 := "res://cine/styles/style_v5_film.gd"   # the locked v5 script (Czernobog shown, the Gloom; style_v5_film extends style_v5)
const STYLE_V6 := "res://cine/styles/style_v6_film.gd"   # the V6 short cut (Dec 7: 23 shots, 2:00 max; v5's pictures re-cut)
const LAYER := 80

static func play(host: Node, opts = {}) -> bool:
	var o: Dictionary = opts if opts is Dictionary else {"hero": str(opts)}
	var hero := str(o.get("hero", "rex"))
	if hero == "":
		hero = "rex"
	var layer := int(o.get("layer", LAYER))
	var tree := host.get_tree()
	var stg := stage(host, "PrologueFilm", layer)
	var vp: SubViewport = stg.vp
	await tree.process_frame
	if gone(stg):
		return true
	var player = PLAYER.new()
	vp.add_child(player)
	var v5 := bool(o.get("v5", false))
	# "v5": true plays the current locked script, now the V6 short cut; "cut": "v5" keeps the long one
	var long_cut := v5 and str(o.get("cut", "")) == "v5"
	player.load_scene(("prologue_v5" if long_cut else "prologue_v6") if v5 else "prologue")
	var st = load((STYLE_V5 if long_cut else STYLE_V6) if v5 else STYLE).new()
	st.hero = hero
	st.remy_on_pillow = bool(o.get("remy_on_pillow", hero == "roo"))
	st.preview_rift = bool(o.get("rift", false))   # the shadow rift set piece (?cine=rift)
	player.style = st
	await st.build(player)
	if gone(stg, player):   # the board's watchdog took it down
		return true
	_swap_lines(player, hero)
	var list: Array = st.shots(player)
	list = _filter(list, st, player, o)
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine %d shots, hero %s" % [list.size(), st.hero])
	return await run(stg, player, list)

## The film's stage, shared by every film (the Prologue and the arrivals, cine/arrival.gd): a
## CanvasLayer named `layer_name` above everything, a black "Cover" while the set builds (the
## board's watchdog looks for both, board_game.gd _story_film), and a SubViewport with its own
## 3D world whose 2D lays out on the 1080-tall canvas (fit_2d). Returns {cl, cover, vp}.
static func stage(host: Node, layer_name: String, layer := LAYER) -> Dictionary:
	var cl := CanvasLayer.new()
	cl.layer = layer
	cl.name = layer_name
	host.add_child(cl)
	# a black cover while the set builds and its shaders draw once
	var cover := ColorRect.new()
	cover.name = "Cover"   # the board's watchdog looks for it (board_game.gd _story_film)
	cover.color = Color.BLACK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_STOP   # never let a tap reach the board under the film
	cl.add_child(svc)
	cl.add_child(cover)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.handle_input_locally = true
	vp.audio_listener_enable_3d = false
	vp.msaa_3d = host.get_viewport().msaa_3d
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	fit_2d(vp)
	if OS.get_environment("TF_CINE_SCALE") != "":
		vp.scaling_3d_scale = float(OS.get_environment("TF_CINE_SCALE"))
	return {"cl": cl, "cover": cover, "vp": vp}

## true once the board's watchdog has taken the film down (the build must stop there)
static func gone(stg: Dictionary, player = null) -> bool:
	return not is_instance_valid(stg.get("cl")) or (player != null and not is_instance_valid(player))

## Lift the cover once the set has drawn a few frames, play the shots, take the stage down.
## Returns true when the player pressed SKIP (or the watchdog took the film down).
static func run(stg: Dictionary, player, list: Array) -> bool:
	if gone(stg, player):
		return true
	var tree := (stg.cl as Node).get_tree()
	for i in 4:
		await tree.process_frame
	if gone(stg, player):   # the board's watchdog took it down
		return true
	var cl = stg.cl
	(stg.cover as Node).queue_free()
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine start frame %d" % Engine.get_frames_drawn())
	var result := [false]
	player.finished.connect(func(skipped: bool): result[0] = skipped, CONNECT_ONE_SHOT)
	await player.play(list)
	if is_instance_valid(cl):
		cl.queue_free()
	return result[0]

## The film's subtitles, title card and bars are laid out on a 1080-tall canvas, the same
## design size as the game's own HUD (project stretch: canvas_items, expand). A SubViewport
## doesn't inherit the window's stretch, so without this its 2D runs in raw pixels: a
## subtitle was half again too big in a 720p window and smaller than designed on a phone.
static func fit_2d(vp: SubViewport) -> void:
	vp.size_2d_override_stretch = true
	var fit := func():
		var s := vp.size
		if s.y > 0:
			vp.size_2d_override = Vector2i(roundi(1080.0 * s.x / s.y), 1080)
	vp.size_changed.connect(fit)
	fit.call()

## Grown-up "playing as" runs: a hero's own lines (as_variants.<hero>.lines in the scene data)
## replace the story's line and voice for those shots, e.g. on a Wanda run Pip talks to her.
static func _swap_lines(player, hero: String) -> void:
	var v = player.scene_data.get("as_variants", {}).get(hero, {})
	if not (v is Dictionary):
		return
	for l in v.get("lines", []):
		var n := int(l.get("shot", 0))
		if n <= 0:
			continue
		var L: Dictionary = player.lines.get(n, {})
		L["who"] = str(l.get("who", L.get("who", "")))
		L["text"] = str(l.get("text", L.get("text", "")))
		player.lines[n] = L
		var vo := str(l.get("voice", ""))
		if vo != "":
			player.voice_files[n] = "res://cine/voice/%s.mp3" % vo

## Leave out the shots this hero mustn't see, plus the preview helpers (TF_CINE_FROM=n starts
## at shot n with the story where that shot expects it; TF_CINE_TO=m stops after shot m;
## TF_CINE_ONLY=14,16,19 plays just those shots). The same three come as options "from", "to"
## and "only" (the web preview: ?cine=prologue&from=5&to=9); the environment wins when set.
static func _filter(list: Array, st, player, o: Dictionary) -> Array:
	var drop: Array = []
	var skip = o.get("skip_shots", null)
	var av = player.scene_data.get("as_variants", {}).get(str(st.hero), {})
	if skip == null and av is Dictionary and av.has("skip"):
		skip = av.skip   # v5: each grown-up run's own skips (Wanda, the Hunter, Czernobog)
	if skip == null and str(st.hero) == "witch":
		skip = player.scene_data.get("skip_if_player_is_witch", [13, 14])
	for n in (skip if skip is Array else []):
		drop.append(int(n))
	var env_from := OS.get_environment("TF_CINE_FROM")
	var env_to := OS.get_environment("TF_CINE_TO")
	var env_only := OS.get_environment("TF_CINE_ONLY")
	var from := int(env_from) if env_from != "" else int(o.get("from", 0))
	var to := int(env_to) if env_to != "" else int(o.get("to", 0))
	var only: Array = []
	for t in (env_only if env_only != "" else str(o.get("only", ""))).split(",", false):
		if int(t) > 0:
			only.append(int(t))
	if not only.is_empty():
		from = int(only.min())
	var keep := []
	for s in list:
		var n := int(s.get("n", 0))
		if n in drop or (not only.is_empty() and not n in only):
			continue
		if (from <= 1 or n >= from) and (to <= 0 or n <= to):
			keep.append(s)
	if from > 1 and not keep.is_empty():
		st.jump_state(from)
		keep[0] = keep[0].duplicate()
		keep[0]["in"] = {"kind": "dip", "dur": 0.2, "open": 0.5}
	return keep
