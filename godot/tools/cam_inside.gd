# Dev (graphics thread): which arena meshes a shot's camera starts inside.
#   TF_NOMERGE=1 TF_QUERY=nopcam xvfb-run ... -s res://tools/cam_inside.gd -- arena hero foe shot side
extends SceneTree
func _initialize() -> void:
	_run(OS.get_cmdline_user_args())
func _run(a: Array) -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	game.start_battle({"hero": a[1], "foe": a[2], "arena": a[0], "from": "menu", "vs": false})
	while true:
		await process_frame
		var bb = game.current
		if bb and is_instance_valid(bb) and bb.get("warmed") and bb.phase == "choose":
			break
	var b = game.current
	for st in [0.0, 1.25, 2.5]:
		b.set_shot(a[3], a[4]); b.shot_t = st
		var c: Vector3 = b._shot()[0]
		print("cam t=", st, " ", c)
		var stack: Array = [b.arena]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			if n is VisualInstance3D:
				var box: AABB = n.global_transform * n.get_aabb()
				if box.has_point(c) and box.size.length() < 30.0:
					print("  inside ", n.get_path(), " ", box, " meta=", n.get_meta_list())
	quit()
