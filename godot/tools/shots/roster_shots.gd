# Roster stills: every character alone, front three-quarter, same studio light, in the
# game's own look (toy shader, ink line, minion fight figures). One PNG per character.
# Run: godot --path godot --rendering-method gl_compatibility res://tools/shots/roster_shots.tscn -- <out_dir> [ids...]
extends Node3D

const IDS := ["rex", "tree", "rockfish", "arthur", "witch", "nightwing", "roo", "bass",
	"crookhook", "jackknife", "wolfgang", "payne",
	"rexlet", "squirrel", "squire", "minnow", "crab", "frog", "sprout", "imp", "bones"]
const MINIONS := ["rexlet", "squirrel", "squire", "minnow", "crab", "frog", "sprout", "imp", "bones"]
const ICON_FRAME := {
	"witch": [0.8, 0.22, 0.0], "jackknife": [0.78, 0.24, 0.0], "tree": [0.6, 0.42, 0.0], "crab": [0.48, 0.56, 0.0],
	"rex": [0.64, 0.52, 0.2], "roo": [0.66, 0.4, 0.2], "squirrel": [0.5, 0.42, 0.3], "arthur": [0.7, 0.33, 0.0],
}
var cam: Camera3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/roster"
	var ids: Array = IDS if args.size() <= 1 else Array(args.slice(1))
	DirAccess.make_dir_recursive_absolute(out)
	var icon := OS.get_environment("ICON") != ""
	get_window().size = Vector2i(560, 560) if icon else Vector2i(800, 1000)
	var portrait := icon or OS.get_environment("PORTRAIT") != ""
	if portrait:
		get_viewport().transparent_bg = true
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2B3150")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#C9D3F2")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = false   # Compatibility glow washes the plain backdrop out
	env.glow_intensity = 0.4
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.04
	if portrait:
		env.background_mode = Environment.BG_CLEAR_COLOR
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 25, 0)     # warm key from the camera's left, above
	key.light_color = Color("#FFE8C8"); key.light_energy = 1.15
	key.shadow_enabled = true; key.shadow_blur = 1.5
	key.directional_shadow_max_distance = 20.0
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, 120, 0)
	fill.light_color = Color("#B6C6FF"); fill.light_energy = 0.35
	add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, -150, 0)    # cool rim from behind
	rim.light_color = Color("#9FD8FF"); rim.light_energy = 0.7
	add_child(rim)
	var cm := CylinderMesh.new(); cm.top_radius = 6.0; cm.bottom_radius = 6.0; cm.height = 0.02
	var g := MeshInstance3D.new(); g.mesh = cm; g.position.y = -0.01
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color("#171A2E"); gm.roughness = 0.9
	g.material_override = gm
	if not portrait:
		add_child(g)
	cam = Camera3D.new(); cam.fov = 26.0; cam.near = 0.02; cam.far = 100.0
	add_child(cam); cam.make_current()
	for id in ids:
		await _one(id, out)
	get_tree().quit()

func _one(id: String, out: String) -> void:
	var f: Fighter
	if id in MINIONS:
		var m := MinionFighter.new()
		add_child(m)
		m.setup_minion(id)
		f = m
	else:
		f = ProcFighter.make_toy(id)
		add_child(f)
	await get_tree().process_frame
	var bb: AABB = f.transform * f.mesh.get_aabb()
	var h: float = bb.end.y
	var tgt := Vector3(bb.get_center().x, h * 0.5, bb.get_center().z)
	var r: float = max(h * 0.53, 0.42 * (bb.size.x + bb.size.z)) + 0.03 * h
	if OS.get_environment("ICON") != "":
		# a select-grid tile: head and shoulders, tighter, square
		# per toy: [height of the aim, frame radius (share of height), shift toward the face (share of length)]
		var fr: Array = ICON_FRAME.get(id, [0.68, 0.0, 0.0])
		tgt = Vector3(bb.get_center().x + fr[2] * bb.size.x, h * fr[0], bb.get_center().z)
		r = h * fr[1] if fr[1] > 0.0 else max(h * 0.34, 0.3 * (bb.size.x + bb.size.z))
	# fighters face +x; front three-quarter from 40 degrees off their face toward +z
	var a := deg_to_rad(50.0)
	var dir := Vector3(sin(a), 0.16, cos(a)).normalized()
	var dist: float = r / tan(deg_to_rad(cam.fov * 0.5)) * 0.88
	cam.look_at_from_position(tgt + dir * dist, tgt, Vector3.UP)
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png"))
	print("SHOT ", id, " h=", snappedf(h, 0.01), " sx=", snappedf(bb.size.x, 0.01), " sz=", snappedf(bb.size.z, 0.01))
	f.queue_free()
	await get_tree().process_frame
