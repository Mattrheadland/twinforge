class_name TFStrike
extends RefCounted
## Port of the pure parts of src/data/strike-moves.js: the named standard attacks of the
## answer-is-the-attack fight. Data comes from res://data/strike_moves.json ("raw").

const STRIKE_PATH := "res://data/strike_moves.json"

static var _raw: Dictionary = {}
static var _re: RegEx


static func strike_moves() -> Dictionary:
	if _raw.is_empty():
		var f := FileAccess.open(STRIKE_PATH, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary and d.get("raw") is Dictionary:
				_raw = d.raw
	return _raw


## A toy's three named standard attacks, first one being its own power move.
static func strike_set(def: Variant) -> Array:
	if not (def is Dictionary):
		return []
	if _re == null:
		_re = RegEx.create_from_string("[^a-z]+")
	var own = TFBattle.move_for(def, "power")
	var s = strike_moves().get(def.get("id"))
	var out := []
	if own != null:
		var first: Dictionary = own.duplicate(true)
		if s is Dictionary and s.get("first") is Dictionary:
			first.merge(s.first.duplicate(true), true)
		out.append(first)
	if s is Dictionary and s.get("more") is Array:
		for m in s.more:
			var e := {"id": "%s-%s" % [str(def.get("id")), _re.sub(String(m.name).to_lower(), "-", true)]}
			e.merge(m.duplicate(true), true)
			out.append(e)
	return out


## Which of the three the hero's Attack fires, from its first-try streak.
##   upcoming (landed = false): streak = first-try answers in a row so far
##   landed: streak already counts this one; 0 = a second try
static func strike_step(streak: Variant, landed: bool = false) -> int:
	var n: float
	if landed:
		n = (TFUtil.to_num(streak) - 1.0) if TFUtil.is_num(streak) and streak > 0 else 0.0
	else:
		n = TFUtil.to_num(TFUtil.jor(streak, 0))
	return int(minf(maxf(n, 0.0), 2.0))
