class_name TFQuestionPicker
extends RefCounted
## Port of src/logic/question-picker.js. Chooses the next question so the player
## practises skills instead of memorising answers: no repeats of the last RECENT_MAX,
## reviews of missed skills a few questions later in a new form, and per-strand Elo
## (TFElo) to lean toward the pathway's target success rate.
## Memory lives in save.data.learning.mem (TFLearningLog keeps it tidy).

const RECENT_MAX := 25
const REVIEW_MAX := 8
const REVIEW_TRIES := 2  # a skill comes back at most this many times in a row
const ATTEMPTS := 80


static func default_mem() -> Dictionary:
	return {"recent": {"math": [], "reading": []}, "review": [], "asked": {"math": 0, "reading": 0}, "elo": {}}


static func _field(d: Variant, k: String) -> Variant:
	return d.get(k) if d is Dictionary else null


static func normalize_mem(m: Variant) -> Dictionary:
	var base := default_mem()
	if not (m is Dictionary):
		return base
	var list := func(x: Variant) -> Array:
		if not (x is Array):
			return []
		return x.filter(func(k): return typeof(k) == TYPE_STRING).slice(-RECENT_MAX)
	var review: Array = []
	if m.get("review") is Array:
		var kinds := TFChallenges.kinds()
		review = m.review.filter(func(r): return r is Dictionary and kinds.has(r.get("kind")) and typeof(r.get("skill")) == TYPE_STRING).slice(-REVIEW_MAX)
	var recent = m.get("recent")
	var asked = m.get("asked")
	return {
		"recent": {"math": list.call(_field(recent, "math")), "reading": list.call(_field(recent, "reading"))},
		"review": review,
		"asked": {"math": TFQRng.to_i32(_field(asked, "math")), "reading": TFQRng.to_i32(_field(asked, "reading"))},
		"elo": TFElo.normalize_elo(m.get("elo")),
	}


static func _make(domain: String, level: Variant, rng, force: Variant, off: Variant) -> Dictionary:
	if domain == "math":
		return TFChallenges.make_math(level, rng, force, off)
	return TFChallenges.make_reading(level, rng, force, off)


## domain: 'math' | 'reading'. opts: { force, off = [], mem = null, pathway = 'early' }.
## mem may be null (then it's a plain random question). mem is mutated, like the JS.
static func pick_question(domain: String, level: int, rng, opts: Dictionary = {}) -> Dictionary:
	var force = opts.get("force")
	var off: Array = opts.get("off", []) if opts.get("off") is Array else []
	var mem = opts.get("mem")
	var pathway = opts.get("pathway", "early") if opts.get("pathway") != null else "early"
	if TFQRng.truthy(force) or not (mem is Dictionary):
		return _make(domain, level, rng, force, off)
	var recent: Array = mem.recent.get(domain, []) if mem.recent.get(domain) is Array else []
	var here := TFChallenges.kinds_at(domain, level).filter(func(k): return not off.has(k))

	# a review that's due, in a new form where possible
	var due = null
	for ri in mem.review.size():
		var r = mem.review[ri]
		if r.domain == domain and r.due <= mem.asked[domain]:
			due = r
			mem.review.remove_at(ri)
			break
	if due != null:
		var forms: Array = (TFChallenges.REVIEW_AS.get(due.kind, [due.kind]) as Array).filter(func(k): return here.has(k) or k == due.kind)
		for kind in forms:
			if not here.has(kind) and kind != due.kind:
				continue
			for i in ATTEMPTS:
				var ch := _make(domain, level, rng, kind, off)
				if TFChallenges.skill_of(ch) == due.skill and TFChallenges.key_of(ch) != due.key:
					ch["review"] = (int(due.tries) if TFQRng.truthy(due.get("tries")) else 0) + 1
					return ch
		# couldn't build it at this level: let it go

	# a fresh question that isn't one of the recent ones, from a strand near his target
	if not (mem.get("elo") is Dictionary):
		mem["elo"] = {}
	var elo: Dictionary = mem.elo
	var kind = TFElo.choose_kind(elo, here if not here.is_empty() else TFChallenges.kinds_at(domain, level), level, pathway, rng)
	var at: int = level
	if TFQRng.truthy(kind):
		at = TFElo.level_for(elo, kind, level, func(lv): return TFChallenges.kinds_at(domain, lv).has(kind))
	var ch = _fresh(domain, at, rng, kind, off, recent)
	if ch == null:  # that strand has run out of new questions for now: any kind at the level
		ch = _fresh(domain, level, rng, null, off, recent, 30)
		if ch == null:
			ch = _make(domain, level, rng, null, off)
		return ch
	ch["at"] = at
	if at < level:
		ch["eased"] = true  # asked a level easier: doesn't count toward stepping up
	return ch


static func _fresh(domain: String, level: int, rng, kind: Variant, off: Array, recent: Array, tries: int = 12) -> Variant:
	for i in tries:
		var ch := _make(domain, level, rng, kind, off)
		if not recent.has(TFChallenges.key_of(ch)):
			return ch
	return null


## After an answer: remember it, and queue a review if the child needed help.
static func remember_answer(mem: Variant, ch: Dictionary, quality: String) -> Variant:
	var info = TFChallenges.kinds().get(ch.get("kind"))
	if not (mem is Dictionary) or info == null:
		return mem
	var domain: String = info.domain
	mem.asked[domain] = int(mem.asked[domain]) + 1
	if not (mem.get("elo") is Dictionary):
		mem["elo"] = {}
	var lvl = ch.get("at") if ch.get("at") != null else ch.get("level")
	var n_opts = (ch.options as Array).size() if ch.get("options") is Array else null
	TFElo.update_elo(mem.elo, ch.kind, lvl, quality, n_opts)
	var r: Array = mem.recent[domain]
	r.append(TFChallenges.key_of(ch))
	if r.size() > RECENT_MAX:
		var cut := r.size() - RECENT_MAX
		for i in cut:
			r.remove_at(0)
	var tries: int = int(ch.review) if TFQRng.truthy(ch.get("review")) else 0
	if quality != "indep" and tries < REVIEW_TRIES:
		var skill := TFChallenges.skill_of(ch)
		var exists := false
		for x in mem.review:
			if x.skill == skill:
				exists = true
				break
		if not exists:
			var asked: int = mem.asked[domain]
			mem.review.append({"domain": domain, "kind": ch.kind, "skill": skill, "key": TFChallenges.key_of(ch), "due": asked + 3 + (asked % 3), "tries": tries})
			if mem.review.size() > REVIEW_MAX:
				mem.review.remove_at(0)
	return mem
