# Headless test: the Chapter 4 arrival film ("The Bog Shack", cine/arrival.gd +
# cine/styles/arrival_ch4.gd + cine/sets/bog_shack_film.gd), which plays in place of the ch4 story card.
#   godot --headless --path godot -s res://tests/test_ch4_film.gd
# Checks: the scene data matches the locked script (lines, who, order, pacing) and the playing-as
# swaps; every line has an imported voice clip (Wanda's run its own); the shots follow the pacing
# rules (the camera settles before a line, nothing starts mid-move, line-timed acting waits for
# the line's end); the shack set has its real window, hinged shutters that slam, the green room
# light and the frog; the cast for each hero (playing as Remy there's no second Remy; playing as
# Wanda the Shadow Twin is still there and Pip talks to her); the Shadow Wanda wears the villain
# look on every part with glowing eyes on her head bone; SKIP ends the film and frees it.
extends SceneTree

const SCENE := "ch4"
const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/cutscenes-locked-2026-12-01.json"
const VARIANTS := "/mnt/project-files/twinforge/story/scripts/locked/as-variants.json"
const VILLAIN_SHADER := "res://cine/shaders/shadow_villain.gdshader"

var Arr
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
	ok(Arr.has_film(SCENE), "ch4 is registered as a film (Arrival.FILMS) with its data")
	await _film("rex")
	await _film("roo")
	await _film("witch")
	print("ch4 film: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

# ------------------------------------------------------------------ data vs the locked script

func _data() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/ch4.json"))
	ok(d is Dictionary and d.id == SCENE and d.plays_at_card == SCENE, "ch4.json is the ch4 scene at card ch4")
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var src: Dictionary = {}
		for s in L.scenes:
			if s.id == SCENE:
				src = s
		ok(src.shots.size() == 3 and d.shots.size() == 3, "three shots, as locked")
		for i in src.shots.size():
			var a: Dictionary = src.shots[i]
			var b: Dictionary = d.shots[i]
			ok(int(a.n) == int(b.n) and int(b.n) == i + 1, "shot %d in order" % (i + 1))
			if a.line == null:
				ok(b.line == null, "shot %d has no line, as locked" % (i + 1))
			else:
				ok(a.line.text == b.line.text and a.line.who == b.line.who and a.line.voice == b.line.voice and a.line.say_as == b.line.say_as, "shot %d line matches the locked script" % (i + 1))
			ok(a.pace == b.pace, "shot %d pacing matches" % (i + 1))
	else:
		print("(locked script not on this machine: data checked against itself only)")
	# the lines as locked on Dec 2 2026, pinned so they hold on a machine without the script
	var want := {2: "This is Wanda's shack. Maybe she left us a clue.", 3: "That's not Wanda!"}
	for n in want:
		var ln = d.shots[n - 1].line
		ok(ln is Dictionary and ln.who == "pip" and ln.voice == "pip" and ln.text == want[n], "shot %d has the locked line (Pip): %s" % [n, want[n]])
	ok(d.shots[0].line == null, "shot 1 is music only")
	var wl: Array = d.as_variants.get("witch", {}).get("lines", [])
	ok(wl.size() == 2 and int(wl[0].shot) == 2 and wl[0].text == "This is your shack! Maybe there's a clue inside." \
		and int(wl[1].shot) == 3 and wl[1].text == "Hey, that's your Shadow Twin, Wanda!", "Wanda's run: Pip's two lines talk to Wanda")
	if FileAccess.file_exists(VARIANTS):
		var V = JSON.parse_string(FileAccess.get_file_as_string(VARIANTS))
		for hero in V:
			for l in V[hero].get("lines", []):
				if l.scene == SCENE:
					var found := false
					for g in d.as_variants.get(hero, {}).get("lines", []):
						found = found or (int(g.shot) == int(l.shot) and g.text == l.text)
					ok(found, "%s playing-as line for shot %d matches" % [hero, int(l.shot)])
	var card: Dictionary = TFStory.card(SCENE)
	ok(str(card.get("kicker", "")) == "Chapter 4" and str(card.get("title", "")) == "The Bog Shack", "title card words from the story card")

# ------------------------------------------------------------------ voices

func _voices() -> void:
	for n in [2, 3]:
		var path := "res://cine/voice/ch4/%02d.mp3" % n
		ok(ResourceLoader.exists(path), "voice clip %s is imported" % path)
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 0.6, "clip %d has sound (%.2f s)" % [n, st.get_length() if st else 0.0])
		ok(ResourceLoader.exists("res://cine/voice/ch4/%02d_witch.mp3" % n), "playing-as-Wanda clip %d is imported" % n)
	var p = load("res://cine/cine_player.gd").new()
	p.load_scene(SCENE)
	var vf := {}
	for n in p.lines:
		if str(p.lines[n].text) != "":
			vf[n] = "res://cine/voice/ch4/%02d.mp3" % int(n)
	ok(vf.keys().size() == 2 and not vf.has(1), "two spoken shots; shot 1 is music only")
	p.voice_files = vf.duplicate()
	Pro._swap_lines(p, "witch")
	ok(p.voice_files[2].ends_with("/02_witch.mp3") and p.voice_files[3].ends_with("/03_witch.mp3"), "Wanda's run plays her own clips")
	ok(p.lines[3].text == "Hey, that's your Shadow Twin, Wanda!" and p.lines[3].who == "pip", "Wanda's run: Pip says it to her")
	var q = load("res://cine/cine_player.gd").new()
	q.load_scene(SCENE)
	q.voice_files = vf.duplicate()
	Pro._swap_lines(q, "roo")
	ok(q.lines[3].text == "That's not Wanda!" and q.voice_files[3].ends_with("/03.mp3"), "other heroes keep the story line")
	p.free()
	q.free()

# ------------------------------------------------------------------ the film itself

func _film(hero: String) -> void:
	var host := Node.new()
	root.add_child(host)
	var res := [false, false]
	var run := func():
		res[1] = await Arr.play(host, SCENE, {"hero": hero})
		res[0] = true
	run.call()
	var layer: String = Arr.layer_name(SCENE)
	var player: Node = null
	for i in 900:
		await process_frame
		var f := host.get_node_or_null(layer)
		if f and f.get_node_or_null("Cover") == null:
			for n in f.find_children("*", "", true, false):
				if "shots" in n and "_line_on" in n:
					player = n
			if player:
				break
	ok(player != null, "[%s] film builds and lifts its cover" % hero)
	if player == null:
		host.queue_free()
		return
	var st = player.style
	var shots: Array = player.shots
	var order := []
	for sh in shots:
		order.append(int(sh.get("n", -1)))
	ok(order == [1, 2, 3], "[%s] shots in script order %s" % [hero, order])
	if hero == "rex":
		_pacing(player, shots)
		_set_checks(st)
	# the cast
	var keys: Array = player.actors.keys()
	keys.sort()
	var want_keys := ["hero", "pip", "shadow_witch"] if hero == "roo" else ["hero", "pip", "remy", "shadow_witch"]
	ok(keys == want_keys, "[%s] cast %s (want %s)" % [hero, keys, want_keys])
	ok(st.hero == hero and player.actor("hero") != null, "[%s] your toy is in the film" % hero)
	ok((st.remy_a == st.hero_a) == (hero == "roo"), "[%s] Remy is your toy only when playing as Remy" % hero)
	var sw: Node = player.actor("shadow_witch")
	var shadowed := sw != null
	if sw:
		for mi in sw.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is PlaneMesh or mi.mesh is QuadMesh or mi.get_parent().name == "GlowEyes":
				continue
			var om = (mi as MeshInstance3D).material_overlay
			shadowed = shadowed and om is ShaderMaterial and om.shader != null and om.shader.resource_path == VILLAIN_SHADER
	ok(shadowed, "[%s] the Wanda in the window is a villain Shadow Twin (dark, violet-rimmed on every part)" % hero)
	var we: Array = st.witch_eyes
	ok(we.size() == 2 and we.all(func(e): return e.get_parent() is BoneAttachment3D and e.get_parent().bone_name == "head"),
		"[%s] Shadow Wanda has two glowing eyes riding her head bone" % hero)
	if hero == "witch":
		ok(player.lines[2].text.begins_with("This is your shack!") and player.voice_files[2].ends_with("/02_witch.mp3"), "[witch] shot 2 talks to Wanda, with its own clip")
	ok(player.letterbox > 0.99, "[%s] Style A letterbox" % hero)
	# SKIP: ends the film, returns skipped, frees the stage
	await create_timer(0.4).timeout
	player.skip()
	for i in 240:
		await process_frame
		if res[0]:
			break
	ok(res[0] and res[1], "[%s] SKIP ends the film (returned %s, skipped %s)" % [hero, res[0], res[1]])
	ok(host.get_node_or_null(layer) == null, "[%s] film stage freed after SKIP" % hero)
	host.queue_free()

func _pacing(player, shots: Array) -> void:
	var ncuts := 0
	for sh in shots:
		var n := int(sh.n)
		var c: Dictionary = sh.get("cam", {})
		var move := float(c.get("move", 0.0)) + float(c.get("delay", 0.0))
		if str(player.lines.get(n, {}).get("text", "")) == "" or sh.get("line", true) == false:
			ok(float(sh.get("len", 0)) >= 3.0, "shot %d (no line) runs at least 3 s" % n)
			ok(float(sh.get("len", 0)) >= float(player.lines[n].pace.get("hold_after_s", 0.0)), "shot %d runs at least its script hold" % n)
			continue
		var la := float(sh.get("line_at", move + 0.6))
		ok(la >= move + 0.6 - 0.001, "shot %d: camera settles 0.6 s before the line (%.2f >= %.2f)" % [n, la, move + 0.6])
		ok(player.voice_files.get(n, "") == "res://cine/voice/ch4/%02d.mp3" % n, "shot %d plays its clip" % n)
		for cu in sh.get("cuts", []):
			ncuts += 1
			var cc: Dictionary = cu[1]
			var t := float(cu[0])
			if t < la:
				var settle := t + float(cc.get("move", 0.0)) + float(cc.get("delay", 0.0)) + 0.6
				ok(settle <= la + 0.001, "shot %d: the cut at %.2f s settles before the line (%.2f <= %.2f)" % [n, t, settle, la])
		ncuts += sh.get("cuts_after_line", []).size()
		var ll: float = player.style.line_len(n)
		for e in sh.get("ev_line", []):
			ok(float(e[0]) >= ll - 0.001, "shot %d: line-timed beat at %.2f s waits for the line's end (%.2f)" % [n, float(e[0]), ll])
		ok(float(sh.get("hold", 0.0)) >= float(player.lines[n].pace.hold_after_s), "shot %d: hold is never shorter than the script's" % n)
		# a beat timed to the shot's start never runs into the line (only the acting that sets it up)
		for e in sh.get("ev", []):
			ok(float(e[0]) < la + 0.001, "shot %d: start-timed beat at %.2f s lands before the line (%.2f)" % [n, float(e[0]), la])
	ok(ncuts >= 3, "shot variety: %d cutaways and set-up changes inside shots" % ncuts)
	# the whole film stays in the script's ballpark: never shorter than locked, never dragging
	var total := 0.0
	for sh in shots:
		var n := int(sh.n)
		if sh.get("line", true) == false or str(player.lines.get(n, {}).get("text", "")) == "":
			total += float(sh.get("len", 0.0))
		else:
			total += float(sh.line_at) + player.style.line_len(n) + float(sh.hold)
	ok(total >= 14.0 and total <= 26.0, "film runs %.1f s (locked minimum 14 s, no more than 26 s)" % total)

func _set_checks(st) -> void:
	var a = st.arena
	ok(a.T.get("sky", {}).get("stars", 0.0) > 0.5, "the bog at night (stars out)")
	ok(a.shutter_l != null and a.shutter_r != null and a.shutter_l.get_meta("keep", false), "hinged shutters, kept out of the web merge")
	a.set_shutters(0.0)
	var open_l: float = a.shutter_l.rotation.y
	a.set_shutters(1.0)
	ok(absf(a.shutter_l.rotation.y) < 0.001 and absf(a.shutter_r.rotation.y) < 0.001 and absf(open_l) > 2.5, "shutters swing from open (%.2f rad) to shut" % open_l)
	a.set_shutters(0.0)
	ok(a.room_lamp != null and a.room_lamp.light_color.g > a.room_lamp.light_color.r * 1.8, "the room glows green")
	ok(a.frog != null and a.frog_sac != null, "the frog on its lily pad")
	# the window is open: nothing static fills the opening between the room and the bog
	var win: Vector3 = a.SHACK_AT + a.WIN_C
	var blocked := false
	for c in a.get_children():
		if c is MeshInstance3D and not c.has_meta("keep"):
			var bb: AABB = (c as MeshInstance3D).get_aabb()
			bb = (c as MeshInstance3D).global_transform * bb
			if bb.has_point(win) or bb.has_point(win + Vector3(0, 0, -0.2)):
				# the merged web mesh covers everything; only a desktop build can tell
				if bb.size.length() < 6.0:
					blocked = true
	ok(not blocked, "the window is a real opening (no wall or glass in it)")
