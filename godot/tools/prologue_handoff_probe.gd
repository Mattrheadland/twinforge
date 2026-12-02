extends Node
## Render check for board_game._story_prologue's hand-off: a stand-in 3D scene (a lit cube),
## its 3D turned off while the Prologue film plays (TF_CINE_ONLY picks a few shots), then on
## again. Saves PNGs before, during and after.
##   TF_CINE_ONLY=1,20 TF_PROBE_OUT=DIR TF_PROBE_HERO=payne xvfb-run -a godot --rendering-driver opengl3 --path . res://tools/prologue_handoff_probe.tscn
func _ready() -> void:
	_main.call_deferred()

func _shot(out: String, name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png(out + "/" + name + ".png")
	print("saved ", name)

func _main() -> void:
	var root := get_tree().root
	var out := OS.get_environment("TF_PROBE_OUT")
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	root.size = Vector2i(1280, 720)
	var host := Node3D.new()
	add_child(host)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1, 4)
	host.add_child(cam)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 30, 0)
	host.add_child(l)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.8, 0.3)
	m.material_override = mat
	host.add_child(m)
	for i in 10:
		await get_tree().process_frame
	await _shot(out, "0-before")
	var vp := root
	vp.disable_3d = OS.get_environment("TF_PROBE_KEEP3D") == ""
	var t0 := Time.get_ticks_msec()
	_mid(out)
	var skipped: bool = await Prologue.play(host, {"hero": hero})
	print("film done in %d ms, skipped %s" % [Time.get_ticks_msec() - t0, skipped])
	vp.disable_3d = false
	for i in 5:
		await get_tree().process_frame
	await _shot(out, "2-after")
	get_tree().quit(0)

func _mid(out: String) -> void:
	for t in [12.0, 25.0, 45.0]:
		await get_tree().create_timer(t if t == 12.0 else t - 12.0).timeout
		await _shot(out, "1-during-%d" % int(t))
