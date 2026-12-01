class_name TFDifficulty
extends RefCounted
## Gentle adaptive difficulty, tracked separately for math and letters. Started as a port
## of src/logic/difficulty.js; on Dec 1 2026 (Matt) it moved on from the JS so a child who
## gets 60% right no longer climbs:
##   step up     4 of the last 5 answers right first try ('indep')
##   step down   under 60% right first try over the last 5 (2 or fewer of 5)
## After a step either way the window starts again, so every level gets at least 5 questions.
## Pathway bands clamp the level that's played without rewriting the stored level. A stored
## level below the band's floor means the skill hasn't moved on this band yet (a new player,
## or one moved up a pathway): it plays at the band's `start`.
## Old saves load as they are: `recent` keeps the same quality words, only the last 5 count.

const MIN_LEVEL := 1
const MAX_LEVEL := 10

const WINDOW := 5  # answers the decision looks at
const UP_AT := 4  # first-try answers in the window to step up
const DOWN_AT := 2  # this many first-try answers or fewer (under 60%) steps down

const PATHWAY_BANDS := {
	"early": {"min": 1, "max": 4},  # Early learner, 3-5 (L1-L3)
	"growing": {"min": 3, "max": 6},  # Growing learner, 5-7 (L3-L4)
	"older": {"min": 6, "max": 10, "start": 7},  # Older learner, 8-10: starts at grade 2, floor grade 1, top grade 4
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


## A stored level as played between lo and hi: a missing level, or one under lo, plays at start.
static func _level_in(lvl: Variant, lo: int, hi: int, start: int) -> int:
	var f := _plus(lvl)
	if is_nan(f) or is_inf(f) or floor(f) < lo:
		return start
	return int(minf(hi, floor(f)))


static func _band_level(lvl: Variant, band: Dictionary) -> int:
	return _level_in(lvl, int(band.min), int(band.max), int(band.get("start", band.min)))


## The level questions are asked at for this skill on this pathway.
static func play_level(skill: Variant, pathway: Variant) -> int:
	var lvl: Variant = skill.get("level", NAN) if skill is Dictionary else NAN
	return _band_level(lvl, band_for(pathway))


## band: an optional pathway band { min, max, start }; without one the full range applies.
## Returns a new Dictionary (the input is not changed).
static func record_result(skill: Dictionary, quality: String, band: Variant = null) -> Dictionary:
	var b: Dictionary = band if band is Dictionary else {"min": MIN_LEVEL, "max": MAX_LEVEL}
	var lo: int = maxi(MIN_LEVEL, int(b.min))
	var hi: int = mini(MAX_LEVEL, int(b.max))
	var s := skill.duplicate()
	var recent: Array = (skill.recent as Array).duplicate() if skill.get("recent") is Array else []
	recent.append(quality)
	recent = recent.slice(-WINDOW)
	s["recent"] = recent
	if quality == "indep":
		s["streak"] = (int(s.get("streak", 0)) if TFQRng.truthy(s.get("streak")) else 0) + 1
	else:
		s["streak"] = 0
	if not TFQRng.truthy(s.get("auto")):
		return s

	var at := _level_in(s.get("level", NAN), lo, hi, clampi(int(b.get("start", lo)), lo, hi))
	var firsts := recent.count("indep")
	var full := recent.size() >= WINDOW
	if full and firsts >= UP_AT and at < hi:
		s["level"] = at + 1
		s["streak"] = 0
		s["recent"] = []
		s["changed"] = "up"
	elif full and firsts <= DOWN_AT and at > lo:
		s["level"] = at - 1
		s["recent"] = []
		s["changed"] = "down"
	else:
		s.erase("changed")
	return s
