# Headless test: "Wanda's Message" (the big reveal; cine/styles/arrival_lore_wanda.gd with the
# shack set cine/sets/wanda_shack.gd and the Gloom from the opening), which plays in place of
# the lore_wanda story card.
#   godot --headless --path godot -s res://tests/test_lore_wanda_film.gd
# Checks: the scene data matches the locked script and the playing-as lines; every spoken line
# (and every playing-as swap) has an imported voice clip; then for every hero kind (a toy, Remy,
# Wanda, the Hunter, Czernobog) the film builds, plays the right shots in order, keeps the pacing
# rules (the camera settles 0.6 s before a line, line-timed acting waits for the line's end,
# holds never shorter than the script's), wires each line to its clip, names the speakers on
# screen (not Czernobog on his own run), runs at least the script's 83 s, and SKIP (held) ends
# it and frees the stage. One run is tapped through a line at a time: every subtitle reads its
# line word for word and the last tap ends the film as watched. Two aborts free the film while
# its set is still building.
extends SceneTree

const ID := "lore_wanda"
const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/cutscenes-locked-2026-12-01.json"   # these films are still the v5 cut
const VARIANTS := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/as-variants.json"
const MIN_S := 83.0
const LAYER_NAME := "ArrivalFilm_lore_wanda"   # Arrival.layer_name(ID) (not named here: cine/arrival.gd needs the autoloads)

var WandaPlay   # tools/lore_wanda_play.gd, loaded at run time (the film code uses the autoloads)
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
	WandaPlay = load("res://tools/lore_wanda_play.gd")
	_data()
	_voices()
	for hero in ["rex", "roo", "witch", "payne", "nightwing"]:
		await _film(str(hero))
	await _tap_through("rex")
	await _abort(1)
	await _abort(6)
	print("lore_wanda film: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

# ------------------------------------------------------------------ data vs the locked script

func _data() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/lore_wanda.json"))
	ok(d is Dictionary and d.id == ID and d.scene == "wanda_message" and d.plays_at_card == ID, "lore_wanda.json is wanda_message at card lore_wanda")
	ok(float(d.get("est_seconds", 0)) >= MIN_S, "scene est is the script's 83 s")
	ok(d.shots.size() == 14, "14 shots")
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var src: Dictionary = {}
		for s in L.scenes:
			if s.id == "wanda_message":
				src = s
		ok(src.shots.size() == 14, "locked scene has 14 shots")
		for i in src.shots.size():
			var a: Dictionary = src.shots[i]
			var b: Dictionary = d.shots[i]
			ok(int(a.n) == int(b.n) and int(b.n) == i + 1, "shot %d in order" % (i + 1))
			var la = a.get("line")
			var lb = b.get("line")
			if la is Dictionary:
				ok(lb is Dictionary and la.text == lb.text and la.who == lb.who and la.voice == lb.voice and la.say_as == lb.say_as, "shot %d line matches the locked script" % (i + 1))
			else:
				ok(not (lb is Dictionary), "shot %d has no line, as locked" % (i + 1))
			ok(a.pace == b.pace, "shot %d pacing matches" % (i + 1))
	else:
		print("(locked script not on this machine: data checked against itself only)")
	if FileAccess.file_exists(VARIANTS):
		var V = JSON.parse_string(FileAccess.get_file_as_string(VARIANTS))
		var want := 0
		for hero in V:
			for l in V[hero].get("lines", []):
				if str(l.scene) != "wanda_message":
					continue
				want += 1
				var hit := false
				for g in d.as_variants.get(hero, {}).get("lines", []):
					if int(g.shot) == int(l.shot) and str(g.text) == str(l.text) and str(g.who) == str(l.who) \
							and str(g.voice) == "lore_wanda/%02d_%s" % [int(l.shot), str(hero)]:
						hit = true
				ok(hit, "%s playing-as line for shot %d matches, with its own clip" % [str(hero), int(l.shot)])
			var sk = V[hero].get("skip", {})
			if sk is Dictionary and sk.has("wanda_message"):
				var mine: Array = d.as_variants.get(hero, {}).get("skip", [])
				ok(mine == sk.wanda_message, "%s skips shots %s, as locked" % [str(hero), str(sk.wanda_message)])
		ok(want == 11, "eleven playing-as swaps touch this scene (%d)" % want)
	# every line fits one subtitle box (no paging needed)
	var all: Array = []
	for s in d.shots:
		if s.get("line") is Dictionary:
			all.append(str(s.line.text))
	for hero in d.as_variants:
		for l in d.as_variants[hero].get("lines", []):
			all.append(str(l.text))
	for t in all:
		ok(str(t).length() <= 100, "fits one subtitle box: %s" % t)

# ------------------------------------------------------------------ voices

func _voices() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/lore_wanda.json"))
	var paths: Array = []
	for s in d.shots:
		if s.get("line") is Dictionary:
			paths.append("res://cine/voice/lore_wanda/%02d.mp3" % int(s.n))
	for hero in d.as_variants:
		for l in d.as_variants[hero].get("lines", []):
			paths.append("res://cine/voice/%s.mp3" % str(l.voice))
	ok(paths.size() == 22, "22 clips: 11 story lines and 11 playing-as swaps (%d)" % paths.size())
	for path in paths:
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 1.0, "clip %s is imported and has sound (%.2f s)" % [path, st.get_length() if st else 0.0])

# ------------------------------------------------------------------ the film, per hero

func _find_player(host: Node) -> Node:
	var f: Node = host.get_node_or_null(LAYER_NAME)
	if f == null or f.get_node_or_null("Cover") != null:
		return null
	for n in f.find_children("*", "", true, false):
		if "shots" in n and "_line_on" in n:
			return n
	return null

func _sub_text(player: Node) -> String:
	var best := ""
	for l in player._sub_root.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion() and str(l.text).length() > best.length():
			best = str(l.text)
	return best

func _sub_labels(player: Node, who: String, text: String) -> Array:
	var root := Control.new()
	player.style.make_sub(player, root, str(player.NAMES.get(who, who.to_upper())), text, who)
	var out: Array = []
	for l in root.find_children("*", "Label", true, false):
		out.append(str(l.text))
	root.free()
	return out

func _film(hero: String) -> void:
	var host := Node.new()
	root.add_child(host)
	var res := [false, false]
	var run := func():
		res[1] = await WandaPlay.play(host, {"hero": hero})
		res[0] = true
	run.call()
	var player: Node = null
	for i in 900:
		await process_frame
		player = _find_player(host)
		if player:
			break
	ok(player != null, "%s: film builds and lifts its cover" % hero)
	if player == null:
		host.queue_free()
		return
	var shots: Array = player.shots
	var order: Array = []
	for sh in shots:
		order.append(int(sh.get("n", -1)))
	var want: Array = [1, 2, 8, 9, 10, 11, 12, 13, 14] if hero == "witch" else [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
	ok(order == want, "%s: shots %s" % [hero, str(order)])
	ok(player.style.hero == hero and player.actor("hero") != null, "%s: your toy is in the film" % hero)
	ok((player.actor("witch") != null) == (hero != "witch"), "%s: Wanda is at the forge unless you are her" % hero)
	ok((player.actor("remy") != null) == (hero != "roo"), "%s: one Remy" % hero)
	ok(player.letterbox > 0.99, "%s: Style A letterbox" % hero)
	var total := 0.0
	var ncuts := 0
	for sh in shots:
		var n: int = int(sh.n)
		var c: Dictionary = sh.get("cam", {})
		var move: float = float(c.get("move", 0.0)) + float(c.get("delay", 0.0))
		var spoken: bool = player.lines.has(n) and str(player.lines[n].get("text", "")) != ""
		if spoken:
			var la: float = float(sh.get("line_at", move + 0.6))
			ok(la >= move + 0.6 - 0.001, "%s shot %d: camera settles 0.6 s before the line (%.2f >= %.2f)" % [hero, n, la, move + 0.6])
			for cu in sh.get("cuts", []):
				var cc: Dictionary = cu[1]
				var t: float = float(cu[0])
				if t < la:
					var settle: float = t + float(cc.get("move", 0.0)) + float(cc.get("delay", 0.0)) + 0.6
					ok(settle <= la + 0.001, "%s shot %d: the cut at %.2f s settles before the line (%.2f <= %.2f)" % [hero, n, t, settle, la])
			var ll: float = player.style.line_len(n)
			for e in sh.get("ev_line", []):
				ok(float(e[0]) >= ll - 0.001, "%s shot %d: line-timed beat at %.2f s waits for the line's end (%.2f)" % [hero, n, float(e[0]), ll])
			var hold: float = float(sh.get("hold", 0.0))
			ok(hold >= float(player.lines[n].pace.hold_after_s) - 0.001, "%s shot %d: hold %.2f is never shorter than the script's" % [hero, n, hold])
			var vf: String = str(player.voice_files.get(n, ""))
			ok(vf != "" and ResourceLoader.exists(vf), "%s shot %d plays its clip (%s)" % [hero, n, vf])
			total += la + ll + hold
		else:
			ok(float(sh.get("len", 0.0)) >= float(sh.get("min_len", 0.0)), "%s shot %d: a picture-only shot runs its length" % [hero, n])
			total += float(sh.get("len", 0.0))
		ncuts += sh.get("cuts", []).size() + sh.get("cuts_after_line", []).size()
	# the script's pacing floor (Dec 2): the last shot holds 2 s after its line before the board;
	# a wordless action shot holds at least 2.5 s
	var last: Dictionary = shots[shots.size() - 1]
	ok(int(last.n) == 14 and float(last.get("hold", 0.0)) >= 2.0, "%s: the last shot holds %.1f s after its line (2 s floor)" % [hero, float(last.get("hold", 0.0))])
	for sh in shots:
		if not (player.lines.has(int(sh.n)) and str(player.lines[int(sh.n)].get("text", "")) != ""):
			ok(float(sh.get("len", 0.0)) >= 2.5 + 0.6, "%s shot %d: a wordless shot holds at least 2.5 s after it settles" % [hero, int(sh.n)])
	if hero != "witch":
		ok(total >= MIN_S, "%s: runs at least %.0f s (%.1f s)" % [hero, MIN_S, total])
		ok(ncuts >= 5, "%s: cutaways inside shots (%d)" % [hero, ncuts])
	print("%s: %d shots, about %.1f s" % [hero, shots.size(), total])
	# the playing-as lines and their clips
	if hero == "payne":
		ok(str(player.lines[4].text).begins_with("The Shadow Hunter took me") and str(player.voice_files[4]).ends_with("/04_payne.mp3"), "Hunter run: Wanda says Shadow Hunter")
	if hero == "nightwing":
		ok(str(player.lines[7].text) == "And remember. He never keeps a promise." and str(player.voice_files[7]).ends_with("/07_nightwing.mp3"), "Czernobog run: nobody names him in shot 7")
		var lab: Array = _sub_labels(player, "nightwing", "Who... are you talking to, witch?")
		ok(not "CZERNOBOG" in lab, "Czernobog run: his own line shows no name %s" % str(lab))
	if hero == "witch":
		ok(str(player.lines[8].text) == "Who... is watching me?" and str(player.voice_files[8]).ends_with("/08_witch.mp3"), "Wanda run: Czernobog asks who is watching")
		ok(str(player.lines[1].text) == "Your shadow popped. Look, the cauldron!", "Wanda run: Pip talks to her")
	if hero == "rex":
		var lab2: Array = _sub_labels(player, "witch", "Dearies!")
		ok("WICKED WANDA" in lab2 and "Dearies!" in lab2, "speaker named over the words %s" % str(lab2))
		var lab3: Array = _sub_labels(player, "nightwing", "Who...")
		ok("CZERNOBOG" in lab3, "Czernobog named on a toy's run %s" % str(lab3))
	# SKIP held: ends the film, returns skipped, frees the stage
	await create_timer(0.6).timeout
	player._skip.button_down.emit()
	for i in 400:
		await process_frame
		if res[0]:
			break
	ok(res[0] and res[1], "%s: holding SKIP ends the film (returned %s, skipped %s)" % [hero, res[0], res[1]])
	ok(host.get_node_or_null(LAYER_NAME) == null, "%s: film stage freed after SKIP" % hero)
	host.queue_free()
	await process_frame

# ------------------------------------------------------------------ a tap at a time

func _tap(player: Node) -> void:
	player._skip.button_down.emit()
	await process_frame
	player._skip.button_up.emit()

func _tap_through(hero: String) -> void:
	var host := Node.new()
	root.add_child(host)
	var res := [false, true]
	var run := func():
		res[1] = await WandaPlay.play(host, {"hero": hero})
		res[0] = true
	run.call()
	var player: Node = null
	var seen: Array = []
	var shown: Dictionary = {}
	var frames := 0
	var next_tap := 0.0
	while not res[0] and frames < 60000:
		await process_frame
		frames += 1
		if player == null:
			player = _find_player(host)
			continue
		if not is_instance_valid(player):
			continue
		var n: int = int(player._shot.get("n", 0))
		if n > 0 and not n in seen:
			seen.append(n)
		var t: float = player._t
		if player._line_on and not player._line_done and player._sub_root.get_child_count() > 0 and t > player._line_at + 0.35:
			if not shown.has(n):
				var full: String = str(player.lines[n].text)
				shown[n] = _sub_text(player)
				ok(str(shown[n]) == full, "shot %d: the subtitle is the line word for word (\"%s\")" % [n, str(shown[n])])
		# tap once each line has shown (or once a picture-only shot has played a moment)
		var ready: bool = shown.has(n) or (not player.lines.has(n) and t > 1.2) or (player.lines.has(n) and not player._line_on and t > 0.8)
		var now: float = Time.get_ticks_msec() / 1000.0
		if ready and now >= next_tap:
			next_tap = now + 0.45
			await _tap(player)
	ok(res[0] and not res[1], "tapping a line at a time plays to the end, as watched (skipped %s)" % res[1])
	ok(seen.size() == 14, "every shot came up (%s)" % str(seen))
	var spoken := 0
	for n in shown:
		spoken += 1
	ok(spoken == 11, "all 11 lines showed their subtitles (%d)" % spoken)
	host.queue_free()
	await process_frame

# ------------------------------------------------------------------ aborts

func _abort(frame: int) -> void:
	var host := Node.new()
	root.add_child(host)
	var done := [false, false]
	var run := func():
		done[1] = await WandaPlay.play(host, {"hero": "rex"})
		done[0] = true
	run.call()
	for i in frame:
		await process_frame
	var f: Node = host.get_node_or_null(LAYER_NAME)
	if f:
		f.free()
	for i in 120:
		await process_frame
	ok(host.get_node_or_null(LAYER_NAME) == null, "abort at frame %d: the film is gone and the late build stopped (returned %s)" % [frame, done[0]])
	host.queue_free()
	await process_frame
