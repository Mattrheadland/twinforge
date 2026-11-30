# Dev (graphics thread): frame times through VS screen -> fight switch.
#   godot --headless --path . -s res://tools/switch_probe.gd -- arena,arena
# Prints, per fight, the longest frame on the VS screen, at the switch and in the
# fight's first 2 s after warm-up. TF_NOPREBUILD=1 turns the VS-time build off.
extends SceneTree

func _initialize() -> void:
	_run()

func _run() -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	var ids := ["castle", "grandmas-woods"]
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		ids = Array(a[0].split(","))
	var pairs := [["rex", "tree"], ["rex", "tree"]]
	for i in ids.size():
		game.start_battle({"hero": "rex", "foe": "tree" if i % 2 == 0 else "bass", "arena": ids[i], "from": "menu"})
		var last := Time.get_ticks_usec()
		var vs_max := 0.0
		var sw_max := 0.0
		var fight_max := 0.0
		var t_warm := -1
		var bf := 0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 60000:
			await process_frame
			var now := Time.get_ticks_usec()
			var dt := (now - last) / 1000.0
			last = now
			var name: String = game.current_name
			var b = game.current
			if name == "vs":
				vs_max = maxf(vs_max, dt)
			elif name == "battle" and b and is_instance_valid(b):
				bf += 1
				if bf <= 3:
					sw_max = maxf(sw_max, dt)
				elif t_warm < 0:
					if b.get("warmed"):
						t_warm = Time.get_ticks_msec()
				else:
					fight_max = maxf(fight_max, dt)
					if Time.get_ticks_msec() - t_warm > 2000:
						if OS.get_environment("SWITCH_SHOT") != "":
							root.get_texture().get_image().save_png(OS.get_environment("SWITCH_SHOT") + "_" + ids[i] + ".png")
						break
		print("switch %s vs_max=%.0f switch_max=%.0f fight_max=%.0f ms" % [ids[i], vs_max, sw_max, fight_max])
		game.goto("title")
		for k in 10:
			await process_frame
	quit()
