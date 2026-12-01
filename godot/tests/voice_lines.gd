extends SceneTree
## Lists every line the game speaks that Emma has no single recording for (so it
## would be stitched from pieces or stay silent), as JSON jobs for tools/voice_build.py.
##   godot --headless -s res://tests/voice_lines.gd -- OUT.json
var snd
var need := {}   # key -> text

func _initialize() -> void:
	_main.call_deferred()

func add(text: String) -> void:
	if text.strip_edges() == "":
		return
	for ph in snd.phrases(text):
		var plan = snd.plan_phrase(ph)
		if plan != null and plan.size() == 1:
			continue
		var t: Array = snd.tokens(ph)
		if t.is_empty():
			continue
		var end: String = snd._end_of(t[-1].end)
		var key: String = snd._words(t) + "|" + (end if end != "" else ".")
		need[key] = ph

func _main() -> void:
	snd = root.get_node("Sound")
	var D = root.get_node("Data")
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TFWords.DEFAULT_PATH))
	TFWords.set_words(words)
	TFChallenges.set_favorite_letters("")
	var n := 0
	# Upper math (levels 6-9): every question each maker can produce, not a sample.
	for a in range(4, 13):
		for b in range(maxi(1, 11 - a), 20 - a + 1):
			add("%d plus %d?" % [a, b])
	for a in range(11, 21):
		for b in range(2, 10):
			add("%d take away %d?" % [a, b])
	for total in range(8, 21):
		for a in range(1, total):
			add("%d plus what makes %d?" % [a, total])
	for t in range(2, 9):
		for o in range(0, 20):
			var ones := "%d %s" % [o, "one" if o == 1 else "ones"]
			var tens := "%d tens" % t
			add("%s and %s. What number?" % [tens, ones])
			if o >= 1 and o <= 9:
				add("%s and %s. What number?" % [ones, tens])
	for a in range(12, 69):
		for b in range(5, 99 - a + 1):
			add("%d plus %d?" % [a, b])
	for a in range(30, 100):
		for b in range(5, a - 10 + 1):
			add("%d take away %d?" % [a, b])
	for g in range(2, 6):
		for per in range(2, 6):
			add("%d groups of %d. How many in all?" % [g, per])
	for a in range(2, 11):
		for b in range(2, 11):
			add("%d times %d?" % [a, b])
			add("%d shared into %d equal groups. How many in each?" % [a * b, a])
	for d in TFChallengesUpper.FRACTIONS:
		for k in range(2, 11):
			add("What is %s of %d?" % [TFChallengesUpper.FRACTIONS[d], d * k])
	for step in [2, 5, 10]:
		add("Count by %ds. What number is missing?" % step)
	print("upper math exhaustive: ", need.size())
	# Everything else: sample each kind until 4000 seeds in a row add nothing new.
	var words_seen := {}
	for lv in range(TFDifficulty.MIN_LEVEL, TFDifficulty.MAX_LEVEL + 1):
		var before := need.size()
		for dom in ["math", "reading"]:
			for kind in TFChallenges.kinds_at(dom, lv):
				var seed := 0
				var quiet := 0
				while quiet < 4000 and seed < 200000:
					var rng := TFQRng.new(seed * 7919 + lv * 131 + 17)
					seed += 1
					var ch: Dictionary = TFChallenges.make_math(lv, rng, kind) if dom == "math" else TFChallenges.make_reading(lv, rng, kind)
					n += 1
					var before_n := need.size() + words_seen.size()
					var line := str(ch.get("say", ""))
					add(line if line != "" else str(ch.get("prompt", "")))
					var w := str(ch.get("word", ""))
					if w != "" and not words_seen.has(w):
						words_seen[w] = true
						add(w)
						add(w + ".")
					if str(ch.get("kind", "")) == "spell":
						for st in ch.get("steps", []):
							if st is Dictionary:
								add(str(st.get("answer", "")) + ".")
					quiet = 0 if need.size() + words_seen.size() > before_n else quiet + 1
		for seed in 200:
			if lv <= 5:
				var r1 := TFQRng.new(seed + 5000)
				var c1: Dictionary = TFChallenges.make_counting(lv, r1)
				add(str(c1.get("say", c1.get("prompt", ""))))
			var r2 := TFQRng.new(seed + 9000)
			var c2: Dictionary = TFChallenges.make_letter(lv, r2)
			add(str(c2.get("say", c2.get("prompt", ""))))
		print("level ", lv, ": +", need.size() - before)
	var qn := need.size()
	var fixed := ["Tap the number!", "Tap the cup with the star!", "How do you want to play?", "Who's playing?", "Pick your toy!",
		"Gear up!", "Evolved!", "Champion! You won the tournament!", "Who do you want to fight?", "Surprise!",
		"Tap when the ring lands!", "Tap the star to cheer!", "Next, a giant!", "Next up:",
		"Tournament", "Quick fight", "Board game", "Toy box", "Base", "Spark", "Gold", "Crown",
		"Classic", "Tough", "Speedy", "Mighty", "Legend"]
	fixed.append_array(TFFirstSession.COACH.values())
	fixed.append_array(load("res://board_core/progress.gd").forge_lines())
	for v in load("res://scenes/battle/battle.gd").CALLS.values():
		fixed.append(v)
	fixed.append_array(load("res://ui/challenge_view.gd").PRAISE)
	fixed.append_array(load("res://ui/challenge_view.gd").HELPED)
	var names := []
	for id in D.characters:
		var nm := str(D.characters[id].get("name", ""))
		if nm != "":
			names.append(nm)
		for m in D.characters[id].get("moves", []):
			fixed.append(str(m.get("name", "")))
	for id in Roster.HEROES:
		names.append(Roster.display_name(id))
	for id in Roster.MINIONS:
		names.append(Roster.display_name(id))
	for a in TFModes.arenas().values():
		fixed.append(str(a.get("name", "")))
	var uniq := {}
	for nm in names:
		uniq[nm] = true
	for nm in uniq:
		fixed.append(nm)
		fixed.append("Next up: " + nm)
		fixed.append("%s is here!" % nm)
		fixed.append("A wild %s wants to battle!" % nm)
	for a in D.playable_ids():
		for b in D.playable_ids():
			if a != b:
				fixed.append("%s versus %s!" % [D.char_def(a).get("name", ""), D.char_def(b).get("name", "")])
	fixed.append_array(["The Bedroom!", "The Castle!", "The Fishing Pier!", "The Bog Shack!", "The Haunted Forest!",
		"Catch the falling stars!", "How many balloons? Tap the number!", "Watch the star. Where did it go?", "Great job!", "Nice try!"])
	for path in _gd_files("res://board") + _gd_files("res://scenes") + _gd_files("res://ui"):
		var src := FileAccess.get_file_as_string(path)
		var rx := RegEx.create_from_string('(?:say|_say|Sound\\.say|say\\.emit|_nudge\\([^,]*,)\\s*\\(?"([^"%\\n]+)"')
		for m in rx.search_all(src):
			fixed.append(m.get_string(1))
	for a in D.playable_ids():
		for b in D.characters:
			if a != b:
				fixed.append("%s versus %s!" % [D.char_def(a).get("name", ""), D.char_def(b).get("name", "")])
	# the story cards (and the lines a card swaps in when you play the toy it's about), the
	# shop's first-visit welcome and each shop prize read out on tap
	var SG = load("res://core/story.gd")
	var sd: Dictionary = SG.data()
	for cid in sd.get("cards", {}):
		var c: Dictionary = sd.cards[cid]
		for l in c.get("lines", []):
			fixed.append(str(l.text))
		if c.get("as") is Dictionary:
			for h in c.as:
				for l in c.as[h]:
					fixed.append(str(l.text))
	for k in sd.get("home", {}):
		for l in sd.home[k]:
			fixed.append(str(l.text))
	fixed.append("Welcome to the star shop! Tap a picture to hear what it does.")
	var BL = load("res://board/board_logic.gd")
	for it in BL.SHOP:
		fixed.append(BL.shop_line(it))
	for t in fixed:
		add(str(t))
	var jobs := []
	for k in need:
		jobs.append({"key": k, "text": need[k], "kind": "line"})
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/voice-jobs.json"
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(jobs, " "))
	f.close()
	print("questions sampled: ", n, "  question lines needing a whole clip: ", qn, "  total jobs: ", jobs.size())
	quit()


func _gd_files(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		if sub != "tests":
			out.append_array(_gd_files(dir + "/" + sub))
	return out
