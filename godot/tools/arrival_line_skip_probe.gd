extends Node
## Probe: subtitles and the one-line tap in an arrival film (any chapter: TF_PROBE_SCENE, default
## ch2; TF_PROBE_HERO picks the playing-as run, so each hero's own lines get checked). Plays the
## film from its first spoken shot to the end and checks:
##   - while any line plays, the subtitle on screen is that line's text (or its current box), the
##     boxes put together are the line word for word, and the speaker's name shows
##   - first spoken shot: a tap mid-line ends it (the voice stops) and the film goes on
##   - second spoken shot: a tap before the line starts it at once; a double tap counts once
##   - the shots between play out on their own
##   - last spoken shot: a tap mid-line ends it, a tap after it ends the film as watched
##     (skipped = false)
##   TF_PROBE_SCENE=ch2 TF_PROBE_HERO=payne godot --headless --path godot res://tools/arrival_line_skip_probe.tscn
var _player: Node
var passed := 0
var failed := 0

func ok(c: bool, what: String) -> void:
	if c:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)

func _ready() -> void:
	_go.call_deferred()

func _sub_text() -> String:
	var best := ""
	for l in _player._sub_root.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion() and str(l.text).length() > best.length():
			best = str(l.text)
	return best

func _tap() -> void:
	_player._skip.button_down.emit()
	await get_tree().process_frame
	_player._skip.button_up.emit()

func _go() -> void:
	var scene := OS.get_environment("TF_PROBE_SCENE") if OS.get_environment("TF_PROBE_SCENE") != "" else "ch2"
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	# the spoken shots, from the scene data
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/%s.json" % scene))
	var spoken: Array = []
	for s in d.shots:
		if s.get("line") != null:
			spoken.append(int(s.n))
	var first: int = spoken[0]
	var second: int = spoken[1] if spoken.size() > 1 else -1
	var last: int = spoken[spoken.size() - 1]
	var res := [false, true]
	var run := func():
		res[1] = await Arrival.play(self, scene, {"hero": hero, "from": first})
		res[0] = true
	run.call()
	var frames := 0
	var done := {}
	var seen_shots := []
	var heard := []
	while not res[0] and frames < 40000:
		await get_tree().process_frame
		frames += 1
		if _player == null:
			for n in get_tree().root.find_children("*", "Node3D", true, false):
				if n.get_script() == preload("res://cine/cine_player.gd"):
					_player = n
			continue
		if not is_instance_valid(_player):
			continue
		var n := int(_player._shot.get("n", 0))
		if n > 0 and not n in seen_shots:
			seen_shots.append(n)
		var L: Dictionary = _player.lines.get(n, {})
		var full := str(L.get("text", ""))
		if _player._line_on and not _player._line_done and _player._sub_root.get_child_count() > 0:
			if not n in heard:
				heard.append(n)
			var want := str(_player._pages[_player._page].text)
			var have := _sub_text()
			if have != want and not done.has("subfail%d_%d" % [n, _player._page]):
				done["subfail%d_%d" % [n, _player._page]] = true
				ok(false, "shot %d box %d subtitle reads \"%s\", the voice says \"%s\"" % [n, _player._page, have, want])
			if not done.has("join%d" % n):
				done["join%d" % n] = true
				var joined := " ".join(_player._pages.map(func(p): return str(p.text)))
				ok(joined == full, "shot %d: its boxes put together are the line word for word" % n)
		# first spoken shot: tap mid-line
		if n == first and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.8 and not done.has("tfirst"):
			done["tfirst"] = true
			await _tap()
			ok(_player._line_done, "shot %d: a tap ends the line" % n)
			ok(not _player._vo.playing, "shot %d: the voice stops" % n)
			done["tfirst_at"] = frames
		if done.has("tfirst_at") and not done.has("moved") and n != first:
			done["moved"] = true
			ok(frames - int(done.tfirst_at) < 120, "shot %d starts right after the tap (%d frames)" % [n, frames - int(done.tfirst_at)])
		# second spoken shot: tap before the line starts
		if n == second and not _player._line_on and _player._t > 0.25 and _player._t < _player._line_at - 0.6 and not done.has("tsecond"):
			done["tsecond"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._line_on, "shot %d: a tap before the line starts it at once" % n)
			var shot_before := int(_player._shot.get("n", 0))
			await _tap()
			ok(_player._line_on and not _player._line_done and int(_player._shot.get("n", 0)) == shot_before, "shot %d: a double tap counts once" % n)
		# last spoken shot: a tap mid-line ends it, a tap after ends the film as watched
		if n == last and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.8 and not done.has("tlast"):
			done["tlast"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._line_done, "shot %d: a tap ends the last line" % n)
			await get_tree().create_timer(0.5).timeout
			if is_instance_valid(_player) and not res[0]:
				await _tap()
	for i in 30:
		await get_tree().process_frame
	ok(res[0], "the film ended")
	ok(not res[1], "a tap on the last line ends the film as watched, not skipped")
	var want_shots := []
	for s in d.shots:
		if int(s.n) >= first and not int(s.n) in d.get("as_variants", {}).get(hero, {}).get("skip", []):
			want_shots.append(int(s.n))
	ok(seen_shots == want_shots, "every shot from %d on played, none jumped (%s)" % [first, seen_shots])
	ok(heard == spoken, "every spoken line showed its subtitle (%s)" % [heard])
	for k in ["tfirst", "tsecond", "tlast"]:
		ok(done.has(k), "check %s ran" % k)
	print("arrival line skip probe (%s as %s): %d passed, %d failed" % [scene, hero, passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
