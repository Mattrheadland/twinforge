## Render check for the minion figurines: all nine in a row plus one giant.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://board/tools/minion_shot.gd [-- close]
## Saves /tmp/minions.png (lineup), plus /tmp/minions_close_*.png and a black
## silhouette check /tmp/minions_sil.png. Prints mesh and triangle counts.
extends SceneTree

const IDS := ["rexlet", "squirrel", "squire", "minnow", "crab", "frog", "sprout", "imp", "bones"]

var cam: Camera3D
var figs: Array = []
var frame := 0
var shots: Array = []
var idx := 0
var env: Environment
var ground: MeshInstance3D
var sil_mat: StandardMaterial3D

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#5E98DC")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#C9D6F0")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	if OS.get_environment("NOGLOW") != "":
		env.glow_enabled = false
	if OS.get_environment("NOADJ") != "":
		env.adjustment_enabled = false
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color("#FFE6C2")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 30.0
	sun.shadow_normal_bias = 1.2
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 140, 0)
	fill.light_color = Color("#B8C8FF")
	fill.light_energy = 0.28
	root.add_child(fill)
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	var world := Node3D.new()
	root.add_child(world)
	ground = Art.mesh_instance(pm, Art.cmat(Color("#D8A862"), 0.95), world, Vector3.ZERO)
	for i in IDS.size():
		var id: String = IDS[i]
		var f := Minions.build(id)
		f.position = Vector3((i - 4) * 1.18, 0, 0)
		if OS.get_environment("STILL") != "":
			(f as MinionFigure).idle = ""
		root.add_child(f)
		figs.append(f)
		var s := Minions.stats(f)
		print("%-9s meshes %d  tris %d" % [id, s.x, s.y])
	var gid := "imp"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		gid = args[1]
	var g := Minions.build(gid, true)
	g.position = Vector3(0, 0, -3.0)
	root.add_child(g)
	figs.append(g)
	var gs := Minions.stats(g)
	print("giant %s meshes %d  tris %d" % [gid, gs.x, gs.y])
	cam = Camera3D.new()
	cam.fov = 38
	root.add_child(cam)
	cam.current = true
	shots.append(["/tmp/minions.png", Vector3(0, 3.0, 8.6), Vector3(0, 0.95, -1.0), false])
	shots.append(["/tmp/minions_close_a.png", Vector3(-3.55, 1.5, 3.4), Vector3(-3.55, 0.5, 0), false])
	shots.append(["/tmp/minions_close_b.png", Vector3(0.0, 1.5, 3.4), Vector3(0.0, 0.5, 0), false])
	shots.append(["/tmp/minions_close_c.png", Vector3(3.55, 1.5, 3.4), Vector3(3.55, 0.5, 0), false])
	shots.append(["/tmp/minions_giant.png", Vector3(0, 2.6, 4.2), Vector3(0, 1.4, -3.0), false])
	shots.append(["/tmp/minions_sil.png", Vector3(0, 0.6, 12.0), Vector3(0, 0.5, 0), true])
	_place()

func _place() -> void:
	var s: Array = shots[idx]
	cam.look_at_from_position(s[1], s[2], Vector3.UP)
	var sil: bool = s[3]
	if sil:
		if sil_mat == null:
			sil_mat = StandardMaterial3D.new()
			sil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sil_mat.albedo_color = Color.BLACK
			sil_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		env.background_color = Color.WHITE
		env.glow_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		ground.visible = false
		cam.fov = 30
		for f in figs:
			_override(f, sil_mat)
		(figs[figs.size() - 1] as Node3D).visible = false

func _override(n: Node, m: Material) -> void:
	if n is GeometryInstance3D and n.name != "aura":
		(n as GeometryInstance3D).material_override = m
	for c in n.get_children():
		_override(c, m)

func _process(_dt: float) -> bool:
	frame += 1
	if frame % 22 == 0:
		var img := root.get_texture().get_image()
		var path: String = shots[idx][0]
		img.save_png(path)
		print("saved ", path)
		idx += 1
		if idx >= shots.size():
			return true
		_place()
	return false
