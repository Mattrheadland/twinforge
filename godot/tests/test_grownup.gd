# Headless test of the grown-up check, the quick setup and the play timer
# (scenes/grownup/*, core/play_time.gd, the routing in autoload/game.gd).
#   godot --headless --path godot -s res://tests/test_grownup.gd
# Grown-up screens only open through the check, however they're asked for; the
# check's numbers change every time and three misses quietly go back; the quick
# setup is offered once, after a win; time is counted only while playing; when
# the day's time is up fights give way to the rest screen until a grown-up adds
# time; old saves load with the new settings. The real save files are put back.
extends SceneTree

const PlayTime := preload("res://core/play_time.gd")
var Gate: GDScript   # loaded in _main, after the autoloads exist (gate.gd uses Sound)
const FILES := ["user://profiles.json", "user://profiles.json.bak", "user://save.json", "user://save.json.bak", "user://save_1.json",
	"user://save_1.json.bak", "user://save_2.json", "user://save_2.json.bak"]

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


func _read(p: String) -> Variant:
	return FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null


func _restore(keep: Dictionary) -> void:
	for p in FILES:
		if keep[p] == null:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(keep[p])


func _reload() -> void:
	S.index = S._load_index()
	S.slot = int(S.index.active)
	S.data = S._load_slot(S.slot)


func _main() -> void:
	G = root.get_node("Game")
	S = root.get_node("Save")
	await frames(2)
	Gate = load("res://scenes/grownup/gate.gd")
	var keep := {}
	for p in FILES:
		keep[p] = _read(p)
	for p in FILES:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_reload()

	_play_time_logic()
	_questions()
	_old_saves()
	await _gate_routing()
	await _setup_offer()
	await _timer()

	_restore(keep)
	_reload()
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	_restore(keep)
	print("test_grownup: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _play_time_logic() -> void:
	var day := "2026-12-01"
	ok(PlayTime.days_back(day, 1) == "2026-11-30" and PlayTime.days_back("2026-03-01", 1) == "2026-02-28", "days count back over month ends")
	var d := PlayTime.clean(null)
	ok(d.days is Dictionary and d.extra is Dictionary, "a missing play table is made empty")
	ok(PlayTime.clean({"days": 5, "extra": null}).days is Dictionary, "a broken play table is mended")
	PlayTime.add(d, day, 90.0)
	PlayTime.add(d, day, 30.0)
	PlayTime.add(d, PlayTime.days_back(day, 6), 600.0)
	PlayTime.add(d, PlayTime.days_back(day, 7), 900.0)
	ok(is_equal_approx(PlayTime.day_secs(d, day), 120.0), "time adds up for the day")
	ok(is_equal_approx(PlayTime.week_secs(d, day), 720.0), "the week is today and the six days before")
	d.days["2026-11-01"] = 50.0
	PlayTime.add(d, day, 1.0)
	ok(not d.days.has("2026-11-01"), "days older than two weeks are dropped")
	ok(not PlayTime.time_up(d, day, 0), "no limit (Off) is never up")
	ok(PlayTime.allowed_secs(d, day, 0) < 0.0, "Off allows any amount")
	d.days[day] = 15 * 60.0
	ok(PlayTime.time_up(d, day, 15) and not PlayTime.time_up(d, day, 30), "15 minutes played is up on a 15 minute limit only")
	PlayTime.add_extra(d, day, 15)
	ok(not PlayTime.time_up(d, day, 15) and is_equal_approx(PlayTime.allowed_secs(d, day, 15), 1800.0), "time a grown-up adds counts for today")
	ok(PlayTime.time_up(d, PlayTime.days_back(day, -1), 15) == false, "tomorrow starts fresh")
	ok(PlayTime.minutes("30") == 0 and PlayTime.minutes(null) == 0 and PlayTime.minutes(-5) == 0 and PlayTime.minutes(30.0) == 30, "odd limit values count as Off")
	ok(PlayTime.fmt(20) == "under 1 min" and PlayTime.fmt(12 * 60) == "12 min" and PlayTime.fmt(3600) == "1 hr" and PlayTime.fmt(65 * 60) == "1 hr 5 min", "times read plainly")


func _questions() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var asked := []
	var digits := RegEx.create_from_string("[0-9]")
	var all_ok := true
	for i in 200:
		if asked.size() >= 40:
			asked = []   # 56 questions in all; a visit asks at most three
		var q: Dictionary = Gate.make_question(r, asked)
		var parts: PackedStringArray = String(q.text).split(" times ")
		var a: int = (Gate.get_script_constant_map()["WORDS"] as Array).find(parts[0])
		var b: int = (Gate.get_script_constant_map()["WORDS"] as Array).find(parts[1])
		if asked.has(q.text) or digits.search(q.text) != null or a < 12 or a > 19 or b < 3 or b > 9 or int(q.answer) != a * b:
			all_ok = false
		asked.append(q.text)
	ok(all_ok, "questions are a teen times a single digit, in words, right answer, never one already asked")


func _old_saves() -> void:
	var old := {"settings": {"music": 0.3, "pathway": "growing"}, "progress": {"wins": 4}, "play": null}
	var d: Dictionary = S._merge(S.default_save(), old)
	ok(int(d.settings.dailyMinutes) == 0 and d.settings.allToysOpen == false and d.settings.setupOffered == false, "an old save gets the new settings, all off")
	ok(is_equal_approx(float(d.settings.music), 0.3) and d.settings.pathway == "growing", "an old save keeps its own settings")
	ok(d.play is Dictionary, "a broken play table falls back to an empty one")


func _gate_routing() -> void:
	G.goto("title")
	await frames()
	ok(not G.grown_up_open, "grown-up screens start locked")
	for target in ["settings", "report", "profile_edit", "setup", "more_time"]:
		G.goto(target, {"demo": true} if target == "report" else {})
		await frames()
		ok(G.current_name == "gate" and G.current.next == target, "%s opens behind the grown-up check" % target)
		G.current._leave()
		await frames()
	ok(G.current_name == "title", "backing out of the check goes back where it came from")
	# a ?scene=report link goes through Game.goto too, and keeps its own options for after
	G.goto("report", {"demo": true})
	await frames()
	ok(G.current_name == "gate" and G.current.next_args.get("demo", false), "a report link meets the check and keeps its options")
	G.current._leave()
	await frames()

	# three wrong answers: quietly back to the title, still locked
	G.goto("settings")
	await frames()
	var seen := {}
	for i in 3:
		seen[G.current.question.text] = true
		G.current.typed = str(int(G.current.question.answer) + 1)
		G.current._check()
		if i < 2:
			ok(G.current_name == "gate", "a wrong answer stays on the check (try %d)" % (i + 1))
	await frames()
	ok(seen.size() == 3, "every try brings new numbers")
	ok(G.current_name == "title" and not G.grown_up_open, "three wrong answers go back to the title, still locked")

	# the right answer opens settings; the report opens from there without asking again
	G.goto("settings")
	await frames()
	for k in str(int(G.current.question.answer)):
		G.current._key(k)
	G.current._key("OK")
	await frames()
	ok(G.current_name == "settings" and G.grown_up_open, "the right answer opens settings")
	G.goto("report")
	await frames()
	ok(G.current_name == "report", "the report opens from settings without a second check")
	G.goto("settings")
	await frames()

	# settings has the daily play time, Off by default
	var minutes := []
	var picked := ""
	for l in G.current.find_children("*", "Label", true, false):
		if (l as Label).text == "Daily play time (min)":
			for b in l.get_parent().get_children():
				if b is Button:
					minutes.append((b as Button).text)
					if (b as Button).button_pressed:
						picked = (b as Button).text
	ok(minutes == ["Off", "15", "30", "45", "60"], "settings offers Off / 15 / 30 / 45 / 60 minutes a day")
	ok(picked == "Off", "the daily play time starts Off")
	var sw: Button = null
	for l in G.current.find_children("*", "Label", true, false):
		if (l as Label).text == "All toys open":
			sw = l.get_parent().get_child(1)
	ok(sw != null and sw.text == "OFF", "All toys open is in settings and off")
	sw.pressed.emit()
	ok(S.setting("allToysOpen") == true, "the switch turns All toys open on")
	sw.pressed.emit()
	ok(S.setting("allToysOpen") == false, "and off again")

	G.goto("title")
	await frames()
	ok(not G.grown_up_open, "leaving for a kid screen locks the grown-up screens again")
	G.goto("settings")
	await frames()
	ok(G.current_name == "gate", "so settings asks again next time")
	G.current._leave()
	await frames()


func _setup_offer() -> void:
	S.set_setting("setupOffered", false)
	G.current_name = "result"   # as if on the result screen (scenes/result is another thread's)
	G.last_result = {"result": "lose"}
	G.goto("title")
	await frames()
	ok(G.current_name == "title" and not S.setting("setupOffered"), "a loss doesn't offer the setup")

	G.current_name = "result"
	G.last_result = {"result": "win"}
	G.goto("modes")
	await frames()
	ok(G.current_name == "gate" and G.current.later and G.current.next == "setup", "after a win the quick setup is offered behind the check")
	ok(S.setting("setupOffered") == true, "it's marked as offered at once")
	G.current._leave()   # LATER
	await frames()
	ok(G.current_name == "modes", "LATER carries on where the child was going")
	G.current_name = "result"
	G.goto("modes")
	await frames()
	ok(G.current_name == "modes", "it isn't offered again")

	# on another try, with a grown-up: the setup's DONE also carries on
	S.set_setting("setupOffered", false)
	G.current_name = "result"
	G.goto("modes")
	await frames()
	G.current.typed = str(int(G.current.question.answer))
	G.current._check()
	await frames()
	ok(G.current_name == "setup", "the right answer opens the quick setup")
	var labels := []
	for l in G.current.find_children("*", "Label", true, false):
		labels.append((l as Label).text)
	ok(labels.has("Learning level") and labels.has("Learning questions") and labels.has("Daily play time (min)"), "the setup asks age group, learning and daily play time")
	for b in G.current.find_children("*", "Button", true, false):
		if (b as Button).text == "DONE":
			(b as Button).pressed.emit()
	await frames()
	ok(G.current_name == "modes" and not G.grown_up_open, "DONE carries on and locks again")
	G.last_result = {}


func _timer() -> void:
	var day := PlayTime.today()
	G._play_acc = 0.0
	S.data["play"] = PlayTime.clean(null)
	S.set_setting("dailyMinutes", 0)
	G.goto("modes")
	await frames()
	G._play_acc = 0.0   # whatever the frames above counted
	# the clock runs while playing and someone has touched the screen lately
	G._touched_at = Time.get_ticks_msec()
	for i in 3:
		G._process(1.0)   # every frame counts at most half a second
	G._process(5.0)   # so does a long frame (back from the background)
	G._flush_play()
	ok(is_equal_approx(PlayTime.day_secs(S.data.play, day), 2.0), "play time counts on a play screen (%s s)" % PlayTime.day_secs(S.data.play, day))
	G._touched_at = Time.get_ticks_msec() - 200000
	G._process(1.0)
	G._flush_play()
	ok(is_equal_approx(PlayTime.day_secs(S.data.play, day), 2.0), "no touch for a while: the clock stops")
	G.goto("title")
	await frames()
	G._touched_at = Time.get_ticks_msec()
	G._process(1.0)
	G._flush_play()
	ok(is_equal_approx(PlayTime.day_secs(S.data.play, day), 2.0), "the title doesn't count as playing (%s s)" % PlayTime.day_secs(S.data.play, day))

	# time's up: fights give way to the rest screen, the title still opens
	S.set_setting("dailyMinutes", 15)
	S.data.play.days[day] = 15 * 60.0
	ok(G.time_up(), "15 minutes on a 15 minute day is up")
	for target in ["modes", "toy_pick", "battle"]:
		G.goto(target, {"hero": "rex"})
		await frames()
		ok(G.current_name == "rest", "%s shows the rest screen when time is up" % target)
	var txt := ""
	for l in G.current.find_children("*", "Label", true, false):
		txt += (l as Label).text + "\n"
	ok(txt.contains("Great playing!") and txt.contains("Time to rest your toys."), "the rest screen is gentle")
	ok(not txt.contains("0:") and not txt.contains("left"), "with no countdown")

	# a grown-up adds 15 minutes from the rest screen
	var grown: Button = null
	for b in G.current.find_children("*", "Button", true, false):
		if (b as Button).text == "GROWN-UPS":
			grown = b
	grown.pressed.emit()
	await frames()
	ok(G.current_name == "gate" and G.current.next == "more_time", "more time is behind the check")
	G.current.typed = str(int(G.current.question.answer))
	G.current._check()
	await frames()
	ok(G.current_name == "more_time", "the right answer opens more time")
	G.current._add(15)
	await frames()
	ok(G.current_name == "modes" and not G.time_up(), "+15 MIN goes back to play")
	ok(int(S.data.play.extra.get(day, 0)) == 15, "the added time is saved for today")
	S.set_setting("dailyMinutes", 0)
	ok(not G.time_up(), "with the limit Off time is never up")
