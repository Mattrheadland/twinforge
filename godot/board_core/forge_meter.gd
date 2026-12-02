## The Forge Star meter (Dec 2 2026, Matt: "Add the meter"; wording locked in
## story/scripts/locked/board-star-shard-wording-2026-12-02.md).
##
## Star Shards and stars are two different things. Stars are won in fights and mini games
## and spent in the Star Shop. Star Shards come only from the board's shard spaces (the
## old star spaces); they fill the Forge Star and are never spent.
##
## Size: every shard space on the board plus one. The board alone can never fill it: the
## last shard is the one the Hunter holds, and the meter tops up to full when Pip catches it
## on the Mountaintop (catch_hunter_shard). Each shard space gives its shard once per story
## slot; after that the space shows as used, and landing on it again gives a star instead.
##
## The meter belongs to the board save slot, like the slot's story (core/story.gd for_slot):
## it lives in the slot's record, Progress.state.slots[i]["forge"] =
##   {"got": {space id (String): true}, "hunter": bool, "layout": board layout}
## A new or erased slot starts dark (board_core/progress.gd use_slot / clear_slot). A slot
## saved before the meter existed gets one from its own boards the first time it is read:
## the shard spaces its runs already cleared, and the Hunter's shard if a run reached the
## Mountaintop. Pure static logic on the Progress state Dictionary, so tests run it headless.
class_name ForgeMeter
extends RefCounted

const KEY := "forge"
const P := preload("res://board_core/progress.gd")

static var _ids: Array = []

## The board's shard spaces (space ids), in board order. Same order and ids as
## BoardData.build: one space per letter of every segment's codes, world by world.
static func shard_ids() -> Array:
	if _ids.is_empty():
		var id := 0
		for wd in BoardData.WORLD_DEFS:
			for sd in wd.segs:
				var codes: String = sd.codes
				for k in codes.length():
					if codes[k] == "s":
						_ids.append(id)
					id += 1
	return _ids

static func is_shard_space(id: int) -> bool:
	return shard_ids().has(id)

## How many steps the meter has: every shard space plus the Hunter's shard.
static func size() -> int:
	return shard_ids().size() + 1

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
	return r

static func new_rec() -> Dictionary:
	return {"got": {}, "hunter": false, "layout": BoardLogic.LAYOUT}

## An older slot's meter, from its own boards: the shard spaces any of its runs cleared,
## and the Hunter's shard once a run reached the Mountaintop (stood on the last gate or won
## the board) or its story played chapter 6 or the finale. A slot with no board is dark.
static func derive(ps: Dictionary, i: int) -> Dictionary:
	var r := new_rec()
	var sl: Dictionary = ps.slots[i]
	var runs = ps.get("board_runs") if i == P.slot_index(ps) else sl.get("board_runs")
	if not (runs is Dictionary and not (runs as Dictionary).is_empty()):
		runs = sl.get("board_runs")
	var last := _final_gate()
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
			if bool(run.get("done", false)) or int(run.get("pos", -1)) == last:
				r.hunter = true
	var st = sl.get("story")
	if st is Dictionary and st.get("seen") is Dictionary:
		for card in ["ch6", "ch6_hiding", "finale"]:
			if bool(st.seen.get(card, false)):
				r.hunter = true
	return r

## The id of the last boss gate (the Mountaintop), from the same codes as shard_ids.
static func _final_gate() -> int:
	var id := 0
	var last := -1
	for wd in BoardData.WORLD_DEFS:
		for sd in wd.segs:
			var codes: String = sd.codes
			for k in codes.length():
				if codes[k] == "B":
					last = id
				id += 1
	return last

## Has this slot already taken the shard on space `id`?
static func has(ps: Dictionary, id: int) -> bool:
	return bool(rec(ps).got.get(str(id), false))

## Take the shard on space `id` (a landing on a shard space). True the first time in this
## slot; false when it was already taken (a used space: the board gives a star instead)
## or `id` isn't a shard space.
static func take(ps: Dictionary, id: int) -> bool:
	if not is_shard_space(id) or has(ps, id):
		return false
	rec(ps).got[str(id)] = true
	return true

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

## Shards in the Forge Star: the board's plus the Hunter's.
static func count(ps: Dictionary) -> int:
	var r := rec(ps)
	return (r.got as Dictionary).size() + (1 if bool(r.get("hunter", false)) else 0)

## How bright the Forge Star is, 0 (dark) to 1 (whole). The Hunter's shard tops it up to
## full, however many shard spaces the slot found; until then each shard is one step.
static func fraction(ps: Dictionary) -> float:
	return fraction_of(rec(ps))

static func fraction_of(r: Dictionary) -> float:
	if bool(r.get("hunter", false)):
		return 1.0
	return clampf(float((r.get("got", {}) as Dictionary).size()) / float(size()), 0.0, float(size() - 1) / float(size()))

## Shards still missing (the Hunter's counts as one until it's caught).
static func left(ps: Dictionary) -> int:
	return size() - count(ps) if fraction(ps) < 1.0 else 0
