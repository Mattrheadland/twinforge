extends Node
## Render check for the Finale film (cine/arrival.gd + cine/styles/arrival_finale.gd), copied from
## tools/ch1_film_probe.gd:
## plays it through Arrival.play (the call story mode makes) and saves one PNG per shot, a moment
## into the line once the camera has settled (shot 0: mid title card). Prints each shot's start
## in film time, so the run also measures the runtime. Use a fixed frame rate so slow software
## rendering doesn't skip moments:
##   TF_PROBE_OUT=DIR TF_PROBE_HERO=rex xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 6 --path . res://tools/finale_film_probe.tscn
## Also saves a frame of every cutaway / new set-up inside a shot (finale-shotN-cutK).
## TF_CINE_ONLY=3,5 renders just those shots. TF_PROBE_SIZE=1280x720 (default).
## Also tracks draw calls (the most in any frame, per shot) for the phone budget, and saves a
## mid-shot frame of each wordless shot.
var out := ""
var _shot_seen := {}
var _clock := 0.0
var _player: Node
var _done := false
var _last_cam = null
var _last_shot = null
var _cut_n := 0
var _cut_at := INF
var _draws := {}
var _prims := {}

func _ready() -> void:
	_main.call_deferred()

func _main() -> void:
	var root := get_tree().root
	out = OS.get_environment("TF_PROBE_OUT")
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	var sz := OS.get_environment("TF_PROBE_SIZE").split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1])) if sz.size() == 2 else Vector2i(1280, 720)
	var t0 := Time.get_ticks_msec()
	var skipped: bool = await Arrival.play(self, "finale", {"hero": hero})
	_done = true
	var worst := 0
	for k in _draws:
		print("shot %d: max draw calls %d, max primitives %d" % [k, _draws[k], _prims[k]])
		worst = maxi(worst, _draws[k])
	print("max draw calls in any frame: %d; static memory %.0f MB, video %.0f MB" % [worst,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	print("film done: film time %.1f s (wall %d s), skipped %s" % [_clock, (Time.get_ticks_msec() - t0) / 1000, skipped])
	get_tree().quit(0)

func _process(dt: float) -> void:
	if _done:
		return
	if _player == null or not is_instance_valid(_player):
		var f := get_node_or_null(Arrival.layer_name("finale"))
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
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var pc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_draws[n] = maxi(int(_draws.get(n, 0)), dc)
	_prims[n] = maxi(int(_prims.get(n, 0)), pc)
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
		_save("finale-shot%d-cut%d" % [n, _cut_n])
	# the shot's opening set-up (a close-up a cut later replaces)
	if not _shot_seen.has("open%d" % n) and _player._t >= 0.9 and n > 0:
		_shot_seen["open%d" % n] = true
		_save("finale-shot%d-open" % n)
	if _shot_seen.has(n):
		return
	var want := false
	if _player._line_on:
		want = _player._t >= _player._line_at + minf(1.6, _player._line_len * 0.45)
	elif s.get("line", true) is bool and s.get("line", true) == false:
		want = _player._t >= 2.2
	if want:
		_shot_seen[n] = true
		_save("finale-shot%d" % n)

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	if out != "":
		get_tree().root.get_texture().get_image().save_png(out + "/" + name + ".png")
	print("saved %s at film time %.2f" % [name, _clock])
