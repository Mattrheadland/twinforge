# Dev (perf thread): CPU time per frame, rendering excluded.
#   godot --headless --fixed-fps 60 --rendering-method gl_compatibility --path . \
#     -s res://tools/cpu_probe.gd -- fight|board [id,id,...]
# --fixed-fps 60 gives every frame a 1/60 s step and exactly one physics tick, and
# runs frames back to back, so the wall time between frames is the CPU work of one
# 60 Hz frame (script, physics, animation, scene processing; no GPU work).
# TF_QUERY=auto makes fights play themselves (attacks); without it they idle on
# the first question. Prints one "cpu" line per case: avg, p95, max ms.
extends SceneTree

var ids := ["bedroom", "castle", "fishing-pier", "haunted-forest", "bog-shack", "skull-cove", "pumpkin-patch", "grandmas-woods", "star-bridge"]
var frames_n := 300

func _initialize() -> void:
	if OS.get_environment("PROBE_TPS") != "":
		Engine.physics_ticks_per_second = int(OS.get_environment("PROBE_TPS"))
	var args := OS.get_cmdline_user_args()
	var what := args[0] if args.size() > 0 else "fight"
	if args.size() > 1:
		ids = Array(args[1].split(","))
	if OS.get_environment("PROBE_FRAMES") != "":
		frames_n = int(OS.get_environment("PROBE_FRAMES"))
	if what == "board":
		_board()
	else:
		_fight()

func _pct(a: Array, p: float) -> float:
	var s := a.duplicate()
	s.sort()
	return s[clampi(int(p * s.size()), 0, s.size() - 1)]

class Mark extends Node:
	var stamp := 0
	var t_timer := 0
	var t_def := 0
	var t_tween := 0
	var arm := false
	func _process(_dt: float) -> void:
		stamp = Time.get_ticks_usec()
		if arm:
			(func(): t_def = Time.get_ticks_usec()).call_deferred()
			get_tree().create_timer(0.0, true, false, true).timeout.connect(func(): t_timer = Time.get_ticks_usec())
			var tw := get_tree().create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.set_ignore_time_scale(true)
			tw.tween_callback(func(): t_tween = Time.get_ticks_usec())

var _m_first: Mark
var _m_last: Mark

var _pre := 0
var _post := 0
func _marks() -> void:
	if _m_first == null:
		RenderingServer.frame_pre_draw.connect(func(): _pre = Time.get_ticks_usec())
		RenderingServer.frame_post_draw.connect(func(): _post = Time.get_ticks_usec())
		_m_first = Mark.new()
		_m_first.process_priority = -100000
		_m_first.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child(_m_first)
		_m_last = Mark.new()
		_m_last.process_priority = 100000
		_m_last.process_mode = Node.PROCESS_MODE_ALWAYS
		_m_last.arm = true
		root.add_child(_m_last)

func _measure(n: int, stop: Callable = Callable()) -> Array:
	_marks()
	var dts := []
	await process_frame
	var last := Time.get_ticks_usec()
	for f in n:
		await process_frame
		var now := Time.get_ticks_usec()
		dts.append((now - last) / 1000.0)
		last = now
		var nodes_ms := (_m_last.stamp - _m_first.stamp) / 1000.0
		var after_ms := (now - _m_last.stamp) / 1000.0
		if dts[-1] > 3.0 and OS.get_environment("PROBE_SPIKES") != "":
			print("  split nodes=%.2f to_deferred=%.2f to_timer=%.2f to_tween=%.2f tween_to_next=%.2f" % [nodes_ms, (_m_last.t_def - _m_last.stamp) / 1000.0, (_m_last.t_timer - _m_last.t_def) / 1000.0, (_m_last.t_tween - _m_last.t_timer) / 1000.0, (now - _m_last.t_tween) / 1000.0])
			var g = root.get_node("Game")
			var b = g.current
			print("  spike frame=%d ms=%.2f screen=%s phase=%s shot=%s" % [f, dts[-1], g.current_name, b.get("phase") if b else "", b.get("shot_name") if b else ""])
		if stop.is_valid() and stop.call():
			break
	return dts

func _report(tag: String, dts: Array) -> void:
	var avg := 0.0
	var mx := 0.0
	var spikes := 0
	for d in dts:
		avg += d
		mx = maxf(mx, d)
		if d > 8.0:
			spikes += 1
	avg /= maxf(1, dts.size())
	print("cpu %s n=%d avg=%.3f p95=%.3f max=%.2f spikes>8ms=%d nodes=%d objects=%d mem=%.1fMB" % [tag, dts.size(), avg, _pct(dts, 0.95), mx, spikes,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])

func _fight() -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	for id in ids:
		game.start_battle({"hero": OS.get_environment("PROBE_HERO") if OS.get_environment("PROBE_HERO") != "" else "rex",
			"foe": OS.get_environment("PROBE_FOE") if OS.get_environment("PROBE_FOE") != "" else "tree", "arena": id, "from": "menu", "vs": false})
		var t0 := Time.get_ticks_msec()
		await process_frame
		var start_dts := []
		var last := Time.get_ticks_usec()
		while Time.get_ticks_msec() - t0 < 90000:
			var b = game.current
			if b and is_instance_valid(b) and b.get("warmed") and b.get("phase") != null:
				break
			await process_frame
		# the intro and the first 4 s of the fight: catches round-start hitches
		var intro := await _measure(240)
		_report(id + ":start", intro)
		var dts := await _measure(frames_n)
		_report(id + (":auto" if game.query.contains("auto") else ":idle"), dts)
		if OS.get_environment("PROBE_BENCH") != "":
			_bench(game.current)
			_bench_procs(root)
	quit()

# Same-output check for rig optimisations: a fixed seed and a scripted set of
# drivers through drive()/pose(); prints a hash of every pose it makes.
func _pose_hash(f) -> String:
	seed(42)
	f.reset()
	f._glance_t = 2.0
	f._glance = 0.0
	f._hit_side = 1.0
	if "fig" in f and f.fig:
		f.fig.t = 0.0
		f.fig._cheer = -1.0
		f.fig._hit = -1.0
		f._flash_was = 0.0
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	for i in 900:
		var u := float(i)
		var d := {"strike": sin(u * 0.05), "dash": clampf(sin(u * 0.03), 0.0, 1.0), "hop": maxf(0.0, sin(u * 0.07)) * 0.5,
			"recoil": maxf(0.0, sin(u * 0.11)), "roar": maxf(0.0, sin(u * 0.02)), "guard": maxf(0.0, cos(u * 0.04)),
			"charge": maxf(0.0, sin(u * 0.013)), "ko": clampf((u - 700.0) / 150.0, 0.0, 1.0), "spin": fmod(u * 0.01, 1.0) if i % 200 < 50 else 0.0,
			"dizzy": 1.0 if i % 300 > 250 else 0.0, "cheer": maxf(0.0, sin(u * 0.017)), "dash_to": 1.7, "walk": maxf(0.0, cos(u * 0.019)),
			"bounce": 0.0, "look": sin(u * 0.009)}
		if i % 97 == 0:
			f.hit(0.3 + fmod(u, 1.7))
		f.flash = 1.0 if i % 150 == 0 else f.flash
		f.drive(d, 1.0 / 60.0 if i % 13 else 1.0 / 30.0)
		var parts := [f.transform]
		if f.skel:
			for bi in f.skel.get_bone_count():
				parts.append(f.skel.get_bone_pose(bi))
		if "P" in f:
			for nm in f.P:
				parts.append(f.P[nm].transform)
		if "fig" in f and f.fig:
			for nm in f.fig.parts:
				parts.append(f.fig.parts[nm].transform)
		ctx.update(var_to_bytes(parts))
	return ctx.finish().hex_encode()

func _bench(b) -> void:
	for side in b.F:
		print("posehash %s %s %s" % [side, b.info[side].id, _pose_hash(b.F[side])])
	var dt := 1.0 / 60.0
	var parts := {
		"pose_hero": func(): b._pose("hero", dt),
		"pose_foe": func(): b._pose("foe", dt),
		"camera": func(): b._camera(dt),
		"words": func(): b._layout_words(),
		"flicker": func(): b.arena.flicker(b.t),
		"hud_process": func(): b.hud._process(dt),
	}
	var f = b.F.hero
	parts["f_p"] = func(): f._p("heavy")
	parts["f_spr"] = func(): f._spr("tail", 0.3, 120.0, 8.0, dt)
	parts["f_setparam"] = func(): f.mat.set_shader_parameter("flash", 0.0)
	parts["f_rot3"] = func(): f._rot3("head", 0.1, 0.2, 0.3)
	parts["f_pose"] = func(): f.pose(dt)
	parts["empty"] = func(): pass
	for k in parts:
		var c: Callable = parts[k]
		var t0 := Time.get_ticks_usec()
		for i in 2000:
			c.call()
		print("bench %s us=%.2f" % [k, (Time.get_ticks_usec() - t0) / 2000.0])

func _board() -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	game.goto("board", {})
	var t0 := Time.get_ticks_msec()
	var bg = null
	while Time.get_ticks_msec() - t0 < 120000:
		var sc = game.current
		if sc and is_instance_valid(sc):
			bg = sc.get_node_or_null("BoardGame")
			if bg and bg.get("warmed") and bg.get("token") != null:
				break
		await process_frame
	if bg == null:
		print("cpu board: no BoardGame")
		quit()
		return
	var warm := await _measure(240)
	_report("board:start", warm)
	_report("board:idle", await _measure(frames_n))
	if OS.get_environment("PROBE_BENCH") != "":
		_bench_procs(game.current)
		var TF = load("res://board/toy_figure.gd")
		var seen := 0
		var total := 0
		for n in game.current.find_children("*", "Node3D", true, false):
			if n.get_script() == TF and n.is_visible_in_tree() and n.get_viewport() == root:
				total += 1
				if TF.in_view(n, n._box):
					seen += 1
		var tok = bg.token.get_node("Toy")
		print("inview toys %d/%d token=%s" % [seen, total, TF.in_view(tok, tok._box)])
	for r in 3:
		bg._on_roll()
		var mv := await _measure(1200, func():
			# take the first way at a fork, like a tap on its button
			var hr = bg.hud.get("root")
			if hr:
				for c in hr.get_children():
					if c is Button and c.text == "This way!":
						c.pressed.emit()
						break
			return not bg.get("busy"))
		_report("board:turn%d" % r, mv)
		if OS.get_environment("PROBE_BENCH") != "":
			print("  state busy=%s cam=%s arrows=%d" % [bg.busy, bg.cam_mode, bg.arrows.size()])
			_bench_procs(root)
		# a fight or a minigame may have started; stop if the board left
		if game.current == null or not is_instance_valid(bg) or not bg.is_inside_tree():
			break
	quit()

# Times every processing node's own _process (by script), 100 calls each.
func _bench_procs(top: Node) -> void:
	var by := {}
	var cnt := {}
	for n in top.find_children("*", "", true, false) + [top]:
		if not n.can_process() or not n.is_processing() or n.get_script() == null or not n.has_method("_process"):
			continue
		var key: String = n.get_script().resource_path
		if OS.get_environment("PROBE_LIST") != "" and key.ends_with("figure.gd"):
			var anc := []
			var q: Node = n
			while q and q != top:
				anc.append(q.get_class() + ":" + String(q.name).substr(0, 18))
				q = q.get_parent()
			print("  fig %s vis=%s %s" % [key.get_file(), n.is_visible_in_tree(), "/".join(anc)])
		var t0 := Time.get_ticks_usec()
		for i in 100:
			n._process(1.0 / 60.0)
		by[key] = by.get(key, 0.0) + (Time.get_ticks_usec() - t0) / 100.0
		cnt[key] = cnt.get(key, 0) + 1
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a] > by[b])
	for k in keys:
		print("proc %s n=%d us=%.1f" % [k, cnt[k], by[k]])
