## Render check: builds the board and saves a picture of each world.
## Run: xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://tools/shot.gd -- out_dir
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
		shots.append(["world%d" % wi, o + Vector3(0, 17, 22), o + Vector3(0, 0, 0)])
		shots.append(["world%d_close" % wi, o + Vector3(-6, 7, 13), o + Vector3(-3, 0.5, 3)])
	shots.append(["overview", Vector3(70, 60, 75), Vector3(70, 0, 0)])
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
		idx += 1
		if idx >= shots.size():
			print("shots saved: ", shots.size())
			return true
		_place()
	return false
