## Render check for the map effects (board/map_fx.gd): builds the board, attaches MapFx
## and saves the same views as tools/shot.gd.
## Run: xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://board/tools/fx_shot.gd -- out_dir
##   [--nofx] (no effects, for before/after)  [--only=world0,world2_close]
##   [--hide=rings,sprites] (hide effect layers)  [--repeat=N] (each shot N times, to see motion)
## Prints the draw calls and primitives of each frame it saves.
extends SceneTree

var world: BoardWorld
var cam: Camera3D
var shots: Array = []
var frame := 0
var idx := 0
var out := "/tmp/fx"

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	var board := BoardData.build("rex")
	world = BoardWorld.new()
	root.add_child(world)
	world.setup(board)
	if not "--nofx" in args:
		var fx := MapFx.attach(world, world.board)
		print("mapfx: ", MapFx.stats(fx))
		# --hide=rings,sprites hides effect layers (to compare)
		for a in args:
			if a.begins_with("--hide="):
				for n in a.substr(7).split(","):
					if fx.has_node(n):
						fx.get_node(n).visible = false
	cam = Camera3D.new()
	cam.fov = 50
	root.add_child(cam)
	cam.current = true
	for wi in 5:
		var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
		shots.append(["world%d" % wi, o + Vector3(0, 17, 22), o + Vector3(0, 0, 0)])
		shots.append(["world%d_close" % wi, o + Vector3(-6, 7, 13), o + Vector3(-3, 0.5, 3)])
	for a in args:
		if a.begins_with("--only="):
			var keep := a.substr(7).split(",")
			shots = shots.filter(func(sh): return sh[0] in keep)
	# --repeat=N takes each shot N times (to see the motion)
	for a in args:
		if a.begins_with("--repeat="):
			var rep: Array = []
			for sh in shots:
				for r in int(a.substr(9)):
					rep.append(["%s_%d" % [sh[0], r], sh[1], sh[2]])
			shots = rep
	world.set_open("drawbridge", true, true)

func _place() -> void:
	var s: Array = shots[idx]
	cam.position = s[1]
	cam.look_at(s[2], Vector3.UP)
	cam.far = 600
	world.follow(cam)

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 1:
		world.set_open("lilies", true, true)
		_place()
	if frame % 12 == 0:
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [out, shots[idx][0]])
		print("%s: %d draw calls, %d primitives" % [shots[idx][0],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		idx += 1
		if idx >= shots.size():
			print("shots saved: ", shots.size())
			return true
		_place()
	return false
