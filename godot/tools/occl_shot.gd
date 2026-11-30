# Dev (graphics thread): renders each close camera shot of one fight so you can
# see whether arena props hide the toys.
#   TF_QUERY=nopcam xvfb-run ... godot --rendering-driver opengl3 --path . \
#     -s res://tools/occl_shot.gd -- WxH arena hero foe outdir
extends SceneTree

const SHOTS := [["wide", "hero"], ["attack", "hero"], ["attack", "foe"], ["react", "hero"], ["react", "foe"],
	["fire", "hero"], ["fire", "foe"], ["close", "hero"], ["close", "foe"], ["charge", "hero"], ["charge", "foe"]]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var p := a[0].split("x")
	var sz := Vector2i(int(p[0]), int(p[1]))
	DisplayServer.window_set_size(sz)
	root.size = sz
	_run(a[1], a[2], a[3], a[4])

func _run(arena: String, hero: String, foe: String, out: String) -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	game.start_battle({"hero": hero, "foe": foe, "arena": arena, "from": "menu", "vs": false})
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		await process_frame
		var b = game.current
		if b and is_instance_valid(b) and b.get("warmed") and b.phase == "choose":
			break
	var b = game.current
	for s in SHOTS:
		for t in [0.4, 2.0]:
			b.set_shot(s[0], s[1])
			b.shot_t = t
			var sv: Array = b._shot()
			b.cam_pos = sv[0]; b.cam_look = sv[1]; b.cam_fov = sv[2]
			b.shake = 0.0
			b._camera(0.0)
			await process_frame
			await process_frame
			b.shot_t = t
			sv = b._shot()
			b.cam_pos = sv[0]; b.cam_look = sv[1]; b.cam_fov = sv[2]
			b._camera(0.0)
			await process_frame
			await process_frame
			print("cam ", s, " t=", t, " pos=", sv[0], " look=", sv[1], " fov=", sv[2], " hero=", b.F["hero"].global_position, " foe=", b.F["foe"].global_position, " h=", b.info["hero"].height, "/", b.info["foe"].height)
			root.get_texture().get_image().save_png("%s/%s-%s-%s-%s.png" % [out, arena, s[0], s[1], str(t)])
	quit()
