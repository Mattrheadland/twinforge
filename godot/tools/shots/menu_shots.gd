# Menu stills at phone shape: title, modes, toy pick, Quick Fight.
# Run: godot --path godot --rendering-method gl_compatibility --resolution 1748x804 -s res://tools/shots/menu_shots.gd -- <out_dir> [screens...]
extends SceneTree

func _initialize() -> void:
	_run(Array(OS.get_cmdline_user_args()))

func _run(args: Array) -> void:
	var out: String = args[0] if args.size() > 0 else "/tmp/menus"
	DirAccess.make_dir_recursive_absolute(out)
	var names: Array = args.slice(1) if args.size() > 1 else ["title", "modes", "toy_pick", "arcade"]
	for i in 8: await process_frame
	var game = root.get_node("Game")
	for n in names:
		var a := {}
		if n == "toy_pick": a = {"mode": "arcade"}
		if n == "arcade" or n == "gear": a = {"hero": "rex"}
		game.goto(n, a)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 3500: await process_frame
		if n == "toy_pick": game.current._pick("arthur", false)
		if n == "arcade":
			game.current._foe("witch", false)
			game.current._arena("castle", false)
		t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 1200: await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
		print("MENU ", n)
	quit()
