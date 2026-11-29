## Offline bake: terrain, static props and the shore map for the water shader.
## Run: godot --headless --path . -s res://tools/bake.gd
## The board layout is the same for every hero (only foes change), so one bake serves all.
extends SceneTree

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var board := BoardData.build("rex")
	var terrain := Terrain.new(board)
	var dress := Dress.new(terrain)
	var tris := 0
	for wi in BoardData.WORLD_DEFS.size():
		var d := dress.build_world(wi)
		# props shade the ground under them (skip the path's own reservations)
		var contact: Array = []
		var n_path := 0
		for sp in board.spaces:
			if sp.world == wi:
				n_path += 1
		contact = dress.placed.slice(n_path)
		var tm := terrain.build_world(wi, contact)
		if tm:
			ResourceSaver.save(tm, "res://board/baked/terrain_%d.res" % wi, ResourceSaver.FLAG_COMPRESS)
			tris += tm.surface_get_array_index_len(0) / 3
		# ground cover (graphics thread): grass, flowers, reeds, clutter per world
		var cover := ScatterBake.build_world(terrain, wi, Look.scatter_kinds(wi), dress)
		var pack := Resource.new()
		pack.set_meta("list", cover)
		DirAccess.make_dir_recursive_absolute("res://board/look/baked")
		ResourceSaver.save(pack, "res://board/look/baked/scatter_%d.res" % wi, ResourceSaver.FLAG_COMPRESS)
		ResourceSaver.save(d.paint, "res://board/baked/props_%d.res" % wi, ResourceSaver.FLAG_COMPRESS)
		ResourceSaver.save(d.glow, "res://board/baked/glow_%d.res" % wi, ResourceSaver.FLAG_COMPRESS)
		tris += d.paint.surface_get_array_len(0) / 3 + d.glow.surface_get_array_len(0) / 3
		print("world %d baked, total tris so far %d (%d ms)" % [wi, tris, Time.get_ticks_msec() - t0])
	terrain.shore_image().save_png("res://board/baked/shore.png")
	print("bake done: %d tris in %d ms" % [tris, Time.get_ticks_msec() - t0])
	quit()
