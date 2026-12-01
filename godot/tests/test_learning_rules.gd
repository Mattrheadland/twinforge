extends SceneTree
## The learning rules that are Godot's own (Dec 1 2026), which the JS fixtures can't check:
## the 4-of-5 level rule and old saves (core/difficulty.gd), the older band (6-10, starting
## at 7), the level 9-10 question kinds (core/challenges_upper.gd) and their voice fallback,
## when a wrong tap brings help (TFChallenges.help_for) and the Elo ceiling (core/elo.gd).
##   godot --headless --path godot -s res://tests/test_learning_rules.gd
## Exits 1 on any failure.

const NEW_MATH := ["addBig", "subBig", "missingTimes", "timesBig", "divideBig"]
const NEW_READ := ["spellBig", "infer", "affix"]

var passed := 0
var failed := 0


func _initialize() -> void:
	_main.call_deferred()  # the voice check needs the Sound autoload, which exists once the tree runs


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", what)


func _main() -> void:
	TFWords.set_words(JSON.parse_string(FileAccess.get_file_as_string(TFWords.DEFAULT_PATH)))
	_levels()
	_bands()
	_new_kinds()
	_voice()
	_help()
	_elo()
	print("test_learning_rules: PASS %d  FAIL %d" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _feed(skill: Dictionary, qs: Array, band: Variant = null) -> Dictionary:
	for q in qs:
		skill = TFDifficulty.record_result(skill, q, band)
	return skill


func _levels() -> void:
	var fresh := {"level": 3, "auto": true, "streak": 0, "recent": []}
	var s := _feed(fresh, ["indep", "indep", "indep", "indep"])
	ok(s.level == 3, "4 right isn't a full window yet")
	s = _feed(fresh, ["indep", "indep", "hint", "indep", "indep"])
	ok(s.level == 4 and s.changed == "up" and (s.recent as Array).is_empty(), "4 of 5 first try steps up and starts a new window")
	s = _feed(fresh, ["indep", "hint", "indep", "support", "indep"])
	ok(s.level == 3 and not s.has("changed"), "3 of 5 (60%) stays put")
	s = _feed(fresh, ["indep", "indep", "hint", "indep", "support", "indep", "indep", "hint", "indep", "support"])
	ok(s.level == 3, "a 60% child doesn't climb (was: 3 in a row moved up)")
	s = _feed(fresh, ["hint", "indep", "support", "indep", "hint"])
	ok(s.level == 2 and s.changed == "down", "2 of 5 (under 60%) steps down")
	s = _feed(fresh, ["support", "support", "support", "support"])
	ok(s.level == 3, "no step down before 5 answers")
	s = _feed({"level": 1, "auto": true, "recent": []}, ["support", "support", "support", "support", "support"])
	ok(s.level == 1, "never below level 1")
	s = _feed({"level": 10, "auto": true, "recent": []}, ["indep", "indep", "indep", "indep", "indep"])
	ok(s.level == 10, "never above level 10")
	s = _feed({"level": 3, "auto": false, "recent": []}, ["indep", "indep", "indep", "indep", "indep"])
	ok(s.level == 3 and s.streak == 5, "Auto off pins the level")
	# old saves: a 6-long recent and a streak load, and only the last 5 count
	var old := {"level": 4, "auto": true, "streak": 2, "recent": ["support", "support", "indep", "indep", "indep", "hint"]}
	s = TFDifficulty.record_result(old, "indep")
	ok(s.level == 5 and s.changed == "up", "an old save's last 4 + this one decide")
	s = TFDifficulty.record_result(old, "support")
	ok(s.level == 4 and (s.recent as Array).size() == 5 and s.streak == 0, "an old save keeps the last 5")
	for junk in [null, "x", NAN, -3, {}]:
		var j := TFDifficulty.record_result({"level": junk, "auto": true, "recent": "x"}, "indep", TFDifficulty.band_for("early"))
		ok(j.recent == ["indep"] and j.streak == 1, "junk level %s and recent load" % str(junk))
	ok(TFDifficulty.play_level({"level": "x"}, "growing") == 3, "a junk level plays at the band's start")


func _bands() -> void:
	ok(TFDifficulty.play_level({}, "older") == 7 and TFDifficulty.play_level(null, "older") == 7, "older starts at 7 (grade 2)")
	ok(TFDifficulty.play_level({"level": 2}, "older") == 7, "an old older-band save at the default level plays at 7")
	ok(TFDifficulty.play_level({"level": 6}, "older") == 6, "6 is the older floor (grade 1)")
	ok(TFDifficulty.play_level({"level": 99}, "older") == 10, "10 is the top (grade 4)")
	ok(TFDifficulty.play_level({}, "early") == 1 and TFDifficulty.play_level({"level": 9}, "growing") == 6, "early and growing as before")
	var band := TFDifficulty.band_for("older")
	var s := _feed({"level": 2, "auto": true, "recent": []}, ["indep", "indep", "indep", "indep", "indep"], band)
	ok(s.level == 8, "older steps up from where it plays (7 -> 8)")
	s = _feed({"level": 2, "auto": true, "recent": []}, ["support", "support", "support", "support", "support"], band)
	ok(s.level == 6, "older steps down from 7 to 6")
	s = _feed(s, ["support", "support", "support", "support", "support"], band)
	ok(s.level == 6, "and no lower than 6")
	s = _feed({"level": 9, "auto": true, "recent": []}, ["indep", "indep", "indep", "indep", "indep"], band)
	ok(s.level == 10, "older climbs to 10")
	s = _feed({"level": 4, "auto": true, "recent": []}, ["indep", "indep", "indep", "indep", "indep"], TFDifficulty.band_for("early"))
	ok(s.level == 4, "early tops out at 4")


func _new_kinds() -> void:
	ok(TFChallenges.kinds_at("math", 10).has("timesBig") and TFChallenges.kinds_at("reading", 9).has("infer"), "levels 9-10 have their kinds")
	ok(TFChallenges.LADDER[10].rung == "L8" and TFChallenges.clamp_level(12) == 10, "ladder to L8, level 10 top")
	for lv in [9, 10]:
		for kind in NEW_MATH + NEW_READ:
			if not (TFChallenges.MATH_KINDS[lv] + TFChallenges.READ_KINDS[lv]).has(kind):
				continue
			var bad := 0
			for i in 200:
				var rng := TFQRng.new(1000 + i)
				var ch: Dictionary = TFChallenges.make_math(lv, rng, kind) if kind in NEW_MATH else TFChallenges.make_reading(lv, rng, kind)
				var good: bool = TFChallenges.validate(ch) and ch.get("kind") == kind and str(ch.get("cue", "")) != ""
				good = good and (ch.options as Array).size() >= 3 and ch.options.filter(func(o): return TFChallenges.is_correct(ch, o)).size() == 1
				good = good and TFLearningLog.KIND_LABEL.has(kind) and TFLearningLog.describe(ch) != ""
				if not good:
					bad += 1
					if bad == 1:
						printerr("  bad %s L%d: %s" % [kind, lv, JSON.stringify(ch).left(200)])
			ok(bad == 0, "%s L%d: 200 seeds valid, one right answer, a cue, a report label" % [kind, lv])
	# the big sums really need regrouping, and the wrong answers include forgetting to carry
	var carried := 0
	for i in 100:
		var ch: Dictionary = TFChallenges.make_math(9, TFQRng.new(i), "addBig")
		if ch.options.has(TFChallengesUpper._digitwise(int(ch.a), int(ch.b), true)):
			carried += 1
	ok(carried > 50, "addBig usually offers the forgot-to-carry answer (%d / 100)" % carried)


## New kinds never go silent and never play the wrong clip: the whole line if Emma has it,
## otherwise the short cue (an existing clip), with the card showing everything.
func _voice() -> void:
	var snd = root.get_node("Sound")
	var cues := {}
	var whole := 0
	var total := 0
	for lv in [9, 10]:
		for kind in NEW_MATH + NEW_READ:
			for i in 20:
				var rng := TFQRng.new(500 + i)
				var ch: Dictionary = TFChallenges.make_math(lv, rng, kind) if kind in NEW_MATH else TFChallenges.make_reading(lv, rng, kind)
				if ch.is_empty():
					continue
				total += 1
				var says := true
				for ph in snd.phrases(str(ch.get("say", ch.get("prompt", "")))):
					var plan = snd.plan_phrase(ph)
					says = says and plan != null and not plan.is_empty()
				if says:
					whole += 1
				cues[str(ch.cue)] = true
	for cue in cues:
		var has := true
		for ph in snd.phrases(cue):
			var plan = snd.plan_phrase(ph)
			has = has and plan != null and plan.size() == 1
		ok(has, "cue \"%s\" is one recorded clip" % cue)
	print("  new kinds: %d of %d lines voiced in full, the rest fall back to the cue" % [whole, total])


func _help() -> void:
	var little := TFChallenges.help_for("early")
	var big := TFChallenges.help_for("older")
	ok(little.hint == 1 and little.show == 2 and TFChallenges.help_for(null).hint == 1, "ages 3-5: hint after 1 wrong, answer after 2")
	ok(big.hint == 2 and big.show == 3 and TFChallenges.help_for("growing").show == 3, "ages 6+: hint after 2 wrong, answer after 3")
	for w in 4:
		ok(TFChallenges.quality_with_help(w, little) == TFChallenges.quality_for(w), "ages 3-5 quality unchanged at %d wrong" % w)
	ok(TFChallenges.quality_with_help(0, big) == "indep" and TFChallenges.quality_with_help(2, big) == "hint" and TFChallenges.quality_with_help(3, big) == "support", "ages 6+ quality")


func _elo() -> void:
	var e8 := {}
	var e10 := {}
	for i in 60:
		TFElo.update_elo(e8, "times", 8, "indep", 3)
		TFElo.update_elo(e10, "timesBig", 10, "indep", 3)
	ok(float(e8.times.r) <= 9.0, "levels 1-8 keep the JS ceiling of 9 (%s)" % e8.times.r)
	ok(float(e10.timesBig.r) > 9.0 and float(e10.timesBig.r) <= TFElo.RATING_TOP, "level 10 can rate up to 11 (%s)" % e10.timesBig.r)
	ok(float(TFElo.normalize_elo({"x": {"r": 50, "n": 1}}).x.r) == TFElo.RATING_TOP, "a stored rating clamps to 11")
