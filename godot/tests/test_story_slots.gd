# Headless test: each board save slot plays its own story (Matt, Dec 1: "Story per slot").
#   godot --headless --path godot -s res://tests/test_story_slots.gd
# Seen cards and rescued toys are per slot (core/story.gd for_slot, kept in the slot's board
# progress); unlocks, Shadow pops and looks stay the player's; a new or erased slot starts the
# story over; an older save's played slots keep the shared progress they were played with.
extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	_main.call_deferred()

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)

func _board(s: Dictionary, hero: String, stars: int) -> void:
	s["hero"] = hero
	s["stars"] = stars
	s["board_runs"] = {hero: {"hero": hero, "pos": 4, "items": {}, "done": false}}

func _main() -> void:
	var P = load("res://board_core/progress.gd")
	for i in 2:
		await process_frame

	# an older save: one shared story (prologue and the Bedroom seen, Remy home, a pop),
	# boards in slots 1 and 2 from before slots had their own story
	var d := {"story": {"v": 1, "started": true, "seen": {"prologue": true, "ch1": true},
		"home": {"rex": true, "rockfish": true, "tree": true, "roo": true}, "pops": {"roo": 2}, "skins": {}, "wear": {}}}
	var s: Dictionary = P.new_state()
	_board(s, "rex", 9)
	P.ensure_slots(s)
	P.stash(s, 0, 100)
	(s.slots[1] as Dictionary).merge({"board_runs": {"roo": {"hero": "roo", "pos": 2, "items": {}, "done": false}}, "hero": "roo", "stars": 2})
	var v0 := TFStory.for_slot(d, s.slots[0], true)
	ok(TFStory.seen(v0, "prologue") and TFStory.seen(v0, "ch1"), "older played slot 1 keeps the shared seen cards")
	ok(TFStory.is_home(v0, "roo"), "older played slot 1 keeps Remy home")
	var v1 := TFStory.for_slot(d, s.slots[1], true)
	ok(TFStory.seen(v1, "prologue") and TFStory.is_home(v1, "roo"), "older played slot 2 keeps the shared progress too")
	var v2 := TFStory.for_slot(d, s.slots[2], false)
	ok(not TFStory.seen(v2, "prologue"), "older save's empty slot 3 starts the story fresh")
	ok(not TFStory.is_home(v2, "roo") and TFStory.is_home(v2, "rex") and TFStory.is_home(v2, "tree"), "fresh slot: only the three starters home")
	ok(TFStory.unlocked(v2, "roo"), "Remy stays unlocked for the player in the fresh slot")
	ok(TFStory.can_play(d, "roo"), "toy pick: Remy still playable")

	# a new game in slot 3 (use_slot on an empty slot): fresh story even once its board exists
	P.use_slot(s, 2)
	ok((s.slots[2].story.seen as Dictionary).is_empty(), "new game gives slot 3 a fresh story")
	_board(s, "rex", 0)   # start_board makes the board before the prologue plays
	var n3 := TFStory.for_slot(d, s.slots[2], not P.slot_info(s)[2].empty)
	ok(not TFStory.seen(n3, "prologue"), "new game plays the prologue even with its board already made")
	TFStory.mark_seen(n3, "prologue")
	var fresh := TFStory.bring_home(n3, ["arthur"])
	ok(fresh == ["arthur"], "rescuing Young Arthur in slot 3 is a Home! moment")
	ok(TFStory.is_home(TFStory.for_slot(d, s.slots[2], true), "arthur"), "slot 3 keeps Arthur home")
	ok(not TFStory.is_home(TFStory.for_slot(d, s.slots[0], true), "arthur"), "slot 1's story doesn't get Arthur")
	ok(TFStory.can_play(d, "arthur"), "Arthur unlocked for the player")
	ok(bool(d.story.home.get("arthur", false)), "player-wide unlock written")
	# Shadow pops and looks are the player's
	TFStory.add_pop(n3, "roo")
	ok(TFStory.has_skin(TFStory.open(d), "roo"), "a pop in slot 3 finishes Remy's Shadow look for the player (3 pops)")
	ok(TFStory.has_skin(TFStory.for_slot(d, s.slots[0], true), "roo"), "slot 1 sees the Shadow look too")
	# re-rescuing a toy already unlocked elsewhere is still a slot Home! moment
	P.stash(s, 0, 200)
	P.use_slot(s, 0)
	var back0 := TFStory.for_slot(d, s.slots[0], true)
	ok(TFStory.bring_home(back0, ["arthur"]) == ["arthur"], "slot 1 can still rescue Arthur in its own story")

	# erase slot 3: its story goes; a new game there starts over
	P.clear_slot(s, 2)
	ok(not (s.slots[2] as Dictionary).has("story"), "erasing slot 3 drops its story")
	P.use_slot(s, 2)
	var e3 := TFStory.for_slot(d, s.slots[2], false)
	ok(not TFStory.seen(e3, "prologue") and not TFStory.is_home(e3, "arthur"), "new game after erase plays the story from the start")
	ok(TFStory.can_play(d, "arthur"), "erasing never takes away an unlocked toy")
	# an abandoned new game (prologue watched, no board kept) starts over next time too
	TFStory.mark_seen(e3, "prologue")
	s["board_runs"] = {}
	P.use_slot(s, 0)
	P.use_slot(s, 2)
	ok(not TFStory.seen(TFStory.for_slot(d, s.slots[2], false), "prologue"), "an unplayed new game replays the prologue")
	ok(P.slot_info(s)[2].empty, "and the slot still shows NEW GAME")
	# slot 1 was never touched by any of this
	ok(TFStory.seen(TFStory.for_slot(d, s.slots[0], true), "ch1"), "slot 1's story kept through it all")

	# the board reads the story of the slot in play (board_game._story -> slot_story)
	P.use_slot(s, 1)
	var st := TFStory.slot_story(d, s)
	ok(st.get("unlock") is Dictionary and TFStory.seen(st, "prologue"), "board reads slot 2's own story")
	P.use_slot(s, 2)
	st = TFStory.slot_story(d, s)
	ok(not TFStory.seen(st, "prologue"), "board reads slot 3's fresh story")

	# replayed slot: Arthur is already unlocked for the player and is rescued again here.
	# No "You can play as" line, but Pip still says who's next in this slot (tester, Dec 1)
	var d2 := {}
	var s2 := {}
	P.ensure_slots(s2)
	P.use_slot(s2, 0)
	var a1 := TFStory.for_slot(d2, s2.slots[0], false)
	TFStory.bring_home(a1, ["arthur"])
	P.use_slot(s2, 1)
	var a2 := TFStory.for_slot(d2, s2.slots[1], false)
	var had: Dictionary = (a2.get("unlock", {}) as Dictionary).duplicate()
	ok(had.has("arthur"), "replayed slot: Arthur already unlocked for the player")
	TFStory.bring_home(a2, ["arthur"])
	var pl: Array = TFStory.ZOO_ORDER.duplicate()
	var nx := TFStory.next_rescue(a2, pl)
	ok(nx != "" and nx != "arthur" and not TFStory.is_home(a2, nx), "replayed slot still has a next rescue (%s)" % nx)
	var bg := FileAccess.get_file_as_string("res://board/board_game.gd")
	var gate := bg.find("if _locks_on() and playable.has(id):")
	var cp := bg.find("if not had.has(id):", gate)
	var nl := bg.find("if id == last_card and nxt != \"\":", gate)
	ok(gate > 0 and cp > gate and nl > cp and bg.find("TFStory.next_line(nxt", nl) > nl, "next-up line sits beside can_play, not behind it")
	ok(bg.contains("or not playable.has(id) or TFStory.home_lines(id).is_empty()"), "last Rescued! card counts only playable toys")

	print("story slots: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
