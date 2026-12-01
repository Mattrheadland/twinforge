# Headless test of the grown-up learning report (scenes/report/report.gd).
#   godot --headless --path godot -s res://tests/test_report.gd
# An empty save shows the "nothing yet" note; logged answers show up in the
# counts, rows and misses; time played and the daily limit show; switching a
# type off saves to offKinds; settings opens the report and DONE goes back. The
# real save is put back at the end.
extends SceneTree

var passed := 0
var failed := 0
var G: Node
var S: Node


func _initialize() -> void:
	_main.call_deferred()


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)


func frames(n := 3) -> void:
	for i in n:
		await process_frame


func _texts(n: Node) -> String:
	var out := ""
	for c in n.find_children("*", "Label", true, false):
		out += (c as Label).text + "\n"
	return out


func _main() -> void:
	G = root.get_node("Game")
	S = root.get_node("Save")
	await frames(2)
	var keep: Dictionary = S.data.duplicate(true)
	S.data = S.default_save()
	S.data["progress"]["battles"] = 3

	G.pass_gate("settings", {})   # the grown-up check itself is tested in test_grownup.gd
	await frames()
	var btn: Button = null
	for b in G.current.find_children("*", "Button", true, false):
		if (b as Button).text == "LEARNING REPORT":
			btn = b
	ok(btn != null, "settings has a LEARNING REPORT button")
	btn.pressed.emit()
	await frames()
	ok(G.current_name == "report", "the button opens the report")
	ok(_texts(G.current).contains("No questions answered yet"), "an empty save says nothing is answered yet")
	ok(_texts(G.current).contains("played today") and _texts(G.current).contains("played in the last 7 days"), "the report shows time played today and this week")
	ok(_texts(G.current).contains("daily play limit"), "the report shows the daily limit")

	# log a few answers: two right first try, one that needed help after a wrong tap
	var L: Dictionary = TFLearningLog.default_learning()
	var rng := TFRng.new(7)
	var kind := ""
	for i in 3:
		var ch: Dictionary = TFChallenges.make_math(1, rng)
		kind = ch.kind
		var q := "indep" if i < 2 else "support"
		var stats := {"firstMs": 3200, "wrongPicks": [ch.options[0]] if q == "support" else []}
		TFLearningLog.record_answer(L, ch, q, stats)
	S.data["learning"] = L
	G.goto("report")
	await frames()
	var txt := _texts(G.current)
	ok(txt.contains("Last question just now"), "the note says when the last question was")
	ok(G.current.R.all.n == 3, "all-time count is 3")
	ok(txt.contains("needed help"), "the miss shows it needed help")
	var row: Dictionary = {}
	for r in G.current.R.rows:
		if r.kind == kind:
			row = r
	ok(int(row.get("n", 0)) >= 1, "the question type has a row with answers")

	# switch that type off
	G.current._set_on(false, kind)
	await frames()
	ok((S.setting("offKinds", []) as Array).has(kind), "switching a type off saves it")
	var off_row: Dictionary = {}
	for r in G.current.R.rows:
		if r.kind == kind:
			off_row = r
	ok(off_row.get("off", false), "the row shows as off")
	G.current._set_on(true, kind)
	await frames()
	ok(not (S.setting("offKinds", []) as Array).has(kind), "switching it back on clears it")

	ok(G.current.ago(null) == "never" and G.current.ago(1000, 1000 + 90 * 60000) == "2 hr ago" and G.current.ago(0 + 1, 1 + 36 * 3600000) == "2 days ago", "ago() reads like the live game")
	ok(TFLearningLog.report_text(G.current.build()).begins_with("TwinForge learning report"), "copy text is built")

	G.current._copy()
	await frames(1)
	G.goto("settings")
	await frames()
	ok(G.current_name == "settings", "DONE goes back to settings")

	S.data = keep
	S.write()
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	print("test_report: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
