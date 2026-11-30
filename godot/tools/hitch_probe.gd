# Dev (graphics thread): hunts one-off frame spikes ("a few lags here n there")
# along the path a kid actually plays: title -> toy pick -> VS -> fight -> result
# -> title -> board (rolls, board fights) and a second menu fight.
#   TF_QUERY=auto xvfb-run -a -s "-screen 0 1800x900x24" godot --rendering-driver opengl3 \
#     --path . -s res://tools/hitch_probe.gd -- <W>x<H> [seconds_on_board]
# Every frame it notes the wall time, the script time, the measured render CPU
# time and how many objects and nodes appeared. A frame counts as a spike when it
# takes over 2.2x the median of the 60 frames before it and at least 12 ms more.
# Prints one SPIKE line per spike with the screen and what the game was doing,
# then a per-screen summary.
extends SceneTree

var game: Node
var hist: Array = []          # last 60 wall times
var spikes: Array = []
var per_screen := {}          # name -> [frames, sum, max]
var last_us := 0
var last_obj := 0
var last_nodes := 0
var last_mem := 0.0
var last_vmem := 0.0
var last_comp := 0
var vp: RID
var frame := 0
var stage := ""
var pre_us := 0
var post_us := 0
var prev_post_us := 0
var draw_ms := 0.0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sz := Vector2i(1748, 804)
	if args.size() > 0 and "x" in args[0]:
		var p := args[0].split("x")
		sz = Vector2i(int(p[0]), int(p[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DisplayServer.window_set_size(sz)
	root.size = sz
	RenderingServer.frame_pre_draw.connect(func(): pre_us = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func():
		var now := Time.get_ticks_usec()
		draw_ms = (now - pre_us) / 1000.0
		prev_post_us = post_us
		post_us = now)
	_run(float(args[1]) if args.size() > 1 else 90.0)

func _label() -> String:
	var n: String = game.current_name
	var c = game.current
	if n == "battle" and c and is_instance_valid(c):
		return "battle:%s/%s/%s" % [c.get("phase"), c.get("shot_name"), "on" if game.warmed else "warm"]
	if n == "board":
		var bg := _board_game()
		if bg:
			return "board:%s busy=%s" % [bg.get("cam_mode"), bg.get("busy")]
		return "board:loading"
	return n

func _board_game() -> Node:
	var c = game.current
	if c and is_instance_valid(c) and game.current_name == "board":
		var g = c.get("game")
		if g and is_instance_valid(g):
			return g
	return null

var _last_screen := ""
var added_now: Array = []
var added_prev: Array = []

# what a new node will draw with: its shader file, or its material/mesh kind
func _what(n: Node) -> String:
	var m: Material = null
	if n is GeometryInstance3D:
		m = (n as GeometryInstance3D).material_override
		if m == null and n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mesh := (n as MeshInstance3D).mesh
			m = (n as MeshInstance3D).get_active_material(0) if mesh.get_surface_count() > 0 else null
		if m == null and n is GPUParticles3D:
			m = (n as GPUParticles3D).process_material
	elif n is CanvasItem:
		m = (n as CanvasItem).material
	var tag := n.get_class()
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		var sp := (m as ShaderMaterial).shader.resource_path
		tag += "<" + (sp.get_file() if sp != "" else "inline:" + str((m as ShaderMaterial).shader.code.length())) + ">"
	elif m:
		tag += "<" + m.get_class() + ">"
	var sc = n.get_script()
	if sc:
		tag += "@" + String(sc.resource_path).get_file()
	return tag

func _on_added(n: Node) -> void:
	if n is VisualInstance3D or (n is CanvasItem and (n as CanvasItem).material):
		added_now.append(_what(n))
var _lite_left := 0

# MSAA is very slow on the software GL used here (not on a phone), which buries
# real spikes under steady slow frames: switch it off on every viewport.
func _lite() -> void:
	root.msaa_3d = Viewport.MSAA_DISABLED
	for v in root.find_children("*", "SubViewport", true, false):
		(v as SubViewport).msaa_3d = Viewport.MSAA_DISABLED

func _tick() -> void:
	frame += 1
	if game.current_name != _last_screen:
		_last_screen = game.current_name
		_lite_left = 6
	if _lite_left > 0:
		_lite_left -= 1
		_lite()
	var now := Time.get_ticks_usec()
	var dt := (now - last_us) / 1000.0
	last_us = now
	var obj := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	# video memory (a drop = GPU things freed) and pipeline compiles, where the renderer counts them
	var vmem := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
	var comp := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		comp += RenderingServer.get_rendering_info(k)
	# work = scripts and node building (end of last draw -> start of this draw);
	# draw = the renderer (first-use shader compiles land here)
	var proc_ms := (pre_us - prev_post_us) / 1000.0 if pre_us > prev_post_us else 0.0
	var rcpu := draw_ms
	var lab := _label()
	var key := lab.split(":")[0] if not lab.begins_with("battle") else ("battle-warm" if lab.ends_with("warm") else "battle")
	var ps: Array = per_screen.get(key, [0, 0.0, 0.0])
	ps[0] += 1
	ps[1] += dt
	ps[2] = maxf(ps[2], dt)
	per_screen[key] = ps
	if hist.size() >= 20 and not lab.ends_with("warm") and lab != "board:loading":
		var s := hist.duplicate()
		s.sort()
		var med: float = s[s.size() / 2]
		if dt > med * 2.2 and dt - med > 12.0:
			var line := "SPIKE f=%d ms=%.1f med=%.1f work=%.1f draw=%.1f +obj=%d +nodes=%d +memMB=%.1f vmemMB=%+.1f comp=%d stage=%s at=%s" % [
				frame, dt, med, proc_ms, rcpu, obj - last_obj, nodes - last_nodes, mem - last_mem, vmem - last_vmem, comp - last_comp, stage, lab]
			var seen := {}
			for w in added_prev + added_now:
				seen[w] = int(seen.get(w, 0)) + 1
			var parts := []
			for w in seen:
				parts.append("%s x%d" % [w, seen[w]])
				if parts.size() >= 10:
					break
			if not parts.is_empty():
				line += " NEW: " + ", ".join(parts)
			print(line)
			spikes.append(line)
	hist.append(dt)
	if hist.size() > 60:
		hist.pop_front()
	added_prev = added_now
	added_now = []
	last_obj = obj
	last_nodes = nodes
	last_mem = mem
	last_vmem = vmem
	last_comp = comp

func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		await process_frame
		_tick()

func _wait_screen(name: String, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < limit * 1000.0:
		await process_frame
		_tick()
		if game.current_name == name:
			return true
	print("PROBE timeout waiting for ", name, " (on ", game.current_name, ")")
	return false

func _tap_center() -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = Vector2(root.size) * 0.5
	ev.pressed = true
	root.push_input(ev)
	var up := ev.duplicate()
	up.pressed = false
	root.push_input(up)

func _run(board_sec: float) -> void:
	for i in 6:
		await process_frame
	game = root.get_node("Game")
	node_added.connect(_on_added)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	last_us = Time.get_ticks_usec()
	# what scenes/boot does (a -s script doesn't run the main scene): start the toy
	# preload, then the title; give the preload time to finish like a real start
	root.get_node("Data").preload_toys()
	stage = "boot"
	await _wait(8.0)
	var fl := OS.get_environment("PROBE_FIGHTS")   # hero:foe:arena,... = only these fights
	if fl != "":
		game.goto("title")
		await _wait(2.0)
		var k := 0
		for spec in fl.split(","):
			var p := spec.split(":")
			k += 1
			stage = "fight%d-%s" % [k, p[0]]
			game.start_battle({"hero": p[0], "foe": p[1], "arena": p[2], "from": "menu"})
			await _wait_screen("result", 400)
			await _wait(2.0)
		print("PROBE done frames=%d spikes=%d" % [frame, spikes.size()])
		quit()
		return
	stage = "title"
	game.goto("title")
	await _wait(4.0)
	stage = "toy_pick"
	game.goto("toy_pick", {"mode": "quick"})
	await _wait(3.0)
	stage = "fight1"
	game.start_battle({"hero": "rex", "foe": "tree", "arena": "skull-cove", "from": "menu"})
	await _wait_screen("result", 400)
	stage = "result"
	await _wait(4.0)
	stage = "title2"
	game.goto("title")
	await _wait(2.0)
	stage = "fight2"
	game.start_battle({"hero": "bass", "foe": "rex", "arena": "pumpkin-patch", "from": "menu"})
	await _wait_screen("result", 400)
	await _wait(2.0)
	stage = "board"
	game.goto("board", {"hero": "rex"})
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < board_sec * 1000.0:
		await process_frame
		_tick()
		var bg := _board_game()
		if bg and bg.get("warmed") and not bg.get("busy") and frame % 30 == 0:
			if bg.has_method("_on_roll"):
				bg._on_roll()
		elif game.current_name in ["board", "result"] and frame % 45 == 0:
			_tap_center()
	print("PROBE done frames=%d spikes=%d" % [frame, spikes.size()])
	for k in per_screen:
		var ps: Array = per_screen[k]
		print("SCREEN %s frames=%d avg=%.1f max=%.1f" % [k, ps[0], ps[1] / maxf(1, ps[0]), ps[2]])
	quit()
