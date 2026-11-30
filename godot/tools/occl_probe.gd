# Dev (graphics thread): how much of each toy the arena props hide in each camera shot.
#   TF_QUERY=nopcam xvfb-run ... godot --rendering-driver opengl3 --path . \
#     -s res://tools/occl_probe.gd -- WxH arena[,arena] hero:foe[,hero:foe] [outdir]
# For every shot it renders: everything, nothing but the sky, each toy alone, and
# everything but each toy. A toy's visible share is the part of its own silhouette
# that still changes the picture when it is there. Prints one "occl" line per shot.
extends SceneTree

const SHOTS := [["attack", "hero"], ["attack", "foe"], ["react", "hero"], ["react", "foe"],
	["fire", "hero"], ["fire", "foe"], ["close", "hero"], ["close", "foe"], ["charge", "hero"], ["charge", "foe"], ["ko", "hero"], ["ko", "foe"]]

var out := ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var p := a[0].split("x")
	var sz := Vector2i(int(p[0]), int(p[1]))
	DisplayServer.window_set_size(sz)
	root.size = sz
	if a.size() > 3:
		out = a[3]
	var pairs := []
	for s in a[2].split(","):
		pairs.append(s.split(":"))
	_run(Array(a[1].split(",")), pairs)

func _grab() -> Image:
	await process_frame
	await process_frame
	return root.get_texture().get_image()

func _mask(x: Image, y: Image) -> PackedByteArray:
	var w := x.get_width()
	var h := x.get_height()
	var m := PackedByteArray()
	m.resize(w * h)
	var dx := x.get_data()
	var dy := y.get_data()
	var st := dx.size() / (w * h)
	for i in w * h:
		var o := i * st
		var d := maxi(maxi(absi(dx[o] - dy[o]), absi(dx[o + 1] - dy[o + 1])), absi(dx[o + 2] - dy[o + 2]))
		m[i] = 1 if d > 24 else 0
	return m

func _run(arenas: Array, pairs: Array) -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	for arena in arenas:
		for pr in pairs:
			game.start_battle({"hero": pr[0], "foe": pr[1], "arena": arena, "from": "menu", "vs": false})
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 90000:
				await process_frame
				var bb = game.current
				if bb and is_instance_valid(bb) and bb.get("warmed") and bb.phase == "choose":
					break
			var b = game.current
			for n in [b.hud, b.word_layer, b.qlayer]:
				if n: n.visible = false
			if b.fx: b.fx.visible = false
			b.set_process(false)
			Engine.time_scale = 0.0   # freeze idle breathing so the passes line up
			var home := {"hero": b.F["hero"].global_position, "foe": b.F["foe"].global_position}
			for s in SHOTS:
				for lunge in [0.0, 0.5]:
					# the shot's moving toy: the attacker steps in on attack/fire/charge, on a hit the other toy did
					var mover: String = s[1] if s[0] in ["attack", "fire", "charge", "close"] else ("foe" if s[1] == "hero" else "hero")
					var other := "foe" if mover == "hero" else "hero"
					b.F["hero"].global_position = home["hero"]
					b.F["foe"].global_position = home["foe"]
					if lunge > 0.0:
						var d: float = home[other].x - home[mover].x
						b.F[mover].global_position.x += signf(d) * maxf(absf(d) - 1.6, 0.0) * lunge
					b.set_shot(s[0], s[1])
					b.shot_t = 1.0
					var sv: Array = b._shot()
					b.cam_pos = sv[0]; b.cam_look = sv[1]; b.cam_fov = sv[2]
					b.shake = 0.0; b.fov_kick = 0.0
					b._camera(0.0)
					var pics := {}
					for pass_ in [["all", true, true, true], ["none", false, false, false], ["hero", false, true, false], ["foe", false, false, true], ["-hero", true, false, true], ["-foe", true, true, false]]:
						b.arena.visible = pass_[1]
						b.F["hero"].visible = pass_[2]
						b.F["foe"].visible = pass_[3]
						pics[pass_[0]] = await _grab()
					b.arena.visible = true
					b.F["hero"].visible = true
					b.F["foe"].visible = true
					var res := []
					for side in ["hero", "foe"]:
						var sil := _mask(pics[side], pics["none"])
						var vis := _mask(pics["all"], pics["-" + side])
						var tot := 0
						var seen := 0
						for i in sil.size():
							if sil[i]:
								tot += 1
								seen += vis[i]
						res.append([tot, (float(seen) / tot) if tot > 0 else 1.0])
					print("occl %s %s:%s %s:%s lunge=%.1f hero=%.2f(%d) foe=%.2f(%d)" % [arena, pr[0], pr[1], s[0], s[1], lunge, res[0][1], res[0][0], res[1][1], res[1][0]])
					if out != "" and (res[0][1] < 0.8 and res[0][0] > 300 or res[1][1] < 0.8 and res[1][0] > 300):
						pics["all"].save_png("%s/%s-%s-%s-%s-%s-%.1f.png" % [out, arena, pr[0], pr[1], s[0], s[1], lunge])
			b.set_process(true)
			Engine.time_scale = 1.0
	quit()
