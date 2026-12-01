class_name TFLearningLog
extends RefCounted
## Port of src/logic/learning-log.js. What the player was asked, how it went and how
## long they thought about it. Plain data kept in the save (save.data.learning); pure
## functions only. Times are JS-style epoch milliseconds (ints).
## quality: 'indep' = right first try · 'hint' = right after a wrong tap (ages 6+ get two
## tries before the answer shows) · 'support' = needed the answer shown
##
## Godot differences: day_key() uses the system's current UTC offset (JS uses the
## offset in force on that date, so they can differ across a DST change), and the first
## line of report_text() formats the date without the browser's locale.

const LOG_MAX := 120
const LEVEL_LOG_MAX := 40
const DAYS_MAX := 45
const SLOW_MS := 15000  # "took a while"

const KIND_LABEL := {
	"count": "Counting", "flash": "Quick look (dots)", "shape": "Same shape", "compare": "Most / fewest", "pattern": "What comes next",
	"numeral": "Number → group", "oneMore": "One more / one less", "seq": "Missing number", "bigger": "Bigger / smaller number",
	"add": "Adding", "sub": "Take away", "story": "Story problems", "teen": "Teen numbers",
	"letter": "Letter match", "starts": "Starts with (letter)", "pickStart": "Starts with (picture)", "ends": "Ends with",
	"rhyme": "Rhymes", "missing": "Missing letter", "word": "Read a word", "sight": "Sight words", "spell": "Spelling",
	"add20": "Adding to 20", "sub20": "Take away to 20", "missingAdd": "Missing number (7 + ? = 12)", "tens": "Tens and ones",
	"add100": "Adding to 100", "sub100": "Take away to 100", "groups": "Equal groups", "skip": "Skip counting",
	"times": "Times tables", "divide": "Sharing (division)", "fraction": "Fractions", "twoStep": "Two-step stories",
	"digraph": "sh / ch / th sounds", "sentence": "Read a sentence", "bigWord": "Longer words", "comprehend": "Story questions",
	"vocab": "Same / opposite words", "paragraph": "Read a paragraph",
	"addBig": "Adding big numbers (regrouping)", "subBig": "Take away big numbers (regrouping)", "missingTimes": "Missing factor (4 × ? = 28)",
	"timesBig": "Times a 2-digit number", "divideBig": "Dividing bigger numbers",
	"spellBig": "Tricky spellings", "infer": "Reading between the lines", "affix": "Prefixes and suffixes",
}


static func kind_order() -> Array:
	return KIND_LABEL.keys()


static func now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


static func default_learning() -> Dictionary:
	return {"v": 1, "stats": {}, "log": [], "levels": [], "days": {}, "mem": TFQuestionPicker.default_mem()}


## Bring a stored learning object up to shape (old saves have none).
static func normalize_learning(raw: Variant) -> Dictionary:
	var base := default_learning()
	if not (raw is Dictionary):
		return base
	return {
		"v": 1,
		"stats": raw.stats if (raw.get("stats") is Dictionary or raw.get("stats") is Array) else {},
		"log": (raw.log as Array).slice(-LOG_MAX) if raw.get("log") is Array else [],
		"levels": (raw.levels as Array).slice(-LEVEL_LOG_MAX) if raw.get("levels") is Array else [],
		"days": raw.days if (raw.get("days") is Dictionary or raw.get("days") is Array) else {},  # JS keeps any object, arrays too
		"mem": TFQuestionPicker.normalize_mem(raw.get("mem")),
	}


## Local calendar day "YYYY-MM-DD" for epoch ms t.
static func day_key(t: Variant) -> String:
	var bias_min: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var secs := int(floor(float(t) / 1000.0)) + bias_min * 60
	var d := Time.get_datetime_dict_from_unix_time(secs)
	return "%d-%02d-%02d" % [d.year, d.month, d.day]


## Mutates and returns L. stats = { wrongPicks, firstMs, totalMs } from the challenge UI.
static func record_answer(L: Dictionary, ch: Dictionary, quality: String, stats: Dictionary = {}, now: Variant = null) -> Dictionary:
	if now == null:
		now = now_ms()
	var kind: String = ch.kind
	if not L.stats.has(kind) or not TFQRng.truthy(L.stats[kind]):
		L.stats[kind] = {"n": 0, "indep": 0, "hint": 0, "support": 0}
	var s: Dictionary = L.stats[kind]
	s["n"] = int(s.n) + 1
	s[quality] = (int(s.get(quality)) if TFQRng.truthy(s.get(quality)) else 0) + 1
	var fm = stats.get("firstMs")
	var ms: Variant = TFQRng.jround(fm) if TFQRng.is_num(fm) and not is_nan(float(fm)) and not is_inf(float(fm)) else null
	if not TFQRng.truthy(L.get("mem")):
		L["mem"] = TFQuestionPicker.default_mem()
	TFQuestionPicker.remember_answer(L.mem, ch, quality)
	var w: Array = []
	var picks = stats.get("wrongPicks")
	if picks is Array:
		for o in picks:
			w.append(opt_label(ch, o))
	var entry := {"t": now, "k": kind, "lv": ch.get("level"), "q": quality, "ms": ms}
	if TFQRng.truthy(ch.get("review")):
		entry["r"] = 1
	entry["w"] = w
	entry["d"] = describe(ch)
	entry["a"] = opt_label(ch, ch.get("answer"))
	L.log.append(entry)
	while L.log.size() > LOG_MAX:
		L.log.remove_at(0)
	var dk := day_key(now)
	if not L.days.has(dk) or not TFQRng.truthy(L.days[dk]):
		L.days[dk] = {"n": 0, "indep": 0}
	var day: Dictionary = L.days[dk]
	day["n"] = int(day.n) + 1
	if quality == "indep":
		day["indep"] = int(day.indep) + 1
	var keys: Array = L.days.keys()
	keys.sort()
	while keys.size() > DAYS_MAX:
		L.days.erase(keys.pop_front())
	return L


## domain: 'math' | 'letters'; why: 'auto' | 'manual'
static func note_level(L: Dictionary, domain: String, from: Variant, to: Variant, why: String = "auto", now: Variant = null) -> Dictionary:
	if from == to:
		return L
	if now == null:
		now = now_ms()
	L.levels.append({"t": now, "domain": domain, "from": from, "to": to, "why": why})
	while L.levels.size() > LEVEL_LOG_MAX:
		L.levels.remove_at(0)
	return L


# ---------- words for a grown-up ----------
static func _token_word(tok: Variant) -> String:
	var parts := TFQRng.jstr(tok).split(":")
	if parts.size() > 1 and parts[1] != "":
		return "%s %s" % [parts[1], parts[0]]
	return parts[0]


static func opt_label(ch: Dictionary, o: Variant) -> String:
	match ch.get("optType"):
		"pic": return TFWords.word_label(TFQRng.jstr(o))
		"token": return _token_word(o)
		"group": return "%s dots" % TFQRng.jstr(o)
	return TFQRng.jstr(o)


static func _pattern_name(seq: Array) -> String:
	var unit: Array = []
	for t in seq:
		if not unit.is_empty() and t == seq[0] and unit.size() >= 2:
			break
		unit.append(t)
	var map := {}
	var out := ""
	for t in unit:
		if not map.has(t):
			map[t] = "ABC"[map.size()] if map.size() < 3 else "undefined"
		out += map[t]
	return out


static func _join(arr: Array, sep: String, f: Callable = Callable()) -> String:
	var parts := PackedStringArray()
	for x in arr:
		parts.append(f.call(x) if f.is_valid() else ("" if x == null else TFQRng.jstr(x)))
	return sep.join(parts)


static func describe(ch: Dictionary) -> String:
	match ch.get("kind"):
		"count": return "Count %s %s%s" % [TFQRng.jstr(ch.n), TFQRng.jstr(ch.item), "" if ch.n == 1 else "s"]
		"add": return "%s + %s" % [TFQRng.jstr(ch.a), TFQRng.jstr(ch.b)]
		"sub": return "%s take away %s" % [TFQRng.jstr(ch.a), TFQRng.jstr(ch.b)]
		"numeral": return "Find the group of %s" % TFQRng.jstr(ch.n)
		"compare": return "Which has the %s (%s)" % [TFQRng.jstr(ch.mode), _join(ch.options, ", ")]
		"shape": return "Match the %s" % TFQRng.jstr(ch.target)
		"pattern": return "%s pattern, next is %s" % [_pattern_name(ch.seq), _token_word(ch.answer)]
		"letter": return "%s → %s (from %s)" % [TFQRng.jstr(ch.get("shown")), TFQRng.jstr(ch.answer), _join(ch.options, " ")]
		"starts": return "%s starts with %s (from %s)" % [TFWords.word_label(ch.word), TFQRng.jstr(ch.answer), _join(ch.options, " ")]
		"rhyme": return "%s rhymes with %s" % [TFWords.word_label(ch.word), TFWords.word_label(ch.answer)]
		"word": return "Read “%s”" % TFQRng.jstr(ch.word)
		"flash": return "Quick look at %s dots" % TFQRng.jstr(ch.n)
		"story": return "%s (%s %s %s)" % [TFQRng.jstr(ch.prompt), TFQRng.jstr(ch.a), "+" if ch.get("op") == "add" else "−", TFQRng.jstr(ch.b)]
		"oneMore": return "One %s than %s" % [TFQRng.jstr(ch.dir), TFQRng.jstr(ch.n)]
		"seq": return _join(ch.seq, " ", func(x): return "_" if x == null else TFQRng.jstr(x))
		"bigger": return "The %s of %s" % [TFQRng.jstr(ch.mode), _join(ch.options, ", ")]
		"teen": return "Ten and %s more (%s)" % [TFQRng.jstr(ch.n - 10), TFQRng.jstr(ch.n)]
		"pickStart": return "Which starts with %s: %s" % [TFQRng.jstr(ch.letter), _join(ch.options, ", ", func(x): return TFWords.word_label(x))]
		"ends": return "%s ends with %s (from %s)" % [TFWords.word_label(ch.word), TFQRng.jstr(ch.answer), _join(ch.options, " ")]
		"missing":
			var w := String(ch.word)
			var out := ""
			for i in w.length():
				out += "_" if i == int(ch.pos) else w[i]
			return "%s (%s)" % [out, w]
		"sight": return "Find “%s”" % TFQRng.jstr(ch.word)
		"spell":
			var verb: String = {"copy": "Copy", "peek": "Peek and spell", "sound": "Spell"}.get(ch.get("mode"), "Spell")
			return "%s “%s”" % [verb, TFQRng.jstr(ch.word)]
		"addBig", "subBig", "missingTimes", "timesBig", "divideBig": return TFQRng.jstr(ch.show)
		"spellBig": return "Spell “%s”" % TFQRng.jstr(ch.word)
	return TFQRng.jstr(ch.prompt) if TFQRng.truthy(ch.get("prompt")) else TFQRng.jstr(ch.get("kind"))


# ---------- the report ----------
static func _pct(a: Variant, n: Variant) -> Variant:
	return TFQRng.jround(100.0 * float(a) / float(n)) if TFQRng.truthy(n) else null


static func _median(xs: Array) -> Variant:
	if xs.is_empty():
		return null
	var s := xs.duplicate()
	s.sort()
	var m := s.size() >> 1
	if s.size() % 2:
		return s[m]
	var sum = s[m - 1] + s[m]
	if typeof(sum) == TYPE_INT and sum % 2 == 0:
		return sum / 2
	return float(sum) / 2.0


## JS `a >= b` where either side may be null (null counts as 0).
static func _ge(a: Variant, b: Variant) -> bool:
	return (0.0 if a == null else float(a)) >= (0.0 if b == null else float(b))


static func _lt(a: Variant, b: Variant) -> bool:
	return (0.0 if a == null else float(a)) < (0.0 if b == null else float(b))


## skills = save.data.skills; off = kinds switched off. Returns plain data for the UI and text export.
static func build_report(L_in: Variant, skills: Variant, off: Array = [], now: Variant = null) -> Dictionary:
	if now == null:
		now = now_ms()
	var L := normalize_learning(L_in)
	var today := day_key(now)
	var week_ago: float = float(now) - 7 * 864e5
	var lg: Array = L.log
	var in_week := lg.filter(func(e): return float(e.t) >= week_ago)
	var day_t: Dictionary = L.days.get(today, {"n": 0, "indep": 0}) if TFQRng.truthy(L.days.get(today)) else {"n": 0, "indep": 0}
	var all_n := 0
	var all_indep := 0
	for s in L.stats.values():
		all_n += int(s.n)
		all_indep += int(s.indep) if TFQRng.truthy(s.get("indep")) else 0
	var kinds := TFChallenges.kinds()

	var rows: Array = []
	for kind in kind_order():
		var s: Dictionary = L.stats[kind] if TFQRng.truthy(L.stats.get(kind)) else {"n": 0, "indep": 0, "hint": 0, "support": 0}
		var mine := lg.filter(func(e): return e.k == kind)
		var last := mine.slice(-10)
		var last_indep := last.filter(func(e): return e.q == "indep").size()
		var last_support := last.filter(func(e): return e.q == "support").size()
		var think_src: Array = []
		for e in mine.slice(-20):
			if e.get("ms") != null:
				think_src.append(e.ms)
		var think = _median(think_src)
		var info: Dictionary = kinds.get(kind, {"domain": "math", "from": 1})
		var status := "new"
		if TFQRng.truthy(s.get("n")):
			status = "ok"
		if last.size() >= 5 and _ge(_pct(last_indep, last.size()), 80):
			status = "solid"
		if last.size() >= 3 and (last_support >= 2 or _lt(_pct(last_indep, last.size()), 50)):
			status = "tough"
		if think != null and think > SLOW_MS and status != "tough":
			status = "slow"
		var s_indep = s.indep if TFQRng.truthy(s.get("indep")) else 0
		rows.append({
			"kind": kind, "label": KIND_LABEL[kind], "domain": info.domain, "from": info.from, "off": off.has(kind),
			"n": s.n, "firstTry": _pct(s_indep, s.n), "hint": s.hint if TFQRng.truthy(s.get("hint")) else 0, "support": s.support if TFQRng.truthy(s.get("support")) else 0,
			"recentN": last.size(), "recentFirstTry": _pct(last_indep, last.size()), "recentSupport": last_support,
			"thinkMs": think, "lastLevel": mine[mine.size() - 1].lv if not mine.is_empty() else null, "status": status,
		})

	var domains: Array = []
	for key in ["math", "letters"]:
		var sk: Dictionary = {"level": 1, "auto": true}
		if skills is Dictionary and TFQRng.truthy(skills.get(key)):
			sk = skills[key]
		var changes: Array = L.levels.filter(func(c): return c.domain == key)
		var last_change = changes[changes.size() - 1] if not changes.is_empty() else null
		var since = last_change.t if last_change != null else null
		var domain_name := "math" if key == "math" else "reading"
		var at_level := lg.filter(func(e):
			var inf = kinds.get(e.k)
			return inf != null and inf.domain == domain_name and e.lv == sk.get("level") and (not TFQRng.truthy(since) or e.t >= since))
		var hist := changes.slice(-5)
		hist.reverse()
		domains.append({
			"key": key, "name": "Math" if key == "math" else "Reading", "level": sk.get("level"), "auto": sk.get("auto") != false,
			"streak": sk.streak if TFQRng.truthy(sk.get("streak")) else 0, "since": since, "askedAtLevel": at_level.size(),
			"firstTryAtLevel": _pct(at_level.filter(func(e): return e.q == "indep").size(), at_level.size()),
			"history": hist,
		})

	var misses_src := lg.filter(func(e): return e.q != "indep" or (e.get("ms") != null and e.ms > SLOW_MS)).slice(-12)
	misses_src.reverse()
	var misses: Array = []
	for e in misses_src:
		var m: Dictionary = e.duplicate()
		m["label"] = KIND_LABEL.get(e.k, e.k)
		m["slow"] = e.get("ms") != null and e.ms > SLOW_MS
		misses.append(m)

	var revs := lg.filter(func(e): return TFQRng.truthy(e.get("r")))
	return {
		"now": now,
		"lastPlayed": lg[lg.size() - 1].t if not lg.is_empty() else null,
		"today": {"n": day_t.n, "firstTry": _pct(day_t.indep, day_t.n)},
		"week": {"n": in_week.size(), "firstTry": _pct(in_week.filter(func(e): return e.q == "indep").size(), in_week.size())},
		"all": {"n": all_n, "firstTry": _pct(all_indep, all_n)},
		"reviews": {"n": revs.size(), "firstTry": _pct(revs.filter(func(e): return e.q == "indep").size(), revs.size())},
		"domains": domains, "rows": rows, "misses": misses,
		"tips": tips_for(rows, domains),
	}


## Plain-language suggestions. Kept conservative: they point at a lever, they don't pull it.
static func tips_for(rows: Array, domains: Array) -> Array:
	var tips: Array = []
	for r in rows:
		if r.off or not TFQRng.truthy(r.n):
			continue
		if r.status == "tough":
			tips.append("%s: needed full help %s of his last %s. Try it together in Preview, or switch it off for a while." % [r.label, TFQRng.jstr(r.recentSupport), TFQRng.jstr(r.recentN)])
		elif r.status == "slow":
			tips.append("%s: he's getting there but thinking ~%ds per question. Fine if he's counting it out; worth watching if he's stuck." % [r.label, TFQRng.jround(float(r.thinkMs) / 1000.0)])
	for d in domains:
		var domain_name := "math" if d.key == "math" else "reading"
		var live := rows.filter(func(r): return r.domain == domain_name and TFQRng.truthy(r.n) and not r.off)
		if not d.auto:
			tips.append("%s level is pinned at %s (Auto off)." % [d.name, TFQRng.jstr(d.level)])
		if d.auto and _lt(d.level, 5) and d.askedAtLevel >= 25 and _ge(d.firstTryAtLevel, 70):
			tips.append("%s has sat at level %s for %s questions with %s%% first try. Auto moves up after 4 of 5 right first try; you can bump it by hand." % [d.name, TFQRng.jstr(d.level), TFQRng.jstr(d.askedAtLevel), TFQRng.jstr(d.firstTryAtLevel)])
		if not live.is_empty() and live.all(func(r): return r.status == "solid") and _lt(d.level, 5):
			tips.append("%s: everything he's seen is solid. Ready for level %s." % [d.name, TFQRng.jstr(d.level + 1)])
	return tips


## JS (ms / 1000).toFixed(1) for non-negative ms (ties round up, like JS).
static func _secs(ms: Variant) -> String:
	if ms == null:
		return "–"
	var x := float(ms) / 1000.0
	var q := x * 4.0
	if q == floor(q) and int(q) % 2 != 0 and x >= 0:  # an exact tie (x.25, x.75): JS rounds up
		var n := int(floor(x * 10.0 + 0.5))
		return "%d.%d" % [n / 10, n % 10]
	return "%.1f" % x


static func _secs_s(ms: Variant) -> String:
	return "–" if ms == null else _secs(ms) + "s"


## Text version for pasting into Notes or a chat with Claude.
static func report_text(R: Dictionary) -> String:
	var f := func(p): return "–" if p == null else "%s%%" % TFQRng.jstr(p)
	var lines: Array = [
		"TwinForge learning report (%s)" % Time.get_datetime_string_from_unix_time(int(floor(float(R.now) / 1000.0)) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60, true),
		"Today %s questions, %s first try · last 7 days %s, %s · all time %s, %s" % [TFQRng.jstr(R.today.n), f.call(R.today.firstTry), TFQRng.jstr(R.week.n), f.call(R.week.firstTry), TFQRng.jstr(R.all.n), f.call(R.all.firstTry)],
		"Second tries (a missed skill asked again later in a new form): %s, %s first try" % [TFQRng.jstr(R.reviews.n), f.call(R.reviews.firstTry)],
	]
	for d in R.domains:
		lines.append("%s: level %s%s, %s asked at this level, %s first try" % [d.name, TFQRng.jstr(d.level), " (auto)" if d.auto else " (pinned)", TFQRng.jstr(d.askedAtLevel), f.call(d.firstTryAtLevel)])
	lines.append("")
	lines.append("Skill | asked | first try | last 10 | full help (last 10) | think | status")
	for r in R.rows:
		if TFQRng.truthy(r.n) or r.off:
			lines.append("%s%s | %s | %s | %s | %s | %s | %s" % [r.label, " [off]" if r.off else "", TFQRng.jstr(r.n), f.call(r.firstTry), f.call(r.recentFirstTry), TFQRng.jstr(r.recentSupport), _secs_s(r.thinkMs), r.status])
	lines.append("")
	lines.append("Recent misses and slow ones:")
	for m in R.misses:
		var tapped := (" · tapped %s before the right one" % ", ".join(PackedStringArray(m.w))) if not (m.w as Array).is_empty() else ""
		var how := "first try" if m.q == "indep" else ("after a hint" if m.q == "hint" else "needed help")
		lines.append("- L%s %s: %s%s · %s · %s" % [TFQRng.jstr(m.lv), m.label, m.d, tapped, how, _secs_s(m.ms)])
	if not (R.tips as Array).is_empty():
		lines.append("")
		lines.append("Notes:")
		for t in R.tips:
			lines.append("- %s" % t)
	return "\n".join(PackedStringArray(lines))
