class_name TFModes
extends RefCounted
## Port of src/game/modes.js: game modes as plain data + pure functions.
##   tournament  beat every other toy on its home turf, then a GIANT boss
##   arcade      pick your toy, the opponent and the arena (or SURPRISE!), then fight
## Arenas come from res://data/arenas.json (exported from src/data/arenas.js).
## `rnd` is a Callable returning a float in [0, 1) (e.g. TFRng.new(seed).next).

const MODES := ["tournament", "arcade"]
const BOSS_HP := 1.35 # giant foes have this much more health
const BOSS_SCALE := 1.22
## The tournament's final boss: the first of these that isn't the hero.
const BOSSES := ["nightwing", "tree", "rockfish", "rex"]
## A tournament is 6 challengers and the giant.
const TOURNAMENT_STOPS := 7
## Each opponent fights on its home turf (src/data/arenas.js HOME; the new four come from arenas.json new_home).
const HOME_BASE := {
	"rex": "bedroom", "tree": "haunted-forest", "rockfish": "fishing-pier", "arthur": "castle",
	"witch": "bog-shack", "nightwing": "haunted-forest", "roo": "bedroom", "bass": "fishing-pier",
}
const ARENAS_PATH := "res://data/arenas.json"

static var _arena_data: Dictionary = {}


static func _data() -> Dictionary:
	if _arena_data.is_empty():
		var f := FileAccess.open(ARENAS_PATH, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_arena_data = d
	return _arena_data


## The arenas map (id -> def), in the JS order.
static func arenas() -> Dictionary:
	return TFUtil.dict_or_empty(_data().get("arenas"))


static func arena_ids() -> Array:
	return arenas().keys()


static func home() -> Dictionary:
	var h := HOME_BASE.duplicate()
	h.merge(TFUtil.dict_or_empty(_data().get("new_home")), true)
	return h


static func arena_for(foe_id: Variant) -> String:
	var hm := home()
	var a = hm.get(foe_id)
	return a if a is String and arenas().has(a) else "bedroom"


## Tournament order: easier toys first (less health and punch), toughest last.
static func _difficulty(def: Dictionary) -> float:
	return def.maxHp + TFUtil.jor(def.get("attackBonus"), 0) * 6


static func _pick(list: Array, rnd: Callable) -> Variant:
	var i := int(floorf(float(rnd.call()) * list.size()))
	return list[i] if i >= 0 and i < list.size() else null


static func _shuffle(list: Array, rnd: Callable) -> Array:
	var a := list.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := int(floorf(float(rnd.call()) * float(i + 1)))
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a


static func _stop(foe_id: Variant, arena_id: Variant, boss := false) -> Dictionary:
	return {"foeId": foe_id, "arenaId": arena_id, "boss": boss}


## opts: chars, roster, rnd (Callable, default randf), arenaId, foeId.
static func new_run(mode: String, hero_id: Variant, opts: Dictionary = {}) -> Dictionary:
	var chars: Dictionary = TFUtil.dict_or_empty(opts.get("chars"))
	var roster: Array = opts.get("roster", [])
	var rnd: Callable = opts.get("rnd") if opts.get("rnd") is Callable else Callable(TFModes, "_randf")
	var arena_id = opts.get("arenaId")
	var foe_id = opts.get("foeId")
	var others := []
	for id in roster:
		if not TFUtil.eq(id, hero_id):
			others.append(id)
	var run := {"mode": mode, "heroId": hero_id, "step": 0, "wins": 0, "stars": 0, "path": [], "done": false}
	if mode == "tournament":
		var boss = null
		for id in BOSSES:
			if others.has(id):
				boss = id
				break
		if boss == null:
			boss = others[others.size() - 1] if others.size() > 0 else null
		var rest := []
		for id in others:
			if not TFUtil.eq(id, boss):
				rest.append(id)
		var field := _shuffle(rest, rnd).slice(0, TOURNAMENT_STOPS - 1)
		field.sort_custom(func(a, b):
			var da := _difficulty(chars[a])
			var db := _difficulty(chars[b])
			if da != db:
				return da < db
			return String(a) < String(b))
		var path := []
		for id in field:
			path.append(_stop(id, arena_for(id)))
		var ba := arena_for(boss)
		path.append(_stop(boss, "haunted-forest" if ba == "bedroom" else ba, true))
		run["path"] = path
	else:
		# arcade: one fight, everything picked (null = surprise)
		var foe = foe_id if TFUtil.truthy(foe_id) and others.has(foe_id) else _pick(others, rnd)
		var arena = arena_id if TFUtil.truthy(arena_id) and arena_id is String and arenas().has(arena_id) else _pick(arena_ids(), rnd)
		run["path"] = [_stop(foe, arena)]
	return run


static func _randf() -> float:
	return randf()


static func current(run: Variant) -> Variant:
	if not (run is Dictionary):
		return null
	var path: Array = run.get("path", [])
	var i := int(run.get("step", 0))
	return path[i] if i >= 0 and i < path.size() else null


## After a win. Returns the updated run (a copy); `done` when the path is finished.
static func win_stop(run: Dictionary, stars: Variant) -> Dictionary:
	var r := run.duplicate()
	r["path"] = run.path.duplicate()
	r["wins"] = run.wins + 1
	r["stars"] = run.stars + stars
	r["step"] = run.step + 1
	r["done"] = r.step >= r.path.size()
	return r


## Records kept across runs.
static func default_records() -> Dictionary:
	return {"campaignCleared": {}, "trophies": 0, "arcadeWins": 0}


static func record_run(records: Variant, run: Dictionary) -> Dictionary:
	var src: Dictionary = records if records is Dictionary else {}
	var rec := default_records()
	rec.merge(src.duplicate(true), true)
	rec["campaignCleared"] = TFUtil.dict_or_empty(src.get("campaignCleared")).duplicate(true)
	var done := TFUtil.truthy(run.get("done"))
	var mode = run.get("mode")
	if TFUtil.eq(mode, "tournament") and done:
		rec["trophies"] = rec.trophies + 1
	if TFUtil.eq(mode, "arcade") and done:
		rec["arcadeWins"] = rec.arcadeWins + 1
	if TFUtil.eq(mode, "campaign") and done:
		rec.campaignCleared[run.heroId] = true
	return rec


static func is_valid_run(run: Variant, chars: Dictionary) -> bool:
	if not (run is Dictionary) or not (run.get("mode") is String) or not MODES.has(run.mode):
		return false
	if not TFUtil.truthy(chars.get(run.get("heroId"))) or not (run.get("path") is Array):
		return false
	var path: Array = run.path
	var step = run.get("step")
	if path.size() == 0 or not TFUtil.is_num(step) or step < 0:
		return false
	if not (step < path.size() + (1 if TFUtil.truthy(run.get("done")) else 0)):
		return false
	var ar := arenas()
	for s in path:
		if not (s is Dictionary) or not TFUtil.truthy(chars.get(s.get("foeId"))) or not TFUtil.truthy(ar.get(s.get("arenaId"))):
			return false
	return true
