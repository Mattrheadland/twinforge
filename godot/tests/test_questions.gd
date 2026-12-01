extends SceneTree
## Replays godot/tests/fixtures/questions.json (made by tools/godot-fixtures-questions.mjs
## from the JS modules) through the GDScript port in core/ and deep-compares everything.
##   /home/claude/godot/godot --headless --path godot -s res://tests/test_questions.gd
## Exits 1 on any mismatch.
##
## Where the Godot rules moved on from the JS on purpose (Dec 1 2026: levels 9-10, the older
## band, the 4-of-5 level rule; see core/difficulty.gd), those fixture cases are skipped or
## compared on the part the JS still defines, and tests/test_learning_rules.gd covers the rest.

const FIXTURE := "res://tests/fixtures/questions.json"
const MAX_REPORT := 25

var pass_n := {}
var fail_n := {}
var reported := 0


func _init() -> void:
	var text := FileAccess.get_file_as_string(FIXTURE)
	if text == "":
		printerr("missing fixture %s (run: TZ=UTC node tools/godot-fixtures-questions.mjs)" % FIXTURE)
		quit(1)
		return
	var F: Dictionary = JSON.parse_string(text)
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TFWords.DEFAULT_PATH))
	TFWords.set_words(words)
	TFChallenges.set_favorite_letters("")

	_test_rng(F.rng)
	_test_make(F.make)
	_test_tables(F.tables)
	_test_invalid(F.invalid)
	_test_difficulty(F.difficulty, F.playLevel)
	_test_elo(F.elo)
	_test_picker(F.picker, F.pickerPlain, F.normalizeMem)
	_test_learning(F.learning, F.normalizeLearning, F.dayKey, F.secs)
	_test_not_ready(F.notReady, words)

	var total_p := 0
	var total_f := 0
	var names := pass_n.keys()
	for k in fail_n.keys():
		if not names.has(k):
			names.append(k)
	names.sort()
	print("")
	print("questions fixture replay (tz in fixture: %s)" % F.get("tz"))
	for k in names:
		var p: int = pass_n.get(k, 0)
		var f: int = fail_n.get(k, 0)
		total_p += p
		total_f += f
		print("  %-14s %6d pass %6d fail" % [k, p, f])
	print("  %-14s %6d pass %6d fail" % ["TOTAL", total_p, total_f])
	quit(1 if total_f > 0 else 0)


# ---------- compare ----------
func _diff(exp: Variant, act: Variant, path: String) -> String:
	var te := typeof(exp)
	var ta := typeof(act)
	if te == TYPE_NIL:
		return "" if ta == TYPE_NIL else "%s: expected null, got %s" % [path, str(act)]
	if te == TYPE_FLOAT or te == TYPE_INT:
		if ta != TYPE_FLOAT and ta != TYPE_INT:
			return "%s: expected number %s, got %s (%s)" % [path, str(exp), str(act), type_string(ta)]
		return "" if _num_eq(float(exp), float(act)) else "%s: expected %s, got %s" % [path, var_to_str(float(exp)), var_to_str(float(act))]
	if te == TYPE_STRING:
		if ta != TYPE_STRING and ta != TYPE_STRING_NAME:
			return "%s: expected string %s, got %s (%s)" % [path, exp, str(act), type_string(ta)]
		return "" if exp == String(act) else "%s: expected \"%s\", got \"%s\"" % [path, exp, act]
	if te == TYPE_BOOL:
		return "" if ta == TYPE_BOOL and exp == act else "%s: expected %s, got %s" % [path, str(exp), str(act)]
	if te == TYPE_ARRAY:
		if ta != TYPE_ARRAY and ta != TYPE_PACKED_STRING_ARRAY:
			return "%s: expected array, got %s" % [path, str(act)]
		if exp.size() != act.size():
			return "%s: expected %d items %s, got %d %s" % [path, exp.size(), JSON.stringify(exp), act.size(), JSON.stringify(act)]
		for i in exp.size():
			var d := _diff(exp[i], act[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	if te == TYPE_DICTIONARY:
		if ta != TYPE_DICTIONARY:
			return "%s: expected object, got %s" % [path, str(act)]
		var a2 := {}
		for k in act:
			a2[TFQRng.jstr(k)] = act[k]
		for k in exp:
			if not a2.has(k):
				return "%s.%s: missing (expected %s)" % [path, k, JSON.stringify(exp[k])]
			var d := _diff(exp[k], a2[k], "%s.%s" % [path, k])
			if d != "":
				return d
		for k in a2:
			if not exp.has(k):
				return "%s.%s: unexpected key (= %s)" % [path, k, str(a2[k])]
		return ""
	return "%s: unhandled type %s" % [path, type_string(te)]


## Godot's JSON reader is not always correctly rounded for long decimals (a value can come
## back 1-2 ULP off), so non-integral numbers compare within a few ULP. Integers are exact.
func _num_eq(a: float, b: float) -> bool:
	if a == b:
		return true
	if a == floor(a) or b == floor(b):
		return false
	return absf(a - b) <= 4.0 * 2.220446049250313e-16 * maxf(absf(a), absf(b))


func _check(group: String, exp: Variant, act: Variant, what: String) -> bool:
	var d := _diff(exp, act, what)
	if d == "":
		pass_n[group] = pass_n.get(group, 0) + 1
		return true
	fail_n[group] = fail_n.get(group, 0) + 1
	if reported < MAX_REPORT and fail_n[group] <= 3:
		reported += 1
		printerr("[%s] %s" % [group, d])
	return false


## act cut down to the keys exp has (Godot-only additions left out of a parity check).
func _only(exp: Dictionary, act: Dictionary) -> Dictionary:
	var out := {}
	for k in act:
		if exp.has(TFQRng.jstr(k)):
			out[k] = act[k]
	return out


func _int_or_null(v: Variant) -> Variant:
	return null if v == null else int(v)


# ---------- sections ----------
func _test_rng(cases: Array) -> void:
	for c in cases:
		var r := TFQRng.new(c.seed)
		var vals: Array = []
		for i in 20:
			vals.append(r.next() * 4294967296.0)
		_check("rng", c.vals, vals, "rng seed %s" % str(c.seed))
		_check("rng", c.state, r.state, "rng state %s" % str(c.seed))


func _run_make(c: Dictionary, rng) -> Dictionary:
	var a: Array = c.args
	match c.fn:
		"math":
			return TFChallenges.make_math(a[0], rng, a[1], a[2])
		"reading":
			return TFChallenges.make_reading(a[0], rng, a[1], a[2])
		"counting":
			return TFChallenges.make_counting(a[0], rng)
		"letter":
			TFChallenges.set_favorite_letters(a[1] if a.size() > 1 else "")
			return TFChallenges.make_letter(a[0], rng)
	return {}


func _test_make(cases: Array) -> void:
	for c in cases:
		if typeof(c.args[0]) in [TYPE_INT, TYPE_FLOAT] and float(c.args[0]) > 8.0:
			continue  # the JS clamps to level 8; Godot has levels 9-10 (test_learning_rules)
		var rng := TFQRng.new(c.seed)
		var ch := _run_make(c, rng)
		var tag := "%s %s seed %d" % [c.fn, JSON.stringify(c.args), int(c.seed)]
		if not _check("make", c.out, ch, tag):
			continue
		_check("make.rng", c.after, rng.state, tag + " rng after")
		_check("make.key", c.key, TFChallenges.key_of(ch), tag + " keyOf")
		_check("make.skill", c.skill, TFChallenges.skill_of(ch), tag + " skillOf")
		_check("make.valid", c.valid, TFChallenges.validate(ch), tag + " validate")
		_check("make.describe", c.describe, TFLearningLog.describe(ch), tag + " describe")
		var labels: Array = []
		var correct: Array = []
		for o in ch.get("options", []):
			labels.append(TFLearningLog.opt_label(ch, o))
			correct.append(TFChallenges.is_correct(ch, o))
		_check("make.labels", c.labels, labels, tag + " optLabel")
		_check("make.correct", c.correct, correct, tag + " isCorrect")
	TFChallenges.set_favorite_letters("")


func _test_tables(t: Dictionary) -> void:
	# levels 1-8 match the JS; the kinds and rungs for 9-10 are Godot-only
	var kinds := TFChallenges.kinds()
	_check("tables", t.KINDS, _only(t.KINDS, kinds), "KINDS")
	var extra_from := []
	for k in kinds:
		if not t.KINDS.has(k):
			extra_from.append(int(kinds[k].from) >= 9)
	_check("tables", extra_from.map(func(_x): return true), extra_from, "new kinds start at level 9+")
	var ka := {}
	for d in ["math", "reading"]:
		for l in range(0, 9):
			ka["%s:%d" % [d, l]] = TFChallenges.kinds_at(d, l)
	_check("tables", _only(ka, t.kindsAt), ka, "kindsAt 0-8")
	_check("tables", t.LADDER, _only(t.LADDER, TFChallenges.LADDER), "LADDER")
	_check("tables", t.MATH_KINDS, _only(t.MATH_KINDS, TFChallenges.MATH_KINDS), "MATH_KINDS")
	_check("tables", t.READ_KINDS, _only(t.READ_KINDS, TFChallenges.READ_KINDS), "READ_KINDS")
	_check("tables", t.REVIEW_AS, TFChallenges.REVIEW_AS, "REVIEW_AS")
	_check("tables", t.SPELL_MODE, TFChallenges.SPELL_MODE, "SPELL_MODE")
	var sb := {}
	for l in range(1, 9):
		sb[str(l)] = TFChallenges.spell_bank(l)
	_check("tables", t.spellBank, sb, "spellBank")
	_check("tables", t.qualityFor, [0, 1, 2, 3].map(func(w): return TFChallenges.quality_for(w)), "qualityFor")
	_check("tables", t.KIND_LABEL, _only(t.KIND_LABEL, TFLearningLog.KIND_LABEL), "KIND_LABEL")
	_check("tables", t.KIND_ORDER, TFLearningLog.kind_order().slice(0, t.KIND_ORDER.size()), "KIND_ORDER (new kinds come after)")
	_check("tables", t.defaultSkills, TFDifficulty.default_skills(), "defaultSkills")
	# the older band is Godot's own now (6-10, starting at 7)
	_check("tables", {"early": t.PATHWAY_BANDS.early, "growing": t.PATHWAY_BANDS.growing},
		{"early": TFDifficulty.PATHWAY_BANDS.early, "growing": TFDifficulty.PATHWAY_BANDS.growing}, "PATHWAY_BANDS")
	_check("tables", t.defaultMem, TFQuestionPicker.default_mem(), "defaultMem")
	_check("tables", t.defaultLearning, TFLearningLog.default_learning(), "defaultLearning")


func _test_invalid(cases: Array) -> void:
	for i in cases.size():
		var c: Dictionary = cases[i]
		_check("invalid", c.valid, TFChallenges.validate(c.ch), "invalid #%d %s" % [i, JSON.stringify(c.ch).left(160)])


func _decode(v: Variant) -> Variant:
	if typeof(v) != TYPE_STRING:
		return v
	match v:
		"__undef", "__noskill":
			return null
		"__nan":
			return NAN
		"__inf":
			return INF
	return v


## The JS level-change runs aren't replayed: Godot moves up on 4 of the last 5 first try
## (test_learning_rules.gd). playLevel still matches for early and growing.
func _test_difficulty(_runs: Array, play: Array) -> void:
	for c in play:
		if typeof(c.pathway) == TYPE_STRING and c.pathway == "older":
			continue
		var skill: Variant
		if typeof(c.level) == TYPE_STRING and c.level == "__noskill":
			skill = null
		elif typeof(c.level) == TYPE_STRING and c.level == "__undef":
			skill = {}
		else:
			skill = {"level": _decode(c.level)}
		_check("playLevel", c.out, TFDifficulty.play_level(skill, _decode(c.pathway)), "playLevel %s %s" % [str(c.level), str(c.pathway)])


func _test_elo(e: Dictionary) -> void:
	for c in e.predict:
		_check("elo.predict", c.p, TFElo.predict(c.rating, c.level, c.choices), "predict %s %s %s" % [c.rating, c.level, c.choices])
	for ri in e.update.size():
		var elo := {}
		for si in e.update[ri].size():
			var st: Dictionary = e.update[ri][si]
			TFElo.update_elo(elo, st.kind, int(st.level), st.quality, st.choices)
			if not _check("elo.update", st.elo, elo, "update run %d step %d" % [ri, si]):
				break
	for c in e.choose:
		var rr := TFQRng.new(c.seed)
		var picks: Array = []
		for i in 10:
			picks.append(TFElo.choose_kind(c.elo, c.kinds, c.level, c.pathway, rr))
		_check("elo.choose", c.picks, picks, "chooseKind seed %d" % int(c.seed))
		var lf: Array = []
		for k in c.kinds:
			lf.append(TFElo.level_for(c.elo, k, int(c.level), func(lv): return lv % 2 == 0))
		_check("elo.levelFor", c.levelFor, lf, "levelFor seed %d" % int(c.seed))
	for c in e.normalize:
		var raw = c.raw
		var want = c.out
		if raw is Dictionary and raw.has("inf"):
			raw = raw.duplicate(true)
			raw.inf.r = INF
		if raw is Dictionary and want is Dictionary:
			# ratings go up to RATING_TOP in Godot (levels 9-10), not the JS 9
			want = want.duplicate(true)
			for k in want:
				if raw.get(k) is Dictionary and raw[k].get("r") is float and float(raw[k].r) > float(TFElo.ELO.max):
					want[k].r = minf(float(raw[k].r), TFElo.RATING_TOP)
		_check("elo.normalize", want, TFElo.normalize_elo(raw), "normalizeElo %s" % JSON.stringify(c.raw))


func _test_picker(sessions: Array, plain: Dictionary, norm: Array) -> void:
	for s in sessions:
		var rng := TFQRng.new(s.seed)
		var mem := TFQuestionPicker.default_mem()
		for i in s.steps.size():
			var st: Dictionary = s.steps[i]
			var tag := "picker %s %s seed %d step %d" % [s.domain, s.pathway, int(s.seed), i]
			var ch := TFQuestionPicker.pick_question(s.domain, int(st.level), rng, {"mem": mem, "pathway": s.pathway, "off": s.off})
			var ok := _check("picker.ch", st.ch, ch, tag)
			TFQuestionPicker.remember_answer(mem, ch, st.q)
			ok = _check("picker.mem", st.mem, mem, tag + " mem") and ok
			ok = _check("picker.rng", st.after, rng.state, tag + " rng") and ok
			if not ok:
				break
	var rng2 := TFQRng.new(plain.seed)
	var outs: Array = []
	for i in 20:
		var opts := {}
		if i % 3 == 0:
			opts = {"force": "letter" if i % 2 else "count", "mem": TFQuestionPicker.default_mem()}
		outs.append(TFQuestionPicker.pick_question(["math", "reading"][i % 2], 1 + (i % 8), rng2, opts))
	_check("picker.plain", plain.out, outs, "pickQuestion without mem / forced")
	_check("picker.plain", plain.after, rng2.state, "pickQuestion plain rng")
	for c in norm:
		_check("picker.normalize", c.out, TFQuestionPicker.normalize_mem(c.m), "normalizeMem %s" % JSON.stringify(c.m).left(80))


func _test_learning(sessions: Array, norm: Array, days: Array, secs: Array) -> void:
	for s in sessions:
		var rng := TFQRng.new(s.seed)
		var L := TFLearningLog.default_learning()
		var skills := TFDifficulty.default_skills()
		if int(s.seed) == 9004:
			skills.math.auto = false
		var pathway: String = s.pathway
		var ok := true
		for i in s.steps.size():
			var st: Dictionary = s.steps[i]
			var tag := "learning seed %d step %d" % [int(s.seed), i]
			var key: String = st.key
			# the level steps by Godot's own rule now, so the JS session's levels are fed in
			var lv := int(st.lv)
			var ch := TFQuestionPicker.pick_question(st.domain, lv, rng, {"mem": L.mem, "pathway": pathway})
			ok = _check("learning.ch", st.ch, ch, tag + " question") and ok
			var wrong: Array = []
			if st.q != "indep":
				for o in ch.get("options", []):
					if not TFChallenges.is_correct(ch, o):
						wrong.append(o)
				wrong = wrong.slice(0, 1 if st.q == "hint" else 2)
			var stats := {"wrongPicks": wrong, "totalMs": 1}
			if st.stats.has("firstMs"):
				stats["firstMs"] = st.stats.firstMs
			var now := int(st.now)
			TFLearningLog.record_answer(L, ch, st.q, stats, now)
			ok = _check("learning.entry", st.entry, L.log[L.log.size() - 1], tag + " log entry") and ok
			var before = skills[key].level
			skills[key] = st.skill.duplicate(true)
			TFLearningLog.note_level(L, key, before, skills[key].level, "manual" if i % 17 == 0 else "auto", now)
			if not ok:
				break
		if not ok:
			continue
		var tag2 := "learning seed %d" % int(s.seed)
		_check("learning.final", s.final, L, tag2 + " final log")
		var R := TFLearningLog.build_report(L, skills, s.off, int(s.now))
		# the report also lists the new (never asked) level 9-10 kinds, and the level tip
		# names the 4-of-5 rule
		var js_kinds: Array = s.report.rows.map(func(r): return r.kind)
		R.rows = R.rows.filter(func(r): return js_kinds.has(r.kind))
		var want_r: Dictionary = s.report.duplicate(true)
		want_r.tips = want_r.tips.map(func(x): return _new_tip(x))
		_check("learning.report", want_r, R, tag2 + " report")
		var lines := TFLearningLog.report_text(R).split("\n")
		_check("learning.text", s.text.map(func(x): return _new_tip(x)), Array(lines).slice(1), tag2 + " reportText")
	for c in norm:
		_check("learning.normalize", c.out, TFLearningLog.normalize_learning(c.raw), "normalizeLearning %s" % JSON.stringify(c.raw).left(60))
	for c in days:
		_check("learning.dayKey", c.out, TFLearningLog.day_key(c.t), "dayKey %s" % str(c.t))
	for c in secs:
		_check("learning.secs", c.out, TFLearningLog._secs(c.ms), "toFixed %s" % str(c.ms))


func _new_tip(line: String) -> String:
	return line.replace("Auto needs 3 in a row to move up;", "Auto moves up after 4 of 5 right first try;")


func _test_not_ready(cases: Array, words: Dictionary) -> void:
	var auto := TFWords.auto_load
	TFWords.auto_load = false
	TFWords.set_words({"PICS": {}, "RHYMES": [], "CVC": [], "LONG_WORDS": [], "SPELL": []})
	for c in cases:
		var rng := TFQRng.new(c.seed)
		var i := int(c.seed) - 300
		var ch := TFChallenges.make_reading(c.level, rng, null if i % 3 else "rhyme")
		_check("notReady", c.out, ch, "before words seed %d" % int(c.seed))
		_check("notReady", c.after, rng.state, "before words rng %d" % int(c.seed))
	TFWords.set_words(words)
	TFWords.auto_load = auto
