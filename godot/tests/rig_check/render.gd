# Renders each rigged toy with the game's toy shader, rest pose (top row), a
# game-range pose (middle row, 45% of the big one) and a big pose (bottom row: head
# up 25, jaw open 30, arms swung 45, tail swung 35 degrees), side view
# (camera side +z) and 3/4 front view, to tests/rig_check/<id>.png.
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-method gl_compatibility -s res://tests/rig_check/render.gd
extends SceneTree

const IDS := ["battle-rex", "spooky-tree", "billy-bass", "czernobog", "ragin-rockfish", "remy-roo", "wanda-wickwhistle", "young-arthur"]
const PX := 512
const POSE := {"head": [Vector3(0, 0, 1), 25.0], "jaw": [Vector3(0, 0, 1), -30.0],
	"arm_front": [Vector3(0, 0, 1), 45.0], "arm_back": [Vector3(0, 0, 1), -45.0], "tail": [Vector3(0, 1, 0), 35.0]}

var vp: SubViewport
var cam: Camera3D

func _tex(path: String) -> ImageTexture:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var r = _find(c, cls)
		if r:
			return r
	return null

func _initialize() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.85, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0); sun.light_energy = 1.3
	vp.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.7
	vp.add_child(cam)
	_run.call_deferred()

func _shot() -> Image:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func _run() -> void:
	for id in IDS:
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path("res://models/%s.rigged.glb" % id), st) != OK:
			print(id, " load failed"); continue
		var scene: Node3D = doc.generate_scene(st)
		vp.add_child(scene)
		var skel: Skeleton3D = _find(scene, "Skeleton3D")
		var mi: MeshInstance3D = _find(scene, "MeshInstance3D")
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/toy.gdshader")
		mat.set_shader_parameter("albedo_tex", _tex("res://tex/%s_albedo.png" % id))
		mat.set_shader_parameter("normal_tex", _tex("res://tex/%s_normal.png" % id))
		mat.set_shader_parameter("emit_tex", _tex("res://tex/%s_emit.png" % id))
		mi.material_override = mat
		var h := mi.get_aabb().size.y
		var out := Image.create(PX * 2, PX * 3, false, Image.FORMAT_RGB8)
		for row in 3:
			skel.reset_bone_poses()
			if row > 0:
				for b in POSE:
					var bi := skel.find_bone(b)
					if bi >= 0:
						skel.set_bone_pose_rotation(bi, Quaternion(POSE[b][0], deg_to_rad(POSE[b][1] * (0.45 if row == 1 else 1.0))))
			for col in 2:
				var tgt := Vector3(0, h * 0.5, 0)
				cam.position = tgt + (Vector3(0, 0.6, 6) if col == 0 else Vector3(4.3, 1.2, 4.3))
				cam.look_at(tgt)
				var img: Image = await _shot()
				out.blit_rect(img, Rect2i(0, 0, PX, PX), Vector2i(col * PX, row * PX))
		out.save_png(ProjectSettings.globalize_path("res://tests/rig_check/%s.png" % id))
		print("rendered ", id)
		scene.queue_free()
		await process_frame
	quit()
