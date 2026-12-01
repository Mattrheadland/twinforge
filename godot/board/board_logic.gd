## Party board rules. Pure static functions on a run Dictionary; no nodes.
## The controller (board_game.gd) asks what's next one hop at a time, so a fork can
## stop and ask the kid which way, and a boss gate can stop the token.
class_name BoardLogic
extends RefCounted

const VERSION := 1
const LAYOUT := 2         # 2: the bigger board (Dec 2026), more spaces per path
const DIE_MAX := 3        # small numbers: the kid counts the hops
const GOLDEN_DIE_MAX := 6

const SHOP := [   # "says" shows under each name in the shop, short enough for a young reader
	{"id": "golden_die", "name": "Golden Die", "cost": 3, "says": "Roll up to 6 next turn, not just 3!"},
	{"id": "key", "name": "Gate Key", "cost": 2, "says": "Opens a locked gate to a shortcut"},
	{"id": "clover", "name": "Lucky Clover", "cost": 2, "says": "Get a bonus star the next time you win"},
	{"id": "trail", "name": "Sparkle Trail", "cost": 5, "says": "Your toy leaves sparkles when it hops", "once": true},
]

static func new_run(hero: String) -> Dictionary:
	return {"v": VERSION, "layout": LAYOUT, "hero": hero, "pos": 0, "cleared": [0], "flags": {}, "items": {}, "rolls": 0, "done": false}

## A run saved on the first, smaller board keeps its place on the bigger one: its spot,
## the spaces it cleared and the shortcuts it unlocked move to the same spaces there.
static func upgrade(run, board: Dictionary) -> void:
	if not (run is Dictionary) or int(run.get("layout", 1)) >= LAYOUT:
		return
	var m: Array = BoardData.old_ids()
	var mv := func(id) -> int: return int(m[int(id)]) if int(id) >= 0 and int(id) < m.size() else 0
	run["pos"] = mv.call(run.get("pos", 0))
	if run.get("cleared") is Array:
		var c: Array = []
		for id in run.cleared:
			var n: int = mv.call(id)
			if not c.has(n):
				c.append(n)
		run["cleared"] = c
	if run.get("flags") is Dictionary:
		var f := {}
		for k in run.flags.keys():
			var ks := str(k)
			if ks.begins_with("key_used_") and ks.substr(9).is_valid_int():
				f["key_used_%d" % mv.call(int(ks.substr(9)))] = run.flags[k]
			else:
				f[k] = run.flags[k]
		run["flags"] = f
	run["layout"] = LAYOUT

static func valid(run, board: Dictionary) -> bool:
	return run is Dictionary and int(run.get("v", 0)) == VERSION and int(run.get("pos", -1)) >= 0 \
		and int(run.pos) < board.spaces.size() and run.get("cleared") is Array

static func is_cleared(run: Dictionary, id: int) -> bool:
	return run.cleared.has(id) or run.cleared.has(float(id))

static func clear(run: Dictionary, id: int) -> void:
	if not is_cleared(run, id):
		run.cleared.append(id)

static func is_gate(board: Dictionary, run: Dictionary, id: int) -> bool:
	return board.spaces[id].type == "boss" and not is_cleared(run, id)

## Is the branch starting at `id` open for this run?
static func is_open(board: Dictionary, run: Dictionary, id: int) -> bool:
	var lock: String = board.spaces[id].lock
	if lock == "":
		return true
	if lock == "key":
		return run.flags.get("key_used_%d" % id, false) or int(run.items.get("key", 0)) > 0
	return run.flags.get(lock, false)

## Next spaces you could hop to from `id` (locked branches left out).
static func options(board: Dictionary, run: Dictionary, id: int) -> Array:
	var out: Array = []
	for n in board.spaces[id].next:
		if is_open(board, run, int(n)):
			out.append(int(n))
	return out

## Hop onto `id` (one hop of a roll). Uses a key if the branch needs one.
static func hop(board: Dictionary, run: Dictionary, id: int) -> void:
	var sp: Dictionary = board.spaces[id]
	if sp.lock == "key" and not run.flags.get("key_used_%d" % id, false):
		run.items.key = int(run.items.get("key", 0)) - 1
		run.flags["key_used_%d" % id] = true
	run.pos = id

## What a pending fight looks like, or {} when the space under the toy needs no fight.
static func pending_fight(board: Dictionary, run: Dictionary) -> Dictionary:
	var sp: Dictionary = board.spaces[run.pos]
	if (sp.type == "fight" or sp.type == "boss") and not is_cleared(run, run.pos):
		return sp
	return {}

## Landing at the end of a roll. Returns the event name the controller plays:
## "fight" | "boss" | "star" | "lucky" | "shop" | "minigame" | "event" | ""
static func land(board: Dictionary, run: Dictionary) -> String:
	var sp: Dictionary = board.spaces[run.pos]
	match sp.type:
		"fight", "boss":
			return sp.type if not is_cleared(run, run.pos) else ""
		"star":
			if is_cleared(run, run.pos):
				return ""
			clear(run, run.pos)
			return "star"
		"lucky":
			return "lucky"
		"shop":
			return "shop"
		"minigame":
			return "minigame"
		"event":
			return "event"
	return ""

## A world event (the e space). Changes the run and says what to animate:
## {kind, to: space id to travel to (or -1), flag: String}
static func do_event(board: Dictionary, run: Dictionary) -> Dictionary:
	var sp: Dictionary = board.spaces[run.pos]
	match sp.event:
		"train":
			# the toy train runs you round the track to the next gate (the mid boss)
			return {"kind": "train", "to": _ahead_until(board, run, func(s): return s.type == "boss"), "flag": ""}
		"wave":
			return {"kind": "wave", "to": _ahead_steps(board, run, 2), "flag": ""}
		"fireflies":
			return {"kind": "fireflies", "to": _ahead_until(board, run, func(s): return s.type == "star" and not is_cleared(run, s.id)), "flag": ""}
		"drawbridge", "lilies":
			run.flags[sp.event] = true
			return {"kind": sp.event, "to": -1, "flag": sp.event}
	return {"kind": "", "to": -1, "flag": ""}

## Follow the first open option forward until `pred` is true (never past a gate).
static func _ahead_until(board: Dictionary, run: Dictionary, pred: Callable) -> int:
	var id: int = run.pos
	for i in 40:
		var opts := options(board, run, id)
		if opts.is_empty():
			return id
		id = opts[0]
		var s: Dictionary = board.spaces[id]
		if pred.call(s) or is_gate(board, run, id):
			return id
	return id

static func _ahead_steps(board: Dictionary, run: Dictionary, n: int) -> int:
	var id: int = run.pos
	for i in n:
		var opts := options(board, run, id)
		if opts.is_empty() or is_gate(board, run, id):
			break
		id = opts[0]
		if is_gate(board, run, id):
			break
	return id

static func win_space(board: Dictionary, run: Dictionary) -> void:
	clear(run, run.pos)
	if board.spaces[run.pos].final:
		run.done = true

static func roll(run: Dictionary, rnd: Callable) -> int:
	run.rolls = int(run.rolls) + 1
	if int(run.items.get("golden_die", 0)) > 0:
		run.items.golden_die = int(run.items.golden_die) - 1
		return 1 + int(rnd.call() * GOLDEN_DIE_MAX)
	return 1 + int(rnd.call() * DIE_MAX)

static func can_buy(run: Dictionary, item: Dictionary, stars: int, board: Dictionary = {}) -> bool:
	if stars < int(item.cost):
		return false
	if item.get("once", false) and int(run.items.get(item.id, 0)) > 0:
		return false
	# a key is only worth stars while you hold none and a locked gate is still ahead of you
	if item.id == "key":
		if int(run.items.get("key", 0)) > 0:
			return false
		if not board.is_empty() and not key_gate_ahead(board, run):
			return false
	return true

## Is there a key-locked gate, not yet opened, that the toy can still reach from where it stands?
static func key_gate_ahead(board: Dictionary, run: Dictionary) -> bool:
	var seen := {int(run.pos): true}
	var todo: Array = [int(run.pos)]
	while not todo.is_empty():
		var id: int = todo.pop_back()
		var sp: Dictionary = board.spaces[id]
		if sp.lock == "key" and not run.flags.get("key_used_%d" % id, false):
			return true
		for n in sp.next:
			if not seen.has(int(n)):
				seen[int(n)] = true
				todo.append(int(n))
	return false

static func buy(run: Dictionary, item: Dictionary) -> void:
	run.items[item.id] = int(run.items.get(item.id, 0)) + 1

## What a shop prize is and does, read out when its picture is tapped ("Golden Die. Roll up
## to 6 next turn, not just 3!"), so a child who can't read yet can still choose.
static func shop_line(it: Dictionary) -> String:
	var says := str(it.get("says", ""))
	if says != "" and not (says.ends_with(".") or says.ends_with("!") or says.ends_with("?")):
		says += "."
	return "%s. %s" % [str(it.get("name", "")), says]
