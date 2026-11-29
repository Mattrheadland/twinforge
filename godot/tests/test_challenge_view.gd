# Headless test of the question screen (ui/challenge_view.gd) and the learning-off input
# (ui/skill_input_view.gd).
#   godot --headless --path godot -s res://tests/test_challenge_view.gd
# Questions come from tests/fixtures/challenges.json (tools/godot-fixtures-challenges.mjs:
# real questions made by src/logic/challenges.js). Every kind is answered right first time,
# after one wrong and after two wrongs, and the quality, stats and signals are checked;
# the answer gate, cancel and the layout (banner above the gems, all on screen) too.
# Screenshots (not headless): xvfb-run godot --path godot --rendering-driver opengl3 \
#   -s res://tests/test_challenge_view.gd -- --shots   -> /tmp/claude-0/challenge_shots/
extends SceneTree

var passed := 0
var failed := 0
var view  # ui/challenge_view.gd (loaded at run time: autoloads exist only once the tree runs)
var Save: Node
var host: Control
var rights: Array = []
var wrongs: Array = []


func _initialize() -> void:
	_main.call_deferred()


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)


func _main() -> void:
	var shots := "--shots" in OS.get_cmdline_user_args()
	Save = root.get_node("Save")
	Save.data["settings"]["haptics"] = false
	Save.data["settings"]["sfx"] = 0.0
	host = Control.new()
	host.size = Vector2(1920, 1080)
	root.add_child(host)
	view = load("res://ui/challenge_view.gd").new()
	host.add_child(view)
	view.gem_right.connect(func(c, q, col): rights.append([c, q, col]))
	view.gem_wrong.connect(func(c, col): wrongs.append([c, col]))

	var f := FileAccess.open("res://tests/fixtures/challenges.json", FileAccess.READ)
	var all: Array = JSON.parse_string(f.get_as_text())
	if shots:
		await _shots(all)
		quit(0)
		return

	Engine.time_scale = 8.0
	var t_start := Time.get_ticks_msec()
	var by_kind := {}
	for ch in all:
		by_kind[ch.kind] = by_kind.get(ch.kind, 0) + 1
	var done_kind := {}
	var idx := 0
	for ch in all:
		var k: String = ch.kind
		var scen: Array = [0, 1, 2] if not done_kind.has(k) else [idx % 3]
		done_kind[k] = true
		for s in scen:
			await _answer(ch, s)
		idx += 1
	print("kinds covered: %d (%s)" % [done_kind.size(), " ".join(done_kind.keys())])

	await _gate_tests(all)
	await _cancel_test(all[0])
	await _readaloud_off_test(all)
	await _skill_tests()
	print("time: %.1f s" % ((Time.get_ticks_msec() - t_start) / 1000.0))
	print("PASS %d  FAIL %d" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _start(ch: Dictionary, opts := {}) -> Array:
	var res := [null]
	_run_into(ch, opts, res)
	return res


func _run_into(ch: Dictionary, opts: Dictionary, res: Array) -> void:
	res[0] = await view.run(ch, opts)


func _until(cond: Callable, max_ms := 20000) -> bool:
	var t := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t > max_ms:
			return false
		await process_frame
	return true


# scenario 0: right first time; 1: one wrong; 2: two wrongs (on the first step)
func _answer(ch: Dictionary, scen: int) -> void:
	var label := "%s/%s L%s scen %d" % [ch.kind, ch.get("mode", ""), ch.get("level", "?"), scen]
	rights.clear()
	wrongs.clear()
	var pathway: String = ["early", "growing", "older"][scen]
	var res := _start(ch, {"kind": "attack" if ch.domain == "math" else "special", "move": {"name": "Zap", "color": "#FF6FD8"}, "pathway": pathway})
	if not await _until(view._test_ready):
		ok(false, label + ": never ready")
		view.cancel()
		return
	if scen == 0:
		await process_frame
		_layout_check(label)
	var steps: int = ch.get("steps", [1]).size() if ch.has("steps") else 1
	var want_wrongs := scen
	var made := 0
	for st in steps:
		if not await _until(func(): return view._test_ready()):
			ok(false, label + ": step not ready")
			break
		while st == 0 and made < want_wrongs:
			var r: int = view._test_right_index()
			var wi := -1
			for i in view._gems.size():
				if i != r and view._gems[i].state == "":
					wi = i
					break
			ok(wi >= 0, label + ": a wrong gem to tap")
			view._test_tap(wi)
			made += 1
			await _until(func(): return not view._busy)
		if want_wrongs == 2 and st == 0:
			var lit := 0
			for g in view._gems:
				if g.state == "glow":
					lit += 1
			ok(lit == 1, label + ": only the right gem glows after two wrongs")
			ok(view._support, label + ": support shown")
		var r: int = view._test_right_index()
		ok(r >= 0, label + ": right gem present")
		view._test_tap(r)
	if not await _until(func(): return res[0] != null):
		ok(false, label + ": never finished")
		view.cancel()
		return
	var want: String = ["indep", "hint", "support"][scen]
	ok(res[0] == want, label + ": quality %s (want %s)" % [res[0], want])
	ok(int(view.last_stats.get("wrongs", -1)) == scen, label + ": stats wrongs")
	ok(int(view.last_stats.get("ms", -1)) >= 800, label + ": stats ms")
	ok(rights.size() == 1 and rights[0][1] == want, label + ": gem_right once with the quality")
	ok(wrongs.size() == scen, label + ": gem_wrong per wrong")
	if rights.size() == 1:
		var c: Vector2 = rights[0][0]
		ok(c.x > 0 and c.x < 1920 and c.y > 540 and c.y < 1080, label + ": gem centre on screen, low (%s)" % c)
	await process_frame
	ok(view.get_child_count() == 0 or view.get_child(0).is_queued_for_deletion(), label + ": widgets removed")


func _layout_check(label: String) -> void:
	var card: Rect2 = view._card.get_global_rect()
	var row: Rect2 = view._row.get_global_rect()
	ok(card.position.x >= 0 and card.end.x <= 1920, label + ": banner fits across (%s)" % card)
	ok(row.position.x >= 0 and row.end.x <= 1920 and row.end.y <= 1080, label + ": gems fit (%s)" % row)
	ok(card.end.y < row.position.y - 60, label + ": banner above the gems with room for the fight (%d / %d)" % [card.end.y, row.position.y])
	for g in view._gems:
		ok(g.size.x >= 126 and g.size.y >= 140, label + ": gem at least 126x140")


func _gate_tests(all: Array) -> void:
	var ch: Dictionary = all.filter(func(c): return c.kind == "count")[0]
	# a tap before 800 ms never answers
	rights.clear()
	var res := _start(ch)
	await _until(func(): return view._gems.size() > 0)
	view._test_tap(view._test_right_index())
	ok(view._wrongs == 0 and rights.is_empty() and res[0] == null, "gate: no answer before 800 ms")
	# hammering (taps 200 ms apart) never answers, however long it lasts
	var t0: float = view._now()
	while view._now() - t0 < 1600.0:
		var tw: float = view._now()
		view._test_tap((view._test_right_index() + 1) % view._gems.size())
		await _until(func(): return view._now() - tw >= 200.0)
	ok(view._wrongs == 0 and res[0] == null, "gate: a hammering burst never answers")
	# the first pause ends the burst
	var tp: float = view._now()
	await _until(func(): return view._now() - tp >= 500.0)
	view._test_tap(view._test_right_index())
	await _until(func(): return res[0] != null)
	ok(res[0] == "indep", "gate: after a pause the tap answers")


func _cancel_test(ch: Dictionary) -> void:
	var res := _start(ch)
	await _until(func(): return view._gems.size() > 0)
	view.cancel()
	await process_frame
	ok(res[0] == "support", "cancel returns support")
	ok(not view.is_running(), "cancel stops the question")
	await process_frame
	ok(view.get_child_count() == 0, "cancel removes the widgets")


func _readaloud_off_test(all: Array) -> void:
	Save.data["settings"]["readAloud"] = false
	var ch: Dictionary = all.filter(func(c): return c.kind == "letter" and c.get("mode") == "hear")[0]
	var res := _start(ch)
	await _until(view._test_ready)
	var shown := ""
	for c in view._prompt_box.get_children():
		if c is Label:
			shown = c.text
	ok(shown == ch.reveal, "read aloud off: the line names the letter (%s)" % shown)
	view._test_tap(view._test_right_index())
	await _until(func(): return res[0] != null)
	Save.data["settings"]["readAloud"] = true


func _skill_tests() -> void:
	var sv: Control = load("res://ui/skill_input_view.gd").new()
	host.add_child(sv)
	var cases := [["cheer", 900.0, "cheer"], ["ring", 1600.0, "indep"], ["ring", 3400.0, "hint"], ["ring", 2400.0, "support"], ["ring", 4800.0 + 100.0, "indep"]]
	for c in cases:
		var res := [null]
		var run_it := func(): res[0] = await sv.run({"kind": c[0]}, {"kind": "attack", "move": {"color": "#FF8A5C"}})
		run_it.call()
		await process_frame
		sv._test_tap(c[1])
		await _until(func(): return res[0] != null)
		ok(res[0] == c[2], "skill %s tap at %d ms -> %s (got %s)" % [c[0], c[1], c[2], res[0]])
	# a tap in the first 350 ms is the move tap carrying on; an untapped ring is a miss
	var res2 := [null]
	var run2 := func(): res2[0] = await sv.run("ring", {})
	run2.call()
	await process_frame
	sv._test_tap(100.0)
	ok(res2[0] == null, "skill: a settle-time tap is ignored")
	await _until(func(): return res2[0] != null, 30000)
	ok(res2[0] == "support", "skill: an untapped ring times out as support")
	var SI = load("res://core/skill_input.gd")
	ok(SI.off_input_for("early", {"timing": true}) == "cheer" and SI.off_input_for("growing", {"timing": true}) == "ring", "off_input_for")
	sv.queue_free()


# ---- screenshots (needs a display: xvfb-run) ----
func _shots(all: Array) -> void:
	var dir := "/tmp/claude-0/challenge_shots"
	DirAccess.make_dir_recursive_absolute(dir)
	var bg := ColorRect.new()
	bg.color = Color("#3A5A7A")
	bg.size = Vector2(1920, 1080)
	host.add_child(bg)
	host.move_child(bg, 0)
	var seen := {}
	for ch in all:
		var key: String = ch.kind + str(ch.get("mode", "")) + str(ch.get("form", ""))
		if seen.has(key):
			continue
		seen[key] = true
		var res := _start(ch, {"kind": "attack", "move": {"color": "#FF6FD8"}, "pathway": "growing"})
		await _until(view._test_ready)
		await create_timer(0.6).timeout
		if ch.kind in ["count", "spell"]:
			view._test_tap((view._test_right_index() + 1) % view._gems.size())
			await create_timer(0.3).timeout
			if view._gems.size() > 2:
				view._test_tap((view._test_right_index() + 2) % view._gems.size())
			await create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [dir, key])
		view.cancel()
		await process_frame
	var sv: Control = load("res://ui/skill_input_view.gd").new()
	host.add_child(sv)
	for k in ["cheer", "ring"]:
		var run_it := func(): await sv.run(k, {"move": {"color": "#FF8A5C"}})
		run_it.call()
		await create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/skill_%s.png" % [dir, k])
		sv.cancel()
		await process_frame
	print("shots in ", dir)
