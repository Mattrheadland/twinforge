# Dev: a board boss gate that is your own toy (Battle Rex vs Shadow Battle Rex): VS screen
# and the fight, rendered, to check the mirror fight starts and the foe wears the Shadow look.
#   xvfb-run -a godot --rendering-driver opengl3 --path . -s res://tools/mirror_probe.gd -- <outdir> [hero]
extends SceneTree

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1166, 536))
	root.size = Vector2i(1166, 536)
	_run.call_deferred(OS.get_cmdline_user_args()[0])

func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)

func _wait(f: int) -> void:
	for i in f:
		await process_frame

func _run(out: String) -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[1] if args.size() > 1 else "rex"
	var game = root.get_node("Game")
	game.start_battle({"hero": hero, "foe": hero, "arena": "bedroom", "from": "board", "boss": true})
	# wait (in real time; software GL is slow) for the VS screen, then the fight itself
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000 and not (game.current and game.current.get_script() and str(game.current.get_script().resource_path).ends_with("vs.gd")):
		await process_frame
	await _wait(20)
	await _shot(out, "mirror_vs_" + hero)
	while Time.get_ticks_msec() - t0 < 480000 and not (game.current and game.current.get("s") is Dictionary and not game.current.s.is_empty()):
		await process_frame
	await _wait(120)
	await _shot(out, "mirror_fight_" + hero)
	var b = game.current
	print("battle hero=", b.s.get("heroId"), " foe=", b.s.get("foeId"))
	quit()
