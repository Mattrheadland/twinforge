extends Node
## Render check for the opening film: saves PNGs at chosen moments of chosen shots.
##   TF_CINE_ONLY=6,7,8 TF_FRAMES="6:2.0,7:3.5" TF_PROBE_OUT=DIR TF_PROBE_HERO=rex \
##   xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 30 --path . res://tools/cine_frames_probe.tscn
## Each frame is "shot:seconds into the shot" and is saved as <shot>-<seconds>.png. Run with
## --fixed-fps so film time is frame-exact however slowly the software renderer draws.
## TF_PROBE_SIZE=WxH sets the window (default 1560x720, about the phone's landscape shape).
## TF_PROBE_FILM=<id> renders an arrival film (cine/arrival.gd) instead of the opening.
## TF_PROBE_V5=1 plays the locked v5 script (style_v5.gd); TF_PROBE_RIFT=1 adds the rift shot (101).
## TF_PROBE_FAST=1 draws the 3D at a sixth of the size between the frames it saves (full size from
## half a second before each one), so a slow software renderer gets to them sooner.
var _want := []
var _player: Node
var _out := ""

func _ready() -> void:
	_main.call_deferred()

func _main() -> void:
	var root := get_tree().root
	_out = OS.get_environment("TF_PROBE_OUT")
	DirAccess.make_dir_recursive_absolute(_out)
	var sz := Vector2i(1560, 720)
	var s := OS.get_environment("TF_PROBE_SIZE")
	if "x" in s:
		sz = Vector2i(int(s.split("x")[0]), int(s.split("x")[1]))
	DisplayServer.window_set_size(sz)
	root.size = sz
	for t in OS.get_environment("TF_FRAMES").split(",", false):
		var kv := t.split(":")
		# "s23:1.5" names a segment by the v5 shot it was cut from (its tag "v5 23"), for films
		# where one shot number spans several segments (the V6 short cut)
		_want.append([kv[0] if kv[0].begins_with("s") else int(kv[0]), float(kv[1])])
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	var host := Node.new()
	add_child(host)
	var t0 := Time.get_ticks_msec()
	_watch()
	var opts := {"hero": hero}
	if OS.get_environment("TF_PROBE_V5") != "":
		opts["v5"] = true
	if OS.get_environment("TF_PROBE_RIFT") != "":
		opts["rift"] = true
	var film := OS.get_environment("TF_PROBE_FILM")   # an arrival film id (ch1..epilogue, finale); empty: the opening
	var skipped: bool
	if film != "":
		skipped = await Arrival.play(host, film, opts)
	else:
		skipped = await Prologue.play(host, opts)
	print("film done in %d ms, skipped %s" % [Time.get_ticks_msec() - t0, skipped])
	get_tree().quit(0)

func _find_player() -> Node:
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n.get_script() == preload("res://cine/cine_player.gd"):
			return n
	return null

func _watch() -> void:
	while true:
		await get_tree().process_frame
		if _player == null or not is_instance_valid(_player):
			_player = _find_player()
			if _player == null:
				continue
		# the shot that has begun (during a dip the runner already points at the next one)
		var n := int(_player._shot.get("n", 0))
		if n == 0:
			continue
		var seg := "s" + str(_player._shot.get("tag", "")).trim_prefix("v5 ")
		var t: float = _player._t
		if OS.get_environment("TF_PROBE_FAST") != "":
			var near := false
			for w in _want:
				near = near or (_is(w[0], n, seg) and t >= w[1] - 0.5)
			var vp := _player.get_viewport() as SubViewport
			if vp:
				vp.scaling_3d_scale = 1.0 if near else 0.17
		for w in _want.duplicate():
			if _is(w[0], n, seg) and t >= w[1]:
				_want.erase(w)
				await RenderingServer.frame_post_draw
				var img := get_tree().root.get_texture().get_image()
				var nm := "%02d-%s-%04.1f" % [n, seg, w[1]] if w[0] is String else "%02d-%04.1f" % [n, w[1]]
				img.save_png(_out + "/" + nm + ".png")
				print("saved ", nm, " (t %.2f)" % t)

func _is(key, n: int, seg: String) -> bool:
	return (key is int and key == n) or (key is String and key == seg)
