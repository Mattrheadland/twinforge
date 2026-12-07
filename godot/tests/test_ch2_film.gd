# Headless test: the Chapter 2 arrival film ("The Castle", cine/styles/arrival_ch2.gd on
# cine/sets/castle_night.gd), which plays in place of the ch2 story card.
#   godot --headless --path godot -s res://tests/test_ch2_film.gd
# Checks: the scene data matches the locked script (lines, who, order, pacing, playing-as lines);
# the film's spoken lines are the story card's (every hero's version); every line has an imported
# voice clip and each playing-as swap its own; the shots follow the pacing rules (the camera
# settles before a line, nothing starts mid-move, line-timed acting waits for the line's end);
# every hero variant builds (Young Arthur, Czernobog giant, the Galactic Hunter against his Shadow
# Hunter, Remy) with the right cast; the Shadow Twins wear the villain look with glowing eyes;
# SKIP ends the film and frees it.
extends SceneTree

const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/cutscenes-locked-2026-12-01.json"   # these films are still the v5 cut
const VARIANTS := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/as-variants.json"
const STYLE := "res://cine/styles/arrival_ch2.gd"
const ID := "ch2"
const SPOKEN := [3, 4, 6, 7]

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
	ok(Arr.has_film(ID), "ch2 is wired in Arrival.FILMS (the port lead adds it on merge)")
	for hero in ["rex", "arthur", "nightwing", "payne", "roo"]:
		await _film(hero, hero == "rex")
	print("ch2 film: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

# ------------------------------------------------------------------ data vs the locked script

func _data() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/ch2.json"))
	ok(d is Dictionary and d.id == ID and d.plays_at_card == ID, "ch2.json is the ch2 scene at card ch2")
	ok(d.shots.size() == 7, "seven shots")
	for i in d.shots.size():
		ok(int(d.shots[i].n) == i + 1, "shot %d in order" % (i + 1))
		var spoken: bool = d.shots[i].line != null
		ok(spoken == ((i + 1) in SPOKEN), "shot %d %s" % [i + 1, "is spoken" if spoken else "is wordless"])
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var src: Dictionary = {}
		for s in L.scenes:
			if s.id == ID:
				src = s
		ok(src.shots.size() == 7, "seven shots, as locked")
		for i in src.shots.size():
			var a: Dictionary = src.shots[i]
			var b: Dictionary = d.shots[i]
			ok(int(a.n) == int(b.n), "shot %d matches the locked numbering" % (i + 1))
			if a.get("line") != null:
				ok(a.line.text == b.line.text and a.line.who == b.line.who and a.line.voice == b.line.voice and a.line.get("say_as", a.line.text) == b.line.say_as, "shot %d line matches the locked script" % (i + 1))
			ok(a.pace == b.pace, "shot %d pacing matches" % (i + 1))
	else:
		print("(locked script not on this machine: data checked against itself only)")
	if FileAccess.file_exists(VARIANTS):
		var V = JSON.parse_string(FileAccess.get_file_as_string(VARIANTS))
		var want := 0
		for hero in V:
			for l in V[hero].get("lines", []):
				if l.scene == ID:
					want += 1
					var hit := false
					for g in d.as_variants.get(hero, {}).get("lines", []):
						hit = hit or (g.text == l.text and int(g.shot) == int(l.shot) and g.voice == "%s/%02d_%s" % [ID, int(l.shot), hero])
					ok(hit, "%s playing-as line for shot %d matches, with its own clip" % [hero, int(l.shot)])
		ok(want == 6, "six playing-as lines touch ch2 (Arthur 1, Czernobog 2, Galactic Hunter 3): %d" % want)
	# the film's spoken lines are the story card's (after its narrator line), in every hero's version
	var card: Dictionary = TFStory.card(ID)
	ok(str(card.get("kicker", "")) == "Chapter 2" and str(card.get("title", "")) == "The Castle", "title card words from the story card")
	for hero in ["rex", "arthur", "nightwing", "payne"]:
		var p = load("res://cine/cine_player.gd").new()
		p.load_scene(ID)
		p.voice_files = _vf(p)
		Pro._swap_lines(p, hero)
		var cl: Array = card.get("lines", [])
		if hero != "rex" and card.get("as", {}).has(hero):
			cl = card.as[hero]
		var spoken: Array = cl.filter(func(l): return str(l.who) != "narrator")
		ok(spoken.size() == 4, "%s card has four spoken lines" % hero)
		for k in mini(4, spoken.size()):
			var n: int = SPOKEN[k]
			ok(p.lines[n].text == spoken[k].text and p.lines[n].who == spoken[k].who, "%s: shot %d says the card's line (%s)" % [hero, n, p.lines[n].text])
		p.free()

func _vf(p) -> Dictionary:
	var vf := {}
	for n in p.lines:
		if str(p.lines[n].text) != "":
			vf[n] = "res://cine/voice/%s/%02d.mp3" % [ID, int(n)]
	return vf

# ------------------------------------------------------------------ voices

func _voices() -> void:
	for n in SPOKEN:
		var path := "res://cine/voice/%s/%02d.mp3" % [ID, n]
		ok(ResourceLoader.exists(path), "voice clip %s is imported" % path)
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 1.0, "clip %d has sound (%.2f s)" % [n, st.get_length() if st else 0.0])
	for v in ["07_arthur", "04_nightwing", "06_nightwing", "03_payne", "04_payne", "06_payne"]:
		ok(ResourceLoader.exists("res://cine/voice/%s/%s.mp3" % [ID, v]), "playing-as clip %s is imported" % v)
	var p = load("res://cine/cine_player.gd").new()
	p.load_scene(ID)
	p.voice_files = _vf(p)
	Pro._swap_lines(p, "payne")
	ok(p.voice_files[3].ends_with("/03_payne.mp3") and p.voice_files[4].ends_with("/04_payne.mp3") and p.voice_files[6].ends_with("/06_payne.mp3"), "Galactic Hunter run: shots 3, 4 and 6 swap to their own clips")
	ok(p.voice_files[7].ends_with("/07.mp3"), "Galactic Hunter run: shot 7 keeps the story clip")
	p.free()

# ------------------------------------------------------------------ the film itself

## Arrival.play's own steps, straight to this style (so the film is checked before it's in FILMS)
func _play_direct(host: Node, hero: String) -> bool:
	var stg = Pro.stage(host, Arr.layer_name(ID), 80)
	await process_frame
	if Pro.gone(stg):
		return true
	var player = load("res://cine/cine_player.gd").new()
	stg.vp.add_child(player)
	player.load_scene(ID)
	var st = load(STYLE).new()
	st.hero = hero
	st.scene_id = ID
	player.style = st
	await st.build(player)
	if Pro.gone(stg, player):
		return true
	Pro._swap_lines(player, hero)
	var list: Array = Pro._filter(st.shots(player), st, player, {"hero": hero, "skip_shots": Arr.skip_for(player.scene_data, hero)})
	return await Pro.run(stg, player, list)

func _film(hero: String, full: bool) -> void:
	var host := Node.new()
	root.add_child(host)
	var res := [false, false]
	var run := func():
		res[1] = await _play_direct(host, hero)
		res[0] = true
	run.call()
	var layer: String = Arr.layer_name(ID)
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
	var st = player.style
	var shots: Array = player.shots
	var order := []
	for sh in shots:
		order.append(int(sh.get("n", -1)))
	ok(order == [1, 2, 3, 4, 5, 6, 7], "%s: seven shots in script order %s" % [hero, order])
	var want_hero: String = hero
	ok(st.hero == want_hero and player.actor("hero") != null, "%s: your toy is in the film" % hero)
	var keys: Array = player.actors.keys()
	keys.sort()
	var want_keys := ["hero", "payne", "pip", "roo", "shadow_arthur"] if hero != "roo" else ["hero", "payne", "pip", "shadow_arthur"]
	ok(keys == want_keys, "%s: cast is your toy, Pip, the Hunter, Arthur's Shadow Twin%s %s" % [hero, "" if hero == "roo" else " and Remy", keys])
	ok(is_equal_approx(st.HH, {"nightwing": 3.0, "roo": 1.25, "payne": 1.7}.get(hero, 1.45)), "%s: your toy's size in the castle (%.2f)" % [hero, st.HH])
	if hero == "nightwing":
		ok(player.actor("hero").height() > player.actor("payne").height() * 1.5, "Czernobog is giant next to the Hunter")
	if hero == "roo":
		ok(player.actor("hero").height() < player.actor("payne").height() * 0.85, "Remy is dog-size")
	# the Shadow Twins: the villain overlay on every part, glowing eyes on the head bone
	ok(_villain(player.actor("shadow_arthur")), "%s: the Arthur in the door is a villain Shadow Twin" % hero)
	var ae: Array = st.arthur_eyes
	ok(ae.size() == 2 and ae.all(func(e): return e.get_parent() is BoneAttachment3D and e.get_parent().bone_name == "head"), "%s: Arthur's Shadow Twin has two glowing eyes on its head bone" % hero)
	ok(_villain(player.actor("payne")) == (hero == "payne"), "%s: the Hunter is %s" % [hero, "his Shadow Twin" if hero == "payne" else "himself (not a shadow)"])
	ok(is_equal_approx(st.ship.dark, 1.0 if hero == "payne" else 0.0), "%s: the ship is %s" % [hero, "glossy-dark" if hero == "payne" else "his own"])
	ok(st.cape != null and st.eyes != null and st.radio != null, "%s: the Hunter has his cape, visor glow and wrist radio" % hero)
	ok(st.cages.size() == 3 and st.crane != null and st.search != null and st.ext != null, "%s: crane, three cages, searchlight and the castle from outside" % hero)
	ok(st.ext_frost.size() >= 4 and st.yard_frost.size() >= 4, "%s: the Hunter's frost on the walls, outside and in" % hero)
	ok(player.letterbox > 0.99, "%s: Style A letterbox" % hero)
	if full:
		_pacing(player)
	# SKIP: ends the film, returns skipped, frees the stage
	await create_timer(0.6).timeout
	player.skip()
	for i in 300:
		await process_frame
		if res[0]:
			break
	ok(res[0] and res[1], "%s: SKIP ends the film (returned %s, skipped %s)" % [hero, res[0], res[1]])
	ok(host.get_node_or_null(layer) == null, "%s: film stage freed after SKIP" % hero)
	host.queue_free()
	await process_frame

func _villain(a: Node) -> bool:
	if a == null:
		return false
	var any := false
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is PlaneMesh or mi.mesh is QuadMesh or mi.mesh is SphereMesh or _in_fx(mi):
			continue
		var om = (mi as MeshInstance3D).material_overlay
		if not (om is ShaderMaterial and om.shader != null and om.shader.resource_path == "res://cine/shaders/shadow_villain.gdshader"):
			return false
		any = true
	return any

## the eye glows and the radio lamp (not the toy's body)
func _in_fx(n: Node) -> bool:
	var q := n.get_parent()
	for i in 2:
		if q == null:
			return false
		if str(q.name) in ["GlowEyes", "EyeGlow", "Radio"]:
			return true
		q = q.get_parent()
	return false

func _pacing(player) -> void:
	var shots: Array = player.shots
	var total := 0.0
	var ncuts := 0
	for sh in shots:
		var n := int(sh.n)
		var c: Dictionary = sh.get("cam", {})
		var move := float(c.get("move", 0.0)) + float(c.get("delay", 0.0))
		if not (n in SPOKEN):
			ok(float(sh.get("len", 0)) >= 3.6, "wordless shot %d runs at least its locked 3.6 s (%.1f)" % [n, float(sh.get("len", 0))])
			total += float(sh.get("len", 0))
		else:
			var la := float(sh.get("line_at", move + 0.6))
			ok(la >= move + 0.6 - 0.001, "shot %d: camera settles 0.6 s before the line (%.2f >= %.2f)" % [n, la, move + 0.6])
			ok(player.voice_files.get(n, "") == "res://cine/voice/%s/%02d.mp3" % [ID, n], "shot %d plays its clip" % n)
			var ll: float = player.style.line_len(n)
			total += la + ll + float(sh.get("hold", 0.0))
			for e in sh.get("ev_line", []):
				ok(float(e[0]) >= ll - 0.001, "shot %d: line-timed beat at %.2f s waits for the line's end (%.2f)" % [n, float(e[0]), ll])
			ok(float(sh.get("hold", 0.0)) >= float(player.lines[n].pace.hold_after_s), "shot %d: hold is never shorter than the script's" % n)
		var la2 := float(sh.get("line_at", INF))
		for cu in sh.get("cuts", []):
			ncuts += 1
			var cc: Dictionary = cu[1]
			var t := float(cu[0])
			if t < la2:
				var settle := t + float(cc.get("move", 0.0)) + float(cc.get("delay", 0.0)) + 0.6
				ok(settle <= la2 + 0.001, "shot %d: the cut at %.2f s settles before the line (%.2f <= %.2f)" % [n, t, settle, la2])
		ncuts += sh.get("cuts_after_line", []).size()
	# Dec 2 pacing floor (locked HANDOFF): the last shot holds at least 2 s after its line before
	# the board comes back; wordless action shots at least 2.5 s
	var last: Dictionary = shots[shots.size() - 1]
	ok(float(last.get("hold", 0.0)) >= 2.0, "last shot holds at least 2 s after its line (%.1f)" % float(last.get("hold", 0.0)))
	for sh in shots:
		if not (int(sh.n) in SPOKEN):
			ok(float(sh.get("len", 0)) >= 2.5, "wordless shot %d holds at least 2.5 s" % int(sh.n))
	ok(ncuts >= 10, "shot variety: %d cutaways and set-up changes inside shots" % ncuts)
	ok(total >= 35.0, "runs at least the locked 35 s (%.1f s)" % total)
	print("ch2 runtime estimate: %.1f s" % total)
