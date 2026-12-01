class_name TFBattle
extends RefCounted
## Port of src/logic/battle.js: pure battle rules. No nodes, no timing, no audio.
## Every function takes a state Dictionary and returns {state, events} with a NEW state.
## Presentation reads `events` and animates them; it never decides outcomes.
## State and event dictionaries keep the JS key names (camelCase) so saves and fixtures match.
##
## Each character has 4 moves, one per slot:
##   quick   reliable hit, no question, +1 energy
##   power   bigger hit; asks a MATH question when Learning is on, +1 energy (+2 if answered alone)
##   guard   protects against the foe's next move (block / reflect / dodge), +1 energy
##   special needs full energy; asks a READING question when Learning is on
## Quality of a skill input: 'indep', 'hint', 'support', 'cheer' or 'none'.
## Where JS throws, these functions return {"error": message} instead.
## See the JS file for the full design notes (stakes, loadouts, strike mode).

const RULES := {
	"maxEnergy": 3,
	"quick": 12,
	"base": {"power": 16, "special": 28},
	"skillBonus": {"indep": 1.4, "hint": 1.15, "cheer": 1.15, "support": 1, "none": 1},
	"energy": {"quick": 1, "power": 1, "powerIndepBonus": 1, "guard": 1, "perfect": 1},
	"guardFactor": 0.2,
	"reflect": 6,
	"heal": 16,
	"foe": {"quick": 8, "power": 12, "slam": 22},
	"quickRead": [1, 0.8, 0.65],
	"cheerEvery": 2,
	"secondWind": {"at": 0.3, "energy": 1, "drain": 1},
	"retryHand": {"after": 2, "energy": 1},
	"boss": {"pipsLess": 1, "minPips": 2, "chargedPower": 1.2},
	"stakes": {
		"early": {"pips": 3, "perWrong": 1, "drain": 1, "chargedHit": 36, "foePower": 0.9, "foeHp": 1.5},
		"growing": {"pips": 2, "perWrong": 1, "drain": 1, "chargedHit": 46, "foePower": 1, "foeHp": 1.4},
		"older": {"pips": 2, "perWrong": 1, "drain": 1, "chargedHit": 50, "foePower": 1.05, "foeHp": 1.45},
	},
	"strike": {
		"combo": [1, 1.15, 1.3], "armor": 0.5, "shatter": 1.5, "armorOn": ["growing", "older"],
		"foeHp": {"early": 1.2, "growing": 1.15, "older": 1.15},
	},
	# The whole-number hit tables the formula gives (hit_for), as in JS RULES.power / RULES.special.
	"power": {"indep": 22, "hint": 18, "cheer": 18, "support": 16, "none": 16},
	"special": {"indep": 39, "hint": 32, "cheer": 32, "support": 28, "none": 28},
}

const PATHWAY_DEFAULT := "early"
const WRONG_TAPS := {"indep": 0, "hint": 1, "support": 2, "cheer": 0, "none": 0}
const SLOTS := ["quick", "power", "guard", "special"]
const QUALITIES := ["indep", "hint", "support", "cheer", "none"]
const BATTLE_VERSION := 2
const ALIAS := {"attack": "power", "defend": "guard"}
const DEFAULT_PATTERN := ["quick", "power", "charge", "slam"]

## Weaker board minions fight as a pack, RPG style (Matt, Nov 29): three of the
## small ones, two of the rest. Opt in with create_battle's "pack": true; the
## pack's health is one pool split evenly, so damage runs front to back and a big
## hit can carry into the next one. Fewer standing means softer foe hits.
const PACK := {"crab": 3, "frog": 3, "imp": 3, "sprout": 3, "minnow": 3, "rexlet": 2, "squire": 2, "squirrel": 2, "bones": 2}
const PACK_HP := {2: 0.65, 3: 0.6}   # each member's share of one minion's health
const PACK_POWER := 0.4              # foe power drops by up to this as the pack thins

## Little-kid fights, ages 3-5 (Matt, Dec 1; Godot-only): about three exchanges and never a
## knockout. The foe has LITTLE.foeHp of its health (three first-try answers win), the hero's
## health stops at 1, and after LITTLE.turns hero turns the foe "gets tired" and the fight ends
## kindly: a win if the foe is down to LITTLE.tiredWin of its health, otherwise a friendly
## "let's try again" (result "lose" with `tired`, nobody knocked out). Opt in with
## create_battle's "little": true; the guided first fight keeps its own rules.
const LITTLE := {"foeHp": 0.8, "turns": 5, "tiredWin": 0.25, "heroFloor": 1}


static func _t(v: Variant) -> bool:
	return TFUtil.truthy(v)


static func _is(v: Variant, s: String) -> bool:
	return (v is String or v is StringName) and String(v) == s


## The whole-number hit the formula gives for a slot and answer quality.
static func hit_for(slot: Variant, quality: Variant) -> Variant:
	var base = RULES.base.get(slot) if slot is String else null
	if base == null:
		return NAN
	var bonus = RULES.skillBonus.get(quality) if quality is String else null
	return TFUtil.jround(base * TFUtil.nn(bonus, 1))


static func stakes_for(s: Variant) -> Dictionary:
	var pw = s.get("pathway") if s is Dictionary else null
	var st = RULES.stakes.get(pw) if pw is String else null
	return st if st != null else RULES.stakes[PATHWAY_DEFAULT]


## The meter size for THIS battle: a giant's is one pip smaller (never below RULES.boss.minPips).
static func pips_for(s: Variant) -> int:
	var p: int = stakes_for(s).pips
	if s is Dictionary and _t(s.get("boss")):
		return maxi(RULES.boss.minPips, p - RULES.boss.pipsLess)
	return p


static func slot_of(a: Variant) -> Variant:
	if a is String and ALIAS.has(a):
		return ALIAS[a]
	return a


static func move_for(def: Variant, slot: Variant) -> Variant:
	var sl = slot_of(slot)
	var moves = def.get("moves") if def is Dictionary else null
	if not (moves is Array):
		return null
	for m in moves:
		if m is Dictionary and m.get("slot") is String and sl is String and m.get("slot") == sl:
			return m
		if m is Dictionary and m.get("slot") == null and sl == null:
			return m
	return null


## Which question a move asks (null = none).
static func learning_for(slot: Variant) -> Variant:
	slot = slot_of(slot)
	if _is(slot, "power"):
		return "math"
	if _is(slot, "special"):
		return "reading"
	return null


## opts: heroId, foeId, chars, arenaId='bedroom', boss=false, pathway='early',
## startEnergy=0, guided=false, strike=false, pack=false, little=false.
## Returns the new state ({"error"} on bad ids).
static func create_battle(opts: Dictionary) -> Dictionary:
	var hero_id = opts.get("heroId")
	var foe_id = opts.get("foeId")
	var chars: Dictionary = TFUtil.dict_or_empty(opts.get("chars"))
	var arena_id = opts.get("arenaId", "bedroom")
	var boss = opts.get("boss", false)
	var pathway = opts.get("pathway", PATHWAY_DEFAULT)
	var start_energy = opts.get("startEnergy", 0)
	var guided = opts.get("guided", false)
	var strike = opts.get("strike", false)
	var h = chars.get(hero_id)
	var f = chars.get(foe_id)
	if not _t(h) or not _t(f):
		return {"error": "unknown character"}
	if not (pathway is String) or not RULES.stakes.has(pathway):
		pathway = PATHWAY_DEFAULT
	var strike_hp = TFUtil.jor(RULES.strike.foeHp.get(pathway), 1) if _t(strike) else 1
	var pack := pack_size(foe_id, chars, boss, guided) if _t(opts.get("pack")) else 1
	var pack_hp = pack * PACK_HP[pack] if pack > 1 else 1
	var little: bool = _t(opts.get("little")) and not _t(guided)
	var foe_hp
	if little:
		foe_hp = TFUtil.jround(f.maxHp * (1.35 if _t(boss) else 1) * LITTLE.foeHp * pack_hp)
	else:
		foe_hp = TFUtil.jround(f.maxHp * (1.35 if _t(boss) else 1) * RULES.stakes[pathway].foeHp * (TFFirstSession.GUIDED.foeHp if _t(guided) else 1) * strike_hp * pack_hp)
	var special_move = TFUtil.jor(move_for(h, "special"), {})
	var s := {
		"v": BATTLE_VERSION,
		"heroId": hero_id,
		"foeId": foe_id,
		"arenaId": arena_id,
		"pathway": pathway,
		"round": 1,
		"turn": "hero",
		"result": null,
		"hero": {
			"hp": h.maxHp, "maxHp": h.maxHp,
			"energy": maxi(0, mini(RULES.maxEnergy - 1, TFUtil.to_i32(h.get("startEnergy")) + TFUtil.to_i32(start_energy))),
			"guard": null, "shield": false, "secondWind": false, "quickStreak": 0,
			"specialCost": max(1, min(RULES.maxEnergy, TFUtil.jor(special_move.get("energyCost"), RULES.maxEnergy))),
		},
		"boss": boss,
	}
	if _t(guided):
		s["guided"] = true
	if _t(strike):
		s["strike"] = true
	if little:
		s["little"] = true
	s["foe"] = {"hp": foe_hp, "maxHp": foe_hp, "charged": false, "dizzy": false, "step": 0, "meter": 0, "windup": false, "windupFresh": false}
	if pack > 1:
		s.foe["pack"] = pack
	s["stats"] = {"indep": 0, "hint": 0, "support": 0, "turns": 0}
	return s


## How many fight as a pack for this foe (1 = a single foe).
static func pack_size(foe_id: Variant, chars: Dictionary, boss: Variant = false, guided: Variant = false) -> int:
	if _t(boss) or _t(guided):
		return 1
	var f = chars.get(foe_id)
	if not (f is Dictionary) or not _t(f.get("minion")):
		return 1
	return int(PACK.get(foe_id, 1))


## The pack as the player sees it: {n, alive, per, hps}. hps[i] is member i's
## health, front to back; members fall in order, so hps[0] empties first.
static func pack_of(s: Dictionary) -> Dictionary:
	var f: Dictionary = s.foe
	var n := int(f.get("pack", 1))
	var per := float(f.maxHp) / float(n)
	var hp := float(f.hp)
	var alive := clampi(int(ceil(hp / per - 0.0001)), 0, n)
	var hps := []
	for i in n:
		var behind := n - 1 - i   # members still full behind this one
		hps.append(clampf(hp - per * behind, 0.0, per) if i >= n - alive else 0.0)
	return {"n": n, "alive": alive, "per": per, "hps": hps}


static func _pack_alive(s: Dictionary) -> int:
	return int(pack_of(s).alive)


static func can_act(s: Variant, action: Variant) -> bool:
	if not (s is Dictionary) or _t(s.get("result")) or not _is(s.get("turn"), "hero"):
		return false
	var slot = slot_of(action)
	if _is(slot, "special"):
		return s.hero.energy >= TFUtil.jor(s.hero.get("specialCost"), RULES.maxEnergy)
	# a guard can't be used twice in a row (otherwise a dodger could never be hit)
	if _is(slot, "guard"):
		return not _is(s.hero.get("lastSlot"), "guard")
	return _is(slot, "quick") or _is(slot, "power")


static func _gain_energy(s: Dictionary, amount: Variant, events: Array, reason: String) -> void:
	var before = s.hero.energy
	s.hero["energy"] = min(RULES.maxEnergy, before + amount)
	var gained = s.hero.energy - before
	if gained > 0:
		events.append({"type": "energy", "gained": gained, "energy": s.hero.energy, "reason": reason})


static func _damage(s: Dictionary, target: String, amount: Variant, events: Array, extra: Dictionary = {}) -> void:
	var t: Dictionary = s[target]
	var amt = max(0, TFUtil.jround(amount))
	var pack_before := _pack_alive(s) if target == "foe" and t.has("pack") else 0
	# a guided or little-kid battle's foe "gets tired" before the hero falls
	var floor_hp = 0
	if target == "hero" and _t(s.get("guided")):
		floor_hp = TFFirstSession.GUIDED.heroFloor
	elif target == "hero" and _t(s.get("little")):
		floor_hp = LITTLE.heroFloor
	t["hp"] = max(min(floor_hp, t.hp), t.hp - amt)
	var ev := {"type": "damage", "target": target, "amount": amt, "hp": t.hp, "maxHp": t.maxHp}
	for k in extra:
		ev[k] = extra[k]
	events.append(ev)
	if pack_before > 0:
		var left := _pack_alive(s)
		if left < pack_before:
			events.append({"type": "pack_ko", "fell": pack_before - left, "alive": left, "n": int(t.pack)})
	if t.hp == 0 and not _t(s.get("result")):
		s["result"] = "win" if target == "foe" else "lose"
		events.append({"type": "ko", "target": target})


## The foe's charge meter after an answered question.
static func _charge_meter(s: Dictionary, quality: String, ev: Array) -> void:
	var st := stakes_for(s)
	var f: Dictionary = s.foe
	if _t(s.get("guided")):
		return # the guided first battle never charges
	if _t(f.get("windup")):
		return # already winding up: the next attack is charged either way
	var before = TFUtil.jor(f.get("meter"), 0)
	var wrong = TFUtil.jor(WRONG_TAPS.get(quality), 0)
	if quality == "cheer":
		f["cheers"] = TFUtil.jor(f.get("cheers"), 0) + 1
		wrong = 1 if int(f.cheers) % int(RULES.cheerEvery) == 0 else 0
	var meter = before
	var pips := pips_for(s)
	if _t(wrong):
		meter = min(pips, before + wrong * st.perWrong)
	elif quality == "indep":
		meter = max(0, before - st.drain)
	if meter == before:
		return
	f["meter"] = meter
	var reason := "brave" if quality == "cheer" else ("wrong" if _t(wrong) else "drain")
	ev.append({"type": "meter", "target": "foe", "meter": meter, "max": pips, "delta": meter - before, "reason": reason})
	if meter >= pips:
		# the foe's very next move stays a normal one, so the child gets a turn
		# to see the wind-up and guard before the charged attack lands
		f["windup"] = true
		f["windupFresh"] = true
		ev.append({"type": "windup", "target": "foe"})


## What the HUD draws: pips lit, meter size, and whether the foe is winding up.
static func meter_of(s: Dictionary) -> Dictionary:
	return {"meter": TFUtil.jor(s.foe.get("meter"), 0), "max": pips_for(s), "windup": _t(s.foe.get("windup"))}


static func _armor_on(s: Dictionary) -> bool:
	return _t(s.get("strike")) and s.get("pathway") is String and RULES.strike.armorOn.has(s.pathway)


## The buttons a strike fight shows. Early: Attack, Guard, Special. Growing and Older add Jab.
static func strike_slots(s: Variant) -> Array:
	if s is Dictionary and _is(s.get("pathway"), "early"):
		return ["power", "guard", "special"]
	return ["power", "quick", "guard", "special"]


## What the next first-try attack would multiply by (the HUD's combo badge).
static func combo_of(s: Variant) -> Dictionary:
	var c: Array = RULES.strike.combo
	var n = TFUtil.jor(s.hero.get("combo") if s is Dictionary else null, 0)
	return {"streak": n, "next": c[int(min(n + 1, c.size())) - 1]}


## Combo and brace for one hero hit in a strike fight: {k, extra}; updates s.hero.combo.
static func _strike_mods(s: Dictionary, slot: String, quality: String) -> Dictionary:
	if not _t(s.get("strike")):
		return {"k": 1, "extra": {}}
	var R: Dictionary = RULES.strike
	var k = 1
	var extra := {}
	if slot == "power" or slot == "special":
		if quality == "indep":
			var streak = TFUtil.jor(s.hero.get("combo"), 0) + 1
			s.hero["combo"] = streak
			k *= R.combo[int(min(streak, R.combo.size())) - 1]
			if streak > 1:
				extra["combo"] = streak
		elif quality == "hint" or quality == "support":
			s.hero["combo"] = 0
	if _t(s.foe.get("braced")):
		if slot == "special":
			k *= R.shatter
			extra["shatter"] = true
		else:
			k *= R.armor
			extra["armored"] = true
	return {"k": k, "extra": extra}


static func _set_guard(s: Dictionary, type: Variant, ev: Array, from: Variant, move: Dictionary = {}) -> void:
	s.hero["guard"] = type
	s.hero["shield"] = true
	s.hero["guardFactor"] = move.get("guardFactor")
	s.hero["reflect"] = move.get("reflect")
	var e := {"type": "shield", "on": true, "guard": type}
	if from != null:
		e["from"] = from
	ev.append(e)


## The hero's move. quality: 'indep' | 'hint' | 'support' | 'cheer' | 'none' (null = 'none').
## Returns {state, events}, or {"error": ...} for an illegal action or bad quality.
static func hero_act(s0: Dictionary, action: Variant, quality: Variant, chars: Dictionary) -> Dictionary:
	var slot = slot_of(action)
	if not can_act(s0, slot):
		return {"error": "illegal action: %s" % ("undefined" if action == null else str(action))}
	if quality == null:
		quality = "none"
	if not (quality is String) or not QUALITIES.has(quality):
		return {"error": "bad quality"}
	var s: Dictionary = s0.duplicate(true)
	var ev: Array = []
	var hc: Dictionary = chars[s.heroId]
	var move = move_for(hc, slot)
	if move == null:
		move = {"slot": slot, "id": slot, "name": slot}
	s.stats["turns"] = s.stats.turns + 1
	if quality != "none":
		s.stats[quality] = TFUtil.jor(s.stats.get(quality), 0) + 1
	var bonus = TFUtil.jor(hc.get("attackBonus"), 0)
	# gear styles are written per answer quality; a cheer tap uses the second-try column
	var gq: String = "hint" if quality == "cheer" else quality

	var act := {"type": "action", "who": "hero", "action": slot, "quality": quality}
	if move.has("id"):
		act["move"] = move.id
	ev.append(act)

	if slot == "quick":
		# the foe reads a repeated quick: 2nd in a row does 4/5, 3rd and on about 2/3
		var streak = (TFUtil.jor(s.hero.get("quickStreak"), 1) + 1) if _is(s.hero.get("lastSlot"), "quick") else 1
		s.hero["quickStreak"] = streak
		var read = RULES.quickRead[int(min(streak, RULES.quickRead.size())) - 1]
		var sm := _strike_mods(s, slot, quality)
		var extra := {"kind": "quick", "quality": quality, "read": read < 1, "streak": streak}
		extra.merge(sm.extra, true)
		_damage(s, "foe", (TFUtil.nn(move.get("quickDmg"), RULES.quick) + bonus) * read * sm.k, ev, extra)
		if not _t(s.result):
			_gain_energy(s, TFUtil.nn(move.get("energyGain"), RULES.energy.quick), ev, "hit")
	elif slot == "power":
		var sm := _strike_mods(s, slot, quality)
		var delta = TFUtil.jor(TFUtil.dict_or_empty(TFUtil.jor(move.get("powerDelta"), {})).get(gq), 0)
		var extra := {"kind": "power", "quality": quality}
		extra.merge(sm.extra, true)
		_damage(s, "foe", max(1, (hit_for("power", quality) + delta + bonus) * sm.k), ev, extra)
		var heal = TFUtil.jor(TFUtil.dict_or_empty(TFUtil.jor(move.get("healOn"), {})).get(gq), 0)
		if _t(heal) and not _t(s.result) and s.hero.hp < s.hero.maxHp:
			var before = s.hero.hp
			s.hero["hp"] = min(s.hero.maxHp, s.hero.hp + heal)
			ev.append({"type": "heal", "target": "hero", "amount": s.hero.hp - before, "hp": s.hero.hp, "maxHp": s.hero.maxHp})
		if not _t(s.result):
			var bonus_e = RULES.energy.powerIndepBonus if quality == "indep" else 0
			_gain_energy(s, RULES.energy.power + bonus_e, ev, "bonus" if _t(bonus_e) else "hit")
	elif slot == "guard":
		_set_guard(s, TFUtil.jor(move.get("guard"), "block"), ev, null, move)
		_gain_energy(s, RULES.energy.guard, ev, "defend")
	elif slot == "special":
		var cost = TFUtil.jor(s.hero.get("specialCost"), RULES.maxEnergy)
		s.hero["energy"] = max(0, s.hero.energy - cost)
		ev.append({"type": "energy", "gained": -cost, "energy": s.hero.energy, "reason": "spent"})
		var sp: Dictionary = move
		var sm := _strike_mods(s, slot, quality)
		var dmg = hit_for("special", quality) * TFUtil.jor(sp.get("power"), 1) * sm.k
		var extra := {"kind": "special", "quality": quality, "big": true, "hits": TFUtil.jor(sp.get("hits"), 1)}
		extra.merge(sm.extra, true)
		_damage(s, "foe", dmg, ev, extra)
		var shatter: bool = _t(sm.extra.get("shatter"))
		if shatter:
			# the brace breaks: the foe is stunned and its charged slam never comes
			s.foe["braced"] = false
			if not _t(s.result):
				var was_charged = s.foe.charged
				s.foe["charged"] = false
				s.foe["dizzy"] = true
				ev.append({"type": "shatter", "target": "foe", "cancelledCharge": was_charged})
		if not _t(s.result):
			var effect = sp.get("effect")
			if _is(effect, "dizzy") and shatter:
				pass # already stunned by the shatter
			elif _is(effect, "dizzy"):
				var was_charged = s.foe.charged
				s.foe["dizzy"] = true
				s.foe["charged"] = false
				ev.append({"type": "dizzy", "target": "foe", "cancelledCharge": was_charged})
			elif _is(effect, "shield"):
				_set_guard(s, "block", ev, "special")
			elif _is(effect, "heal"):
				var before = s.hero.hp
				s.hero["hp"] = min(s.hero.maxHp, s.hero.hp + RULES.heal)
				ev.append({"type": "heal", "target": "hero", "amount": s.hero.hp - before, "hp": s.hero.hp, "maxHp": s.hero.maxHp})

	if not _t(s.result) and _t(s.get("little")) and s.stats.turns >= LITTLE.turns:
		_tire(s, ev)
	if not _t(s.result) and quality != "none":
		_charge_meter(s, quality, ev)
	s.hero["lastSlot"] = slot
	if not _t(s.result):
		s["turn"] = "foe"
	return {"state": s, "events": ev}


## A little-kid fight's last turn: the foe gets tired. A win if it's nearly beaten, otherwise
## a kind "let's try again" (result "lose", but nobody is knocked out).
static func _tire(s: Dictionary, ev: Array) -> void:
	var win: bool = float(s.foe.hp) <= float(s.foe.maxHp) * LITTLE.tiredWin
	s["result"] = "win" if win else "lose"
	s["tired"] = true
	ev.append({"type": "tired", "target": "foe", "result": s.result})


## Once per battle: the first time the hero is left at or under RULES.secondWind.at of
## their health (and still standing): +1 energy and one pip off the foe's meter.
static func _second_wind(s: Dictionary, ev: Array) -> void:
	var sw: Dictionary = RULES.secondWind
	var h: Dictionary = s.hero
	if _t(s.get("result")) or _t(h.get("secondWind")) or h.hp <= 0 or h.hp > h.maxHp * sw.at:
		return
	h["secondWind"] = true
	ev.append({"type": "secondwind", "target": "hero", "hp": h.hp, "maxHp": h.maxHp})
	_gain_energy(s, sw.energy, ev, "secondwind")
	if not _t(s.foe.get("windup")) and TFUtil.jor(s.foe.get("meter"), 0) > 0:
		s.foe["meter"] = max(0, s.foe.meter - sw.drain)
		ev.append({"type": "meter", "target": "foe", "meter": s.foe.meter, "max": pips_for(s), "delta": -sw.drain, "reason": "secondwind"})


static func _pattern_at(pattern: Array, step: Variant) -> Variant:
	if pattern.is_empty():
		return null
	var i := int(step) % pattern.size()
	return pattern[i] if i >= 0 else null


## The foe's next move, so the UI can telegraph it:
## 'quick' | 'power' | 'charge' | 'slam' (its special, after a charge) | 'dizzy'.
static func foe_intent(s: Dictionary, chars: Dictionary) -> Variant:
	if _t(s.foe.get("dizzy")):
		return "dizzy"
	if _t(s.foe.get("charged")):
		return "slam"
	var pattern = TFUtil.jor(chars[s.foeId].get("foePattern"), DEFAULT_PATTERN)
	var move = _pattern_at(pattern, s.foe.step)
	if _is(move, "attack"):
		move = "quick"
	# A slam in the pattern without a charge first becomes a power move.
	return "power" if _is(move, "slam") else move


## The foe's move. Returns {state, events}, or {"error": "not foe turn"}.
static func foe_act(s0: Variant, chars: Dictionary) -> Dictionary:
	if not (s0 is Dictionary) or _t(s0.get("result")) or not _is(s0.get("turn"), "foe"):
		return {"error": "not foe turn"}
	var s: Dictionary = s0.duplicate(true)
	var ev: Array = []
	var fc: Dictionary = chars[s.foeId]
	var intent = foe_intent(s, chars)
	var st := stakes_for(s)
	var power = TFUtil.jor(fc.get("foePower"), 1) * st.foePower * (TFFirstSession.GUIDED.foePower if _t(s.get("guided")) else 1)
	if s.foe.has("pack"):
		power *= 1.0 - PACK_POWER * (1.0 - float(_pack_alive(s)) / float(s.foe.pack))

	if _is(intent, "dizzy"):
		s.foe["dizzy"] = false
		ev.append({"type": "action", "who": "foe", "action": "dizzy"})
	elif _is(intent, "charge"):
		s.foe["charged"] = true
		s.foe["step"] = s.foe.step + 1
		var e := {"type": "action", "who": "foe", "action": "charge"}
		var sp = move_for(fc, "special")
		if sp != null and sp.has("id"):
			e["move"] = sp.id
		ev.append(e)
		if _armor_on(s):
			s.foe["braced"] = true
			ev.append({"type": "brace", "target": "foe", "on": true})
	else:
		var slam := _is(intent, "slam")
		if slam:
			s.foe["charged"] = false
		if slam and _t(s.foe.get("braced")):
			s.foe["braced"] = false
			ev.append({"type": "brace", "target": "foe", "on": false})
		s.foe["step"] = s.foe.step + 1
		# skip the pattern's own 'slam' slot after a charge so the cycle stays readable
		var pattern = TFUtil.jor(fc.get("foePattern"), [])
		if slam and _is(_pattern_at(pattern, s.foe.step), "slam"):
			s.foe["step"] = s.foe.step + 1
		var slot = "special" if slam else intent
		var move = move_for(fc, slot)
		# a full charge meter (filled before the hero's last turn) makes this attack
		# a charged one, then empties
		var charged: bool = _t(s.foe.get("windup")) and not _t(s.foe.get("windupFresh"))
		var act := {"type": "action", "who": "foe"}
		var act_name = "slam" if slam else intent
		if act_name != null:
			act["action"] = act_name
		if move != null and move.has("id"):
			act["move"] = move.id
		act["charged"] = charged
		ev.append(act)
		var plain = RULES.foe.slam if slam else TFUtil.jor(RULES.foe.get(intent) if intent is String else null, RULES.foe.quick)
		var base = (max(plain, st.chargedHit) * (RULES.boss.chargedPower if _t(s.get("boss")) else 1) if charged else plain) * power
		var guard = TFUtil.jor(s.hero.get("guard"), "block" if _t(s.hero.get("shield")) else null)
		var kind = "slam" if slam else intent
		var big: bool = slam or charged
		if _is(guard, "dodge"):
			ev.append({"type": "dodge", "target": "hero", "perfect": big})
			_damage(s, "hero", 0, ev, _with_kind(kind, {"blocked": true, "dodged": true, "perfect": big, "big": big, "charged": charged}))
		else:
			var blocked := _t(guard)
			var amount = max(1, TFUtil.jround(base * TFUtil.nn(s.hero.get("guardFactor"), RULES.guardFactor))) if blocked else base
			_damage(s, "hero", amount, ev, _with_kind(kind, {"blocked": blocked, "perfect": blocked and big, "big": big, "guard": guard, "charged": charged}))
			if _is(guard, "reflect") and not _t(s.result):
				_damage(s, "foe", TFUtil.nn(s.hero.get("reflect"), RULES.reflect), ev, {"kind": "reflect"})
		if _t(guard) and big and not _t(s.result):
			_gain_energy(s, RULES.energy.perfect, ev, "perfect")
		if charged:
			s.foe["windup"] = false
			s.foe["meter"] = 0
			ev.append({"type": "meter", "target": "foe", "meter": 0, "max": pips_for(s), "delta": 0, "reason": "release"})
		_second_wind(s, ev)

	s.foe["windupFresh"] = false
	if _t(s.hero.get("guard")) or _t(s.hero.get("shield")):
		s.hero["guard"] = null
		s.hero["shield"] = false
		s.hero["guardFactor"] = null
		s.hero["reflect"] = null
		ev.append({"type": "shield", "on": false})
	if not _t(s.result):
		s["turn"] = "hero"
		s["round"] = s.round + 1
	return {"state": s, "events": ev}


static func _with_kind(kind: Variant, d: Dictionary) -> Dictionary:
	var out := {}
	if kind != null:
		out["kind"] = kind
	out.merge(d, true)
	return out


static func stars_for(s: Dictionary) -> int:
	if not _is(s.get("result"), "win"):
		return 0
	var pct := float(s.hero.hp) / float(s.hero.maxHp)
	return 3 if pct > 0.6 else (2 if pct > 0.3 else 1)


static func is_valid_battle(s: Variant, chars: Dictionary) -> bool:
	if not (s is Dictionary) or not TFUtil.is_num(s.get("v")) or s.v != BATTLE_VERSION:
		return false
	if not _t(chars.get(s.get("heroId"))) or not _t(chars.get(s.get("foeId"))):
		return false
	var h = s.get("hero")
	var f = s.get("foe")
	if not (h is Dictionary) or not (f is Dictionary):
		return false
	if not TFUtil.is_finite_num(h.get("hp")) or not TFUtil.is_finite_num(f.get("hp")):
		return false
	if h.hp < 0 or f.hp < 0:
		return false
	var e = h.get("energy")
	if not TFUtil.is_num(e) or e < 0 or e > RULES.maxEnergy:
		return false
	return _is(s.get("turn"), "hero") or _is(s.get("turn"), "foe")
