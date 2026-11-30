# Arena tiles for the Quick Fight picker: each arena from the fight's own wide camera,
# toys and HUD hidden, one PNG per arena.
# Run: godot --path godot --rendering-method gl_compatibility --resolution 960x540 -s res://tools/shots/arena_thumbs.gd -- <out_dir> [ids...]
extends SceneTree

func _initialize() -> void:
	_run(Array(OS.get_cmdline_user_args()))

func _run(args: Array) -> void:
	var out: String = args[0] if args.size() > 0 else "/tmp/arenas"
	DirAccess.make_dir_recursive_absolute(out)
	for i in 6: await process_frame
	var game = root.get_node("Game")
	var ids: Array = args.slice(1) if args.size() > 1 else Array(TFModes.arena_ids())
	for id in ids:
		game.start_battle({"hero": "rex", "foe": "tree", "arena": id, "from": "menu", "vs": false})
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 5000: await process_frame
		var b = game.current
		for side in b.F:
			(b.F[side] as Node3D).visible = false
			if b.F[side].blob and is_instance_valid(b.F[side].blob):
				b.F[side].blob.visible = false
		for n in b.get_children():
			if n is CanvasLayer:
				(n as CanvasLayer).visible = false
		b.set_process(false)   # hold the camera where it is
		var cam := root.get_viewport().get_camera_3d()
		print("CAM ", id, " ", cam.global_position, " fwd ", -cam.global_basis.z, " fov ", cam.fov)
		var cs := OS.get_environment("CAM")   # "px,py,pz,tx,ty,tz,fov" for a menu backdrop shot
		if cs != "":
			var v := Array(cs.split_floats(","))
			var c2 := Camera3D.new()   # our own camera, so the fight camera can't pull it back
			b.add_child(c2)
			c2.global_position = Vector3(v[0], v[1], v[2])
			c2.look_at(Vector3(v[3], v[4], v[5]))
			c2.fov = v[6]
			c2.make_current()
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(out.path_join(String(id) + ".png"))
		print("THUMB ", id)
	quit()
