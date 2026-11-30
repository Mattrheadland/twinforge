# Dev (graphics thread): draws the three fight buttons in fixed states and saves
# one frame, plus the 2D draw count, to prove a drawing change is pixel-identical.
#   xvfb-run godot --rendering-driver opengl3 --path . -s res://tools/btn_shot.gd -- out.png
extends SceneTree

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(900, 360))
	root.size = Vector2i(900, 360)
	_run()

func _run() -> void:
	for i in 4:
		await process_frame
	for n in root.get_children():
		if n is CanvasItem:
			n.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.3, 0.4)
	bg.size = Vector2(900, 360)
	root.add_child(bg)
	var specs := [["power", {"color": "#FF4D2E", "icon": "fist", "name": "Mega Chomp"}, false, true, false, -1],
		["special", {"color": "#7B4DFF", "icon": "star", "name": "Star Blast"}, false, false, true, 2],
		["guard", {"color": "#2EA8FF", "icon": "shield", "name": "Guard"}, true, false, false, -1]]
	var x := 20.0
	for sp in specs:
		var b := StrikeButton.new()
		root.add_child(b)
		b.setup(sp[0], sp[1], float(OS.get_environment("BTN_R")) if OS.get_environment("BTN_R") != "" else 110.0, sp[0], true)
		b.locked = sp[2]; b.suggest = sp[3]; b.ready_ring = sp[4]; b.pips = sp[5]
		b.position = Vector2(x, 20)
		b.process_mode = Node.PROCESS_MODE_DISABLED
		b.set("_t", 1.234)
		b.call("_process", 0.0)
		b.queue_redraw()
		x += b.size.x + 10.0
	for i in 6:
		await process_frame
	var vp := root.get_viewport_rid()
	var rs := RenderingServer
	print("btn canvas_draws=", rs.viewport_get_render_info(vp, rs.VIEWPORT_RENDER_INFO_TYPE_CANVAS, rs.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	var out := OS.get_cmdline_user_args()[0]
	root.get_texture().get_image().save_png(out)
	quit()
