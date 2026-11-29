# Dev (graphics thread): frame-time probe for fights.
#   xvfb-run -s "-screen 0 2600x1200x24" godot --rendering-driver opengl3 --path . \
#     -s res://tools/frame_probe.gd -- <W>x<H> [id,id,...]
# Sets the window to WxH (the phone's canvas size), starts each fight, waits for
# warm-up, then measures 150 frames: CPU frame ms (avg, p95), the viewport's
# measured render CPU/GPU ms, draws and prims. Prints one "probe" line per arena.
extends SceneTree

var ids := ["bedroom", "castle", "fishing-pier", "haunted-forest", "bog-shack", "skull-cove", "pumpkin-patch", "grandmas-woods", "star-bridge"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sz := Vector2i(1704, 786)
	if args.size() > 0 and "x" in args[0]:
		var p := args[0].split("x")
		sz = Vector2i(int(p[0]), int(p[1]))
	if args.size() > 1:
		ids = Array(args[1].split(","))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DisplayServer.window_set_size(sz)
	root.size = sz
	# Web overrides (scale.web, msaa, shadow quality) don't apply on desktop, so set them here.
	var sc := OS.get_environment("PROBE_SCALE")
	if sc != "":
		root.scaling_3d_scale = float(sc)
	var ms := OS.get_environment("PROBE_MSAA")
	if ms != "":
		root.msaa_3d = int(ms)
	var sq := OS.get_environment("PROBE_SHADOWQ")
	if sq != "":
		RenderingServer.directional_soft_shadow_filter_set_quality(int(sq))
		RenderingServer.positional_soft_shadow_filter_set_quality(int(sq))
	var ss := OS.get_environment("PROBE_SHADOWSIZE")
	if ss != "":
		RenderingServer.directional_shadow_atlas_set_size(int(ss), true)
	_run(sz)

func _pct(a: Array, p: float) -> float:
	var s := a.duplicate()
	s.sort()
	return s[clampi(int(p * s.size()), 0, s.size() - 1)]

func _run(sz: Vector2i) -> void:
	for i in 6:
		await process_frame
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var game = root.get_node("Game")
	for id in ids:
		game.start_battle({"hero": "rex", "foe": "tree", "arena": id, "from": "menu", "vs": false})
		var t0 := Time.get_ticks_msec()
		await process_frame
		while Time.get_ticks_msec() - t0 < 90000:
			var b = game.current
			if b and is_instance_valid(b) and b.get("warmed"):
				break
			await process_frame
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 3000:
			await process_frame
		var dts := []
		var cpu := 0.0
		var gpu := 0.0
		var last := Time.get_ticks_usec()
		var n := int(OS.get_environment("PROBE_FRAMES")) if OS.get_environment("PROBE_FRAMES") != "" else 150
		for f in n:
			await process_frame
			var now := Time.get_ticks_usec()
			dts.append((now - last) / 1000.0)
			last = now
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		var avg := 0.0
		for d in dts:
			avg += d
		avg /= n
		var rs := RenderingServer
		print("probe ", id, " size=", sz.x, "x", sz.y,
			" frame_ms=%.2f p95=%.2f rcpu=%.2f rgpu=%.2f" % [avg, _pct(dts, 0.95), cpu / n, gpu / n],
			" draws=", rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" prims=", rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
