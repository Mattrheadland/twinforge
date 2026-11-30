# Dev (graphics thread): the real start (scenes/boot) into the title, frame by frame,
# split into work/draw like menu_probe. Needs a save that isn't a first session.
#   xvfb-run -a godot --rendering-driver opengl3 --path . -s res://tools/boot_probe.gd -- WxH
extends SceneTree

var pre := 0
var draw_ms := 0.0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sz := Vector2i(640, 294)
	if args.size() > 0 and "x" in args[0]:
		var p := args[0].split("x")
		sz = Vector2i(int(p[0]), int(p[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DisplayServer.window_set_size(sz)
	root.size = sz
	root.msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.frame_pre_draw.connect(func(): pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): draw_ms = (Time.get_ticks_usec() - pre) / 1000.0)
	_run()

func _run() -> void:
	await process_frame
	var game = root.get_node("Game")
	print("BOOT first_session=", game.is_first_session())
	root.add_child(load("res://scenes/boot/boot.tscn").instantiate())
	var line := ""
	var last := ""
	for f in 40:
		await process_frame
		for v in root.find_children("*", "SubViewport", true, false):
			(v as SubViewport).msaa_3d = Viewport.MSAA_DISABLED
		var n: String = game.current_name if game.current_name != "" else "boot"
		if n != last:
			line += " | " + n + ":"
			last = n
		line += " %.0f" % draw_ms
	print("BOOT", line)
	quit()
