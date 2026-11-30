extends SceneTree
## Which spoken lines have no Emma clip? Uses the fixture questions plus fixed lines.
##   TF_MANIFEST=/path/manifest.json godot --headless -s res://tests/voice_coverage.gd
func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var snd = root.get_node("Sound")
	var m = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("TF_MANIFEST")))
	if m: snd.manifest = m
	var F: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/questions.json"))
	var miss := {}
	var stitched := {}
	var total := 0
	for e in F.make:
		var o = e.get("out")
		if not (o is Dictionary):
			continue
		var line := str(o.get("say", ""))
		if line == "":
			line = str(o.get("prompt", ""))
		if line == "":
			continue
		total += 1
		for ph in snd.phrases(line):
			var plan = snd.plan_phrase(ph)
			if plan == null or plan.is_empty():
				miss[ph] = miss.get(ph, 0) + 1
			elif plan.size() > 1:
				stitched[ph] = plan.size()
	var board_miss := []
	var fixed := ["Tap the number!", "Tap the cup with the star!", "How do you want to play?", "Who's playing?", "Pick your toy!",
		"Gear up!", "Evolved!", "Champion! You won the tournament!", "Who do you want to fight?", "Surprise!",
		"Tap when the ring lands!", "Ready? Fight!", "Boss battle! You can do it!", "Super move!", "Hang on!", "You win!",
		"Nice try! Let's go again!", "Tap the glowing button to attack!", "Your power is full! Tap the star for a super move!",
		"Watch out! Tap the shield to block!", "You did it! You won your first battle!", "Next up: Battle Rex", "Battle Rex versus Bog Frog!",
		"Quick Fight", "Party Board", "Battle Rex", "William Bassford", "Czernobog", "Wicked Wanda"]
	for line in fixed:
		for ph in snd.phrases(line):
			var plan = snd.plan_phrase(ph)
			if plan == null or plan.is_empty():
				board_miss.append(ph)
	print("board fallback lines missing: ", board_miss)
	print("questions: ", total, "  phrases with no clip: ", miss.size(), "  stitched phrases: ", stitched.size())
	var ks := miss.keys()
	ks.sort_custom(func(a, b): return miss[a] > miss[b])
	for k in ks.slice(0, 40):
		print("  MISS ", miss[k], "  ", k)
	var sk := stitched.keys()
	for k in sk.slice(0, 25):
		print("  STITCH ", stitched[k], "  ", k)
	quit()
