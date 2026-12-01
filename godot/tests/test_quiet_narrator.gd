## Emma voices story beats and big moments only on the board; routine callouts are caption
## only (Matt, Dec 1). Checks every QUIET line is a line the board really says (no typos that
## would leave one voiced), and that the big moments stay voiced.
extends SceneTree

func _init() -> void:
	var src := FileAccess.get_file_as_string("res://board/board_game.gd")
	var BG = load("res://board/board_game.gd")
	var quiet: Array = BG.QUIET
	var once: Dictionary = BG.ONCE
	var said := {}
	var re := RegEx.new()
	re.compile('say\\("([^"]+)"')
	for m in re.search_all(src):
		said[m.get_string(1)] = true
	for n in ["One!", "Two!", "Three!", "Four!", "Five!", "Six!"]:
		said[n] = true
	said["Welcome to the star shop!"] = src.contains('"Welcome to the star shop!"')   # the later-visit welcome
	said["Battle time!"] = FileAccess.get_file_as_string("res://board/ui/stand_in_battle.gd").contains('"Battle time!"')
	var ok := 0
	var bad := 0
	for q in quiet:
		if said.get(q, false):
			ok += 1
		else:
			bad += 1
			print("FAIL quiet line never said: ", q)
	for q in once:
		if said.get(q, false) or q == BG.SHOP_HELLO:
			ok += 1
		else:
			bad += 1
			print("FAIL first-time line never said: ", q)
		if quiet.has(q):
			bad += 1
			print("FAIL first-time line also muted: ", q)
	# a pre-reader needs these: the fork hint, the lost-boss retry, every world event, the shop
	for need in ["Which way? Tap an arrow!", "Let's go again!", "All aboard the toy train!", "Here comes a big wave!",
			"Follow the fireflies!", "The drawbridge is open!", "The lily pads popped up!"]:
		if quiet.has(need):
			bad += 1
			print("FAIL pre-reader cue muted: ", need)
		else:
			ok += 1
	var line: String = BoardLogic.shop_line({"name": "Golden Die", "says": "Roll up to 6 next turn, not just 3!"})
	if line == "Golden Die. Roll up to 6 next turn, not just 3!":
		ok += 1
	else:
		bad += 1
		print("FAIL shop line: ", line)
	if BoardLogic.shop_line({"name": "Gate Key", "says": "Opens a locked gate to a shortcut"}).ends_with("shortcut."):
		ok += 1
	else:
		bad += 1
		print("FAIL shop line full stop")
	for big in ["Boss battle!", "A giant is here!", "You won the whole board!", "On to the next world!",
			"This gate is locked. A key opens it.", "You won!", "Good try! Let's keep going!"]:
		if quiet.has(big):
			bad += 1
			print("FAIL big moment muted: ", big)
		else:
			ok += 1
	print("quiet narrator: %d passed, %d failed" % [ok, bad])
	quit(1 if bad else 0)
