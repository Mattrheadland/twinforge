## Progress: everything a kid keeps between sessions on the board side.
## Autoload as "Progress". Logic lives in static functions on plain Dictionaries so
## tests can run it without a scene; the autoload just holds one state and saves it.
##
## Evolution (review item 7): counted in WINS WITH THAT TOY, the same in learning-on and
## learning-off, so a kid feels it in the first session and both modes are equal.
##   Spark form on win 2 (guaranteed: the first session's second fight),
##   Gold form on win 7, Crown form on win 15. Widening gaps: 2, +5, +8.
## Battle XP keeps the three.js toy-level curve (gear.js) for later armor and move unlocks.
extends Node

const VERSION := 1
const SAVE_PATH := "user://twinforge_progress.json"

const EVOLUTIONS := [
	{"tier": 0, "wins": 0, "name": "", "title": "Base"},
	{"tier": 1, "wins": 2, "name": "Spark", "title": "Spark form"},
	{"tier": 2, "wins": 7, "name": "Gold", "title": "Gold form"},
	{"tier": 3, "wins": 15, "name": "Crown", "title": "Crown form"},
]

## Book entry states.
const UNSEEN := 0
const MET := 1
const BEATEN := 2

signal changed

var state: Dictionary = new_state()

func _ready() -> void:
	load_game()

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

# ---------------------------------------------------------------- autoload wrapper

func award_battle(toy: String, foe: String, result: Dictionary) -> Dictionary:
	var r := award(state, toy, foe, result)
	save_game()
	changed.emit()
	return r

func tier(toy: String) -> int:
	return shown_tier(state, toy)

## In the full game the board's progress lives in the game's own save, under
## Save.data["board"]["progress"]; on its own (tests, the board project) it keeps a file.
func _save_node() -> Node:
	return get_node_or_null("/root/Save") if is_inside_tree() else null

func save_game() -> void:
	var sv := _save_node()
	if sv:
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
		if parsed == null:
			state = new_state()   # this player has no board yet: never keep the last player's
			return
	else:
		if not FileAccess.file_exists(SAVE_PATH):
			return
		parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if valid(parsed):
		# JSON numbers come back as floats; the logic casts with int() where it matters.
		state = parsed
	else:
		push_warning("Progress: saved board progress was unreadable, starting fresh")

func reset() -> void:
	state = new_state()
	save_game()
	changed.emit()
