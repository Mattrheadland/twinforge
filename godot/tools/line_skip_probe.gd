extends Node
## Probe: a tap on SKIP moves on one box (Matt, Dec 2), and every spoken line shows its own words.
## Plays the opening's last shots (32-36, Pip's wake-up) and checks:
##   - while any line plays, the subtitle on screen is that line's text (or its current box) and
##     the boxes put together are the line word for word
##   - shot 32: a tap mid-line ends it and the film goes on to shot 33
##   - shot 33: a tap before the line starts starts it at once
##   - a double tap counts once
##   - shot 35: a tap mid-line shows the second box and the voice jumps to it
##   - shot 36 (the last line): a tap ends the film as watched (skipped = false)
##   godot --headless --path godot res://tools/line_skip_probe.tscn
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
	var res := [false, true]
	var run := func():
		res[1] = await Prologue.play(self, {"hero": "rex", "v5": true, "from": 32, "to": 36})
		res[0] = true
	run.call()
	var frames := 0
	var done := {}
	var seen_shots := []
	var page_text := {}
	while not res[0] and frames < 30000:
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
			var want := str(_player._pages[_player._page].text)
			var have := _sub_text()
			if have != want and not done.has("subfail%d_%d" % [n, _player._page]):
				done["subfail%d_%d" % [n, _player._page]] = true
				ok(false, "shot %d box %d subtitle reads \"%s\", the voice says \"%s\"" % [n, _player._page, have, want])
			page_text["%d_%d" % [n, _player._page]] = want
			var joined := " ".join(_player._pages.map(func(p): return str(p.text)))
			if not done.has("join%d" % n):
				done["join%d" % n] = true
				ok(joined == full, "shot %d: its boxes put together are the line word for word" % n)
		# shot 32: tap mid-line
		if n == 32 and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.8 and not done.has("t32"):
			done["t32"] = true
			await _tap()
			ok(_player._line_done, "shot 32: a tap ends the narrator's line")
			ok(not _player._vo.playing, "shot 32: her voice stops")
			done["t32_at"] = frames
		if n == 33 and done.has("t32_at") and not done.has("n33"):
			done["n33"] = true
			ok(frames - int(done.t32_at) < 120, "shot 33 starts right after the tap (%d frames)" % (frames - int(done.t32_at)))
		# shot 33: tap before the line starts
		if n == 33 and not _player._line_on and _player._t > 0.25 and _player._t < _player._line_at - 0.3 and not done.has("t33"):
			done["t33"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._line_on, "shot 33: a tap before Pip speaks starts his line at once")
			# double tap: the second tap within the gap does nothing
			var shot_before := int(_player._shot.get("n", 0))
			await _tap()
			ok(_player._line_on and not _player._line_done and int(_player._shot.get("n", 0)) == shot_before, "shot 33: a double tap counts once")
		# shot 34: let it play out on its own (no tap): the line must finish and move on
		# shot 35: a tap mid-line jumps to the second box
		if n == 35 and _player._line_on and not _player._line_done and _player._page == 0 and _player._t > _player._line_at + 1.0 and not done.has("t35"):
			done["t35"] = true
			ok(_player._pages.size() == 2, "shot 35 shows in two boxes (%d)" % _player._pages.size())
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._page == 1, "shot 35: a tap shows the second box")
			ok(not _player._line_done, "shot 35: the line goes on in the second box")
			if _player._vo.playing:
				ok(_player._vo.get_playback_position() >= 5.4, "shot 35: the voice jumps to the second box (%.2f)" % _player._vo.get_playback_position())
			ok(_sub_text().begins_with("Find the Star Shards"), "shot 35: the second box reads \"%s\"" % _sub_text())
		if n == 36 and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.6 and not done.has("t36"):
			done["t36"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._line_done, "shot 36: a tap ends the last line")
	for i in 30:
		await get_tree().process_frame
	ok(res[0], "the film ended")
	ok(not res[1], "a tap on the last line ends the film as watched, not skipped")
	ok(seen_shots == [32, 33, 34, 35, 36], "every shot from 32 to 36 played, none jumped (%s)" % [seen_shots])
	for k in ["t32", "t33", "t35", "t36"]:
		ok(done.has(k), "check %s ran" % k)
	print("line skip probe: %d passed, %d failed" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
