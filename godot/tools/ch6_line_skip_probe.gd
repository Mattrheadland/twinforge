extends Node
## Probe (the Mountaintop film, after tools/line_skip_probe.gd): a tap on SKIP moves on one box,
## holding it about a second skips the scene, and every spoken line shows its own words.
## Part 1 plays shots 11 to the end (TF_PROBE_ID=ch6: 11-16, ch6_hiding: 11-15) and checks:
##   - while any line plays, the subtitle on screen is that line's box, and the boxes put
##     together are the line word for word (with the speaker's name, blank for a hiding Czernobog)
##   - shot 11: a tap mid-line ends it and the film goes on to shot 12 at once
##   - shot 12: a tap before the line starts starts it at once; a double tap counts once
##   - shot 13 and 14 play out on their own (no tap): their lines finish and they move on
##   - a line in two boxes: a tap shows the second box
##   - the last shot: a tap on its line ends it, the hold plays, and the film ends as watched
## Part 2 plays from shot 1 and holds SKIP for 1.2 s mid-line in shot 2: the film ends, skipped.
##   godot --headless --path godot res://tools/ch6_line_skip_probe.tscn
var _player: Node
var passed := 0
var failed := 0
var id := "ch6"

func ok(c: bool, what: String) -> void:
	if c:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)

func _ready() -> void:
	_go.call_deferred()

## a label of the subtitle now on screen (not one of the last line's, freed this frame)
func _live(l: Node) -> bool:
	var n := l
	while n != null and n != _player._sub_root:
		if n.is_queued_for_deletion():
			return false
		n = n.get_parent()
	return (l as Control).visible

func _sub_text() -> String:
	var best := ""
	for l in _player._sub_root.find_children("*", "Label", true, false):
		if _live(l) and str(l.text).length() > best.length():
			best = str(l.text)
	return best

func _sub_all() -> Array:
	var out := []
	for l in _player._sub_root.find_children("*", "Label", true, false):
		if _live(l):
			out.append(str(l.text))
	return out

func _tap() -> void:
	_player._skip.button_down.emit()
	await get_tree().process_frame
	_player._skip.button_up.emit()

func _find_player() -> void:
	_player = null
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n.get_script() == preload("res://cine/cine_player.gd"):
			_player = n

func _go() -> void:
	if OS.get_environment("TF_PROBE_ID") != "":
		id = OS.get_environment("TF_PROBE_ID")
	var last := 15 if id == "ch6_hiding" else 16
	var res := [false, true]
	var run := func():
		res[1] = await Arrival.play(self, id, {"hero": "rex", "from": 11, "to": last})
		res[0] = true
	run.call()
	var frames := 0
	var done := {}
	var seen_shots := []
	while not res[0] and frames < 40000:
		await get_tree().process_frame
		frames += 1
		if _player == null or not is_instance_valid(_player):
			_find_player()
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
			if not done.has("join%d" % n):
				done["join%d" % n] = true
				var joined := " ".join(_player._pages.map(func(p): return str(p.text)))
				ok(joined == full, "shot %d: its boxes put together are the line word for word" % n)
				var who := str(L.get("who", ""))
				var names := _sub_all()
				if who == "nightwing" and _player.style.hiding:
					ok(not names.has("CZERNOBOG"), "shot %d: the hiding Czernobog isn't named" % n)
				elif who in ["pip", "hunter", "arthur", "nightwing"]:
					ok(names.size() >= 2, "shot %d: the speaker's name shows over the line %s" % [n, names])
		if n == 11 and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.8 and not done.has("t11"):
			done["t11"] = true
			await _tap()
			ok(_player._line_done, "shot 11: a tap ends the Hunter's line")
			ok(not _player._vo.playing, "shot 11: his voice stops")
			done["t11_at"] = frames
		if n == 12 and done.has("t11_at") and not done.has("n12"):
			done["n12"] = true
			ok(frames - int(done.t11_at) < 120, "shot 12 starts right after the tap (%d frames)" % (frames - int(done.t11_at)))
		if n == 12 and not _player._line_on and _player._t > 0.3 and _player._t < _player._line_at - 0.3 and not done.has("t12"):
			done["t12"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._line_on, "shot 12: a tap before the Hunter speaks starts his line at once")
			var before := int(_player._shot.get("n", 0))
			await _tap()
			ok(_player._line_on and not _player._line_done and int(_player._shot.get("n", 0)) == before, "shot 12: a double tap counts once")
		if n >= 13 and n < last and _player._line_on and _player._pages.size() > 1 and _player._page == 0 and _player._t > _player._line_at + 0.8 and not done.has("page"):
			done["page"] = true
			await get_tree().create_timer(0.35).timeout
			await _tap()
			ok(_player._page == 1 and not _player._line_done, "shot %d: a tap shows the second box" % n)
		if n == last and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.6 and not done.has("tlast"):
			done["tlast"] = true
			await get_tree().create_timer(0.35).timeout
			# a two-box last line: first tap pages, second ends
			for k in 3:
				if not is_instance_valid(_player) or _player._line_done:
					break
				await _tap()
				await get_tree().create_timer(0.3).timeout
			ok(not is_instance_valid(_player) or _player._line_done, "shot %d: taps end the last line" % n)
	for i in 30:
		await get_tree().process_frame
	ok(res[0], "the film ended")
	ok(not res[1], "a tap on the last line ends the film as watched, not skipped")
	var want := range(11, last + 1)
	ok(seen_shots == want, "every shot from 11 to %d played, none jumped (%s)" % [last, seen_shots])
	for k in ["t11", "t12", "tlast"]:
		ok(done.has(k), "check %s ran" % k)
	# part 2: hold to skip the whole scene
	_player = null
	var res2 := [false, false]
	var run2 := func():
		res2[1] = await Arrival.play(self, id, {"hero": "rex", "from": 2})
		res2[0] = true
	run2.call()
	var held := false
	frames = 0
	while not res2[0] and frames < 6000:
		await get_tree().process_frame
		frames += 1
		if _player == null or not is_instance_valid(_player):
			_find_player()
			continue
		if not held and int(_player._shot.get("n", 0)) == 2 and _player._line_on and not _player._line_done and _player._t > _player._line_at + 0.4:
			held = true
			_player._skip.button_down.emit()
			await get_tree().create_timer(1.2).timeout
			_player._skip.button_up.emit()
	for i in 30:
		await get_tree().process_frame
	ok(held and res2[0] and res2[1], "holding SKIP 1.2 s skips the scene (ended %s, skipped %s)" % [res2[0], res2[1]])
	ok(get_node_or_null(Arrival.layer_name(id)) == null, "the film stage is freed after the hold-skip")
	print("ch6 line skip probe (%s): %d passed, %d failed" % [id, passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
