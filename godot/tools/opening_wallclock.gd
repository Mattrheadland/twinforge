# Plays the opening film headless and prints how long it really runs, shot by shot (wall clock,
# transitions included).   godot --headless --path godot -s res://tools/opening_wallclock.gd
extends SceneTree

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	for i in 2:
		await process_frame
	var Pro = load("res://cine/prologue.gd")
	var host := Node.new()
	root.add_child(host)
	var hero := OS.get_environment("TF_HERO")
	if hero == "":
		hero = "rex"
	var t0 := Time.get_ticks_msec()
	var done := [false]
	var run := func():
		await Pro.play(host, {"hero": hero, "v5": true})
		done[0] = true
	run.call()
	var last := -1
	var player: Node = null
	var started := -1
	while not done[0]:
		await process_frame
		if player == null:
			var f := host.get_node_or_null("PrologueFilm")
			if f:
				for n in f.find_children("*", "", true, false):
					if "shots" in n and "_line_on" in n:
						player = n
		elif int(player._i) != last and bool(player._running):
			last = int(player._i)
			if started < 0:
				started = Time.get_ticks_msec()
			print("shot idx %d at %.1f" % [last, (Time.get_ticks_msec() - started) / 1000.0])
		if Time.get_ticks_msec() - t0 > 400000:
			break
	print("FILM %.1f s (from first shot), %.1f s total" % [(Time.get_ticks_msec() - started) / 1000.0, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0)
