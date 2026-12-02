extends Node
## Render check for the Mountaintop film (cine/arrival.gd + cine/styles/arrival_ch6.gd), copied
## from tools/ch1_film_probe.gd. TF_PROBE_ID=ch6 (default) or ch6_hiding.
## plays it through Arrival.play (the call story mode makes) and saves one PNG per shot, a moment
## into the line once the camera has settled (shot 0: mid title card). Prints each shot's start
## in film time, so the run also measures the runtime. Use a fixed frame rate so slow software
## rendering doesn't skip moments:
##   TF_PROBE_OUT=DIR TF_PROBE_HERO=rex xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 6 --path . res://tools/ch6_film_probe.tscn
## Also saves a frame of every cutaway / new set-up inside a shot (ID-shotN-cutK), frames through
## the wordless action shots (ID-shotN-tT), and prints the draw calls and visible lights of each
## saved frame (a phone budget check).
## TF_CINE_ONLY=3,5 renders just those shots. TF_PROBE_SIZE=1280x720 (default).
var out := ""
var _shot_seen := {}
var _clock := 0.0
var _player: Node
var _done := false
var _last_cam = null
var _last_shot = null
var _cut_n := 0
var _cut_at := INF
var id := "ch6"
var _max_draw := 0

func _ready() -> void:
	_main.call_deferred()

func _main() -> void:
	var root := get_tree().root
	out = OS.get_environment("TF_PROBE_OUT")
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	var sz := OS.get_environment("TF_PROBE_SIZE").split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1])) if sz.size() == 2 else Vector2i(1280, 720)
	if OS.get_environment("TF_PROBE_ID") != "":
		id = OS.get_environment("TF_PROBE_ID")
	var t0 := Time.get_ticks_msec()
	var skipped: bool = await Arrival.play(self, id, {"hero": hero})
	_done = true
	print("film done: film time %.1f s (wall %d s), skipped %s, max draw calls %d" % [_clock, (Time.get_ticks_msec() - t0) / 1000, skipped, _max_draw])
	get_tree().quit(0)

func _process(dt: float) -> void:
	if _done:
		return
	if _player == null or not is_instance_valid(_player):
		var f := get_node_or_null(Arrival.layer_name(id))
		if f:
			for n in f.find_children("*", "", true, false):
				if n.has_method("play") and "shots" in n and "_line_on" in n:
					_player = n
		return
	_clock += dt
	var i: int = _player._i
	if i < 0 or i >= _player.shots.size():
		return
	var s: Dictionary = _player.shots[i]
	var n := int(s.get("n", -1))
	var key := "start%d" % n
	if not _shot_seen.has(key):
		_shot_seen[key] = true
		print("shot %d starts at film time %.2f" % [n, _clock])
	if not is_same(_player._shot, s):
		return   # still closing the previous shot (its line state is stale until _begin)
	# a cutaway or new set-up inside the shot: one frame once it has settled a little
	if not is_same(_last_shot, s):
		_last_shot = s
		_last_cam = _player._cam
		_cut_at = INF
	if not is_same(_player._cam, _last_cam):
		if true:
			_cut_n += 1
			_cut_at = _player._t + minf(0.9, float(_player._cam.get("move", 0.0)) * 0.6 + 0.3)
		_last_cam = _player._cam
	if _player._t >= _cut_at:
		_cut_at = INF
		_save("%s-shot%d-cut%d" % [id, n, _cut_n])
	# the shot's opening set-up (a close-up a cut later replaces)
	if not _shot_seen.has("open%d" % n) and _player._t >= 0.9 and n > 0:
		_shot_seen["open%d" % n] = true
		_save("%s-shot%d-open" % [id, n])
	# wordless action: a frame every 0.8 s
	if not _player._line_on and _player._line_at == INF:
		var k := int(_player._t / 0.8)
		if k >= 1 and not _shot_seen.has("t%d_%d" % [n, k]):
			_shot_seen["t%d_%d" % [n, k]] = true
			_save("%s-shot%d-t%02d" % [id, n, k])
	if _shot_seen.has(n):
		return
	var want := false
	if _player._line_on:
		want = _player._t >= _player._line_at + minf(1.6, _player._line_len * 0.45)
	elif n == 0:
		want = _player._t >= 3.0
	if want:
		_shot_seen[n] = true
		_save("%s-shot%d" % [id, n])

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	if out != "":
		get_tree().root.get_texture().get_image().save_png(out + "/" + name + ".png")
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var ob := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	_max_draw = maxi(_max_draw, dc)
	var lights := 0
	if _player and is_instance_valid(_player):
		for l in _player.find_children("*", "Light3D", true, false):
			if (l as Light3D).is_visible_in_tree():
				lights += 1
	print("saved %s at film time %.2f  draws %d objects %d lights %d" % [name, _clock, dc, ob, lights])
