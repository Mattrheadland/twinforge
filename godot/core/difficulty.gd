class_name TFDifficulty
extends RefCounted
## Port of src/logic/difficulty.js. Gentle adaptive difficulty, tracked separately for
## math and letters. Three first-try answers in a row ('indep') step up; needing the
## answer shown ('support') twice in four steps down. Pathway bands clamp the level
## that's played without rewriting the stored level.

const MIN_LEVEL := 1
const MAX_LEVEL := 8

const PATHWAY_BANDS := {
	"early": {"min": 1, "max": 4},  # Early learner, 3-5 (L1-L3)
	"growing": {"min": 3, "max": 6},  # Growing learner, 5-7 (L3-L4)
	"older": {"min": 5, "max": 8},  # Older learner, 8-10 (L3-L6)
}


static func default_skills() -> Dictionary:
	return {
		"math": {"level": 2, "auto": true, "streak": 0, "recent": []},
		"letters": {"level": 1, "auto": true, "streak": 0, "recent": []},
	}


static func band_for(pathway: Variant) -> Dictionary:
	return PATHWAY_BANDS.get(pathway, PATHWAY_BANDS.early)


## JS unary + for the values a save can hold (null -> 0, missing -> NaN).
static func _plus(v: Variant) -> float:
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			return float(v)
		TYPE_NIL:
			return 0.0
		TYPE_BOOL:
			return 1.0 if v else 0.0
		TYPE_STRING:
			var s := String(v).strip_edges()
			if s == "":
				return 0.0
			return s.to_float() if s.is_valid_float() else NAN
	return NAN


static func _clamp_to(lvl: Variant, lo: int, hi: int) -> int:
	var f := _plus(lvl)
	var v: float = floor(f) if not (is_nan(f) or is_inf(f)) else float(lo)
	return int(maxf(lo, minf(hi, v)))


## The level questions are asked at for this skill on this pathway.
static func play_level(skill: Variant, pathway: Variant) -> int:
	var b := band_for(pathway)
	var lvl: Variant = skill.get("level", NAN) if skill is Dictionary else NAN
	return _clamp_to(lvl, int(b.min), int(b.max))


## band: an optional pathway band { min, max }; without one the full 1-8 range applies.
## Returns a new Dictionary (the input is not changed), like the JS.
static func record_result(skill: Dictionary, quality: String, band: Variant = null) -> Dictionary:
	var has_band := band is Dictionary
	var lo: int = maxi(MIN_LEVEL, int(band.min)) if has_band else MIN_LEVEL
	var hi: int = mini(MAX_LEVEL, int(band.max)) if has_band else MAX_LEVEL
	var s := skill.duplicate()
	var recent: Array = (skill.get("recent", []) as Array).duplicate() if skill.get("recent") is Array else []
	recent.append(quality)
	s["recent"] = recent.slice(-6)
	if quality == "indep":
		s["streak"] = (int(s.get("streak", 0)) if TFQRng.truthy(s.get("streak")) else 0) + 1
	else:
		s["streak"] = 0
	if not TFQRng.truthy(s.get("auto")):
		return s

	var at = _clamp_to(s.get("level", NAN), lo, hi) if has_band else s.get("level")
	if s.streak >= 3 and at < hi:
		s["level"] = at + 1
		s["streak"] = 0
		s["recent"] = []
		s["changed"] = "up"
	else:
		var last_four: Array = (s.recent as Array).slice(-4)
		if last_four.count("support") >= 2 and at > lo:
			s["level"] = at - 1
			s["recent"] = []
			s["changed"] = "down"
		else:
			s.erase("changed")
	return s
