# Dev (graphics thread): per-frame draw trace through a whole auto fight.
#   TF_QUERY=auto xvfb-run ... godot --rendering-driver opengl3 --path . -s res://tools/draw_trace.gd -- WxH arena
# Prints max/avg draws and prims per camera shot and the 12 heaviest frames.
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sz := Vector2i(852, 393)
	if args.size() > 0 and "x" in args[0]:
		var p := args[0].split("x")
		sz = Vector2i(int(p[0]), int(p[1]))
	var id: String = args[1] if args.size() > 1 else "castle"
	DisplayServer.window_set_size(sz)
	root.size = sz
	_run(id)

func _run(id: String) -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	game.start_battle({"hero": "rex", "foe": "tree", "arena": id, "from": "menu", "vs": false})
	var rs := RenderingServer
	var by := {}
	var rows := []
	var t0 := Time.get_ticks_msec()
	var f := 0
	while Time.get_ticks_msec() - t0 < 120000:
		await process_frame
		f += 1
		var b = game.current
		if not (b and is_instance_valid(b)):
			if f > 60: break
			continue
		var d := rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var pr := rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var ob := rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		var vp := root.get_viewport_rid()
		var vis := rs.viewport_get_render_info(vp, rs.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rs.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var shd := rs.viewport_get_render_info(vp, rs.VIEWPORT_RENDER_INFO_TYPE_SHADOW, rs.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var cnv := rs.viewport_get_render_info(vp, rs.VIEWPORT_RENDER_INFO_TYPE_CANVAS, rs.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var key := "%s/%s/w%s" % [b.phase, b.shot_name, str(b.get("warmed"))]
		var e: Array = by.get(key, [0, 0, 0, 0])
		e[0] += 1; e[1] = maxi(e[1], d); e[2] += d; e[3] = maxi(e[3], pr)
		by[key] = e
		if b.phase == "choose" and e[0] == 4 and OS.get_environment("TRACE_SHOT") != "":
			root.get_texture().get_image().save_png(OS.get_environment("TRACE_SHOT"))
		rows.append([d, pr, ob, vis, shd, cnv, f, key])
		if b.phase == "done" or b.get("gone"):
			break
	rows.sort_custom(func(a, c): return a[0] > c[0])
	for k in by:
		var e: Array = by[k]
		print("shot %-40s n=%4d draws max=%4d avg=%5.1f prims max=%d" % [k, e[0], e[1], float(e[2]) / e[0], e[3]])
	for i in mini(12, rows.size()):
		print("top draws=%d prims=%d objs=%d vis=%d shadow=%d canvas=%d frame=%d %s" % rows[i])
	quit()
