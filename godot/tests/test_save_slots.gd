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

	# ---- erasing a save (clear_slot) ----
	# three filled slots, slot 2 in play
	var e: Dictionary = P.new_state()
	e.toys["rex"] = {"wins": 11, "xp": 5, "form": 1}
	e["settings_probe"] = {"allToysOpen": true}
	for i in 3:
		P.use_slot(e, i)
		e["hero"] = ["rex", "rockfish", "tree"][i]
		e["stars"] = 10 + i
		e["board_runs"] = {e.hero: {"hero": e.hero, "pos": 5 + i, "items": {}, "done": false}}
		P.stash(e, i, 1000 + i)
	P.use_slot(e, 1)
	var full: Array = P.slot_info(e)
	ok(not full[0].empty and not full[1].empty and not full[2].empty, "all three slots filled")
	# erase a slot that isn't in play: only it goes
	P.clear_slot(e, 2)
	var after: Array = P.slot_info(e)
	ok(after[2].empty, "erased slot 3 is empty")
	ok(not after[0].empty and after[0].hero == "rex" and after[0].stars == 10, "slot 1 untouched by erasing slot 3")
	ok(not after[1].empty and after[1].hero == "rockfish" and int(e.board_runs.rockfish.pos) == 6, "slot 2 in play untouched")
	ok(int(e.slot) == 1, "still playing slot 2")
	# erase the slot in play: its board in play goes too, and a save can't write it back
	P.clear_slot(e, 1)
	ok((e.board_runs as Dictionary).is_empty() and int(e.stars) == 0, "erasing the slot in play clears the board in play")
	P.stash(e, 2, 5000)
	ok(P.slot_info(e)[1].empty, "erased slot in play stays empty after a save")
	ok(not P.slot_info(e)[0].empty, "slot 1 still there")
	# Forge-Ups and other player-wide things stay
	ok(int(e.toys.rex.wins) == 11 and int(e.toys.rex.form) == 1, "Forge-Ups kept when a slot is erased")
	ok(bool(e.settings_probe.allToysOpen), "other player-wide state kept")
	# a new game in the erased slot starts fresh, then saves into that slot only
	P.use_slot(e, 2)
	ok(int(e.slot) == 2 and (e.board_runs as Dictionary).is_empty() and int(e.stars) == 0, "new game in erased slot 3 starts fresh")
	e["hero"] = "rockfish"
	e["stars"] = 1
	e["board_runs"] = {"rockfish": {"hero": "rockfish", "pos": 1, "items": {}, "done": false}}
	P.stash(e, 0, 6000)
	var ng: Array = P.slot_info(e)
	ok(not ng[2].empty and ng[2].stars == 1, "new game saves into slot 3")
	ok(ng[1].empty, "erased slot 2 still empty")
	ok(ng[0].hero == "rex" and ng[0].stars == 10, "slot 1 still untouched")
	# out of range does nothing
	P.clear_slot(e, 7)
	P.clear_slot(e, -1)
	ok(not P.slot_info(e)[0].empty and not P.slot_info(e)[2].empty, "bad slot number erases nothing")

	# the picker builds three cards and BACK, and answers -1 on BACK
	var Prog: Node = root.get_node("Progress")
	var keep: Dictionary = Prog.state.duplicate(true)
	Prog.state = s
	var host := Node.new()
	root.add_child(host)
	root.size = Vector2i(1280, 720)   # headless starts tiny; taps must land inside the window
	await process_frame
	var picker = load("res://scenes/board/slot_pick.gd").new()
	host.add_child(picker)
	await process_frame
	var filled := 0
	for x in P.slot_info(s):
		if not x.empty: filled += 1
	var buttons: Array = picker.find_children("*", "Button", true, false)
	ok(buttons.size() == 4 + filled, "three slot cards, BACK and an erase button per filled slot (%d)" % buttons.size())
	var erases: Array = picker.find_children("Erase", "Button", true, false)
	ok(erases.size() == filled, "one erase button per filled slot (%d of %d)" % [erases.size(), filled])
	var got := [99]
	picker.chosen.connect(func(i): got[0] = i)

	# a real tap on slot 1's erase button opens the box and does NOT pick the slot
	await create_timer(0.7).timeout   # cards finish popping in
	var er: Button = picker._cards[0].get_node("Erase")
	await _tap(er.get_global_rect().get_center() * 1.0, picker)
	await create_timer(0.1).timeout
	ok(got[0] == 99, "tapping erase doesn't pick the slot")
	ok(picker._ask != null and picker._ask_slot == 0, "tapping erase asks 'Erase this save?'")
	var no_b: Button = picker._ask.find_child("No", true, false)
	await process_frame
	ok(no_b != null and no_b.has_focus(), "NO has the focus by default")
	# while the box is up, the cards and BACK do nothing
	picker._pick(1)
	await create_timer(0.3).timeout
	ok(got[0] == 99, "slot cards can't be picked while the box is up")
	# NO: nothing changes
	no_b.pressed.emit()
	ok(picker._ask == null, "NO closes the box")
	ok(not P.slot_info(s)[0].empty, "NO keeps the save")
	# BACK while the box is up closes the box, it doesn't leave
	picker._open_ask(0)
	var back_b: Button = null
	for b in buttons:
		if b.text == "BACK": back_b = b
	back_b.pressed.emit()
	await create_timer(0.3).timeout
	ok(picker._ask == null and got[0] == 99, "BACK during the question just closes it")
	# Escape while the box is up closes it
	picker._open_ask(0)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	picker._unhandled_input(esc)
	ok(picker._ask == null and not P.slot_info(s)[0].empty, "Escape during the question closes it and keeps the save")
	# a tap on the dim outside the box means no
	picker._open_ask(0)
	await process_frame
	await _tap(Vector2(20, 20), picker)
	ok(picker._ask == null and not P.slot_info(s)[0].empty, "tapping outside the box keeps the save")
	# YES too fast after the box opens (a double tap) is ignored
	picker._open_ask(0)
	var yes_b: Button = picker._ask.find_child("Yes", true, false)
	yes_b.pressed.emit()
	ok(picker._ask != null and not P.slot_info(s)[0].empty, "a double-tap YES right away is ignored")
	await create_timer(0.6).timeout
	yes_b.pressed.emit()
	await process_frame
	ok(picker._ask == null, "YES closes the box")
	ok(P.slot_info(s)[0].empty, "YES erases slot 1")
	ok(got[0] == 99, "erasing doesn't start a game")
	ok(picker._cards[0].find_child("Erase", true, false) == null, "the erased card shows NEW GAME with no erase button")
	var wrote: Dictionary = (root.get_node("Save").data.get("board", {}) as Dictionary).get("progress", {})
	ok(not wrote.is_empty() and P.slot_info(wrote)[0].empty, "the erase is saved")
	# then picking the erased slot starts a new game there
	await create_timer(0.5).timeout
	await _tap(picker._cards[0].get_global_rect().get_center(), picker)
	await create_timer(0.6).timeout
	ok(got[0] == 0, "a real tap on the erased slot picks it (new game)")
	Prog.state = keep
	host.queue_free()

	print("save slots: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

## a real mouse tap at a point on the picker's page (scaled by the layer's transform)
func _tap(page_pt: Vector2, layer: CanvasLayer) -> void:
	var at: Vector2 = root.get_final_transform() * (layer.get_final_transform() * page_pt)   # page -> canvas -> window (stretched)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	root.push_input(mv)
	await process_frame
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev)
		await process_frame
