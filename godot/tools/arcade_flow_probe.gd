# Dev (graphics thread): open Quick Fight, press FIGHT, and time every frame until the
# fight is on screen; the VS card should hold the only long frames.
extends SceneTree
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var game = root.get_node("Game")
	root.add_child(load("res://scenes/boot/boot.tscn").instantiate())
	await process_frame
	while game.current == null or not is_instance_valid(game.current) or game.current_name != "title":
		await process_frame
	for i in 60: await process_frame
	game.goto("arcade", {})
	for i in 60: await process_frame
	var last := Time.get_ticks_usec()
	game.current._go()
	var t0 := Time.get_ticks_msec()
	var rows := []
	while Time.get_ticks_msec() - t0 < 20000:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		if ms > 30.0:
			rows.append("%s %.0fms" % [game.current_name, ms])
		if game.current_name == "battle" and Time.get_ticks_msec() - t0 > 6000:
			break
	print("FLOW end_scene=", game.current_name, " long_frames=", rows)
	quit()
