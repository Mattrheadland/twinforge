class_name TFElo
extends RefCounted
## Port of src/logic/elo.js. Per-strand skill scores (Elo-style). A strand is one
## question kind; its rating is on the level scale (1-10).
##   P = g + (1 - g) * sigmoid(k * (rating - level)),   g = 1 / choices
## After each answer the rating moves by U(n) * (score - P), U(n) = a / (1 + b n).

const ELO := {
	"k": 1.7,
	"a": 1.0, "b": 0.05,
	"seedAbove": 0.5,
	"target": {"early": 0.85, "growing": 0.8, "older": 0.75},
	"low": 0.5,
	"spread": 0.12,
	"floor": 0.15,
	"min": 0, "max": 9,
}
## Levels 9-10 came after the JS (Dec 1): a rating may sit one level above the question it
## was asked at, up to RATING_TOP. For levels 1-8 the ceiling is still ELO.max, as in the JS.
const RATING_TOP := 11.0

const SCORE := {"indep": 1.0, "hint": 0.5, "support": 0.0}


static func choices_at(level: Variant) -> int:
	return 4 if level >= 6 else 3


static func _sigmoid(x: float) -> float:
	return 1.0 / (1.0 + exp(-x))


static func _clamp_r(r: float, hi: float = RATING_TOP) -> float:
	return maxf(ELO.min, minf(hi, r))


static func predict(rating: float, level: float, choices: Variant = null) -> float:
	var c: float = choices_at(level) if choices == null else float(choices)
	var g := 1.0 / maxf(2.0, c)
	return g + (1.0 - g) * _sigmoid(ELO.k * (rating - level))


static func seed_for(level: float) -> float:
	return level + ELO.seedAbove


static func rating_of(elo: Variant, kind: String, level: float) -> float:
	if elo is Dictionary and TFQRng.truthy(elo.get(kind)):
		return float(elo[kind].r)
	return seed_for(level)


## Mutates and returns elo. level: the level the question was asked at.
static func update_elo(elo: Dictionary, kind: Variant, level: Variant, quality: Variant, choices: Variant = null) -> Dictionary:
	if not SCORE.has(quality) or not TFQRng.truthy(kind):
		return elo
	var s: float = SCORE[quality]
	var ch: Variant = choices_at(level) if choices == null else choices
	var cur: Dictionary = elo[kind] if TFQRng.truthy(elo.get(kind)) else {"r": seed_for(level), "n": 0}
	var step: float = ELO.a / (1.0 + ELO.b * float(cur.n))
	var p := predict(float(cur.r), float(level), ch)
	var hi := minf(RATING_TOP, maxf(ELO.max, float(level) + 1.0))
	elo[kind] = {"r": TFQRng.jround(_clamp_r(float(cur.r) + step * (s - p), hi) * 1000.0) / 1000.0, "n": int(cur.n) + 1}
	return elo


## Weighted pick among kinds: nearest the target success rate is likeliest.
static func choose_kind(elo: Variant, kinds: Array, level: Variant, pathway: Variant, rng) -> Variant:
	if kinds.is_empty():
		return null
	var target: float = ELO.target.get(pathway, ELO.target.early)
	var w: Array = []
	var total := 0.0
	for k in kinds:
		var d: float = (predict(rating_of(elo, k, level), level) - target) / ELO.spread
		var v: float = ELO.floor + exp(-d * d)
		w.append(v)
		total += v
	var x := TFQRng.rnext(rng) * total
	for i in kinds.size():
		x -= w[i]
		if x <= 0:
			return kinds[i]
	return kinds[kinds.size() - 1]


## The level to ask this strand at: one easier when it's predicted under ELO.low and the
## kind exists one level down (has_kind_at.call(level) says whether it does).
static func level_for(elo: Variant, kind: Variant, level: int, has_kind_at: Callable) -> int:
	if not (elo is Dictionary) or not TFQRng.truthy(elo.get(kind)) or level <= 1:
		return level
	if predict(float(elo[kind].r), level) >= ELO.low:
		return level
	return level - 1 if has_kind_at.call(level - 1) else level


static func normalize_elo(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	for k in raw:
		var v = raw[k]
		if v is Dictionary and _finite(v.get("r")) and _finite(v.get("n")):
			out[k] = {"r": _clamp_r(float(v.r)), "n": maxi(0, TFQRng.to_i32(v.n))}
	return out


static func _finite(v: Variant) -> bool:
	return TFQRng.is_num(v) and not is_nan(float(v)) and not is_inf(float(v))
