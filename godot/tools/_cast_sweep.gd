# Cast sweep: real fights in auto mode, shots at intro / mid / result, perf numbers.
# usage: -- <outdir> hero:foe:arena[:lose][:vs] ...
extends SceneTree
var out := ""
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run(Array(args.slice(1)))
func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_environment("NOSHOT") != "":
		return
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.82)
func _run(specs: Array) -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	var rs := RenderingServer
	for sp in specs:
		var p: PackedStringArray = String(sp).split(":")
		var lose := "lose" in p
		var win := "win" in p
		var vs := "vs" in p
		var tag := "%s-%s-%s%s" % [p[0], p[1], p[2], "-lose" if lose else ("-win" if win else "")]
		game.start_battle({"hero": p[0], "foe": p[1], "arena": p[2], "from": "menu", "vs": vs})
		var t0 := Time.get_ticks_msec()
		var bt := -1
		var maxd := 0
		var maxp := 0
		var maxproc := 0.0
		var sum_proc := 0.0
		var n := 0
		var shots := [0.6, 1.6, 3.0]
		var next_mid := 6.0
		var vs_shot := false
		var lowered := false
		var result := ""
		while Time.get_ticks_msec() - t0 < 180000:
			await process_frame
			var cur = game.current
			var cname: String = game.current_name
			if cname == "vs" and not vs_shot and Time.get_ticks_msec() - t0 > 900:
				_shot(tag + "-0vs")
				vs_shot = true
			if cname == "battle":
				if bt < 0:
					bt = Time.get_ticks_msec()
				var el := (Time.get_ticks_msec() - bt) / 1000.0
				if el > 1.0:
					var d := rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
					var pr := rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
					var pc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
					if pc > float(OS.get_environment("HITCH_MS") if OS.get_environment("HITCH_MS") != "" else "40"):
						print("HITCH %s el=%.1f proc=%.0fms shot=%s phase=%s" % [tag, el, pc, cur.get("shot_name"), cur.get("phase")])
					maxd = max(maxd, d); maxp = max(maxp, pr); maxproc = max(maxproc, pc); sum_proc += pc; n += 1
				if shots.size() > 0 and el > shots[0] + 0.0:
					_shot("%s-1intro%.1f" % [tag, shots[0]])
					shots.pop_front()
				elif el > next_mid:
					_shot("%s-2mid%03d-%s" % [tag, int(next_mid), cur.get("shot_name")])
					next_mid += float(OS.get_environment("MIDSTEP") if OS.get_environment("MIDSTEP") != "" else "7")
				if (lose or win) and not lowered and el > 4.0 and cur and "s" in cur and cur.s.has("hero"):
					cur.s["hero" if lose else "foe"].hp = 1
					lowered = true
			if cname == "result":
				await create_timer(2.5).timeout
				_shot(tag + "-3result")
				result = "result"
				break
		print("SWEEP %s screen=%s t=%.1fs draws_max=%d prims_max=%d proc_max=%.1fms proc_avg=%.2fms" % [tag, result if result != "" else game.current_name, (Time.get_ticks_msec() - t0) / 1000.0, maxd, maxp, maxproc, sum_proc / max(1, n)])
	quit()
