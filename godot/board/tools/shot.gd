## Render check: builds the board and saves a picture of each world.
## Run: xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://board/tools/shot.gd -- out_dir
extends SceneTree

var world: BoardWorld
var cam: Camera3D
var shots: Array = []
var frame := 0
var idx := 0
var out := "/tmp/shots"

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	# --size=WxH renders at another size (the panoramic board overview uses 2880x720)
	for a in args:
		if a.begins_with("--size="):
			var wh := a.substr(7).split("x")
			root.size = Vector2i(int(wh[0]), int(wh[1]))
	var board := BoardData.build("rex")
	world = BoardWorld.new()
	root.add_child(world)
	world.setup(board)
	cam = Camera3D.new()
	cam.fov = 50
	root.add_child(cam)
	cam.current = true
	for wi in 5:
		var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
		shots.append(["world%d" % wi, o + Vector3(0, 17, 22) * BoardData.LAYOUT, o + Vector3(0, 0, 0)])
		shots.append(["world%d_close" % wi, BoardData.at(o, -6, 7, 13), BoardData.at(o, -3, 0.5, 3)])
	var L := BoardData.LAYOUT
	shots.append(["overview", Vector3(70, 58, 72) * L, Vector3(70 * L, 0, -2)])
	# angled overviews down the island chain (optional 4th value: field of view)
	# panoramic overview: the island chain fills a 4:1 frame (render with --size=2880x720)
	shots.append(["overview_pano", Vector3(68, 106.5, 74.6) * L, Vector3(68 * L, 0, 0), 20.0])
	# --only=name1,name2 renders just those shots
	for a in args:
		if a.begins_with("--only="):
			var keep := a.substr(7).split(",")
			shots = shots.filter(func(sh): return sh[0] in keep)
	world.set_open("drawbridge", true, true)

func _place() -> void:
	var s: Array = shots[idx]
	cam.fov = s[3] if s.size() > 3 else 50.0
	cam.position = s[1]
	cam.look_at(s[2], Vector3.UP)
	cam.far = 600
	world.follow(cam)
	# The overview camera sits far above anything a player sees: the low clouds would sit
	# between it and the islands, and the distance haze (tuned for the play camera) would
	# wash it out. Hide both for this one shot only.
	if str(s[0]).begins_with("overview"):
		for c in world.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).material_override == world.cloud_mat:
				c.visible = false
		world.env.fog_density = 0.0003
		# widen the sea so the far edge of the water never shows from up here
		for c in world.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).material_override == world.water_mat:
				c.scale = Vector3(1.0, 1.0, 1.0)

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 1:
		world.set_open("lilies", true, true)
		_place()
	if frame % 12 == 0:
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [out, shots[idx][0]])
		idx += 1
		if idx >= shots.size():
			print("shots saved: ", shots.size())
			return true
		_place()
	return false
