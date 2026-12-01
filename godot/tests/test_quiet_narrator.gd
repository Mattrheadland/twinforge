## Emma voices story beats and big moments only on the board; routine callouts are caption
## only (Matt, Dec 1). Checks every QUIET line is a line the board really says (no typos that
## would leave one voiced), and that the big moments stay voiced.
extends SceneTree

func _init() -> void:
	var src := FileAccess.get_file_as_string("res://board/board_game.gd")
	var quiet: Array = load("res://board/board_game.gd").QUIET
	var said := {}
	var re := RegEx.new()
	re.compile('say\\("([^"]+)"')
	for m in re.search_all(src):
		said[m.get_string(1)] = true
	for n in ["One!", "Two!", "Three!", "Four!", "Five!", "Six!"]:
		said[n] = true
	said["Battle time!"] = FileAccess.get_file_as_string("res://board/ui/stand_in_battle.gd").contains('"Battle time!"')
	var ok := 0
	var bad := 0
	for q in quiet:
		if said.get(q, false):
			ok += 1
		else:
			bad += 1
			print("FAIL quiet line never said: ", q)
	for big in ["Boss battle!", "A giant is here!", "You won the whole board!", "On to the next world!",
			"This gate is locked. A key opens it.", "You won!", "Good try! Let's keep going!"]:
		if quiet.has(big):
			bad += 1
			print("FAIL big moment muted: ", big)
		else:
			ok += 1
	print("quiet narrator: %d passed, %d failed" % [ok, bad])
	quit(1 if bad else 0)
