extends Node3D
## Quick stills of the deep-space set (cine/cine_space.gd) without playing the film:
##   TF_PROBE_OUT=DIR xvfb-run -a godot --rendering-driver opengl3 --path . res://tools/space_probe.tscn
## Saves one PNG per view in VIEWS (name: camera position, look-at point, fov).
const S := preload("res://cine/cine_space.gd")
var VIEWS := {
	"ship_side": [Vector3(7.5, 1.5, 3.0), Vector3(0, 0, 0.2), 40.0],
	"ship_front3q": [Vector3(-4.5, 2.2, -6.5), Vector3(0, 0, 0), 40.0],
	"ship_rear": [Vector3(3.0, 2.8, 8.5), Vector3(0, 0, 0.5), 40.0],
	"ship_below": [Vector3(4.0, -3.5, -2.0), Vector3(0, 0, 0), 45.0],
	"pad": [Vector3(6.0, 4.0, -8.0), Vector3(0, -1.0, 4.0), 45.0],
	"bridge": [Vector3(1.5, 1.6, 0.5), Vector3(-1.0, -6.0, 30.0), 50.0],
	"cockpit": [Vector3(0.25, 1.35, -0.95) + Vector3(0, 0, 40), Vector3(0, 1.3, 0.0) + Vector3(0, 0, 40), 48.0],
}

func _ready() -> void:
	_main.call_deferred()

func _main() -> void:
	var out := OS.get_environment("TF_PROBE_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1280, 640))
	get_tree().root.size = Vector2i(1280, 640)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.3, 0.5)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 0.95
	we.environment = env
	add_child(we)
	var set := S.SpaceSet.new()
	add_child(set)
	set.build()
	var ship: Node3D = set.ship
	var only := OS.get_environment("TF_VIEW")
	ship.position = Vector3(0, 0.0, 0)
	var ck := S.Cockpit.new()
	add_child(ck)
	ck.position = Vector3(0, 0, 40)
	ck.build()
	ck.radio = 1.0
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for k in VIEWS:
		if only != "" and not k in only.split(","):
			continue
		var v: Array = VIEWS[k]
		ship.gear = 1.0 if k == "pad" else 0.0
		var off := Vector3(20, 0, 0) if k.begins_with("ship") else Vector3.ZERO
		ship.position = Vector3(0, 0.82 + 0.06, 0) if k != "bridge" and not k.begins_with("ship") else off
		if k == "bridge":
			ship.position = Vector3(30, 0, 0)
		cam.fov = v[2]
		cam.look_at_from_position(v[0] + off, v[1] + off, Vector3.UP)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_png(out + "/" + k + ".png")
		print("saved ", k)
	get_tree().quit(0)
