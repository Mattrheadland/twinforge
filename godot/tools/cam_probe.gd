extends SceneTree
# Headless check of the fight camera: prints which shot is live and whether each
# toy's head and feet project inside the screen. TF_QUERY picks the fight.
var t := 0.0
var next := 0.0
func _initialize() -> void:
	change_scene_to_file("res://scenes/boot/boot.tscn")
func _process(dt: float) -> bool:
	t += dt
	if t < next: return false
	next = t + 0.25
	var b: Node = null
	for n in root.get_children():
		if n.get("shot_name") != null: b = n
	if b == null: return t > 120.0
	var cam := root.get_viewport().get_camera_3d()
	var vs := root.get_viewport().get_visible_rect().size
	var line := "t=%.2f shot=%s st=%.2f phase=%s pcam=%s" % [t, b.shot_name, b.shot_t, b.phase, str(b.active_pcam != null)]
	for sd in ["hero", "foe"]:
		var f: Node3D = b.F[sd]
		var h: float = b.info[sd].height
		var top := f.global_position + Vector3(0, h, 0)
		var p := cam.unproject_position(top)
		var q := cam.unproject_position(f.global_position)
		line += " | %s top=(%.0f,%.0f) feet=(%.0f,%.0f)" % [sd, p.x / vs.x * 100, p.y / vs.y * 100, q.x / vs.x * 100, q.y / vs.y * 100]
	print(line)
	return b.phase == "choose" and b.shot_t > 1.0
