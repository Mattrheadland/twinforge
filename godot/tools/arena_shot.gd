# Dev: render arenas inside the real fight scene (graphics thread).
#   godot --path . -s res://tools/arena_shot.gd -- <outdir> [id,id,...]
# Saves <outdir>/<id>.png from the wide shot after the warm-up.
extends SceneTree

var ids := ["bedroom", "castle", "fishing-pier", "haunted-forest", "bog-shack", "skull-cove", "pumpkin-patch", "grandmas-woods", "star-bridge"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "/tmp/arena_shots"
	if args.size() > 1:
		ids = Array(args[1].split(","))
	DirAccess.make_dir_recursive_absolute(out)
	_run(out)

func _run(out: String) -> void:
	for i in 6:
		await process_frame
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
		while Time.get_ticks_msec() - t1 < int(OS.get_environment("SHOT_WAIT") if OS.get_environment("SHOT_WAIT") != "" else "2500"):
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [out, id])
		var rs := RenderingServer
		print("shot ", id, " draws=", rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" objects=", rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			" prims=", rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
