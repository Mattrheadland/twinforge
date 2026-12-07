# Headless test: the Chapter 5 arrival film ("The Haunted Forest", cine/arrival.gd +
# cine/styles/arrival_ch5.gd + cine/sets/haunted_forest_film.gd), which plays in place of the ch5
# story card.
#   godot --headless --path godot -s res://tests/test_ch5_film.gd
# Checks: the scene data matches the locked script (lines, who, order, pacing) and the playing-as
# swaps (Jack-Knife and Wolfgang each get their own shot-2 line; Wolfgang's run skips shot 3); every
# line has an imported voice clip; the shots follow the pacing rules (the camera settles before a
# line, nothing starts mid-move, line-timed acting waits for the line's end); the forest set has
# two nets tied to the oak's own limbs and the far view (mountain, storm, bridge of dead
# star-lights, the rip) hidden until shot 4, which opens the fog and puts it back; the cast for
# each hero (no second Remy as Remy; no Jack-Knife in a net as Jack-Knife; no Wolfgang in a net as
# Wolfgang); the Shadow Spooky Tree wears the villain look with glowing eyes on its chest bone;
# Pip rides smaller than the hero; SKIP ends the film and frees it.
extends SceneTree

const SCENE := "ch5"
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
	ok(Arr.has_film(SCENE), "ch5 is registered as a film (Arrival.FILMS) with its data")
	await _film("rex")
	await _film("jackknife")
	await _film("wolfgang")
	await _film("roo")
	print("ch5 film: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

# ------------------------------------------------------------------ data vs the locked script

func _data() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/ch5.json"))
	ok(d is Dictionary and d.id == SCENE and d.plays_at_card == SCENE, "ch5.json is the ch5 scene at card ch5")
	if FileAccess.file_exists(LOCKED):
		var L = JSON.parse_string(FileAccess.get_file_as_string(LOCKED))
		var src: Dictionary = {}
		for s in L.scenes:
			if s.id == SCENE:
				src = s
		ok(src.shots.size() == 4 and d.shots.size() == 4, "four shots, as locked")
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
	var want := {2: "Jack-Knife and Big Bad Wolfgang are up there!", 3: "That's Wolfgang. He's not bad. I think?"}
	for n in want:
		var ln = d.shots[n - 1].line
		ok(ln is Dictionary and ln.who == "pip" and ln.voice == "pip" and ln.text == want[n], "shot %d has the locked line (Pip): %s" % [n, want[n]])
	ok(d.shots[0].line == null and d.shots[3].line == null, "shots 1 and 4 are music only")
	var jl: Array = d.as_variants.get("jackknife", {}).get("lines", [])
	ok(jl.size() == 1 and int(jl[0].shot) == 2 and jl[0].text == "Big Bad Wolfgang is up there!", "Jack-Knife's run: Pip names only Wolfgang")
	var wv: Dictionary = d.as_variants.get("wolfgang", {})
	var wl: Array = wv.get("lines", [])
	ok(wl.size() == 1 and int(wl[0].shot) == 2 and wl[0].text == "Jack-Knife is up there!", "Wolfgang's run: Pip names only Jack-Knife")
	ok(wv.get("skip", []).size() == 1 and int(wv.skip[0]) == 3, "Wolfgang's run skips shot 3 (the howl)")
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
	ok(str(card.get("kicker", "")) == "Chapter 5" and str(card.get("title", "")) == "The Haunted Forest", "title card words from the story card")

# ------------------------------------------------------------------ voices

func _voices() -> void:
	for n in [2, 3]:
		var path := "res://cine/voice/ch5/%02d.mp3" % n
		ok(ResourceLoader.exists(path), "voice clip %s is imported" % path)
		var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
		ok(st != null and st.get_length() > 0.6, "clip %d has sound (%.2f s)" % [n, st.get_length() if st else 0.0])
	for v in ["jackknife", "wolfgang"]:
		ok(ResourceLoader.exists("res://cine/voice/ch5/02_%s.mp3" % v), "playing-as-%s clip 2 is imported" % v)
	var p = load("res://cine/cine_player.gd").new()
	p.load_scene(SCENE)
	var vf := {}
	for n in p.lines:
		if str(p.lines[n].text) != "":
			vf[n] = "res://cine/voice/ch5/%02d.mp3" % int(n)
	ok(vf.keys().size() == 2 and not vf.has(1) and not vf.has(4), "two spoken shots; shots 1 and 4 are music only")
	for v in ["jackknife", "wolfgang"]:
		var q = load("res://cine/cine_player.gd").new()
		q.load_scene(SCENE)
		q.voice_files = vf.duplicate()
		Pro._swap_lines(q, v)
		var want := "Big Bad Wolfgang is up there!" if v == "jackknife" else "Jack-Knife is up there!"
		ok(q.lines[2].text == want and q.voice_files[2].ends_with("/02_%s.mp3" % v), "%s's run: Pip's line and clip for shot 2" % v)
		q.free()
	var r = load("res://cine/cine_player.gd").new()
	r.load_scene(SCENE)
	r.voice_files = vf.duplicate()
	Pro._swap_lines(r, "roo")
	ok(r.lines[2].text == "Jack-Knife and Big Bad Wolfgang are up there!" and r.voice_files[2].ends_with("/02.mp3"), "other heroes keep the story line")
	p.free()
	r.free()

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
	var want_order := [1, 2, 4] if hero == "wolfgang" else [1, 2, 3, 4]
	ok(order == want_order, "[%s] shots in script order %s (want %s)" % [hero, order, want_order])
	if hero == "rex":
		_pacing(player, shots)
		_set_checks(st)
		_staging(st, shots)
	# the cast
	var keys: Array = player.actors.keys()
	keys.sort()
	var want_keys := ["hero", "pip", "shadow_tree"]
	if hero != "roo":
		want_keys.append("remy")
	if hero != "jackknife":
		want_keys.append("jk_net")
	if hero != "wolfgang":
		want_keys.append("wolf_net")
	want_keys.sort()
	ok(keys == want_keys, "[%s] cast %s (want %s)" % [hero, keys, want_keys])
	ok(st.hero == hero and player.actor("hero") != null, "[%s] your toy is in the film" % hero)
	ok((st.remy_a == st.hero_a) == (hero == "roo"), "[%s] Remy is your toy only when playing as Remy" % hero)
	var a = st.arena
	ok(a.nets[0].pivot.visible == (hero != "jackknife") and a.nets[1].pivot.visible == (hero != "wolfgang"), "[%s] a net only where a toy is caught" % hero)
	var ts: Node = player.actor("shadow_tree")
	var shadowed := ts != null
	if ts:
		for mi in ts.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is PlaneMesh or mi.mesh is QuadMesh or mi.get_parent().name == "GlowEyes":
				continue
			var om = (mi as MeshInstance3D).material_overlay
			shadowed = shadowed and om is ShaderMaterial and om.shader != null and om.shader.resource_path == VILLAIN_SHADER
	ok(shadowed, "[%s] the tree under the nets is a villain Shadow Twin (dark, violet-rimmed on every part)" % hero)
	var te: Array = st.tree_eyes
	ok(te.size() == 2 and te.all(func(e): return e.get_parent() is BoneAttachment3D and e.get_parent().bone_name == "chest"),
		"[%s] the Shadow Spooky Tree has two glowing eyes riding its chest bone" % hero)
	ok(st.bones.size() == 3, "[%s] three Jitterbones" % hero)
	ok(st.pip.scale.x <= 0.6 and 0.4 * st.pip.scale.x < st.hero_a.height() * 0.5, "[%s] Pip rides smaller than your toy (scale %.2f)" % [hero, st.pip.scale.x])
	ok(st.PIP_GLOW <= 0.4 and st.pip.halo_mi.scale.x <= 0.5, "[%s] Pip glows softly (glow %.2f, halo %.2f): no bloom over the hero's head" % [hero, st.PIP_GLOW, st.pip.halo_mi.scale.x])
	for i in 2:
		var nt = st.jk_net if i == 0 else st.wolf_net
		ok(st.net_keys[i].visible == (nt != null), "[%s] net %d has its own moon key only while a toy is in it" % [hero, i])
		if nt != null:
			ok(nt.height() >= 0.6 and nt.height() <= a_net_fit(st), "[%s] the toy in net %d is big enough to know (%.2f m) and fits the bag" % [hero, i, nt.height()])
			ok(st.net_keys[i].global_position.distance_to(st.arena.net_center(i)) < 1.2 and st.net_keys[i].omni_range <= 2.0, "[%s] net %d's key sits right by it (small range)" % [hero, i])
	if hero == "jackknife" or hero == "wolfgang":
		ok(str(player.voice_files.get(2, "")).ends_with("/02_%s.mp3" % hero), "[%s] shot 2 plays its own clip" % hero)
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
		ok(player.voice_files.get(n, "") == "res://cine/voice/ch5/%02d.mp3" % n, "shot %d plays its clip" % n)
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
	ok(total >= 17.0 and total <= 36.0, "film runs %.1f s (locked minimum 17 s, no more than 36 s)" % total)

## a caught toy fits the bag: no taller than the bag's height (two half-domes, 0.75 r each)
func a_net_fit(st) -> float:
	return st.arena.NET_R * 1.5

## The staging fixes from the first render (Dec 2): the team's front cameras look into the wood,
## not onto the open plain; Pip talks face-on; the nets read; the last shot settles on the far
## view and holds it.
func _staging(st, shots: Array) -> void:
	for nm in ["front_three", "front_two"]:
		var c: Dictionary = st.call(nm)
		var d: Vector3 = (c.from.look - c.from.pos)
		d.y = 0.0
		d = d.normalized()
		ok(d.z < 0.6 and d.x < -0.5, "%s looks into the west wood, not the open plain (dir %s)" % [nm, d])
	var tj: Dictionary = st.team_jump()
	ok((tj.from.look - tj.from.pos).dot(st.F) > 0.0, "the jump wide looks past the team toward the nets")
	var to_pip: Vector3 = st.PIP_TALK - st.PIP
	var to_cam: Vector3 = st.front_three().from.pos - st.PIP
	to_pip.y = 0.0
	to_cam.y = 0.0
	ok(to_pip.normalized().dot(to_cam.normalized()) > 0.3, "Pip talks turned toward the front camera (seen face-on)")
	var a = st.arena
	# the net close-ups sit clear of the oak (its trunk stands at (0.9, -9.4) in the arena, about
	# 1 m round at the base) and of its limbs, and look at the toy's face
	for i in 2:
		for d in [3.0, 2.6]:
			var nc_cam: Dictionary = st.net_close(i, d)
			var cp: Vector3 = nc_cam.from.pos
			var clear := Vector2(cp.x, cp.z).distance_to(Vector2(0.9, -9.4)) > 1.8
			for pts in a.limbs:
				for q in pts:
					clear = clear and cp.distance_to(q) > 0.7
			ok(clear, "net %d's close-up (%.1f m) is clear of the oak's trunk and limbs" % [i, d])
			ok((cp - a.net_center(i)).dot(st.net_front(i)) > 0.0, "net %d's close-up sees the caught toy's front" % i)
	for i in 2:
		var m: ShaderMaterial = a.nets[i].up.dome.material_override
		var cells: Vector2 = m.get_shader_parameter("cells")
		ok(cells.x <= 20.0 and float(m.get_shader_parameter("width")) <= 0.06, "net %d's cords are opened up so the toy reads through" % i)
	# shot 4 ends on the far view: the peak, the storm over it and the rip all in the letterboxed
	# frame, and it holds there at least 3 s before the fade
	var s4: Dictionary = shots[shots.size() - 1]
	ok(int(s4.n) == 4 and s4.cam.to.pos == st.FAR_CAM and s4.cam.to.look == st.FAR_LOOK, "shot 4's crane ends on the far view")
	ok(st.FAR_FADE - st.CRANE_S >= 3.0 and float(s4.len) >= st.FAR_FADE + 0.9, "the far view holds %.1f s before the fade" % (st.FAR_FADE - st.CRANE_S))
	var fwd: Vector3 = (st.FAR_LOOK - st.FAR_CAM).normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var up: Vector3 = right.cross(fwd)
	var fov: float = float(s4.cam.to.fov)
	var half_v: float = atan(tan(deg_to_rad(fov * 0.5)) * (16.0 / 9.0) / 2.35)
	var half_h: float = atan(tan(deg_to_rad(fov * 0.5)) * 16.0 / 9.0)
	for q in [["the peak", a.peak], ["the storm over it", a.peak + Vector3(0, 8.0, 0)], ["the rip", a.RIFT_AT]]:
		var v: Vector3 = q[1] - st.FAR_CAM
		var z: float = v.dot(fwd)
		var inside: bool = z > 0.0 and absf(atan2(v.dot(up), z)) < half_v * 0.92 and absf(atan2(v.dot(right), z)) < half_h * 0.92
		ok(inside, "the crane's end frames %s" % q[0])
	ok(a.storm.disc.visible == false and a.far.find_children("*", "MeshInstance3D", false, false).size() > 0, "the storm is a heap of clouds (no flat swirl disc)")
	ok((a.rift_glow.material_override as ShaderMaterial).shader.code.contains("fog_disabled"), "the rip's glow ignores the depth fog (no pale square)")

func _set_checks(st) -> void:
	var a = st.arena
	ok(a.T.get("sky", {}).get("stars", 0.0) > 0.5, "the forest at night (stars out)")
	ok(a.limbs.size() == 5, "the oak's five big limbs were caught as it grew (%d)" % a.limbs.size())
	ok(a.nets.size() == 2, "two nets")
	for i in 2:
		var n: Dictionary = a.nets[i]
		ok(n.pivot.get_meta("keep", false), "net %d is kept out of the web merge" % i)
		# tied to wood: the rope's top is within a limb's reach of one of the limb's own points
		var top: Vector3 = a.net_top(i)
		var best := 99.0
		for pts in a.limbs:
			for q in pts:
				best = minf(best, top.distance_to(q))
		ok(best < 0.4, "net %d hangs from a limb (%.2f m from the wood)" % [i, best])
		var c: Vector3 = a.net_center(i)
		ok(c.y > 2.0 and c.y < top.y - 0.8, "net %d hangs high, below its limb (%.2f m up)" % [i, c.y])
		ok(a.net_inside(i).y < c.y, "net %d: a toy sits low in the bag" % i)
	ok(a.far != null and a.far.get_meta("keep", false) and not a.far.visible, "the far view is hidden until shot 4")
	var fog_end: float = a.env.fog_depth_end
	a.far_view(true)
	ok(a.far.visible and a.env.fog_depth_end > 120.0, "the far view opens the fog out (%.0f m)" % a.env.fog_depth_end)
	ok(a.sky_mat.get_shader_parameter("sun_dir") == a.FAR_MOON, "the moon moves up-left, clear of the peak and the bridge, for the far view")
	ok(a.rift != null and a.rift.open > 0.99 and a.star_lamps != null and a.star_lamps.bulbs.size() >= 10, "the rip is open; the bridge has its star-lights")
	var dead := true
	for h in a.star_lamps.halos:
		dead = dead and not h.visible
	ok(dead, "every star-light on the bridge is out")
	a.far_view(false)
	ok(not a.far.visible and absf(a.env.fog_depth_end - fog_end) < 0.01, "the fight arena's fog comes back after the far view")
	ok(a.sky_mat.get_shader_parameter("sun_dir") == a.T.sky.sun_dir, "the moon goes back after the far view")
