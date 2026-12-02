## Progress: everything a kid keeps between sessions on the board side, and the one
## Forge-Up track every toy climbs. Autoload as "Progress". Logic lives in static functions
## on plain Dictionaries so tests can run it without a scene; the autoload just holds one
## state and saves it.
##
## Forge-Up (Dec 1 2026, one track for the whole game): counted in WINS WITH THAT TOY from
## every mode (board, quick fight, tournament, arcade, the first fight), the same in
## learning-on and learning-off. The board counts its own fights (award, from
## board_game.gd); every other fight is counted when it ends (_on_battle_finished).
##   Spark on win 2 (the first session's second fight), Gold on win 10, Crown on win 25.
## The fights show the same stage: save_game() copies it onto the game's own toy record
## (Save.data.toys[id].forge), which core/gear.gd reads for the toy's look.
## The player's level is folded into the track: Forge Level = 1 + every Forge-Up earned.
extends Node

const VERSION := 1
const SAVE_PATH := "user://twinforge_progress.json"

const EVOLUTIONS := [
	{"tier": 0, "wins": 0, "name": "", "title": "Base"},
	{"tier": 1, "wins": 2, "name": "Spark", "title": "Spark form"},
	{"tier": 2, "wins": 10, "name": "Gold", "title": "Gold form"},
	{"tier": 3, "wins": 25, "name": "Crown", "title": "Crown form"},
]

## The two old evolution systems, only to carry an older save's stages over (migrate):
## the board's wins (2/7/15) and the fights' toy level (core/gear.gd, 15/35/65).
const OLD_BOARD_WINS := [0, 2, 7, 15]
const OLD_TOY_LEVELS := [1, 15, 35, 65]
## state["forge"]: which version of the Forge-Up track this state was moved to
const FORGE_V := 1

## Book entry states.
const UNSEEN := 0
const MET := 1
const BEATEN := 2

signal changed

var state: Dictionary = new_state()

func _ready() -> void:
	load_game()
	var g := get_node_or_null("/root/Game")
	if g and g.has_signal("battle_finished"):
		g.battle_finished.connect(_on_battle_finished)

# ---------------------------------------------------------------- pure logic

static func new_state() -> Dictionary:
	return {"v": VERSION, "toys": {}, "stars": 0, "book": {}, "battles": 0, "wins": 0, "items": {}, "trail": ""}

static func toy_rec(s: Dictionary, toy: String) -> Dictionary:
	if not s.toys.has(toy):
		s.toys[toy] = {"wins": 0, "xp": 0, "form": -1}
	return s.toys[toy]

static func tier_for_wins(wins: int) -> int:
	var t := 0
	for e in EVOLUTIONS:
		if wins >= e.wins:
			t = e.tier
	return t

static func wins_to_next(wins: int) -> int:
	for e in EVOLUTIONS:
		if e.wins > wins:
			return e.wins - wins
	return 0

## The next Forge-Up in one short line for the kid ("2 more wins to Forge-Up!"), or ""
## once the toy is fully forged.
static func forge_line(wins: int) -> String:
	var n := wins_to_next(wins)
	if n <= 0:
		return ""
	return "1 more win to Forge-Up!" if n == 1 else "%d more wins to Forge-Up!" % n

## Every line forge_line can say, and the Forge-Up shout, for the voice recorder.
static func forge_lines() -> Array:
	var out := ["Forge-Up!"]
	var gap := 0
	for i in range(1, EVOLUTIONS.size()):
		gap = maxi(gap, int(EVOLUTIONS[i].wins) - int(EVOLUTIONS[i - 1].wins))
	for n in range(1, gap + 1):
		out.append(forge_line(int(EVOLUTIONS[-1].wins) - n))
	return out

## The player's level, folded into the track: 1 + every Forge-Up of every toy.
static func forge_level(s: Dictionary) -> int:
	var n := 1
	for id in s.toys:
		n += tier_for_wins(_wins(s, id))
	return n

## The Forge Level of any player's save (the "Who's playing?" cards), moved onto the
## track the way load_game would, without changing that save.
static func forge_level_of(save_data: Dictionary) -> int:
	var b = save_data.get("board")
	var p = b.get("progress") if b is Dictionary else null
	var s: Dictionary = (p as Dictionary).duplicate(true) if valid(p) else new_state()
	migrate(s, save_data.get("toys") if save_data.get("toys") is Dictionary else {})
	return forge_level(s)

## Where one toy stands on the track, for the result screen: {toy, wins, tier_from,
## tier_to, evolved, to_next, line, level}. `from` is its stage before the fight.
static func forge_info(s: Dictionary, toy: String, from: int) -> Dictionary:
	var wins := int(toy_rec(s, toy).wins)
	var to := tier_for_wins(wins)
	return {"toy": toy, "wins": wins, "tier_from": from, "tier_to": to, "evolved": to > from,
		"to_next": wins_to_next(wins), "line": forge_line(wins), "level": forge_level(s)}

## A fight outside the board (quick fight, tournament, arcade, the first fight): a win
## moves its toy one step up the track. Returns forge_info.
static func add_fight(s: Dictionary, toy: String, won: bool) -> Dictionary:
	var rec := toy_rec(s, toy)
	var from := tier_for_wins(int(rec.wins))
	if won:
		rec.wins = int(rec.wins) + 1
	return forge_info(s, toy, from)

## Moves an older save onto the one track, once. Each toy keeps the highest stage it had
## reached in either old system (never anything taken away): its wins are raised to that
## stage's start if they fall short. `toys` is the game's own Save.data.toys (read only).
## Returns true when it changed the state.
static func migrate(s: Dictionary, toys: Dictionary) -> bool:
	if int(s.get("forge", 0)) >= FORGE_V:
		return false
	var ids: Array = s.toys.keys()
	for id in toys:
		if not ids.has(id):
			ids.append(id)
	for id in ids:
		var rec := toy_rec(s, id)
		var old := _old_tier(OLD_BOARD_WINS, int(rec.wins))
		if toys.get(id) is Dictionary:
			old = maxi(old, _old_tier(OLD_TOY_LEVELS, TFGear.level_of(toys[id])))
		if tier_for_wins(int(rec.wins)) < old:
			rec.wins = int(EVOLUTIONS[old].wins)
	s["forge"] = FORGE_V
	return true

static func _old_tier(steps: Array, v: int) -> int:
	var t := 0
	for i in steps.size():
		if v >= int(steps[i]):
			t = i
	return t

## Copies every toy's stage onto the game's toy records (Save.data.toys[id].forge), where
## the fights, toy box and gear screen read it. A toy with no record yet gets one only
## once it has a stage to show.
static func sync_gear(s: Dictionary, toys: Dictionary) -> void:
	for id in toys:
		if toys[id] is Dictionary:
			toys[id]["forge"] = tier_for_wins(_wins(s, id))
	for id in s.toys:
		var t := tier_for_wins(_wins(s, id))
		if t > 0 and not toys.get(id) is Dictionary:
			toys[id] = {"xp": 0, "level": 1, "forge": t}

static func _wins(s: Dictionary, id: String) -> int:
	var rec = s.toys.get(id)
	return int(rec.get("wins", 0)) if rec is Dictionary else 0

## XP for one battle. Identical for learning on and off (review quick win 3).
static func battle_xp(result: Dictionary) -> int:
	if not result.get("won", false):
		return 15
	return 50 + 4 * mini(int(result.get("exchanges", 3)), 6)

## Apply one finished battle. Returns what changed, for the celebration:
## {xp, wins, tier_from, tier_to, evolved: bool, stars, new_book: [ids]}
static func award(s: Dictionary, toy: String, foe: String, result: Dictionary) -> Dictionary:
	var rec := toy_rec(s, toy)
	var from := tier_for_wins(int(rec.wins))
	var xp := battle_xp(result)
	rec.xp = int(rec.xp) + xp
	s.battles = int(s.battles) + 1
	var won: bool = result.get("won", false)
	var new_book: Array = []
	if won:
		rec.wins = int(rec.wins) + 1
		s.wins = int(s.wins) + 1
		if int(s.book.get(foe, UNSEEN)) < BEATEN:
			new_book.append(foe)
		s.book[foe] = BEATEN
	else:
		if int(s.book.get(foe, UNSEEN)) < MET:
			s.book[foe] = MET
	var to := tier_for_wins(int(rec.wins))
	var stars := 0
	if won:
		stars = 1 + (1 if result.get("boss", false) else 0)
		s.stars = int(s.stars) + stars
	return {"xp": xp, "wins": rec.wins, "tier_from": from, "tier_to": to, "evolved": to > from, "stars": stars, "new_book": new_book}

static func mark_met(s: Dictionary, id: String) -> bool:
	if int(s.book.get(id, UNSEEN)) == UNSEEN:
		s.book[id] = MET
		return true
	return false

static func add_stars(s: Dictionary, n: int) -> void:
	s.stars = maxi(0, int(s.stars) + n)

static func spend(s: Dictionary, cost: int) -> bool:
	if int(s.stars) < cost:
		return false
	s.stars = int(s.stars) - cost
	return true

## The form a toy shows: the newest unlocked unless the kid picked an older one.
static func shown_tier(s: Dictionary, toy: String) -> int:
	var rec := toy_rec(s, toy)
	var top := tier_for_wins(int(rec.wins))
	var f := int(rec.get("form", -1))
	return f if f >= 0 and f <= top else top

static func valid(s) -> bool:
	return s is Dictionary and int(s.get("v", 0)) == VERSION and s.get("toys") is Dictionary and s.get("book") is Dictionary

# ---------------------------------------------------------------- save slots
## Three board save slots (Dec 1 2026). Each slot keeps its own board: the toy on it,
## that toy's run (and the runs of any other toy played in that slot) and the board's
## stars. Everything else (Forge-Ups, the collection book, the story's rescued toys) is
## the player's and the same in every slot. The active slot's board lives in the state's
## usual keys, so the board code reads and writes it as before; stash() copies it into
## state.slots[state.slot] (save_game does it on every save) and use_slot() swaps another in.
## An older save's board becomes slot 1.
const SLOTS := 3
const SLOT_KEYS := ["board_runs", "hero", "stars"]

static func ensure_slots(s: Dictionary) -> void:
	if s.get("slots") is Array and (s.slots as Array).size() == SLOTS:
		return
	var first := {}
	var runs = s.get("board_runs")
	if runs is Dictionary and not runs.is_empty():
		first = {"board_runs": runs.duplicate(true), "hero": str(s.get("hero", "")), "stars": int(s.get("stars", 0)), "world": 0, "played": 0}
	var list := [first]
	for i in SLOTS - 1:
		list.append({})
	s["slots"] = list
	s["slot"] = 0

static func slot_index(s: Dictionary) -> int:
	return clampi(int(s.get("slot", 0)), 0, SLOTS - 1)

## Copy the board in play into its slot. `world` (the world the toy stands in) is kept
## for the slot list; -1 leaves the last one.
static func stash(s: Dictionary, world := -1, now := -1) -> void:
	ensure_slots(s)
	var runs = s.get("board_runs")
	if not (runs is Dictionary and not runs.is_empty()):
		return   # nothing played in this slot yet: it stays empty
	var sl: Dictionary = s.slots[slot_index(s)]
	sl["board_runs"] = runs.duplicate(true)
	sl["hero"] = str(s.get("hero", ""))
	sl["stars"] = int(s.get("stars", 0))
	if world >= 0:
		sl["world"] = world
	if now >= 0:
		sl["played"] = now

## Put slot i's board in play (the one in play is stashed first). An empty slot starts
## a new board with no stars; the toy stays the last one played until the kid picks.
static func use_slot(s: Dictionary, i: int) -> void:
	ensure_slots(s)
	stash(s)
	i = clampi(i, 0, SLOTS - 1)
	s["slot"] = i
	var sl: Dictionary = s.slots[i]
	var runs = sl.get("board_runs")
	if not (runs is Dictionary and not runs.is_empty()):
		sl["story"] = {"seen": {}, "home": {}}   # a new game plays the story from the start (core/story.gd for_slot)
		sl.erase("forge")   # and its Forge Star starts dark (board_core/forge_meter.gd)
		s["board_runs"] = {}
		s["stars"] = 0
		return
	s["board_runs"] = (sl.get("board_runs", {}) as Dictionary).duplicate(true)
	s["hero"] = str(sl.get("hero", s.get("hero", "")))
	s["stars"] = int(sl.get("stars", 0))

## Erase slot i's board, its story and its Forge Star: it shows as empty / New Game again and plays the
## story from the start. If it's the slot in play, the board in play goes too (no board, no
## stars), so the next save can't write it back. Forge-Ups, unlocked toys, Shadow looks and
## the grown-up settings are the player's, not the slot's: kept.
static func clear_slot(s: Dictionary, i: int) -> void:
	ensure_slots(s)
	if i < 0 or i >= SLOTS:
		return
	s.slots[i] = {}
	if i == slot_index(s):
		s["board_runs"] = {}
		s["stars"] = 0

## What the slot list shows: [{empty, hero, world, stars, played}] for each slot.
static func slot_info(s: Dictionary) -> Array:
	ensure_slots(s)
	var out := []
	for i in SLOTS:
		var sl: Dictionary = s.slots[i]
		if i == slot_index(s) and s.get("board_runs") is Dictionary and not (s.board_runs as Dictionary).is_empty():
			sl = sl.duplicate()
			sl["hero"] = str(s.get("hero", sl.get("hero", "")))
			sl["stars"] = int(s.get("stars", 0))
			if not sl.has("board_runs"):
				sl["board_runs"] = s.board_runs
		var empty := not (sl.get("board_runs") is Dictionary and not (sl.board_runs as Dictionary).is_empty())
		out.append({"empty": empty, "hero": str(sl.get("hero", "")), "world": int(sl.get("world", 0)),
			"stars": int(sl.get("stars", 0)), "played": int(sl.get("played", 0))})
	return out

## "Today", "Yesterday", "3 days ago", or "" when never stamped (an older save's board).
static func played_words(played: int, now: int) -> String:
	if played <= 0:
		return ""
	var day := 86400
	var d := int(floor(now / float(day))) - int(floor(played / float(day)))
	if d <= 0:
		return "Today"
	if d == 1:
		return "Yesterday"
	return "%d days ago" % d

# ---------------------------------------------------------------- autoload wrapper

func award_battle(toy: String, foe: String, result: Dictionary) -> Dictionary:
	var r := award(state, toy, foe, result)
	save_game()
	changed.emit()
	return r

func tier(toy: String) -> int:
	return shown_tier(state, toy)

## Every fight ends through Game.finish_battle. A board fight is counted by the board when
## it picks the turn up; any other fight is counted here, and the result screen gets where
## the toy now stands as result.forge (the same Dictionary Game hands it next).
func _on_battle_finished(result: Dictionary) -> void:
	var toy := String(result.get("hero", ""))
	if toy == "" or String(result.get("from", "")) == "board":
		return
	result["forge"] = add_fight(state, toy, String(result.get("result", "")) == "win")
	save_game()
	changed.emit()

## In the full game the board's progress lives in the game's own save, under
## Save.data["board"]["progress"]; on its own (tests, the board project) it keeps a file.
func _save_node() -> Node:
	return get_node_or_null("/root/Save") if is_inside_tree() else null

func save_game() -> void:
	stash(state)
	var sv := _save_node()
	if sv:
		_toys_of(sv)
		sync_gear(state, sv.data.toys)
		var b = sv.data.get("board")
		if not b is Dictionary:
			b = {}
		b["progress"] = state
		sv.data["board"] = b
		sv.write()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Progress: could not save (%s)" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(state))

func load_game() -> void:
	var parsed = null
	var sv := _save_node()
	if sv:
		var b = sv.data.get("board")
		parsed = b.get("progress") if b is Dictionary else null
	elif FileAccess.file_exists(SAVE_PATH):
		parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if valid(parsed):
		# JSON numbers come back as floats; the logic casts with int() where it matters.
		state = parsed
	else:
		if parsed != null:
			push_warning("Progress: saved board progress was unreadable, starting fresh")
		state = new_state()   # this player has no board yet: never keep the last player's
	if sv:
		# an older save moves onto the one Forge-Up track; save_game copies the stages over
		migrate(state, _toys_of(sv))
		save_game()

## The game's own toy records (Save.data.toys), made a Dictionary if a save lacks them.
static func _toys_of(sv: Node) -> Dictionary:
	if not sv.data.get("toys") is Dictionary:
		sv.data["toys"] = {}
	return sv.data.toys

func reset() -> void:
	state = new_state()
	save_game()
	changed.emit()
