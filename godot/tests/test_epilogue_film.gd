# Headless test: the Epilogue film ("Morning", cine/arrival.gd + cine/styles/arrival_epilogue.gd +
# cine/sets/bedroom_morning.gd), which plays in place of the epilogue story card.
#   godot --headless --path godot -s res://tests/test_epilogue_film.gd
# Checks: the scene data matches the locked script (five shots, Emma's and Pip's lines, pacing, the
# Czernobog run's empty jar is action only); both voiced lines have imported clips; the pacing
# rules (camera settles before a line, line-timed acting waits for its end, no-line shots run their
# hold); the morning set (a sunrise sky in the window, birds, the little door built and hidden
# until shot 4, the jar on the bookcase top); the cast for each hero (every box toy home, yours
# among them, Wanda at the forge, a new toy on the anvil that isn't you, Tiny Czernobog in the jar
# except when you are Czernobog); Pip smaller than the toys; SKIP ends the film and frees it.
extends SceneTree

const SCENE := "epilogue"
const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/cutscenes-locked-2026-12-01.json"   # these films are still the v5 cut

var Arr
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
	_data()
	_voices()
	ok(Arr.has_film(SCENE), "epilogue is registered as a film (Arrival.FILMS) with its data")
	for hero: String in ["rex", "roo", "witch", "payne", "nightwing"]:
		await _film(hero)
	print("epilogue film: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

# ------------------------------------------------------------------ data vs the locked script

func _data() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/epilogue.json"))
	ok(d is Dictionary and d.id == SCENE and d.plays_at_card == SCENE, "epilogue.json is the epilogue scene at card epilogue")
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var src: Dictionary = {}
		for s in L.scenes:
			if s.id == SCENE:
				src = s
		ok(src.shots.size() == 5 and d.shots.size() == 5, "five shots, as locked")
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
	var l1 = d.shots[0].line
	ok(l1 is Dictionary and l1.who == "narrator" and l1.voice == "emma" and l1.text == "In the morning, every toy was home.", "shot 1: Emma's line as locked")
	var l4 = d.shots[3].line
	ok(l4 is Dictionary and l4.who == "pip" and l4.voice == "pip" and l4.text == "Psst. A new door. More worlds are waiting!", "shot 4: Pip's line as locked")
	ok(d.shots[1].line == null and d.shots[2].line == null and d.shots[4].line == null, "shots 2, 3 and 5 have no line")
	var nv: Dictionary = d.as_variants.get("nightwing", {})
	ok(nv.get("lines", []).is_empty() and nv.get("skip", []).is_empty(), "the Czernobog run swaps no line and skips no shot")
	ok(nv.get("action", []).size() == 1 and int(nv.action[0].shot) == 3, "the Czernobog run changes only shot 3's action (the empty jar)")
	var card: Dictionary = TFStory.card(SCENE)
	ok(str(card.get("kicker", "")) == "Epilogue" and str(card.get("title", "")) == "Morning", "title card words from the story card")

# ------------------------------------------------------------------ voices and sounds

func _voices() -> void:
	for n: int in [1, 4]:
		var path := "res://cine/voice/epilogue/%02d.mp3" % n
		ok(ResourceLoader.exists(path), "voice clip %s is imported" % path)
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 1.0, "clip %d has sound (%.2f s)" % [n, st.get_length() if st else 0.0])
	for path: String in ["res://cine/audio/birds_morning.mp3", "res://cine/audio/sting_tiny.mp3", "res://cine/audio/sting_end.mp3"]:
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 1.0, "%s is imported and has sound" % path)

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
	ok(order == [1, 2, 3, 4, 5], "[%s] five shots in script order %s" % [hero, order])
	if hero == "rex":
		_pacing(player, shots)
		_check_room(st)
		_framing(st, shots)
	# the cast: every box toy home, yours among them (Spooky Tree too: "every toy was home")
	var keys: Array = player.actors.keys()
	var box_ids := ["rex", "roo", "jackknife", "crookhook", "rockfish", "wolfgang", "tree", "witch"]
	for id: String in box_ids:
		if st._can(id):
			ok(keys.has(id), "[%s] %s is home in the toy box" % [hero, id])
	ok(keys.has(hero) and st.hero_a == player.actor(hero), "[%s] your toy is in the box" % hero)
	ok(not keys.has("hero"), "[%s] no second copy of your toy" % hero)
	ok(st.wanda != null and st.wanda == player.actor("witch"), "[%s] Wanda is at the forge" % hero)
	ok(st.new_toy != null and st.new_id != hero and not box_ids.has(st.new_id), "[%s] a brand new toy on the anvil (%s), not you and not a box toy" % [hero, st.new_id])
	if st.new_toy:
		ok(st.new_toy.height() < st.wanda.height(), "[%s] the new toy is small on the anvil" % hero)
	_new_toy_rule(st, hero)
	# no crowding: every toy on its own spot, a toy's width apart (your toy too, where it has one)
	var spots := []
	for id in st.toys:
		if st.toys[id] != st.wanda:
			spots.append([id, st._id_at(id)])
	var close := []
	for i in spots.size():
		for j in range(i + 1, spots.size()):
			if (spots[i][1] as Vector3).distance_to(spots[j][1]) < 0.6:
				close.append("%s/%s" % [spots[i][0], spots[j][0]])
	ok(close.is_empty(), "[%s] every toy in the box has room (too close: %s)" % [hero, close])
	if hero == "nightwing":
		ok(st.tiny == null and not keys.has("tiny_czernobog"), "[nightwing] the jar is empty when you are Czernobog")
		ok(st.glint_jar != null, "[nightwing] the empty jar has its purple glint")
	else:
		ok(st.tiny != null and keys.has("tiny_czernobog"), "[%s] Tiny Czernobog is in the jar" % hero)
		ok(st.tiny_eye.size() == 1 and st.tiny_eye[0].get_parent() is BoneAttachment3D and st.tiny_eye[0].get_parent().bone_name == "head", "[%s] one glowing eye on Tiny Czernobog's head bone" % hero)
		ok(st.tiny.height() < 0.6, "[%s] Tiny Czernobog fits the jar (%.2f m)" % [hero, st.tiny.height()])
	# Pip stays smaller than the toys
	ok(st.pip.scale.x <= 0.55, "[%s] Pip at half size (scale %.2f)" % [hero, st.pip.scale.x])
	ok(st.sleeper != null and not st.sleeper.arm.visible, "[%s] the kid is never shown (only the quilt)" % hero)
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

## The brand new toy on the anvil must read as NEW: a roster toy the player hasn't met in any
## cutscene (every film in Arrival.FILMS, and the opening), never your own toy. When every roster
## toy has already been on screen (as now: the Finale's group shot has them all), the film keeps
## its first pick from NEW_TOYS that loads and isn't you.
func _new_toy_rule(st, hero: String) -> void:
	ok(st.new_id != "" and st.new_id != hero, "[%s] the new toy is not your toy (%s)" % [hero, st.new_id])
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
	var roster: Array = d.get("roster", []) if d is Dictionary else []
	ok(roster.size() >= 10, "the toy roster loads (%d toys)" % roster.size())
	var srcs := ["res://cine/prologue.gd", "res://cine/styles/style_v5_film.gd", "res://cine/styles/style_v5.gd"]
	for id in Arr.FILMS:
		if id != SCENE and not srcs.has(Arr.FILMS[id]):
			srcs.append(Arr.FILMS[id])
	var met := {}
	for path in srcs:
		var src := FileAccess.get_file_as_string(path)
		for r in roster:
			if src.contains("\"%s\"" % r):
				met[r] = true
	var unseen := []
	for r in roster:
		if not met.has(r) and r != hero and st._can(r):
			unseen.append(r)
	if not unseen.is_empty():
		ok(unseen.has(st.new_id), "[%s] the new toy (%s) is one the player hasn't met in a film (unseen: %s)" % [hero, st.new_id, unseen])
	else:
		var want := ""
		for id in st.NEW_TOYS:
			if id != hero and st._can(id) and not st.toys.has(id):
				want = id
				break
		ok(st.new_id == want, "[%s] every roster toy has been in a film already: the new toy keeps the first NEW_TOYS pick (%s)" % [hero, want])

## The second tester's framing notes (Dec 2), kept true: the sunrise opener is all window (the
## toy-box lid hidden for it, the camera inside the room under the window, the block castle out of
## frame), Roo and Spooky Tree inside the box-wide opening.
func _framing(st, shots: Array) -> void:
	var s1: Dictionary = shots[0]
	s1.setup.call()
	ok(not st.box.lid.visible, "shot 1: the toy-box lid is out of the sunrise")
	var c1: Dictionary = s1.cam
	var lid_x: float = st.BOX_AT.x + 4.6   # the lid's right edge (the box is 8.9 wide)
	ok(c1.from.pos.z < -6.0 and c1.from.pos.x > lid_x + 0.5, "shot 1: the camera stands past the box, under the window (%s)" % c1.from.pos)
	ok(_in_view(c1.from.pos, c1.from.look, c1.from.fov, st.WIN + Vector3(0.67, -0.95, 0.0), 2.0), "shot 1: the low sun is in the frame")
	# the block castle's red roof (bedroom.gd _fortress: about (7.66, 3.6..4.7, -8.0)) stays out
	for q in [Vector3(7.0, 4.6, -8.0), Vector3(6.4, 4.0, -8.4)]:
		ok(not _in_view(c1.from.pos, c1.from.look, c1.from.fov, q, -3.0) and not _in_view(c1.to.pos, c1.to.look, c1.to.fov, q, -3.0), "shot 1: the castle's roofs stay out of the frame (%s)" % q)
	var s2: Dictionary = shots[1]
	s2.setup.call()
	ok(st.box.lid.visible, "shot 2: the lid is back (open) for the toy box")
	var c2: Dictionary = s2.cam
	for id in ["roo", "tree"]:
		var a = st.toys.get(id)
		if a == null:
			continue
		var at: Vector3 = st._id_at(id) + Vector3(0, a.height() * 0.5, 0)
		ok(_in_view(c2.from.pos, c2.from.look, c2.from.fov, at, 9.0), "shot 2: %s is well inside the box-wide opening" % id)
	# Spooky Tree out of the back wall's shade and turned to the box-wide camera (its glowing face
	# reads), clear of the forge plinth (centre box (-1.7, -0.4), step out to 1.56), and out of
	# the forge close-up
	var tr = st.toys.get("tree")
	if tr:
		var tp: Vector3 = st._id_at("tree") - st.BOX_AT
		ok(tp.z > -0.2, "shot 2: Spooky Tree stands forward, out of the back wall's shade (z %.2f)" % tp.z)
		ok(Vector2(tp.x + 1.7, tp.z + 0.4).length() > 1.56 + 0.15, "shot 2: Spooky Tree clear of the forge plinth's step")
		var fwd := Vector3(cos(tr.yaw), 0, -sin(tr.yaw))
		var to_cam: Vector3 = c2.from.pos - tr.at
		to_cam.y = 0.0
		ok(rad_to_deg(fwd.angle_to(to_cam.normalized())) < 40.0, "shot 2: Spooky Tree faces the box-wide camera (%.0f deg off)" % rad_to_deg(fwd.angle_to(to_cam.normalized())))
		for e in s2.ev:
			if absf(float(e[0]) - 5.4) < 0.001:
				e[1].call()
		ok(not tr.visible, "shot 2: Spooky Tree steps out of the forge close-up (its branch poked into the corner)")

## `q` inside a camera's frame (16:9, the letterbox's 0.75 of the height), with `margin` degrees
## to spare (a negative margin: a little outside still counts as out)
func _in_view(pos: Vector3, look: Vector3, fov: float, q: Vector3, margin: float) -> bool:
	var f := (look - pos).normalized()
	var r := f.cross(Vector3.UP).normalized()
	var u := r.cross(f)
	var d := q - pos
	var z := d.dot(f)
	if z <= 0.0:
		return false
	var hv := rad_to_deg(atan(tan(deg_to_rad(fov) * 0.5) * 0.75))
	var hh := rad_to_deg(atan(tan(deg_to_rad(fov) * 0.5) * 16.0 / 9.0))
	var ax := rad_to_deg(atan(absf(d.dot(r)) / z))
	var ay := rad_to_deg(atan(absf(d.dot(u)) / z))
	return ax < hh - margin and ay < hv - margin

func _check_room(st) -> void:
	var a = st.arena
	ok(a.sky != null and a.sky.get_meta("keep", false), "a sunrise sky in the window, kept out of the web merge")
	ok(a.birds.size() >= 3, "birds to cross the window (%d)" % a.birds.size())
	ok(a.door != null and not a.door.visible, "the little door is hidden until shot 4")
	var dz: float = a.DOOR_AT.z
	ok(dz > -9.82 and dz < -9.7, "the little door stands on the back wall, just proud of the skirting (z %.2f)" % dz)
	ok(a.DOOR_AT.x > -6.8 and a.DOOR_AT.x < -5.3, "the door stands between the bed and the toy box")
	a.door_show(1.0)
	a.door_glow(1.0)
	ok(a.door.visible and a.door_light.light_energy > 1.0, "door_show/door_glow bring it up with its light")
	a.door_show(0.0)
	a.door_glow(0.0)
	ok(not a.door.visible and a.door_light.light_energy < 0.01, "and take it away again")
	var j: Vector3 = a.JAR_AT
	ok(j.y > 5.6 and j.y < 6.2, "the jar stands on the bookcase top (%.2f m up)" % j.y)
	ok(st.jar != null and st.jar.global_position.distance_to(j) < 0.01, "the jar is on its mark")
	ok(st.arena.env.tonemap_exposure >= 1.1 and st.arena.env.ambient_light_energy >= 0.7, "a bright morning (exposure %.2f)" % st.arena.env.tonemap_exposure)

func _pacing(player, shots: Array) -> void:
	var ncuts := 0
	for sh in shots:
		var n := int(sh.n)
		var c: Dictionary = sh.get("cam", {})
		var move := float(c.get("move", 0.0)) + float(c.get("delay", 0.0))
		ncuts += sh.get("cuts", []).size() + sh.get("cuts_after_line", []).size()
		if str(player.lines.get(n, {}).get("text", "")) == "" or sh.get("line", true) == false:
			ok(float(sh.get("len", 0)) >= 3.0, "shot %d (no line) runs at least 3 s" % n)
			ok(float(sh.get("len", 0)) >= float(player.lines[n].pace.get("hold_after_s", 0.0)), "shot %d runs at least its script hold" % n)
			continue
		var la := float(sh.get("line_at", move + 0.6))
		var settle_need := move + 0.6
		# a cut before the line resets the settle: the last pre-line cut must settle 0.6 s before it
		for cu in sh.get("cuts", []):
			var t := float(cu[0])
			var cc: Dictionary = cu[1]
			if t < la:
				settle_need = maxf(settle_need if t < move else 0.0, t + float(cc.get("move", 0.0)) + float(cc.get("delay", 0.0)) + 0.6)
		ok(la >= settle_need - 0.001, "shot %d: the camera settles 0.6 s before the line (%.2f >= %.2f)" % [n, la, settle_need])
		ok(player.voice_files.get(n, "") == "res://cine/voice/epilogue/%02d.mp3" % n, "shot %d plays its clip" % n)
		var ll: float = player.style.line_len(n)
		for e in sh.get("ev_line", []):
			ok(float(e[0]) >= ll - 0.001, "shot %d: line-timed beat at %.2f s waits for the line's end (%.2f)" % [n, float(e[0]), ll])
		ok(float(sh.get("hold", 0.0)) >= float(player.lines[n].pace.hold_after_s), "shot %d: hold is never shorter than the script's" % n)
		for e in sh.get("ev", []):
			ok(float(e[0]) < la + 0.001, "shot %d: start-timed beat at %.2f s lands before the line (%.2f)" % [n, float(e[0]), la])
	ok(ncuts >= 3, "shot variety: %d cutaways inside shots" % ncuts)
	var total := 0.0
	for sh in shots:
		var n := int(sh.n)
		if sh.get("line", true) == false or str(player.lines.get(n, {}).get("text", "")) == "":
			total += float(sh.get("len", 0.0))
		else:
			total += float(sh.line_at) + player.style.line_len(n) + float(sh.hold)
	ok(total >= 21.0 and total <= 44.0, "film runs %.1f s (locked minimum 21 s, no more than 44 s)" % total)
