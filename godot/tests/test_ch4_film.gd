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
# Dec 2 render review (kept true): the pacing floor (wordless set-ups hold 2.5 s, the last shot
# holds 2 s after its line); clear sight lines from the telephoto and the over-the-shoulder to the
# window (the porch rail is broken there); Pip small and soft on the shoulder; Shadow Wanda's eyes
# on her face, dark until they flare; the green cracks show only once the shutters are shut; the
# night lit enough to read (moon, ambient, the shack's green spill); the frog's firefly only in
# shot 1. Second tester (Dec 2, kept true): from behind the team (the over-the-shoulder and the
# closing wide) your toy's head sits in the lower third with Remy whole beside it, and a cool,
# shadowless fill lights the shack's front (never in the telephoto); in the growl close-up your
# toy stands aside out of the frame (Rex excepted) and is back on its mark for the two-shot.
extends SceneTree

const SCENE := "ch4"
const LOCKED := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/cutscenes-locked-2026-12-01.json"   # these films are still the v5 cut
const VARIANTS := "/mnt/project-files/twinforge/story/scripts/locked/v5-before-v6/as-variants.json"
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
		_look_checks(st, shots)
	# the growl close-up frames the dog's face the same way whatever its size (Roo as your toy
	# is bigger than Remy beside you): the look sits at the same share of its height, the camera
	# no nearer than its height allows
	var low = null
	for c in shots[2].get("cuts", []):
		if absf(float(c[0]) - 3.4) < 0.01:
			low = c[1]
	ok(low != null, "[%s] shot 3 cuts to the low growl shot at 3.4 s" % hero)
	if low != null:
		var dog_h: float = st.remy_a.height()
		var face_k: float = (low.from.look.y - st.HERO_AT.y) / dog_h
		var dist: float = Vector2(low.from.pos.x - low.from.look.x, low.from.pos.z - low.from.look.z).length() / dog_h
		ok(face_k > 0.6 and face_k < 0.85, "[%s] growl shot looks at the dog's face (%.2f of its height)" % [hero, face_k])
		ok(dist > 0.7, "[%s] growl shot stands back far enough for the whole head (%.2f heights)" % [hero, dist])
		if hero != "roo":
			var want: Vector3 = st.REMY_AT + st.STEP + st.F * 0.95 - st.RIGHT * 0.25 + Vector3(0, 0.2, 0)
			ok(low.from.pos.distance_to(want) < 0.01, "[%s] Remy's growl shot is the one framed from renders" % hero)
		# the second tester (Dec 2): your toy, a step ahead of Remy, filled the close-up's left
		# third (Wanda's sleeve). For the cut it stands aside, out of the frame, and is back on its
		# mark (and Pip on its shoulder) for the two-shot. Rex's corner edge was fine: he stays.
		if hero != "roo":
			var s3: Dictionary = shots[2]
			s3.setup.call()
			var mark: Vector3 = st.hero_a.at
			var pip0: Vector3 = st.pip.at
			var away := []
			var back := []
			for e in s3.ev:   # (the cuts at those times come along: harmless here)
				if absf(float(e[0]) - 3.4) < 0.001:
					away.append(e[1])
				elif absf(float(e[0]) - 5.9) < 0.001:
					back.append(e[1])
			var aside_n := 0
			for f in away:
				var before: Vector3 = st.hero_a.at
				f.call()
				if st.hero_a.at.distance_to(before) > 0.3:
					aside_n += 1
			if hero == "rex":
				ok(aside_n == 0, "[rex] Rex keeps his mark in the growl close-up (his corner edge reads fine)")
			else:
				ok(aside_n == 1, "[%s] your toy stands aside for the growl close-up" % hero)
				var hd: Vector3 = st.hero_a.at + Vector3(0, st.hero_a.height() * 0.5, 0)
				ok(not _in_view(low.from.pos, low.from.look, low.from.fov, hd, -8.0) and not _in_view(low.from.pos, low.from.look, low.from.fov, st.pip.at, -6.0), "[%s] neither your toy nor Pip is in the growl close-up" % hero)
				for f in back:
					f.call()
				ok(st.hero_a.at.distance_to(mark) < 0.01 and st.pip.at.distance_to(pip0) < 0.01, "[%s] your toy and Pip are back on their marks for the two-shot" % hero)
	# the set-ups from behind the team (shot 2's over-the-shoulder, shot 3's closing wide): Remy
	# whole in the frame, your toy's head in the lower third (not on the edge), the cool fill on
	# the shack's front on for them (and off for the telephoto: Wanda's silhouette)
	for cu in [shots[1].cuts_after_line[0][1], shots[2].cuts_after_line[0][1]]:
		var step: Vector3 = Vector3.ZERO if cu == shots[1].cuts_after_line[0][1] else st.STEP
		var c: Dictionary = cu.from
		var head: Vector3 = st.HERO_AT + step + Vector3(0, st.hero_a.height() * 0.95, 0)
		var vy := _frame_y(c.pos, c.look, c.fov, head)
		ok(vy > 0.55 and vy < 0.8, "[%s] from behind: your toy's head sits in the lower third (%.2f down the frame)" % [hero, vy])
		if st.remy_a != st.hero_a:
			var rm: Vector3 = st.REMY_AT + step
			var rh: float = st.remy_a.height()
			ok(_in_view(c.pos, c.look, c.fov, rm + Vector3(0, rh * 0.8, 0) + st.F * 0.25, 1.0) and _in_view(c.pos, c.look, c.fov, rm + Vector3(0, rh * 0.8, 0) - st.F * 0.25, 1.0), "[%s] from behind: Remy whole in the frame, head to tail" % hero)
	ok(not st.wall_fill.shadow_enabled and st.wall_fill.omni_range < 4.0, "[%s] the shack's cool fill casts no shadows and stays short" % hero)
	shots[2].setup.call()
	ok(st.wall_fill.light_energy < 0.01, "[%s] no cool fill on the shack's front for the telephoto" % hero)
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
	return rad_to_deg(atan(absf(d.dot(r)) / z)) < hh - margin and rad_to_deg(atan(absf(d.dot(u)) / z)) < hv - margin

## how far down the letterboxed frame `q` sits (0 top .. 1 bottom)
func _frame_y(pos: Vector3, look: Vector3, fov: float, q: Vector3) -> float:
	var f := (look - pos).normalized()
	var r := f.cross(Vector3.UP).normalized()
	var u := r.cross(f)
	var d := q - pos
	var t := tan(deg_to_rad(fov) * 0.5) * 0.75
	return 0.5 - (d.dot(u) / maxf(0.001, d.dot(f))) / t * 0.5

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
	# the pacing floor (script writer, Dec 2): a wordless set-up holds at least 2.5 s before the
	# next cut; the last shot holds at least 2 s after its line
	for sh in shots:
		var starts := [0.0]
		var la2 := float(sh.get("line_at", sh.get("len", 0.0)))
		for cu in sh.get("cuts", []):
			if float(cu[0]) < la2:
				starts.append(float(cu[0]))
		starts.sort()
		for i in range(1, starts.size()):
			ok(starts[i] - starts[i - 1] >= 2.5 - 0.001, "shot %d: the wordless set-up at %.2f s holds %.2f s (>= 2.5)" % [int(sh.n), starts[i - 1], starts[i] - starts[i - 1]])
		if sh.get("line", true) == false:
			ok(float(sh.get("len", 0.0)) >= 2.5, "shot %d (wordless) holds at least 2.5 s" % int(sh.n))
	ok(float(shots[shots.size() - 1].get("hold", 0.0)) >= 2.0, "the last shot holds at least 2 s after its line")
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

## The Dec 2 render review, kept true: the window can be seen, Pip is small, Wanda's eyes are on
## her face, the cracks and the frog's light switch with the shot, the night is lit to read.
func _look_checks(st, shots: Array) -> void:
	var a = st.arena
	# clear sight lines to the window: from the telephoto (shot 3) to its middle and corners, and
	# from the over-the-shoulder (shot 2) to its middle; no static set piece in the way (the porch
	# rail is broken in front of the window, the rocker moved aside, the sill jars gone)
	var targets := []
	for dx in [-0.33, 0.0, 0.33]:
		for dy in [-0.28, 0.0, 0.3]:
			targets.append(st.WIN + Vector3(dx, dy, 0.08))
	var ots: Vector3 = shots[1].cuts_after_line[0][1].from.pos
	var lines := []
	for t in targets:
		lines.append([st.TELE_AT, t])
	lines.append([ots, st.WIN + Vector3(0, -0.1, 0.08)])
	var wide: Vector3 = shots[2].cuts_after_line[0][1].from.pos
	lines.append([wide, st.WIN + Vector3(0, 0.0, 0.08)])
	var blocked := []
	if OS.get_environment("TF_DUMP_AABB") != "":
		var f := FileAccess.open(OS.get_environment("TF_DUMP_AABB"), FileAccess.WRITE)
		for c in a.get_children():
			if c is MeshInstance3D and not c.has_meta("keep"):
				var b2: AABB = (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
				if b2.size.length() < 6.0 and b2.position.x > 3.0 and b2.position.x < 9.0 and b2.position.z > -11.0 and b2.position.z < -2.5:
					f.store_line("%f %f %f %f %f %f" % [b2.position.x, b2.position.y, b2.position.z, b2.end.x, b2.end.y, b2.end.z])
		f.close()
	for c in a.get_children():
		if c is MeshInstance3D and not c.has_meta("keep"):
			var bb: AABB = (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
			if bb.size.length() >= 6.0:
				continue   # a merged web mesh (only a desktop build can tell)
			for l in lines:
				if bb.intersects_segment(l[0], l[1]):
					blocked.append("%s %s %s" % [c.name, bb.position.snapped(Vector3.ONE * 0.01), bb.size.snapped(Vector3.ONE * 0.01)])
					break
	ok(blocked.is_empty(), "clear sight lines to the window from the telephoto, the over-the-shoulder and the closing wide (blocked by %s)" % [blocked])
	# Pip rides the shoulder small, its glow soft (under the bloom; no falling sparkle dust)
	var p2: Callable = shots[1].setup
	p2.call()
	var pip = st.pip
	ok(pip.scale.x < 0.6 and pip.glow < 0.4 and pip.light.omni_range <= 2.0, "Pip is small on the shoulder with a soft glow (scale %.2f, glow %.2f)" % [pip.scale.x, pip.glow])
	var hero_top: float = st.hero_a.global_position.y + st.hero_a.height()
	ok(pip.at.y < hero_top and pip.at.distance_to(st.HERO_AT) < 0.75, "Pip sits at the shoulder, not above or away from your toy")
	ok(not a.frog_lamp.visible, "the frog's firefly light is off outside shot 1")
	ok(st.spill.light_energy > 1.0, "the shack's green spill lights its front and the team")
	var p1: Callable = shots[0].setup
	p1.call()
	ok(a.frog_lamp.visible, "shot 1: a firefly lights the frog")
	# Shadow Wanda: eyes on her face (about 3/4 of her height, hat included), dark until they flare
	var sw = st.witch_s
	var e0: Node3D = st.witch_eyes[0]
	var rel: float = (e0.global_position.y - sw.global_position.y) / maxf(0.01, sw.height())
	ok(rel > 0.68 and rel < 0.84, "Shadow Wanda's eyes sit on her face (at %.2f of her height)" % rel)
	var p3: Callable = shots[2].setup
	p3.call()
	ok(not e0.visible and st.eyes_k < 0.01, "shot 3 opens with her eyes dark (they flare once she's in the window)")
	st.set_eyes(1.0)
	ok(e0.visible and e0.scale.length() > 0.1, "her eyes light")
	ok(st.WANDA_OFF.x > st.WIN.x + 0.9, "she waits to the right of the window, out of the telephoto's sight")
	# the cracks: hidden while the shutters are open (they'd fill the window), lit once shut
	a.set_shutters(0.0)
	ok(not a.crack.visible, "no crack glow while the shutters are open")
	a.set_shutters(1.0)
	a.leak_k(1.0)
	var c1: Color = a.crack_m.albedo_color
	a.leak_k(0.0)
	var c0: Color = a.crack_m.albedo_color
	ok(a.crack.visible and c1.g > c0.g * 2.0, "green light through the cracks once shut, pulsing with leak_k")
	a.set_shutters(0.0)
	# a night that reads: moon and ambient up from Style A's defaults, exposure above 1
	ok(a.sun.light_energy >= 1.2 and a.env.ambient_light_energy >= 0.55 and a.env.tonemap_exposure >= 1.05, "the night is lit to read (moon %.2f, ambient %.2f, exposure %.2f)" % [a.sun.light_energy, a.env.ambient_light_energy, a.env.tonemap_exposure])
	ok(a.T.get("sky", {}).get("sun_size", 1.0) < 0.9995, "a moon in the sky")
