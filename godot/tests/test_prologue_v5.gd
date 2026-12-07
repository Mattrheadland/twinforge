# Headless test: the opening film on the locked v5 script (cine/data/prologue_v5.json,
# cine/styles/style_v5.gd), Dec 2 2026: 37 shots, Czernobog shown, the Gloom.
#   godot --headless --path godot -s res://tests/test_prologue_v5.gd
# Checks the data against the locked script, the voice clips for every spoken shot, the grown-up
# run swaps and skips (Remy picture 28; Wanda skips 29-30 with her Pip lines on 33-34; the Hunter
# skips 11-14; Czernobog skips the opener 1-3), and which shots each run plays.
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

const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/cutscenes-locked-2026-12-01.json"   # v5 as locked (the locked file is V6 now)

func _fresh():
	var p = load("res://cine/cine_player.gd").new()
	p.load_scene("prologue_v5")
	var st = load("res://cine/styles/style_v5.gd")
	for n in st.V5_SPOKEN:
		p.voice_files[n] = st.V5_VOICE % n
	return p

## the shot numbers a run plays, from a full list of 1..37 (what Prologue._filter keeps)
func _plays(hero: String) -> Array:
	var Pro = load("res://cine/prologue.gd")
	var p = _fresh()
	var fake := {"hero": hero}
	var list := []
	for n in range(1, 38):
		list.append({"n": n})
	var Fake = load("res://tests/test_prologue_v5.gd").FakeStyle
	var fs = Fake.new()
	fs.hero = hero
	var keep: Array = Pro._filter(list, fs, p, fake)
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
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/prologue_v5.json"))
	ok(d is Dictionary and d.shots.size() == 37, "v5 data has 37 shots")
	var nums := []
	for s in d.shots:
		nums.append(int(s.n))
	ok(nums == range(1, 38), "shots numbered 1 to 37 in order")
	# the copy matches the locked script, word for word, when the project files are mounted
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var sc: Dictionary = {}
		for s in L.scenes:
			if s.id == "prologue":
				sc = s
		var same: bool = sc.shots.size() == d.shots.size()
		for i in mini(sc.shots.size(), d.shots.size()):
			var a = sc.shots[i].get("line")
			var b = d.shots[i].get("line")
			if (a == null) != (b == null) or (a != null and (str(a.text) != str(b.text) or str(a.who) != str(b.who))):
				same = false
				print("  differs at shot ", i + 1)
		ok(same, "every line matches the locked v5 script")
	# the story logic the tester checks
	var by := {}
	for s in d.shots:
		by[int(s.n)] = s
	ok(str(by[3].line.text) == "Its light keeps me out. So my hunter will open the door.", "shot 3: his light-keeps-me-out line")
	ok(str(by[22].action).contains("steaming"), "shot 22: his hand steams in the starlight")
	ok(str(by[24].action).contains("shadows") and str(by[24].action).contains("rip"), "shot 24: the toys' shadows sucked into the rip")
	ok(str(by[35].line.text).contains("Star Shards"), "shot 35 says Star Shards")
	ok(str(by[11].camera).begins_with("Hard cut"), "shot 11 is the script's hard cut to deep space")
	# every spoken shot has its clip
	var p = _fresh()
	var spoken := []
	for s in d.shots:
		if s.get("line") != null:
			spoken.append(int(s.n))
	var st = load("res://cine/styles/style_v5.gd")
	ok(spoken == st.V5_SPOKEN, "style_v5 voices exactly the spoken shots")
	for n in spoken:
		ok(ResourceLoader.exists(p.voice_files[n]), "clip for shot %d (%s)" % [n, p.voice_files[n]])
	ok(p.lines[12].who == "nightwing" and p.lines[12].text == "Bring me... the star.", "shot 12: Czernobog on the radio")
	ok(p.lines[13].who == "hunter" and p.lines[16].who == "hunter", "shots 13 and 16: the Hunter")
	# grown-up swaps
	var Pro = load("res://cine/prologue.gd")
	var w = _fresh()
	Pro._swap_lines(w, "witch")
	ok(w.lines[33].text == "Ow. Hi! I'm Pip. The last spark off your anvil!", "Wanda run shot 33 line")
	ok(w.lines[34].text.begins_with("Everyone's gone. But you're still here, Wanda!"), "Wanda run shot 34 line")
	ok(w.voice_files[33] == "res://cine/voice/v5/p33w.mp3" and w.voice_files[34] == "res://cine/voice/v5/p34w.mp3", "Wanda run uses the w clips")
	ok(ResourceLoader.exists(w.voice_files[33]) and ResourceLoader.exists(w.voice_files[34]), "the w clips exist")
	ok(w.lines[35].text == p.lines[35].text, "Wanda run keeps shot 35")
	w.free()
	for hero in ["rex", "roo", "payne", "nightwing", "arthur", "crookhook"]:
		var q = _fresh()
		Pro._swap_lines(q, hero)
		ok(q.lines[33].text == p.lines[33].text and q.voice_files[33] == p.voice_files[33], hero + " keeps the story's Pip lines")
		q.free()
	ok(str(d.as_variants.roo.action[0].shot) == "28" or int(d.as_variants.roo.action[0].shot) == 28, "Remy run picture change on shot 28")
	# which shots each run plays
	var all := range(1, 38)
	ok(_plays("rex") == all, "a Rex run plays all 37")
	var wv := _plays("witch")
	ok(not 29 in wv and not 30 in wv and wv.size() == 35, "a Wanda run skips 29 and 30")
	var hv := _plays("payne")
	ok(not 11 in hv and not 14 in hv and 15 in hv and 16 in hv and hv.size() == 33, "a Hunter run skips 11 to 14")
	var cv := _plays("nightwing")
	ok(not 1 in cv and not 3 in cv and 4 in cv and cv.size() == 34, "a Czernobog run skips the opener 1 to 3")
	ok(_plays("roo") == all, "a Remy run plays all 37 (picture change only)")
	p.free()
	# the preview links
	var cs := FileAccess.get_file_as_string("res://cine/cine_screen.gd")
	ok(cs.contains('"entrance":') and cs.contains('part.get("from", 10)') and cs.contains('part.get("to", 16)'), "?cine=entrance is v5 shots 10 to 16")
	# the full film (style_v5_film.gd on top of the entrance in style_v5.gd): which shots are
	# built, the Gloom set hook for shot 19, the rip left open at the bridge's far end
	var pro_src := FileAccess.get_file_as_string("res://cine/prologue.gd")
	ok(pro_src.contains('STYLE_V5 := "res://cine/styles/style_v5_film.gd"'), "the v5 option plays style_v5_film.gd")
	var film := FileAccess.get_file_as_string("res://cine/styles/style_v5_film.gd")
	var ent := FileAccess.get_file_as_string("res://cine/styles/style_v5.gd")
	ok(film.begins_with("##") and film.contains('extends "res://cine/styles/style_v5.gd"'), "style_v5_film extends the entrance")
	var built := []
	var rx := RegEx.new()
	rx.compile('S\\.append\\(\\{"n": (\\d+)')
	for src in [film, ent]:
		for m in rx.search_all(src):
			built.append(int(m.get_string(1)))
	built.sort()
	ok(built == range(4, 38), "v5 shots 4 to 37 are built (1 to 3 come from the Gloom set)")
	ok(film.contains('const GLOOM_SET := "res://cine/sets/gloom.gd"') and film.contains("build_gloom_view(gloom_stage)") and film.contains("func gloom_view() -> bool"), "shot 19 has the Gloom set hook (build_gloom_view)")
	var ww := FileAccess.get_file_as_string("res://cine/shaders/world_window.gdshader")
	ok(ww.contains("uniform float far_rip") and film.contains("gloom_set_far_rip(1.0)"), "the rip stays open at the Star Bridge's far end (seen through the door)")
	ok(film.contains("rip.zip") and film.contains("rip.scar"), "shot 31: the rip over the box zips shut into a scar")
	ok(film.contains("hand.steam = 1.0"), "shot 22: the hand steams")
	ok(film.contains("s.fly_to(rip.at("), "shot 24: the peeled shadows fly into the rip")
	ok(film.contains("k in SAFE or k == hero"), "shot 24: never the hero's or a starter's shadow")
	var rs := FileAccess.get_file_as_string("res://cine/shaders/gloom_rip.gdshader")
	ok(rs.contains("no colour") and not rs.contains("purple"), "the rip is colourless (only the forge glow and the eyes)")
	ok(film.contains("func jar_pop()") and not film.contains("jar.pop("), "shot 18: the jar pops with no cloud (the air cracks instead)")
	ok(film.contains("func _cut_inside_box(") and film.contains("_clear_box_floor()"), "the bedroom's floor clutter never pokes up through the toy box")
	# letter blocks: only curated words, never a cycling letter run that could spell something
	var td := FileAccess.get_file_as_string("res://cine/sets/toybox_dress.gd")
	var words_ok := not td.contains("TWINFORGESTAR")
	var wre := RegEx.new()
	wre.compile('Vector3\\([^)]*\\), "([A-Z0-9]+)", [0-9.]+\\]')
	var nw := 0
	for m in wre.search_all(td):
		nw += 1
		words_ok = words_ok and m.get_string(1) in ["ABC", "PIP", "TOY", "FUN", "123", "STAR"]
	ok(words_ok and nw >= 5, "the toy box's letter stacks each spell a curated word (ABC, PIP, TOY, FUN, 123, STAR)")
	var bed := FileAccess.get_file_as_string("res://scenes/battle/arenas/bedroom.gd")
	var ore := RegEx.new()
	ore.compile('const ORDER := "([A-Z0-9]+)"')
	var om := ore.search(bed)
	var cubes_ok := om != null
	if om:
		var o := om.get_string(1)
		for i in o.length():
			cubes_ok = cubes_ok and not (o[i] in "AEIOUY") and ((i % 2 == 0) == (o[i] < "0" or o[i] > "9"))
	ok(cubes_ok, "the shelf cubes are letter and number pairs with no vowels (no run can spell a word)")
	ok(film.contains("func _doorways()") and film.contains("_doorways()"), "shot 27: the portals are small doorways in painted frames")
	# how the safe toys get to the kid (tester notes, Dec 2 15:55 UTC); tools/pillow_probe.tscn
	# plays 27 and 32 for five heroes and checks every toy's place frame by frame
	ok(str(by[27].action).contains("over the rim of the toy box") and str(by[27].action).contains("pillow") and str(by[27].sound).contains("bump-bump-bump"), "shot 27 data: the blast flips the starters onto the pillow (bump-bump-bump)")
	ok(str(by[32].action).contains("lie where they landed") and str(by[32].action).contains("rolls over and hugs"), "shot 32 data: they lie where they landed; the kid rolls over and hugs them")
	ok(film.contains("flip_out(a, ") and film.contains("drop_in(i, DROP") and film.contains("func land_state()"), "shot 27: the toys flip out of the box and drop onto the pillow")
	ok(film.contains("tween_method(kid_pose, kid_k, 1.0") and film.contains("land_state(),"), "shot 32: starts where they landed, then the kid rolls over into the hug")
	ok(film.contains('wanda_on_pillow = hero == "witch"') and film.contains("if not wanda_on_pillow:\n\t\t\t\tput(w, WANDA_AT"), "a Wanda run never leaves her at the forge after the Boom")
	ok(film.contains("const ROSTER := {") and film.contains("_bed(i).size = float(ROSTER.get(bed_ids[i]"), "the toys on the bed keep their roster sizes (one scale of the box)")
	ok(FileAccess.file_exists("res://tools/pillow_probe.tscn"), "the pillow probe is there")
	print("prologue v5: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
