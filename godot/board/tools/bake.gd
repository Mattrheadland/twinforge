## Offline bake: terrain, static props and the shore map for the water shader.
## Run: godot --headless --path . -s res://board/tools/bake.gd
## The board layout is the same for every hero (only foes change), so one bake serves all.
extends SceneTree

func _initialize() -> void:
	# one frame in, the autoloads are up, so scripts that use them (the shared size table
	# in ui/look.gd, read by BoardData.final_boss_room) load cleanly
	await process_frame
	var t0 := Time.get_ticks_msec()
	var board := BoardData.build("rex")
	var terrain := Terrain.new(board)
	var dress := Dress.new(terrain)
	var tris := 0
	for wi in BoardData.WORLD_DEFS.size():
		var tm := GroundBake.build_world(terrain, wi)
		if tm:
			ResourceSaver.save(tm, "res://board/baked/terrain_%d.res" % wi, ResourceSaver.FLAG_COMPRESS)
			tris += tm.surface_get_array_len(0) / 3
		var d := dress.build_world(wi)
		var cover := ScatterBake.build_world(terrain, wi, Look.scatter_kinds(wi), dress)
		var pack := Resource.new()
		pack.set_meta("list", cover)
		DirAccess.make_dir_recursive_absolute("res://board/look/baked")
		ResourceSaver.save(pack, "res://board/look/baked/scatter_%d.res" % wi, ResourceSaver.FLAG_COMPRESS)
		# option B extra litter, kept in its own file so option A is unchanged
		var cover_b := ScatterBake.build_world(terrain, wi, Look.scatter_kinds_b(wi), dress)
		var pack_b := Resource.new()
		pack_b.set_meta("list", cover_b)
		ResourceSaver.save(pack_b, "res://board/look/baked/scatter_b_%d.res" % wi, ResourceSaver.FLAG_COMPRESS)
		PropTiles.save(d.paint, wi)   # props as ground tiles with LODs (board/prop_tiles.gd)
		ResourceSaver.save(d.glow, "res://board/baked/glow_%d.res" % wi, ResourceSaver.FLAG_COMPRESS)
		tris += d.paint.surface_get_array_len(0) / 3 + d.glow.surface_get_array_len(0) / 3
		print("world %d baked, total tris so far %d (%d ms)" % [wi, tris, Time.get_ticks_msec() - t0])
	terrain.shore_image().save_png("res://board/baked/shore.png")
	# the ground shader's value-noise lattice (GroundBake.noise_lattice, look/ground.gdshader)
	ResourceSaver.save(GroundBake.noise_lattice(), "res://board/look/baked/noise_lattice.res", ResourceSaver.FLAG_COMPRESS)
	print("bake done: %d tris in %d ms" % [tris, Time.get_ticks_msec() - t0])
	quit()
