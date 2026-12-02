## The Forge Star meter (Dec 2 2026, Matt: "Add the meter"; wording locked in
## story/scripts/locked/board-star-shard-wording-2026-12-02.md).
##
## Star Shards and stars are two different things. Stars are won in fights and mini games
## and spent in the Star Shop. Star Shards come only from the board's shard spaces (the
## old star spaces); they fill the Forge Star and are never spent.
##
## Sizing (coordinator, Dec 2: the meter climbs steadily through a real run). The bar is the
## five board worlds before the Mountaintop, an equal share each (WORLD_SHARE, 18%: 90% in
## all), then the Hunter's piece (the last 10%). The board alone never fills it.
##   - Each shard space found for the first time in this slot adds SHARD_STEP (a third of
##     its world's share; a run lands on about 1.8 shard spaces a world). A world never goes
##     past its share: extra shards still say "You found a Star Shard!" and mark the space
##     used, but add nothing.
##   - Winning a world's chapter gate tops that world's share up to full, so unlucky dice
##     still climb every world. The chapter gate is the world's end boss; in the last world,
##     whose end gate is the Mountaintop, it is the gate before it (the Spooky Tree).
##   - catch_hunter_shard (Pip catches the Hunter's shard on the Mountaintop) fills it to 100%.
## Each shard space gives its shard once per slot; after that the space shows as used and
## landing on it again gives a star instead.
##
## The meter belongs to the board save slot, like the slot's story (core/story.gd for_slot):
## it lives in the slot's record, Progress.state.slots[i]["forge"] =
##   {"got": {space id: true}, "gates": {world index: true}, "hunter": bool, "layout": n}
## (keys are Strings, as JSON keeps them). The value is worked out from those sets, so the
## order things happened in never matters. A new or erased slot starts dark
## (board_core/progress.gd use_slot / clear_slot). A slot saved before the meter existed gets
## one from its own boards the first time it is read, by the same rules: the shard spaces and
## chapter gates its runs cleared, and the Hunter's shard if a run reached the Mountaintop.
## Pure static logic on the Progress state Dictionary, so tests run it headless.
class_name ForgeMeter
extends RefCounted

const KEY := "forge"
const P := preload("res://board_core/progress.gd")

const WORLD_SHARE := 0.18
const SHARD_STEP := WORLD_SHARE / 3.0
const HUNTER_SHARE := 0.10

static var _ids: Array = []          # shard space ids
static var _world := {}              # shard space id -> world index
static var _gates: Array = []        # world index -> its chapter gate's space id (-1: none)
static var _final := -1              # the Mountaintop gate

## Reads the board's layout once from the same codes as BoardData.build (one space per letter
## of every segment's codes, world by world), so no board has to be built.
static func _scan() -> void:
	if not _ids.is_empty():
		return
	var id := 0
	var nw: int = BoardData.WORLD_DEFS.size()
	for wi in nw:
		var mids: Array = []
		var end := -1
		for sd in BoardData.WORLD_DEFS[wi].segs:
			var codes: String = sd.codes
			for k in codes.length():
				match codes[k]:
					"s":
						_ids.append(id)
						_world[id] = wi
					"B":
						end = id
					"M":
						if str(Roster.WORLDS[wi].mid) != "":
							mids.append(id)   # a world with no mid boss has a plain fight there
				id += 1
		if wi == nw - 1:
			_final = end
			_gates.append(mids[-1] if not mids.is_empty() else -1)
		else:
			_gates.append(end)

## The board's shard spaces (space ids), in board order.
static func shard_ids() -> Array:
	_scan()
	return _ids

static func is_shard_space(id: int) -> bool:
	_scan()
	return _world.has(id)

## Which world a shard space is in (-1: not a shard space).
static func world_of(id: int) -> int:
	_scan()
	return int(_world.get(id, -1))

## Each world's chapter gate (space id), in world order.
static func gate_ids() -> Array:
	_scan()
	return _gates

## The world whose chapter gate is space `id`, or -1.
static func gate_world(id: int) -> int:
	_scan()
	return _gates.find(id)

static func final_gate() -> int:
	_scan()
	return _final

static func worlds() -> int:
	_scan()
	return _gates.size()

## The meter of the slot in play (made for an older save the first time).
static func rec(ps: Dictionary) -> Dictionary:
	return rec_of(ps, P.slot_index(ps))

static func rec_of(ps: Dictionary, i: int) -> Dictionary:
	P.ensure_slots(ps)
	i = clampi(i, 0, P.SLOTS - 1)
	var sl: Dictionary = ps.slots[i]
	var r = sl.get(KEY)
	if not r is Dictionary or not r.get("got") is Dictionary:
		r = derive(ps, i)
		sl[KEY] = r
	if not r.get("gates") is Dictionary:
		r["gates"] = {}   # a meter saved before chapter gates counted: they come from its boards
		var d := derive(ps, i)
		r.gates = d.gates
	return r

static func new_rec() -> Dictionary:
	return {"got": {}, "gates": {}, "hunter": false, "layout": BoardLogic.LAYOUT}

## An older slot's meter, from its own boards: the shard spaces and chapter gates any of its
## runs cleared, and the Hunter's shard once a run reached the Mountaintop (stood on the last
## gate or won the board) or its story played chapter 6 or the finale. No board: dark.
static func derive(ps: Dictionary, i: int) -> Dictionary:
	var r := new_rec()
	var sl: Dictionary = ps.slots[i]
	var runs = ps.get("board_runs") if i == P.slot_index(ps) else sl.get("board_runs")
	if not (runs is Dictionary and not (runs as Dictionary).is_empty()):
		runs = sl.get("board_runs")
	if runs is Dictionary:
		for hero in runs:
			if not runs[hero] is Dictionary:
				continue
			var run: Dictionary = (runs[hero] as Dictionary).duplicate(true)
			BoardLogic.upgrade(run, {})   # a run from the smaller board moves onto today's ids
			if run.get("cleared") is Array:
				for id in run.cleared:
					if is_shard_space(int(id)):
						r.got[str(int(id))] = true
					var w := gate_world(int(id))
					if w >= 0:
						r.gates[str(w)] = true
			if bool(run.get("done", false)) or int(run.get("pos", -1)) == final_gate():
				r.hunter = true
	var st = sl.get("story")
	if st is Dictionary and st.get("seen") is Dictionary:
		for card in ["ch6", "ch6_hiding", "finale"]:
			if bool(st.seen.get(card, false)):
				r.hunter = true
	return r

## Has this slot already taken the shard on space `id`?
static func has(ps: Dictionary, id: int) -> bool:
	return bool(rec(ps).got.get(str(id), false))

## Take the shard on space `id` (a landing on a shard space). True the first time in this
## slot (it always says "You found a Star Shard!", even when its world's share is already
## full); false when it was already taken (a used space: the board gives a star instead) or
## `id` isn't a shard space.
static func take(ps: Dictionary, id: int) -> bool:
	if not is_shard_space(id) or has(ps, id):
		return false
	rec(ps).got[str(id)] = true
	return true

## A board win on space `id`: if it is a world's chapter gate, that world's share is topped
## up to full. True when it newly counts.
static func win_gate(ps: Dictionary, id: int) -> bool:
	var w := gate_world(id)
	if w < 0:
		return false
	var r := rec(ps)
	if bool(r.gates.get(str(w), false)):
		return false
	r.gates[str(w)] = true
	return true

## What winning chapter gate `id` would add, as the meter's value after each leftover shard
## the popped boss lets go of (one per missing step, the last tops the world's share up), or
## [] when that world's share is already full or `id` is no chapter gate. Read it before
## win_gate.
static func gate_steps(ps: Dictionary, id: int) -> Array:
	var w := gate_world(id)
	var out: Array = []
	if w < 0:
		return out
	var r := rec(ps)
	if r.get("hunter", false):
		return out
	var have := world_light(r, w)
	var missing := WORLD_SHARE - have
	if missing <= 0.0001:
		return out
	var base := fraction_of(r)
	var n := int(ceil(missing / SHARD_STEP - 0.0001))
	for i in n:
		out.append(base + minf(missing, (i + 1) * SHARD_STEP))
	return out

## The Mountaintop hook: Pip catches the Hunter's shard and the Forge Star is whole. Today
## the board calls it at the final gate's chapter 6 card ("He hands back the stolen
## shard"); the Mountaintop film (shot 13, "The Forge Star is whole! Look!") can call it
## the same way: ForgeMeter.catch_hunter_shard(Progress.state). True when it newly fills.
static func catch_hunter_shard(ps: Dictionary) -> bool:
	var r := rec(ps)
	if bool(r.get("hunter", false)):
		return false
	r["hunter"] = true
	return true

## Shard spaces this slot has found (all worlds).
static func count(ps: Dictionary) -> int:
	return (rec(ps).got as Dictionary).size()

## How much of one world's share is lit, 0 to WORLD_SHARE.
static func world_light(r: Dictionary, w: int) -> float:
	if r.get("gates") is Dictionary and bool(r.gates.get(str(w), false)):
		return WORLD_SHARE
	var n := 0
	for k in r.get("got", {}):
		if world_of(int(k)) == w:
			n += 1
	return minf(WORLD_SHARE, n * SHARD_STEP)

## How bright the Forge Star is, 0 (dark) to 1 (whole).
static func fraction(ps: Dictionary) -> float:
	return fraction_of(rec(ps))

static func fraction_of(r: Dictionary) -> float:
	if bool(r.get("hunter", false)):
		return 1.0
	var v := 0.0
	for w in worlds():
		v += world_light(r, w)
	return clampf(v, 0.0, 1.0 - HUNTER_SHARE)

## Where the bar's chunks end (each world's share, then the Hunter's piece), for its dividers.
static func marks() -> Array:
	var out: Array = []
	for w in worlds():
		out.append(WORLD_SHARE * (w + 1))
	return out
