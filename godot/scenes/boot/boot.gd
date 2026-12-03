# First screen. Shows the name while the autoloads settle, then goes straight
# into the guided first fight for a brand-new player (0 taps to the first action)
# or to the title for everyone else. ?scene=<name> jumps to a screen for testing;
# grown-up screens (settings, report...) still open behind the grown-up check,
# because Game.goto puts it in front of them whoever asks.
extends Node

func _ready() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0.078, 0.067, 0.102)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var l := Glass.label("TWINFORGE", 140, Glass.GOLD, 28)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(l)
	await get_tree().process_frame
	await get_tree().process_frame
	if not Game.is_first_session() and Packs.later():
		# a returning player whose phone doesn't have this version's toy art yet: get it
		# behind the name (a brand-new player goes straight into the guided fight and
		# the art arrives while they play, autoload/packs.gd)
		var note := Glass.label("Getting the toys ready...", 44, Color.WHITE, 10)
		note.set_anchors_preset(Control.PRESET_FULL_RECT)
		note.offset_top = 320   # below the name
		cl.add_child(note)
		await Packs.rest_ready
		note.queue_free()
	Data.preload_toys()   # runs a piece per frame in the background
	# On a phone the title song's first play decodes the whole file at once (and the
	# first download finds the site's folder): do both here, behind the name, rather
	# than as a hiccup on the title. Waits at most a second for the song to arrive.
	Sound.prefetch_music(["title"])
	if _query_value("scene") == "" and _query_value("cine") == "" and not _films() and not Game.is_first_session():
		# The menus' toy stage and the title's rays and logo compile their shaders the
		# first time they're drawn (a second-long draw on the test GPU, a visible
		# freeze as a menu opened): draw them here, under the name (layer 0 sits below
		# the name's layer), and load the select grids' pictures, so the title, the
		# toy picker and the arena grid open on work that's already done.
		var st := ToyStage.mount(self)
		var ids: Array = Data.playable_ids()
		st.show_toy(ids[0] if ids.size() > 0 else "rex")
		preload("res://scenes/title/title.gd").warm(self)
		Tile.warm(ids, TFModes.arena_ids())
		var t0 := Time.get_ticks_msec()
		for i in 3:
			await get_tree().process_frame
		if OS.has_feature("web"):
			while not Sound.has_track("title") and Time.get_ticks_msec() - t0 < 1000:
				await get_tree().process_frame
			Sound.ready_music(["title"])
	var jump := _query_value("scene")
	if _films():
		# every story film in story order, played as story mode plays them (cine/films_screen.gd)
		Game.goto("films", {"hero": _query_value("hero", "rex")})
	elif _query_value("cine") != "":
		# the Prologue cutscene on its own (cine/cine_screen.gd): ?cine=prologue (or the old
		# ?cine=a), with &hero=<toy id> for the toy tucked in with the kid. Previews of a part:
		# &from=5&to=9, &only=6,7,8; ?cine=entrance (v5 shots 10-16, the Hunter from deep space),
		# ?cine=v5 (the locked v5 script, the shots built so far), ?cine=rift (the shadow rift)
		Game.goto("cine", {"hero": _query_value("hero", "rex"), "cine": _query_value("cine"),
			"from": int(_query_value("from", "0")), "to": int(_query_value("to", "0")),
			"only": _query_value("only"), "rift": _query_value("rift") in ["1", "true", "yes"],
			"v5": _query_value("v5") in ["1", "true", "yes"]})
	elif jump != "":
		if jump == "battle":
			Game.start_battle({"hero": _query_value("hero", "rex"), "foe": _query_value("foe", "tree"), "arena": "haunted-forest", "from": "menu", "vs": false, "boss": "boss" in Game.query})
		elif jump == "gear":
			# test view: a toy at the given level, nothing saved
			Game.goto("gear", {"hero": _query_value("hero", "rex"), "demo_level": int(_query_value("lv", "36"))})
		elif jump == "gallery":
			Game.goto("gallery", {"hero": _query_value("hero", "")})
		elif jump == "report":
			Game.goto("report", {"demo": "demo" in Game.query, "y": int(_query_value("y", "0"))})
		else:
			Game.goto(jump)
	elif Game.is_first_session():
		Game.start_battle({"hero": "rex", "foe": "tree", "arena": "haunted-forest", "guided": true, "from": "first", "vs": false})
	else:
		Game.goto("title")
	queue_free()

func _query_value(key: String, def := "") -> String:
	for part in Game.query.trim_prefix("?").split("&"):
		var kv := part.split("=")
		if kv.size() == 2 and kv[0] == key:
			return kv[1].uri_decode()
	return def

## ?films (or ?films=1): open the film list instead of the game
func _films() -> bool:
	for part in Game.query.trim_prefix("?").split("&"):
		if part == "films" or part.begins_with("films="):
			return true
	return false
