# Headless test: the Mountaintop film (cine/arrival.gd + cine/styles/arrival_ch6.gd on the set
# cine/sets/mountaintop.gd), which plays in place of story cards ch6 and ch6_hiding.
#   godot --headless --path godot -s res://tests/test_ch6_film.gd
# Checks: both scenes' data match the locked script (lines, who, order, pacing, the playing-as
# variants); every line has an imported voice clip and a word-for-word subtitle (the variants'
# own clips too); the shots follow the pacing rules (the camera settles before a line, line-timed
# acting waits for the line's end, holds never shorter than the script's, wordless action shots
# hold at least 2.5 s, the last shot holds at least 2 s after its line (3 s if wordless), and the
# whole film runs at least 85 s) for every hero on both ids; the right shots drop out per hero;
# the film builds, never touches the Forge Star, and SKIP ends it and frees it.
extends SceneTree

const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/cutscenes-locked-2026-12-01.json"   # these films are still the v5 cut
const VARIANTS := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/as-variants.json"
const HEROES := ["rex", "tree", "rockfish", "arthur", "witch", "nightwing", "roo", "bass", "crookhook", "jackknife", "wolfgang", "payne"]
const MIN_TOTAL := 85.0

var Arr      # cine/arrival.gd and cine/prologue.gd, loaded at run time (they use the autoloads)
var Pro
var passed := 0
var failed := 0
var runtimes := {}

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
	ok(Arr.has_film("ch6") and Arr.has_film("ch6_hiding"), "ch6 and ch6_hiding are films")
	ok(Arr.has_film("ch1") and Arr.has_film("ch2") and Arr.has_film("ch3") and not Arr.has_film("prologue"), "the other cards keep their films; the prologue plays through its own player")
	_data()
	_voices()
	var only := OS.get_environment("TF_TEST_HEROES")
	var heroes: Array = HEROES if only == "" else Array(only.split(","))
	for id in ["ch6", "ch6_hiding"]:
		for h in heroes:
			await _film(id, h, id == "ch6" and h == "rex")
	var ks := runtimes.keys()
	ks.sort()
	for k in ks:
		print("  runtime %s: %.1f s" % [k, runtimes[k]])
	print("ch6 film: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

# ------------------------------------------------------------------ data vs the locked script

func _scene(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/%s.json" % id))

func _data() -> void:
	var d := _scene("ch6")
	var h := _scene("ch6_hiding")
	ok(d.id == "ch6" and d.plays_at_card == "ch6" and d.shots.size() == 16, "ch6.json: the 16-shot Mountaintop at card ch6")
	ok(h.id == "ch6_hiding" and h.plays_at_card == "ch6_hiding" and h.shots.size() == 15, "ch6_hiding.json: 15 shots at card ch6_hiding")
	for i in d.shots.size():
		ok(int(d.shots[i].n) == i + 1, "ch6 shot %d in order" % (i + 1))
	for i in 14:
		ok(d.shots[i].line == h.shots[i].line and d.shots[i].pace == h.shots[i].pace, "ch6_hiding shot %d is the same as ch6's" % (i + 1))
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var src: Dictionary = {}
		var beat: Dictionary = {}
		for s in L.scenes:
			if s.id == "mountaintop":
				src = s
		for b in L.get("beats", []):
			if b.id == "ch6_hiding":
				beat = b
		ok(src.shots.size() == 16, "the locked Mountaintop has 16 shots")
		for i in src.shots.size():
			var a: Dictionary = src.shots[i]
			var b: Dictionary = d.shots[i]
			ok(a.line == b.line, "ch6 shot %d line matches the locked script" % (i + 1))
			ok(a.pace == b.pace, "ch6 shot %d pacing matches" % (i + 1))
			ok(a.sound == b.sound, "ch6 shot %d sound note matches" % (i + 1))
		var bl: Dictionary = beat.shots[1]
		var hl: Dictionary = h.shots[14]
		ok(hl.line.text == bl.line.text and hl.line.who == bl.line.who and hl.pace == bl.pace, "ch6_hiding shot 15 is the locked hiding line, with its pace")
	else:
		print("(locked script not on this machine: data checked against itself only)")
	# pinned words, so they hold on a machine without the script
	var want := {1: ["hunter", "End of the line, little toys."], 3: ["pip", "No way! Those shards belong to everyone!"],
		6: ["nightwing", "I promise many things."], 8: ["arthur", "Leave him alone!"],
		13: ["pip", "The Forge Star is whole! Look!"], 16: ["pip", "Okay! We dare!"]}
	for n in want:
		ok(d.shots[n - 1].line.who == want[n][0] and d.shots[n - 1].line.text == want[n][1], "ch6 shot %d: %s" % [n, want[n][1]])
	ok(d.shots[8].line == null and d.shots[9].line == null, "shots 9 and 10 are wordless")
	if FileAccess.file_exists(VARIANTS):
		var V = JSON.parse_string(FileAccess.get_file_as_string(VARIANTS))
		for hero in V:
			var sk = V[hero].get("skip", {}).get("mountaintop", null)
			if sk is Array:
				ok(d.as_variants.get(hero, {}).get("skip", []) == sk, "%s skips %s in ch6" % [hero, sk])
			for l in V[hero].get("lines", []):
				if l.scene == "mountaintop":
					var got = d.as_variants[hero].lines.filter(func(x): return int(x.shot) == int(l.shot))
					ok(got.size() == 1 and got[0].text == l.text and got[0].who == l.who, "%s ch6 line for shot %d matches" % [hero, int(l.shot)])
				if l.scene == "ch6_hiding":
					var g2: Array = h.as_variants[hero].lines
					ok(g2.size() == 1 and g2[0].text == l.text and int(g2[0].shot) == 15, "%s ch6_hiding line (shot 15) matches" % hero)
					var g3: Array = d.as_variants[hero].lines
					ok(g3.size() == 1 and g3[0].text == l.text and int(g3[0].shot) == 15 and d.as_variants[hero].skip.map(func(x): return int(x)) == [16],
						"%s's ch6 run plays the hiding version (its line in 15, no 16)" % hero)
	# the player reads the locked lines (the story card's own lines are the old card's words: they
	# stay as the fallback when there is no film); the title card takes the card's kicker and title
	for id in ["ch6", "ch6_hiding"]:
		var p = load("res://cine/cine_player.gd").new()
		p.load_scene(id)
		var sd := _scene(id)
		var spoken := []
		for n in p.lines:
			if str(p.lines[n].get("text", "")) != "":
				spoken.append(int(n))
		spoken.sort()
		ok(spoken.size() == (14 if id == "ch6" else 13), "%s: %d spoken shots" % [id, spoken.size()])
		for n in spoken:
			ok(str(p.lines[n].text) == str(sd.shots[n - 1].line.text), "%s shot %d plays the locked line" % [id, n])
		var card: Dictionary = TFStory.card(id)
		ok(str(card.get("kicker", "")) == "Chapter 6" and str(card.get("title", "")) == "Across the Star Bridge", "%s title card words from the story card" % id)
		p.free()

# ------------------------------------------------------------------ voices

func _voices() -> void:
	var d := _scene("ch6")
	for s in d.shots:
		if s.line == null:
			continue
		var path := "res://cine/voice/ch6/%02d.mp3" % int(s.n)
		ok(ResourceLoader.exists(path), "voice clip %s is imported" % path)
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 1.0, "ch6 clip %d has sound (%.2f s)" % [int(s.n), st.get_length() if st else 0.0])
	for hero in d.as_variants:
		for l in d.as_variants[hero].get("lines", []):
			var path := "res://cine/voice/%s.mp3" % l.voice
			ok(ResourceLoader.exists(path) and (load(path) as AudioStream).get_length() > 1.0, "%s variant clip %s is imported" % [hero, path])
	var h := _scene("ch6_hiding")
	for hero in h.as_variants:
		for l in h.as_variants[hero].get("lines", []):
			ok(ResourceLoader.exists("res://cine/voice/%s.mp3" % l.voice), "ch6_hiding %s variant clip %s is imported" % [hero, l.voice])
	ok(ResourceLoader.exists("res://cine/voice/ch6_hiding/15.mp3"), "the hiding line's clip is imported")

# ------------------------------------------------------------------ the film itself

func _film(id: String, hero: String, full: bool) -> void:
	var host := Node.new()
	root.add_child(host)
	var res := [false, false]
	var run := func():
		res[1] = await Arr.play(host, id, {"hero": hero})
		res[0] = true
	run.call()
	var layer: String = Arr.layer_name(id)
	var player: Node = null
	for i in 900:
		await process_frame
		var f := host.get_node_or_null(layer)
		if f and f.get_node_or_null("Cover") == null:
			for n in f.find_children("*", "", true, false):
				if "shots" in n and "_line_on" in n:
					player = n
			if player and player.shots.size() > 0:
				break
	var tag := "%s/%s" % [id, hero]
	ok(player != null, "%s: film builds and lifts its cover" % tag)
	if player == null:
		host.queue_free()
		return
	var shots: Array = player.shots
	var order := []
	for sh in shots:
		order.append(int(sh.get("n", -1)))
	var hiding: bool = id == "ch6_hiding" or hero == "nightwing"
	var want := range(0, 16 if hiding else 17)
	var skip: Array = player.scene_data.get("as_variants", {}).get(hero, {}).get("skip", []).map(func(x): return int(x))
	want = want.filter(func(n): return not n in skip)
	ok(order == want, "%s: shots %s (want %s)" % [tag, order, want])
	for role in ["arthur", "rex", "remy"]:
		var toy: String = {"arthur": "arthur", "rex": "rex", "remy": "roo"}[role]
		ok((player.actor(role) == null) == (toy == hero), "%s: %s is %s" % [tag, role, "your toy" if toy == hero else "on the team"])
	# pacing, and the runtime the player will take (transitions not counted: a floor)
	var total := 0.0
	for sh in shots:
		var n := int(sh.n)
		var c: Dictionary = sh.get("cam", {})
		var move := float(c.get("move", 0.0)) + float(c.get("delay", 0.0))
		var L: Dictionary = player.lines.get(n, {})
		var spoken: bool = str(L.get("text", "")) != "" and sh.get("line", true)
		var end := 0.0
		if spoken:
			var la := float(sh.get("line_at", move + 0.6))
			var ll: float = player._voice_len(n, 3.0)
			var hold := float(sh.get("hold", L.pace.hold_after_s))
			end = la + ll + hold
			ok(la >= move + 0.6 - 0.001, "%s shot %d: camera settles 0.6 s before the line (%.2f >= %.2f)" % [tag, n, la, move + 0.6])
			ok(la >= float(L.pace.settle_s) - 0.001, "%s shot %d: the line waits the script's settle (%.2f >= %.2f)" % [tag, n, la, float(L.pace.settle_s)])
			ok(hold >= float(L.pace.hold_after_s) - 0.001, "%s shot %d: hold never shorter than the script's" % [tag, n])
			ok(ResourceLoader.exists(str(player.voice_files.get(n, ""))), "%s shot %d has a clip (%s)" % [tag, n, player.voice_files.get(n, "")])
			ok(absf(ll - player.style.line_len(n)) < 0.001, "%s shot %d: staging timed to the clip that plays" % [tag, n])
			for cu in sh.get("cuts", []):
				var t := float(cu[0])
				if t < la:
					var cc: Dictionary = cu[1]
					var settle := t + float(cc.get("move", 0.0)) + float(cc.get("delay", 0.0)) + 0.6
					ok(settle <= la + 0.001, "%s shot %d: the cut at %.2f s settles before the line (%.2f <= %.2f)" % [tag, n, t, settle, la])
			for e in sh.get("ev_line", []):
				ok(float(e[0]) >= ll - 0.001, "%s shot %d: line-timed beat at %.2f s waits for the line's end (%.2f)" % [tag, n, float(e[0]), ll])
				ok(float(e[0]) <= ll + hold + 0.001, "%s shot %d: line-timed beat at %.2f s happens before the shot ends" % [tag, n, float(e[0])])
		else:
			ok(str(L.get("text", "")) == "" or n == 0, "%s shot %d: only wordless shots play without their line" % [tag, n])
			end = float(sh.get("len", move + 0.6 + 1.0))
			ok(end >= 2.5, "%s shot %d: a wordless shot holds at least 2.5 s (%.2f)" % [tag, n, end])
			for e in sh.get("ev", []):
				ok(float(e[0]) < end, "%s shot %d: beat at %.2f s inside the shot" % [tag, n, float(e[0])])
		end = maxf(end, float(sh.get("min_len", 0.0)))
		total += end
	var last: Dictionary = shots[shots.size() - 1]
	var ln := int(last.n)
	var lL: Dictionary = player.lines.get(ln, {})
	if str(lL.get("text", "")) != "":
		ok(float(last.get("hold", lL.pace.hold_after_s)) >= 2.0, "%s: the last shot (%d) holds at least 2 s after its line" % [tag, ln])
	else:
		ok(float(last.get("len", 0.0)) >= 3.0, "%s: the wordless last shot holds at least 3 s" % tag)
	ok(total >= MIN_TOTAL, "%s: runs at least %.0f s (%.1f s)" % [tag, MIN_TOTAL, total])
	runtimes[tag] = total
	# every spoken line has its subtitle, word for word: the line the player will show is the
	# scene's (or the hero's variant) text
	var V: Dictionary = player.scene_data.get("as_variants", {}).get(hero, {})
	for sh in shots:
		var n := int(sh.n)
		var L: Dictionary = player.lines.get(n, {})
		if str(L.get("text", "")) == "":
			continue
		var want_text := ""
		for s in player.scene_data.shots:
			if int(s.n) == n and s.line != null:
				want_text = str(s.line.text)
		for l in V.get("lines", []):
			if int(l.shot) == n:
				want_text = str(l.text)
		ok(str(L.text) == want_text, "%s shot %d subtitle is the line word for word" % [tag, n])
	# the cast
	var st = player.style
	ok(st.hero == hero and player.actor("hero") != null, "%s: your toy is in the film" % tag)
	ok(st.giant != null and st.giant.has_model(), "%s: Czernobog the giant is built" % tag)
	ok(st.hiding == hiding, "%s: Czernobog %s" % [tag, "hides (only a shadow)" if hiding else "shows himself"])
	ok((st.wanda == null) == (hero == "witch"), "%s: Wanda chained at the forge (not on her own run)" % tag)
	ok(player.actor("nightwing") == null, "%s: no actor is keyed nightwing (the giant speaks)" % tag)
	if full:
		ok(player.letterbox > 0.99, "Style A letterbox")
		var keys: Array = player.actors.keys()
		ok(keys.has("payne") and keys.has("arthur") and keys.has("remy") and keys.has("chained") and not keys.has("rex"), "the Hunter, Arthur, Remy and chained Wanda as actors, Rex played by your Rex %s" % [keys])
		var remy = player.actor("remy")
		ok(remy != null and remy.height() < 0.7, "Remy is dog-size (%.2f)" % (remy.height() if remy else 0.0))
		ok(st.arena.bridge != null and st.arena.tear != null, "the set has the Star Bridge and the rip in the sky")
		# stage() puts the world where each shot expects it (taps, skips, previews)
		st.stage(13)
		ok(st.arena.bridge_m.get_shader_parameter("lit") < 0.01, "before shot 13 the bridge is dark")
		st.stage(14)
		ok(st.arena.bridge_m.get_shader_parameter("lit") > 0.99, "from shot 14 the bridge is lit")
		st.stage(1)
		# the film never fills the Forge Star itself (board_game._forge_catch does, after)
		var src := FileAccess.get_file_as_string("res://cine/styles/arrival_ch6.gd") + FileAccess.get_file_as_string("res://cine/sets/mountaintop.gd")
		ok(not src.contains("ForgeMeter") and not src.contains("Progress."), "the film never touches the Forge Star or Progress")
		var lights := 0
		for l in player.find_children("*", "Light3D", true, false):
			if (l as Light3D).is_visible_in_tree():
				lights += 1
		ok(lights <= 8, "a phone-sized light count (%d)" % lights)
	# SKIP: ends the film, returns skipped, frees the stage
	await create_timer(0.3).timeout
	player.skip()
	for i in 300:
		await process_frame
		if res[0]:
			break
	ok(res[0] and res[1], "%s: SKIP ends the film" % tag)
	ok(host.get_node_or_null(layer) == null, "%s: film stage freed after SKIP" % tag)
	host.queue_free()
	await process_frame
