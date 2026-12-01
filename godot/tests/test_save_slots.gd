# Headless test of the board's three save slots (board_core/progress.gd) and the picker
# screen (scenes/board/slot_pick.gd).
#   godot --headless --path godot -s res://tests/test_save_slots.gd
# An older save's board becomes slot 1; slots keep their own board, toy and stars; an
# empty slot starts a new board; Forge-Ups stay shared; the picker builds three cards.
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

func _main() -> void:
	var P = load("res://board_core/progress.gd")
	for i in 2:
		await process_frame

	# an older save with a board in play: it becomes slot 1, the other two are empty
	var s: Dictionary = P.new_state()
	s["hero"] = "rex"
	s["stars"] = 7
	s["board_runs"] = {"rex": {"hero": "rex", "pos": 12, "items": {}, "done": false}}
	s.toys["rex"] = {"wins": 9, "xp": 0, "form": -1}
	var info: Array = P.slot_info(s)
	ok(info.size() == 3, "three slots")
	ok(not info[0].empty and info[0].hero == "rex" and info[0].stars == 7, "older board is slot 1")
	ok(info[1].empty and info[2].empty, "slots 2 and 3 start empty")
	ok(P.played_words(int(info[0].played), 1000000) == "", "older board shows no last-played day")

	# slot 2: a new board, no stars, same Forge-Ups
	P.use_slot(s, 1)
	ok(int(s.slot) == 1, "slot 2 in use")
	ok((s.board_runs as Dictionary).is_empty(), "new slot has no board")
	ok(int(s.stars) == 0, "new slot has no stars")
	ok(int(s.toys.rex.wins) == 9, "Forge-Up wins stay shared")
	# play a bit in slot 2 as another toy
	s["hero"] = "rockfish"
	s["stars"] = 3
	s["board_runs"] = {"rockfish": {"hero": "rockfish", "pos": 4, "items": {"trail": 1}, "done": false}}
	P.stash(s, 1, 200000)
	info = P.slot_info(s)
	ok(info[1].hero == "rockfish" and info[1].stars == 3 and info[1].world == 1, "slot 2 shows its toy, stars and world")
	ok(info[0].hero == "rex" and info[0].stars == 7, "slot 1 untouched")

	# back to slot 1: its own board comes back
	P.use_slot(s, 0)
	ok(s.hero == "rex" and int(s.stars) == 7 and int(s.board_runs.rex.pos) == 12, "slot 1 board back")
	ok(not s.board_runs.has("rockfish"), "slot 2's board stays in slot 2")
	# a change in slot 1 doesn't leak into slot 2's copy
	s.board_runs.rex.pos = 20
	P.stash(s)
	P.use_slot(s, 1)
	ok(int(s.board_runs.rockfish.pos) == 4 and int(s.board_runs.rockfish.items.trail) == 1, "slot 2 board kept")
	P.use_slot(s, 0)
	ok(int(s.board_runs.rex.pos) == 20, "slot 1 keeps its newer spot")

	# an empty slot that's opened and left without playing stays empty
	P.use_slot(s, 2)
	P.use_slot(s, 0)
	ok(P.slot_info(s)[2].empty, "unplayed slot stays empty")

	# last-played words
	var day := 86400
	ok(P.played_words(10 * day + 5, 10 * day + 900) == "Today", "today")
	ok(P.played_words(9 * day + 80000, 10 * day + 10) == "Yesterday", "yesterday")
	ok(P.played_words(6 * day, 10 * day) == "4 days ago", "days ago")

	# the picker builds three cards and BACK, and answers -1 on BACK
	var Prog: Node = root.get_node("Progress")
	var keep: Dictionary = Prog.state.duplicate(true)
	Prog.state = s
	var host := Node.new()
	root.add_child(host)
	var picker = load("res://scenes/board/slot_pick.gd").new()
	host.add_child(picker)
	await process_frame
	var buttons: Array = picker.find_children("*", "Button", true, false)
	ok(buttons.size() == 4, "three slot cards and a BACK button (%d)" % buttons.size())
	var got := [99]
	picker.chosen.connect(func(i): got[0] = i)
	picker._pick(1)
	await create_timer(0.6).timeout
	ok(got[0] == 1, "picking slot 2 answers 1")
	Prog.state = keep
	host.queue_free()

	print("save slots: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
