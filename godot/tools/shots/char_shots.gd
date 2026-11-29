# Character stills in the real game look (arena lights, toy shader, ink line).
# Run: godot --path godot --rendering-method gl_compatibility res://tools/shots/char_shots.tscn -- <mode> <out_dir> [ids...]
#   mode lineup : every toy side by side, front three-quarter
#   mode heads  : one head close-up per toy (three-quarter + front)
extends Node3D

const IDS := ["rex", "tree", "rockfish", "arthur", "witch", "nightwing", "roo", "bass"]
# head close-up framing per toy, metres in the toy's own frame (faces +x): look-at point, distance
const HEAD := {
	"rex": [Vector3(0.9, 1.45, 0.0), 1.25], "tree": [Vector3(0.1, 1.4, 0.0), 1.7],
	"rockfish": [Vector3(0.4, 1.36, 0.0), 1.1], "arthur": [Vector3(0.12, 1.5, 0.0), 0.95],
	"witch": [Vector3(0.1, 1.44, 0.0), 0.8], "nightwing": [Vector3(0.1, 1.62, 0.0), 0.95],
	"roo": [Vector3(0.75, 1.62, 0.0), 1.05], "bass": [Vector3(0.85, 0.86, 0.0), 1.05],
}
var cam: Camera3D
var arena: Arena

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "lineup"
	var out: String = args[1] if args.size() > 1 else "/tmp/shots"
	var ids: Array = IDS if args.size() <= 2 else Array(args.slice(2))
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(2400, 900) if mode == "lineup" else Vector2i(900, 900)
	var we := WorldEnvironment.new()
	add_child(we)
	arena = Arena.new()
	add_child(arena)
	arena.build(we)
	cam = Camera3D.new()
	cam.near = 0.05; cam.far = 200.0
	add_child(cam)
	cam.make_current()
	if mode == "lineup":
		await _lineup(ids, out)
	elif mode == "body":
		for id in ids:
			await _body(id, out)
	else:
		for id in ids:
			await _head(id, out)
	get_tree().quit()

func _toy(id: String) -> Fighter:
	var m: Dictionary = Data.toy_model(id)
	var f := Fighter.new()
	add_child(f)
	f.setup(m.glb, load(m.albedo), load(m.normal), load(m.emit), TFLook.opts(id))
	return f

func _snap(path: String) -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _lineup(ids: Array, out: String) -> void:
	# keep the arena's sky, fog and lights, hide its scenery, stand the toys on a plain stage
	await get_tree().process_frame   # the arena adds its light shafts a frame late
	_hide_geo(self)
	var pm := PlaneMesh.new(); pm.size = Vector2(60, 30)
	var g := MeshInstance3D.new(); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.16, 0.17, 0.26); gm.roughness = 0.85
	g.material_override = gm
	add_child(g)
	var x := 0.0
	var toys := []
	var maxh := 1.9
	for id in ids:
		var f := _toy(id)
		f.rotation.y = deg_to_rad(-50)
		var sz: float = TFLook.size(id)     # stand each toy at its fight size
		f.scale = Vector3.ONE * sz
		var bb: AABB = f.mesh.get_aabb()
		var w: float = max(bb.size.x, bb.size.z) * 0.75 * sz + 0.45
		maxh = max(maxh, bb.end.y * sz)
		toys.append([f, w])
	var total := 0.0
	for t in toys: total += t[1]
	for t in toys:
		t[0].position = Vector3(x - total / 2.0 + t[1] / 2.0, 0, 0)
		x += t[1]
	cam.fov = 30.0
	var aspect: float = float(get_window().size.x) / float(get_window().size.y)
	var dist: float = (total / 2.0 + 0.9) / (tan(deg_to_rad(cam.fov / 2.0)) * aspect)
	dist = max(dist, (maxh * 0.55 + 0.5) / tan(deg_to_rad(cam.fov / 2.0)))
	var ly: float = max(0.95, maxh * 0.45)
	cam.look_at_from_position(Vector3(0, ly + 0.35, dist), Vector3(0, ly, 0), Vector3.UP)
	await _snap(out.path_join("lineup.png"))

func _hide_geo(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			c.visible = false
		_hide_geo(c)

func _head(id: String, out: String) -> void:
	var f := _toy(id)
	var h: Array = HEAD.get(id, [Vector3(0, 1.5, 0), 1.0])
	var tgt: Vector3 = h[0]; var d: float = h[1]
	cam.fov = 32.0
	for view in [["q3", 50.0], ["front", 90.0]]:
		# toy faces +x; swing the camera from its side (+z) toward its face (+x)
		var a := deg_to_rad(view[1])
		var dir := Vector3(sin(a), 0.08, cos(a)).normalized()
		cam.look_at_from_position(tgt + dir * d * 1.6, tgt, Vector3.UP)
		await _snap(out.path_join("%s-eyes-%s.png" % [id, view[0]]))
	f.queue_free()
	await get_tree().process_frame

# full body, three-quarter front and three-quarter back, in the arena's light
func _body(id: String, out: String) -> void:
	var f := _toy(id)
	var bb: AABB = f.mesh.get_aabb()
	var tgt := Vector3(0, bb.end.y * 0.5, 0)
	var r: float = max(bb.end.y, max(bb.size.x, bb.size.z)) * 0.5 + 0.2
	cam.fov = 30.0
	for view in [["front", 40.0], ["back", -140.0]]:
		var a := deg_to_rad(view[1])
		var dir := Vector3(sin(a), 0.18, cos(a)).normalized()
		cam.look_at_from_position(tgt + dir * r / tan(deg_to_rad(15.0)) * 1.05, tgt, Vector3.UP)
		await _snap(out.path_join("%s-body-%s.png" % [id, view[0]]))
	f.queue_free()
	await get_tree().process_frame
