# Dev (graphics thread): where the time goes in a screen's first frames.
#   xvfb-run -a godot --rendering-driver opengl3 --path . -s res://tools/menu_probe.gd -- WxH screen[,screen...]
# For each screen: Game.goto(screen), then prints its first 12 frames split into
# "work" (scripts, building nodes: from the end of one draw to the start of the
# next) and "draw" (the renderer, where first-use shader compiles land).
extends SceneTree

var pre := 0
var post := 0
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
	RenderingServer.frame_pre_draw.connect(func(): pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func():
		var now := Time.get_ticks_usec()
		draw_ms = (now - pre) / 1000.0
		post = now)
	_run(Array(args[1].split(",")) if args.size() > 1 else ["title", "toy_pick", "title"])

# MSAA is very slow on the software GL used here, so switch it off everywhere
func _lite() -> void:
	root.msaa_3d = Viewport.MSAA_DISABLED
	for v in root.find_children("*", "SubViewport", true, false):
		(v as SubViewport).msaa_3d = Viewport.MSAA_DISABLED

func _run(screens: Array) -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	var data = root.get_node("Data")
	var t0 := Time.get_ticks_msec()
	data.preload_toys()
	while Time.get_ticks_msec() - t0 < 6000:
		await process_frame
	for sc in screens:
		var last_post := post
		if sc.begins_with("fight"):   # fightN: a fight left after N seconds, mid-battle
			game.start_battle({"hero": "rex", "foe": "tree", "arena": "skull-cove", "from": "menu"})
			var tf := Time.get_ticks_msec()
			while Time.get_ticks_msec() - tf < int(sc.substr(5)) * 1000:
				_lite()
				await process_frame
			print("MENU (left the fight on ", game.current_name, ")")
			continue
		if sc == "scale08":   # what a fight leaves on the main viewport
			root.scaling_3d_scale = 0.8
			continue
		if sc == "result_win":   # the screen after a won fight (plain "result" is the nap screen)
			game.goto("result", {"result": "win", "stars": 3, "hero": OS.get_environment("PROBE_HERO") if OS.get_environment("PROBE_HERO") != "" else "rex", "xp": 40, "from": "menu"})
		else:
			game.goto(sc, {"mode": "quick"} if sc == "toy_pick" else {})
		var line := "MENU %s:" % sc
		var vm := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
		for f in 12:
			_lite()
			await process_frame
			var work := (pre - last_post) / 1000.0 if pre > last_post else 0.0
			line += " [%.0f/%.0f %+.0fMB]" % [work, draw_ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0 - vm]
			vm = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
			last_post = post
		print(line)
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 2000:
			await process_frame
	quit()
