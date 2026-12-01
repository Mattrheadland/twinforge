## Render check for the minigame overlays: plays each game with simulated taps, saves a PNG
## mid-play per game and one result card, checks finished() fires with 1..3 stars.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://board/tools/minigame_shot.gd -- [out_dir] [level]
## Headless logic-only run (no PNGs): godot --headless --path . -s res://board/tools/minigame_shot.gd -- fast
extends SceneTree

var out := "/tmp/minigames"
var fast := false
var lvl := 2
var lines: Array[String] = []
var sounds := {}          # kind -> {name: count}
var missing := {}         # sound names with no file behind them

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "fast":
			fast = true
		elif a.is_valid_int():
			lvl = int(a)
		else:
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	_run()


func _shot(name: String) -> void:
	if fast:
		return
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	var path := "%s/%s.png" % [out, name]
	img.save_png(path)
	print("saved ", path)


func _run() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#3B8F6A")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var specs: Array = []
	if fast:
		Engine.time_scale = 6.0
		for k in ["star_catch", "pop_count", "cup_shuffle"]:
			for l in [1, 2, 3]:
				specs.append([k, l])
	else:
		specs = [["star_catch", lvl], ["pop_count", lvl], ["cup_shuffle", lvl], ["pop_count", 3], ["cup_shuffle", 3], ["pop_count", 1]]
	var fails := 0
	for spec in specs:
		var kind: String = spec[0]
		var level: int = spec[1]
		var r := await _play(kind, level, specs.find(spec))
		if r < 1 or r > 3:
			fails += 1
			printerr("FAIL %s L%d stars=%d" % [kind, level, r])
		else:
			print("ok %s L%d stars=%d" % [kind, level, r])
	var allowed := ["Catch the falling stars!", "How many balloons? Tap the number!", "Watch the star. Where did it go?", "Great job!", "Nice try!"]
	for l in lines:
		if not allowed.has(l):
			fails += 1
			printerr("FAIL unexpected say line: ", l)
	for k in sounds:
		var total := 0
		for n in sounds[k]:
			total += int(sounds[k][n])
		print("sounds %s: %d plays %s" % [k, total, str(sounds[k])])
		if total < 10:
			fails += 1
			printerr("FAIL %s played only %d sounds" % [k, total])
	for n in missing:
		fails += 1
		printerr("FAIL sound with no file or bad level: ", n)
	print("minigame_shot done, fails=%d" % fails)
	quit(1 if fails > 0 else 0)


func _play(kind: String, level: int, idx: int) -> int:
	var m := Minigames.create(kind, level)
	var got: Array[int] = [-1]
	m.say.connect(func(l: String) -> void:
		lines.append(l)
		print("  say: ", l))
	var done_count: Array[int] = [0]
	m.finished.connect(func(s: int) -> void:
		got[0] = s
		done_count[0] += 1)
	if not sounds.has(kind):
		sounds[kind] = {}
	m.sound.connect(func(n: String, pitch: float, vol: float) -> void:
		sounds[kind][n] = int(sounds[kind].get(n, 0)) + 1
		var found := ResourceLoader.exists("res://board/assets/audio/%s.mp3" % n) or ResourceLoader.exists("res://audio/sfx/%s.mp3" % n)
		if not found:
			missing[n] = true
		if pitch < 0.5 or pitch > 2.5 or vol > 6.0 or vol < -24.0:
			missing["%s (pitch %.2f vol %.1f out of range)" % [n, pitch, vol]] = true)
	root.add_child(m)
	var tag := "%s_L%d" % [kind, level]
	var shot_taken := false
	var answered := 0
	var t0 := Time.get_ticks_msec()
	if not fast and idx == 0:
		await create_timer(0.9).timeout
		await _shot("intro_" + tag)
		await create_timer(1.3).timeout
		await _shot("countdown_" + tag)
	while m._state != "result":
		await create_timer(0.1).timeout
		if Time.get_ticks_msec() - t0 > 120000:
			printerr("timeout in ", tag)
			break
		match kind:
			"star_catch":
				if m._state == "play":
					if not shot_taken and m._play_time > 6.0:
						# tap one star right before the shot so a burst shows
						if m._falling.size() > 0:
							m.tap_at(m._falling[0].position + m._frame.position)
						await create_timer(0.12).timeout
						await _shot("play_" + tag)
						shot_taken = true
					elif randf() < 0.35 and m._falling.size() > 0:
						var s: Node2D = m._falling[randi() % m._falling.size()]
						if s.position.y > 60:
							m.tap_at(s.position + m._frame.position + Vector2(randf_range(-30, 30), randf_range(-30, 30)))
			"pop_count":
				if m._state == "answer":
					if not shot_taken:
						await _shot("play_" + tag)
					var want: int = m._answer if answered != 1 else -1
					var pick: Button = null
					for b in m._num_buttons:
						var v := int(b.get_meta("value"))
						if (want > 0 and v == want) or (want < 0 and v != m._answer):
							pick = b
							break
					if pick != null:
						pick.pressed.emit()
						answered += 1
						if answered == 2:
							await create_timer(0.6).timeout
							await _shot("wrong_" + tag)
						if not shot_taken:
							await create_timer(0.35).timeout
							await _shot("react_" + tag)
							shot_taken = true
			"cup_shuffle":
				if m._state == "watch" and not shot_taken and m._star.visible and m._round == 0:
					await create_timer(0.2).timeout
					await _shot("reveal_" + tag)
					shot_taken = true
				if m._state == "watch" and m._round == 1 and not m._star.visible and m._cups[0].position.y > m._cup_y - 2.0 and answered == 1:
					await create_timer(0.15).timeout
					if m._state == "watch":
						await _shot("shuffle_" + tag)
						answered = -100
				if m._state == "pick":
					if answered < 0:
						answered = 1
					var i: int = m._star_cup if answered != 1 else (m._star_cup + 1) % m._cups.size()
					var c: Node2D = m._cups[i]
					m.tap_at(c.position + m._frame.position + Vector2(0, 40))
					answered += 1
					if answered == 1:
						await create_timer(0.7).timeout
						await _shot("picked_" + tag)
					if answered == 2:
						await create_timer(1.3).timeout
						await _shot("wrong_" + tag)
	await create_timer(3.4).timeout
	if kind == "star_catch" and m._count_label.text != str(m._caught):
		printerr("FAIL %s counter shows %s but %d were caught" % [tag, m._count_label.text, m._caught])
		got[0] = -1
	if idx == 0 or (not fast and kind == "cup_shuffle" and level == 3):
		await _shot("result_" + tag)
	# press Done
	for c in m.find_children("*", "Button", true, false):
		var b := c as Button
		if b.text == "Done":
			b.pressed.emit()
			b.pressed.emit()  # double press must still emit once
	await create_timer(0.2).timeout
	var r := got[0]
	if done_count[0] != 1:
		printerr("FAIL %s finished fired %d times" % [tag, done_count[0]])
		r = -1
	m.queue_free()
	await process_frame
	print("  %s took %.1fs (scaled)" % [tag, (Time.get_ticks_msec() - t0) / 1000.0 * Engine.time_scale])
	return r
