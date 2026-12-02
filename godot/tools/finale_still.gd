extends Node
## Stills from the Finale film at chosen moments, for staging work (faster than the full probe):
##   TF_STILLS="7:1.5,7:4.2" TF_PROBE_OUT=DIR TF_PROBE_HERO=rex xvfb-run -a godot --rendering-driver opengl3 \
##     --fixed-fps 6 --path . res://tools/finale_still.tscn
## Plays only the shots named (shot:seconds-into-the-shot), saves finale-still-<shot>-<t>.png, quits.
var _player: Node
var _want: Array = []
var _out := ""

func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	_out = OS.get_environment("TF_PROBE_OUT")
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	var only := []
	for s in OS.get_environment("TF_STILLS").split(",", false):
		var p := s.split(":")
		_want.append([int(p[0]), float(p[1])])
		if not str(int(p[0])) in only:
			only.append(str(int(p[0])))
	var sz := OS.get_environment("TF_PROBE_SIZE").split("x")
	get_tree().root.size = Vector2i(int(sz[0]), int(sz[1])) if sz.size() == 2 else Vector2i(800, 450)
	await Arrival.play(self, "finale", {"hero": hero, "only": ",".join(only)})
	get_tree().quit(0)

func _process(_dt: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var f := get_node_or_null(Arrival.layer_name("finale"))
		if f:
			for n in f.find_children("*", "", true, false):
				if n.get_script() == preload("res://cine/cine_player.gd"):
					_player = n
		return
	if _player._shot.is_empty():
		return
	var n := int(_player._shot.get("n", 0))
	for w in _want.duplicate():
		if int(w[0]) == n and _player._t >= float(w[1]):
			_want.erase(w)
			_save("finale-still-%d-%.1f" % [n, float(w[1])])
	if _want.is_empty():
		set_process(false)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_tree().quit(0)

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	if _out != "":
		get_tree().root.get_texture().get_image().save_png(_out + "/" + name + ".png")
	print("saved ", name)
