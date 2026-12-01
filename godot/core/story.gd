## The campaign story ("The Great Toy Box Mix-Up"): its words (data/story.json) and what
## each player has seen and rescued. Pure static logic on a plain Dictionary so tests run
## it without a scene; the live game keeps that Dictionary at Save.data["story"].
##
## The rule that makes every fight fit the story: you never fight a real friend. Every foe
## on the board is a Shadow Twin, except Czernobog (the real Gloom Lord). Popping a Shadow
## Twin sends the real toy home out of the Gloom Zoo. Nothing here is random or for sale.
class_name TFStory
extends RefCounted

const PATH := "res://data/story.json"
const VERSION := 1
## the twelve main toys and nine little toys, in Gloom Zoo order (story chapter order)
const ZOO_ORDER := ["roo", "rex", "rexlet", "squirrel", "arthur", "squire", "bass", "rockfish", "crookhook",
	"minnow", "crab", "witch", "frog", "tree", "jackknife", "wolfgang", "sprout", "imp", "bones", "payne", "nightwing"]
## real villains: never drawn or named as a Shadow Twin
const REAL_FOES := ["nightwing", "payne"]

static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_data = d
		if _data.is_empty():
			push_warning("TFStory: %s did not load" % PATH)
			_data = {"cards": {}, "chapters": [], "boss_intro": {}, "home": {}, "rescues": {}, "lines": {}}
	return _data

# ---------------------------------------------------------------- state

static func new_state() -> Dictionary:
	return {"v": VERSION, "seen": {}, "home": {}, "pops": {}, "skins": {}, "wear": {}}

## Fills in anything an older or missing save lacks, in place. Returns the same Dictionary.
static func fix(s) -> Dictionary:
	if not s is Dictionary:
		s = new_state()
	for k in ["seen", "home", "pops", "skins", "wear"]:
		if not s.get(k) is Dictionary:
			s[k] = {}
	s["v"] = VERSION
	return s

static func seen(s: Dictionary, card: String) -> bool:
	return bool(s.seen.get(card, false))

static func mark_seen(s: Dictionary, card: String) -> void:
	s.seen[card] = true

static func is_home(s: Dictionary, id: String) -> bool:
	return bool(s.home.get(id, false))

## Marks toys home. Returns the ones that were still caught (the "Home!" moments to play).
static func bring_home(s: Dictionary, ids: Array) -> Array:
	var fresh: Array = []
	for id in ids:
		if not is_home(s, id):
			s.home[id] = true
			fresh.append(id)
	return fresh

static func home_count(s: Dictionary) -> int:
	return ZOO_ORDER.filter(func(i): return is_home(s, i)).size()

static func still_caught(s: Dictionary) -> Array:
	return ZOO_ORDER.filter(func(i): return not is_home(s, i))

# ---------------------------------------------------------------- shadows and skins

static func is_shadow(foe: String) -> bool:
	return not REAL_FOES.has(foe)

static func pops(s: Dictionary, id: String) -> int:
	return int(s.pops.get(id, 0))

static func skin_goal() -> int:
	return int(data().get("shadow_pops_for_skin", 3))

## One Shadow Twin popped. Returns true the moment that toy's Shadow look is earned.
static func add_pop(s: Dictionary, id: String) -> bool:
	if not is_shadow(id):
		return false
	s.pops[id] = pops(s, id) + 1
	if not has_skin(s, id) and pops(s, id) >= skin_goal():
		s.skins[id] = true
		return true
	return false

static func has_skin(s: Dictionary, id: String) -> bool:
	return bool(s.skins.get(id, false))

static func wearing(s: Dictionary, id: String) -> bool:
	return has_skin(s, id) and bool(s.wear.get(id, false))

static func set_wear(s: Dictionary, id: String, on: bool) -> void:
	if has_skin(s, id):
		s.wear[id] = on

# ---------------------------------------------------------------- words

static func chapter_of(world_id: String) -> Dictionary:
	for c in data().get("chapters", []):
		if c.world == world_id:
			return c
	return {}

static func card(id: String) -> Dictionary:
	return data().get("cards", {}).get(id, {})

static func boss_intro(foe: String, giant: bool) -> String:
	var b: Dictionary = data().get("boss_intro", {})
	return str(b.get("giant", "")) if giant else str(b.get(foe, ""))

static func home_lines(id: String) -> Array:
	return data().get("home", {}).get(id, [])

static func line(key: String) -> String:
	return str(data().get("lines", {}).get(key, ""))

## Who comes home for beating a world's mid gate ("mid") or boss gate ("boss").
static func rescues(world_id: String, kind: String) -> Array:
	return data().get("rescues", {}).get(world_id, {}).get(kind, [])

static func after_home(id: String) -> String:
	return str(data().get("after_home", {}).get(id, ""))

## "Shadow Battle Rex". The Shadow Imp already has the word in its name.
static func shadow_name(name: String) -> String:
	return name if name.begins_with("Shadow") else "Shadow " + name

## Every line the story can speak, for the voice recorder and the coverage test.
static func all_lines(names: Dictionary) -> Array:
	var d := data()
	var out: Array = []
	for cid in d.get("cards", {}):
		var c: Dictionary = d.cards[cid]
		for l in c.get("lines", []):
			out.append(str(l.text))
		out.append("%s. %s." % [c.get("kicker", ""), c.get("title", "")])
	for k in d.get("boss_intro", {}):
		out.append(str(d.boss_intro[k]))
	for k in d.get("home", {}):
		for l in d.home[k]:
			out.append(str(l.text))
	var lines: Dictionary = d.get("lines", {})
	for id in names:
		var nm: String = names[id]
		out.append(str(lines.get("home", "%s is home!")) % nm)
		out.append(str(lines.get("wild", "A %s wants to battle!")) % shadow_name(nm))
		out.append(str(lines.get("skin", "")) % nm)
	for k in ["zoo_title", "zoo_sub", "zoo_all"]:
		out.append(str(lines.get(k, "")))
	return out.filter(func(t): return t.strip_edges() != "")
