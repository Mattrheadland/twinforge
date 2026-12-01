# Dev (graphics thread): CPU cost of each hit effect kind and of a full impact.
#   godot --headless --fixed-fps 60 --rendering-method gl_compatibility --path . -s res://tools/hitcost_probe.gd
extends SceneTree

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var host := Node.new()
	root.add_child(host)
	var b = load("res://scenes/battle/battle.gd").new()
	b.setup({"hero": "rex", "foe": "tree", "arena": "bedroom"})
	host.add_child(b)
	for i in 60 * 7:
		await process_frame
	var at: Vector3 = b._center("foe")
	var foot: Vector3 = b.F.foe.global_position
	var col := Color(1.0, 0.55, 0.15)
	var rows := []
	for k in AttackFx.HIT_KINDS:
		var ts := []
		for r in 6:
			var t0 := Time.get_ticks_usec()
			AttackFx.hit(b, k, at, col, 1.0, foot)
			ts.append((Time.get_ticks_usec() - t0) / 1000.0)
			for i in 40:
				await process_frame
		ts.sort()
		rows.append([ts[ts.size() / 2], k, ts[0], ts[-1]])
	rows.sort()
	rows.reverse()
	for r in rows:
		print("HIT %-10s med=%.2f min=%.2f max=%.2f" % [r[1], r[0], r[2], r[3]])
	# whole impact paths
	var mv := {"afx": ["pow"], "sig": "", "name": "Test"}
	for name in ["impact_own", "impact_plain", "word", "light"]:
		var ts := []
		for r in 6:
			var t0 := Time.get_ticks_usec()
			match name:
				"impact_own": b._impact("foe", col, 1.0, {}, mv)
				"impact_plain": b._impact("foe", col, 1.0, {}, {})
				"word": b.word("BAM!", at, col, 1.0)
				"light":
					var fl = b.fx.light(at, col, 8.0, 6.0, false)
					b.later(0.3, fl.queue_free)
			ts.append((Time.get_ticks_usec() - t0) / 1000.0)
			for i in 60:
				await process_frame
		ts.sort()
		print("PATH %-12s med=%.2f min=%.2f max=%.2f" % [name, ts[3], ts[0], ts[-1]])
	quit()
