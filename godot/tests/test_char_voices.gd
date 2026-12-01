extends SceneTree
## Every story line Pip, the Hunter and Czernobog speak plays in their own voice (no line
## falls back to Emma halfway), and every clip a manifest names is a real key.
##   godot --headless -s res://tests/test_char_voices.gd

var passed := 0
var failed := 0

func ok(c: bool, what: String) -> void:
	if c:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var snd = root.get_node("Sound")
	var D = root.get_node("Data")
	var names := {}
	for id in TFStory.ZOO_ORDER:
		names[id] = Roster.display_name(id) if (Roster.HEROES.has(id) or Roster.MINIONS.has(id)) else str(D.char_def(id).get("name", id))
	var per := {}
	for j in TFStory.voiced_lines(names):
		var v: String = j.voice
		ok(FileAccess.file_exists("res://data/voice_%s.json" % v), "voice_%s.json exists" % v)
		var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/voice_%s.json" % v)).get("clips", {})
		var whole := true
		for ph in snd.phrases(str(j.text)):
			var plan = snd.plan_phrase(ph, clips)
			if plan == null or plan.is_empty():
				whole = false
		ok(whole, "%s says it all: %s" % [v, j.text])
		per[v] = per.get(v, 0) + 1
	ok(per.get("pip", 0) > 50 and per.get("czernobog", 0) >= 5 and per.get("hunter", 0) >= 5, "all three voices have lines: %s" % per)
	var sc := FileAccess.get_file_as_string("res://ui/story_card.gd")
	ok(sc.contains("\"pip\": \"pip\"") and sc.contains("\"nightwing\": \"czernobog\""), "story cards use the character voices")
	print("test_char_voices: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
