extends SceneTree
## Replays tests/fixtures/battle.json (written by tools/godot-fixtures-battle.mjs from the JS
## rules) through the GDScript port in core/ and deep-compares every result.
##   godot --headless --path godot -s res://tests/test_battle.gd
## Exits 1 on any mismatch.

const FIXTURE := "res://tests/fixtures/battle.json"
const TOL := 1e-9
const MODULES := {
	"battle": "TFBattle", "outcome": "TFOutcome", "skillInput": "TFSkillInput", "progression": "TFProgression",
	"firstSession": "TFFirstSession", "gear": "TFGear", "modes": "TFModes", "strike": "TFStrike",
}

var chars: Dictionary = {}
var fails := 0
var shown := 0
var counts := {}


func _init() -> void:
	var fx = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	if not (fx is Dictionary):
		printerr("cannot read ", FIXTURE)
		quit(1)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
	chars = data.characters.duplicate(true)
	chars.merge(fx.extraChars, true)
	# art.model on the 4 sculpted fighters is Godot-only (the web build still draws them in code),
	# so the JS fixture has none: compare the rules data without it.
	for id in ["crookhook", "jackknife", "wolfgang", "payne"]:
		if chars.has(id) and chars[id].has("art"):
			chars[id].art.erase("model")

	_section("constants", func(): _check_constants(fx))
	_section("calls", func(): _check_calls(fx.calls))
	_section("rng", func(): _check_rng(fx.rng))
	_section("battles", func(): _check_battles(fx.battles))
	_section("sims", func(): _check_sims(fx.sims, fx.rates, fx.roster))
	_section("strike_sets", func(): _check_strike_sets())
	_section("packs", func(): _check_packs())
	_section("little", func(): _check_little(fx.roster))

	var total_pass := 0
	var total := 0
	for k in counts:
		print("  %-12s %d / %d" % [k, counts[k][0], counts[k][1]])
		total_pass += counts[k][0]
		total += counts[k][1]
	print("test_battle: %d / %d checks pass%s" % [total_pass, total, "" if fails == 0 else " — %d FAILED" % fails])
	quit(1 if fails > 0 else 0)


func _section(name: String, f: Callable) -> void:
	counts[name] = [0, 0]
	_cur = name
	f.call()


var _cur := ""
var _keep := []


func _ok(cond: bool, what: String, detail: String = "") -> void:
	counts[_cur][1] += 1
	if cond:
		counts[_cur][0] += 1
		return
	fails += 1
	if shown < 25:
		shown += 1
		printerr("FAIL [", _cur, "] ", what, (": " + detail) if detail != "" else "")


# ---- deep compare -----------------------------------------------------------------------------
## Returns "" when equal, else a path and a reason.
func diff(exp: Variant, act: Variant, path: String = "") -> String:
	if TFUtil.is_num(exp) and TFUtil.is_num(act):
		if absf(float(exp) - float(act)) <= TOL:
			return ""
		return "%s: expected %s got %s" % [path, exp, act]
	if exp == null:
		if act == null or (typeof(act) == TYPE_FLOAT and is_nan(act)):
			return ""
		return "%s: expected null got %s" % [path, act]
	if exp is Dictionary:
		if not (act is Dictionary):
			return "%s: expected dict got %s" % [path, act]
		var ak := {}
		for k in act:
			ak[str(k)] = act[k]
		for k in exp:
			if not ak.has(str(k)):
				return "%s.%s: missing" % [path, k]
			var d := diff(exp[k], ak[str(k)], "%s.%s" % [path, k])
			if d != "":
				return d
		for k in ak:
			if not exp.has(k):
				return "%s.%s: unexpected key (= %s)" % [path, k, ak[k]]
		return ""
	if exp is Array:
		if not (act is Array):
			return "%s: expected array got %s" % [path, act]
		if exp.size() != act.size():
			return "%s: expected %d items got %d (%s vs %s)" % [path, exp.size(), act.size(), exp, act]
		for i in exp.size():
			var d := diff(exp[i], act[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	if exp is String:
		if (act is String or act is StringName) and String(act) == exp:
			return ""
		return "%s: expected %s got %s" % [path, exp, act]
	if typeof(exp) == typeof(act) and exp == act:
		return ""
	return "%s: expected %s got %s" % [path, exp, act]


# ---- argument substitution ----------------------------------------------------------------------
func sub(v: Variant) -> Variant:
	if v is String and v == "$chars":
		return chars
	if v is Array:
		var out := []
		for x in v:
			out.append(sub(x))
		return out
	if v is Dictionary:
		if v.has("$rnd"):
			var r := TFRng.new(int(v["$rnd"]))
			_keep.append(r) # a Callable does not keep its RefCounted alive
			return r.as_callable()
		var out := {}
		for k in v:
			out[k] = sub(v[k])
		return out
	return v


func snake(s: String) -> String:
	var out := ""
	for c in s:
		if c >= "A" and c <= "Z":
			out += "_" + c.to_lower()
		else:
			out += c
	return out


func script_for(mod: String) -> Variant:
	var cls: String = MODULES[mod]
	for g in ProjectSettings.get_global_class_list():
		if g["class"] == cls:
			return load(g["path"])
	return null


func call_fn(fn: String, args: Array) -> Variant:
	var parts := fn.split(".")
	var sc = script_for(parts[0])
	return sc.callv(snake(parts[1]), sub(args))


# ---- sections -----------------------------------------------------------------------------------
func _check_constants(fx: Dictionary) -> void:
	_ok(diff(fx.rules, TFBattle.RULES) == "", "RULES", diff(fx.rules, TFBattle.RULES))
	var c: Dictionary = fx.constants
	var mine := {
		"SLOTS": TFBattle.SLOTS, "QUALITIES": TFBattle.QUALITIES, "BATTLE_VERSION": TFBattle.BATTLE_VERSION,
		"PATHWAY_DEFAULT": TFBattle.PATHWAY_DEFAULT, "XP": TFProgression.XP, "MAX_LEVEL": TFProgression.MAX_LEVEL,
		"RING": TFSkillInput.RING, "GUIDED": TFFirstSession.GUIDED, "FIRST_BATTLE": TFFirstSession.FIRST_BATTLE,
		"COACH": TFFirstSession.COACH, "EVOLUTIONS": TFGear.EVOLUTIONS, "ARMORS": TFGear.ARMORS,
		"ARMOR_ORDER": TFGear.ARMOR_ORDER, "STYLES": TFGear.STYLES, "TOY_MAX_LEVEL": TFGear.TOY_MAX_LEVEL,
		"MODES": TFModes.MODES, "ARENA_IDS": TFModes.arena_ids(), "BOSS_HP": TFModes.BOSS_HP,
		"BOSS_SCALE": TFModes.BOSS_SCALE, "TOURNAMENT_STOPS": TFModes.TOURNAMENT_STOPS,
	}
	for k in c:
		var d := diff(c[k], mine.get(k))
		_ok(d == "", "constant " + k, d)


func _check_calls(calls: Array) -> void:
	for c in calls:
		var got = call_fn(c.fn, c.args)
		var d := diff(c.out, got)
		_ok(d == "", "%s%s" % [c.fn, JSON.stringify(c.args).left(160)], d)


func _check_rng(cases: Array) -> void:
	for c in cases:
		var r := TFRng.new(c.seed)
		_ok(diff(c.state0, r.state) == "", "rng state0 seed %s" % c.seed, diff(c.state0, r.state))
		var next := []
		for i in c.next.size():
			next.append(r.next())
		_ok(diff(c.next, next) == "", "rng next seed %s" % c.seed, diff(c.next, next))
		var ints := []
		for i in c.ints.size():
			ints.append(r.int_between(-3, 9))
		_ok(diff(c.ints, ints) == "", "rng int seed %s" % c.seed, diff(c.ints, ints))
		var roster: Array = ["rex", "tree", "rockfish", "arthur", "witch", "nightwing", "roo", "bass", "crookhook", "jackknife", "wolfgang", "payne"]
		var picks := []
		for i in c.picks.size():
			picks.append(r.pick(roster))
		_ok(diff(c.picks, picks) == "", "rng pick seed %s" % c.seed, diff(c.picks, picks))
		var sh := r.shuffle(roster)
		_ok(diff(c.shuffled, sh) == "", "rng shuffle seed %s" % c.seed, diff(c.shuffled, sh))
		_ok(diff(c.stateEnd, r.state) == "", "rng end state seed %s" % c.seed)


func _probe(s: Dictionary, ch: Dictionary) -> Dictionary:
	var can := {}
	for a in ["quick", "power", "guard", "special", "attack", "defend"]:
		can[a] = TFBattle.can_act(s, a)
	return {
		"intent": TFBattle.foe_intent(s, ch), "can": can, "meter": TFBattle.meter_of(s),
		"combo": TFBattle.combo_of(s), "stars": TFBattle.stars_for(s), "valid": TFBattle.is_valid_battle(s, ch),
	}


func _check_battles(battles: Array) -> void:
	for b in battles:
		var ch := chars
		var hero_id = b.create.heroId if b.create != null else b.start.heroId
		if b.kit != null:
			ch = TFGear.kit_chars(chars, hero_id, b.kit.kit, b.kit.rec)
		var s: Dictionary
		if b.start != null:
			s = b.start.duplicate(true)
		else:
			var opts: Dictionary = b.create.duplicate(true)
			opts["chars"] = ch
			s = TFBattle.create_battle(opts)
		var d := diff(b.initial, s)
		_ok(d == "", "%s initial" % b.name, d)
		var i := 0
		for st in b.steps:
			var out: Dictionary
			if st.op == "hero":
				out = TFBattle.hero_act(s, st.action, st.get("quality"), ch)
			else:
				out = TFBattle.foe_act(s, ch)
			if not out.has("error"):
				s = out.state
			d = diff(st.out, out)
			_ok(d == "", "%s step %d (%s %s %s)" % [b.name, i, st.op, st.get("action", ""), st.get("quality", "")], d)
			d = diff(st.probe, _probe(s, ch))
			_ok(d == "", "%s step %d probe" % [b.name, i], d)
			i += 1


func _check_sims(sims: Array, rates: Array, roster: Array) -> void:
	for c in sims:
		var o: Dictionary = c.opts.duplicate(true)
		o["chars"] = chars
		var rng := TFRng.new(c.seed)
		o["rng"] = rng
		var got := TFSim.play_battle(o)
		var d := diff(c.out, got)
		_ok(d == "", "sim %s" % JSON.stringify(c.opts), d)
		_ok(diff(c.rngState, rng.state) == "", "sim rng %s" % JSON.stringify(c.opts))
	for c in rates:
		var o: Dictionary = c.opts.duplicate(true)
		o["chars"] = chars
		o["roster"] = roster
		var got := TFSim.win_rate(o)
		var d := diff(c.out, got)
		_ok(d == "", "winRate %s" % JSON.stringify(c.opts), d)
		print("  winRate %s -> %.1f%% (%d battles)" % [JSON.stringify(c.opts), got.rate * 100.0, got.battles])


func _check_strike_sets() -> void:
	# the exported sets in data/strike_moves.json must equal what TFStrike builds
	var sm = JSON.parse_string(FileAccess.get_file_as_string("res://data/strike_moves.json"))
	for id in sm.sets:
		var d := diff(sm.sets[id], TFStrike.strike_set(chars.get(id)))
		_ok(d == "", "strike set " + id, d)


func _check_packs() -> void:
	# weaker minions fight 2 or 3 at a time (core/battle.gd PACK); toys never do
	var base := {"heroId": "rex", "chars": chars, "arenaId": "bedroom", "strike": true}
	var toy: Dictionary = TFBattle.create_battle(base.merged({"foeId": "tree", "pack": true}))
	var toy0: Dictionary = TFBattle.create_battle(base.merged({"foeId": "tree"}))
	_ok(not toy.foe.has("pack") and toy.foe.maxHp == toy0.foe.maxHp, "toy foe ignores pack")
	_ok(TFBattle.pack_size("crab", chars) == 3 and TFBattle.pack_size("rexlet", chars) == 2, "pack sizes")
	_ok(TFBattle.pack_size("crab", chars, true) == 1 and TFBattle.pack_size("crab", chars, false, true) == 1, "no pack for a boss or guided fight")
	var one: Dictionary = TFBattle.create_battle(base.merged({"foeId": "crab"}))
	_ok(not one.foe.has("pack"), "pack is opt-in")
	var s: Dictionary = TFBattle.create_battle(base.merged({"foeId": "crab", "pack": true}))
	_ok(int(s.foe.get("pack", 0)) == 3, "crab comes three strong")
	_ok(absf(float(s.foe.maxHp) - float(one.foe.maxHp) * 1.8) <= 1.0, "pack pool is 3 x 0.6 of one crab", "%s vs %s" % [s.foe.maxHp, one.foe.maxHp])
	var p: Dictionary = TFBattle.pack_of(s)
	var sum := 0.0
	for h in p.hps:
		sum += float(h)
	_ok(p.alive == 3 and absf(sum - float(s.foe.maxHp)) < 0.01, "fresh pack: all standing, shares add up")
	var per: float = p.per
	var ev: Array = []
	TFBattle._damage(s, "foe", ceil(per) + 1, ev)
	var pk := {}
	for e in ev:
		if e.get("type") == "pack_ko":
			pk = e
	_ok(pk.get("fell", 0) == 1 and pk.get("alive", 0) == 2, "a big hit drops the front one", str(ev))
	p = TFBattle.pack_of(s)
	_ok(float(p.hps[0]) == 0.0 and float(p.hps[1]) < per and float(p.hps[2]) == per, "the extra carries into the next one", str(p.hps))
	_ok(s.get("result") == null, "fight goes on while one stands")
	# foe hits soften as the pack thins
	var full: Dictionary = TFBattle.create_battle(base.merged({"foeId": "crab", "pack": true}))
	full["turn"] = "foe"
	var thin: Dictionary = full.duplicate(true)
	thin.foe["hp"] = int(per * 0.5)
	var dmg_full := 0
	var dmg_thin := 0
	for e in TFBattle.foe_act(full, chars).events:
		if e.get("type") == "damage" and e.get("target") == "hero":
			dmg_full = int(e.amount)
	for e in TFBattle.foe_act(thin, chars).events:
		if e.get("type") == "damage" and e.get("target") == "hero":
			dmg_thin = int(e.amount)
	_ok(dmg_thin < dmg_full and dmg_full > 0, "last one standing hits softer", "%d vs %d" % [dmg_thin, dmg_full])
	ev = []
	TFBattle._damage(s, "foe", 9999, ev)
	var kinds := []
	for e in ev:
		kinds.append(e.type)
	_ok(s.result == "win" and kinds.has("pack_ko") and kinds.find("pack_ko") < kinds.find("ko"), "the pack falls before the KO", str(kinds))


func _check_little(roster: Array) -> void:
	# little-kid fights, ages 3-5 (core/battle.gd LITTLE; Godot-only, so no fixture)
	var base := {"heroId": "rex", "foeId": "tree", "chars": chars, "pathway": "early", "strike": true}
	var s: Dictionary = TFBattle.create_battle(base.merged({"little": true}))
	_ok(s.get("little", false), "little is set")
	_ok(int(s.foe.maxHp) == int(round(float(chars.tree.maxHp) * TFBattle.LITTLE.foeHp)), "foe has 0.8 of its health", str(s.foe.maxHp))
	var plain: Dictionary = TFBattle.create_battle(base)
	_ok(not plain.has("little") and plain.foe.maxHp > s.foe.maxHp, "little is opt-in; older fights unchanged")
	var guided: Dictionary = TFBattle.create_battle(base.merged({"little": true, "guided": true}))
	_ok(not guided.has("little"), "the guided first fight keeps its own rules")
	# the hero's health stops at 1: no knockout
	var ev: Array = []
	TFBattle._damage(s.duplicate(true), "hero", 9999, ev)
	_ok(ev[0].hp == 1 and not ev.any(func(e): return e.type == "ko"), "the hero is never knocked out", str(ev))
	# three first-try answers win every matchup (Attack, Attack, Special)
	var slow := []
	for h in roster:
		for f in roster:
			if h == f:
				continue
			var b: Dictionary = TFBattle.create_battle(base.merged({"heroId": h, "foeId": f, "little": true}))
			for i in 3:
				if b.result != null:
					break
				b = TFBattle.hero_act(b, "special" if TFBattle.can_act(b, "special") else "power", "indep", chars).state
				if b.result == null:
					b = TFBattle.foe_act(b, chars).state
			if b.result != "win" or b.get("tired", false):
				slow.append("%s v %s" % [h, f])
	_ok(slow.is_empty(), "three first-try answers win", str(slow))
	# the 4th hero turn ends it: the foe gets tired
	var t: Dictionary = s.duplicate(true)
	t.stats["turns"] = TFBattle.LITTLE.turns - 1
	t.foe["hp"] = int(t.foe.maxHp * 0.2)
	var r: Dictionary = TFBattle.hero_act(t, "guard", "none", chars)
	_ok(r.state.result == "win" and r.state.get("tired", false), "nearly beaten and tired: a win", str(r.state.result))
	_ok(r.events.any(func(e): return e.type == "tired" and e.result == "win"), "tired event")
	t.foe["hp"] = t.foe.maxHp
	r = TFBattle.hero_act(t, "guard", "none", chars)
	_ok(r.state.result == "lose" and r.state.get("tired", false) and r.state.hero.hp > 0, "not beaten: a kind let's-try-again")
	_ok(not r.events.any(func(e): return e.type == "ko"), "nobody knocked out on a tired ending")
	t.stats["turns"] = TFBattle.LITTLE.turns - 2
	_ok(TFBattle.hero_act(t, "guard", "none", chars).state.result == null, "turn 3 goes on")
	# winnable but not a free win; learning off judged like an answer, so both stay fair
	_ok(TFSkillInput.off_input_for("early", {"little": true}) == "match", "little fights tap the glowing target")
	_ok(TFSkillInput.judge_match(0) == "indep" and TFSkillInput.judge_match(1) == "hint" and TFSkillInput.judge_match(2) == "support", "judge_match")
	var o := {"chars": chars, "roster": roster, "pathway": "early", "strike": true, "little": true, "rounds": 2, "seed": 1}
	var good := TFSim.win_rate(o.merged({"accuracy": 0.9}))
	var half := TFSim.win_rate(o.merged({"accuracy": 0.5}))
	var rnd := TFSim.win_rate(o.merged({"accuracy": "random"}))
	var rnd_off := TFSim.win_rate(o.merged({"accuracy": "random", "mode": "off"}))
	var good_off := TFSim.win_rate(o.merged({"accuracy": 0.9, "mode": "off"}))
	_ok(good.rate >= 0.97 and good.turns <= 3.5, "90% wins in about 3 turns", str(good))
	_ok(half.rate >= 0.9, "50% still wins nearly always", str(half))
	_ok(rnd.rate > 0.2 and rnd.rate < 0.8, "random tapping sometimes wins, not always", str(rnd))
	_ok(absf(rnd_off.rate - rnd.rate) < 0.05 and absf(good_off.rate - good.rate) < 0.05, "learning off as fair as on", "%s / %s" % [rnd_off, good_off])
	print("  little: 90%% %.1f%% (%.1f turns), 50%% %.1f%%, random %.1f%%, off random %.1f%%" % [good.rate * 100, good.turns, half.rate * 100, rnd.rate * 100, rnd_off.rate * 100])
