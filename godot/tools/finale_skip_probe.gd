extends Node
## Probe (the Finale film, after tools/line_skip_probe.gd): a tap on SKIP moves on one line, holding
## SKIP about 1 s skips the scene, and every spoken line shows its own words. Plays shots 6-11
## (every one of them spoken) and checks:
##   - while any line plays, the subtitle on screen is that line's text, word for word
##   - shot 6: a tap mid-line ends it and the film goes on to the next shot
##   - the next shot: a tap before the line starts starts it at once; a double tap counts once
##   - shot 8 and 9 play out on their own (no tap)
##   - shot 10: a tap mid-line ends it
##   - shot 11 (the last line): a tap ends the film as watched (skipped = false)
## then plays shots 9-11 again and holds SKIP 1.1 s: the film ends as skipped.
##   TF_PROBE_HERO=rex godot --headless --path godot res://tools/finale_skip_probe.tscn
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

func _find_player() -> Node:
	var f := get_node_or_null(Arrival.layer_name("finale"))
	if f:
		for n in f.find_children("*", "", true, false):
			if n.get_script() == preload("res://cine/cine_player.gd"):
				return n
	return null

func _go() -> void:
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	var res := [false, true]
	var run := func():
		res[1] = await Arrival.play(self, "finale", {"hero": hero, "from": 6})
		res[0] = true
	run.call()
	var frames := 0
	var done := {}
	var seen_shots := []
	var first_spoken := -1
	var second := -1
	while not res[0] and frames < 40000:
		await get_tree().process_frame
		frames += 1
		if _player == null or not is_instance_valid(_player):
			_player = _find_player()
			continue
		if _player._shot.is_empty():
			continue
		var n := int(_player._shot.get("n", 0))
		if n > 0 and not n in seen_shots:
			seen_shots.append(n)
			if first_spoken < 0:
				first_spoken = n
			elif second < 0:
				second = n
		var L: Dictionary = _player.lines.get(n, {})
		var full := str(L.get("text", ""))
		if _player._line_on and not _player._line_done and _player._sub_root.get_child_count() > 0:
			var want := str(_player._pages[_player._page].text)
			var have := _sub_text()
			if have != want and not done.has("subfail%d_%d" % [n, _player._page]):
				done["subfail%d_%d" % [n, _player._page]] = true
				ok(false, "shot %d box %d subtitle reads \"%s\", the voice says \"%s\"" % [n, _player._page, have, want])
			var joined := " ".join(_player._pages.map(func(p): return str(p.text)))
			if not done.has("join%d" % n):
				done["join%d" % n] = true
				ok(joined == full and full != "", "shot %d: the subtitle is the line word for word (\"%s\")" % [n, joined])
		# the first shot: tap mid-line
		if n == first_spoken and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.5 and not done.has("tmid"):
			done["tmid"] = true
			await _tap()
			ok(_player._line_done, "shot %d: a tap ends the line" % n)
			ok(not _player._vo.playing, "shot %d: the voice stops" % n)
			done["tmid_at"] = frames
		if n == second and done.has("tmid_at") and not done.has("next"):
			done["next"] = true
			ok(frames - int(done.tmid_at) < 120, "shot %d starts right after the tap (%d frames)" % [n, frames - int(done.tmid_at)])
		# the second shot: tap before the line starts
		if n == second and not _player._line_on and _player._t > 0.3 and _player._t < _player._line_at - 0.4 and not done.has("tpre"):
			done["tpre"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._line_on, "shot %d: a tap before the line starts it at once" % n)
			var before := int(_player._shot.get("n", 0))
			await _tap()
			ok(_player._line_on and not _player._line_done and int(_player._shot.get("n", 0)) == before, "shot %d: a double tap counts once" % n)
		if n == 10 and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.5 and not done.has("t10"):
			done["t10"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._line_done, "shot 10: a tap ends the Hunter's line")
		if n == 11 and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.6 and not done.has("t11"):
			done["t11"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._line_done, "shot 11: a tap ends the last line")
	for i in 30:
		await get_tree().process_frame
	ok(res[0], "the film ended")
	ok(not res[1], "a tap on the last line ends the film as watched, not skipped")
	var want_shots := [6, 7, 8, 9, 10, 11] if hero != "nightwing" else [6, 8, 9, 10, 11]
	ok(seen_shots == want_shots, "every shot played in order, none jumped (%s)" % [seen_shots])
	for k in ["tmid", "next", "tpre", "t10", "t11"]:
		ok(done.has(k), "check %s ran" % k)
	for i in 10:
		await get_tree().process_frame
	ok(get_node_or_null(Arrival.layer_name("finale")) == null, "the film stage is gone after the film")
	# hold SKIP about 1 s: the whole scene is skipped
	_player = null
	var res2 := [false, false]
	var run2 := func():
		res2[1] = await Arrival.play(self, "finale", {"hero": hero, "from": 9})
		res2[0] = true
	run2.call()
	frames = 0
	while (_player == null or not is_instance_valid(_player) or _player._shot.is_empty()) and frames < 3000:
		await get_tree().process_frame
		frames += 1
		_player = _find_player()
	await get_tree().create_timer(0.8).timeout
	var shot_at := int(_player._shot.get("n", 0)) if _player else -1
	_player._skip.button_down.emit()
	await get_tree().create_timer(0.55).timeout
	ok(not res2[0] and int(_player._shot.get("n", 0)) == shot_at, "half a second held does nothing yet")
	await get_tree().create_timer(0.6).timeout
	_player._skip.button_up.emit()
	for i in 240:
		await get_tree().process_frame
		if res2[0]:
			break
	ok(res2[0] and res2[1], "holding SKIP 1.1 s skips the whole scene (returned %s, skipped %s)" % [res2[0], res2[1]])
	print("finale skip probe (%s): %d passed, %d failed" % [hero, passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
