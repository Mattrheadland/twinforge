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
## (Wanda, the captured forge-keeper, comes home with the final win, so she's last but
## the villains: the Forest's toys are rescued before her.)
const ZOO_ORDER := ["roo", "rex", "rexlet", "squirrel", "arthur", "squire", "bass", "rockfish", "crookhook",
	"minnow", "crab", "frog", "tree", "jackknife", "wolfgang", "sprout", "imp", "bones", "witch", "payne", "nightwing"]
## real villains: never drawn or named as a Shadow Twin
const REAL_FOES := ["nightwing", "payne"]
## The toys every new player can pick before rescuing anyone (Matt, Dec 1: "toys locked
## until rescued"). Battle Rex is the first fight's hero; each starter's own chapter still
## frees someone new (Remy, then Bassford and Crookhook, then Jack-Knife and Wolfgang).
const STARTERS := ["rex", "rockfish", "tree"]
## Where each toy comes home, for "Next, rescue ... " (story board order)
const WHERE := {"roo": "bedroom", "rex": "bedroom", "arthur": "castle", "bass": "fishing-pier",
	"rockfish": "fishing-pier", "crookhook": "fishing-pier", "witch": "final", "tree": "haunted-forest",
	"jackknife": "haunted-forest", "wolfgang": "haunted-forest", "payne": "final", "nightwing": "final"}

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

# ---------------------------------------------------------------- locked toys

## The player's story state from a save's data, with the starters (and, the first time on
## an older save, every toy the player already used) brought home. Stores it back.
static func open(d: Dictionary) -> Dictionary:
	var s := fix(d.get("story"))
	if not bool(s.get("started", false)):
		for id in STARTERS:
			s.home[id] = true
		# an older save keeps every toy it already played with: nothing is taken away
		var toys = d.get("toys")
		if toys is Dictionary:
			for id in toys:
				if toys[id] is Dictionary and int(toys[id].get("xp", 0)) > 0:
					s.home[str(id)] = true
		for k in ["lastToy"]:
			if str(d.get(k, "")) != "":
				s.home[str(d.get(k))] = true
		var last = d.get("progress", {}).get("lastHero") if d.get("progress") is Dictionary else null
		if last is String and last != "":
			s.home[last] = true
		var board_hero := _board_hero_played()
		if board_hero != "":
			s.home[board_hero] = true
		s["started"] = true
	d["story"] = s
	return s

## The board's story for one save slot (Matt, Dec 1: "Story per slot"). Each slot keeps
## its own seen cards and rescued toys, so a new or erased slot plays the story from the
## opening. The player's unlocks (toys home in any slot, for the toy pick and the zoo),
## Shadow pops, looks and what's worn stay player-wide: the returned Dictionary shares
## those with Save.data["story"], and bring_home also unlocks. `sl` is the slot's record
## in the board's progress (board_core/progress.gd); the story is kept in sl.story.
## A slot that already had a board before slots had their own story takes the shared
## progress it was played with; any other slot starts fresh with the three starters home.
static func for_slot(d: Dictionary, sl: Dictionary, has_board: bool) -> Dictionary:
	var all := open(d)
	if not sl.get("story") is Dictionary:
		var ss := {"seen": {}, "home": {}}
		if has_board:
			ss.seen = (all.seen as Dictionary).duplicate(true)
			ss.home = (all.home as Dictionary).duplicate(true)
		sl["story"] = ss
	var ss: Dictionary = sl.story
	for k in ["seen", "home"]:
		if not ss.get(k) is Dictionary:
			ss[k] = {}
	for id in STARTERS:
		ss.home[id] = true
	for id in ss.home:
		all.home[id] = true   # anything home here is unlocked for the player too
	return {"v": VERSION, "started": true, "seen": ss.seen, "home": ss.home,
		"pops": all.pops, "skins": all.skins, "wear": all.wear, "unlock": all.home}

## The story of the board's slot in play, from the board's progress state (Progress.state).
static func slot_story(d: Dictionary, ps: Dictionary) -> Dictionary:
	var P = load("res://board_core/progress.gd")
	P.ensure_slots(ps)
	var i: int = P.slot_index(ps)
	return for_slot(d, ps.slots[i], not P.slot_info(ps)[i].empty)

## The board hero of a board already played on this device (the Progress autoload), or "".
static func _board_hero_played() -> String:
	var ml := Engine.get_main_loop()
	if not ml is SceneTree:
		return ""
	var p = (ml as SceneTree).root.get_node_or_null("Progress")
	if p == null or not p.get("state") is Dictionary:
		return ""
	var runs = p.state.get("board_runs")
	if runs is Dictionary and not runs.is_empty():
		return str(p.state.get("hero", ""))
	return ""

## The grown-up switch in Settings that opens every toy (settings.allToysOpen; the toggle
## and its default live with the grown-up gate in settings.gd and save.gd).
static func all_open(d: Dictionary) -> bool:
	return d.get("settings") is Dictionary and bool(d.settings.get("allToysOpen", false))

## Can the player pick this toy?
static func can_play(d: Dictionary, id: String) -> bool:
	return all_open(d) or is_home(open(d), id)

## The next toy to rescue among `playable`, in story order, or "" when all are home.
static func next_rescue(s: Dictionary, playable: Array) -> String:
	for id in ZOO_ORDER:
		if playable.has(id) and not is_home(s, id):
			return id
	return ""

## The next-reward line for a player's save, or "" when every pickable toy is home or the
## grown-up switch opens them all. For the result screen (logic review's Forge-Up work).
static func next_rescue_line(d: Dictionary) -> String:
	if all_open(d):
		return ""
	var ml := Engine.get_main_loop()
	var dt = (ml as SceneTree).root.get_node_or_null("Data") if ml is SceneTree else null
	if dt == null or not dt.has_method("playable_ids"):
		return ""
	var id := next_rescue(open(d), dt.playable_ids())
	if id == "":
		return ""
	var nm := str(dt.char_def(id).get("name", id)) if dt.has_method("char_def") else id
	return next_line(id, nm)

## "Next, rescue Young Arthur at the Castle!"
static func next_line(id: String, nm: String) -> String:
	var lines: Dictionary = data().get("lines", {})
	var wheres: Dictionary = data().get("next_where", {})
	var at := str(WHERE.get(id, "final"))
	if at == "final" and (id == "payne" or id == "nightwing"):
		# the Hunter and Czernobog aren't rescued: you face them at the end of the board
		if id == "payne" and not nm.begins_with("the "):
			nm = "the " + nm
		return str(lines.get("next_final", "Next, face %s %s!")) % [nm, str(wheres.get("final", "at the end of the board"))]
	return str(lines.get("next", "Next, rescue %s %s!")) % [nm, str(wheres.get(at, "on the board"))]

static func seen(s: Dictionary, card: String) -> bool:
	return bool(s.seen.get(card, false))

static func mark_seen(s: Dictionary, card: String) -> void:
	s.seen[card] = true

static func is_home(s: Dictionary, id: String) -> bool:
	return bool(s.home.get(id, false))

## Marks toys home. Returns the ones that were still caught (the "Home!" moments to play).
## On a slot's story (for_slot) a toy home in any slot is also unlocked for the player.
static func bring_home(s: Dictionary, ids: Array) -> Array:
	var fresh: Array = []
	for id in ids:
		if s.get("unlock") is Dictionary:
			s.unlock[id] = true
		if not is_home(s, id):
			s.home[id] = true
			fresh.append(id)
	return fresh

## Is this toy unlocked for the player (home in any slot)? On a plain state, its own home.
static func unlocked(s: Dictionary, id: String) -> bool:
	var u = s.get("unlock")
	return bool((u if u is Dictionary else s.home).get(id, false))

static func home_count(s: Dictionary) -> int:
	return ZOO_ORDER.filter(func(i): return is_home(s, i)).size()

static func still_caught(s: Dictionary) -> Array:
	return ZOO_ORDER.filter(func(i): return not is_home(s, i))

# ---------------------------------------------------------------- shadows and skins

static func is_shadow(foe: String) -> bool:
	return not REAL_FOES.has(foe)

## On the board: is this foe drawn as a Shadow Twin? Every foe but Czernobog, and any foe
## that is the toy you play (the Gloom Forge's copy of you, even of Czernobog after the end).
static func board_shadow(foe: String, hero: String) -> bool:
	return is_shadow(foe) or foe == hero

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

## A story card as the given hero sees it: a card can carry other lines for when you play a
## toy the scene is about ("as": {"witch": [...]}), so two Wandas never show up at once.
static func card_for(id: String, hero: String) -> Dictionary:
	var c: Dictionary = card(id)
	var alt = c.get("as", {}).get(hero, null) if c.get("as") is Dictionary else null
	if alt is Array and not alt.is_empty():
		c = c.duplicate()
		c.lines = alt
	return c

static func boss_intro(foe: String, giant: bool) -> String:
	var b: Dictionary = data().get("boss_intro", {})
	return str(b.get("giant", "")) if giant else str(b.get(foe, ""))

## A toy's lines on its "Rescued!" card. A few change with the toy you play
## (home_variants[toy][hero], e.g. "that Shadow Hunter" when you are the real Hunter).
static func home_lines(id: String, hero := "") -> Array:
	var alt = data().get("home_variants", {}).get(id, {})
	if hero != "" and alt is Dictionary and alt.get(hero) is Array and not alt.get(hero).is_empty():
		return alt.get(hero)
	return data().get("home", {}).get(id, [])

## For the toy you're playing: the card that plays in place of its "Rescued!" card, or {}
## (most have none: their home card is just skipped).
static func home_as(id: String) -> Dictionary:
	var h = data().get("home_as", {}).get(id, {})
	return h if h is Dictionary and h.get("lines", []) is Array and not h.get("lines", []).is_empty() else {}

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

## Every story line spoken by a character with their own voice (story_card VOICE_OF), as
## [{"voice", "text"}], for tools/char_voice_story.gd. Includes "playing as" versions and
## Pip's home-card lines for every toy.
static func voiced_lines(names: Dictionary) -> Array:
	const VOICE := {"pip": "pip", "hunter": "hunter", "payne": "hunter", "nightwing": "czernobog", "gloom": "czernobog"}
	var d := data()
	var out: Array = []
	var groups: Array = []
	for cid in d.get("cards", {}):
		var c: Dictionary = d.cards[cid]
		groups.append(c.get("lines", []))
		if c.get("as") is Dictionary:
			for hero in c.as:
				groups.append(c.as[hero])
	for k in d.get("home", {}):
		groups.append(d.home[k])
	for k in d.get("home_variants", {}):
		if d.home_variants[k] is Dictionary:
			for hero in d.home_variants[k]:
				groups.append(d.home_variants[k][hero])
	for k in d.get("home_as", {}):
		if d.home_as[k] is Dictionary:
			groups.append(d.home_as[k].get("lines", []))
	for g in groups:
		for l in g:
			if l is Dictionary and VOICE.has(str(l.get("who", ""))):
				out.append({"voice": VOICE[str(l.who)], "text": str(l.text)})
	var lines: Dictionary = d.get("lines", {})
	for id in WHERE:
		if names.has(id):
			out.append({"voice": "pip", "text": next_line(id, names[id])})
			out.append({"voice": "pip", "text": str(lines.get("can_play", "")) % names[id]})
	return out

## Every line the story can speak, for the voice recorder and the coverage test.
static func all_lines(names: Dictionary) -> Array:
	var d := data()
	var out: Array = []
	for cid in d.get("cards", {}):
		var c: Dictionary = d.cards[cid]
		for l in c.get("lines", []):
			out.append(str(l.text))
		# the "playing as" versions (grown-up runs)
		var alts = c.get("as", {})
		if alts is Dictionary:
			for hero in alts:
				for l in alts[hero]:
					out.append(str(l.text))
		out.append("%s. %s." % [c.get("kicker", ""), c.get("title", "")])
	for k in d.get("home_variants", {}):
		if d.home_variants[k] is Dictionary:
			for hero in d.home_variants[k]:
				for l in d.home_variants[k][hero]:
					out.append(str(l.text))
	for k in d.get("home_as", {}):
		if d.home_as[k] is Dictionary:
			out.append(str(d.home_as[k].get("title", "")))
			for l in d.home_as[k].get("lines", []):
				out.append(str(l.text))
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
	for k in ["zoo_title", "zoo_sub", "zoo_all", "locked", "all_open"]:
		out.append(str(lines.get(k, "")))
	for id in WHERE:
		if names.has(id):
			out.append(next_line(id, names[id]))
			out.append(str(lines.get("can_play", "")) % names[id])
	return out.filter(func(t): return t.strip_edges() != "")
