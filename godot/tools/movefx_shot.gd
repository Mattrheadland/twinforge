# Dev: render each special-move effect inside the real fight scene (graphics thread).
#   godot --path . -s res://tools/movefx_shot.gd -- <outdir> [arena]
extends SceneTree

const SIGS := {"slash": 0.09, "bite": 0.1, "quake": 0.3, "nova": 0.14, "rain": 0.2, "spikes": 0.16, "spiral": 0.28}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/movefx"
	var arena: String = args[1] if args.size() > 1 else "haunted-forest"
	DirAccess.make_dir_recursive_absolute(out)
	_run(out, arena)

func _run(out: String, arena: String) -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	game.start_battle({"hero": "rex", "foe": "tree", "arena": arena, "from": "menu", "vs": false})
	var t0 := Time.get_ticks_msec()
	await process_frame
	var b = null
	while Time.get_ticks_msec() - t0 < 90000:
		b = game.current
		if b and is_instance_valid(b) and b.get("warmed"):
			break
		await process_frame
	await _wait(4.5)
	var col := Color("#FF7A1A")
	for sig in SIGS:
		var side := "foe"
		var at: Vector3 = b._center(side) + Vector3(-0.25 * b.F[side].facing, 0, 0.2)
		Engine.time_scale = 0.1
		MoveFx.play(b, side, at, col, 1.2, {"sig": sig})
		await _wait(SIGS[sig])
		root.get_texture().get_image().save_png("%s/%s.png" % [out, sig])
		Engine.time_scale = 1.0
		var rs := RenderingServer
		print("fx ", sig, " draws=", rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		await _wait(1.8)
	quit()

func _wait(sec: float) -> void:
	await create_timer(sec).timeout
