class_name TFProgression
extends RefCounted
## Port of src/logic/progression.js: player level (1-100) and experience.
## Total XP to reach level n: xpForLevel(n) = 40(n-1) + 10(n-1)^2.
## XP only comes from real play and is never taken away.

const MAX_LEVEL := 100

const XP := {
	"indep": 10, # right on the first try
	"hint": 5, # right on the second try
	"support": 2, # right with the answer shown
	"win": 25, # a battle won
	"star": 5, # per star earned in a won battle
	"space": 15, # a campaign board space cleared
}


static func xp_for_level(n: Variant) -> int:
	var f := TFUtil.to_num(n)
	if is_nan(f):
		f = 1.0
	var k := int(clampf(floorf(f), 1.0, float(MAX_LEVEL))) - 1
	return 40 * k + 10 * k * k


static func _finite_or_zero(v: Variant) -> float:
	var x := TFUtil.to_num(v)
	return x if not (is_nan(x) or is_inf(x)) else 0.0


static func level_for_xp(xp: Variant) -> int:
	var x := maxf(0.0, _finite_or_zero(xp))
	# invert 10k^2 + 40k - x = 0, then settle rounding at the edges
	var n := 1 + int(floorf((-40.0 + sqrt(1600.0 + 40.0 * x)) / 20.0))
	n = clampi(n, 1, MAX_LEVEL)
	while n < MAX_LEVEL and xp_for_level(n + 1) <= x:
		n += 1
	while n > 1 and xp_for_level(n) > x:
		n -= 1
	return n


## Where the bar sits: {level, into, needed, max}.
static func xp_progress(xp: Variant) -> Dictionary:
	var x := int(floorf(maxf(0.0, _finite_or_zero(xp))))
	var level := level_for_xp(x)
	if level >= MAX_LEVEL:
		var needed := xp_for_level(MAX_LEVEL) - xp_for_level(MAX_LEVEL - 1)
		return {"level": level, "into": needed, "needed": needed, "max": true}
	var base := xp_for_level(level)
	return {"level": level, "into": x - base, "needed": xp_for_level(level + 1) - base, "max": false}


## 'none' means no move input at all and earns nothing.
static func xp_for_answer(quality: Variant) -> int:
	return int(TFUtil.jor(XP.get(quality), 0)) if quality is String else 0


static func xp_for_win(stars: Variant = 0) -> int:
	return XP.win + XP.star * clampi(TFUtil.to_i32(stars), 0, 3)


## Add XP to a save's `player` ({xp, level}). Returns {player, gained, from, to}.
static func award_xp(player: Variant, amount: Variant) -> Dictionary:
	var p: Dictionary = player if player is Dictionary else {}
	var xp0 := int(maxf(0.0, floorf(_num_or(p.get("xp"), 0.0))))
	var from := clampi(int(floorf(_num_or(p.get("level"), 1.0))), 1, MAX_LEVEL)
	var add := int(maxf(0.0, floorf(_finite_or_zero(amount))))
	var xp := xp0 + add
	var to := maxi(from, level_for_xp(xp))
	var out := p.duplicate()
	out["xp"] = xp
	out["level"] = to
	return {"player": out, "gained": add, "from": from, "to": to}


## JS `+v || d`.
static func _num_or(v: Variant, d: float) -> float:
	var x := TFUtil.to_num(v)
	return x if TFUtil.truthy(x) else d
