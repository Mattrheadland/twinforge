# Headless test: the Finale film ("Every Toy Is Home", cine/arrival.gd + cine/styles/arrival_finale.gd),
# which plays in place of the old finale story card.
#   godot --headless --path godot -s res://tests/test_finale_film.gd
# Checks: the scene data matches the locked script (lines, who, voice, order, pacing) and the
# playing-as variants; every line has an imported voice clip and a word-for-word subtitle; the
# variant swaps and skips; the shots follow the pacing rules (the camera settles before a line,
# line-timed acting waits for the line's end) and the Dec 2 pacing floor (wordless shots hold
# 2.5 s, the last shot holds 2 s after its line, the film runs 43 s or more) for every hero; SKIP
# ends the film and frees it.
extends SceneTree

const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/cutscenes-locked-2026-12-01.json"   # these films are still the v5 cut
const VARIANTS := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/as-variants.json"
const MIN_TOTAL := 43.0
const WORDLESS_MIN := 2.5
const LAST_HOLD := 2.0
const LAST_HOLD_WORDLESS := 3.0
## the locked lines (script Dec 2 2026), pinned so they hold on a machine without the script
const LINES := {3: ["witch", "emma", "Ha! Starlight never did like chains."],
	6: ["pip", "pip", "Is he... shrinking?"],
	7: ["pip", "pip", "Gotcha."],
	8: ["witch", "emma", "There. A real way home. For real this time."],
	9: ["hunter", "hunter", "Home can wait. Somebody has to guard this bridge."],
	10: ["hunter", "hunter", "Fine. You can help."],
	11: ["pip", "pip", "We did it! Every toy is home!"]}
const HEROES := ["rex", "nightwing", "witch", "payne", "roo", "arthur"]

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
	_swaps()
	var only := OS.get_environment("TF_TEST_HEROES")
	var heroes: Array = HEROES if only == "" else Array(only.split(","))
	for i in heroes.size():
		await _film(heroes[i], i == 0)
	print("finale film: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

# ------------------------------------------------------------------ data vs the locked script

func _data() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/finale.json"))
	ok(d is Dictionary and d.id == "finale" and d.plays_at_card == "finale", "finale.json is the finale scene at card finale")
	ok(d.shots.size() == 11, "eleven shots (%d)" % d.shots.size())
	for i in d.shots.size():
		ok(int(d.shots[i].n) == i + 1, "shot %d in order" % (i + 1))
	for n in LINES:
		var ln = d.shots[n - 1].line
		ok(ln is Dictionary and ln.who == LINES[n][0] and ln.voice == LINES[n][1] and ln.text == LINES[n][2], "shot %d line (%s): %s" % [n, LINES[n][0], LINES[n][2]])
	for n in [1, 2, 4, 5]:
		ok(d.shots[n - 1].line == null, "shot %d is wordless" % n)
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var src: Dictionary = {}
		for s in L.scenes:
			if s.id == "finale":
				src = s
		ok(src.shots.size() == d.shots.size(), "same shot count as the locked script")
		for i in mini(src.shots.size(), d.shots.size()):
			var a: Dictionary = src.shots[i]
			var b: Dictionary = d.shots[i]
			ok(int(a.n) == int(b.n), "shot %d numbered as locked" % (i + 1))
			if a.line == null:
				ok(b.line == null, "shot %d wordless, as locked" % (i + 1))
			else:
				ok(b.line != null and a.line.text == b.line.text and a.line.who == b.line.who and a.line.voice == b.line.voice and a.line.say_as == b.line.say_as,
					"shot %d line matches the locked script" % (i + 1))
			ok(a.pace == b.pace, "shot %d pacing matches the locked script" % (i + 1))
		for k in ["est_seconds", "min_seconds"]:
			if src.has(k):
				ok(float(src[k]) == float(d.get(k, -1)), "%s matches (%s)" % [k, src[k]])
	else:
		print("(locked script not on this machine: data checked against the pinned lines only)")
	ok(float(d.get("min_seconds", 0)) >= MIN_TOTAL, "the scene asks for at least 43 s")
	if FileAccess.file_exists(VARIANTS):
		var V = JSON.parse_string(FileAccess.get_file_as_string(VARIANTS))
		for hero in V:
			var mine: Dictionary = d.as_variants.get(hero, {})
			for l in V[hero].get("lines", []):
				if l.scene != "finale":
					continue
				var hit := false
				for g in mine.get("lines", []):
					# (our "voice" is the clip's path under cine/voice, as in ch1.json; the locked file names the voice)
					hit = hit or (int(g.shot) == int(l.shot) and g.text == l.text and g.who == l.who and g.say_as == l.say_as)
				ok(hit, "%s playing-as line for shot %d matches" % [hero, int(l.shot)])
			var vs = V[hero].get("skip", {})
			var locked_skip: Array = _ints(vs.get("finale", []) if vs is Dictionary else [])
			ok(_ints(mine.get("skip", [])) == locked_skip, "%s skips %s in the finale, as locked" % [hero, locked_skip])
	# the story card stays the board's fallback and its title words
	var card: Dictionary = TFStory.card("finale")
	ok(str(card.get("title", "")) == "Every Toy Is Home", "story card title is Every Toy Is Home")

func _ints(a) -> Array:
	var out := []
	for x in a:
		out.append(int(x))
	return out

# ------------------------------------------------------------------ voices

func _voices() -> void:
	var clips := []
	for n in LINES:
		clips.append("res://cine/voice/finale/%02d.mp3" % n)
	clips.append("res://cine/voice/finale/06_nightwing.mp3")
	clips.append("res://cine/voice/finale/08_witch.mp3")
	for path in clips:
		ok(ResourceLoader.exists(path), "voice clip %s is imported" % path)
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 0.6, "%s has sound (%.2f s)" % [path.get_file(), st.get_length() if st else 0.0])

## the playing-as swaps: Czernobog hears "Is it... shrinking? Pop!", Wanda hears Pip say shot 8
func _swaps() -> void:
	var want := {"rex": {6: "Is he... shrinking?", 8: "There. A real way home. For real this time."},
		"nightwing": {6: "Is it... shrinking? Pop!", 8: "There. A real way home. For real this time."},
		"witch": {6: "Is he... shrinking?", 8: "The TwinForge made you a way home. For real this time."},
		"payne": {6: "Is he... shrinking?", 9: "Home can wait. Somebody has to guard this bridge."}}
	var clip := {"nightwing": {6: "res://cine/voice/finale/06_nightwing.mp3"}, "witch": {8: "res://cine/voice/finale/08_witch.mp3"}}
	for hero in want:
		var p = load("res://cine/cine_player.gd").new()
		p.load_scene("finale")
		var vf := {}
		for n in p.lines:
			if str(p.lines[n].text) != "":
				vf[n] = "res://cine/voice/finale/%02d.mp3" % int(n)
		p.voice_files = vf
		Pro._swap_lines(p, hero)
		for n in want[hero]:
			ok(p.lines[n].text == want[hero][n], "%s run: shot %d says \"%s\" (%s)" % [hero, n, want[hero][n], p.lines[n].text])
			var c: String = clip.get(hero, {}).get(n, "res://cine/voice/finale/%02d.mp3" % n)
			ok(p.voice_files[n] == c, "%s run: shot %d plays %s" % [hero, n, c.get_file()])
		if hero == "witch":
			ok(p.lines[8].who == "pip", "Wanda's run: Pip says shot 8")
		p.free()
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/finale.json"))
	ok(_ints(Arr.skip_for(d, "nightwing")) == [7], "Czernobog's run skips the jar (shot 7)")
	ok(_ints(Arr.skip_for(d, "witch")) == [2, 3], "Wanda's run skips her own rescue (shots 2, 3)")
	ok(Arr.skip_for(d, "payne") == [] and Arr.skip_for(d, "rex") == [], "the Hunter and everyone else see every shot")

# ------------------------------------------------------------------ the film itself

func _film(hero: String, full: bool) -> void:
	var host := Node.new()
	root.add_child(host)
	var res := [false, false]
	var run := func():
		res[1] = await Arr.play(host, "finale", {"hero": hero})
		res[0] = true
	run.call()
	var layer: String = Arr.layer_name("finale")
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
	ok(player != null, "%s: film builds and lifts its cover" % hero)
	if player == null:
		host.queue_free()
		return
	var shots: Array = player.shots
	var skip: Array = _ints(Arr.skip_for(player.scene_data, hero))
	var want_order := []
	for n in range(1, 12):
		if not n in skip:
			want_order.append(n)
	var order := []
	for sh in shots:
		order.append(int(sh.get("n", -1)))
	ok(order == want_order, "%s: shots %s (want %s)" % [hero, order, want_order])
	ok(player.style.hero == hero and player.actor("hero") != null, "%s: your toy is in the film" % hero)
	# every spoken shot plays its clip and shows its words, word for word
	var total := 0.0
	var lens := {}
	for sh in shots:
		var n := int(sh.n)
		var L: Dictionary = player.lines.get(n, {})
		var pace: Dictionary = L.get("pace", {})
		var c: Dictionary = sh.get("cam", {})
		var move := float(c.get("move", 0.0)) + float(c.get("delay", 0.0))
		var text := str(L.get("text", "")) if sh.get("line", true) else ""
		var dur := 0.0
		if text != "":
			var vf: String = player.voice_files.get(n, "")
			ok(vf != "" and ResourceLoader.exists(vf), "%s: shot %d has a clip (%s)" % [hero, n, vf])
			var la := float(sh.get("line_at", move + float(pace.get("settle_s", 0.6))))
			ok(la >= move + 0.6 - 0.001, "%s: shot %d camera settles 0.6 s before the line (%.2f >= %.2f)" % [hero, n, la, move + 0.6])
			var ll: float = player._voice_len(n, float(pace.get("speak_est_s", 3.0)))
			var hold := float(sh.get("hold", pace.get("hold_after_s", 1.0)))
			ok(hold >= float(pace.get("hold_after_s", 1.0)) - 0.001, "%s: shot %d holds at least the script's %.1f s" % [hero, n, float(pace.get("hold_after_s", 1.0))])
			dur = maxf(la + ll + hold, float(sh.get("min_len", 0.0)))
			for e in sh.get("ev_line", []):
				ok(float(e[0]) >= ll - 0.001, "%s: shot %d line-timed beat at %.2f waits for the line's end (%.2f)" % [hero, n, float(e[0]), ll])
			for cu in sh.get("cuts", []):
				var t := float(cu[0])
				if t < la:
					var cc: Dictionary = cu[1]
					var settle := t + float(cc.get("move", 0.0)) + float(cc.get("delay", 0.0)) + 0.6
					ok(settle <= la + 0.001, "%s: shot %d cut at %.2f settles before the line (%.2f <= %.2f)" % [hero, n, t, settle, la])
			# the subtitle the film shows is the line, word for word
			var sub_root := Control.new()
			player.add_child(sub_root)
			var nm: String = player.NAMES.get(str(L.who), str(L.who).to_upper())
			player.style.make_sub(player, sub_root, nm, text, str(L.who))
			var words := []
			for lb in sub_root.find_children("*", "Label", true, false):
				words.append((lb as Label).text)
			ok(text in words, "%s: shot %d subtitle reads \"%s\" (%s)" % [hero, n, text, words])
			if str(L.who) == "hunter":
				ok("THE HUNTER" in words, "%s: shot %d names the real Hunter (%s)" % [hero, n, words])
			sub_root.free()
			if sh == shots[shots.size() - 1]:
				ok(hold >= LAST_HOLD, "%s: last shot holds %.2f s after its line (>= %.1f)" % [hero, hold, LAST_HOLD])
		else:
			dur = maxf(float(sh.get("len", move + 0.6 + 1.0)), float(sh.get("min_len", 0.0)))
			ok(dur >= WORDLESS_MIN, "%s: wordless shot %d holds %.2f s (>= %.1f)" % [hero, n, dur, WORDLESS_MIN])
			if sh == shots[shots.size() - 1]:
				ok(dur >= LAST_HOLD_WORDLESS, "%s: last (wordless) shot runs %.2f s" % [hero, dur])
		lens[n] = snappedf(dur, 0.01)
		total += dur
	print("%s: shot lengths %s, total %.1f s" % [hero, lens, total])
	ok(total >= MIN_TOTAL, "%s: the film runs %.1f s (>= %.0f)" % [hero, total, MIN_TOTAL])
	if full:
		ok(player.letterbox > 0.99, "Style A letterbox")
		var st = player.style
		ok(st.gloom != null and st.summit_set != null and st.box != null and st.mont.size() == 4, "the four stages are built (summit, the Gloom, home, four worlds)")
		ok(st.zoo != null and st.riders.size() == 21, "the Gloom Zoo has a toy in every cage (%d)" % st.riders.size())
		ok(st.giant != null and st.gz_root.scale.x <= 1.0, "Czernobog is on the bridge")
		var ncuts := 0
		for sh in shots:
			ncuts += sh.get("cuts", []).size() + sh.get("cuts_after_line", []).size()
		ok(ncuts >= 15, "shot variety: %d cutaways and set-up changes inside shots" % ncuts)
	# SKIP: ends the film, returns skipped, frees the stage
	await create_timer(0.4).timeout
	player.skip()
	for i in 300:
		await process_frame
		if res[0]:
			break
	ok(res[0] and res[1], "%s: SKIP ends the film (returned %s, skipped %s)" % [hero, res[0], res[1]])
	ok(host.get_node_or_null(layer) == null, "%s: film stage freed after SKIP" % hero)
	host.queue_free()
	await process_frame
