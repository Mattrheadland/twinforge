# Headless test: the Chapter 1 arrival film ("Under the Bed", cine/arrival.gd +
# cine/styles/arrival_ch1.gd), which plays in place of the old ch1 story card.
#   godot --headless --path godot -s res://tests/test_ch1_film.gd
# Checks: the scene data matches the locked script (lines, who, order, pacing); every line has an
# imported voice clip (and the playing-as-Remy swap its own); the shots follow the pacing rules
# (the camera settles before a line, nothing starts mid-move); the board plays the film once per
# save slot, only with story cards on, pauses its music and turns its 3D off, and gives both back
# (also through the watchdog); SKIP ends the film and frees it.
extends SceneTree

# The live locked script is v5. Its shot 6 (the boss-shard line) ships now with the Forge Star
# meter; its shots 2 and 3 wait for the new opening (branch cine-ch1-v5), so those two still
# match the v4 snapshot. Every other shot is the same in both.
const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/cutscenes-locked-2026-12-01.json"
const LOCKED_V4 := "/mnt/project-files/twinforge/story/scripts/locked/v4-before-v5/cutscenes-locked-2026-12-01.json"
const HELD_V4 := [2, 3]   # shots that still say the v4 line
const VARIANTS := "/mnt/project-files/twinforge/story/scripts/locked/as-variants.json"

var Arr      # cine/arrival.gd and cine/prologue.gd, loaded at run time (they use the autoloads)
var Pro
var passed := 0
var failed := 0

func _initialize() -> void:
	_main.call_deferred()

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)

func _main() -> void:
	for i in 2:
		await process_frame
	Arr = load("res://cine/arrival.gd")
	Pro = load("res://cine/prologue.gd")
	_data()
	_voices()
	_board_wiring()
	await _film()
	print("ch1 film: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

# ------------------------------------------------------------------ data vs the locked script

func _data() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/ch1.json"))
	ok(d is Dictionary and d.id == "ch1" and d.plays_at_card == "ch1", "ch1.json is the ch1 scene at card ch1")
	if FileAccess.file_exists(LOCKED) and FileAccess.file_exists(LOCKED_V4):
		var src: Dictionary = {}
		var src4: Dictionary = {}
		for s in JSON.parse_string(FileAccess.get_file_as_string(LOCKED)).scenes:
			if s.id == "ch1":
				src = s
		for s in JSON.parse_string(FileAccess.get_file_as_string(LOCKED_V4)).scenes:
			if s.id == "ch1":
				src4 = s
		ok(src.shots.size() == 6 and src4.shots.size() == 6 and d.shots.size() == 6, "six shots, as locked")
		for i in src.shots.size():
			var a: Dictionary = src4.shots[i] if HELD_V4.has(i + 1) else src.shots[i]
			var b: Dictionary = d.shots[i]
			ok(int(a.n) == int(b.n) and int(b.n) == i + 1, "shot %d in order" % (i + 1))
			ok(a.line.text == b.line.text and a.line.who == b.line.who and a.line.voice == b.line.voice and a.line.say_as == b.line.say_as, "shot %d line matches the locked script" % (i + 1))
			ok(a.pace == b.pace, "shot %d pacing matches" % (i + 1))
	else:
		print("(locked script not on this machine: data checked against itself only)")
	# shot 6 ships the boss-shard line (script v5, Dec 2 2026): "a 4th shard adds nothing" fix
	var l6: Dictionary = d.shots[5].line
	ok(l6.who == "pip" and l6.voice == "pip" and l6.text == "Every Star Shard fills up the Forge Star. Pop the boss, and it lets go of the rest. Let's go!" \
		and l6.say_as == l6.text and float(d.shots[5].pace.speak_est_s) == 8.3, "shot 6 is the boss-shard line (Pip): %s" % l6.text)
	if FileAccess.file_exists(VARIANTS):
		var V = JSON.parse_string(FileAccess.get_file_as_string(VARIANTS))
		var want := 0
		for hero in V:
			for l in V[hero].get("lines", []):
				if l.scene == "ch1":
					want += 1
					var got: Array = d.as_variants.get(hero, {}).get("lines", [])
					ok(got.size() > 0 and got[0].text == l.text and int(got[0].shot) == int(l.shot), "%s playing-as line for shot %d matches" % [hero, int(l.shot)])
		ok(want == 1, "one playing-as swap touches ch1 (Remy)")
	# the player reads them in order, with the story card's words
	var p = load("res://cine/cine_player.gd").new()
	p.load_scene("ch1")
	var card: Dictionary = TFStory.card("ch1")
	var cl: Array = card.get("lines", [])
	ok(cl.size() == 6, "story card ch1 still has six lines")
	for n in range(1, 7):
		ok(p.lines.has(n) and p.lines[n].text == cl[n - 1].text, "shot %d says the card's line %d" % [n, n])
	ok(str(card.get("kicker", "")) == "Chapter 1" and str(card.get("title", "")) == "Under the Bed", "title card words from the story card")
	p.free()

# ------------------------------------------------------------------ voices

func _voices() -> void:
	for n in range(1, 7):
		var path := "res://cine/voice/ch1/%02d.mp3" % n
		ok(ResourceLoader.exists(path), "voice clip %s is imported" % path)
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 1.0, "clip %d has sound (%.2f s)" % [n, st.get_length() if st else 0.0])
	ok(ResourceLoader.exists("res://cine/voice/ch1/05_roo.mp3"), "playing-as-Remy clip is imported")
	# the style wires every spoken shot to its clip; Remy's run swaps shot 5
	var p = load("res://cine/cine_player.gd").new()
	p.load_scene("ch1")
	var vf := {}
	for n in p.lines:
		if str(p.lines[n].text) != "":
			vf[n] = "res://cine/voice/ch1/%02d.mp3" % int(n)
	p.voice_files = vf.duplicate()
	Pro._swap_lines(p, "roo")
	ok(p.voice_files[5] == "res://cine/voice/ch1/05_roo.mp3" and p.lines[5].text.begins_with("Hey, that's your Shadow Twin, Remy!"), "Remy run: shot 5 is Pip talking to Remy, with its own clip")
	ok(p.lines[5].who == "pip", "Pip still says it")
	var q = load("res://cine/cine_player.gd").new()
	q.load_scene("ch1")
	q.voice_files = vf.duplicate()
	Pro._swap_lines(q, "rex")
	ok(q.lines[5].text == "That's not Remy. Remy never growls at me!" and q.voice_files[5].ends_with("/05.mp3"), "other heroes keep the story line")
	p.free()
	q.free()

# ------------------------------------------------------------------ board wiring

func _board_wiring() -> void:
	var bg := FileAccess.get_file_as_string("res://board/board_game.gd")
	var card := bg.substr(bg.find("func _story_card(id: String)"), 900)
	var seen := card.find("TFStory.seen(st, id)")
	var on := card.find("if not _story_cards_on():")
	var mark := card.find("TFStory.mark_seen(st, id)")
	var film := card.find("if Arrival.has_film(id):")
	ok(seen > 0 and on > seen and mark > on and film > mark, "film plays only after the seen and cards-on checks, and marks the card seen first (once per slot)")
	ok(card.contains("await _story_film(func(): await Arrival.play(self, id, {\"hero\": hero_id}), Arrival.layer_name(id))"), "ch1 card plays the film through the shared film runner")
	ok(card.find("return", film) < card.find("StoryCard.play(self, id, hero_id)"), "the old card doesn't also play")
	var fn := bg.substr(bg.find("func _story_film"), 2600)
	ok(fn.contains("music.stream_paused = true") and fn.find("music.stream_paused = false") > fn.find("await _film_over"), "board music pauses and comes back after")
	ok(fn.contains("vp.disable_3d = true") and fn.find("vp.disable_3d = was_off") > fn.find("await _film_over"), "board 3D off during the film, restored after")
	ok(fn.contains("get_node_or_null(layer_name)") and fn.contains("FILM_START_S") and fn.contains("FILM_MAX_S"), "watchdog covers the arrival films too")
	ok(Arr.has_film("ch1") and not Arr.has_film("ch2") and not Arr.has_film("prologue"), "only ch1 is a film so far; other cards stay cards")
	# once per save slot: the board's seen check is per slot (core/story.gd for_slot)
	var d := {}
	var s := {}
	var P = load("res://board_core/progress.gd")
	P.ensure_slots(s)
	P.use_slot(s, 0)
	var a := TFStory.for_slot(d, s.slots[0], false)
	ok(not TFStory.seen(a, "ch1"), "a fresh slot hasn't seen ch1")
	TFStory.mark_seen(a, "ch1")
	ok(TFStory.seen(TFStory.for_slot(d, s.slots[0], true), "ch1"), "after the film, this slot has seen it (no replay)")
	P.use_slot(s, 1)
	ok(not TFStory.seen(TFStory.for_slot(d, s.slots[1], false), "ch1"), "another slot still gets the film")
	# the film stage is the shared one: taps blocked, cover named for the watchdog
	var ar := FileAccess.get_file_as_string("res://cine/arrival.gd")
	ok(ar.contains("Prologue.stage(host, layer_name(id)") and ar.contains("Prologue.run(stg, player, list)"), "arrival uses the shared film stage")
	ok(ar.contains("if Prologue.gone(stg):") and ar.contains("if Prologue.gone(stg, player):"), "arrival stops quietly if the watchdog took it down")

# ------------------------------------------------------------------ the film itself

func _film() -> void:
	var host := Node.new()
	root.add_child(host)
	var res := [false, false]
	var run := func():
		res[1] = await Arr.play(host, "ch1", {"hero": "rex"})
		res[0] = true
	run.call()
	var layer: String = Arr.layer_name("ch1")
	var player: Node = null
	for i in 600:
		await process_frame
		var f := host.get_node_or_null(layer)
		if f and f.get_node_or_null("Cover") == null:
			for n in f.find_children("*", "", true, false):
				if "shots" in n and "_line_on" in n:
					player = n
			if player:
				break
	ok(player != null, "film builds and lifts its cover")
	if player == null:
		return
	var shots: Array = player.shots
	ok(shots.size() == 7, "7 shots: the music-only arrival plus the six locked ones (%d)" % shots.size())
	var order := []
	for sh in shots:
		order.append(int(sh.get("n", -1)))
	ok(order == [0, 1, 2, 3, 4, 5, 6], "shots in script order %s" % [order])
	# pacing: a line never starts before the camera has stopped and settled
	for sh in shots:
		var n := int(sh.n)
		var c: Dictionary = sh.get("cam", {})
		var move := float(c.get("move", 0.0)) + float(c.get("delay", 0.0))
		if n == 0:
			ok(float(sh.get("len", 0)) >= 3.0, "establishing shot runs at least 3 s")
			continue
		var la := float(sh.get("line_at", move + 0.6))
		ok(la >= move + 0.6 - 0.001, "shot %d: camera settles 0.6 s before the line (%.2f >= %.2f)" % [n, la, move + 0.6])
		ok(player.voice_files.get(n, "") == "res://cine/voice/ch1/%02d.mp3" % n, "shot %d plays its clip" % n)
	# movie staging: cutaways inside shots, and the set-up a line plays over settles first too
	var ncuts := 0
	for sh in shots:
		var n := int(sh.n)
		var la := float(sh.get("line_at", INF))
		for cu in sh.get("cuts", []):
			ncuts += 1
			var cc: Dictionary = cu[1]
			var t := float(cu[0])
			if t < la:
				var settle := t + float(cc.get("move", 0.0)) + float(cc.get("delay", 0.0)) + 0.6
				ok(settle <= la + 0.001, "shot %d: the cut at %.2f s settles before the line (%.2f <= %.2f)" % [n, t, settle, la])
		ncuts += sh.get("cuts_after_line", []).size()
		# words can change without re-staging: line-timed acting only after the line has ended
		if n > 0:
			var ll: float = player.style.line_len(n)
			for e in sh.get("ev_line", []):
				ok(float(e[0]) >= ll - 0.001, "shot %d: line-timed beat at %.2f s waits for the line's end (%.2f)" % [n, float(e[0]), ll])
			ok(float(sh.get("hold", 0.0)) <= 0.0 or float(sh.hold) >= float(player.lines[n].pace.hold_after_s), "shot %d: hold is never shorter than the script's" % n)
	ok(ncuts >= 8, "shot variety: %d cutaways and set-up changes inside shots" % ncuts)
	ok(float(player.lines[1].pace.hold_after_s) >= 1.3, "question holds 1.3 s")
	ok(float(player.lines[2].pace.hold_after_s) >= 1.8, "narrator's reveal holds 1.8 s")
	ok(player.style.hero == "rex" and player.actor("hero") != null, "your toy is in the film")
	var sr: Node = player.actor("shadow_roo")
	var shadowed := sr != null
	if sr:
		for mi in sr.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is PlaneMesh or mi.mesh is QuadMesh or mi.get_parent().name == "GlowEyes":
				continue
			var om = (mi as MeshInstance3D).material_overlay
			shadowed = shadowed and om is ShaderMaterial and om.shader != null \
				and om.shader.resource_path == "res://cine/shaders/shadow_villain.gdshader"
	ok(shadowed, "the Remy in the corner is a villain Shadow Twin (the dark, violet-rimmed overlay on every part)")
	var reyes: Array = player.style.remy_eyes
	ok(reyes.size() == 2 and reyes.all(func(e): return e.get_parent() is BoneAttachment3D and e.get_parent().bone_name == "head"),
		"shadow Remy has two glowing eyes riding its head bone")
	ok(player.style.rexlets.size() >= 3, "Rexlets under the bed")
	ok(player.letterbox > 0.99, "Style A letterbox")
	# the kid is never shown: no sleeper prop, no hand, nobody but toys, Pip and shadows
	var keys: Array = player.actors.keys()
	keys.sort()
	ok(keys == ["hero", "pip", "shadow_roo"], "only your toy, Pip and the shadow Remy as actors %s" % [keys])
	# SKIP: ends the film, returns skipped, frees the stage
	await create_timer(0.5).timeout
	player.skip()
	for i in 240:
		await process_frame
		if res[0]:
			break
	ok(res[0] and res[1], "SKIP ends the film (returned %s, skipped %s)" % [res[0], res[1]])
	ok(host.get_node_or_null(layer) == null, "film stage freed after SKIP")
	host.queue_free()
