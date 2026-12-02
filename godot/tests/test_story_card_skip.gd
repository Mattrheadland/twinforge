extends SceneTree
## Story cards: a tap on SKIP moves on to the next line now (Matt, Dec 2), a double tap counts
## once, a tap on the last line ends the card, and holding SKIP ends the card at any line.
##   godot --headless -s res://tests/test_story_card_skip.gd
var passed := 0
var failed := 0
func ok(c: bool, what: String) -> void:
	if c: passed += 1
	else:
		failed += 1
		print("FAIL ", what)

func _initialize() -> void:
	_main.call_deferred()

func _skip_btn(card) -> Button:
	for b in card.find_children("*", "Button", true, false):
		if b.has_method("get") and str(b.get_meta("label", "")) == "SKIP":
			return b
	# Glass.pill keeps its words in a child label
	for b in card.find_children("*", "Button", true, false):
		for l in b.find_children("*", "Label", true, false):
			if str(l.text) == "SKIP":
				return b
		if str(b.text) == "SKIP":
			return b
	return null

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _card(lines: Array):
	var c = load("res://ui/story_card.gd").new()
	c.kicker = "Test"
	c.title = "Skip"
	c.lines = lines
	root.add_child(c)
	await _frames(3)
	return c

func _main() -> void:
	var ls := [{"who": "pip", "text": "One."}, {"who": "narrator", "text": "Two."}, {"who": "pip", "text": "Three."}]
	var c = await _card(ls)
	var b := _skip_btn(c)
	ok(b != null, "the card has a SKIP button")
	ok(c._i == 0, "the card starts on line 1")
	b.button_down.emit(); await _frames(1); b.button_up.emit()
	ok(c._i == 1, "a tap on SKIP goes to line 2 (%d)" % c._i)
	b.button_down.emit(); b.button_up.emit()
	ok(c._i == 1, "a double tap counts once (%d)" % c._i)
	await create_timer(0.35).timeout
	b.button_down.emit(); await _frames(1); b.button_up.emit()
	ok(c._i == 2, "the next tap goes to line 3 (%d)" % c._i)
	var ended := [false]
	c.done.connect(func(): ended[0] = true)
	await create_timer(0.35).timeout
	b.button_down.emit(); await _frames(1); b.button_up.emit()
	await create_timer(0.5).timeout
	ok(ended[0], "a tap on the last line ends the card")
	# hold ends the card from line 1
	var c2 = await _card(ls)
	var b2 := _skip_btn(c2)
	var ended2 := [false]
	c2.done.connect(func(): ended2[0] = true)
	b2.button_down.emit()
	await create_timer(0.5).timeout
	ok(c2._hold_ring.visible, "holding SKIP shows the ring")
	ok(not ended2[0], "half a second of holding doesn't end the card yet")
	await create_timer(0.9).timeout
	ok(ended2[0], "holding SKIP for a second ends the card")
	# a short hold let go early is a tap, not a skip-all
	var c3 = await _card(ls)
	var b3 := _skip_btn(c3)
	b3.button_down.emit()
	await create_timer(0.5).timeout
	b3.button_up.emit()
	await _frames(2)
	ok(c3._i == 1 and not c3._finished, "letting go before the ring fills moves on one line only")
	print("test_story_card_skip: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
