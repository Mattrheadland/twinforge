## Render probe: the save-slot picker with two filled slots, then the erase question.
##   xvfb-run -a godot --rendering-driver opengl3 --path godot -s res://tools/slot_erase_probe.gd -- OUTDIR
extends SceneTree
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp"
	var P = load("res://board_core/progress.gd")
	var s: Dictionary = P.new_state()
	for i in 2:
		P.use_slot(s, i)
		s["hero"] = ["rex", "roo"][i]
		s["stars"] = [14, 3][i]
		s["board_runs"] = {s.hero: {"hero": s.hero, "pos": 5, "items": {}, "done": false}}
		P.stash(s, i, int(Time.get_unix_time_from_system()) - 86400 * i)
	var Prog = root.get_node("Progress")
	Prog.state = s
	root.size = Vector2i(1280, 720)
	var picker = load("res://scenes/board/slot_pick.gd").new()
	root.add_child(picker)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/slots.png")
	picker._open_ask(1)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/ask.png")
	quit()
