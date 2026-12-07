# Headless test: the opening film on the V6 short cut (cine/data/prologue_v6.json,
# cine/styles/style_v6_film.gd), Dec 7 2026: 23 shots re-cut from v5's pictures, 2:00 at most.
#   godot --headless --path godot -s res://tests/test_prologue_v6.gd
# Checks the data against the writer's locked file, a clip for every spoken shot and grown-up
# line, that only one segment of each shot speaks, which shots each run plays, the board still
# plays it, and the film's length (Matt, Dec 6: "We need them to be high-quality short and impactful").
extends SceneTree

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

const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/prologue_v6-2026-12-07.json"

func _fresh():
	var p = load("res://cine/cine_player.gd").new()
	p.load_scene("prologue_v6")
	var st = load("res://cine/styles/style_v6_film.gd")
	for n in st.V6_SPOKEN:
		p.voice_files[n] = st.V6_VOICE % n
	return p

func _plays(hero: String) -> Array:
	var Pro = load("res://cine/prologue.gd")
	var p = _fresh()
	var list := []
	for n in range(1, 24):
		list.append({"n": n})
	var fs = FakeStyle.new()
	fs.hero = hero
	var keep: Array = Pro._filter(list, fs, p, {"hero": hero})
	p.free()
	var ns := []
	for s in keep:
		ns.append(int(s.n))
	return ns

class FakeStyle:
	var hero := "rex"
	func jump_state(_n: int) -> void:
		pass

func _main() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/prologue_v6.json"))
	ok(d is Dictionary and d.shots.size() == 23, "v6 data has 23 shots")
	var nums := []
	for s in d.shots:
		nums.append(int(s.n))
	ok(nums == range(1, 24), "shots numbered 1 to 23 in order")
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var same: bool = L.shots.size() == d.shots.size()
		for i in mini(L.shots.size(), d.shots.size()):
			if JSON.stringify(L.shots[i]) != JSON.stringify(d.shots[i]):
				same = false
				print("  differs at shot ", i + 1)
		ok(same, "every shot matches the writer's locked V6 file")
		ok(JSON.stringify(L.as_variants.payne.skip) == JSON.stringify(d.as_variants.payne.skip), "the grown-up skips are the writer's")
	var spoken := []
	for s in d.shots:
		if s.get("line") != null:
			spoken.append(int(s.n))
	var st = load("res://cine/styles/style_v6_film.gd")
	ok(spoken == st.V6_SPOKEN, "style_v6 voices exactly the spoken shots")
	var p = _fresh()
	for n in spoken:
		ok(ResourceLoader.exists(p.voice_files[n]), "clip for shot %d (%s)" % [n, p.voice_files[n]])
	var Pro = load("res://cine/prologue.gd")
	for hero in ["nightwing", "witch"]:
		var q = _fresh()
		Pro._swap_lines(q, hero)
		for l in d.as_variants[hero].get("lines", []):
			var n := int(l.shot)
			ok(q.lines[n].text == str(l.text), "%s run shot %d line" % [hero, n])
			ok(q.voice_files[n] == "res://cine/voice/%s.mp3" % l.voice and str(l.voice).begins_with("v6/") and ResourceLoader.exists(q.voice_files[n]), "%s run shot %d clip (%s)" % [hero, n, l.voice])
		q.free()
	p.free()
	ok(_plays("rex") == range(1, 24), "a Rex run plays all 23")
	var cv := _plays("nightwing")
	ok(not 1 in cv and not 2 in cv and cv.size() == 21, "a Czernobog run skips 1 and 2")
	var hv := _plays("payne")
	ok(not 3 in hv and not 4 in hv and hv.size() == 21, "a Hunter run skips 3 and 4")
	var wv := _plays("witch")
	ok(not 16 in wv and wv.size() == 22, "a Wanda run skips 16")
	# the board and the long cut
	var pro_src := FileAccess.get_file_as_string("res://cine/prologue.gd")
	ok(pro_src.contains('STYLE_V6 := "res://cine/styles/style_v6_film.gd"') and pro_src.contains('"prologue_v6"'), "the v5 option now plays the V6 short cut")
	ok(pro_src.contains('str(o.get("cut", "")) == "v5"'), "the long v5 cut is still reachable (cut: v5)")
	var film := FileAccess.get_file_as_string("res://cine/styles/style_v6_film.gd")
	ok(film.begins_with("##") and film.contains('extends "res://cine/styles/style_v5_film.gd"'), "style_v6_film re-cuts style_v5_film")
	ok(film.contains('if hero != "payne":'), "no ship lands on a Hunter run (shot 7)")
	# the built film: every V6 shot is there, only one segment of each speaks, nothing too long
	var Player = load("res://cine/cine_player.gd")
	for hero in ["rex", "payne", "witch", "nightwing", "roo"]:
		var host := Node.new()
		root.add_child(host)
		var pl = Player.new()
		host.add_child(pl)
		pl.load_scene("prologue_v6")
		var s6 = load("res://cine/styles/style_v6_film.gd").new()
		s6.hero = hero
		s6.remy_on_pillow = hero == "roo"
		pl.style = s6
		await s6.build(pl)
		Pro._swap_lines(pl, hero)
		var list: Array = Pro._filter(s6.shots(pl), s6, pl, {})
		var seen := {}
		var speaks := {}
		var total := 0.0
		for sh in list:
			var n := int(sh.n)
			seen[n] = true
			var L: Dictionary = pl.lines.get(n, {})
			var talk: bool = str(L.get("text", "")) != "" and sh.get("line", true)
			if talk:
				speaks[n] = int(speaks.get(n, 0)) + 1
				total += float(sh.get("line_at", 0.6)) + pl._voice_len(n, 3.0) + float(sh.get("hold", 1.0))
			else:
				total += float(sh.get("len", 2.0))
			ok(str(sh.get("tag", "")).begins_with("v5 "), "%s: shot %d says which v5 shot it came from" % [hero, n])
			# every timed event fires before its segment ends (events past the end never run)
			var c: Dictionary = sh.get("cam", {})
			var la := float(sh.get("line_at", float(c.get("move", 0.0)) + float(sh.get("settle", 0.6))))
			var end: float = la + pl._voice_len(n, 3.0) + float(sh.get("hold", 1.0)) if talk else float(sh.get("len", 2.0))
			end = maxf(end, float(sh.get("min_len", 0.0)))
			var late := []
			for e in sh.get("ev", []):
				if float(e[0]) >= end:
					late.append(snappedf(float(e[0]), 0.01))
			if talk:
				for e in sh.get("ev_line", []):
					if la + float(e[0]) >= end:
						late.append("line+%.2f" % float(e[0]))
			ok(late.is_empty(), "%s: shot %d (%s) events all fire before it ends at %.2f %s" % [hero, n, sh.tag, end, str(late)])
		var want := _plays(hero)
		ok(seen.keys().size() == want.size(), "%s: every shot it should play is built (%d)" % [hero, want.size()])
		var once := true
		for n in speaks:
			once = once and speaks[n] == 1
		ok(once, "%s: each spoken shot speaks once" % hero)
		ok(total <= 117.0, "%s: the film runs %.1f s, under 2:00 with the fades" % [hero, total])
		host.queue_free()
		await process_frame
	print("passed %d, failed %d" % [passed, failed])
	quit(1 if failed else 0)
