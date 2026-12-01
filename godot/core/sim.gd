class_name TFSim
extends RefCounted
## Port of test/_sim.mjs: deterministic battle simulator for balance checks.
## Plays whole battles through TFBattle with a seeded TFRng and a scripted child:
##   accuracy p   each tap on a question is right with chance p ('indep' p, 'hint' (1-p)p,
##                'support' the rest); buttons: special when ready, guard on a visible
##                threat half the time, otherwise power (3 in 4) or quick
##   'random'     taps any button and any answer: 1 in 3 right first, then 1 in 2
## mode 'off': power moves and specials use the learning-off skill input (TFSkillInput).
## little: a little-kid fight (TFBattle.LITTLE; Godot-only), whose learning-off input is the
## glowing-target 'match', tapped like an answer.
## Without `little`, the same rng draws in the same order as the JS, so results match it exactly.


static func _answer(rng: TFRng, accuracy: Variant) -> String:
	if accuracy is String and accuracy == "random":
		var r := rng.next()
		return "indep" if r < 1.0 / 3.0 else ("hint" if r < 2.0 / 3.0 else "support")
	if rng.next() < accuracy:
		return "indep"
	if rng.next() < accuracy:
		return "hint"
	return "support"


static func _legal(s: Dictionary, slots: Array) -> Array:
	var out := []
	for k in slots:
		if TFBattle.can_act(s, k):
			out.append(k)
	return out


static func _threat(s: Dictionary, chars: Dictionary) -> bool:
	return TFUtil.truthy(s.foe.get("windup")) or TFBattle._is(TFBattle.foe_intent(s, chars), "slam")


static func _choose_strike(rng: TFRng, s: Dictionary, chars: Dictionary, accuracy: Variant, plan: String) -> Variant:
	var slots := _legal(s, TFBattle.strike_slots(s))
	if accuracy is String and accuracy == "random":
		return rng.pick(slots)
	var threat := _threat(s, chars)
	if plan == "smart":
		if TFUtil.truthy(s.foe.get("braced")) and slots.has("special"):
			return "special"
		if threat and slots.has("guard"):
			return "guard"
		if slots.has("special"):
			return "special"
		return "quick" if slots.has("quick") and rng.next() < 0.25 else "power"
	if slots.has("special"):
		return "special"
	if threat and slots.has("guard") and rng.next() < 0.5:
		return "guard"
	return "quick" if slots.has("quick") and rng.next() < 0.25 else "power"


static func _choose(rng: TFRng, s: Dictionary, chars: Dictionary, accuracy: Variant, plan: String) -> Variant:
	if TFUtil.truthy(s.get("strike")):
		return _choose_strike(rng, s, chars, accuracy, plan)
	if accuracy is String and accuracy == "random":
		return rng.pick(_legal(s, TFBattle.SLOTS))
	if TFBattle.can_act(s, "special"):
		return "special"
	var threat := _threat(s, chars)
	if threat and TFBattle.can_act(s, "guard") and rng.next() < 0.5:
		return "guard"
	return "power" if rng.next() < 0.75 else "quick"


static func _off_input(rng: TFRng, input: String, accuracy: Variant) -> String:
	if input == "cheer":
		return "cheer"
	if input == "match":
		return _answer(rng, accuracy)
	if accuracy is String and accuracy == "random":
		var R: Dictionary = TFSkillInput.RING
		return TFSkillInput.judge_ring(350 + rng.next() * R.beat * R.loops, R)
	return _answer(rng, accuracy)


## One battle. opts: heroId, foeId, chars, pathway, accuracy, rng (TFRng), boss, mode ('on'|'off'),
## input, guided, strike, little, plan ('naive'|'smart'). Returns {result, turns, charged}.
static func play_battle(opts: Dictionary) -> Dictionary:
	var chars: Dictionary = opts.chars
	var rng: TFRng = opts.rng
	var accuracy = opts.accuracy
	var pathway = opts.get("pathway")
	var plan: String = opts.get("plan", "naive")
	var s := TFBattle.create_battle({
		"heroId": opts.heroId, "foeId": opts.foeId, "chars": chars, "pathway": pathway,
		"boss": opts.get("boss", false), "guided": opts.get("guided", false), "strike": opts.get("strike", false),
		"little": opts.get("little", false),
	})
	var turns := 0
	var charged := 0
	var off = null
	if opts.get("mode", "on") == "off":
		off = opts.get("input") if TFUtil.truthy(opts.get("input")) else TFSkillInput.off_input_for(pathway, {"little": s.get("little", false)})
	while not TFUtil.truthy(s.result):
		turns += 1
		if turns > 80:
			break
		var slot = _choose(rng, s, chars, accuracy, plan)
		var asks: bool = slot == "power" or slot == "special"
		var q := "none"
		if asks:
			q = _off_input(rng, off, accuracy) if off != null else _answer(rng, accuracy)
		s = TFBattle.hero_act(s, slot, q, chars).state
		if TFUtil.truthy(s.result):
			break
		var r := TFBattle.foe_act(s, chars)
		for e in r.events:
			if e.type == "action" and TFUtil.truthy(e.get("charged")):
				charged += 1
				break
		s = r.state
	return {"result": s.result, "turns": turns, "charged": charged}


## Every hero against every other toy, `rounds` times each. Returns {rate, battles, chargedPerBattle, turns}.
static func win_rate(opts: Dictionary) -> Dictionary:
	var rng := TFRng.new(opts.get("seed", 1))
	var roster: Array = opts.roster
	var wins := 0
	var n := 0
	var charged := 0
	var turns := 0
	for k in int(opts.get("rounds", 2)):
		for hero_id in roster:
			for foe_id in roster:
				if hero_id == foe_id:
					continue
				var o := opts.duplicate()
				o["heroId"] = hero_id
				o["foeId"] = foe_id
				o["rng"] = rng
				var r := play_battle(o)
				n += 1
				if TFBattle._is(r.result, "win"):
					wins += 1
				charged += r.charged
				turns += r.turns
	return {"rate": float(wins) / n, "battles": n, "chargedPerBattle": float(charged) / n, "turns": float(turns) / n}
