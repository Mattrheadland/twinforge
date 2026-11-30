# Mouth-open close-ups: each toy's head at rest and with the jaw opened by the
# fight's own jaw values, to check the mouth hinge for stretching.
# Run: godot --path godot --rendering-method gl_compatibility res://tools/shots/jaw_shots.tscn -- <out_dir> [ids...]
extends Node3D

const IDS := ["rex", "rockfish", "bass"]
const HEAD := {"rex": [Vector3(0.9, 1.45, 0.0), 1.25], "rockfish": [Vector3(0.4, 1.36, 0.0), 1.1], "bass": [Vector3(0.8, 0.5, 0.0), 1.0]}
const OPEN := [0.08, 0.45, 0.8, 1.1]
const VIEWS := [["q3", 55.0], ["side", 10.0]]
var cam: Camera3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/jaw"
	var ids: Array = IDS if args.size() <= 1 else Array(args.slice(1))
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(800, 800)
	var we := WorldEnvironment.new()
	add_child(we)
	var arena := Arena.new()
	add_child(arena)
	arena.build(we)
	cam = Camera3D.new()
	cam.near = 0.05; cam.far = 200.0; cam.fov = 30.0
	add_child(cam)
	cam.make_current()
	for id in ids:
		var f := ProcFighter.make_toy(id)
		add_child(f)
		f.sway = 0.0
		var h: Array = HEAD.get(id, [Vector3(0, 1.5, 0), 1.0])
		var tgt: Vector3 = h[0]; var d: float = h[1]
		for j in OPEN:
			f.jaw = j
			for view in VIEWS:
				var a := deg_to_rad(view[1])
				var dir := Vector3(sin(a), 0.1, cos(a)).normalized()
				cam.look_at_from_position(tgt + dir * d * 1.5, tgt, Vector3.UP)
				for i in 14:
					f.pose(1.0 / 30.0)
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var p := out.path_join("%s-jaw%03d-%s.png" % [id, int(j * 100), view[0]])
				get_viewport().get_texture().get_image().save_png(p)
				print("SHOT ", p)
		f.queue_free()
		await get_tree().process_frame
	get_tree().quit()
