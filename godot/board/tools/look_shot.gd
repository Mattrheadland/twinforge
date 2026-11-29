## Graphics-pass render check: same views as shot.gd plus closer detail views.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://board/tools/look_shot.gd -- out_dir [only_names,...]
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
	var only: Array = args[1].split(",") if args.size() > 1 else []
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
	var all: Array = []
	for wi in 5:
		var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
		all.append(["world%d" % wi, o + Vector3(0, 17, 22), o])
		all.append(["world%d_close" % wi, o + Vector3(-6, 7, 13), o + Vector3(-3, 0.5, 3)])
		all.append(["world%d_low" % wi, o + Vector3(4, 3.2, 9), o + Vector3(1, 0.6, 1)])
	all.append(["overview", Vector3(70, 60, 75), Vector3(70, 0, 0)])
	for s in all:
		if only.is_empty() or s[0] in only:
			shots.append(s)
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
		root.get_texture().get_image().save_png("%s/%s.png" % [out, shots[idx][0]])
		idx += 1
		if idx >= shots.size():
			return true
		_place()
	return false
