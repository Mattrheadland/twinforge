class_name TFGear
extends RefCounted
## Port of src/logic/gear.js (v6 Phase 4): per-toy experience, evolutions, armor and
## move loadouts. Static functions only.
## Toy XP curve. Total XP to reach toy level n: toyXpForLevel(n) = 30(n-1) + 6(n-1)^2.
## Armor and move styles never change WHICH four slots a toy has; they change the numbers
## inside a slot and keep the toy's own animation.
## Evolution: the live game keeps a toy's stage on its record as "forge", set by the one
## Forge-Up track (board_core/progress.gd, wins from every mode), and EVOLUTIONS gives each
## stage its look; the names a kid sees come from that track (Spark, Gold, Crown). A record
## without "forge" (the JS port's fixtures, the gear screen's demo view) evolves by toy level.

const TOY_MAX_LEVEL := 100

const EVOLUTIONS := [
	{"tier": 0, "level": 1, "name": "Base", "look": {"scale": 1, "halo": 0, "sparkle": 0}},
	{"tier": 1, "level": 15, "name": "Evolution I", "look": {"scale": 1.04, "halo": 0.55, "sparkle": 1}},
	{"tier": 2, "level": 35, "name": "Evolution II", "look": {"scale": 1.08, "halo": 0.8, "sparkle": 2}},
	{"tier": 3, "level": 65, "name": "Ultimate", "look": {"scale": 1.12, "halo": 1, "sparkle": 3}},
]

const ARMORS := {
	"classic": {"id": "classic", "name": "Classic", "level": 1, "icon": "heart", "color": null, "hp": 1, "attack": 0, "energy": 0,
		"says": "Just like the box"},
	"tough": {"id": "tough", "name": "Tough", "level": 8, "icon": "armor", "color": "#A9B4C8", "hp": 1.15, "attack": -1, "energy": 0,
		"says": "More health, softer hits"},
	"swift": {"id": "swift", "name": "Speedy", "level": 15, "icon": "gust", "color": "#4EA8DE", "hp": 0.9, "attack": 0, "energy": 1,
		"says": "Starts with energy, less health"},
	"mighty": {"id": "mighty", "name": "Mighty", "level": 35, "icon": "fist", "color": "#E8502E", "hp": 0.8, "attack": 1, "energy": 0,
		"says": "Hits harder, less health"},
	"legend": {"id": "legend", "name": "Legend", "level": 65, "icon": "star", "color": "#FFC914", "hp": 1.1, "attack": 0, "energy": 1,
		"says": "The ultimate armor"},
}
const ARMOR_ORDER := ["classic", "tough", "swift", "mighty", "legend"]

const STYLES := {
	"quick": {
		"signature": {"id": "signature", "level": 1, "tag": null, "says": "Steady hit"},
		"zippy": {"id": "zippy", "level": 5, "tag": "ZIPPY", "says": "Smaller hit, fills energy twice as fast", "quickDmg": 8, "energyGain": 2},
	},
	"power": {
		"signature": {"id": "signature", "level": 1, "tag": null, "says": "Big hit"},
		"heavy": {"id": "heavy", "level": 10, "tag": "HEAVY", "says": "Huge hit when you get it right first time", "powerDelta": {"indep": 6, "hint": -3, "support": -5, "none": 0}},
		"healing": {"id": "healing", "level": 25, "tag": "HEAL", "says": "Smaller hit that heals you", "powerDelta": {"indep": -5, "hint": -5, "support": -5, "none": -5}, "healOn": {"indep": 9, "hint": 5, "support": 0, "none": 4}},
	},
	"guard": {
		"signature": {"id": "signature", "level": 1, "tag": null, "says": "Your own guard"},
		"counter": {"id": "counter", "level": 20, "tag": "COUNTER", "says": "Blocks less but always hits back", "guard": "reflect", "guardFactor": 0.35, "reflect": 9},
	},
	"special": {
		"signature": {"id": "signature", "level": 1, "tag": null, "says": "Your own special"},
		"quickSpecial": {"id": "quickSpecial", "level": 30, "tag": "FAST", "says": "Ready sooner, smaller blast", "energyCost": 2, "specialPower": 0.68},
		"superSpecial": {"id": "superSpecial", "level": 35, "tag": "SUPER", "says": "Evolved blast: bigger, but no extra trick", "specialPower": 1.22, "extraHits": 1, "dropEffect": true},
	},
}
const SLOT_ORDER := ["quick", "power", "guard", "special"]
const STYLE_FIELDS := ["quickDmg", "energyGain", "powerDelta", "healOn", "guardFactor", "reflect", "energyCost"]


static func _finite_or_zero(v: Variant) -> float:
	var x := TFUtil.to_num(v)
	return x if not (is_nan(x) or is_inf(x)) else 0.0


static func toy_xp_for_level(n: Variant) -> int:
	var f := TFUtil.to_num(n)
	if is_nan(f):
		f = 1.0
	var k := int(clampf(floorf(f), 1.0, float(TOY_MAX_LEVEL))) - 1
	return 30 * k + 6 * k * k


static func toy_level_for_xp(xp: Variant) -> int:
	var x := maxf(0.0, _finite_or_zero(xp))
	var n := 1 + int(floorf((-30.0 + sqrt(900.0 + 24.0 * x)) / 12.0))
	n = clampi(n, 1, TOY_MAX_LEVEL)
	while n < TOY_MAX_LEVEL and toy_xp_for_level(n + 1) <= x:
		n += 1
	while n > 1 and toy_xp_for_level(n) > x:
		n -= 1
	return n


static func toy_progress(xp: Variant) -> Dictionary:
	var x := int(floorf(maxf(0.0, _finite_or_zero(xp))))
	var level := toy_level_for_xp(x)
	if level >= TOY_MAX_LEVEL:
		var needed := toy_xp_for_level(TOY_MAX_LEVEL) - toy_xp_for_level(TOY_MAX_LEVEL - 1)
		return {"level": level, "into": needed, "needed": needed, "max": true}
	var base := toy_xp_for_level(level)
	return {"level": level, "into": x - base, "needed": toy_xp_for_level(level + 1) - base, "max": false}


static func evolution_for(level: Variant) -> Dictionary:
	var e: Dictionary = EVOLUTIONS[0]
	for x in EVOLUTIONS:
		if level >= x.level:
			e = x
	return e.duplicate(true)


## The evolution stage a toy record has reached (see the note at the top).
static func stage_of(rec: Variant) -> int:
	var r: Dictionary = rec if rec is Dictionary else {}
	if _by_forge(r):
		return clampi(int(r.forge), 0, EVOLUTIONS.size() - 1)
	return int(evolution_for(level_of(r)).tier)


static func _by_forge(rec: Dictionary) -> bool:
	return TFUtil.is_num(rec.get("forge"))


## A child can show any form already unlocked.
static func forms_unlocked(level: Variant) -> Array:
	var out := []
	for e in EVOLUTIONS:
		if level >= e.level:
			out.append(e.tier)
	return out


static func default_kit() -> Dictionary:
	return {"armor": "classic", "moves": {"quick": "signature", "power": "signature", "guard": "signature", "special": "signature"}, "form": null}


## What a toy record ({xp, level, ...}) has unlocked.
static func unlocks(rec: Variant) -> Dictionary:
	var level := level_of(rec)
	var armors := []
	for id in ARMOR_ORDER:
		if ARMORS[id].level <= level:
			armors.append(id)
	var styles := {}
	for slot in SLOT_ORDER:
		var ids := []
		for id in STYLES[slot]:
			if STYLES[slot][id].level <= level:
				ids.append(id)
		styles[slot] = ids
	var stage := stage_of(rec)
	return {"level": level, "evolution": (EVOLUTIONS[stage] as Dictionary).duplicate(true), "forms": range(stage + 1), "armors": armors, "styles": styles}


## Anything that could be picked beyond the box defaults?
static func has_choices(rec: Variant) -> bool:
	var u := unlocks(rec)
	if u.armors.size() > 1 or u.forms.size() > 1:
		return true
	for s in SLOT_ORDER:
		if u.styles[s].size() > 1:
			return true
	return false


static func _num_or(v: Variant, d: float) -> float:
	var x := TFUtil.to_num(v)
	return x if TFUtil.truthy(x) else d


static func level_of(rec: Variant) -> int:
	var r: Dictionary = rec if rec is Dictionary else {}
	var lv := floorf(_num_or(r.get("level"), 1.0))
	return int(clampf(maxf(lv, float(toy_level_for_xp(r.get("xp")))), 1.0, float(TOY_MAX_LEVEL)))


static func _has_str(arr: Array, v: Variant) -> bool:
	return (v is String or v is StringName) and arr.has(String(v))


## A stored or hand-built kit, made safe: unknown or still-locked choices fall back to the default.
static func normalize_kit(kit: Variant, rec: Variant) -> Dictionary:
	var u := unlocks(rec)
	var k: Dictionary = kit if kit is Dictionary else {}
	var out := default_kit()
	if _has_str(u.armors, k.get("armor")):
		out["armor"] = k.armor
	var mv: Dictionary = k.get("moves") if k.get("moves") is Dictionary else {}
	for slot in SLOT_ORDER:
		if _has_str(u.styles[slot], mv.get(slot)):
			out.moves[slot] = mv[slot]
	var form = int(k.form) if TFUtil.is_integer_num(k.get("form")) else null
	out["form"] = form if form != null and u.forms.has(form) else null # null = newest unlocked form
	return out


## The character as it fights with this kit: same id, same art, adjusted numbers and moves.
## `kit` must already be normalized. Adds def.kit (for the HUD) and def.evolution (for the renderer).
static func kit_def(def: Dictionary, kit: Variant, rec: Variant) -> Dictionary:
	var k: Dictionary = kit if kit is Dictionary else default_kit()
	var a: Dictionary = ARMORS.get(k.get("armor"), ARMORS.classic) if k.get("armor") is String else ARMORS.classic
	var level := level_of(rec)
	var evo: Dictionary
	var form = k.get("form")
	if form != null and TFUtil.is_integer_num(form) and int(form) >= 0 and int(form) < EVOLUTIONS.size():
		evo = EVOLUTIONS[int(form)]
	else:
		evo = EVOLUTIONS[stage_of(rec)]
	var kmoves: Dictionary = TFUtil.dict_or_empty(k.get("moves"))
	var moves := []
	for m in def.get("moves", []):
		var slot_styles = STYLES.get(m.get("slot")) if m.get("slot") is String else null
		var st_id = kmoves.get(m.get("slot"))
		var st = slot_styles.get(st_id) if slot_styles != null and st_id is String else null
		if st == null or st.id == "signature":
			moves.append(m.duplicate(true))
			continue
		var out: Dictionary = m.duplicate(true)
		out["style"] = st.id
		out["tag"] = st.tag
		for f in STYLE_FIELDS:
			if st.get(f) != null:
				out[f] = TFUtil.clone(st[f])
		if st.get("guard") != null:
			out["guard"] = st.guard
		if TFUtil.truthy(st.get("specialPower")):
			out["power"] = TFUtil.jor(m.get("power"), 1) * st.specialPower
		if TFUtil.truthy(st.get("extraHits")):
			out["hits"] = TFUtil.jor(m.get("hits"), 1) + st.extraHits
		if TFUtil.truthy(st.get("dropEffect")):
			out.erase("effect")
		moves.append(out)
	var res: Dictionary = def.duplicate(true)
	res["maxHp"] = max(1, TFUtil.jround(def.maxHp * a.hp))
	res["attackBonus"] = TFUtil.jor(def.get("attackBonus"), 0) + a.attack
	res["startEnergy"] = a.energy
	res["moves"] = moves
	res["kit"] = {"armor": a.id, "armorColor": a.color, "moves": kmoves.duplicate(true), "level": level}
	res["evolution"] = {"tier": evo.tier, "name": evo.name, "look": evo.look.duplicate(true)}
	return res


## The chars map a battle uses: the hero replaced by its kitted version. Everyone else is untouched.
static func kit_chars(chars: Dictionary, hero_id: Variant, kit: Variant, rec: Variant) -> Dictionary:
	if not TFUtil.truthy(chars.get(hero_id)):
		return chars
	var out := chars.duplicate()
	out[hero_id] = kit_def(chars[hero_id], normalize_kit(kit, rec), rec)
	return out


## Add XP to one toy inside a save's `toys` map.
## Returns {toys, gained, from, to, evolved, unlocked}.
static func award_toy_xp(toys: Variant, toy_id: Variant, amount: Variant) -> Dictionary:
	var all: Dictionary = toys if toys is Dictionary else {}
	var rec: Dictionary = all[toy_id] if all.get(toy_id) is Dictionary else {}
	var xp0 := int(maxf(0.0, floorf(_num_or(rec.get("xp"), 0.0))))
	var from := level_of(rec)
	var add := int(maxf(0.0, floorf(_finite_or_zero(amount))))
	var xp := xp0 + add
	var to := maxi(from, toy_level_for_xp(xp))
	# a toy on the Forge-Up track evolves by wins, never by XP
	var by_level := not _by_forge(rec)
	var e0 := evolution_for(from)
	var e1 := evolution_for(to)
	var unlocked := []
	if to > from:
		for id in ARMOR_ORDER:
			if ARMORS[id].level > from and ARMORS[id].level <= to:
				unlocked.append({"kind": "armor", "id": id, "name": ARMORS[id].name})
		for slot in SLOT_ORDER:
			for sid in STYLES[slot]:
				var st: Dictionary = STYLES[slot][sid]
				if st.level > from and st.level <= to:
					unlocked.append({"kind": "move", "slot": slot, "id": st.id, "name": st.tag})
	var new_rec := rec.duplicate(true)
	new_rec["xp"] = xp
	new_rec["level"] = to
	var new_toys := all.duplicate()
	new_toys[toy_id] = new_rec
	return {"toys": new_toys, "gained": add, "from": from, "to": to, "evolved": e1 if by_level and e1.tier > e0.tier else null, "unlocked": unlocked}


## What the next unlock is, for "level N unlocks ..." previews (null when none is left).
static func next_unlock(rec: Variant) -> Variant:
	var level := level_of(rec)
	var by_level := not (rec is Dictionary and _by_forge(rec))
	var items := []
	for e in EVOLUTIONS:
		if e.tier > 0 and by_level:
			items.append({"level": e.level, "kind": "evolution", "name": e.name})
	for id in ARMOR_ORDER:
		items.append({"level": ARMORS[id].level, "kind": "armor", "name": ARMORS[id].name})
	for slot in SLOT_ORDER:
		for sid in STYLES[slot]:
			var st: Dictionary = STYLES[slot][sid]
			items.append({"level": st.level, "kind": "move", "slot": slot, "name": st.tag})
	# JS filters then stable-sorts by level and takes the first: the earliest item of the lowest level
	var best = null
	for it in items:
		if it.level > level and (best == null or it.level < best.level):
			best = it
	return best
