# Dev (graphics thread): entry hitch (worst frame in the first 2 s) and steady draws,
# primitives and frame time of every menu screen.
#   CPU: godot --headless --path . -s res://tools/menus_probe.gd
#   GPU: xvfb-run -a godot --rendering-driver opengl3 --resolution 437x201 --path . -s res://tools/menus_probe.gd
extends SceneTree
var rs = RenderingServer
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var game = root.get_node("Game")
	root.add_child(load("res://scenes/boot/boot.tscn").instantiate())
	await process_frame
	while game.current == null or not is_instance_valid(game.current):
		await process_frame
	var w0 := Time.get_ticks_msec()
	while game.current_name != "title" and Time.get_ticks_msec() - w0 < 120000:
		await process_frame
	for i in 120: await process_frame
	for name in ["title", "modes", "toy_pick", "arcade", "ladder", "progression", "gear", "gallery", "profiles", "settings", "report", "title", "toy_pick", "arcade", "gear"]:
		var t_last := Time.get_ticks_usec()
		var t0 := Time.get_ticks_usec()
		game.goto(name, {})
		var worst := 0.0
		var f := 0
		while Time.get_ticks_usec() - t0 < 3000000 and f < 400:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - t_last) / 1000.0)
			t_last = now
			f += 1
		var dr := []
		var pr := []
		var ms := []
		for i in 20:
			await process_frame
			var now := Time.get_ticks_usec()
			ms.append((now - t_last) / 1000.0)
			t_last = now
			dr.append(rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			pr.append(rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		ms.sort()
		print("MENU %-12s entry_worst=%.0fms draws=%d..%d prims=%dk frame_med=%.1fms" % [name, worst, dr.min(), dr.max(), int(pr.max() / 1000), ms[ms.size() / 2]])
	quit()
